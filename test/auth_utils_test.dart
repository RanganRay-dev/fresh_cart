import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_vendor_app/services/auth_utils.dart';

void main() {
  test('normalizePhoneNumber adds the Indian country code', () {
    expect(normalizePhoneNumber('9876543210'), '+919876543210');
  });

  test('normalizePhoneNumber preserves a complete international number', () {
    expect(normalizePhoneNumber('+1 202-555-0123'), '+1 202-555-0123');
  });

  test('isValidPhoneNumber accepts an international number', () {
    expect(isValidPhoneNumber('+919876543210'), isTrue);
  });

  test('isValidPhoneNumber rejects malformed input', () {
    expect(isValidPhoneNumber('9876543210'), isFalse);
    expect(isValidPhoneNumber('+0123456789'), isFalse);
  });
}
