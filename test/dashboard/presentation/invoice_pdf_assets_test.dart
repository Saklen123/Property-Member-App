import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundles fonts required by resident invoice PDFs', () async {
    for (final asset in [
      'assets/fonts/Roboto-Regular.ttf',
      'assets/fonts/Roboto-Medium.ttf',
    ]) {
      final fontData = await rootBundle.load(asset);
      expect(fontData.lengthInBytes, greaterThan(0), reason: asset);
    }
  });
}
