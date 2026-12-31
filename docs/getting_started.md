# Getting Started

This guide walks you through installing the `dn` CLI, setting up a new DartNative project, and running the playground.

---

## Prerequisites

DartNative supports two target platforms. Your development machine requirements depend on which targets you want to build for.

| Target | Development OS | Required tooling |
|---|---|---|
| iOS | macOS only | Xcode 26.3 or newer, a physical device or simulator |
| Android | macOS, Windows, or Linux (Intel or AMD) | **Android SDK 36** + build-tools, a device or emulator |

> iOS builds require macOS because Xcode only runs on macOS. Android builds are cross-platform, so you can develop for Android on Windows or Linux with no macOS involvement. On Linux you need an Intel or AMD processor (x86_64); ARM Linux is not supported yet.

> **`dn` requires Android SDK 36.** It builds against API 36 and refuses an
> older platform outright (`DartNative requires Android SDK 36`). Install it
> from Android Studio's SDK Manager, or with
> `sdkmanager "platforms;android-36" "build-tools;36.0.0" "platform-tools"`.
> `dn doctor` reports what is missing.

---

## 1. Install the dn CLI

**macOS / Linux:** run one command. It unpacks the SDK to `~/zero` and adds
`~/zero/bin` to your PATH:

```bash
curl -fsSL https://cdn.dartnative.com/install.sh | sh
```

**Windows:** open PowerShell and run:

```powershell
curl.exe -fsSL https://cdn.dartnative.com/dn_infra/sdk/latest/dn-sdk.tar.gz -o dn-sdk.tar.gz
tar -xzf dn-sdk.tar.gz -C $HOME
```

This unpacks the SDK to a `zero` folder in your home directory. Two more steps for Windows:

