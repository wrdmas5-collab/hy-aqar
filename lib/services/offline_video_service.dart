import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// AES-256-GCM encrypted cache in app-private storage. A decrypted temporary
/// file is required by video_player and is deleted as soon as its controller closes.
class OfflineVideoService {
  OfflineVideoService({Dio? dio, FlutterSecureStorage? secureStorage})
      : _dio = dio ?? Dio(), _secure = secureStorage ?? const FlutterSecureStorage();
  final Dio _dio;
  final FlutterSecureStorage _secure;
  static const _keyName = 'hy_offline_video_aes_key_v1';

  Future<enc.Key> _key() async {
    var encoded = await _secure.read(key: _keyName);
    if (encoded == null) {
      final bytes = Uint8List.fromList(List<int>.generate(32, (_) => Random.secure().nextInt(256)));
      encoded = base64UrlEncode(bytes);
      await _secure.write(key: _keyName, value: encoded);
    }
    return enc.Key(base64Url.decode(encoded));
  }

  Future<File> download({required Uri signedUrl, required String videoGuid, required String title,
      required String section, required String courseId, String courseTitle = '', void Function(int received, int total)? onProgress}) async {
    _validate(section);
    final root = await getApplicationSupportDirectory();
    final dir = Directory('${root.path}/hy_academy_secure/$section');
    await dir.create(recursive: true);
    final response = await _dio.get<List<int>>(signedUrl.toString(),
        options: Options(responseType: ResponseType.bytes, followRedirects: true), onReceiveProgress: onProgress);
    final bytes = Uint8List.fromList(response.data ?? const []);
    if (bytes.isEmpty) throw StateError('ملف الفيديو فارغ');
    final ivBytes = Uint8List.fromList(List<int>.generate(12, (_) => Random.secure().nextInt(256)));
    final cipher = enc.Encrypter(enc.AES(await _key(), mode: enc.AESMode.gcm)).encryptBytes(bytes, iv: enc.IV(ivBytes));
    final target = File('${dir.path}/$videoGuid.hyaes');
    await target.writeAsBytes([...ivBytes, ...cipher.bytes], flush: true);
    await File('${dir.path}/$videoGuid.json').writeAsString(jsonEncode({'videoGuid':videoGuid,'title':title,'section':section,'courseId':courseId,'courseTitle':courseTitle,'bytes':bytes.length,'savedAt':DateTime.now().toIso8601String()}), flush: true);
    return target;
  }

  Future<File> decryptForPlayback(File encryptedFile) async {
    // Remove abandoned clear-text playback caches left by a previous crash/force-stop.
    await cleanupStalePlaybackTemps();
    final bytes = await encryptedFile.readAsBytes();
    if (bytes.length <= 12) throw const FormatException('ملف الفيديو المشفر تالف');
    final iv = enc.IV(Uint8List.fromList(bytes.sublist(0,12)));
    final encrypted = enc.Encrypted(Uint8List.fromList(bytes.sublist(12)));
    final clear = Uint8List.fromList(
      enc.Encrypter(enc.AES(await _key(), mode: enc.AESMode.gcm)).decryptBytes(encrypted, iv: iv),
    );
    final tempDir = await getTemporaryDirectory();
    final nonce = List<int>.generate(16, (_) => Random.secure().nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final temp = File('${tempDir.path}/hy_play_$nonce.mp4');
    try {
      await temp.writeAsBytes(clear, flush: true);
      return temp;
    } catch (_) {
      if (await temp.exists()) await temp.delete();
      rethrow;
    } finally {
      // Best-effort clearing of the in-memory plaintext buffer.
      clear.fillRange(0, clear.length, 0);
    }
  }

  Future<List<Map<String,dynamic>>> listAll() async {
    await cleanupStalePlaybackTemps();
    final root = await getApplicationSupportDirectory();
    final base = Directory('${root.path}/hy_academy_secure');
    if (!await base.exists()) return [];
    final result=<Map<String,dynamic>>[];
    await for (final entity in base.list(recursive:true)) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final data=Map<String,dynamic>.from(jsonDecode(await entity.readAsString()));
          final encrypted=File(entity.path.replaceAll('.json','.hyaes'));
          if(await encrypted.exists()) { data['filePath']=encrypted.path; data['fileBytes']=await encrypted.length(); result.add(data); }
        } catch (_) {}
      }
    }
    return result;
  }

  Future<void> delete(String videoGuid, String section) async {
    _validate(section);
    final root=await getApplicationSupportDirectory();
    final dir=Directory('${root.path}/hy_academy_secure/$section');
    for(final suffix in ['.hyaes','.json']) { final f=File('${dir.path}/$videoGuid$suffix'); if(await f.exists()) await f.delete(); }
  }

  /// Clears abandoned decrypted playback files after a force-stop or crash.
  /// Active playback files are left alone for up to 12 hours.
  Future<void> cleanupStalePlaybackTemps() async {
    final temp = await getTemporaryDirectory();
    if (!await temp.exists()) return;
    final cutoff = DateTime.now().subtract(const Duration(hours: 12));
    await for (final entity in temp.list(followLinks: false)) {
      if (entity is! File || !entity.uri.pathSegments.last.startsWith('hy_play_')) continue;
      try {
        final stat = await entity.stat();
        if (stat.modified.isBefore(cutoff)) await entity.delete();
      } catch (_) {
        // Cleanup is best-effort; playback must not fail because of cache cleanup.
      }
    }
  }

  Future<void> deletePlaybackTemp(File file) async {
    final temp=await getTemporaryDirectory();
    if(file.path.startsWith('${temp.path}${Platform.pathSeparator}hy_play_') && await file.exists()) await file.delete();
  }
  static void _validate(String section) { if(section!='university' && section!='training') throw ArgumentError.value(section,'section'); }
}
