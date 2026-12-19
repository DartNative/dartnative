## 1.1.0

- On iOS, `onBackgroundMessage` runs its handler for a silent push while the
  app is in the background or closed, as on Android (DartNative 1.15.1 and
  later). Your `AppDelegate` needs no code for it. The README shows the push
  format iOS needs.

## 1.0.5

- On Android, when the user opens the app while a message is handled with
  the app closed, the app starts once the handler is done, so the two never
  write the same files at once (DartNative 1.14.0 and later). A handler still
  running 2 seconds after the app was opened is stopped and runs again in the
  app. The README says how to write a handler for that.
- On Android, a message that arrives just as the app starts is handled in the
  app, never in a second isolate beside it.

## 1.0.4

- A hot restart while Firebase is still working on a request (the token, the
  notification permission, a topic, the unsent crash reports) no longer
  closes the app, on iOS and Android.
- On Android, a new token, a message or a notification tap that arrives
  during a hot restart no longer closes the app.
- `getToken()` that times out no longer closes the app when the token
  arrives later.
- On Android, listeners set up before `runApp` keep working after a hot
  restart.

## 1.0.3

- On iOS, the plugin keeps the push notifications and passes every other
  notification on to dartnative_notifications, or to your own handler set up
  before it, instead of taking them all.
- On iOS, the plugin prints nothing unless the framework's verbose log is on,
  and never a token or a notification's content.
- On iOS, the hook that hands the device token to Firebase is installed once,
  however often setup runs.

## 1.0.2

- On Android, a background message that arrives while the app is running is
  now handled inside the app.
- On Android, notification taps and the answer to the notification
  permission prompt now reach your app without any code in its activity.
- On Android, each notification tap is delivered only once, even after the
  app restarts.

## 1.0.1

- On Android, the plugin no longer prints log lines when the app starts.

## 1.0.0

- First release: Crashlytics crash reports and Cloud Messaging push
  notifications from Firebase, on iOS and Android.
