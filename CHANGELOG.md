## 0.1.0

- First release.
- `BloocodeChat.open()` shows the Bloocode support chat full screen and
  completes when the user closes it.
- `BloocodeUser` signs in logged-in users with an email, first name and a user
  hash computed by your backend.
- `BloocodeChatView` and `BloocodeChatController` for a chat inside your own
  layout, such as a tab.
- Opens straight into the chat, full screen on phones and tablets, with the
  floating launcher and greeting hidden.
- Android back button goes back inside the chat before closing it.
- Keeps different users' chats apart on a shared device.
- Links, emails, phone numbers and downloads open outside the chat.
- Events: opened, closed, failed to load, identity rejected.
- Native loading and retry screens that work with Material, Cupertino or
  custom-styled apps.
- `package:bloocode_chat/bloocode_chat_server.dart` computes user hashes for
  Dart backends.
