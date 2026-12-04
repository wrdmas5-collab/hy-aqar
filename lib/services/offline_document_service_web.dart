import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../platform/web_download_service.dart' as browser;
import '../utils/course_utils.dart';

/// The browser owns the actual downloaded file. HY Academy persists metadata
/// and PDF reader annotations in browser-backed SharedPreferences (web storage).
/// Clicking an item from the web Downloads list opens/downloads its source again;
/// browsers do not expose the Downloads folder as readable application files.
class OfflineDocumentService {
  static const String pdfCategory = 'pdf';
  static const String questionBankCategory = 'question_bank';
  static const String _indexPrefix = 'hy_web_offline_docs_';
  static const String _readerPrefix = 'hy_web_pdf_reader_';

  String _indexKey(String userUid, String category) =>
      '$_indexPrefix${userUid.trim()}_$category';
  String _readerKey(String userUid, String documentId) =>
      '$_readerPrefix${userUid.trim()}_$documentId';

  Future<Map<String, dynamic>> download({
    required String url,
    required String userUid,
    required String category,
    required String fileName,
    required String courseId,
    required String courseTitle,
    required String lectureTitle,
    required String section,
    Map<String, dynamic>? authorizationSnapshot,
    void Function(int received, int total)? onProgress,
  }) async {
    _validateCategory(category);
    if (userUid.trim().isEmpty) throw ArgumentError('لا يوجد مستخدم مسجل حالياً');
    final sourceUrl = url.trim();
    if (sourceUrl.isEmpty) throw ArgumentError('رابط الملف فارغ');
    final normalizedUrl = normalizePdfUrl(sourceUrl);
    final safeName = _safeName(fileName, category);
    final id = sha256
        .convert(utf8.encode('$userUid|$category|$normalizedUrl|$courseId'))
        .toString();

    // Trigger the browser download directly from the user's click action.
    await browser.downloadUrl(normalizedUrl, safeName);
    final metadata = <String, dynamic>{
      'id': id,
      'userUid': userUid,
      'category': category,
      'fileName': safeName,
      'courseId': courseId,
      'courseTitle': courseTitle,
      'lectureTitle': lectureTitle,
      'section': section,
      'authorizationSnapshot': authorizationSnapshot,
      'sourceUrl': normalizedUrl,
      'storage': 'browser-download',
      'filePath': 'browser-download:$id',
      'savedAt': DateTime.now().toIso8601String(),
    };
    final prefs = await SharedPreferences.getInstance();
    final key = _indexKey(userUid, category);
    final items = prefs.getStringList(key) ?? <String>[];
    final kept = <String>[];
    for (final item in items) {
      try {
        final decoded = Map<String, dynamic>.from(jsonDecode(item) as Map);
        if (decoded['id'] == id) continue;
        kept.add(item);
      } catch (_) {}
    }
    kept.add(jsonEncode(metadata));
    await prefs.setStringList(key, kept);
    onProgress?.call(1, 1);
    return metadata;
  }

  Future<List<Map<String, dynamic>>> listDocuments({
    required String userUid,
    required String category,
  }) async {
    _validateCategory(category);
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(_indexKey(userUid, category)) ?? <String>[];
    final items = <Map<String, dynamic>>[];
    for (final value in values) {
      try {
        items.add(Map<String, dynamic>.from(jsonDecode(value) as Map));
      } catch (_) {}
    }
    items.sort((a, b) =>
        (b['savedAt'] ?? '').toString().compareTo((a['savedAt'] ?? '').toString()));
    return items;
  }

  Future<String> decryptToTemporaryPdf(String encryptedPath) async {
    throw UnsupportedError('ملف المتصفح محفوظ في مجلد التنزيلات؛ افتح رابطه من قائمة المنزلات.');
  }

  Future<void> delete(String id, String userUid, String category) async {
    _validateCategory(category);
    final prefs = await SharedPreferences.getInstance();
    final key = _indexKey(userUid, category);
    final values = prefs.getStringList(key) ?? <String>[];
    final kept = <String>[];
    for (final value in values) {
      try {
        final decoded = Map<String, dynamic>.from(jsonDecode(value) as Map);
        if (decoded['id'] == id) continue;
        kept.add(value);
      } catch (_) {}
    }
    await prefs.setStringList(key, kept);
    await prefs.remove(_readerKey(userUid, id));
  }

  Future<Map<String, dynamic>> loadReaderState({
    required String userUid,
    required String documentId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_readerKey(userUid, documentId));
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final value = jsonDecode(raw);
      return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<void> saveReaderState({
    required String userUid,
    required String documentId,
    required Map<String, dynamic> state,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_readerKey(userUid, documentId), jsonEncode(state));
  }

  Future<void> deleteTemporaryPdf(String path) async {}
  Future<void> cleanupStalePlaybackTemps() async {}
  Future<void> migrateLegacyDownloads({required String userUid}) async {}

  String _safeName(String value, String category) {
    var name = value.trim().replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001F]'), '_');
    if (name.isEmpty) name = category == pdfCategory ? 'lecture.pdf' : 'question_bank.pdf';
    if (!name.toLowerCase().endsWith('.pdf')) name = '$name.pdf';
    return name.length > 120 ? '${name.substring(0, 116)}.pdf' : name;
  }

  void _validateCategory(String category) {
    if (category != pdfCategory && category != questionBankCategory) {
      throw ArgumentError.value(category, 'category');
    }
  }
}
