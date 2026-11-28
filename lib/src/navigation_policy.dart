import 'package:meta/meta.dart';

/// What to do with a navigation inside the chat.
@internal
enum ChatNavigation {
  /// Let the web view load it.
  allow,

  /// Open it in the system browser or the app that handles it.
  openExternally,

  /// Ignore it.
  block,
}

const _externalSchemes = {'http', 'https', 'mailto', 'tel', 'sms'};

/// Decides what happens when the chat page navigates to [url].
///
/// The chat page itself and everything it loads in frames stay in the web
/// view. Links a support agent sends, such as a help article, open outside
/// the app's chat so the chat is never replaced by another site.
@internal
ChatNavigation decideNavigation(
  Uri url, {
  required bool isMainFrame,
  required Uri pageUrl,
}) {
  final scheme = url.scheme.toLowerCase();
  if (scheme == 'about' || scheme == 'data' || scheme == 'blob') {
    return ChatNavigation.allow;
  }
  if (!isMainFrame) {
    return scheme == 'http' || scheme == 'https'
        ? ChatNavigation.allow
        : ChatNavigation.block;
  }
  if (_samePage(url, pageUrl)) return ChatNavigation.allow;
  return _externalSchemes.contains(scheme)
      ? ChatNavigation.openExternally
      : ChatNavigation.block;
}

bool _samePage(Uri a, Uri b) {
  String path(Uri u) => u.path.isEmpty ? '/' : u.path;
  return a.scheme.toLowerCase() == b.scheme.toLowerCase() &&
      a.host.toLowerCase() == b.host.toLowerCase() &&
      a.port == b.port &&
      path(a) == path(b);
}
