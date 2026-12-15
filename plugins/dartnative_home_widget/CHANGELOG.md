## 0.2.1

- On Android, when the user opens the app while a button's handler runs with
  the app closed, the app starts once the handler is done, so the two never
  write the same files at once (DartNative 1.14.0 and later). A handler still
  running 2 seconds after the app was opened is stopped and runs again in the
  app.
- On Android, buttons pressed just before the app opens are handled in the
  app, never in a second isolate beside it.
- On Android, a button pressed with the app closed now runs its handler also
  after a push handler or a background task that loaded this plugin. Before,
  the press waited until the app was opened.

## 0.2.0

- A widget can be set up per copy: list it with `configurable: true`, give
  its choices with `HomeWidgets.setOptions`, and each placed copy shows the
  one the user picks (Edit Widget on iOS 17 and later, the widget's settings
  on Android).
- `update` and `values` take an `option`, for the copies that show it.
- `placed()` says which option each copy shows, and a tap says which option
  the tapped copy showed.
- `HomeWidgets.refreshFrom`, a basic version for testing: the widget fetches
  its values from an address by itself, with the app closed.
- Configurable widgets need DartNative 1.10.1 or later.

## 0.1.1

- Apps now build with Xcode 26.3 and later.
- On DartNative 1.8.0, run `dn pub upgrade dartnative_home_widget` to get
  this version.

## 0.1.0

- First release: home screen and lock screen widgets, designed in Dart.
- On Android 12 and later, the same designs work on the home screen.
- Buttons in a widget can run app code, even when the app is closed.
