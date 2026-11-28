/// Server-side helper that computes Bloocode user hashes.
///
/// **Use this only in server code**, such as a Dart backend built with
/// `shelf` or `dart_frog`. Never import it in a Flutter app with the real
/// identity secret: an app binary can be unpacked, and anyone holding the
/// secret can chat as any of your users.
///
/// ```dart
/// import 'package:bloocode_chat/bloocode_chat_server.dart';
///
/// final secret = Platform.environment['BLOOCODE_IDENTITY_SECRET']!;
/// final hash = bloocodeUserHash(email: user.email, identitySecret: secret);
/// // Return `hash` to the logged-in user's app with their profile.
/// ```
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Normalises [email] the way Bloocode signs it: trimmed and lowercased.
String normalizeBloocodeEmail(String email) => email.trim().toLowerCase();

/// Computes the `user_hash` for [email]: HMAC-SHA256 of the normalised
/// email, keyed with [identitySecret], as 64 lowercase hex characters.
///
/// [identitySecret] is used as given, as UTF-8 text, the same way the
/// Bloocode web snippet's examples use it.
String bloocodeUserHash({
  required String email,
  required String identitySecret,
}) {
  if (identitySecret.isEmpty) {
    throw ArgumentError.value(
      identitySecret,
      'identitySecret',
      'must not be empty',
    );
  }
  final normalized = normalizeBloocodeEmail(email);
  if (normalized.isEmpty) {
    throw ArgumentError.value(email, 'email', 'must not be empty');
  }
  final hmac = Hmac(sha256, utf8.encode(identitySecret));
  return hmac.convert(utf8.encode(normalized)).toString();
}
