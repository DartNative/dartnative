# Push notifications

Your app's own Dart can decrypt a push before its notification shows, on iOS
and Android, with the app closed. You write the decryption once, in Dart, and
both platforms use it. Before DartNative 1.14.0, iOS needed a second copy of
that code, written in Swift.

This guide starts with receiving a push. Then it builds the whole path: an
encrypted message leaves your server, the phone decrypts it, and the user
sees the real text.

Two plugins do the work:
[`dartnative_firebase`](https://dartpub.dev/plugins/dartnative_firebase)
receives pushes through Firebase, and
[`dartnative_notifications`](https://dartpub.dev/plugins/dartnative_notifications)
shows a notification from your Dart code.

## Receive a push

First follow the **Platform setup** part of the
[`dartnative_firebase` page](https://dartpub.dev/plugins/dartnative_firebase):
the Firebase files for each platform, and the Push Notifications capability
on iOS. Then, in your app:

```dart
await Firebase.initializeApp();
FirebaseMessaging.setup();

await FirebaseMessaging.requestPermission();
final token = await FirebaseMessaging.getToken(); // send it to your server

FirebaseMessaging.onMessage.listen((message) {
  // a push that arrived while the app was open
});

FirebaseMessaging.onMessageOpenedApp.listen((message) {
  // the user tapped a notification
});
```

The [notifications tutorial](https://dartnative.com/tutorials/notifications)
builds a whole screen with these calls.

## How decryption works

A push passes through Apple's or Google's servers. If your app sends private
messages, the sender encrypts the text. The push then carries a general
alert, such as "New message", and the encrypted text beside it.

```
sender            your server         the phone
encrypts   ──►    sends the push ──►  Dart decrypts  ──►  "See you at 5?"
```

- **On iOS,** the push starts a small program inside your app, called a
  notification service extension. It runs your app's Dart without any screen
  and hands it the push. Your function returns the real text, and iOS shows
  it.
- **On Android,** the push starts your Dart directly. It decrypts the text
  and shows the notification.

When a text can't be decrypted, the user sees the general alert instead.

## The code both platforms share

Put this in a file of its own, `lib/push_message.dart`:

```dart
import 'dart:convert';

import 'package:dartnative_crypto/dartnative_crypto.dart';
import 'package:dartnative_secure_storage/dartnative_secure_storage.dart';

const pushKeys = SecureStorage();

/// In the app, once you have the key (32 bytes, as base64).
Future<void> saveMessageKey(String key) =>
    pushKeys.write(key: 'message_key', value: key);

/// The text of a push, or null when we can't read it.
Future<String?> openMessage(Map<String, Object?> data) async {
  try {
    final sealed = data['message'];
    final key = await pushKeys.read(key: 'message_key');
    if (sealed is! String || key == null) return null;
    final bytes = await AES.decrypt(base64Decode(sealed), base64Decode(key));
    return utf8.decode(bytes);
  } catch (e) {
    print('push not decrypted: $e');
    return null; // the general alert shows instead
  }
}
```

`message` is what `AES.encrypt` returns, as base64. If your server encrypts
in another language, use AES-GCM and send the 12-byte nonce, the encrypted
text and the 16-byte tag, in that order.

This example uses one key that the sender and the phone already share.
[`dartnative_crypto`](https://dartpub.dev/plugins/dartnative_crypto) also has
key exchange, so two people can agree on a key that your server never sees.

## iOS: the notification service extension

You need DartNative 1.14.0 or later. You make the extension once in Xcode,
and the rest is Dart.

### 1. Add the extension

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Choose File > New > Target, then Notification Service Extension.
3. Name it `NotificationServiceExt`, with Swift as the language and Runner
   under Embed in Application. If Xcode asks to activate the new scheme,
   choose Cancel.
4. Select the new target. In its General tab, set Minimum Deployments to the
   iOS version of your app. Xcode picks the newest one, and the extension
   would not run on older iPhones.
5. In its Signing & Capabilities tab, choose the same Team as Runner.

### 2. Let both read the key

The extension is a separate program, so it can only read keys that the app
shares with it. Do this for **both targets, Runner and
NotificationServiceExt**:

1. Open Signing & Capabilities, and choose **All** above the list, not Debug
   or Release.
2. Click + Capability and add Keychain Sharing.
3. Add one group with the same name in both, for example
   `com.example.app.shared`. If your app already has a group there, use that
   one in both, or put the new one first in both lists.

There is nothing to change in Dart: your app now saves its keys in that group.
A key your app saved before this step stays private to the app, so save it
again under a new name.

### 3. Name the extension in `pubspec.yaml`

`target` is the name you gave it in Xcode. `plugins` lists the ones its Dart
uses; the others are not available there.

```yaml
dartnative:
  ios:
    notificationService:
      target: NotificationServiceExt
      plugins:
        - dartnative_crypto
        - dartnative_secure_storage
```

Then run `dn pub get`. It tells you when a plugin is missing from the list.

### 4. Replace the Swift file

Xcode made `NotificationService.swift`. Its whole content becomes:

```swift
import dartnative_extension

class NotificationService: DartNativeNotificationService {}
```

Keep the name `NotificationService`: Xcode's `Info.plist` points at it. Xcode
shows an error on the import until you have built the app once with
`dn run` or `dn build ios`. You don't need to run `pod install` yourself.

### 5. Write the Dart function

Put it in the file that holds `main`:

```dart
import 'package:dartnative/dartnative.dart';

import 'dartnative_plugin_registrant.dart';
import 'push_message.dart';

@pragma('vm:entry-point')
void notificationServiceMain() {
  DartNativePluginRegistrant.registerAll();
  runNotificationService((request) async {
    final text = await openMessage(request.payload);
    if (text == null) return null; // show the push as it came
    return NotificationContent(body: text);
  });
}
```

`request` has the push's `title`, `subtitle` and `body`, and everything it
carries in `payload`. `NotificationContent` takes `title`, `subtitle`,
`body`, `badge`, `threadIdentifier` and `categoryIdentifier`. A field you
leave out keeps what the push came with.

### 6. Send the push

iOS starts the extension only for a push that shows an alert and carries
`mutable-content`. With Firebase's HTTP API:

```json
{
  "message": {
    "token": "<the phone's token>",
    "data": { "message": "<the encrypted text, as base64>" },
    "apns": {
      "payload": {
        "aps": {
          "alert": { "title": "Ada", "body": "New message" },
          "sound": "default",
          "mutable-content": 1
        }
      }
    }
  }
}
```

**The alert you send should always make sense on its own.** It shows as it
is when your function returns null, throws, or takes longer than about 30
seconds.

A push holds 4 KB in all. For a longer message, send the push without its
text and let the app fetch it.

### 7. Try it on an iPhone

Use `dn run --release`. A debug build can't run Dart in the extension on an
iPhone, and each push shows as it came.

Before you upload the app to Apple, give the extension the same Version and
Build as your app, in its General tab.

### If it does not work

| What you see | Likely cause | What to do |
|---|---|---|
| `dn` stops at `pod install` and asks for the extension | The name in `pubspec.yaml` is not a target in Xcode | Do step 1 first, and use the same name |
| The general alert | A debug build on an iPhone | `dn run --release` |
| The general alert, in a release build | The extension can't read the key | Compare the Keychain Sharing group in both targets, with All chosen |
| The general alert, and your function never runs | The push has no `mutable-content`, or it came from `xcrun simctl push` | Send a real push with the JSON of step 6 |
| An error about a plugin, only in the extension | The plugin is not in the `plugins` list | Add it, then run `dn pub get` |
| No push at all, though Firebase accepts it | You installed a development build over the App Store's | Delete the app and install it again |

To see the reason on the phone while you test, remove the `try` and `catch`
from `openMessage` and show the error:

```dart
runNotificationService((request) async {
  try {
    final text = await openMessage(request.payload);
    return NotificationContent(body: text ?? 'no key, or no message');
  } catch (e) {
    return NotificationContent(body: '$e'); // only while testing
  }
});
```

## Android: the background handler

Android needs no extension. Send the push as a data message, without a
`notification` part, so that Android hands it to your Dart instead of showing
it:

```json
{
  "message": {
    "token": "<the phone's token>",
    "data": { "id": "42", "sender": "Ada", "message": "<the encrypted text, as base64>" },
    "android": { "priority": "high" }
  }
}
```

Then decrypt it and show the notification yourself:

```dart
@pragma('vm:entry-point')
Future<void> onPush(RemoteMessage message) async {
  DartNativePluginRegistrant.registerAll();
  final text = await openMessage(message.data);
  DartNativeNotifications.show(
    id: message.data['id'] ?? message.messageId,
    title: message.data['sender'] ?? 'New message',
    body: text ?? 'New message',
  );
}

void main() async {
  DartNativePluginRegistrant.registerAll();
  await Firebase.initializeApp();
  FirebaseMessaging.setup();
  FirebaseMessaging.onBackgroundMessage(onPush);
  runApp(const MyApp());
}
```

- With the app closed, `onPush` runs on its own, without your app's
  variables. It has about 25 seconds.
- With the app open behind another one, `onPush` runs in the app.
- With the app on screen, the push arrives in `FirebaseMessaging.onMessage`.
- If the user opens the app while `onPush` runs, the app starts once it is
  done. If it is still running 2 seconds later, it is stopped and runs again
  in the app. So when you save something, save it under the message's id: a
  second run then changes nothing.

One push can serve both platforms: put `data`, `apns` and `android` in the
same message.

## Save the message for the app

The push can also save the message, so it is already there when the user opens
the app. On iOS the extension can't write to the app's own folders, so both use
a folder they share, called an App Group.

**1. Add the App Group in Xcode.** In Signing & Capabilities, with **All**
chosen, add App Groups to **both targets, Runner and
NotificationServiceExt**, and select the same group in both, for example
`group.com.example.app`.

**2. Add the two plugins to the list** in `pubspec.yaml`, and to your
dependencies:

```yaml
      plugins:
        - dartnative_crypto
        - dartnative_secure_storage
        - dartnative_path_provider # 1.1.0 or later
        - dartnative_sqlite
```

**3. Save the message** in `lib/push_message.dart`:

```dart
Future<SqliteDatabase> openMessages() => Sqlite.open(
      '${getAppGroupDirectory('group.com.example.app')}/messages.db',
      version: 1,
      singleInstance: false, // closing this one leaves the app's own open
      onCreate: (db, _) =>
          db.execute('CREATE TABLE messages (id TEXT PRIMARY KEY, body TEXT)'),
    );

Future<void> saveMessage(Object? id, String text) async {
  if (id == null) return;
  try {
    final db = await openMessages();
    try {
      await db.insert('messages', {'id': '$id', 'body': text},
          conflictAlgorithm: ConflictAlgorithm.ignore);
    } finally {
      await db.close();
    }
  } catch (e) {
    print('message not saved: $e'); // the notification still shows
  }
}
```

**4. Call it** where you decrypt, before you return or show the text. Your
server sends the message's `id` in `data`, next to `message`:

```dart
await saveMessage(request.payload['id'], text); // iOS
if (text != null) await saveMessage(message.data['id'], text); // Android
```

**5. Read the messages in the app** with `openMessages` too, and close it after
reading. Nothing tells the app that the extension saved something, so read them
when the app starts and each time it comes back to the front:

```dart
class _ChatState extends State<Chat> with WidgetsBindingObserver {
  List<String> _messages = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final db = await openMessages();
    final rows = await db.query('messages');
    await db.close();
    if (mounted) setState(() => _messages = [for (final r in rows) '${r['body']}']);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // build() shows _messages
}
```

On Android `getAppGroupDirectory` returns the app's own folder, so this is the
same code on both platforms.

- **The saved copy is a head start, not the only copy.** A push can be late or
  never arrive, so the app still gets its messages from your server. Save them
  under the same id there too: a message that arrives twice then changes
  nothing.
- **Change the database's version only in a release,** never in a code push fix.
  The extension starts with a fix later than the app does, or never, and would
  open the database with the old version.
- **Keep Hive boxes in the app's own folders,** not in the group.

## Good to know

- **After a restart,** the key can't be read until the user unlocks the phone
  once. Until then a push shows its general alert.
- **iOS keeps a saved key when the app is deleted.** On the first start of a
  new installation, save the key again.
- **The extension has no screens.** `runApp` and widgets are not available
  there.
- **The extension has little memory,** so leave large files and pictures to
  the app. Decrypting a message is light: in a chat app on an iPhone 16 Pro
  it took under 70 milliseconds and 10 to 17 MB.
- **A code push fix can reach the extension too.** Give the app and the
  extension the same App Group in Signing & Capabilities, with All chosen
  above the list. The extension then runs a fix once your app has started
  with it. If the fix stops the extension twice in a row, the extension goes
  back to the code of the release. Without a shared group it always runs the
  code of the release the user installed.
- **A push with nothing to show** (a silent push) runs your Dart through
  `FirebaseMessaging.onBackgroundMessage` on both platforms, on iOS from
  DartNative 1.15.1. The format iOS needs for it is on the
  [`dartnative_firebase` page](https://dartpub.dev/plugins/dartnative_firebase),
  under "Messages that arrive while the app is closed".
