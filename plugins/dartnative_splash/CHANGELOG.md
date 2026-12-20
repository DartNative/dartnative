## 1.0.4

- For DartNative 1.16.0 and later, which come with Dart 3.14.4:
  `dn run-tool dartnative_splash:setup` runs on them.

## 1.0.3

- For DartNative 1.10.1 and later, which come with Dart 3.12.2:
  `dn run-tool dartnative_splash:setup` runs on them.

## 1.0.2

- On iOS, the launch logo no longer stays in memory for the life of the app.
- Run `dn run-tool dartnative_splash:setup` again to get this.

## 1.0.1

- The setup tool now runs with `dn run-tool dartnative_splash:setup`.
- On Windows, the setup tool no longer deletes the iOS launch images it
  should keep.

## 1.0.0

- First release: generate native iOS and Android launch screens from one
  block in your `pubspec.yaml`.
