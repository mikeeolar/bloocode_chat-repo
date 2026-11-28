import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'chat_config.dart';
import 'chat_event.dart';
import 'chat_strings.dart';
import 'chat_user.dart';
import 'chat_view.dart';
import 'ui.dart';

/// Entry point for showing the Bloocode support chat.
///
/// ```dart
/// await BloocodeChat.open(
///   context,
///   config: const BloocodeChatConfig(widgetKey: 'BLW_...'),
///   user: BloocodeUser(
///     email: me.email,
///     name: me.firstName,
///     userHash: me.bloocodeUserHash, // from your backend
///   ),
/// );
/// ```
abstract final class BloocodeChat {
  /// Opens the chat full screen. Completes when the user closes it.
  ///
  /// Pass [user] for a logged-in user, or leave it null for a guest.
  static Future<void> open(
    BuildContext context, {
    required BloocodeChatConfig config,
    BloocodeUser? user,
    ValueChanged<BloocodeChatEvent>? onEvent,
    BloocodeChatStrings strings = const BloocodeChatStrings(),
    bool useRootNavigator = true,
  }) async {
    await Navigator.of(context, rootNavigator: useRootNavigator).push(
      route(config: config, user: user, onEvent: onEvent, strings: strings),
    );
  }

  /// Builds the full screen route used by [open], for apps that manage
  /// navigation themselves.
  static Route<void> route({
    required BloocodeChatConfig config,
    BloocodeUser? user,
    ValueChanged<BloocodeChatEvent>? onEvent,
    BloocodeChatStrings strings = const BloocodeChatStrings(),
  }) {
    return PageRouteBuilder<void>(
      fullscreenDialog: true,
      settings: const RouteSettings(name: 'bloocode_chat'),
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (context, animation, secondaryAnimation) => BloocodeChatPage(
        config: config,
        user: user,
        onEvent: onEvent,
        strings: strings,
      ),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }
}

/// A full screen page with the chat that pops itself when the user closes
/// the chat.
///
/// Usually shown through [BloocodeChat.open].
class BloocodeChatPage extends StatefulWidget {
  /// Creates the page.
  const BloocodeChatPage({
    required this.config,
    this.user,
    this.onEvent,
    this.strings = const BloocodeChatStrings(),
    super.key,
  });

  /// Widget settings.
  final BloocodeChatConfig config;

  /// The logged-in user, or null for a guest.
  final BloocodeUser? user;

  /// Called for every event.
  final ValueChanged<BloocodeChatEvent>? onEvent;

  /// Text of the native loading and error screens.
  final BloocodeChatStrings strings;

  @override
  State<BloocodeChatPage> createState() => _BloocodeChatPageState();
}

class _BloocodeChatPageState extends State<BloocodeChatPage> {
  final _controller = BloocodeChatController();
  bool _popped = false;
  bool _handlingBack = false;

  void _pop() {
    if (_popped || !mounted) return;
    _popped = true;
    Navigator.of(context).pop();
  }

  Future<void> _handleBack() async {
    if (_handlingBack) return;
    _handlingBack = true;
    try {
      final handled = await _controller.goBack();
      if (!handled && mounted) _controller.close();
    } finally {
      _handlingBack = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = widget.config.color ?? bloocodeDefaultColor;
    final media = MediaQuery.of(context);
    final padding = media.padding;
    // Keep the chat's input above the keyboard.
    final bottom = math.max(padding.bottom, media.viewInsets.bottom);
    final lightIcons = brand.computeLuminance() < 0.5;
    final overlay =
        lightIcons ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

    return PopScope<Object?>(
      canPop: _popped,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_handleBack());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay.copyWith(
          statusBarColor: const Color(0x00000000),
          systemNavigationBarColor: const Color(0xFFFFFFFF),
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: ColoredBox(
          color: const Color(0xFFFFFFFF),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The chat header uses the brand colour; extend it under the
              // status bar.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: padding.top,
                child: ColoredBox(color: brand),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  padding.left,
                  padding.top,
                  padding.right,
                  bottom,
                ),
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  removeBottom: true,
                  removeLeft: true,
                  removeRight: true,
                  child: BloocodeChatView(
                    config: widget.config,
                    user: widget.user,
                    onEvent: widget.onEvent,
                    strings: widget.strings,
                    controller: _controller,
                    onClose: _pop,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
