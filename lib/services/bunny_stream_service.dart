import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Bunny Stream direct integration. No Cloud Run or additional backend.
/// IMPORTANT: dart-define values are extractable from a distributed app.
class BunnyStreamService {
  BunnyStreamService({Dio? dio})
      : _dio = dio ?? Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(minutes: 10),
          receiveTimeout: const Duration(minutes: 5),
        ));

  final Dio _dio;
  static const String _libraryId = String.fromEnvironment(
    'BUNNY_STREAM_LIBRARY_ID',
    defaultValue: '828001',
  );
  static const String _cdnHost = 'vz-24a7540d-e3b.b-cdn.net';
  static const String _streamApiKey = String.fromEnvironment('BUNNY_STREAM_API_KEY');
  static const String _cdnTokenKey = String.fromEnvironment('BUNNY_CDN_TOKEN_AUTH_KEY');
  static const String _tusEndpoint = 'https://video.bunnycdn.com/tusupload';
  static const int _chunkBytes = 8 * 1024 * 1024;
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

  Map<String, String> _bunnyHeaders() {
    if (_streamApiKey.trim().isEmpty) {
      throw StateError('مفتاح Bunny غير مضبوط. أضفه عند بناء التطبيق باسم BUNNY_STREAM_API_KEY');
    }
    return {'AccessKey': _streamApiKey, 'Accept': 'application/json'};
  }

  Future<Map<String, dynamic>> uploadVideo({
    required File file,
    required String title,
    required String section,
    String courseId = 'draft',
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    await _requireAdmin();
    _validateSection(section);
    if (_libraryId.trim().isEmpty || !RegExp(r'^\d+$').hasMatch(_libraryId.trim())) {
      throw StateError('معرّف مكتبة Bunny غير صالح. اضبط BUNNY_STREAM_LIBRARY_ID كرقم مكتبة Stream.');
    }
    if (!await file.exists()) throw FileSystemException('ملف الفيديو غير موجود', file.path);
    final length = await file.length();
    if (length <= 0) throw StateError('ملف الفيديو فارغ');

    Response<dynamic> create;
    try {
      create = await _dio.post<dynamic>(
        'https://video.bunnycdn.com/library/${_libraryId.trim()}/videos',
        data: {'title': title},
        options: Options(
          headers: {..._bunnyHeaders(), 'Content-Type': 'application/json'},
        ),
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final body = _readServerError(error.response?.data);
      if (status == 400) {
        throw StateError(
          'رفض Bunny إنشاء سجل الفيديو (400). تحقق من Library ID وصلاحية مفتاح Stream واسم المكتبة. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
        );
      }
      if (status == 401 || status == 403) {
        throw StateError(
          'رفض Bunny صلاحيات إنشاء الفيديو (HTTP $status). استخدم مفتاح Stream API من المكتبة نفسها وليس مفتاح القراءة فقط. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
        );
      }
      throw StateError(
        'تعذر إنشاء سجل الفيديو في Bunny${status == null ? '' : ' (HTTP $status)'}. ${body.isEmpty ? error.message ?? '' : body}',
      );
    }
    final guid = (create.data is Map ? create.data['guid'] : null)?.toString() ?? '';
    if (guid.isEmpty) {
      throw FormatException('لم يُرجع Bunny معرّف الفيديو. ${_readServerError(create.data)}');
    }

    final assetRef = _db.collection('video_assets').doc(guid);
    await assetRef.set({
      'videoGuid': guid,
      'title': title,
      'section': section,
      'courseId': courseId,
      'status': 'uploading',
      'createdBy': _requireUser().uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    try {
      // Keep upload authorization valid long enough for very slow student/admin
      // connections; Bunny validates this expiry on every TUS request.
      final expiry = (DateTime.now().millisecondsSinceEpoch ~/ 1000) +
          const Duration(days: 7).inSeconds;
      final signature = sha256
          .convert(utf8.encode('${_libraryId.trim()}$_streamApiKey$expiry$guid'))
          .toString();
      // Bunny expects the same upload credentials on every TUS request, not
      // only on the initial POST that creates the upload resource.
      final tusAuthHeaders = <String, String>{
        'AuthorizationSignature': signature,
        'AuthorizationExpire': '$expiry',
        'VideoId': guid,
        'LibraryId': _libraryId.trim(),
      };
      final mime = _mime(file.path);
      final metadata =
          'filetype ${base64Encode(utf8.encode(mime))},title ${base64Encode(utf8.encode(title))}';
      Response<dynamic> created;
      try {
        created = await _dio.post<dynamic>(
          _tusEndpoint,
          data: null,
          options: Options(
            responseType: ResponseType.plain,
            headers: {
              ...tusAuthHeaders,
              'Tus-Resumable': '1.0.0',
              'Upload-Length': '$length',
              'Upload-Metadata': metadata,
              'Content-Length': '0',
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
            'رفض Bunny طلب بدء الرفع (400). تحقق من Library ID (${_libraryId.trim()}) ووقت الجهاز وصلاحية AuthorizationExpire. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
          );
        }
        if (status == 401) {
          throw StateError(
            'رفض Bunny المصادقة (401). تحقق من أن BUNNY_STREAM_API_KEY هو مفتاح Stream الخاص بالمكتبة نفسها. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
          );
        }
        throw StateError(
          'تعذر بدء جلسة رفع Bunny${status == null ? '' : ' (HTTP $status)'}. ${body.isEmpty ? error.message ?? '' : body}',
        );
      }
      final location = created.headers.value('location');
      if (location == null || location.isEmpty) throw StateError('لم يُرجع Bunny رابط جلسة الرفع');
      final uploadUri = Uri.parse(_tusEndpoint).resolve(location);
      var offset = 0;
      while (offset < length) {
        if (cancelToken?.isCancelled ?? false) {
          throw DioException(
            requestOptions: RequestOptions(path: uploadUri.toString()),
            type: DioExceptionType.cancel,
            message: 'تم إلغاء رفع الفيديو',
          );
        }
        final end = (offset + _chunkBytes).clamp(0, length).toInt();
        final chunkLength = end - offset;
        final chunk = await file.openRead(offset, end).fold<List<int>>(<int>[], (all, part) => all..addAll(part));
        Response<dynamic> response;
        try {
          response = await _dio.patch<dynamic>(
            uploadUri.toString(),
            data: chunk,
            options: Options(
              responseType: ResponseType.plain,
              contentType: 'application/offset+octet-stream',
              headers: {
                ...tusAuthHeaders,
                'Tus-Resumable': '1.0.0',
                'Upload-Offset': '$offset',
                'Content-Length': '$chunkLength',
              },
              followRedirects: false,
              validateStatus: (status) => status == 204,
            ),
            cancelToken: cancelToken,
            onSendProgress: (sent, total) => onProgress?.call(offset + sent, length),
          );
        } on DioException catch (error) {
          final status = error.response?.statusCode;
          final body = _readServerError(error.response?.data);
          if (status == 400) {
            throw StateError(
              'رفض Bunny جزء رفع الفيديو (400) عند الموضع $offset من $length بايت. تحقق من Library ID ووقت الجهاز وتوقيع TUS وUpload-Offset. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
            );
          }
          if (status == 401 || status == 403) {
            throw StateError(
              'رفض Bunny مصادقة جزء الرفع (HTTP $status). تحقق من مفتاح Stream API وتوقيع TUS. رد الخادم: ${body.isEmpty ? 'بدون تفاصيل' : body}',
            );
          }
          throw StateError(
            'تعذر إرسال جزء الفيديو إلى Bunny${status == null ? '' : ' (HTTP $status)'}. ${body.isEmpty ? error.message ?? '' : body}',
          );
        }
        final next = int.tryParse(response.headers.value('upload-offset') ?? '');
        offset = next ?? end;
        if (offset < end || offset > length) throw StateError('أعاد Bunny موضع رفع غير صالح');
        onProgress?.call(offset, length);
      }

      final check = await _dio.get(
        'https://video.bunnycdn.com/library/${_libraryId.trim()}/videos/$guid',
        options: Options(headers: _bunnyHeaders()),
      );
      await assetRef.set({
        'status': 'uploaded',
        'bunnyStatus': check.data is Map ? check.data['status'] : null,
        'uploadedAt': FieldValue.serverTimestamp(),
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
    await _dio.delete(
      'https://video.bunnycdn.com/library/$_libraryId/videos/${Uri.encodeComponent(guid)}',
      options: Options(headers: _bunnyHeaders(), validateStatus: (status) => status == 200 || status == 204 || status == 404),
    );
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
    Duration validity = const Duration(minutes: 20),
    String format = 'hls',
    String? userUid,
  }) async {
    final user = _requireUser();
    if (_cdnTokenKey.isEmpty) {
      throw StateError('مفتاح Bunny CDN Token Authentication غير مضبوط باسم BUNNY_CDN_TOKEN_AUTH_KEY');
    }
    final guid = videoGuid.trim();
    final assetSnap = await _db.collection('video_assets').doc(guid).get();
    if (!assetSnap.exists) {
      throw StateError('هذا الفيديو غير مفهرس بعد. افتح الكورس من لوحة الأدمن واحفظه مجدداً لربط الفيديو.');
    }
    final asset = assetSnap.data() ?? <String, dynamic>{};
    final section = (asset['section'] ?? '').toString();
    final courseId = (asset['courseId'] ?? '').toString();
    if (courseId.isEmpty || (section != 'university' && section != 'training')) {
      throw StateError('بيانات ربط الفيديو بالكورس غير مكتملة');
    }
    final collection = section == 'training' ? 'training_courses' : 'courses';
    final courseSnap = await _db.collection(collection).doc(courseId).get();
    if (!courseSnap.exists) throw StateError('الكورس المرتبط بالفيديو غير موجود');
    final course = courseSnap.data() ?? <String, dynamic>{};
    final existsInCourse = (course['lectures'] as List? ?? []).any(
      (item) => item is Map && (item['videoGuid'] ?? '').toString() == guid,
    );
    if (!existsInCourse) throw StateError('الفيديو لم يعد جزءاً من هذا الكورس');

    final userSnap = await _db.collection('users').doc(user.uid).get();
    final userData = userSnap.data() ?? <String, dynamic>{};
    final isAdmin = userSnap.exists && (userData['isAdmin'] == true || userData['role'] == 'admin');
    if (!isAdmin) {
      final unlocks = course['unlockedUsers'] as Map? ?? const {};
      final unlock = unlocks[userUid ?? user.uid] ?? unlocks[user.uid];
      if (!_isUnlockActive(unlock)) throw StateError('لا تملك اشتراكاً فعالاً في هذا الكورس');
    }

    final seconds = validity.inSeconds.clamp(60, 3600);
    final pathPrefix = '/$guid/';
    final path = format == 'mp4' ? '${pathPrefix}play_720p.mp4' : '${pathPrefix}playlist.m3u8';
    final expires = (DateTime.now().millisecondsSinceEpoch ~/ 1000) + seconds;
    final tokenPath = Uri.encodeComponent(pathPrefix);
    final signingData = 'token_path=$tokenPath';
    final message = '$pathPrefix$expires$signingData';
    final digest = Hmac(sha256, utf8.encode(_cdnTokenKey)).convert(utf8.encode(message)).bytes;
    final token = 'HS256-${base64Url.encode(digest).replaceAll('=', '')}';
    final signedPath = '/bcdn_token=$token&expires=$expires&token_path=$tokenPath$path';
    return Uri.parse('https://$_cdnHost$signedPath');
  }

  bool _isUnlockActive(dynamic value) {
    if (value is! Map || value['disabled'] == true) return false;
    final raw = value['activatedAt'];
    DateTime? activated;
    if (raw is Timestamp) activated = raw.toDate();
    if (raw is DateTime) activated = raw;
    if (raw is String) activated = DateTime.tryParse(raw);
    if (activated == null) return true;
    final days = int.tryParse((value['durationDays'] ?? 120).toString()) ?? 120;
    return DateTime.now().isBefore(activated.add(Duration(days: days > 0 ? days : 120)));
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
