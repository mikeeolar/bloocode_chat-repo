import 'package:bloocode_chat/bloocode_chat.dart';
import 'package:bloocode_chat/src/chat_flow.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<BloocodeChatEvent> events;
  late int closedCalls;

  ChatFlow create() => ChatFlow(
        loadTimeout: const Duration(seconds: 10),
        onEvent: events.add,
        onClosed: () => closedCalls++,
      );

  setUp(() {
    events = [];
    closedCalls = 0;
  });

  test('opens when the page says so', () {
    fakeAsync((async) {
      final flow = create();
      expect(flow.phase, ChatPhase.loading);
      flow.handleBridgeMessage('{"type":"opened"}');
      expect(flow.phase, ChatPhase.open);
      // A late timer must not turn an open chat into an error.
      async.elapse(const Duration(seconds: 30));
      expect(flow.phase, ChatPhase.open);
      flow.handleBridgeMessage('{"type":"opened"}');
      expect(events, [isA<BloocodeChatOpened>()]);
      flow.dispose();
    });
  });

  test('fails after the load timeout', () {
    fakeAsync((async) {
      final flow = create();
      async.elapse(const Duration(seconds: 9));
      expect(flow.phase, ChatPhase.loading);
      async.elapse(const Duration(seconds: 2));
      expect(flow.phase, ChatPhase.failed);
      expect(events.single, isA<BloocodeChatFailedToLoad>());
      flow.dispose();
    });
  });

  test('reports script errors and can retry', () {
    fakeAsync((async) {
      final flow = create();
      flow.handleBridgeMessage(
        '{"type":"error","detail":"The chat script could not be downloaded."}',
      );
      expect(flow.phase, ChatPhase.failed);
      expect(
        (events.single as BloocodeChatFailedToLoad).message,
        'The chat script could not be downloaded.',
      );
      flow.restart();
      expect(flow.phase, ChatPhase.loading);
      flow.handleBridgeMessage('{"type":"opened"}');
      expect(flow.phase, ChatPhase.open);
      flow.dispose();
    });
  });

  test('closes once', () {
    final flow = create();
    flow.handleBridgeMessage('{"type":"opened"}');
    flow.handleBridgeMessage('{"type":"closed"}');
    flow.close();
    expect(flow.phase, ChatPhase.closed);
    expect(closedCalls, 1);
    expect(events.whereType<BloocodeChatClosed>(), hasLength(1));
    flow.dispose();
  });

  test('ignores errors once the chat is open', () {
    final flow = create();
    flow.handleBridgeMessage('{"type":"opened"}');
    flow.handleBridgeMessage('{"type":"error"}');
    flow.fail('late');
    expect(flow.phase, ChatPhase.open);
    flow.dispose();
  });

  test('reports a rejected identity once per load', () {
    final flow = create();
    flow.handleBridgeMessage('{"type":"identity_rejected"}');
    flow.handleBridgeMessage('{"type":"identity_rejected"}');
    expect(events.whereType<BloocodeChatIdentityRejected>(), hasLength(1));
    flow.restart();
    flow.handleBridgeMessage('{"type":"identity_rejected"}');
    expect(events.whereType<BloocodeChatIdentityRejected>(), hasLength(2));
    flow.dispose();
  });

  test('does nothing after dispose', () {
    final flow = create()..dispose();
    flow.handleBridgeMessage('{"type":"opened"}');
    flow.close();
    expect(events, isEmpty);
    expect(closedCalls, 0);
  });
}
