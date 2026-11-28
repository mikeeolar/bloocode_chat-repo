import 'dart:io';

import 'package:bloocode_chat/bloocode_chat_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('bloocodeUserHash', () {
    test('matches the RFC 4231 HMAC-SHA256 test vector', () {
      // RFC 4231, test case 2: key "Jefe".
      expect(
        bloocodeUserHash(
          email: 'what do ya want for nothing?',
          identitySecret: 'Jefe',
        ),
        '5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843',
      );
    });

    test('trims and lowercases the email first', () {
      const secret = 'test-secret';
      expect(
        bloocodeUserHash(email: '  Jane@Example.COM ', identitySecret: secret),
        bloocodeUserHash(email: 'jane@example.com', identitySecret: secret),
      );
      expect(normalizeBloocodeEmail(' A@B.Co '), 'a@b.co');
    });

    test('returns 64 lowercase hex characters', () {
      final hash =
          bloocodeUserHash(email: 'jane@example.com', identitySecret: 'x');
      expect(hash, matches(RegExp(r'^[0-9a-f]{64}$')));
    });

    test('rejects an empty secret or email', () {
      expect(
        () => bloocodeUserHash(email: 'a@b.co', identitySecret: ''),
        throwsArgumentError,
      );
      expect(
        () => bloocodeUserHash(email: '   ', identitySecret: 'x'),
        throwsArgumentError,
      );
    });

    // The real identity secret must never be committed. To check it, run:
    //   BLOOCODE_IDENTITY_SECRET=... flutter test test/server_hash_test.dart
    final secret = Platform.environment['BLOOCODE_IDENTITY_SECRET'];
    test(
      'matches the example Bloocode gave for jane@example.com',
      () {
        expect(
          bloocodeUserHash(email: 'jane@example.com', identitySecret: secret!),
          'ec95dba1fbff8d8357f8071e83624354bcfe5692593a5cd53c936729276edfc3',
        );
      },
      skip: secret == null || secret.isEmpty
          ? 'Set BLOOCODE_IDENTITY_SECRET to check the real secret.'
          : false,
    );
  });
}
