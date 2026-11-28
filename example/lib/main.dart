import 'package:bloocode_chat/bloocode_chat.dart';
// Flutter 3.47 and later move Material to the material_ui package. The
// example keeps the classic import so it runs on every supported Flutter
// version (3.27 and later).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Lendocredit's widget settings. The widget key is public: it is the same
/// value the website's script tag uses.
const chatConfig = BloocodeChatConfig(
  widgetKey: 'BLW_BTNVKZCOXECCL9PDNOGXFAK10NGP',
  color: Color(0xFF0B2368),
);

void main() => runApp(const ExampleApp());

/// A small app that opens the support chat.
class ExampleApp extends StatelessWidget {
  /// Creates the app.
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Support chat',
      theme: ThemeData(colorSchemeSeed: chatConfig.color),
      home: const HomePage(),
    );
  }
}

/// Opens the chat as a guest or as a signed-in user.
class HomePage extends StatefulWidget {
  /// Creates the page.
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _hash = TextEditingController();
  final _log = <String>[];

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _hash.dispose();
    super.dispose();
  }

  void _onEvent(BloocodeChatEvent event) {
    setState(() => _log.insert(0, event.toString()));
  }

  Future<void> _openAsGuest() =>
      BloocodeChat.open(context, config: chatConfig, onEvent: _onEvent);

  /// In a real app the user comes from your login, and `userHash` comes from
  /// your backend, which signs the email with the identity secret.
  Future<void> _openAsUser() {
    return BloocodeChat.open(
      context,
      config: chatConfig,
      user: BloocodeUser(
        email: _email.text,
        name: _name.text,
        userHash: _hash.text,
      ),
      onEvent: _onEvent,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Support chat')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          FilledButton.icon(
            onPressed: _openAsGuest,
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Chat as a guest'),
          ),
          const SizedBox(height: 32),
          Text('Signed-in user',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'First name'),
          ),
          TextField(
            controller: _hash,
            decoration: const InputDecoration(
              labelText: 'User hash from your backend',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: _openAsUser,
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text('Chat as this user'),
          ),
          const SizedBox(height: 32),
          if (_log.isNotEmpty) ...[
            Text('Events', style: Theme.of(context).textTheme.titleMedium),
            for (final line in _log) Text(line),
          ],
        ],
      ),
    );
  }
}
