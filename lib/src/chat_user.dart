import 'package:flutter/foundation.dart';

/// A logged-in user, so support agents see who they are talking to.
///
/// [userHash] proves that [email] really belongs to your logged-in user. It
/// is an HMAC-SHA256 of the trimmed, lowercased email, keyed with your
/// Bloocode identity secret, written as 64 lowercase hex characters.
///
/// **Compute [userHash] on your backend and send it to the app.** Never put
/// the identity secret in your app: anyone can extract it from the app binary
/// and then pose as any of your users.
@immutable
class BloocodeUser {
  /// Creates a user.
  const BloocodeUser({
    required this.email,
    required this.userHash,
    this.name,
  });

  /// The user's email. It is trimmed and lowercased before use.
  final String email;

  /// The user's first name, shown to agents and in the chat greeting.
  final String? name;

  /// The signature your backend computed for [email].
  final String userHash;

  /// [email], trimmed and lowercased, as Bloocode signs it.
  String get normalizedEmail => email.trim().toLowerCase();

  /// Whether [userHash] has the expected shape: 64 hex characters.
  ///
  /// This does not check that the hash is right; only Bloocode's server can.
  /// A wrong hash makes the chat treat the user as a guest and reports
  /// `BloocodeChatIdentityRejected`.
  bool get hasWellFormedHash =>
      RegExp(r'^[0-9a-f]{64}$').hasMatch(userHash.trim().toLowerCase());

  @override
  bool operator ==(Object other) =>
      other is BloocodeUser &&
      other.email == email &&
      other.name == name &&
      other.userHash == userHash;

  @override
  int get hashCode => Object.hash(email, name, userHash);

  @override
  String toString() => 'BloocodeUser($normalizedEmail)';
}
