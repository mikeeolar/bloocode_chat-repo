import 'dart:convert';

import 'package:meta/meta.dart';

/// Something that happened in the chat, for logging or analytics.
@immutable
sealed class BloocodeChatEvent {
  const BloocodeChatEvent();
}

/// The chat is open and visible.
final class BloocodeChatOpened extends BloocodeChatEvent {
  /// Creates the event.
  const BloocodeChatOpened();

  @override
  String toString() => 'BloocodeChatOpened()';
}

/// The user closed the chat with its own close button, or with the back
/// button or gesture.
final class BloocodeChatClosed extends BloocodeChatEvent {
  /// Creates the event.
  const BloocodeChatClosed();

  @override
  String toString() => 'BloocodeChatClosed()';
}

/// The chat could not load, for example because the device is offline.
final class BloocodeChatFailedToLoad extends BloocodeChatEvent {
  /// Creates the event.
  const BloocodeChatFailedToLoad(this.message);

  /// What went wrong, for logs. Not meant for users.
  final String message;

  @override
  String toString() => 'BloocodeChatFailedToLoad($message)';
}

/// Bloocode rejected the user's `userHash`, so the user chats as a guest.
///
/// Check that your backend signs the trimmed, lowercased email with the right
/// identity secret.
final class BloocodeChatIdentityRejected extends BloocodeChatEvent {
  /// Creates the event.
  const BloocodeChatIdentityRejected();

  @override
  String toString() => 'BloocodeChatIdentityRejected()';
}

/// Messages the chat page sends to Flutter.
@internal
enum BridgeMessage {
  /// The chat panel opened.
  opened,

  /// The chat panel closed.
  closed,

  /// The widget script failed to load or never rendered.
  error,

  /// The server rejected the user hash.
  identityRejected,
}

/// A decoded message from the chat page.
@internal
typedef DecodedBridgeMessage = ({BridgeMessage type, String? detail});

/// Decodes a message sent by the chat page, or returns null if it is not
/// one of ours.
@internal
DecodedBridgeMessage? decodeBridgeMessage(Object? raw) {
  Object? value = raw;
  if (value is String) {
    try {
      value = jsonDecode(value);
    } on FormatException {
      return null;
    }
  }
  if (value is! Map) return null;
  final type = value['type'];
  final detail = value['detail'];
  final kind = switch (type) {
    'opened' => BridgeMessage.opened,
    'closed' => BridgeMessage.closed,
    'error' => BridgeMessage.error,
    'identity_rejected' => BridgeMessage.identityRejected,
    _ => null,
  };
  if (kind == null) return null;
  return (type: kind, detail: detail is String ? detail : null);
}
