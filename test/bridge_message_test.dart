import 'package:bloocode_chat/src/chat_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('decodes JSON strings from the page', () {
    expect(decodeBridgeMessage('{"type":"opened","detail":null}'),
        (type: BridgeMessage.opened, detail: null));
    expect(
        decodeBridgeMessage('{"type":"closed"}')?.type, BridgeMessage.closed);
    expect(decodeBridgeMessage('{"type":"error","detail":"offline"}'),
        (type: BridgeMessage.error, detail: 'offline'));
    expect(decodeBridgeMessage('{"type":"identity_rejected"}')?.type,
        BridgeMessage.identityRejected);
  });

  test('decodes maps', () {
    expect(decodeBridgeMessage({'type': 'opened'})?.type, BridgeMessage.opened);
  });

  test('ignores anything else', () {
    expect(decodeBridgeMessage(null), isNull);
    expect(decodeBridgeMessage('not json'), isNull);
    expect(decodeBridgeMessage('[1,2]'), isNull);
    expect(decodeBridgeMessage('{"type":"other"}'), isNull);
    expect(decodeBridgeMessage({'type': 3}), isNull);
    expect(decodeBridgeMessage('{"type":"error","detail":5}'),
        (type: BridgeMessage.error, detail: null));
  });

  test('events describe themselves', () {
    expect(const BloocodeChatFailedToLoad('x').toString(),
        'BloocodeChatFailedToLoad(x)');
    expect(const BloocodeChatOpened().toString(), 'BloocodeChatOpened()');
  });
}
