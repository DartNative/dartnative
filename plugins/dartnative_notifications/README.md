# dartnative_notifications

Local notifications for DartNative — show alerts, handle taps, and (on iOS 15+) post
chat-style Communication Notifications with a sender avatar. iOS and Android.

## Why you'll like it

- **Simple to fire**: `show(id, title, body)` and you're done; tap handling is one `setup` call.
- **Reminders that keep time**: schedule for a date and time with `at`, list what is still to come
  with `pending()`; a scheduled notification shows while the app is closed and after a restart.
- **Permission built in**: `requestPermission()` returns whether the user said yes, and
  `permissionStatus()` reads the current setting without asking.
- **Communication Notifications**: `showChat(...)` renders the iOS 15+ messaging style (sender
  name + avatar via `INSendMessageIntent`), falling back to a plain notification elsewhere.
- **Each platform's own settings**: Android channels with their own sounds, groups, a count for the
  app's icon and conversation banners that keep the earlier lines; on iOS a category, a thread, a
  badge number, a sound of your own and what shows while the app is open.

## Highlights

- **`DartNativeNotifications.setup({onTap})`**: wire a tap handler (receives the payload).
- **`requestPermission()`** → `Future<bool>` (alert / badge / sound).
- **`permissionStatus()`** → `Future<NotificationPermission>`: `granted`, `denied`, `notDetermined`
  or `provisional`, read without asking.
- **`show({id, title, body, payload, delaySeconds, at})`**: a standard notification, now or later.
- **`showChat({id, senderName, body, avatar, payload, delaySeconds, at})`**: Communication
  Notification (iOS 15+).
- **`pending()`** → `Future<List<PendingNotification>>`: the scheduled ones still to come, each with
  its `id`, `title`, `body`, `payload` and `fireAt`.
- **`cancel(id)` / `cancelAll()`**: cancel one notification, scheduled or shown, or all of them.
- **`android:` / `ios:`** on `show` and `showChat`: `AndroidNotificationDetails` (channel, group,
  count, colour, lock screen visibility) and `IOSNotificationDetails` (category, thread, badge
  number, sound, what shows while the app is open).
- **`showChat(messages: [...])`**: the conversation's lines on Android, oldest first.
- **`createChannel(channel)` / `channels()` / `deleteChannel(channelId:)`**: make an Android channel,
  read the app's channels, and delete one the app no longer uses.
- **`active()`** → `Future<List<ActiveNotification>>`: the app's notifications the system shows now.
- **`donateMessageInteraction(...)`**: tell iOS whom the user writes to, for the share sheet's
  suggestions.

## Install

```yaml
dependencies:
  dartnative_notifications: ^1.2.0   # from dartpub.dev
```

```bash
dn pub get
```

```dart
void main() {
  DartNativePluginRegistrant.registerAll();
  runApp(const MyApp());
}
```

## Quick look

```dart
import 'package:dartnative_notifications/dartnative_notifications.dart';
```

Set up tap handling, ask for permission, then fire one:

```dart
DartNativeNotifications.setup(onTap: (payload) => openRoute(payload));
await DartNativeNotifications.requestPermission();

DartNativeNotifications.show(
  id: 'welcome',
  title: 'Welcome 👋',
  body: 'Thanks for installing.',
  payload: '/home',
);
```

Schedule a reminder for a time on the clock, and check what is still to come:

```dart
DartNativeNotifications.show(
  id: 'leave-now',
  title: 'Time to leave',
  body: 'Your table is at 9:30.',
  at: DateTime(2026, 12, 31, 21, 5), // 21:05 on the device's clock
);

final pending = await DartNativeNotifications.pending();
final reminderSet = pending.any((n) => n.id == 'leave-now');

final remindersOn =
    await DartNativeNotifications.permissionStatus() == NotificationPermission.granted;
```

A chat-style Communication Notification (iOS 15+):

```dart
DartNativeNotifications.showChat(
  id: 'msg-42',
  senderName: 'Ada',
  body: 'See you at 5?',
  avatar: avatarBytes, // Uint8List
);
```

## Scheduling

`show` and `showChat` show a notification now, or later with one of:

