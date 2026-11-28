import 'package:bloocode_chat/src/navigation_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final page = Uri.parse('https://bloocode-support.duckdns.org/');

  ChatNavigation decide(String url, {bool mainFrame = true}) =>
      decideNavigation(Uri.parse(url), isMainFrame: mainFrame, pageUrl: page);

  test('keeps the chat page itself', () {
    expect(
        decide('https://bloocode-support.duckdns.org/'), ChatNavigation.allow);
    expect(
        decide('https://bloocode-support.duckdns.org'), ChatNavigation.allow);
    expect(decide('https://bloocode-support.duckdns.org/#x'),
        ChatNavigation.allow);
    expect(decide('about:blank'), ChatNavigation.allow);
    expect(decide('data:text/html,hi'), ChatNavigation.allow);
  });

  test('opens other pages outside the chat', () {
    expect(
        decide('https://lendocredit.com/help'), ChatNavigation.openExternally);
    expect(decide('https://bloocode-support.duckdns.org/storage/file.pdf'),
        ChatNavigation.openExternally);
    expect(decide('mailto:help@example.com'), ChatNavigation.openExternally);
    expect(decide('tel:+2340000000'), ChatNavigation.openExternally);
  });

  test('blocks unknown schemes', () {
    expect(decide('intent://scan/#Intent;end'), ChatNavigation.block);
    expect(decide('javascript:alert(1)'), ChatNavigation.block);
    expect(decide('file:///etc/hosts'), ChatNavigation.block);
  });

  test('allows web frames but nothing else in frames', () {
    expect(decide('https://js.pusher.com/x', mainFrame: false),
        ChatNavigation.allow);
    expect(decide('file:///x', mainFrame: false), ChatNavigation.block);
  });
}