1. Search Windows for "environment variables" and add `%USERPROFILE%\zero\bin` to `Path`. If Flutter is already in `Path`, keep the new entry below Flutter's (select it and click **Move Down**): the folder also holds `flutter` and `dart` commands, and the entry higher in the list wins. Use `dn` for DartNative.
2. Install [Git for Windows](https://git-scm.com/download/win) if you don't have it, because `dn` needs it.

> **A space in your Windows user name** (`C:\Users\Jane Doe`) breaks the build of an app that uses a package with native code, such as `sqlite3`. Give the SDK a path without a space: open Command Prompt, run `mklink /J C:\zero "%USERPROFILE%\zero"`, and add `C:\zero\bin` to `Path` instead of `%USERPROFILE%\zero\bin`.

Open a new terminal and verify:

```bash
dn --version
```

The first run downloads the prebuilt engine (a few hundred MB) into
`~/zero/bin/cache/`. To update later, run `dn upgrade`.

---

## 2. Try it free: run a demo

The fastest way to see DartNative is an official demo, with no account, no key,
and nothing to configure. The playground demonstrates the framework across
multiple screens, including lists, chat UI, canvas drawing, system controls,
text input, images, and more:

```bash
git clone https://github.com/DartNative/dartnative
cd dartnative/playground   # or any tutorials/* or plugins/*/example
dn pub get
dn run
```

The [playground](../playground/), the [tutorials](../tutorials/), and every
[plugin example](../plugins/) are free to build and run, **including release
builds**, so you can measure real performance.

On the iOS Simulator nothing needs signing. To run on a physical iPhone, open
`ios/Runner.xcworkspace` once, and under Signing & Capabilities pick your team
and set a bundle identifier of your own; a free Apple ID is enough, the
playground asks for no capability that needs a paid account. The push token
and Sign in with Apple demos are the exception: they switch on when you add
those two capabilities there, which does need the paid program.

---

## 3. Create your own project

To build and ship **your own** apps, get a license at
[dartpub.dev](https://dartpub.dev/framework). The Community license is free and
lets you build and ship your apps at no cost.
[Pricing](https://dartnative.com/#pricing) lists what each plan covers. Then copy your
**license key** (`dnk_…`) from the Framework panel. Run the `dn config` command once, and then
`dn run` just works as usual. Keep the key private, and regenerate it on the
Framework panel if it ever leaks.

The licence check runs inside `runApp`, from a token already on the device, in
a few milliseconds and never waiting on the network, so it does not slow your
app's launch. It sends the app's id, the DartNative plugins it uses and a
one-way code of the install: nothing personal and no device identifier. If your
license ends, the apps you have already shipped keep running for their
users; a lapse only stops new builds.

**Activate and run:**

```bash
dn config --license-key dnk_...
dn create my_app
cd my_app
dn run
```

Or run without storing the key, by passing it to the same command:

```bash
dn run --dart-define=DN_LICENSE_KEY=dnk_...
```

An explicitly-passed key always wins. With neither, `dn` uses your trial token,
so running a demo never conflicts with your own builds.

A build for a store needs your license key, or your team's name in
`pubspec.yaml`. Without one, `dn release`, `dn build ipa`, `dn build appbundle`
and an archive in Xcode stop and tell you how to set it.

DartNative dependencies are served from **dartpub.dev** and fetched by
`dn pub get`. Add them by package name, with no registry or token setup:

```yaml
dependencies:
  dartnative: ^1.0.0          # core
  dartnative_ios: ^1.0.0      # iOS bindings
  dartnative_android: ^1.0.0  # Android bindings
  # dartnative_skia: ^1.0.0   # GPU canvas, 7 to 9 MB; two steps, see the Skia guide
```

Add a package with `dn pub add`: `dn pub add http` for a pub.dev package,
`dn pub add dartnative_video_player` for a DartNative plugin. `dn` writes the
line into `pubspec.yaml` and gets the packages; `dn pub remove <name>` takes it
out again. Listing a package in `pubspec.yaml` and running `dn pub get` works
too.

Packages from dartpub.dev and from pub.dev are written the same way, by name
and version. For a package your app does not use yet, `dn` picks the
registry:

| The name is on | `dn` takes |
| --- | --- |
| dartpub.dev only | dartpub.dev's package |
| pub.dev only | pub.dev's package |
| both | dartpub.dev's package, and tells you once that pub.dev has one too |

To take the other one, name its registry. `dn pub add
"some_package:{hosted: https://pub.dev}"` writes the line in this form:

```yaml
dependencies:
  some_package:
    hosted: https://pub.dev
    version: ^2.0.0
```

`hosted: https://dartpub.dev` works the same way in the other direction. A
package already in `pubspec.lock` stays with the registry it came from, so
your app never switches packages by itself. If dartpub.dev cannot be reached,
packages it does not have still come from pub.dev; only a dartpub.dev package
waits until it is back. A package page at `https://dartpub.dev/packages/<name>`
opens the right page for either registry. If `dn pub get` says it cannot find
a dartpub.dev package on pub.dev, your `dn` is older than this: run
`dn upgrade`.

Besides `pubspec.lock`, `dn pub get` writes `dn_plugins.lock` with the versions
of the DartNative plugins your app uses and the DartNative release it was
built with; commit both. `pubspec.lock` is also what keeps each package on
the registry it came from, on every machine and in CI.

When a new DartNative release is out, `dn` tells you, and `dn upgrade`
installs it. `dn downgrade` goes back to the release you used before,
`dn releases` lists them all, and `dn use 1.4.0` switches to that one. After a
switch, run `dn pub get` in each app. The notes of each release name the
Dart it comes with, and `dn doctor` shows the one you have. These commands came with a newer `dn`:
if yours does not have them, run the install command from step 1 again.

### Teams (Standard and Pro)

Standard and Pro plans let you share your plan with your team: everyone you
add builds your apps under your plan, each with their own sign-in.
[Teams](teams.md) covers setting it up, who can send CodePush fixes, CI, and
someone leaving.

---

## 4. IDE setup

### The DartNative IDE Extension

The [**DartNative IDE Extension**](https://marketplace.visualstudio.com/items?itemName=Beatcode-studio.dartnative)
works in VS Code, Cursor and Antigravity. It is built by Beatcode Studio and
officially supported: hot reload and hot restart, breakpoints, code
completion, and memory and network insights, all wired to DartNative. Install
it from the marketplace, or search for DartNative in your editor's extensions
panel.

### Without the extension

Install the **Dart** and **Flutter** extensions (VS Code) or the Flutter plugin
(Android Studio). Hot reload, autocomplete and debugging all run through
DartNative, which the editor finds on your PATH.

If you had no Flutter on this machine, the installer put `zero/bin` first, so
the editor picks up DartNative's own SDK.

One thing to know about VS Code: the Dart extension runs its own `dart pub get`
whenever you save `pubspec.yaml` in a project it does not recognise as Flutter,
and plain pub cannot resolve the DartNative packages, which ship with the SDK.
Projects made with `dn create` carry a `.vscode/settings.json` that turns that
off. For a project created another way, add it yourself, then run `dn pub get`
in a terminal after editing the pubspec:

```json
{ "dart.runPubGetOnPubspecChanges": "never" }
```

### Keeping Flutter and DartNative side by side

Each stays its own command: `flutter` runs Flutter, `dn` runs DartNative. If
Flutter was already on your PATH when you installed, the installer left it in
front and told you so.

For the editor, which reads one SDK path, point it at the SDK you use most in
your **user** settings, not the project's: `dart.flutterSdkPath`. Keep it out
of a committed `.vscode/settings.json`, where an absolute path breaks every
other machine on the team.

Installed DartNative before you had Flutter, and now `flutter` runs
DartNative? Open the profile the installer edited (`~/.zshrc`, `~/.bashrc` or
`~/.profile`), find the line ending in `zero/bin:$PATH`, and put your Flutter
`bin` ahead of it. Then open a new terminal.

On Windows, the order of the entries in `Path` decides the same way: in the
environment variables editor, move Flutter's `bin` above the `zero\bin`
entry, then open a new terminal.

---

## 5. What your app will weigh

A new app, built for an iPhone in release mode:

| App | Bundle | Compressed |
|---|---:|---:|
| DartNative, new app | 10.6 MB | 4.4 MB |
| Flutter, new app | 13.4 MB | 5.7 MB |

The compressed column is the closer guide to what a user downloads. The
difference comes from the engine: ours carries the Dart VM and the platform
bindings at 4.0 MB, where Flutter's carries a rendering engine as well at
8.6 MB. Your widgets are real platform views, so there is nothing to paint
them with.

Adding a GPU canvas with [`dartnative_skia`](skia.md) adds about 9 MB to an
iPhone app, and 7 MB to the download of an Android app.
That is the one large option, and it is off unless you ask for it.

---

## 6. Build your first app

Coming from Flutter? The widgets, the layout system and the Dart carry over
as they are. The only change is the import:

```dart
import 'package:dartnative/dartnative.dart';
```

Setup done. From here, build something real. Follow
[Your first DartNative app](https://dartnative.com/tutorials/your-first-app)
step by step, or copy any [tutorial](../tutorials/) folder. Each one is a
complete, runnable app.

---

## Learn more

- [Architecture](architecture.md): how the framework works and how it differs from React Native
- [Widget reference](widgets.md): full list of available widgets
- [Canvas & shaders](skia.md): GPU canvas, SkSL shaders, rich text via `dartnative_skia`
- [Debugging & logging](logging.md): native log bridge, `DartNativeLogger`, file persistence
- [Localization](localization.md): ARB files, the generated `S` class, switching language at runtime
- [JSON](json.md): decoding JSON from bytes, faster than `jsonDecode`, in the background
- [Work in the background](background.md): `compute` and `runInBackground`, for background work at less cost to the UI thread than `Isolate.run`
- [Push notifications](push_notifications.md): receive a push, and decrypt it in Dart before it shows, on iOS and Android
- [Share extension](share_extension.md): receive photos, videos and files from the iPhone's share sheet, and handle them in Dart
- [Playground](../playground/): working demo app to build and explore
- [Writing your own plugin](plugin_development.md): plugins are ordinary Dart packages with FFI/JNI native sides; if your native code calls Dart back, see [async callbacks](plugin_async_callbacks.md)
- [Code push](../tutorials/code_push/): send a fix directly to phones, without a release to App Store and Google Play ([how it works](code_push.md), on Android and on iPhone)
