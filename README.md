# bloocode_chat

[![pub package](https://img.shields.io/pub/v/bloocode_chat.svg)](https://pub.dev/packages/bloocode_chat)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

The Bloocode support chat in your Flutter app on **Android and iOS**: the same
chat your website shows, opened full screen with one call.

- **One call.** `BloocodeChat.open()` shows the chat and completes when the
  user closes it.
- **Knows who is chatting.** Pass the logged-in user's email, name and the
  user hash from your backend, and agents see a verified customer.
- **Feels like part of your app.** Opens straight into the chat with no
  floating bubble, fills the screen on phones and tablets, keeps the input
  above the keyboard, and goes back inside the chat with the Android back
  button before leaving it.
- **Keeps people's chats apart.** When someone else signs in on the same
  device, the previous person's conversations are not shown.
- **Safe by default.** Links agents send open in the browser, never inside the
  chat. No camera or microphone stream is granted; photos go through the
  system picker.
- **No design-library lock-in.** The package UI uses only
  `package:flutter/widgets.dart`, so it works in Material, Cupertino or
  custom-styled apps.

## How it works

```text
Your backend ──► signs the user's email with the identity secret ──► userHash
     │
Your app ──► BloocodeChat.open(config, user: email + name + userHash)
               ├─ loads bloocode-widget.js with your data-bloocode-* values
               ├─ opens the chat full screen
               ├─ reports opened / closed / failed / identity rejected
               └─► returns to your app when the user closes the chat
```

## Requirements

| | Minimum |
| --- | --- |
| Flutter | 3.27 |
| Dart | 3.6 |
| Android | API 21 (Flutter's default) |
| iOS | 12.0 |

## Install

```yaml
dependencies:
  bloocode_chat: ^0.1.0
```

### Android

`android/app/src/main/AndroidManifest.xml` needs internet access, and lets
links that agents send open in other apps:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <application ...>
        ...
    </application>
    <queries>
        <intent>
            <action android:name="android.intent.action.VIEW" />
            <data android:scheme="https" />
        </intent>
        <intent>
            <action android:name="android.intent.action.SENDTO" />
            <data android:scheme="mailto" />
        </intent>
        <intent>
            <action android:name="android.intent.action.DIAL" />
            <data android:scheme="tel" />
        </intent>
    </queries>
</manifest>
```

Attachments use the system file picker. If your app declares the `CAMERA`
permission for something else, the picker offers the camera only once the user
has granted it; the photo library always works.

### iOS

Add these to `ios/Runner/Info.plist` so users can send photos:

```xml
<key>NSCameraUsageDescription</key>
<string>Take a photo to send to our support team.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Choose a photo to send to our support team.</string>
```

## Use

### 1. Configure the widget

Use the values from the script tag Bloocode gave you:

```html
<script
  src="https://bloocode-support.duckdns.org/bloocode-widget.js"
  data-bloocode-key="BLW_..."
  data-bloocode-api="https://bloocode-support.duckdns.org/api"
  data-bloocode-color="#0B2368"
  defer
></script>
```

```dart
import 'package:bloocode_chat/bloocode_chat.dart';

const chatConfig = BloocodeChatConfig(
  widgetKey: 'BLW_...',               // data-bloocode-key
  color: Color(0xFF0B2368),           // data-bloocode-color
  // apiUrl and scriptUrl default to the hosted Bloocode server.
);
```

The widget key is public (every web page with the widget shows it), so it is
fine to keep it in the app.

### 2. Open the chat

For a guest:

```dart
await BloocodeChat.open(context, config: chatConfig);
```

For a logged-in user:

```dart
await BloocodeChat.open(
  context,
  config: chatConfig,
  user: BloocodeUser(
    email: me.email,             // data-bloocode-email
    name: me.firstName,          // data-bloocode-name
    userHash: me.bloocodeHash,   // data-bloocode-user-hash, from your backend
  ),
);
```

## The user hash

> **Never put the identity secret in your app.** Anything shipped in an app
> can be extracted from it, and whoever has the secret can sign any email and
> read or send messages as any of your customers. Keep it on your server, for
> example in an environment variable, and send the app only the finished hash.

The hash proves that the email belongs to your logged-in user. Your backend
computes it for each user:

1. Take the user's email, trimmed and lowercased: `jane@example.com`.
2. Compute HMAC-SHA256 of it, keyed with your identity secret.
3. Write the result as hex: 64 lowercase characters.

Return it with the user's profile, for example from your `/me` endpoint, and
pass it to `BloocodeUser`.

**Node.js**

```js
const crypto = require('crypto');

function bloocodeUserHash(email) {
  return crypto
    .createHmac('sha256', process.env.BLOOCODE_IDENTITY_SECRET)
    .update(email.trim().toLowerCase())
    .digest('hex');
}
```

**PHP / Laravel**

```php
$hash = hash_hmac('sha256', strtolower(trim($user->email)), env('BLOOCODE_IDENTITY_SECRET'));
```

**Python**

```python
import hashlib, hmac, os

def bloocode_user_hash(email: str) -> str:
    secret = os.environ["BLOOCODE_IDENTITY_SECRET"].encode()
    return hmac.new(secret, email.strip().lower().encode(), hashlib.sha256).hexdigest()
```

**Dart server** (for example `shelf` or `dart_frog`)

```dart
import 'package:bloocode_chat/bloocode_chat_server.dart';

final hash = bloocodeUserHash(
  email: user.email,
  identitySecret: Platform.environment['BLOOCODE_IDENTITY_SECRET']!,
);
```

Only import `bloocode_chat_server.dart` in server code.

If a hash is wrong, Bloocode treats the user as a guest and the package reports
`BloocodeChatIdentityRejected`, so you can catch the mistake in development.

## Events

```dart
await BloocodeChat.open(
  context,
  config: chatConfig,
  onEvent: (event) => switch (event) {
    BloocodeChatOpened() => analytics.log('support_chat_opened'),
    BloocodeChatClosed() => analytics.log('support_chat_closed'),
    BloocodeChatFailedToLoad(:final message) => log('chat failed: $message'),
    BloocodeChatIdentityRejected() => log('check the user hash on the backend'),
  },
);
```

| Event | Meaning |
| --- | --- |
| `BloocodeChatOpened` | The chat is visible. |
| `BloocodeChatClosed` | The user closed it with its close button or the back button. |
| `BloocodeChatFailedToLoad` | The chat could not load; the user sees a retry screen. |
| `BloocodeChatIdentityRejected` | The user hash did not match the email; the user chats as a guest. |

## More

### Chat in a tab

`BloocodeChatView` puts the chat in your own layout. Without `onClose`, the
chat reopens itself when closed, which suits a tab.

```dart
final controller = BloocodeChatController();

BloocodeChatView(
  config: chatConfig,
  user: currentUser,
  controller: controller,
);

// Send the Android back button into the chat first:
if (!await controller.goBack()) { /* leave the tab */ }
```

### Logging out

With `separateUsers` on (the default), the next person to open the chat on
the device never sees the previous person's conversations, whether they sign
in as someone else or chat as a guest. If the user logs out while a
`BloocodeChatView` is on screen, call `controller.logout()` as well.

### Text

The loading and error screens can be translated:

```dart
BloocodeChat.open(
  context,
  config: chatConfig,
  strings: const BloocodeChatStrings(
    loading: 'Connexion au support…',
    errorTitle: 'Le chat ne se charge pas',
    errorMessage: 'Vérifiez votre connexion et réessayez.',
    tryAgain: 'Réessayer',
    close: 'Fermer',
  ),
);
```

The chat itself is set up in the Bloocode dashboard.

## Troubleshooting

**Agents see the user as a guest.** The hash does not match. Check that your
backend lowercases and trims the email before signing, and signs with the
identity secret for this widget key. Listen for `BloocodeChatIdentityRejected`.

**The error screen appears.** The device could not download
`bloocode-widget.js` within `loadTimeout` (25 seconds by default). The user
can tap Try again.

**Links do nothing on Android 11 or later.** Add the `<queries>` block above.

## Example

See [`example/`](example) for a complete app with the Android and iOS setup.

## License

MIT. See [LICENSE](LICENSE).
