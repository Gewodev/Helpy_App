import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

/// Replica exacta de _hashPassword (HMAC-SHA256 + key stretching 210k, formato v2$salt$stretched).
String _simulateHash(String password) {
  final rnd = Random.secure();
  final salt = base64UrlEncode(
    List<int>.generate(16, (_) => rnd.nextInt(256)),
  );
  final hmac = Hmac(sha256, utf8.encode(salt));
  var digest = hmac.convert(utf8.encode(password)).bytes;
  for (var i = 0; i < 210000; i++) {
    digest = hmac.convert(digest).bytes;
  }
  return 'v2\$$salt\$${base64UrlEncode(digest)}';
}

/// Replica exacta de _verifyPassword para formato v2 (comparación constante-tiempo).
bool _simulateVerify(String password, String stored) {
  if (!stored.startsWith('v2\$')) return false;
  final parts = stored.split('\$');
  if (parts.length != 3) return false;
  final hmac = Hmac(sha256, utf8.encode(parts[1]));
  var digest = hmac.convert(utf8.encode(password)).bytes;
  for (var i = 0; i < 210000; i++) {
    digest = hmac.convert(digest).bytes;
  }
  final expected = base64UrlEncode(digest);
  var diff = 0;
  final len = expected.length.max(parts[2].length);
  for (var i = 0; i < len; i++) {
    final ec = i < expected.length ? expected.codeUnitAt(i) : 0;
    final pc = i < parts[2].length ? parts[2].codeUnitAt(i) : 0;
    diff |= ec ^ pc;
  }
  return diff == 0 && expected == parts[2];
}

void main() {
  group('password crypto format and verify', () {
    test('hash produce formato v2$salt$stretched', () {
      final h = _simulateHash('demo-test-password');
      expect(h, startsWith('v2\$'));
      final parts = h.split('\$');
      expect(parts.length, 3);
      expect(parts[0], 'v2');
      expect(parts[1], isNotEmpty);
      expect(parts[2], isNotEmpty);
    });

    test('same password with different salt produces different hashes', () {
      final h1 = _simulateHash('demo-test-password');
      final h2 = _simulateHash('demo-test-password');
      expect(h1, isNot(equals(h2)));
    });

    test('verify returns true for correct password', () {
      final stored = _simulateHash('demo-test-password');
      expect(_simulateVerify('demo-test-password', stored), isTrue);
    });

    test('verify returns false for wrong password', () {
      final stored = _simulateHash('demo-test-password');
      expect(_simulateVerify('wrong-password', stored), isFalse);
    });

    test('v2 malformado (partes != 3) devuelve false', () {
      expect(_simulateVerify('any', 'v2\$onlyonesalt'), isFalse);
      expect(_simulateVerify('any', 'v2\$a\$b\$c'), isFalse);
      expect(_simulateVerify('any', 'v2\$\$'), isFalse);
      expect(_simulateVerify('any', 'nolegacy'), isFalse);
    });
  });
}
