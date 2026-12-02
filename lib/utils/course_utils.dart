/// Normalizes Google Drive share links to direct-download URLs for PDF files.
/// Non-Google-Drive URLs are returned unchanged (apart from surrounding space).
String normalizePdfUrl(String input) {
  final trimmed = input.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null) return trimmed;

  final host = uri.host.toLowerCase();
  final isDriveHost = host == 'drive.google.com' ||
      host.endsWith('.drive.google.com');
  if (isDriveHost) {
    final id = uri.queryParameters['id'] ??
        RegExp(r'/file/d/([^/]+)').firstMatch(uri.path)?.group(1);
    if (id != null && id.isNotEmpty) {
      return 'https://drive.google.com/uc?export=download&id=${Uri.encodeQueryComponent(id)}';
    }
  }

  final isDocsHost = host == 'docs.google.com' ||
      host.endsWith('.docs.google.com');
  if (isDocsHost && uri.pathSegments.contains('document')) {
    final index = uri.pathSegments.indexOf('d');
    if (index >= 0 && index + 1 < uri.pathSegments.length) {
      final id = uri.pathSegments[index + 1];
      return 'https://docs.google.com/document/d/$id/export?format=pdf';
    }
  }

  return trimmed;
}