- **`delaySeconds`**: after that many seconds.
- **`at`**: at a date and time. A local `DateTime`, such as `DateTime(2026, 12, 31, 21, 5)`, is a
  time on the device's clock: it shows when the clock reads 21:05 on that day, in the time zone the
  device is in by then, also after the user sets the clock or travels. A UTC `DateTime` is one
  moment, whatever the clock shows then. `at` must be in the future, and `delaySeconds` and `at`
  don't go together: either mistake throws an `ArgumentError`.

A scheduled notification shows while the app is closed and after the device restarts. Showing
another notification with the same `id` replaces it, and `cancel(id)` removes it. `pending()` lists
the ones still to come, read from the system (iOS) or from the plugin's own record of its alarms
(Android), so it agrees with what will show.

On Android a notification shows at the exact second when the app may set exact alarms: on Android
11 and earlier always; on Android 12 and later when the app's `AndroidManifest.xml` asks for it,

```xml
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
```

and, on Android 14 and later, the user also allows **Alarms & reminders** for the app in Settings.
Without it Android may show the notification later than asked, by up to an hour for one scheduled
hours ahead, and the plugin prints a warning once.

## Android channels, groups and conversations

On Android every notification goes to a channel, and the user turns each channel's sound,
vibration and banner on or off in Settings. Without `android:` a notification goes to the plugin's
own channel. Give it a channel of the app's own to choose its sound, its vibration and how much it
interrupts:

```dart
const chats = AndroidNotificationChannel(
  'chats',
  'Chats',
  description: 'Messages from your contacts.',
  importance: NotificationImportance.high,
  sound: 'message_tone', // android/app/src/main/res/raw/message_tone.ogg
);

const quietChats = AndroidNotificationChannel(
  'chats-quiet',
  'Chats (quiet)',
  importance: NotificationImportance.high,
  playSound: false,
  enableVibration: false,
);
```

A channel is made the first time a notification names it. Android then keeps its sound, vibration
and importance as they were, so a setting that changes (sound on or off) is a second channel, as
above. `createChannel(channel)` makes one before anything is shown, for example the channel a push
service posts to, and `channels()` reads the app's channels with what the user changed.

A channel the app no longer uses, for example one an earlier version made, goes with
`deleteChannel(channelId: 'old-chats')`. Android keeps what it knew of it: a channel made again with
the same id comes back as the user left it.

A conversation banner lists the room's lines. Show it again under the same `id` with one more line
to add a message; the banner is replaced, not stacked:

```dart
DartNativeNotifications.showChat(
  id: roomId,
  senderName: 'Ada',
  body: 'See you at 5?',
  avatar: avatarBytes,
  payload: roomId,
  messages: [
    NotificationMessage('Are you coming?', firstTime),
    NotificationMessage('See you at 5?', DateTime.now()),
  ],
  android: AndroidNotificationDetails(
    channel: chats,
    groupKey: 'chats',          // gathered with the other chats
    number: unreadCount,        // the count launchers show on the app's icon
    color: Color(0xFF2C5FEC),   // the small icon and the app's name
    visibility: NotificationVisibility.public, // shown whole on the lock screen
    groupConversation: true,
  ),
);
```

Sound files go in `android/app/src/main/res/raw/` and are named without their extension. When the
app's release build shrinks resources, keep them with a `res/raw/keep.xml`:

```xml
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@raw/message_tone"/>
```

## iOS: category, badge, sound and the app in front

```dart
DartNativeNotifications.show(
  id: 'activity',
  title: 'New followers',
  body: 'Ada and 2 others followed you.',
  ios: IOSNotificationDetails(
    categoryIdentifier: 'activity',
    threadIdentifier: 'activity', // gathered in Notification Center
    badgeNumber: 4,               // the number on the app's icon
    sound: 'tone.caf',            // a sound file in the app's bundle
    presentList: true,            // added to the notification list while the app is open
  ),
);
```

