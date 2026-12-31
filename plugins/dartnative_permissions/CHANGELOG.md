## 1.0.3

- On iOS 18 and later, `Permission.contacts` answers `limited` when the user
  shares only some of their contacts, both from `status` and from `request()`.
  Treat it like `granted`: the app reads the contacts the user chose.

## 1.0.2

- On iOS every permission now asks and answers. Before, each one answered
  `restricted` without asking.
- On iOS a permission's code is in your app only when its purpose string is
  in `Info.plist`, so App Store Connect never asks for a string you don't use.
  Asking for a permission without its string prints a warning that names the
  key, and it answers `denied`.
- Needs a recent `dn`: run `dn upgrade`.

## 1.0.1

- On Android, the plugin no longer prints a log line when the app starts.

## 1.0.0

- First release: ask for and check permissions such as camera, microphone,
  photos and location on iOS and Android.
