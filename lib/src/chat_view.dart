import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:url_launcher/url_launcher.dart';

import 'chat_config.dart';
import 'chat_event.dart';
import 'chat_flow.dart';
import 'chat_page_html.dart';
import 'chat_strings.dart';
import 'chat_user.dart';
import 'navigation_policy.dart';
import 'ui.dart';

/// Controls a [BloocodeChatView] from outside, for example from your own
/// back button handling.
class BloocodeChatController {
  _BloocodeChatViewState? _state;

  /// Whether the controller is attached to a view.
  bool get isAttached => _state != null;

  /// Goes back one step inside the chat, for example from a conversation to
  /// the chat's home screen.
  ///
  /// Returns false when the chat has nothing to go back to, so you can leave
  /// the chat instead.
  Future<bool> goBack() async => await _state?._goBack() ?? false;

  /// Closes the chat, as if the user tapped its close button.
  void close() => _state?._flow.close();

  /// Loads the chat again.
  Future<void> reload() async => _state?._reload();

  /// Signs the visitor out of the chat on this device, so the next chat
  /// starts as a new guest. Call it when the user logs out of your app while
  /// the chat is showing.
  ///
  /// When the chat is not showing you do not need this: with
  /// [BloocodeChatConfig.separateUsers] on, the next person to open the chat
  /// never sees the previous person's conversations.
  Future<void> logout() async {
    await _state
        ?._evaluate('window.$chatPageApi && window.$chatPageApi.logout()');
  }
}

/// The Bloocode chat as a widget you can place in your own layout, for
/// example in a tab.
///
/// Most apps should call `BloocodeChat.open`, which shows the chat full
/// screen and returns when the user closes it.
class BloocodeChatView extends StatefulWidget {
  /// Creates the view.
  const BloocodeChatView({
    required this.config,
    this.user,
    this.onClose,
    this.onEvent,
    this.strings = const BloocodeChatStrings(),
    this.controller,
    super.key,
  });

  /// Widget settings.
  final BloocodeChatConfig config;

  /// The logged-in user, or null for a guest.
  final BloocodeUser? user;

  /// Called when the user closes the chat.
  ///
  /// When null, the view opens the chat again right away, which suits a chat
  /// that lives in a tab.
  final VoidCallback? onClose;

  /// Called for every event, for example to log analytics.
  final ValueChanged<BloocodeChatEvent>? onEvent;

  /// Text of the native loading and error screens.
  final BloocodeChatStrings strings;

  /// Lets you go back, close or reload from outside.
  final BloocodeChatController? controller;

  @override
  State<BloocodeChatView> createState() => _BloocodeChatViewState();
}

class _BloocodeChatViewState extends State<BloocodeChatView> {
  late ChatFlow _flow;
  InAppWebViewController? _web;

  Uri get _pageUrl => widget.config.resolvedPageUrl;

