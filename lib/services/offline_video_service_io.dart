import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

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
    _validate(section);
    await cleanupStalePlaybackTemps();
    if (!RegExp(r'^[A-Za-z0-9-]{12,100}$').hasMatch(videoGuid.trim())) {
      throw ArgumentError.value(videoGuid, 'videoGuid');
    }
    final root = await getApplicationSupportDirectory();
    final dir = Directory('${root.path}/hy_academy_secure/$section');
    await dir.create(recursive: true);
    final target = File('${dir.path}/$videoGuid.hyaes');
    final metadataFile = File('${dir.path}/$videoGuid.json');
    if (await target.exists() && await metadataFile.exists()) {
      try {
        final metadata = Map<String, dynamic>.from(
          jsonDecode(await metadataFile.readAsString()),
        );
        if (cacheVersion.isNotEmpty &&
            (metadata['cacheVersion'] ?? '').toString() == cacheVersion) {
          return target.path;
        }
      } catch (_) {
        // Rebuild incomplete/invalid metadata below.
      }
      await target.delete();
      if (await metadataFile.exists()) await metadataFile.delete();
    }

    // Keep an app-private partial MP4 so a retry resumes from its byte offset.
    // The final offline asset is encrypted and indexed only after verification.
    final revisionKey = cacheVersion.isEmpty
        ? 'unversioned'
        : sha256.convert(utf8.encode(cacheVersion)).toString().substring(0, 16);
    final partial = File('${dir.path}/$videoGuid.$revisionKey.mp4.part');
    // Remove interrupted transfers belonging to an older revision of this
    // same video so they cannot occupy storage or be resumed accidentally.
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && entity.path != partial.path) {
        final name = entity.uri.pathSegments.last;
        if (name.startsWith('$videoGuid.') && name.endsWith('.mp4.part')) {
          await entity.delete();
        }
      }
    }
    var expectedTotal = await _remoteLength(signedUrl);
    var offset = await partial.exists() ? await partial.length() : 0;
    if (expectedTotal > 0 && offset == expectedTotal) {
      // A previous attempt completed the transfer but stopped before sealing it.
    } else {
      if (expectedTotal > 0 && offset > expectedTotal) {
        await partial.delete();
        offset = 0;
      }

      var activeUrl = signedUrl;
      Future<Response<dynamic>> performDownload(int from, Uri url) {
        return _dio.download(
          url.toString(),
          partial.path,
          deleteOnError: false,
          fileAccessMode: from > 0 ? FileAccessMode.append : FileAccessMode.write,
          cancelToken: cancelToken,
          options: Options(
            followRedirects: true,
            receiveTimeout: const Duration(minutes: 30),
            sendTimeout: const Duration(seconds: 30),
            headers: {
              'Accept-Encoding': 'identity',
              if (from > 0) 'Range': 'bytes=$from-',
            },
            validateStatus: (status) => status == 200 || status == 206,
          ),
          onReceiveProgress: (received, total) {
            final reportedTotal = expectedTotal > 0
                ? expectedTotal
                : (total > 0 ? from + total : 0);
            final reportedReceived = from + received;
            if (reportedTotal > 0) {
              onProgress?.call(reportedReceived.clamp(0, reportedTotal).toInt(), reportedTotal);
            } else {
              // Unknown content length: let the UI remain indeterminate until
              // the final byte count is known instead of falsely showing 100%.
              onProgress?.call(reportedReceived, 0);
            }
          },
        );
      }

      Response<dynamic> response;
      try {
        response = await performDownload(offset, activeUrl);
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if ((status == 401 || status == 403) && refreshSignedUrl != null) {
          activeUrl = await refreshSignedUrl();
          response = await performDownload(offset, activeUrl);
        } else {
          rethrow;
        }
      }
      if (offset > 0) {
        final contentRange = response.headers.value('content-range') ?? '';
        final rangeMatch = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$')
            .firstMatch(contentRange);
        final returnedStart = rangeMatch == null
            ? null
            : int.tryParse(rangeMatch.group(1)!);
        final returnedTotal = rangeMatch == null
            ? null
            : int.tryParse(rangeMatch.group(3)!);
        if (response.statusCode != 206 || returnedStart != offset ||
            (expectedTotal > 0 && returnedTotal != expectedTotal)) {
          // Server ignored the Range header. Discard the appended response and
          // perform one clean full transfer rather than corrupting the MP4.
          if (await partial.exists()) await partial.delete();
          offset = 0;
          response = await performDownload(0, activeUrl);
        }
      }

      final contentRange = response.headers.value('content-range') ?? '';
      final rangeTotal = RegExp(r'^bytes \d+-\d+/(\d+)$')
          .firstMatch(contentRange)?.group(1);
      expectedTotal = expectedTotal > 0
          ? expectedTotal
          : (int.tryParse(rangeTotal ?? '') ??
              int.tryParse(response.headers.value('content-length') ?? '') ?? 0);
    }

    if (!await partial.exists()) throw StateError('لم يتم إنشاء ملف التنزيل المؤقت');
    final downloadedLength = await partial.length();
    if (downloadedLength <= 0) throw StateError('ملف الفيديو فارغ');
    if (expectedTotal > 0 && downloadedLength != expectedTotal) {
      throw StateError(
        'التنزيل غير مكتمل: تم استلام $downloadedLength من $expectedTotal بايت. أعد المحاولة لاستكماله.',
      );
    }

    try {
      // Encrypt/decrypt in bounded 1 MiB records. This avoids loading a long
      // lecture video entirely into RAM before it becomes an offline download.
      if (cancelToken?.isCancelled ?? false) {
        throw DioException(
          requestOptions: RequestOptions(path: signedUrl.toString()),
          type: DioExceptionType.cancel,
          message: 'تم إلغاء تنزيل الفيديو',
        );
      }
      await _encryptVideoFileInChunks(partial, target, cancelToken: cancelToken);
      if (cancelToken?.isCancelled ?? false) {
        throw DioException(
          requestOptions: RequestOptions(path: signedUrl.toString()),
          type: DioExceptionType.cancel,
          message: 'تم إلغاء تنزيل الفيديو',
        );
      }
      await metadataFile.writeAsString(
        jsonEncode({
          'videoGuid': videoGuid,
          'title': title,
          'section': section,
          'courseId': courseId,
          'courseTitle': courseTitle,
          'bytes': downloadedLength,
          'cacheVersion': cacheVersion,
          'encryptionFormat': 2,
          'savedAt': DateTime.now().toIso8601String(),
        }),
        flush: true,
      );
    } catch (_) {
      if (await target.exists()) await target.delete();
      if (await metadataFile.exists()) await metadataFile.delete();
      rethrow;
    }
    if (await partial.exists()) await partial.delete();
    onProgress?.call(downloadedLength, downloadedLength);
    return target.path;
  }

  static const int _encryptionChunkBytes = 1024 * 1024;
  static const List<int> _chunkedFileMagic = <int>[0x48, 0x59, 0x56, 0x32]; // HYV2

  Future<void> _encryptVideoFileInChunks(
    File source,
    File target, {
    CancelToken? cancelToken,
  }) async {
    final key = await _key();
    final input = await source.open(mode: FileMode.read);
    final output = target.openWrite();
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    try {
      output.add(_chunkedFileMagic);
      while (true) {
        if (cancelToken?.isCancelled ?? false) {
          throw DioException(
            requestOptions: RequestOptions(path: source.path),
            type: DioExceptionType.cancel,
            message: 'تم إلغاء تشفير الفيديو بعد إبطال نسخته',
          );
        }
        final clear = await input.read(_encryptionChunkBytes);
        if (clear.isEmpty) break;
        try {
          final ivBytes = Uint8List.fromList(
            List<int>.generate(12, (_) => Random.secure().nextInt(256)),
          );
          final encrypted = encrypter.encryptBytes(
            clear,
            iv: enc.IV(ivBytes),
          ).bytes;
          final header = ByteData(8)
            ..setUint32(0, clear.length, Endian.big)
            ..setUint32(4, encrypted.length, Endian.big);
          output.add(header.buffer.asUint8List());
          output.add(ivBytes);
          output.add(encrypted);
        } finally {
          clear.fillRange(0, clear.length, 0);
        }
      }
      await output.flush();
    } finally {
      await input.close();
      await output.close();
    }
  }

  Future<void> _decryptChunkedVideo(
    RandomAccessFile input,
    File target,
  ) async {
    final key = await _key();
    final output = target.openWrite();
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    try {
      final inputLength = await input.length();
      while (await input.position() < inputLength) {
        final header = await input.read(8);
        if (header.length != 8) throw const FormatException('سجل تشفير فيديو غير مكتمل');
        final data = ByteData.sublistView(header);
        final clearLength = data.getUint32(0, Endian.big);
        final encryptedLength = data.getUint32(4, Endian.big);
        if (clearLength == 0 || clearLength > _encryptionChunkBytes ||
            encryptedLength == 0 || encryptedLength > _encryptionChunkBytes + 64) {
          throw const FormatException('أحجام كتل تشفير الفيديو غير صالحة');
        }
        final ivBytes = await input.read(12);
        final encryptedBytes = await input.read(encryptedLength);
        if (ivBytes.length != 12 || encryptedBytes.length != encryptedLength) {
          throw const FormatException('بيانات كتلة فيديو مشفرة ناقصة');
        }
        final clear = Uint8List.fromList(
          encrypter.decryptBytes(
            enc.Encrypted(Uint8List.fromList(encryptedBytes)),
            iv: enc.IV(Uint8List.fromList(ivBytes)),
          ),
        );
        try {
          if (clear.length != clearLength) {
            throw const FormatException('طول كتلة الفيديو بعد فك التشفير غير مطابق');
          }
          output.add(clear);
          await output.flush();
        } finally {
          clear.fillRange(0, clear.length, 0);
        }
      }
      await output.flush();
    } finally {
      await output.close();
    }
  }

  Future<int> _remoteLength(Uri url) async {
    try {
      final response = await _dio.head<dynamic>(
        url.toString(),
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(seconds: 30),
          headers: const {'Accept-Encoding': 'identity'},
          validateStatus: (status) => status != null && status >= 200 && status < 400,
        ),
      );
      final length = int.tryParse(response.headers.value('content-length') ?? '') ?? 0;
      if (length > 0) return length;
    } catch (_) {
      // Some signed CDN links do not return a Content-Length on HEAD.
    }

    try {
      final probe = await _dio.get<ResponseBody>(
        url.toString(),
        options: Options(
          responseType: ResponseType.stream,
          followRedirects: true,
          receiveTimeout: const Duration(seconds: 30),
          headers: const {
            'Range': 'bytes=0-0',
            'Accept-Encoding': 'identity',
          },
          validateStatus: (status) => status == 200 || status == 206,
        ),
      );
      final contentRange = probe.headers.value('content-range') ?? '';
      final rangeTotal = RegExp(r'/([0-9]+)$').firstMatch(contentRange)?.group(1);
      final length = probe.statusCode == 206
          ? int.tryParse(rangeTotal ?? '') ?? 0
          : int.tryParse(probe.headers.value('content-length') ?? '') ?? 0;
      final stream = probe.data?.stream;
      if (stream != null) {
        final subscription = stream.listen((_) {});
        await subscription.cancel();
      }
      return length > 0 ? length : 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> deleteByGuidEverywhere(String videoGuid) async {
    if (!RegExp(r'^[A-Za-z0-9-]{12,100}$').hasMatch(videoGuid.trim())) return;
    final root = await getApplicationSupportDirectory();
    for (final section in const <String>['university', 'training']) {
      final directory = Directory('${root.path}/hy_academy_secure/$section');
      if (!await directory.exists()) continue;
      for (final suffix in const <String>['.hyaes', '.json', '.mp4.part']) {
        final file = File('${directory.path}/$videoGuid$suffix');
        if (await file.exists()) await file.delete();
      }
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (name.startsWith('$videoGuid.') && name.endsWith('.mp4.part')) {
          await entity.delete();
        }
      }
    }
  }

  Future<String> decryptForPlayback(String encryptedPath) async {
    final encryptedFile = File(encryptedPath);
    // Remove abandoned clear-text playback caches left by a previous crash/force-stop.
    await cleanupStalePlaybackTemps();
    final tempDir = await getTemporaryDirectory();
    final nonce = List<int>.generate(16, (_) => Random.secure().nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final temp = File('${tempDir.path}/hy_play_$nonce.mp4');
    final input = await encryptedFile.open(mode: FileMode.read);
    var inputClosed = false;
    try {
      final magic = await input.read(4);
      final isChunked = magic.length == 4 &&
          magic[0] == _chunkedFileMagic[0] &&
          magic[1] == _chunkedFileMagic[1] &&
          magic[2] == _chunkedFileMagic[2] &&
          magic[3] == _chunkedFileMagic[3];
      if (isChunked) {
        await _decryptChunkedVideo(input, temp);
      } else {
        // Backward compatibility for videos encrypted by the previous
        // whole-file format. New downloads use streaming chunk encryption.
        await input.close();
        inputClosed = true;
        final bytes = await encryptedFile.readAsBytes();
        if (bytes.length <= 12) throw const FormatException('ملف الفيديو المشفر تالف');
        final iv = enc.IV(Uint8List.fromList(bytes.sublist(0, 12)));
        final encrypted = enc.Encrypted(Uint8List.fromList(bytes.sublist(12)));
        final clear = Uint8List.fromList(
          enc.Encrypter(enc.AES(await _key(), mode: enc.AESMode.gcm))
              .decryptBytes(encrypted, iv: iv),
        );
        try {
          await temp.writeAsBytes(clear, flush: true);
        } finally {
          clear.fillRange(0, clear.length, 0);
          bytes.fillRange(0, bytes.length, 0);
        }
      }
      if (!await temp.exists() || await temp.length() == 0) {
        throw const FormatException('ملف الفيديو بعد فك التشفير فارغ');
      }
      return temp.path;
    } catch (_) {
      if (await temp.exists()) await temp.delete();
      rethrow;
    } finally {
      if (!inputClosed) {
        try {
          await input.close();
        } catch (_) {}
      }
    }
  }

  Future<List<Map<String,dynamic>>> listAll({String? userUid}) async {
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

  Future<void> delete(String videoGuid, String section, {String? userUid}) async {
    _validate(section);
    if (!RegExp(r'^[A-Za-z0-9-]{12,100}$').hasMatch(videoGuid.trim())) return;
    final root = await getApplicationSupportDirectory();
    final dir = Directory('${root.path}/hy_academy_secure/$section');
    if (!await dir.exists()) return;
    for (final suffix in const <String>['.hyaes', '.json']) {
      final file = File('${dir.path}/$videoGuid$suffix');
      if (await file.exists()) await file.delete();
    }
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (name.startsWith('$videoGuid.') && name.endsWith('.mp4.part')) {
        await entity.delete();
      }
    }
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
    final root = await getApplicationSupportDirectory();
    final offlineRoot = Directory('${root.path}/hy_academy_secure');
    if (await offlineRoot.exists()) {
      final partialCutoff = DateTime.now().subtract(const Duration(days: 7));
      await for (final entity in offlineRoot.list(recursive: true, followLinks: false)) {
        if (entity is! File || !entity.path.endsWith('.mp4.part')) continue;
        try {
          final stat = await entity.stat();
          if (stat.modified.isBefore(partialCutoff)) await entity.delete();
        } catch (_) {
          // Best-effort cleanup; a failed cleanup must not block playback.
        }
      }
    }
  }

  Future<void> deletePlaybackTemp(String path) async {
    final file = File(path);
    final temp=await getTemporaryDirectory();
    if(file.path.startsWith('${temp.path}${Platform.pathSeparator}hy_play_') && await file.exists()) await file.delete();
  }
  VideoPlayerController controllerForPlayback(String path) =>
      VideoPlayerController.file(File(path));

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
    throw UnsupportedError('تنزيل المتصفح غير متاح في هذا النظام');
  }

  static void _validate(String section) { if(section!='university' && section!='training') throw ArgumentError.value(section,'section'); }
}
