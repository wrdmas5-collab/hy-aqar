import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../platform/web_download_service.dart' as browser;

/// Browser downloads are stored by the browser in its Downloads location.
/// HY Academy stores a small metadata index in SharedPreferences so the items
/// remain visible in the Downloads screen without pretending the browser file
/// can be read back as an application-private offline File.
class OfflineVideoService {
  static const String _indexPrefix = 'hy_web_video_downloads_';

  String _indexKey(String userUid) => '$_indexPrefix${userUid.trim()}';

  Future<String> download({
    required Uri signedUrl,
    required String videoGuid,
    required String title,
    required String section,
    required String courseId,
    String courseTitle = '',
    String cacheVersion = '',
    Future<Uri> Function()? refreshSignedUrl,
    CancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    if (cancelToken?.isCancelled ?? false) {
      throw DioException(
        requestOptions: RequestOptions(path: signedUrl.toString()),
        type: DioExceptionType.cancel,
        message: 'تم إلغاء التنزيل',
      );
    }
    await browser.downloadUrl(signedUrl.toString(), _videoFileName(title));
    onProgress?.call(1, 1);
    return 'web-download:$videoGuid';
  }

  Future<void> recordBrowserDownload({
    required String userUid,
    required String videoGuid,
    required String title,
    required String section,
    required String courseId,
    required String courseTitle,
    required String cacheVersion,
    required String sourceUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _indexKey(userUid);
    final records = (prefs.getStringList(key) ?? <String>[])
        .map((value) {
          try {
            return Map<String, dynamic>.from(jsonDecode(value) as Map);
          } catch (_) {
            return <String, dynamic>{};
          }
        })
        .where((item) => item['videoGuid'] != videoGuid || item['section'] != section)
        .toList();
    records.add(<String, dynamic>{
      'videoGuid': videoGuid,
      'userUid': userUid,
      'title': title,
      'section': section,
      'courseId': courseId,
      'courseTitle': courseTitle,
      'cacheVersion': cacheVersion,
      'sourceUrl': sourceUrl,
      'filePath': 'browser-download:$videoGuid',
      'browserDownload': true,
      'savedAt': DateTime.now().toIso8601String(),
    });
    await prefs.setStringList(key, records.map(jsonEncode).toList());
  }

  Future<List<Map<String, dynamic>>> listAll({String? userUid}) async {
    if (userUid == null || userUid.trim().isEmpty) return <Map<String, dynamic>>[];
    final prefs = await SharedPreferences.getInstance();
    final records = prefs.getStringList(_indexKey(userUid)) ?? <String>[];
    final result = <Map<String, dynamic>>[];
    for (final record in records) {
      try {
        result.add(Map<String, dynamic>.from(jsonDecode(record) as Map));
      } catch (_) {
        // Ignore invalid local index rows; they must not hide valid downloads.
      }
    }
    return result;
  }

  Future<void> delete(String videoGuid, String section, {String? userUid}) async {
    if (userUid == null || userUid.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = _indexKey(userUid);
    final records = prefs.getStringList(key) ?? <String>[];
    final kept = <String>[];
    for (final record in records) {
      try {
        final item = Map<String, dynamic>.from(jsonDecode(record) as Map);
        if (item['videoGuid'] == videoGuid && item['section'] == section) continue;
        kept.add(record);
      } catch (_) {
        // Drop malformed rows while normalizing the index.
      }
    }
    await prefs.setStringList(key, kept);
  }

  Future<void> deleteByGuidEverywhere(String videoGuid) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((key) => key.startsWith(_indexPrefix))) {
      final records = prefs.getStringList(key) ?? <String>[];
      final kept = <String>[];
      for (final record in records) {
        try {
          final item = Map<String, dynamic>.from(jsonDecode(record) as Map);
          if (item['videoGuid'] == videoGuid) continue;
          kept.add(record);
        } catch (_) {}
      }
      await prefs.setStringList(key, kept);
    }
  }

  Future<String> decryptForPlayback(String encryptedPath) async {
    throw UnsupportedError('ملفات التنزيل من المتصفح تُدار بواسطة المتصفح ولا يمكن قراءتها كمسار محلي داخل التطبيق.');
  }

  VideoPlayerController controllerForPlayback(String path) {
    final uri = Uri.tryParse(path);
    if (uri == null) throw ArgumentError('مصدر الفيديو المحلي غير صالح');
    return VideoPlayerController.networkUrl(uri);
  }

  Future<void> cleanupStalePlaybackTemps() async {}
  Future<void> deletePlaybackTemp(String path) async {}

  Future<void> invalidateCacheVersion(String videoGuid) => deleteByGuidEverywhere(videoGuid);

  String _videoFileName(String title) {
    final safe = title.trim().replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001F]'), '_');
    return '${safe.isEmpty ? 'video' : safe}.mp4';
  }
}
