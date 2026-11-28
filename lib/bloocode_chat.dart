/// Bloocode support chat for Flutter on Android and iOS.
///
/// Call [BloocodeChat.open] to show the chat full screen. Pass a
/// [BloocodeUser] with a `userHash` from your backend so support agents know
/// who they are talking to.
///
/// Never put the Bloocode identity secret in your app. Compute the user hash
/// on your server (see `package:bloocode_chat/bloocode_chat_server.dart`).
library;

import 'src/chat_page.dart';
import 'src/chat_user.dart';

export 'src/chat_config.dart' show BloocodeChatConfig, bloocodeDefaultHost;
export 'src/chat_event.dart'
    show
        BloocodeChatClosed,
        BloocodeChatEvent,
        BloocodeChatFailedToLoad,
        BloocodeChatIdentityRejected,
        BloocodeChatOpened;
export 'src/chat_page.dart' show BloocodeChat, BloocodeChatPage;
export 'src/chat_strings.dart' show BloocodeChatStrings;
export 'src/chat_user.dart' show BloocodeUser;
export 'src/chat_view.dart' show BloocodeChatController, BloocodeChatView;
export 'src/ui.dart' show bloocodeDefaultColor;
