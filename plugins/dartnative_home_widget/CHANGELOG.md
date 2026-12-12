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
