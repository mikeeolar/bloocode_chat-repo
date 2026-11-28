import 'dart:convert';

import 'package:bloocode_chat/bloocode_chat.dart';
import 'package:bloocode_chat/src/chat_page_html.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _hash =
    'ec95dba1fbff8d8357f8071e83624354bcfe5692593a5cd53c936729276edfc3';

/// Reads the settings object passed to the page script.
Map<String, Object?> _settings(String html) {
  final start = html.indexOf('})({') + 3;
  final end = html.indexOf('});\n</script>');
  return jsonDecode(html.substring(start, end + 1)) as Map<String, Object?>;
}

void main() {
  const config = BloocodeChatConfig(
    widgetKey: 'BLW_BTNVKZCOXECCL9PDNOGXFAK10NGP',
    color: Color(0xFF0B2368),
  );

  group('script attributes', () {
    test('match the web snippet for guests', () {
      expect(buildScriptAttributes(config, null), {
        'data-bloocode-key': 'BLW_BTNVKZCOXECCL9PDNOGXFAK10NGP',
        'data-bloocode-api': 'https://bloocode-support.duckdns.org/api',
        'data-bloocode-color': '#0B2368',
      });
    });

    test('add the three identity attributes for a logged-in user', () {
      const user = BloocodeUser(
        email: ' Jane@Example.com ',
        name: ' Jane ',
        userHash: ' $_hash ',
      );
      final attributes = buildScriptAttributes(config, user);
      expect(attributes['data-bloocode-email'], 'jane@example.com');
      expect(attributes['data-bloocode-name'], 'Jane');
      expect(attributes['data-bloocode-user-hash'], _hash);
    });

    test('leave out an empty name and the colour when unset', () {
      const user = BloocodeUser(email: 'a@b.co', name: '  ', userHash: _hash);
      final attributes = buildScriptAttributes(
        const BloocodeChatConfig(widgetKey: 'k'),
        user,
      );
      expect(attributes.containsKey('data-bloocode-name'), isFalse);
      expect(attributes.containsKey('data-bloocode-color'), isFalse);
    });

    test('lowercase the user hash', () {
      final user = BloocodeUser(email: 'a@b.co', userHash: _hash.toUpperCase());
      expect(buildScriptAttributes(config, user)['data-bloocode-user-hash'],
          _hash);
    });
  });

  group('identity id', () {
    test('is empty for guests and stable per email', () {
      expect(identityId(null), '');
      final a = identityId(const BloocodeUser(email: 'A@b.co', userHash: 'x'));
      final b = identityId(const BloocodeUser(email: 'a@b.co ', userHash: 'y'));
      expect(a, b);
      expect(a, hasLength(64));
      expect(a.contains('a@b.co'), isFalse);
    });
  });

  group('page', () {
    test('passes the settings to the page script', () {
      const user = BloocodeUser(email: 'jane@example.com', userHash: _hash);
      final html = buildChatPage(config: config, user: user);
      final settings = _settings(html);
      expect(settings['handler'], chatBridgeHandler);
      expect(settings['api'], chatPageApi);
      expect(settings['scriptUrl'],
          'https://bloocode-support.duckdns.org/bloocode-widget.js');
      expect(settings['separateUsers'], isTrue);
      expect(settings['greetingKey'], 'bloocode:greeting-dismissed:FAK10NGP');
      expect(settings['identity'], identityId(user));
      expect(
        (settings['attributes']! as Map)['data-bloocode-email'],
        'jane@example.com',
      );
    });

    test('has a mobile viewport', () {
      final html = buildChatPage(config: config);
      expect(html, contains('width=device-width'));
      expect(html, contains('maximum-scale=1'));
      expect(html, contains('viewport-fit=cover'));
    });

    test('cannot be broken out of by user values', () {
      const user = BloocodeUser(
        email: 'x@y.z',
        name: '</script><script>alert(1)</script>',
        userHash: _hash,
      );
      final html = buildChatPage(config: config, user: user);
      expect(html.indexOf('</script>'), html.lastIndexOf('</script>'));
      expect(html, isNot(contains('alert(1)</script>')));
      final settings = _settings(html);
      expect((settings['attributes']! as Map)['data-bloocode-name'],
          '</script><script>alert(1)</script>');
    });

    test('never contains anything but the public widget key', () {
      final html = buildChatPage(config: config);
      expect(html, contains('BLW_BTNVKZCOXECCL9PDNOGXFAK10NGP'));
      expect(html, isNot(contains('secret')));
    });
  });

  test('jsLiteral escapes HTML-significant characters', () {
    expect(jsLiteral('<a>&\u2028'), r'"\u003ca\u003e\u0026\u2028"');
    expect(jsonDecode(jsLiteral('<a>&\u2028')), '<a>&\u2028');
  });
}
