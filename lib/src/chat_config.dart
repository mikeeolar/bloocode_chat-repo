import 'package:flutter/widgets.dart';

/// The Bloocode server most widgets use.
const String bloocodeDefaultHost = 'https://bloocode-support.duckdns.org';

/// Settings for a Bloocode chat widget.
///
/// Only [widgetKey] is required. It is the `data-bloocode-key` value from the
/// widget script Bloocode gave you. The key is public (it ships in every web
/// page that shows the widget), so it is safe to keep in your app.
@immutable
class BloocodeChatConfig {
  /// Creates the settings.
  const BloocodeChatConfig({
    required this.widgetKey,
    this.apiUrl = '$bloocodeDefaultHost/api',
    this.scriptUrl = '$bloocodeDefaultHost/bloocode-widget.js',
    this.color,
    this.pageUrl,
    this.loadTimeout = const Duration(seconds: 25),
    this.separateUsers = true,
  });

  /// The `data-bloocode-key` value, for example `BLW_...`.
  final String widgetKey;

  /// The `data-bloocode-api` value.
  final String apiUrl;

  /// The `src` of the widget script.
  final String scriptUrl;

  /// The `data-bloocode-color` value, and the colour of the native loading
  /// screen and status bar area. When null, the widget uses the colour set in
  /// the Bloocode dashboard.
  final Color? color;

  /// The address the chat page runs at, which decides where the chat keeps
  /// its session on the device. Defaults to the origin of [scriptUrl].
  ///
  /// Nothing is downloaded from this address: the package builds the page
  /// itself. Change it only if Bloocode asks you to.
  final Uri? pageUrl;

  /// How long to wait for the chat to open before showing the error screen.
  final Duration loadTimeout;

  /// Whether to forget the previous person's chat when a different user (or
  /// a guest after a logged-in user) opens the chat on the same device.
  ///
  /// Keep this on for apps where people can sign out and another person can
  /// sign in, so nobody sees someone else's conversations.
  final bool separateUsers;

  /// The resolved [pageUrl].
  Uri get resolvedPageUrl {
    final explicit = pageUrl;
    if (explicit != null) return explicit;
    final script = Uri.parse(scriptUrl);
    return Uri(scheme: script.scheme, host: script.host, port: script.port)
        .replace(path: '/');
  }

  /// [color] as a CSS hex string, such as `#0B2368`, or null.
  String? get cssColor {
    final value = color;
    if (value == null) return null;
    String channel(double c) =>
        (c * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${channel(value.r)}${channel(value.g)}${channel(value.b)}'
        .toUpperCase();
  }

  @override
  bool operator ==(Object other) =>
      other is BloocodeChatConfig &&
      other.widgetKey == widgetKey &&
      other.apiUrl == apiUrl &&
      other.scriptUrl == scriptUrl &&
      other.color == color &&
      other.pageUrl == pageUrl &&
      other.loadTimeout == loadTimeout &&
      other.separateUsers == separateUsers;

  @override
  int get hashCode => Object.hash(
        widgetKey,
        apiUrl,
        scriptUrl,
        color,
        pageUrl,
        loadTimeout,
        separateUsers,
      );
}
