import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:meta/meta.dart';

import 'chat_config.dart';
import 'chat_user.dart';

/// Name of the JavaScript handler the chat page reports to.
@internal
const chatBridgeHandler = 'bloocodeChat';

/// Name of the object the chat page exposes to Flutter.
@internal
const chatPageApi = '__bloocodeChat';

/// The attributes put on the widget's `<script>` tag, exactly as the
/// Bloocode web snippet uses them.
@internal
Map<String, String> buildScriptAttributes(
  BloocodeChatConfig config,
  BloocodeUser? user,
) {
  final color = config.cssColor;
  final name = user?.name?.trim();
  return {
    'data-bloocode-key': config.widgetKey.trim(),
    'data-bloocode-api': config.apiUrl.trim(),
    if (color != null) 'data-bloocode-color': color,
    if (user != null) ...{
      'data-bloocode-email': user.normalizedEmail,
      if (name != null && name.isNotEmpty) 'data-bloocode-name': name,
      'data-bloocode-user-hash': user.userHash.trim().toLowerCase(),
    },
  };
}

/// A stable, non-reversible id for who is chatting, used to tell users
/// apart on a shared device. Empty for guests.
@internal
String identityId(BloocodeUser? user) {
  if (user == null) return '';
  return sha256.convert(utf8.encode(user.normalizedEmail)).toString();
}

/// Encodes [value] as JSON that is safe inside an inline `<script>`.
@internal
String jsLiteral(Object? value) => jsonEncode(value)
    .replaceAll('<', r'\u003c')
    .replaceAll('>', r'\u003e')
    .replaceAll('&', r'\u0026')
    .replaceAll('\u2028', r'\u2028')
    .replaceAll('\u2029', r'\u2029');

/// Builds the page that hosts the Bloocode widget inside the web view.
///
/// The page loads the same widget script as the website and then:
///
/// * opens the chat straight away and stretches it to fill the screen, also
///   on tablets, where the widget would otherwise be a small card;
/// * hides the floating launcher button and the greeting bubble, because the
///   app opens the chat itself;
/// * tells Flutter when the chat opens, closes, fails to load, or when
///   Bloocode rejects the user hash;
/// * when [BloocodeChatConfig.separateUsers] is on, forgets the previous
///   visitor's chat session if a different user opens the chat.
@internal
String buildChatPage({
  required BloocodeChatConfig config,
  BloocodeUser? user,
}) {
  final key = config.widgetKey.trim();
  final greetingKey =
      'bloocode:greeting-dismissed:${key.substring(math.max(0, key.length - 8))}';
  final settings = {
    'handler': chatBridgeHandler,
    'api': chatPageApi,
    'scriptUrl': config.scriptUrl.trim(),
    'attributes': buildScriptAttributes(config, user),
    'identity': identityId(user),
    'separateUsers': config.separateUsers,
    'greetingKey': greetingKey,
  };
  return '''
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">
<title>Support</title>
<style>
html, body { margin: 0; padding: 0; height: 100%; overflow: hidden; background: #ffffff; }
* { -webkit-tap-highlight-color: transparent; }
</style>
</head>
<body>
<script>
$_pageScript(${jsLiteral(settings)});
</script>
</body>
</html>
''';
}

