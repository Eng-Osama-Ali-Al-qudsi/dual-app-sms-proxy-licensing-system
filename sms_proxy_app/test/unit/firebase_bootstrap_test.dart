import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/core/config/firebase_bootstrap.dart';

void main() {
  group('validateDatabaseUrl', () {
    test('accepts regional europe-west1 firebasedatabase.app HTTPS URL', () {
      const url =
          'https://sms-proxy-week8-ecd23-default-rtdb.europe-west1.firebasedatabase.app';
      expect(validateDatabaseUrl(url), url);
    });

    test('trims whitespace around valid firebaseio.com URL', () {
      const url = 'https://example-default-rtdb.firebaseio.com';
      expect(validateDatabaseUrl('  $url  '), url);
    });

    test('rejects null, empty, non-HTTPS, and non-Firebase hosts', () {
      expect(() => validateDatabaseUrl(null), throwsStateError);
      expect(() => validateDatabaseUrl('   '), throwsStateError);
      expect(
        () => validateDatabaseUrl(
          'http://sms-proxy-week8-ecd23-default-rtdb.europe-west1.firebasedatabase.app',
        ),
        throwsStateError,
      );
      expect(
        () => validateDatabaseUrl('https://evil.example.com'),
        throwsStateError,
      );
    });
  });
}
