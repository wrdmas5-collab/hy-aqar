import 'dart:typed_data';

Stream<List<int>> openPickedFileStream({
  required String? path,
  required Uint8List? bytes,
  required Stream<List<int>>? readStream,
}) {
  // The browser does not expose a filesystem path. Use the picker's byte stream
  // when available, falling back to bytes (the file_picker 8.x web contract).
  if (readStream != null) return readStream;
  if (bytes != null) return Stream<List<int>>.value(bytes);
  throw StateError(
    'لم يُرجع متصفح الويب بيانات الملف. اختر الملف مع إتاحة bytes أو readStream.',
  );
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
  throw StateError('لم يُرجع متصفح الويب بيانات للملف المحدد');
}
