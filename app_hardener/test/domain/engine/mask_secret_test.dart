import 'package:app_hardener/domain/engine/mask_secret.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('maskSecret', () {
    test(
      'preserves only the first and last two characters of a long value',
      () {
        expect(maskSecret('AKIA1234567890MPLE'), 'AK****LE');
      },
    );

    test('masks a value with nine characters proportionally', () {
      expect(maskSecret('pass12345'), 'pa****45');
    });

    test('masks a value with exactly eight characters', () {
      expect(maskSecret('12345678'), '****');
    });

    test('masks a short value', () {
      expect(maskSecret('abc'), '****');
    });

    test('masks an empty value', () {
      expect(maskSecret(''), '****');
    });
  });
}
