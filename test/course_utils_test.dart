import 'package:flutter_test/flutter_test.dart';
import 'package:hy_academy/main.dart';

void main() {
  group('PDF URL normalization', () {
    test('converts Google Drive file links to download URLs', () {
      expect(
        normalizePdfUrl('https://drive.google.com/file/d/FILE_ID/view?usp=sharing'),
        'https://drive.google.com/uc?export=download&id=FILE_ID',
      );
    });

    test('leaves non-Google Drive URLs unchanged', () {
      const url = 'https://example.com/file.pdf';
      expect(normalizePdfUrl(url), url);
    });
  });
}
