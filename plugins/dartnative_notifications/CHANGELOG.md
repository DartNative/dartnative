## 1.2.0

- On Android, a notification can go to a channel of the app's own, with its
  own sound, vibration and importance.
- `createChannel` makes an Android channel ahead of time, `channels()`
  reads the app's channels as the user left them, and `deleteChannel`
  deletes one the app no longer uses.
- On Android, a conversation banner from `showChat` lists the conversation's
  earlier lines and can show as a group conversation.
- On Android, a notification can carry a group, a count for the app's icon, a
  colour and how much of it the lock screen shows.
- On iOS, a notification can carry a category, a thread, a badge number and a
  sound of its own, and choose what shows while the app is open.
- On iOS, a notification with `presentSound: false` and no sound of its own
  is silent, also while the app is closed.
- `active()` lists the app's notifications the system shows now.
- On iOS, push notifications reach the notification delegate that was set up
  before the plugin's, such as a push plugin's.
- On iOS, when dartnative_firebase is in the same app, the plugin no longer
  drops your own notification delegate when it is set up again, for example
  after a hot restart.
- On iOS, `donateMessageInteraction` tells the system whom the user writes
  to, so the share sheet can suggest them.
- Log lines no longer carry a tap's payload or the text of a system error.

## 1.1.0

- `show` and `showChat` take `at`, a date and time to show the notification
  at. A local time follows the device's clock, also after the user sets the
  clock or travels to another time zone; a UTC time is one moment.
- `pending()` lists the scheduled notifications that have not shown yet.
- `permissionStatus()` reads whether the app's notifications are on, without
  asking, and follows what the user changes in Settings.
- On Android, a scheduled notification now shows while the app is closed and
  after the phone restarts. Before, one scheduled with `delaySeconds` showed
  only while the app was running.
- Release builds no longer print the plugin's own log lines.

## 1.0.4

- On Android, a notification tap that opened the app is no longer reported a
  second time when the app is reopened.

## 1.0.3

- A tap or a permission answer that arrives during a hot restart no longer
  reaches the restarted app.
- On Android, asking for permission while the system dialog is already up
  now waits for that dialog's answer.
- On Android, an interrupted permission dialog no longer asks the user to
  turn notifications on in Settings.

## 1.0.2

- Apps now build for the iOS simulator with Xcode 26.

## 1.0.1

- Apps now build with Xcode 27.

## 1.0.0

- First release: show local notifications on iOS and Android, with tap
  handling and chat-style notifications that show the sender's picture.
