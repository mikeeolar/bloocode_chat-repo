import 'package:bloocode_chat/bloocode_chat.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// No web view runs in widget tests, so these cover the native screens and
// navigation around it.

const _config = BloocodeChatConfig(
  widgetKey: 'BLW_TEST',
  color: Color(0xFF0B2368),
  loadTimeout: Duration(seconds: 5),
);

Widget _app(Widget home) => WidgetsApp(
      color: const Color(0xFF0B2368),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, __) => builder(context),
      ),
      home: home,
    );

class _Launcher extends StatelessWidget {
  const _Launcher({required this.events, this.onDone});

  final List<BloocodeChatEvent> events;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: () async {
          await BloocodeChat.open(
            context,
            config: _config,
            onEvent: events.add,
            strings: const BloocodeChatStrings(loading: 'Loading chat'),
          );
          onDone?.call();
        },
        child: const Text('Help', textDirection: TextDirection.ltr),
      ),
    );
  }
}

/// Pumps for a second of frames. The loading spinner never settles.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('shows the loading screen, then the error screen on timeout',
      (tester) async {
    final events = <BloocodeChatEvent>[];
    await tester.pumpWidget(_app(_Launcher(events: events)));
    await tester.tap(find.text('Help'));
    await _settle(tester);

    expect(find.byType(BloocodeChatPage), findsOneWidget);
    expect(find.text('Loading chat'), findsOneWidget);

    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);
    expect(find.text("Chat couldn't load"), findsOneWidget);
    expect(events.single, isA<BloocodeChatFailedToLoad>());

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Back to loading; the error overlay is fading out.
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);
    expect(events.whereType<BloocodeChatFailedToLoad>(), hasLength(2));
  });

  testWidgets('the close button on the error screen returns to the app',
      (tester) async {
    final events = <BloocodeChatEvent>[];
    var done = false;
    await tester.pumpWidget(
      _app(_Launcher(events: events, onDone: () => done = true)),
    );
    await tester.tap(find.text('Help'));
    await _settle(tester);
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);

    await tester.tap(find.text('Close'));
    await _settle(tester);
    expect(find.byType(BloocodeChatPage), findsNothing);
    expect(done, isTrue);
    expect(events.last, isA<BloocodeChatClosed>());
  });

  testWidgets('the system back button closes the chat', (tester) async {
    final events = <BloocodeChatEvent>[];
    var done = false;
    await tester.pumpWidget(
      _app(_Launcher(events: events, onDone: () => done = true)),
    );
    await tester.tap(find.text('Help'));
    await _settle(tester);

    final handled = await tester.binding.handlePopRoute();
    expect(handled, isTrue);
    await _settle(tester);
    expect(find.byType(BloocodeChatPage), findsNothing);
    expect(done, isTrue);
    expect(events.single, isA<BloocodeChatClosed>());
  });

  testWidgets('an embedded view has no close button', (tester) async {
    final controller = BloocodeChatController();
    await tester.pumpWidget(
      _app(BloocodeChatView(config: _config, controller: controller)),
    );
    expect(controller.isAttached, isTrue);
    expect(await controller.goBack(), isFalse);
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Close'), findsNothing);

    await tester.pumpWidget(_app(const SizedBox()));
    expect(controller.isAttached, isFalse);
  });

  testWidgets('a new user reloads the chat', (tester) async {
    final events = <BloocodeChatEvent>[];
    Widget view(BloocodeUser? user) => _app(
          BloocodeChatView(config: _config, user: user, onEvent: events.add),
        );
    await tester.pumpWidget(view(null));
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);
    expect(find.text('Try again'), findsOneWidget);

    await tester.pumpWidget(
      view(const BloocodeUser(email: 'a@b.co', userHash: 'bad')),
    );
    await _settle(tester);
    expect(find.text('Connecting you to support…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);
    expect(events.whereType<BloocodeChatFailedToLoad>(), hasLength(2));
  });
}
