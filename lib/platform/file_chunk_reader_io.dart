import 'dart:io';
import 'dart:typed_data';

Stream<List<int>> openPickedFileStream({
  required String? path,
  required Uint8List? bytes,
  required Stream<List<int>>? readStream,
}) {
  // Prefer a seekable native path to avoid reading large videos into RAM.
  if (path != null && path.isNotEmpty) return File(path).openRead();
  if (readStream != null) return readStream;
  if (bytes != null) return Stream<List<int>>.value(bytes);
  throw StateError('لا يتوفر مسار الملف أو Stream أو bytes لقراءة الملف المحدد');
}

Future<Uint8List> readPickedFileBytes({
  required String? path,
  required Uint8List? bytes,
  required Stream<List<int>>? readStream,
  required int expectedLength,
}) async {
  if (bytes != null) {
    if (expectedLength > 0 && bytes.length != expectedLength) {
      throw StateError('حجم الملف المقروء لا يطابق الحجم المعلن');
    }
    return bytes;
  }
  if (path != null && path.isNotEmpty) {
    final file = File(path);
    if (!await file.exists()) throw FileSystemException('الملف المحدد غير موجود', path);
    final result = await file.readAsBytes();
    if (expectedLength > 0 && result.length != expectedLength) {
      throw StateError('حجم الملف المقروء لا يطابق الحجم المعلن');
    }
    return result;
  }
  if (readStream != null) {
    final builder = BytesBuilder(copy: false);
    await for (final part in readStream) {
      builder.add(part);
      if (expectedLength > 0 && builder.length > expectedLength) {
        throw StateError('تجاوز تدفق الملف الحجم المعلن');
      }
    }
    final result = builder.takeBytes();
    if (expectedLength > 0 && result.length != expectedLength) {
      throw StateError('حجم تدفق الملف لا يطابق الحجم المعلن');
    }
    return result;
  }
  throw StateError('لا تتوفر بيانات للملف المحدد');
}
