import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

/// A byte-range HTTP proxy for Bunny MP4 playback.
///
/// The media player requests only the byte ranges it needs. Each range is
/// fetched from Bunny once and stored in app-private storage. Re-opening the
/// same video serves existing ranges locally and fetches only missing ranges.
/// Cache entries expire 30 days after the first playback/cache session is created.
class ProgressiveVideoCacheService {
  ProgressiveVideoCacheService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(minutes: 3),
              sendTimeout: const Duration(seconds: 30),
            ));

  static const int chunkBytes = 1024 * 1024;
  static const Duration cacheTtl = Duration(days: 30);
  static const String _rootName = 'hy_academy_bunny_stream_cache';

  final Dio _dio;
  final Map<int, Future<File>> _inFlightChunks = <int, Future<File>>{};

  HttpServer? _server;
  StreamSubscription<HttpRequest>? _serverSubscription;
  Directory? _cacheDirectory;
  Uri? _sourceUri;
  Future<Uri> Function()? _refreshSource;
  String? _videoGuid;
  String? _routeToken;
  int? _totalBytes;

  Future<Uri> open({
    required String videoGuid,
    required String cacheVersion,
    Uri? sourceUrl,
    Future<Uri> Function()? refreshSource,
  }) async {
    _validateGuid(videoGuid);
    await cleanupExpired();

    _videoGuid = videoGuid;
    _sourceUri = sourceUrl;
    _refreshSource = refreshSource;
    final root = await getApplicationSupportDirectory();
    final base = Directory('${root.path}/$_rootName');
    await base.create(recursive: true);
    _cacheDirectory = Directory('${base.path}/$videoGuid');

    var manifest = await _readManifest();
    Map<String, dynamic>? remoteInfo;
    if (sourceUrl != null) {
      // A metadata-only HEAD/range probe detects a Bunny-side deletion or
      // replacement without downloading the MP4 body again. Refresh an
      // expired CDN token once; a confirmed 404/410 invalidates cached bytes.
      try {
        remoteInfo = await _resolveRemoteInfo(sourceUrl)
            .timeout(const Duration(seconds: 6));
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if (status == 404 || status == 410) {
          await invalidate(videoGuid);
          throw StateError('الفيديو لم يعد موجوداً على Bunny؛ تم إبطال النسخة المحلية.');
        }
        if ((status == 401 || status == 403) && _refreshSource != null) {
          final renewed = await _renewSource();
          try {
            remoteInfo = await _resolveRemoteInfo(renewed)
                .timeout(const Duration(seconds: 6));
          } on DioException catch (renewError) {
            final renewedStatus = renewError.response?.statusCode;
            if (renewedStatus == 404 || renewedStatus == 410) {
              await invalidate(videoGuid);
              throw StateError('الفيديو لم يعد موجوداً على Bunny؛ تم إبطال النسخة المحلية.');
            }
            rethrow;
          }
        } else {
          rethrow;
        }
      }
    }

    if (manifest != null) {
      final savedVersion = (manifest['cacheVersion'] ?? '').toString();
      final expiresAt = DateTime.tryParse((manifest['expiresAt'] ?? '').toString());
      final savedLength = int.tryParse((manifest['totalBytes'] ?? '').toString());
      final remoteLength = int.tryParse((remoteInfo?['totalBytes'] ?? '').toString());
      final savedEtag = (manifest['remoteEtag'] ?? '').toString();
      final remoteEtag = (remoteInfo?['remoteEtag'] ?? '').toString();
      final savedModified = (manifest['remoteLastModified'] ?? '').toString();
      final remoteModified = (remoteInfo?['remoteLastModified'] ?? '').toString();
      final remoteChanged = remoteInfo != null &&
          ((savedLength != null && remoteLength != null && savedLength != remoteLength) ||
              (savedEtag.isNotEmpty && remoteEtag.isNotEmpty && savedEtag != remoteEtag) ||
              (savedModified.isNotEmpty && remoteModified.isNotEmpty && savedModified != remoteModified));
      if (savedVersion != cacheVersion ||
          expiresAt == null ||
          !expiresAt.isAfter(DateTime.now()) ||
          remoteChanged) {
        await invalidate(videoGuid);
        _cacheDirectory = Directory('${base.path}/$videoGuid');
        manifest = null;
      }
    }

    if (manifest == null) {
      if (sourceUrl == null || remoteInfo == null) {
        throw StateError('لا توجد نسخة فيديو مخزنة صالحة للاستخدام دون اتصال');
      }
      await _cacheDirectory!.create(recursive: true);
      _totalBytes = int.parse(remoteInfo['totalBytes'].toString());
      await _writeManifest(<String, dynamic>{
        'videoGuid': videoGuid,
        'cacheVersion': cacheVersion,
        'totalBytes': _totalBytes,
        'chunkBytes': chunkBytes,
        'remoteEtag': remoteInfo['remoteEtag'] ?? '',
        'remoteLastModified': remoteInfo['remoteLastModified'] ?? '',
        'createdAt': DateTime.now().toIso8601String(),
        'lastAccessAt': DateTime.now().toIso8601String(),
        'expiresAt': DateTime.now().add(cacheTtl).toIso8601String(),
      });
    } else {
      _totalBytes = int.tryParse((manifest['totalBytes'] ?? '').toString());
      if (_totalBytes == null || _totalBytes! <= 0) {
        await invalidate(videoGuid);
        _cacheDirectory = Directory('${base.path}/$videoGuid');
        if (sourceUrl == null || remoteInfo == null) {
          throw StateError('بيانات الكاش المحلي للفيديو تالفة');
        }
        await _cacheDirectory!.create(recursive: true);
        _totalBytes = int.parse(remoteInfo['totalBytes'].toString());
        await _writeManifest(<String, dynamic>{
          'videoGuid': videoGuid,
          'cacheVersion': cacheVersion,
          'totalBytes': _totalBytes,
          'chunkBytes': chunkBytes,
          'remoteEtag': remoteInfo['remoteEtag'] ?? '',
          'remoteLastModified': remoteInfo['remoteLastModified'] ?? '',
          'createdAt': DateTime.now().toIso8601String(),
          'lastAccessAt': DateTime.now().toIso8601String(),
          'expiresAt': DateTime.now().add(cacheTtl).toIso8601String(),
        });
      } else {
        if (remoteInfo != null) {
          manifest['remoteEtag'] = remoteInfo['remoteEtag'] ?? manifest['remoteEtag'] ?? '';
          manifest['remoteLastModified'] = remoteInfo['remoteLastModified'] ?? manifest['remoteLastModified'] ?? '';
        }
        await _writeManifest(manifest);
        await _touchManifest();
      }
    }

    if (_server != null) await close();
    _routeToken = _randomToken();
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _serverSubscription = _server!.listen((request) {
      unawaited(_handleRequest(request));
    });
    return Uri.parse(
      'http://localhost:${_server!.port}/$_routeToken/video.mp4',
    );
  }

  Future<Map<String, dynamic>> _resolveRemoteInfo(Uri source) async {
    String etag = '';
    String lastModified = '';
    int? totalBytes;
    try {
      final head = await _dio.head<dynamic>(
        source.toString(),
        options: Options(
          followRedirects: true,
          headers: const {'Accept-Encoding': 'identity'},
          validateStatus: (status) => status != null && status >= 200 && status < 400,
        ),
      );
      totalBytes = int.tryParse(head.headers.value(Headers.contentLengthHeader) ?? '');
      etag = head.headers.value('etag') ?? '';
      lastModified = head.headers.value('last-modified') ?? '';
      if (totalBytes != null && totalBytes > 0) {
        return <String, dynamic>{
          'totalBytes': totalBytes,
          'remoteEtag': etag,
          'remoteLastModified': lastModified,
        };
      }
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      // Do not hide a missing media object or expired signed token behind a
      // fallback request; the caller must invalidate or refresh deliberately.
      if (status == 401 || status == 403 || status == 404 || status == 410) rethrow;
      // Other servers may not implement HEAD; use a one-byte range probe.
    } catch (_) {
      // Some CDN configurations do not answer HEAD; use a one-byte range probe.
    }

    final probe = await _dio.get<ResponseBody>(
      source.toString(),
      options: Options(
        responseType: ResponseType.stream,
        followRedirects: true,
        headers: const {
          'Range': 'bytes=0-0',
          'Accept-Encoding': 'identity',
        },
        validateStatus: (status) => status == 200 || status == 206,
      ),
    );
    final contentRange = probe.headers.value('content-range') ?? '';
    final total = RegExp(r'/([0-9]+)$').firstMatch(contentRange)?.group(1);
    totalBytes = probe.statusCode == 206
        ? int.tryParse(total ?? '')
        : int.tryParse(probe.headers.value(Headers.contentLengthHeader) ?? '');
    etag = probe.headers.value('etag') ?? etag;
    lastModified = probe.headers.value('last-modified') ?? lastModified;
    // Cancel the probe body immediately. In particular, do not download an
    // entire MP4 into memory if a proxy ignores Range and responds with 200.
    final probeStream = probe.data?.stream;
    if (probeStream != null) {
      final subscription = probeStream.listen((_) {});
      await subscription.cancel();
    }
    if (totalBytes != null && totalBytes > 0) {
      return <String, dynamic>{
        'totalBytes': totalBytes,
        'remoteEtag': etag,
        'remoteLastModified': lastModified,
      };
    }
    throw StateError('لم يستطع Bunny إرجاع طول ملف MP4؛ تأكد من تفعيل دعم Range Requests.');
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final expectedPath = '/$_routeToken/video.mp4';
    if (request.uri.path != expectedPath || _totalBytes == null) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    if (request.method != 'GET' && request.method != 'HEAD') {
      request.response.statusCode = HttpStatus.methodNotAllowed;
      request.response.headers.set('Allow', 'GET, HEAD');
      await request.response.close();
      return;
    }

    final total = _totalBytes!;
    var start = 0;
    var end = total - 1;
    final rangeHeader = request.headers.value('range');
    var partial = false;
    if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
      final match = RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(rangeHeader.trim());
      if (match == null || (match.group(1)!.isEmpty && match.group(2)!.isEmpty)) {
        request.response.statusCode = 416;
        request.response.headers.set('content-range', 'bytes */$total');
        await request.response.close();
        return;
      }
      final first = match.group(1)!;
      final last = match.group(2)!;
      if (first.isEmpty) {
        final suffix = int.tryParse(last) ?? 0;
        if (suffix <= 0) {
          request.response.statusCode = 416;
          request.response.headers.set('content-range', 'bytes */$total');
          await request.response.close();
          return;
        }
        start = max(0, total - suffix).toInt();
      } else {
        start = int.tryParse(first) ?? total;
        end = last.isEmpty ? total - 1 : (int.tryParse(last) ?? -1);
      }
      if (start >= total || end < start || end < 0) {
        request.response.statusCode = 416;
        request.response.headers.set('content-range', 'bytes */$total');
        await request.response.close();
        return;
      }
      end = min(end, total - 1).toInt();
      partial = true;
    }

    final response = request.response;
    response.statusCode = partial ? HttpStatus.partialContent : HttpStatus.ok;
    response.headers.set('content-type', 'video/mp4');
    response.headers.set('accept-ranges', 'bytes');
    response.headers.set('content-length', '${end - start + 1}');
    response.headers.set('cache-control', 'no-store');
    response.headers.set('access-control-allow-origin', '*');
    if (partial) response.headers.set('content-range', 'bytes $start-$end/$total');
    if (request.method == 'HEAD') {
      await response.close();
      return;
    }

    try {
      var cursor = start;
      while (cursor <= end) {
        final index = cursor ~/ chunkBytes;
        final chunkFile = await _ensureChunk(index);
        final chunkStart = index * chunkBytes;
        final chunkEnd = min(chunkStart + chunkBytes, total).toInt() - 1;
        final sliceStart = cursor - chunkStart;
        final sliceEndExclusive = min(end, chunkEnd).toInt() - chunkStart + 1;
        final bytes = await chunkFile.openRead(sliceStart, sliceEndExclusive).fold<BytesBuilder>(
          BytesBuilder(copy: false),
          (builder, part) => builder..add(part),
        );
        final output = bytes.takeBytes();
        response.add(output);
        cursor += output.length;
        if (output.isEmpty) throw StateError('جزء مخزن للفيديو فارغ أو غير مكتمل');
      }
      await response.close();
    } on SocketException {
      // The player may cancel a range request after it has enough buffered data.
      try {
        await response.close();
      } catch (_) {}
    } catch (error) {
      try {
        response.statusCode = HttpStatus.badGateway;
        response.headers.set('content-type', 'text/plain; charset=utf-8');
        response.write('Video range request failed: $error');
        await response.close();
      } catch (_) {}
    }
  }

  Future<File> _ensureChunk(int index) async {
    final directory = _cacheDirectory;
    final total = _totalBytes;
    if (directory == null || total == null) throw StateError('خدمة كاش الفيديو غير مهيأة');
    final start = index * chunkBytes;
    if (start >= total) throw RangeError('رقم جزء الفيديو خارج حدود الملف: $index');
    final endExclusive = min(start + chunkBytes, total).toInt();
    final expectedLength = endExclusive - start;
    final file = File('${directory.path}/${index.toString().padLeft(8, '0')}.bin');
    if (await file.exists() && await file.length() == expectedLength) {
      await _touchManifest();
      return file;
    }

    final pending = _inFlightChunks[index];
    if (pending != null) return pending;
    final future = _fetchChunk(index, start, endExclusive - 1, expectedLength, file);
    _inFlightChunks[index] = future;
    try {
      return await future;
    } finally {
      _inFlightChunks.remove(index);
    }
  }

  Future<File> _fetchChunk(
    int index,
    int start,
    int end,
    int expectedLength,
    File target,
  ) async {
    Future<Response<List<int>>> request(Uri source) => _dio.get<List<int>>(
          source.toString(),
          options: Options(
            responseType: ResponseType.bytes,
            followRedirects: true,
            receiveTimeout: const Duration(minutes: 3),
            headers: {
              'Range': 'bytes=$start-$end',
              'Accept-Encoding': 'identity',
            },
            validateStatus: (status) => status == 200 || status == 206,
          ),
        );

    var source = await _currentSource();
    Response<List<int>> response;
    try {
      response = await request(source);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 410) {
        final guid = _videoGuid;
        if (guid != null) await invalidate(guid);
        throw StateError('حُذف الفيديو من Bunny أثناء المشاهدة؛ تم إبطال الكاش المحلي.');
      }
      if (status != 401 && status != 403) rethrow;
      source = await _renewSource();
      try {
        response = await request(source);
      } on DioException catch (renewError) {
        final renewedStatus = renewError.response?.statusCode;
        if (renewedStatus == 404 || renewedStatus == 410) {
          final guid = _videoGuid;
          if (guid != null) await invalidate(guid);
          throw StateError('الفيديو لم يعد متاحاً على Bunny؛ تم إبطال الكاش المحلي.');
        }
        rethrow;
      }
    }

    if (response.statusCode != 206) {
      throw StateError('خادم الفيديو لم يقبل طلب النطاق الجزئي (HTTP ${response.statusCode}).');
    }
    final contentRange = response.headers.value('content-range') ?? '';
    final parsedRange = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$').firstMatch(contentRange);
    if (parsedRange == null) {
      throw StateError('لم يُرجع Bunny ترويسة Content-Range صالحة للجزء المطلوب.');
    }
    final returnedStart = int.tryParse(parsedRange.group(1)!);
    final returnedEnd = int.tryParse(parsedRange.group(2)!);
    final returnedTotal = int.tryParse(parsedRange.group(3)!);
    if (returnedStart != start || returnedEnd != end || returnedTotal != _totalBytes) {
      throw StateError('أعاد Bunny نطاق فيديو مختلفاً عن النطاق المطلوب.');
    }
    final bytes = Uint8List.fromList(response.data ?? const <int>[]);
    if (bytes.length != expectedLength) {
      throw StateError('حجم الجزء المستلم (${bytes.length}) لا يطابق المطلوب ($expectedLength).');
    }
    final temporary = File('${target.path}.tmp');
    await temporary.writeAsBytes(bytes, flush: true);
    if (await target.exists()) await target.delete();
    await temporary.rename(target.path);
    await _touchManifest();
    return target;
  }

  Future<Uri> _currentSource() async {
    if (_sourceUri != null) return _sourceUri!;
    return _renewSource();
  }

  Future<Uri> _renewSource() async {
    final refresh = _refreshSource;
    if (refresh == null) throw SocketException('لا يوجد اتصال متاح لاستكمال الجزء غير المخزن من الفيديو');
    final source = await refresh();
    _sourceUri = source;
    return source;
  }

  Future<Map<String, dynamic>?> _readManifest() async {
    final file = File('${_cacheDirectory!.path}/manifest.json');
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeManifest(Map<String, dynamic> data) async {
    final directory = _cacheDirectory;
    if (directory == null) return;
    await directory.create(recursive: true);
    final file = File('${directory.path}/manifest.json');
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(data), flush: true);
    if (await file.exists()) await file.delete();
    await temporary.rename(file.path);
  }

  Future<void> _touchManifest() async {
    final manifest = await _readManifest();
    if (manifest == null) return;
    // Keep the 30-day deadline anchored to the first playback/cache session.
    // Replaying a file refreshes access metadata only; it never extends expiry.
    manifest['lastAccessAt'] = DateTime.now().toIso8601String();
    await _writeManifest(manifest);
  }

  Future<String?> existingCacheVersion(String videoGuid) async {
    _validateGuid(videoGuid);
    final root = await getApplicationSupportDirectory();
    final file = File('${root.path}/$_rootName/$videoGuid/manifest.json');
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) return null;
      final data = Map<String, dynamic>.from(decoded);
      final expires = DateTime.tryParse((data['expiresAt'] ?? '').toString());
      if (expires == null || !expires.isAfter(DateTime.now())) {
        await invalidate(videoGuid);
        return null;
      }
      return (data['cacheVersion'] ?? '').toString();
    } catch (_) {
      await invalidate(videoGuid);
      return null;
    }
  }

  Future<void> close() async {
    final subscription = _serverSubscription;
    _serverSubscription = null;
    if (subscription != null) await subscription.cancel();
    await _server?.close(force: true);
    _server = null;
    _routeToken = null;
  }

  Future<void> invalidate(String videoGuid) async {
    _validateGuid(videoGuid);
    final root = await getApplicationSupportDirectory();
    final directory = Directory('${root.path}/$_rootName/$videoGuid');
    if (await directory.exists()) await directory.delete(recursive: true);
    if (_videoGuid == videoGuid) {
      _totalBytes = null;
      _sourceUri = null;
      _cacheDirectory = null;
    }
  }

  Future<void> cleanupExpired() async {
    final root = await getApplicationSupportDirectory();
    final base = Directory('${root.path}/$_rootName');
    if (!await base.exists()) return;
    final now = DateTime.now();
    await for (final entity in base.list(followLinks: false)) {
      if (entity is! Directory) continue;
      final manifestFile = File('${entity.path}/manifest.json');
      try {
        if (!await manifestFile.exists()) {
          await entity.delete(recursive: true);
          continue;
        }
        final decoded = jsonDecode(await manifestFile.readAsString());
        final data = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
        final expires = DateTime.tryParse((data['expiresAt'] ?? '').toString());
        if (expires == null || !expires.isAfter(now)) {
          await entity.delete(recursive: true);
        }
      } catch (_) {
        try {
          await entity.delete(recursive: true);
        } catch (_) {}
      }
    }
  }

  String _randomToken() => List<int>.generate(24, (_) => Random.secure().nextInt(256))
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join();

  static void _validateGuid(String value) {
    if (!RegExp(r'^[A-Za-z0-9-]{12,100}$').hasMatch(value.trim())) {
      throw ArgumentError.value(value, 'videoGuid');
    }
  }
}