While the app is open, a notification shows as a banner with its sound and badge; `presentBanner`,
`presentList`, `presentSound` and `presentBadge` choose for each notification. With
`presentSound: false` and no `sound` of its own, a notification is silent, also while the app is
closed; a notification that sets neither plays the default sound. A `badgeNumber` of 0
takes the number off the icon, and iOS then clears the app's notifications from Notification Center,
that one included. For `showChat`, `threadIdentifier` names the conversation; it defaults to the
`id`.

## What is shown now

`active()` lists the app's notifications the system shows now, with their `id`, `title`, `body`
and `payload`; on Android also their channel, group, count and a conversation's lines, and on iOS
their thread, category and badge number. On Android it also lists the notifications a push service
or another part of the app posted.

```dart
final shown = await DartNativeNotifications.active();
final roomsShown = shown.map((n) => n.id).toList();
```

## Share sheet suggestions (iOS)

Each time the user sends a message to one person, tell iOS, and it learns whom to suggest at the
top of the share sheet:

```dart
await DartNativeNotifications.donateMessageInteraction(
  conversationId: roomId,
  recipientId: contactId,
  recipientName: 'Ada',
  recipientImage: avatarBytes, // JPEG or PNG; leave it out for none
  serviceName: 'My Chat',
);
```

It needs the send-message intent in `Info.plist`, as `showChat` does (see below). On Android it does
nothing and answers `false`.

## Platform setup

The [`example/`](./example) is wired up exactly as below — copy from it.

### iOS

Basic notifications need no setup — the prompt comes from `requestPermission()`.

`showChat` uses iOS 15+ Communication Notifications, which need **two** things on your app target:

1. The **Communication Notifications** capability (Xcode → Signing & Capabilities → +; it adds an
   entry to `Runner.entitlements`).
2. The send-message intent declared in `ios/Runner/Info.plist`:
   ```xml
   <key>NSUserActivityTypes</key>
   <array>
     <string>INSendMessageIntent</string>
   </array>
   ```

Without both, `showChat` falls back to a plain notification.

`donateMessageInteraction` needs the same `NSUserActivityTypes` entry in `Info.plist` (the
capability is not needed for it).

The plugin works beside a push plugin, or a notification delegate of the app's own: it keeps the
delegate that was set up before it and hands it every push notification and every call it does not
use.

A notification's own `sound` is a file in the app's bundle or in its `Library/Sounds` folder,
named with its extension (`.caf`, `.aiff` or `.wav`).

### Android

