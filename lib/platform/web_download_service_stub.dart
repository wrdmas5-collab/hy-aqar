import 'dart:typed_data';

Future<void> downloadUrl(String url, String fileName) async {
  throw UnsupportedError('تنزيل المتصفح غير متاح على هذا النظام');
}

Future<void> downloadBytes(
  Uint8List bytes, {
  required String fileName,
  required String mimeType,
}) async {
  throw UnsupportedError('تنزيل المتصفح غير متاح على هذا النظام');
}

Future<void> openUrl(String url) async {
  throw UnsupportedError('فتح الروابط في المتصفح غير متاح على هذا النظام');
}
