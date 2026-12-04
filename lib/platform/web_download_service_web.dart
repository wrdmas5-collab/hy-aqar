import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

String _safeName(String input) {
  final cleaned = input.trim().replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001F]'), '_');
  return cleaned.isEmpty ? 'download' : cleaned;
}

Future<void> downloadUrl(String url, String fileName) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme || !(uri.scheme == 'http' || uri.scheme == 'https')) {
    throw ArgumentError('رابط التنزيل غير صالح');
  }
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = uri.toString()
    ..download = _safeName(fileName)
    ..target = '_blank'
    ..rel = 'noopener noreferrer'
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
}

Future<void> downloadBytes(
  Uint8List bytes, {
  required String fileName,
  required String mimeType,
}) async {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final objectUrl = web.URL.createObjectURL(blob);
  try {
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = objectUrl
      ..download = _safeName(fileName)
      ..style.display = 'none';
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
  } finally {
    Future<void>.delayed(const Duration(seconds: 1), () {
      web.URL.revokeObjectURL(objectUrl);
    });
  }
}

Future<void> openUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) throw ArgumentError('الرابط غير صالح');
  web.window.open(uri.toString(), '_blank');
}
