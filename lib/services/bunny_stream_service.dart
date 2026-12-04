import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'offline_video_service.dart';
import 'progressive_video_cache_service.dart';

/// A validated playback URL and the server-side revision used to invalidate
/// local byte-range cache entries when an administrator replaces a video.
class BunnyPlaybackDetails {
  const BunnyPlaybackDetails({
    required this.url,
    required this.hlsCheckUrl,
    required this.cacheVersion,
  });

  final Uri url;
  final Uri hlsCheckUrl;
  final String cacheVersion;
}

class BunnyMediaMissingException implements Exception {
  const BunnyMediaMissingException(this.statusCode);
  final int statusCode;

  @override
  String toString() => 'الفيديو لم يعد موجوداً على Bunny (HTTP $statusCode).';
}


class BunnyAdminInvocationException implements Exception {
  const BunnyAdminInvocationException(
    this.message, {
    this.statusCode,
    this.networkFailure = false,
  });

  final String message;
  final int? statusCode;
  final bool networkFailure;

  bool get isTransient =>
      networkFailure ||
      statusCode == 408 ||
      statusCode == 429 ||
      (statusCode != null && statusCode! >= 500);

  @override
  String toString() => message;
}

/// Bunny Stream client. Administrative Bunny API operations are proxied
/// through the authenticated Supabase Edge Function; video bytes still upload
/// directly to Bunny over TUS using a short-lived server-generated signature.
class BunnyStreamService {
  BunnyStreamService({Dio? dio})
      : _dio = dio ?? Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(minutes: 10),
          receiveTimeout: const Duration(minutes: 5),
        ));

  final Dio _dio;
  static const String _tusEndpoint = 'https://video.bunnycdn.com/tusupload';
  static const String _adminFunctionName = 'bunny-admin';
  static const int _chunkBytes = 4 * 1024 * 1024;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) throw StateError('انتهت جلسة الدخول؛ سجّل الدخول من جديد');
    return user;
  }

  Future<void> _requireAdmin() async {
    final user = _requireUser();
    final snap = await _db.collection('users').doc(user.uid).get();
    final data = snap.data() ?? <String, dynamic>{};
    if (!snap.exists || (data['isAdmin'] != true && data['role'] != 'admin')) {
      throw StateError('هذه العملية متاحة لحساب الأدمن فقط');
    }
  }

  /// Calls the protected Edge Function with a Firebase ID token.
  /// Supabase's publishable key is supplied by the already initialized
  /// Supabase client; the per-request Authorization header is Firebase auth.
  Future<Map<String, dynamic>> _invokeBunnyAdmin(
    String action, {
    Map<String, dynamic> payload = const {},
  }) async {
    final user = _requireUser();
    final firebaseToken = await user.getIdToken();
    if (firebaseToken == null || firebaseToken.isEmpty) {
      throw StateError('تعذر الحصول على رمز تسجيل الدخول من Firebase. سجّل الدخول مجدداً.');
    }

    try {
      final response = await Supabase.instance.client.functions.invoke(
        _adminFunctionName,
        body: <String, dynamic>{'action': action, ...payload},
        headers: <String, String>{
          'Authorization': 'Bearer $firebaseToken',
        },
      );
      final data = response.data;
      if (data is Map) {
        final result = Map<String, dynamic>.from(data);
        if (result['success'] == false || result['error'] != null) {
          throw StateError((result['error'] ?? 'رفض خادم Bunny الطلب').toString());
        }
        return result;
      }
      throw StateError('أعاد خادم Bunny استجابة غير متوقعة.');
    } catch (error) {
      if (error is StateError) rethrow;
      final statusCode = _readFunctionStatusCode(error);
      final message = _readFunctionError(error);
      final lower = error.toString().toLowerCase();
      final networkFailure = statusCode == null && <String>[
        'socketexception',
        'failed host lookup',
        'connection refused',
        'connection reset',
        'connection aborted',
        'network is unreachable',
        'failed to fetch',
        'xmlhttprequest error',
        'timed out',
        'timeout',
        'clientexception',
      ].any(lower.contains);
      throw BunnyAdminInvocationException(
        'تعذر تنفيذ طلب Bunny عبر Supabase: $message',
        statusCode: statusCode,
        networkFailure: networkFailure,
      );
    }
  }

  int? _readFunctionStatusCode(Object error) {
    try {
      final dynamic value = error;
      final dynamic status = value.status;
      if (status is int) return status;
      final dynamic statusCode = value.statusCode;
      if (statusCode is int) return statusCode;
      final dynamic details = value.details;
      if (details is Map) {
        final nested = details['status'] ?? details['statusCode'];
        if (nested is int) return nested;
        if (nested is String) return int.tryParse(nested);
      }
    } catch (_) {
      // Some FunctionException versions expose different members.
    }
    final match = RegExp(r'(?:status|HTTP)[^0-9]{0,8}([1-5][0-9]{2})', caseSensitive: false)
        .firstMatch(error.toString());
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  String _readFunctionError(Object error) {
    try {
      final dynamic value = error;
      final details = value.details;
      if (details is Map) {
        final message = details['error'] ?? details['message'];
        if (message != null) return message.toString();
      }
      if (details is String && details.trim().isNotEmpty) return details.trim();
      final message = value.message;
      if (message is String && message.trim().isNotEmpty) return message.trim();
    } catch (_) {
      // Fall back to the exception string below.
    }
    return error.toString();
  }

  Future<Map<String, dynamic>> uploadVideo({
    required String fileName,
    required int length,
    required Stream<List<int>> Function() openRead,
    required String title,
    required String section,
    String courseId = 'draft',
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    _requireUser();
    _validateSection(section);
    if (length <= 0) throw StateError('ملف الفيديو فارغ');
    if (fileName.trim().isEmpty) throw ArgumentError('اسم ملف الفيديو فارغ');

    // The Edge Function creates the Bunny video and returns a short-lived
    // TUS signature. The Stream API key never enters the Flutter application.
    final uploadAuthorization = await _invokeBunnyAdmin(
      'createUpload',
      payload: <String, dynamic>{
        'title': title,
        'section': section,
      },
    );
    final guid = (uploadAuthorization['videoId'] ?? '').toString().trim();
    final uploadLibraryId = (uploadAuthorization['libraryId'] ?? '').toString().trim();
    final expiry = int.tryParse((uploadAuthorization['expirationTime'] ?? '').toString());
    final signature = (uploadAuthorization['signature'] ?? '').toString().trim();
    final returnedEndpoint = (uploadAuthorization['tusEndpoint'] ?? _tusEndpoint).toString();
    final endpointUri = Uri.tryParse(returnedEndpoint);
    if (guid.isEmpty || !RegExp(r'^\d+$').hasMatch(uploadLibraryId) ||
        expiry == null || signature.isEmpty || endpointUri == null ||
        endpointUri.scheme != 'https' || endpointUri.host != 'video.bunnycdn.com' ||
        endpointUri.path != '/tusupload') {
      throw FormatException('لم يُرجع خادم Bunny تصريح رفع TUS صالحاً.');
    }

    final assetRef = _db.collection('video_assets').doc(guid);
    await assetRef.set({
      'videoGuid': guid,
      'title': title,
      'section': section,
      'courseId': courseId,
      'status': 'uploading',
      'cacheVersion': DateTime.now().microsecondsSinceEpoch.toString(),
      'createdBy': _requireUser().uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    try {
      // Bunny validates this server-generated signature on the initial TUS
      // request and every subsequent PATCH. It expires according to the
      // expirationTime returned by bunny-admin.
      final tusAuthHeaders = <String, String>{
        'AuthorizationSignature': signature,
        'AuthorizationExpire': '$expiry',
        'VideoId': guid,
        'LibraryId': uploadLibraryId,
      };
      final mime = _mime(fileName);
      final metadata =
          'filetype ${base64Encode(utf8.encode(mime))},title ${base64Encode(utf8.encode(title))}';
      Response<dynamic> created;
      try {
        created = await _dio.post<dynamic>(
          endpointUri.toString(),
          data: null,
          options: Options(
            responseType: ResponseType.plain,
            headers: {
              ...tusAuthHeaders,
              'Tus-Resumable': '1.0.0',
              'Upload-Length': '$length',
              'Upload-Metadata': metadata,
              if (!kIsWeb) 'Content-Length': '0',
            },
            followRedirects: false,
            validateStatus: (status) => status == 201,
          ),
        );
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        final body = _readServerError(error.response?.data);
        if (status == 400) {
          throw StateError(
            'رفض Bunny طلب بدء الرفع (400). تحقق من Library ID ($uploadLibraryId) وصلاحية AuthorizationExpire التي أصدرها الخادم. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
          );
        }
        if (status == 401) {
          throw StateError(
            'رفض Bunny تصريح TUS المؤقت (401). أعد المحاولة بعد طلب تصريح رفع جديد من خادم HY Academy. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
          );
        }
        throw StateError(
          'تعذر بدء جلسة رفع Bunny${status == null ? '' : ' (HTTP $status)'}. ${body.isEmpty ? error.message ?? '' : body}',
        );
      }
      final location = created.headers.value('location');
      if (location == null || location.isEmpty) {
        throw StateError(kIsWeb
            ? 'لم يُرجع Bunny ترويسة Location؛ تحقق من سماح CORS بعرض Location للمتصفح.'
            : 'لم يُرجع Bunny رابط جلسة الرفع');
      }
      final uploadUri = endpointUri.resolve(location);
      var offset = 0;
      await for (final chunkBytes in _chunkStream(openRead(), _chunkBytes)) {
        if (cancelToken?.isCancelled ?? false) {
          throw DioException(
            requestOptions: RequestOptions(path: uploadUri.toString()),
            type: DioExceptionType.cancel,
            message: 'تم إلغاء رفع الفيديو',
          );
        }
        if (chunkBytes.isEmpty) continue;
        final chunkLength = chunkBytes.length;
        if (offset >= length || chunkLength > length - offset) {
          throw StateError(
            'تجاوز تدفق الملف Upload-Length: الموضع $offset، طول الجزء $chunkLength، والطول المعلن $length بايت.',
          );
        }
        final end = offset + chunkLength;
        Response<dynamic> response;
        try {
          response = await _dio.patch<dynamic>(
            uploadUri.toString(),
            data: chunkBytes,
            options: Options(
              responseType: ResponseType.plain,
              contentType: 'application/offset+octet-stream',
              headers: {
                ...tusAuthHeaders,
                'Tus-Resumable': '1.0.0',
                'Upload-Offset': '$offset',
                if (!kIsWeb) 'Content-Length': '$chunkLength',
              },
              followRedirects: false,
              validateStatus: (status) => status == 204,
            ),
            cancelToken: cancelToken,
            onSendProgress: (sent, total) {
              final absoluteSent = (offset + sent).clamp(0, length).toInt();
              onProgress?.call(absoluteSent, length);
            },
          );
        } on DioException catch (error) {
          final status = error.response?.statusCode;
          final body = _readServerError(error.response?.data);
          if (status == 400) {
            throw StateError(
              'رفض Bunny جزء رفع الفيديو (400) عند الموضع $offset من $length بايت. تحقق من Library ID ووقت الجهاز وتوقيع TUS وUpload-Offset. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
            );
          }
          if (status == 413) {
            throw StateError(
              'رفض Bunny جزء الرفع (413). أُرسل جزء بطول $chunkLength بايت ابتداءً من $offset، والطول المعلن $length بايت. راجع CORS وحجم الجزء وUpload-Length. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
            );
          }
          if (status == 401 || status == 403) {
            throw StateError(
              'رفض Bunny تصريح جزء الرفع (HTTP $status). تحقق من صلاحية توقيع TUS الذي أصدره الخادم. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
            );
          }
          throw StateError(
            'تعذر إرسال جزء الفيديو إلى Bunny${status == null ? '' : ' (HTTP $status)'}. ${body.isEmpty ? error.message ?? '' : body}',
          );
        }
        final next = int.tryParse(response.headers.value('upload-offset') ?? '');
        if (next == null || next != end || next > length) {
          throw StateError(
            'موضع الرفع الذي أعاده Bunny غير مطابق: المتوقع $end، والمستلم ${next ?? 'غير موجود'}. تم إيقاف الرفع لمنع تجاوز Upload-Length.${kIsWeb ? ' تحقق من CORS وإظهار ترويسة Upload-Offset للمتصفح.' : ''}',
          );
        }
        offset = next;
        onProgress?.call(offset.clamp(0, length).toInt(), length);
      }
      if (offset != length) {
        throw StateError(
          'انتهى تدفق الملف قبل اكتمال الرفع: تم إرسال $offset من $length بايت.',
        );
      }

      await assetRef.set({
        'status': 'uploaded',
        'bunnyStatus': 'upload_received',
        'uploadedAt': FieldValue.serverTimestamp(),
        'cacheVersion': DateTime.now().microsecondsSinceEpoch.toString(),
      }, SetOptions(merge: true));
      return {'videoGuid': guid, 'title': title, 'section': section};
    } catch (_) {
      await assetRef.set({'status': 'upload_failed'}, SetOptions(merge: true));
      rethrow;
    }
  }

  Future<void> linkVideosToCourse({
    required String courseId,
    required String section,
    required List<String> videoGuids,
  }) async {
    await _requireAdmin();
    _validateSection(section);
    if (courseId.trim().isEmpty || videoGuids.isEmpty) return;
    final collection = section == 'training' ? 'training_courses' : 'courses';
    final courseRef = _db.collection(collection).doc(courseId);
    final courseSnap = await courseRef.get();
    if (!courseSnap.exists) throw StateError('الكورس غير موجود عند ربط الفيديوهات');
    final course = courseSnap.data() ?? <String, dynamic>{};
    final actual = (course['lectures'] as List? ?? [])
        .map((item) => (item is Map ? item['videoGuid'] : '').toString())
        .where((guid) => guid.isNotEmpty).toSet();
    final unique = videoGuids.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    if (unique.length > 400) throw ArgumentError('لا يمكن ربط أكثر من 400 فيديو دفعة واحدة');
    if (unique.any((guid) => !actual.contains(guid))) {
      throw StateError('يوجد فيديو غير مضاف إلى محاضرات هذا الكورس');
    }
    final batch = _db.batch();
    for (final guid in unique) {
      batch.set(_db.collection('video_assets').doc(guid), {
        'videoGuid': guid,
        'courseId': courseId,
        'courseTitle': (course['title'] ?? '').toString(),
        'section': section,
        'linkedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> deleteVideo(String videoGuid) async {
    await _requireAdmin();
    final guid = videoGuid.trim();
    if (!RegExp(r'^[a-f0-9-]{20,80}$', caseSensitive: false).hasMatch(guid)) {
      throw ArgumentError.value(videoGuid, 'videoGuid');
    }
    final assetRef = _db.collection('video_assets').doc(guid);
    final assetSnap = await assetRef.get();
    final asset = assetSnap.data() ?? <String, dynamic>{};
    // Bunny deletion is performed server-side; the API secret never leaves
    // Supabase Secrets. Cleanup below only touches this app's Firestore/cache.
    await _invokeBunnyAdmin(
      'deleteVideo',
      payload: <String, dynamic>{'videoId': guid},
    );
    // Invalidate this device immediately after Bunny confirms deletion. Other
    // student devices validate the asset/course reference before using cache.
    try {
      await ProgressiveVideoCacheService().invalidate(guid);
    } catch (_) {
      // The current platform may not expose app-private filesystem storage.
    }
    try {
      await OfflineVideoService().deleteByGuidEverywhere(guid);
    } catch (_) {
      // Cloud deletion must not be blocked by a local-cache cleanup failure.
    }
    final courseId = (asset['courseId'] ?? '').toString();
    final section = (asset['section'] ?? '').toString();
    var foundLinkedCourse = false;
    if (courseId.isNotEmpty && (section == 'university' || section == 'training')) {
      final collection = section == 'training' ? 'training_courses' : 'courses';
      final courseRef = _db.collection(collection).doc(courseId);
      final courseSnap = await courseRef.get();
      if (courseSnap.exists) {
        final data = courseSnap.data() ?? <String, dynamic>{};
        final oldLectures = data['lectures'] as List? ?? [];
        final lectures = oldLectures
            .where((item) => item is! Map || (item['videoGuid'] ?? '').toString() != guid)
            .toList();
        if (lectures.length != oldLectures.length) {
          await courseRef.update({'lectures': lectures, 'updatedAt': FieldValue.serverTimestamp()});
        }
        foundLinkedCourse = true;
      }
    }
    // Legacy videos uploaded before direct indexing may not have courseId.
    // Deletion is rare, so perform a one-time compatibility scan only here.
    if (!foundLinkedCourse) {
      for (final collection in ['courses', 'training_courses']) {
        final snapshot = await _db.collection(collection).get();
        for (final doc in snapshot.docs) {
          final data = doc.data();
          final oldLectures = data['lectures'] as List? ?? [];
          final lectures = oldLectures
              .where((item) => item is! Map || (item['videoGuid'] ?? '').toString() != guid)
              .toList();
          if (lectures.length != oldLectures.length) {
            await doc.reference.update({'lectures': lectures, 'updatedAt': FieldValue.serverTimestamp()});
          }
        }
      }
    }
    await assetRef.delete();
  }

  Future<Uri> getPlaybackUrl(
    String videoGuid, {
    Duration validity = const Duration(hours: 2),
    String format = 'hls',
    String? userUid,
  }) async {
    final details = await getPlaybackDetails(
      videoGuid,
      validity: validity,
      format: format,
      userUid: userUid,
    );
    return details.url;
  }

  /// Requests a short-lived, directory-scoped CDN URL from the secure
  /// Supabase Edge Function. Neither the Bunny Stream API key nor the CDN
  /// Token Authentication key is stored in this Flutter application.
  Future<BunnyPlaybackDetails> getPlaybackDetails(
    String videoGuid, {
    Duration validity = const Duration(hours: 2),
    String format = 'hls',
    String? userUid,
  }) async {
    final guid = videoGuid.trim();
    if (!RegExp(r'^[a-f0-9-]{20,80}$', caseSensitive: false).hasMatch(guid)) {
      throw ArgumentError.value(videoGuid, 'videoGuid', 'معرّف فيديو غير صالح');
    }
    final normalizedFormat = format.toLowerCase() == 'mp4' ? 'mp4' : 'hls';
    final seconds = validity.inSeconds.clamp(60, 3600).toInt();
    final result = await _invokeBunnyAdmin(
      'signPlaybackUrl',
      payload: <String, dynamic>{
        'videoGuid': guid,
        'userUid': (userUid ?? _requireUser().uid).trim(),
        'format': normalizedFormat,
        'validitySeconds': seconds,
      },
    );

    final playbackUrl = Uri.tryParse((result['url'] ?? '').toString());
    final checkUrl = Uri.tryParse((result['hlsCheckUrl'] ?? '').toString());
    final revision = (result['cacheVersion'] ?? '').toString().trim();
    if (playbackUrl == null || checkUrl == null || revision.isEmpty ||
        playbackUrl.scheme != 'https' ||
        playbackUrl.host != 'vz-24a7540d-e3b.b-cdn.net' ||
        checkUrl.scheme != 'https' ||
        checkUrl.host != 'vz-24a7540d-e3b.b-cdn.net') {
      throw FormatException('أعاد خادم Bunny رابط تشغيل غير صالح.');
    }

    return BunnyPlaybackDetails(
      url: playbackUrl,
      hlsCheckUrl: checkUrl,
      cacheVersion: revision,
    );
  }

  /// Fetches only the small HLS manifest (not media segments) to verify the
  /// remote Bunny asset still exists before serving a complete local download.
  Future<void> verifyRemoteMedia(Uri hlsPlaylistUrl) async {
    try {
      final response = await _dio.get<String>(
        hlsPlaylistUrl.toString(),
        options: Options(
          responseType: ResponseType.plain,
          followRedirects: true,
          receiveTimeout: const Duration(seconds: 10),
          headers: const {'Accept': 'application/vnd.apple.mpegurl,*/*'},
          validateStatus: (status) => status == 200,
        ),
      );
      final body = (response.data ?? '').trimLeft();
      if (!body.startsWith('#EXTM3U')) {
        throw StateError('لم يُرجع Bunny قائمة HLS صالحة للتحقق من الفيديو.');
      }
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 410) {
        throw BunnyMediaMissingException(status!);
      }
      rethrow;
    }
  }

  Stream<Uint8List> _chunkStream(Stream<List<int>> source, int chunkSize) async* {
    final pending = BytesBuilder(copy: false);
    await for (final part in source) {
      var cursor = 0;
      while (cursor < part.length) {
        final available = chunkSize - pending.length;
        final take = available < part.length - cursor ? available : part.length - cursor;
        pending.add(part.sublist(cursor, cursor + take));
        cursor += take;
        if (pending.length == chunkSize) {
          yield pending.takeBytes();
        }
      }
    }
    if (pending.length > 0) yield pending.takeBytes();
  }

  String _readServerError(dynamic data) {
    if (data == null) return '';
    if (data is String) return data.trim();
    if (data is Map) {
      final message = data['message'] ?? data['error'] ?? data['title'] ?? data;
      return message.toString();
    }
    return data.toString();
  }

  static String _mime(String path) {
    final ext = path.toLowerCase().split('.').last;
    const types = {
      'mp4': 'video/mp4', 'mov': 'video/quicktime', 'm4v': 'video/x-m4v',
      'mkv': 'video/x-matroska', 'webm': 'video/webm', 'avi': 'video/x-msvideo',
    };
    return types[ext] ?? 'application/octet-stream';
  }

  static void _validateSection(String section) {
    if (section != 'university' && section != 'training') throw ArgumentError.value(section, 'section');
  }
}