const _pageScript = r'''(function (S) {
  'use strict';
  var OPEN = 'Open support widget';
  var CLOSE = 'Close support widget';
  var PANEL_CSS =
    '.origin-bottom-right{position:fixed!important;top:0!important;right:0!important;' +
    'bottom:0!important;left:0!important;width:auto!important;height:auto!important;' +
    'max-width:none!important;max-height:none!important;margin:0!important;' +
    'border-radius:0!important;box-shadow:none!important}' +
    'button[aria-label="' + OPEN + '"],button[aria-label="' + CLOSE + '"]{display:none!important}' +
    '*{-webkit-tap-highlight-color:transparent}';

  // Messages to Flutter. They wait until the bridge is ready.
  var queue = [];
  var bridgeReady = false;
  function flush() {
    var bridge = window.flutter_inappwebview;
    if (!bridgeReady || !bridge || typeof bridge.callHandler !== 'function') return;
    while (queue.length) {
      try { bridge.callHandler(S.handler, queue.shift()); } catch (e) {}
    }
  }
  function send(type, detail) {
    queue.push(JSON.stringify({ type: type, detail: detail == null ? null : String(detail) }));
    flush();
  }
  window.addEventListener('flutterInAppWebViewPlatformReady', function () {
    bridgeReady = true;
    flush();
  });
  if (window.flutter_inappwebview && window.flutter_inappwebview._platformReady) {
    bridgeReady = true;
  }

  // Keep different people's chats apart on a shared device.
  try {
    if (S.separateUsers) {
      var marker = 'bloocode_chat:identity';
      if (localStorage.getItem(marker) !== S.identity) {
        var stale = [];
        for (var i = 0; i < localStorage.length; i++) {
          var k = localStorage.key(i);
          if (k && (k.indexOf('bloocode:session:') === 0 || k.indexOf('bloocode:contact:') === 0)) {
            stale.push(k);
          }
        }
        stale.forEach(function (k) { localStorage.removeItem(k); });
        localStorage.setItem(marker, S.identity);
      }
    }
    // The app opens the chat itself, so the "Need any help?" bubble is noise.
    localStorage.setItem(S.greetingKey, '1');
  } catch (e) {}

  // The widget only reports a rejected user hash to the console.
  var warn = console.warn;
  console.warn = function () {
    try {
      var text = String(arguments[0] || '');
      if (text.indexOf('[Bloocode]') === 0 && text.indexOf('user_hash') !== -1) {
        send('identity_rejected');
      }
    } catch (e) {}
    return warn.apply(console, arguments);
  };

  var root = null;
  var isOpen = false;
  function launcher() {
    return root && root.querySelector(
      'button[aria-label="' + OPEN + '"],button[aria-label="' + CLOSE + '"]');
  }
  function sync() {
    var button = launcher();
    if (!button) return;
    var nowOpen = button.getAttribute('aria-label') === CLOSE;
    if (nowOpen === isOpen) return;
    isOpen = nowOpen;
    send(nowOpen ? 'opened' : 'closed');
  }
  function open() {
    var button = launcher();
    if (button && button.getAttribute('aria-label') === OPEN) button.click();
  }
  function attach() {
    var host = document.getElementById('bloocode-support-widget-host');
    var shadow = host && host.shadowRoot;
    if (!shadow) return false;
    root = shadow;
    if (!launcher()) { root = null; return false; }
    var style = document.createElement('style');
    style.setAttribute('data-bloocode-chat', '');
    style.textContent = PANEL_CSS;
    root.appendChild(style);
    new MutationObserver(sync).observe(root, {
      subtree: true, childList: true, attributes: true, attributeFilter: ['aria-label']
    });
    open();
    sync();
    return true;
  }
  function waitForWidget() {
    if (attach()) return;
    var tries = 0;
    var timer = setInterval(function () {
      tries++;
      if (attach()) { clearInterval(timer); return; }
      if (tries > 1200) {
        clearInterval(timer);
        send('error', 'The chat did not appear.');
      }
    }, 50);
  }

  window[S.api] = {
    // Goes back inside the chat, for example from a conversation to the
    // home screen. Returns false when there is nothing to go back to.
    back: function () {
      if (!root) return false;
      var width = window.innerWidth;
      var buttons = root.querySelectorAll('button[aria-label="Back"]');
      for (var i = 0; i < buttons.length; i++) {
        var r = buttons[i].getBoundingClientRect();
        if (r.width > 0 && r.left >= 0 && r.left < width - 1) {
          buttons[i].click();
          return true;
        }
      }
      return false;
    },
    open: open,
    isOpen: function () { return isOpen; },
    logout: function () {
      try { if (window.Bloocode) return window.Bloocode.logout(); } catch (e) {}
    }
  };

  var script = document.createElement('script');
  script.src = S.scriptUrl;
  Object.keys(S.attributes).forEach(function (name) {
    script.setAttribute(name, S.attributes[name]);
  });
  script.onload = waitForWidget;
  script.onerror = function () { send('error', 'The chat script could not be downloaded.'); };
  document.body.appendChild(script);
})''';
