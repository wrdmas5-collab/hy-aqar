import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/course_utils.dart';

/// Encrypted, app-private offline storage for PDF lecture files and question banks.
/// Files are never exported to Downloads/MediaStore and are opened only in the
/// app's protected PDF viewer.
class OfflineDocumentService {
  OfflineDocumentService({Dio? dio, FlutterSecureStorage? secureStorage})
      : _dio = dio ?? Dio(),
        _secure = secureStorage ?? const FlutterSecureStorage();

  final Dio _dio;
  final FlutterSecureStorage _secure;

  static const String pdfCategory = 'pdf';
  static const String questionBankCategory = 'question_bank';
  static const String _keyName = 'hy_offline_documents_aes_key_v1';
  static const String _rootName = 'hy_academy_secure_docs';
  static final Set<String> _activeDownloads = <String>{};

  Future<enc.Key> _key() async {
    var encoded = await _secure.read(key: _keyName);
    if (encoded == null) {
      final bytes = Uint8List.fromList(
        List<int>.generate(32, (_) => Random.secure().nextInt(256)),
      );
      encoded = base64UrlEncode(bytes);
      await _secure.write(key: _keyName, value: encoded);
    }
    return enc.Key(base64Url.decode(encoded));
  }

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

    final normalized = normalizePdfUrl(sourceUrl);
    final id = sha256
        .convert(utf8.encode('$userUid|$category|$normalized|$courseId'))
        .toString();
    if (!_activeDownloads.add(id)) {
      throw StateError('هذا الملف قيد التنزيل بالفعل.');
    }
    try {
      final directory = await _userDirectory(userUid, category);
      final encryptedFile = File('${directory.path}/$id.hyaes');
      final metadataFile = File('${directory.path}/$id.json');

      if (await encryptedFile.exists() && await metadataFile.exists()) {
        return Map<String, dynamic>.from(
          jsonDecode(await metadataFile.readAsString()),
        )..addAll({'id': id, 'filePath': encryptedFile.path});
      }

      final bytes = await _downloadPdfBytes(
        normalized,
        onProgress: onProgress,
      );
      try {
        final metadata = await _saveBytes(
          bytes: bytes,
          id: id,
          userUid: userUid,
          category: category,
          fileName: fileName,
          courseId: courseId,
          courseTitle: courseTitle,
          lectureTitle: lectureTitle,
          section: section,
          authorizationSnapshot: authorizationSnapshot,
          sourceUrl: sourceUrl,
          encryptedFile: encryptedFile,
          metadataFile: metadataFile,
        );
        return metadata..['filePath'] = encryptedFile.path;
      } finally {
        bytes.fillRange(0, bytes.length, 0);
      }
    } finally {
      _activeDownloads.remove(id);
    }
  }

  Future<Uint8List> _downloadPdfBytes(
    String url, {
    void Function(int received, int total)? onProgress,
  }) async {
    final uri = Uri.parse(url);
    final headers = <String, String>{
      'User-Agent': 'Mozilla/5.0 (Android) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36',
      'Accept': 'application/pdf,application/octet-stream;q=0.9,*/*;q=0.8',
      'Accept-Encoding': 'identity',
    };
    final temporaryDirectory = await getTemporaryDirectory();
    final nonce = List<int>.generate(16, (_) => Random.secure().nextInt(256))
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    final temporaryFile = File('${temporaryDirectory.path}/hy_doc_download_$nonce.part');

    Future<Response<ResponseBody>> openStream(
      String targetUrl, {
      Map<String, dynamic>? queryParameters,
      Map<String, String> extraHeaders = const <String, String>{},
    }) {
      return _dio.get<ResponseBody>(
        targetUrl,
        queryParameters: queryParameters,
        options: Options(
          responseType: ResponseType.stream,
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 15),
          sendTimeout: const Duration(seconds: 30),
          headers: <String, String>{...headers, ...extraHeaders},
          validateStatus: (status) => status != null && status >= 200 && status < 400,
        ),
      );
    }

    Future<void> writeResponseToFile(Response<ResponseBody> response) async {
      final body = response.data;
      if (body == null) throw StateError('لم يصل محتوى الملف من Google Drive');
      final total = int.tryParse(response.headers.value('content-length') ?? '') ?? 0;
      var received = 0;
      final sink = temporaryFile.openWrite(mode: FileMode.write);
      try {
        await for (final part in body.stream) {
          sink.add(part);
          received += part.length;
          onProgress?.call(received, total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
    }

    Future<Uint8List> readPrefix(int maxBytes) async {
      if (!await temporaryFile.exists()) return Uint8List(0);
      final size = await temporaryFile.length();
      final end = size < maxBytes ? size : maxBytes;
      final builder = await temporaryFile.openRead(0, end).fold<BytesBuilder>(
        BytesBuilder(copy: false),
        (all, part) => all..add(part),
      );
      return builder.takeBytes();
    }

    try {
      var response = await openStream(url);
      await writeResponseToFile(response);
      var prefix = await readPrefix(128 * 1024);
      if (_isPdf(prefix)) return await temporaryFile.readAsBytes();

      // Google Drive may first return an interstitial confirmation page for
      // large files. Read only the small HTML prefix, then stream the confirmed
      // file directly to disk instead of holding the whole response in RAM.
      if (uri.host.contains('drive.google.com')) {
        final id = uri.queryParameters['id'] ??
            RegExp(r'/file/d/([^/]+)').firstMatch(uri.path)?.group(1);
        if (id != null && id.isNotEmpty) {
          final body = utf8.decode(prefix, allowMalformed: true);
          final token = RegExp(r'[?&]confirm=([0-9A-Za-z_-]+)').firstMatch(body)?.group(1) ??
              RegExp(r'name="confirm"\s+value="([^"]+)"').firstMatch(body)?.group(1);
          final cookies = response.headers.map['set-cookie'] ?? const <String>[];
          final cookieHeader = cookies
              .map((value) => value.split(';').first.trim())
              .where((value) => value.isNotEmpty)
              .join('; ');
          if (token != null || cookieHeader.contains('download_warning')) {
            if (await temporaryFile.exists()) await temporaryFile.delete();
            final query = <String, dynamic>{'export': 'download', 'id': id};
            if (token != null) query['confirm'] = token;
            response = await openStream(
              'https://drive.google.com/uc',
              queryParameters: query,
              extraHeaders: <String, String>{
                if (cookieHeader.isNotEmpty) 'Cookie': cookieHeader,
              },
            );
            await writeResponseToFile(response);
            prefix = await readPrefix(128 * 1024);
            if (_isPdf(prefix)) return await temporaryFile.readAsBytes();
          }
        }
      }

      final preview = utf8.decode(prefix.take(500).toList(), allowMalformed: true);
      if (preview.toLowerCase().contains('<html') ||
          preview.toLowerCase().contains('<!doctype')) {
        throw StateError(
          'لم يصل ملف PDF. تأكد أن إعداد Google Drive هو «أي شخص لديه الرابط»، وأن صلاحية العرض متاحة.',
        );
      }
      throw StateError('الرابط لا يحتوي على ملف PDF صالح.');
    } finally {
      if (await temporaryFile.exists()) await temporaryFile.delete();
    }
  }

  bool _isPdf(Uint8List bytes) =>
      bytes.length >= 5 && String.fromCharCodes(bytes.take(5)) == '%PDF-';

  Future<Map<String, dynamic>> _saveBytes({
    required Uint8List bytes,
    required String id,
    required String userUid,
    required String category,
    required String fileName,
    required String courseId,
    required String courseTitle,
    required String lectureTitle,
    required String section,
    required Map<String, dynamic>? authorizationSnapshot,
    required String sourceUrl,
    required File encryptedFile,
    required File metadataFile,
  }) async {
    if (!_isPdf(bytes)) throw const FormatException('الملف ليس PDF صالحاً');
    final ivBytes = Uint8List.fromList(
      List<int>.generate(12, (_) => Random.secure().nextInt(256)),
    );
    final cipher = enc.Encrypter(
      enc.AES(await _key(), mode: enc.AESMode.gcm),
    ).encryptBytes(bytes, iv: enc.IV(ivBytes));

    await encryptedFile.writeAsBytes(
      <int>[...ivBytes, ...cipher.bytes],
      flush: true,
    );

    final safeName = _safePdfName(fileName);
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
      'sourceUrl': sourceUrl,
      'bytes': bytes.length,
      'savedAt': DateTime.now().toIso8601String(),
    };
    await metadataFile.writeAsString(jsonEncode(metadata), flush: true);
    return metadata;
  }

  Future<List<Map<String, dynamic>>> listDocuments({
    required String userUid,
    required String category,
  }) async {
    _validateCategory(category);
    final directory = await _userDirectory(userUid, category);
    if (!await directory.exists()) return <Map<String, dynamic>>[];
    final result = <Map<String, dynamic>>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      try {
        final data = Map<String, dynamic>.from(
          jsonDecode(await entity.readAsString()),
        );
        final id = (data['id'] ?? entity.uri.pathSegments.last.replaceAll('.json', '')).toString();
        final encryptedFile = File('${directory.path}/$id.hyaes');
        if (!await encryptedFile.exists()) continue;
        data['id'] = id;
        data['filePath'] = encryptedFile.path;
        data['fileBytes'] = await encryptedFile.length();
        result.add(data);
      } catch (_) {
        // Ignore partial metadata or corrupted entries rather than breaking the list.
      }
    }
    result.sort((a, b) =>
        (b['savedAt'] ?? '').toString().compareTo((a['savedAt'] ?? '').toString()));
    return result;
  }

  Future<String> decryptToTemporaryPdf(String encryptedPath) async {
    final encryptedFile = File(encryptedPath);
    await cleanupStalePlaybackTemps();
    final bytes = await encryptedFile.readAsBytes();
    if (bytes.length <= 12) throw const FormatException('الملف المشفر تالف');
    final iv = enc.IV(Uint8List.fromList(bytes.sublist(0, 12)));
    final encrypted = enc.Encrypted(Uint8List.fromList(bytes.sublist(12)));
    final clear = Uint8List.fromList(
      enc.Encrypter(enc.AES(await _key(), mode: enc.AESMode.gcm))
          .decryptBytes(encrypted, iv: iv),
    );
    if (!_isPdf(clear)) {
      clear.fillRange(0, clear.length, 0);
      throw const FormatException('تعذر التحقق من ملف PDF بعد فك التشفير');
    }
    final temp = await getTemporaryDirectory();
    final nonce = List<int>.generate(16, (_) => Random.secure().nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final file = File('${temp.path}/hy_doc_view_$nonce.pdf');
    try {
      await file.writeAsBytes(clear, flush: true);
      return file.path;
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    } finally {
      clear.fillRange(0, clear.length, 0);
    }
  }

  Future<void> delete(String id, String userUid, String category) async {
    _validateCategory(category);
    final directory = await _userDirectory(userUid, category);
    for (final suffix in <String>['.hyaes', '.json']) {
      final file = File('${directory.path}/$id$suffix');
      if (await file.exists()) await file.delete();
    }
    // The reading position and annotations belong to this offline document.
    // Remove them when the user explicitly deletes the downloaded document.
    final readerState = await _readerStateFile(userUid, id);
    if (await readerState.exists()) await readerState.delete();
  }

  /// Reader annotations, bookmarks and reading position are stored separately
  /// from the encrypted PDF, so closing the temporary viewer never removes them.
  Future<Map<String, dynamic>> loadReaderState({
    required String userUid,
    required String documentId,
  }) async {
    final file = await _readerStateFile(userUid, documentId);
    if (!await file.exists()) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(await file.readAsString());
      return decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
    } catch (error) {
      // A damaged annotation file must not prevent the student from reading.
      return <String, dynamic>{};
    }
  }

  Future<void> saveReaderState({
    required String userUid,
    required String documentId,
    required Map<String, dynamic> state,
  }) async {
    final file = await _readerStateFile(userUid, documentId);
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(state), flush: true);
    if (await file.exists()) await file.delete();
    await temporary.rename(file.path);
  }

  Future<File> _readerStateFile(String userUid, String documentId) async {
    final safeUid = userUid.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final safeDocumentId = documentId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    if (safeUid.isEmpty || safeDocumentId.isEmpty) {
      throw ArgumentError('معرف المستخدم أو المستند غير صالح لحفظ ملاحظات PDF');
    }
    final root = await getApplicationSupportDirectory();
    final directory = Directory(
      '${root.path}/$_rootName/$safeUid/reader_state',
    );
    await directory.create(recursive: true);
    return File('${directory.path}/$safeDocumentId.json');
  }

  Future<void> deleteTemporaryPdf(String path) async {
    final file = File(path);
    final temp = await getTemporaryDirectory();
    if (file.path.startsWith('${temp.path}${Platform.pathSeparator}hy_doc_view_') &&
        await file.exists()) {
      await file.delete();
    }
  }

  Future<void> cleanupStalePlaybackTemps() async {
    final temp = await getTemporaryDirectory();
    if (!await temp.exists()) return;
    final cutoff = DateTime.now().subtract(const Duration(hours: 12));
    await for (final entity in temp.list(followLinks: false)) {
      if (entity is! File ||
          !entity.uri.pathSegments.last.startsWith('hy_doc_view_')) {
        continue;
      }
      try {
        final stat = await entity.stat();
        if (stat.modified.isBefore(cutoff)) await entity.delete();
      } catch (_) {
        // Best-effort cleanup; document listing must remain available.
      }
    }
  }

  /// One-time migration of PDFs downloaded by the previous plaintext implementation.
  /// Successfully encrypted files are deleted from their old locations.
  Future<void> migrateLegacyDownloads({required String userUid}) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = prefs.getStringList('local_pdfs') ?? <String>[];
    if (entries.isEmpty) return;
    final remaining = <String>[];
    for (final entry in entries) {
      final parts = entry.split('|');
      if (parts.length < 3) continue;
      final oldPath = parts[1];
      final name = parts[2];
      if (oldPath.startsWith('web_download:')) continue;
      final oldFile = File(oldPath);
      if (!await oldFile.exists()) continue;
      try {
        final bytes = await oldFile.readAsBytes();
        try {
          if (!_isPdf(bytes)) {
            remaining.add(entry);
            continue;
          }
          final id = sha256
              .convert(utf8.encode('$userUid|legacy|$oldPath'))
              .toString();
          final directory = await _userDirectory(userUid, pdfCategory);
          final encryptedFile = File('${directory.path}/$id.hyaes');
          final metadataFile = File('${directory.path}/$id.json');
          await _saveBytes(
            bytes: bytes,
            id: id,
            userUid: userUid,
            category: pdfCategory,
            fileName: name,
            courseId: '',
            courseTitle: 'ملفات قديمة',
            lectureTitle: name,
            section: 'university',
            authorizationSnapshot: null,
            sourceUrl: parts[0],
            encryptedFile: encryptedFile,
            metadataFile: metadataFile,
          );
          await oldFile.delete();
        } finally {
          bytes.fillRange(0, bytes.length, 0);
        }
      } catch (_) {
        remaining.add(entry);
      }
    }
    await prefs.setStringList('local_pdfs', remaining);
  }

  Future<Directory> _userDirectory(String userUid, String category) async {
    final root = await getApplicationSupportDirectory();
    final safeUid = userUid.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final directory = Directory('${root.path}/$_rootName/$safeUid/$category');
    await directory.create(recursive: true);
    return directory;
  }

  String _safePdfName(String value) {
    var name = value.trim().replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001F]'), '_');
    if (name.isEmpty) name = 'document.pdf';
    if (!name.toLowerCase().endsWith('.pdf')) name = '$name.pdf';
    if (name.length > 120) name = '${name.substring(0, 116)}.pdf';
    return name;
  }

  void _validateCategory(String category) {
    if (category != pdfCategory && category != questionBankCategory) {
      throw ArgumentError.value(category, 'category');
    }
  }
}