The `POST_NOTIFICATIONS` (Android 13+), `VIBRATE` and `RECEIVE_BOOT_COMPLETED` permissions are
declared **for you** (merged from the plugin manifest); the runtime prompt comes from
`requestPermission()`. `RECEIVE_BOOT_COMPLETED` lets the plugin set its scheduled notifications
again after the phone restarts. For exact times, see [Scheduling](#scheduling).

Notification **taps are delivered automatically** — the plugin watches the Activity lifecycle
(`Application.ActivityLifecycleCallbacks`) and reads the tap `Intent` itself, so you no longer
forward `handleIntent`. Each tap is delivered once: reopening the app later, from its icon or the
recent apps, does not report it again. A few small things remain:

1. **`setIntent(intent)` in `onNewIntent`.** Automatic with `DartNativeActivity` — the base class
   already does it. Only a CUSTOM activity (not extending `DartNativeActivity`) needs the standard
   one-liner:
   ```kotlin
   override fun onNewIntent(intent: Intent) {
     super.onNewIntent(intent)
     setIntent(intent)   // required for warm notification taps
   }
   ```

2. **`android:launchMode="singleTop"`** on your Activity in `AndroidManifest.xml`, so a warm tap
   reuses the running Activity (via `onNewIntent`) instead of stacking a duplicate:
   ```xml
   <activity … android:launchMode="singleTop" >
   ```

3. **A small-notification icon** (`notification_icon`). **This one matters** — get it wrong and the
   status-bar / banner icon shows as a **solid black (or grey) square**.

   Android tints the small icon using **only its alpha channel**: every non-transparent pixel is
   painted the notification colour, transparent pixels stay clear. A full-colour, fully-opaque icon
   (e.g. your launcher icon) therefore becomes one solid tinted rectangle. The icon must be a
   **white silhouette on a transparent background** — the logo shape opaque (white), everything else
   fully transparent.

   Create `notification_icon.png` at these sizes and drop one in each density folder:

   | folder                     | size (px) |
   |----------------------------|-----------|
   | `res/drawable-mdpi/`       | 24 × 24   |
   | `res/drawable-hdpi/`       | 36 × 36   |
   | `res/drawable-xhdpi/`      | 48 × 48   |
   | `res/drawable-xxhdpi/`     | 72 × 72   |
   | `res/drawable-xxxhdpi/`    | 96 × 96   |

   Tips: keep ~12–15% transparent padding so the glyph isn't clipped; the RGB colour is irrelevant
   (only alpha is used), but exporting it white avoids surprises. From a logo that already has a
   transparent background you can generate all five with Python/Pillow:

   ```python
   from PIL import Image
   src = Image.open("logo_on_transparent.png").convert("RGBA")
   glyph = src.crop(src.getchannel("A").getbbox())          # tight-crop to the shape
   white = Image.new("RGBA", glyph.size, (255, 255, 255, 255))
   white.putalpha(glyph.getchannel("A"))                    # white where the logo is
   for folder, s in {"mdpi":24,"hdpi":36,"xhdpi":48,"xxhdpi":72,"xxxhdpi":96}.items():
       white.resize((s, s), Image.LANCZOS).save(f"res/drawable-{folder}/notification_icon.png")
   ```

   The plugin resolves it for you — you don't pass an icon name. It looks up `notification_icon`,
   then `app_icon`, and only falls back to the (square-looking) launcher icon if neither exists:

   ```kotlin
   // DNNotificationsBridge.kt
   NotificationCompat.Builder(ctx, CHANNEL_ID)
       .setSmallIcon(smallIconRes(ctx))    // @drawable/notification_icon → @drawable/app_icon → launcher
       .setColor(notificationColor(ctx))   // @color/notification_color if defined, else system default
       …

   private fun smallIconRes(ctx: Context): Int {
       for (name in listOf("notification_icon", "app_icon")) {
           val id = ctx.resources.getIdentifier(name, "drawable", ctx.packageName)
           if (id != 0) return id
       }
       return ctx.applicationInfo.icon    // ← full-colour launcher = the grey/black square
   }
   ```

4. **(Optional) Brand tint.** Define `<color name="notification_color">#FF2C5FEC</color>` in
   `res/values/colors.xml` to tint the small icon + app-name label. Omit it for the system default
   (usually white, which reads best on a dark shade).

> **Chat avatars** (`showChat`) need no setup — if you don't pass avatar bytes, the plugin uses your
> app's launcher icon for the sender, so the avatar slot never shows a black square.

> **Using this plugin's `requestPermission()`**? The permission result is delivered
> **automatically**: `DartNativeActivity` dispatches activity events to plugins
> (`DNActivityEvents` in the core runtime) and this plugin self-registers — without it the
> permission Future would wait forever. Only a CUSTOM activity (not extending
> `DartNativeActivity`) still forwards manually:
> ```kotlin
> override fun onRequestPermissionsResult(
>   requestCode: Int, permissions: Array<out String>, grantResults: IntArray,
> ) {
>   super.onRequestPermissionsResult(requestCode, permissions, grantResults)
>   com.dartnative.notifications.DNNotificationsBridge.onRequestPermissionsResult(requestCode, grantResults)
> }
> ```

## Example

The [`example/`](./example) app posts standard and chat-style notifications, schedules one for the
next minute, lists the pending ones and reads the permission status. Borrow from it freely.
`example/lib/notifications_check.dart` uses every option on a device and reads back what the system
kept.

The example's Runner target has no Communication Notifications setup, so on iOS its chat-style
notifications show as plain ones. To see them with the sender's picture, add the
**Communication Notifications** capability to the example's Runner target; its `Info.plist`
already lists `INSendMessageIntent`.

## Credits & license

Android side ported from
[`flutter_local_notifications`](https://github.com/MaikuB/flutter_local_notifications) (BSD-3-Clause);
iOS built on `UNUserNotificationCenter`.

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
