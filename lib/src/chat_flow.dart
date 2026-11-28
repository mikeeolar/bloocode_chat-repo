import 'dart:async';

import 'package:flutter/foundation.dart'
    show ChangeNotifier, ValueChanged, VoidCallback;
import 'package:meta/meta.dart';

import 'chat_event.dart';

/// What the chat view shows.
@internal
enum ChatPhase {
  /// The page is loading; the native loading screen covers it.
  loading,

  /// The chat is open.
  open,

  /// The chat could not load; the native error screen is shown.
  failed,

  /// The user closed the chat.
  closed,
}

/// The chat view's state machine, kept free of web view code so it can be
/// tested.
@internal
class ChatFlow extends ChangeNotifier {
  /// Creates the flow and starts the load timer.
  ChatFlow({
    required this.loadTimeout,
    required this.onEvent,
    required this.onClosed,
  }) {
    _startTimer();
  }

  /// How long to wait for the chat to open.
  final Duration loadTimeout;

  /// Receives every public event.
  final ValueChanged<BloocodeChatEvent> onEvent;

  /// Called when the user closes the chat.
  final VoidCallback onClosed;

  ChatPhase _phase = ChatPhase.loading;
  Timer? _timer;
  bool _identityRejectedReported = false;
  bool _disposed = false;

  /// The current phase.
  ChatPhase get phase => _phase;

  /// Handles a raw message from the chat page.
  void handleBridgeMessage(Object? raw) {
    final message = decodeBridgeMessage(raw);
    if (message == null || _disposed) return;
    switch (message.type) {
      case BridgeMessage.opened:
        if (_phase == ChatPhase.open) return;
        _timer?.cancel();
        _setPhase(ChatPhase.open);
        onEvent(const BloocodeChatOpened());
      case BridgeMessage.closed:
        close();
      case BridgeMessage.error:
        fail(message.detail ?? 'The chat could not load.');
      case BridgeMessage.identityRejected:
        if (_identityRejectedReported) return;
        _identityRejectedReported = true;
        onEvent(const BloocodeChatIdentityRejected());
    }
  }

  /// The page or its script failed to load.
  void fail(String reason) {
    if (_disposed || _phase != ChatPhase.loading) return;
    _timer?.cancel();
    _setPhase(ChatPhase.failed);
    onEvent(BloocodeChatFailedToLoad(reason));
  }

  /// The user left the chat.
  void close() {
    if (_disposed || _phase == ChatPhase.closed) return;
    _timer?.cancel();
    _setPhase(ChatPhase.closed);
    onEvent(const BloocodeChatClosed());
    onClosed();
  }

  /// Starts loading again, after a failure or for a new user.
  void restart() {
    if (_disposed) return;
    _identityRejectedReported = false;
    _setPhase(ChatPhase.loading);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(loadTimeout, () {
      fail('The chat did not open within ${loadTimeout.inSeconds} seconds.');
    });
  }

  void _setPhase(ChatPhase phase) {
    if (_phase == phase) return;
    _phase = phase;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
