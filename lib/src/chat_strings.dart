import 'package:flutter/foundation.dart';

/// Text of the native screens the package shows around the chat.
///
/// The chat itself is translated in the Bloocode dashboard.
@immutable
class BloocodeChatStrings {
  /// Creates the strings. Every value has an English default.
  const BloocodeChatStrings({
    this.loading = 'Connecting you to support…',
    this.errorTitle = "Chat couldn't load",
    this.errorMessage = 'Check your internet connection and try again.',
    this.tryAgain = 'Try again',
    this.close = 'Close',
  });

  /// Shown under the loading indicator.
  final String loading;

  /// Title of the error screen.
  final String errorTitle;

  /// Message of the error screen.
  final String errorMessage;

  /// Error screen retry button.
  final String tryAgain;

  /// Error screen close button.
  final String close;

  @override
  bool operator ==(Object other) =>
      other is BloocodeChatStrings &&
      other.loading == loading &&
      other.errorTitle == errorTitle &&
      other.errorMessage == errorMessage &&
      other.tryAgain == tryAgain &&
      other.close == close;

  @override
  int get hashCode =>
      Object.hash(loading, errorTitle, errorMessage, tryAgain, close);
}