  Color get _color => widget.config.color ?? bloocodeDefaultColor;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    _flow = _createFlow();
    _warnAboutUser();
  }

  ChatFlow _createFlow() => ChatFlow(
        loadTimeout: widget.config.loadTimeout,
        onEvent: (event) => widget.onEvent?.call(event),
        onClosed: () => widget.onClose?.call(),
      )..addListener(_onFlowChanged);

  void _onFlowChanged() {
    if (mounted) setState(() {});
  }

  void _warnAboutUser() {
    final user = widget.user;
    if (kDebugMode && user != null && !user.hasWellFormedHash) {
      debugPrint(
        'bloocode_chat: the userHash for ${user.normalizedEmail} is not 64 '
        'hex characters. Bloocode will treat this user as a guest.',
      );
    }
  }

  @override
  void didUpdateWidget(covariant BloocodeChatView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      final old = oldWidget.controller;
      if (old != null && old._state == this) old._state = null;
      widget.controller?._state = this;
    }
    if (oldWidget.config != widget.config || oldWidget.user != widget.user) {
      _warnAboutUser();
      if (oldWidget.config.loadTimeout != widget.config.loadTimeout) {
        _flow
          ..removeListener(_onFlowChanged)
          ..dispose();
        _flow = _createFlow();
      }
      unawaited(_reload());
    }
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller?._state = null;
    _flow
      ..removeListener(_onFlowChanged)
      ..dispose();
    super.dispose();
  }

  String _html() => buildChatPage(config: widget.config, user: widget.user);

  Future<void> _reload() async {
    _flow.restart();
    final web = _web;
    if (web == null) return;
    await web.loadData(
      data: _html(),
      baseUrl: WebUri.uri(_pageUrl),
      historyUrl: WebUri.uri(_pageUrl),
    );
  }

  Future<Object?> _evaluate(String source) async {
    final web = _web;
    if (web == null) return null;
    try {
      return await web.evaluateJavascript(source: source);
    } on Object catch (error) {
      debugPrint('bloocode_chat: script failed: $error');
      return null;
    }
  }

  Future<bool> _goBack() async {
    if (_flow.phase != ChatPhase.open) return false;
    final handled = await _evaluate(
      'window.$chatPageApi ? window.$chatPageApi.back() : false',
    );
    return handled == true;
  }

  void _onBridgeMessage(Object? raw) {
    final message = decodeBridgeMessage(raw);
    if (message?.type == BridgeMessage.closed && widget.onClose == null) {
      // A chat in a tab has nowhere to close to: show it again.
      widget.onEvent?.call(const BloocodeChatClosed());
      unawaited(_evaluate('window.$chatPageApi && window.$chatPageApi.open()'));
      return;
    }
    _flow.handleBridgeMessage(raw);
  }

  Future<void> _openExternally(Uri url) async {
    try {
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!opened) debugPrint('bloocode_chat: no app can open $url');
    } on Object catch (error) {
      debugPrint('bloocode_chat: could not open $url: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final phase = _flow.phase;
    return ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (InAppWebViewPlatform.instance != null) _buildWebView(),
          ChatOverlay(
            visible: phase == ChatPhase.loading,
            child: ChatLoadingScreen(color: _color, strings: widget.strings),
          ),
          ChatOverlay(
            visible: phase == ChatPhase.failed,
            child: ChatErrorScreen(
              color: _color,
              strings: widget.strings,
              onRetry: () => unawaited(_reload()),
              onClose: widget.onClose == null ? null : _flow.close,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebView() {
    final pageUrl = _pageUrl;
    return InAppWebView(
      initialData: InAppWebViewInitialData(
        data: _html(),
        baseUrl: WebUri.uri(pageUrl),
        historyUrl: WebUri.uri(pageUrl),
      ),
      initialSettings: _settings,
      onWebViewCreated: (controller) {
        _web = controller;
        controller.addJavaScriptHandler(
          handlerName: chatBridgeHandler,
          callback: (arguments) {
            _onBridgeMessage(arguments.isEmpty ? null : arguments.first);
            return null;
          },
        );
      },
      shouldOverrideUrlLoading: (controller, action) async {
        final url = action.request.url;
        if (url == null) return NavigationActionPolicy.ALLOW;
        switch (decideNavigation(
          url,
          isMainFrame: action.isForMainFrame,
          pageUrl: pageUrl,
        )) {
          case ChatNavigation.allow:
            return NavigationActionPolicy.ALLOW;
          case ChatNavigation.openExternally:
            unawaited(_openExternally(url));
            return NavigationActionPolicy.CANCEL;
          case ChatNavigation.block:
            return NavigationActionPolicy.CANCEL;
        }
      },
      onCreateWindow: (controller, action) async {
        // Links that open a new window (target="_blank") go to the browser.
        final url = action.request.url;
        if (url != null &&
            decideNavigation(url, isMainFrame: true, pageUrl: pageUrl) ==
                ChatNavigation.openExternally) {
          unawaited(_openExternally(url));
        }
        return false;
      },
      onDownloadStartRequest: (controller, request) {
        // Attachments open in the app that handles their type.
        final url = request.url;
        if (url.scheme == 'http' || url.scheme == 'https') {
          unawaited(_openExternally(url));
        }
      },
      onPermissionRequest: (controller, request) async {
        // The chat needs no camera or microphone stream. Photos are taken
        // through the system file picker instead.
        return PermissionResponse(
          resources: request.resources,
          action: PermissionResponseAction.DENY,
        );
      },
      onReceivedError: (controller, request, error) {
        if (!(request.isForMainFrame ?? false)) return;
        if (error.type == WebResourceErrorType.CANCELLED) return;
        _flow.fail(error.description);
      },
      onRenderProcessGone: (controller, detail) {
        _flow.fail('The chat page stopped unexpectedly.');
      },
      onWebContentProcessDidTerminate: (controller) {
        _flow.fail('The chat page stopped unexpectedly.');
      },
    );
  }

  static final InAppWebViewSettings _settings = InAppWebViewSettings(
    javaScriptEnabled: true,
    domStorageEnabled: true,
    databaseEnabled: true,
    useShouldOverrideUrlLoading: true,
    useOnDownloadStart: true,
    supportMultipleWindows: true,
    javaScriptCanOpenWindowsAutomatically: false,
    // Native look: no zoom, bounce, scroll bars, menus or link previews.
    supportZoom: false,
    builtInZoomControls: false,
    displayZoomControls: false,
    disallowOverScroll: true,
    overScrollMode: OverScrollMode.NEVER,
    verticalScrollBarEnabled: false,
    horizontalScrollBarEnabled: false,
    allowsLinkPreview: false,
    allowsBackForwardNavigationGestures: false,
    disableLongPressContextMenuOnLinks: true,
    disableDefaultErrorPage: true,
    // The chat input lives at the bottom; let Flutter handle the keyboard.
    disableInputAccessoryView: true,
    // Media in messages.
    mediaPlaybackRequiresUserGesture: true,
    allowsInlineMediaPlayback: true,
    // Safety.
    mixedContentMode: MixedContentMode.MIXED_CONTENT_NEVER_ALLOW,
    allowFileAccessFromFileURLs: false,
    allowUniversalAccessFromFileURLs: false,
    isInspectable: kDebugMode,
    applicationNameForUserAgent: 'BloocodeChat',
  );
}
