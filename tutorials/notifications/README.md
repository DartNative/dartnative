# Notifications, local & push

The finished code for the [notifications tutorial](https://dartnative.com/tutorials/notifications),
with two screens:

- **Local and push**: permission, a local alert, the chat-style banner with
  an avatar, the push token, and the messages that arrive while the app is
  open.
- **Encrypted push**: encrypt a message, decrypt it in the app, then send it
  to your phone as a real push and see it decrypted in the notification.

```sh
dn pub get
dn run
```

The app runs with no setup: local notifications and the decryption on screen
work at once. Real pushes need the steps below.

## Where the decryption is

| File | What it does |
|---|---|
| `lib/push_message.dart` | encrypts and decrypts a message, for both platforms |
| `lib/main.dart` | `notificationServiceMain` (iOS) and `onPush` (Android) decrypt a push, with the app closed too |
| `lib/screens/encrypted_push.dart` | the screen to try it |
| `ios/NotificationServiceExt/` | the iOS extension, with no decryption in Swift |

The [push notifications guide](https://dartnative.com/docs/guides/push-notifications)
explains every step, to do the same in your own app.

## Set up real pushes

You need a Firebase project and a phone. On iOS you also need an Apple
Developer membership.

**iOS.** Open `ios/Runner.xcworkspace` in Xcode, then change these, with
**All** chosen above the capabilities:

| Where | What |
|---|---|
| Runner, Signing & Capabilities | your Team, and a bundle identifier of your own |
| NotificationServiceExt, Signing & Capabilities | the same Team, and the same identifier followed by `.NotificationServiceExt` |

The Push Notifications and Keychain Sharing capabilities are already there.
Then, in the [Firebase console](https://console.firebase.google.com):

1. Add an iOS app with your bundle identifier, and put its
   `GoogleService-Info.plist` in `ios/Runner/`.
2. Upload your APNs key, in Project settings > Cloud Messaging.

**Android.** Set your own `applicationId` in `android/app/build.gradle.kts`,
add an Android app with it in the Firebase console, and put its
`google-services.json` in `android/app/`.

## Send an encrypted push

1. In the Firebase console, open Project settings > Service accounts and
   choose Generate new private key. The file can send pushes to all your
   users: keep it outside this project and never commit it.
2. Run the app with `dn run --release`. On an iPhone, a debug build can't
   decrypt in the extension.
3. In **Encrypted push**, encrypt a message and copy the command.
4. Close the app, then run the command on your computer with the path of
   your service account file:

   ```sh
   dn pub run scripts/send_push.dart \
     --account ~/keys/service-account.json --token <token> --message <text>
   ```

The notification shows your message. If it shows "New message" instead, see
[If it does not work](https://dartnative.com/docs/guides/push-notifications#if-it-does-not-work).

## Android's status bar icon

The project ships `notification_icon.png` in five sizes. It must be a white
shape on a transparent background, because Android only uses its
transparency: a full-colour icon shows as a solid square. The
[`dartnative_notifications` page](https://dartpub.dev/plugins/dartnative_notifications)
says how to make one.
