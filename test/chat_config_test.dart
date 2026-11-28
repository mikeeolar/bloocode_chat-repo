import 'package:bloocode_chat/bloocode_chat.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults to the hosted Bloocode server', () {
    const config = BloocodeChatConfig(widgetKey: 'BLW_TEST');
    expect(config.apiUrl, 'https://bloocode-support.duckdns.org/api');
    expect(config.scriptUrl,
        'https://bloocode-support.duckdns.org/bloocode-widget.js');
    expect(config.resolvedPageUrl.toString(),
        'https://bloocode-support.duckdns.org/');
    expect(config.cssColor, isNull);
    expect(config.separateUsers, isTrue);
  });

  test('derives the page from a custom script host', () {
    const config = BloocodeChatConfig(
      widgetKey: 'k',
      scriptUrl: 'http://localhost:8080/static/bloocode-widget.js',
    );
    expect(config.resolvedPageUrl.toString(), 'http://localhost:8080/');
    final explicit = BloocodeChatConfig(
      widgetKey: 'k',
      pageUrl: Uri.parse('https://support.example.com/chat'),
    );
    expect(explicit.resolvedPageUrl.toString(),
        'https://support.example.com/chat');
  });

  test('writes the colour as CSS hex', () {
    expect(
      const BloocodeChatConfig(widgetKey: 'k', color: Color(0xFF0B2368))
          .cssColor,
      '#0B2368',
    );
    expect(
      const BloocodeChatConfig(widgetKey: 'k', color: Color(0x80000A0B))
          .cssColor,
      '#000A0B',
    );
  });

  test('compares by value', () {
    expect(
      const BloocodeChatConfig(widgetKey: 'k', color: Color(0xFF000000)),
      const BloocodeChatConfig(widgetKey: 'k', color: Color(0xFF000000)),
    );
    expect(
      const BloocodeChatConfig(widgetKey: 'k').hashCode,
      const BloocodeChatConfig(widgetKey: 'k').hashCode,
    );
    expect(
      const BloocodeChatConfig(widgetKey: 'a') ==
          const BloocodeChatConfig(widgetKey: 'b'),
      isFalse,
    );
  });

  group('BloocodeUser', () {
    const hash =
        'ec95dba1fbff8d8357f8071e83624354bcfe5692593a5cd53c936729276edfc3';

    test('normalises the email', () {
      const user = BloocodeUser(email: ' Jane@Example.com ', userHash: hash);
      expect(user.normalizedEmail, 'jane@example.com');
      expect(user.toString(), 'BloocodeUser(jane@example.com)');
    });

    test('checks the hash shape', () {
      expect(const BloocodeUser(email: 'a', userHash: hash).hasWellFormedHash,
          isTrue);
      expect(
        BloocodeUser(email: 'a', userHash: hash.toUpperCase())
            .hasWellFormedHash,
        isTrue,
      );
      expect(
          const BloocodeUser(email: 'a', userHash: 'USER_HASH')
              .hasWellFormedHash,
          isFalse);
      expect(const BloocodeUser(email: 'a', userHash: '').hasWellFormedHash,
          isFalse);
    });

    test('compares by value', () {
      expect(
        const BloocodeUser(email: 'a', userHash: 'h', name: 'n'),
        const BloocodeUser(email: 'a', userHash: 'h', name: 'n'),
      );
      expect(
        const BloocodeUser(email: 'a', userHash: 'h') ==
            const BloocodeUser(email: 'a', userHash: 'h2'),
        isFalse,
      );
    });
  });
}
