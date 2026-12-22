# Troubleshooting

Common issues and their fixes for DartNative app development.

---

## `flutter` runs DartNative instead of Flutter

### Symptom

You have both Flutter and DartNative installed. In a plain Flutter project,
`flutter run` builds a DartNative app, or `flutter --version` prints a path
inside your `zero` folder.

### Root cause

DartNative runs on Zero, our own engine, and its `bin` folder answers to the
same command names. Whichever comes first on your PATH wins, and installs
from before the fix put `zero/bin` first even when Flutter was already there.

### Fix

Open the profile the installer edited (`~/.zshrc`, `~/.bashrc` or
`~/.profile`), find the line ending in `zero/bin:$PATH`, and put your Flutter
`bin` ahead of it:

```bash
export PATH="$HOME/flutter/bin:$HOME/zero/bin:$PATH"
```

Open a new terminal, then check with `which -a flutter`, which lists both in
order. After that `flutter` is Flutter and `dn` is DartNative. For a one-off,
run Flutter by its full path instead: `~/flutter/bin/flutter run`.

Current installs handle this themselves: when a `flutter` is already on your
PATH, the installer adds `zero/bin` after it and says which one wins.

---

## `dn run` fails with "Connection closed before full header was received"

### Symptom

`dn run -d <device-udid>` builds and installs the app successfully but fails at the last step:

```
Error connecting to the service protocol: failed to connect to
http://127.0.0.1:<port>/<authCode>/ HttpException: Connection closed
before full header was received
```

The app launches fine on the device. Xcode's "Product > Run" works.

### Root cause

`dn run` uses `iproxy` to forward the Dart VM service port over USB via `usbmuxd`. On macOS 15+ with iOS 17+ devices, `usbmuxd` can enter a stale state where it loses track of the device, typically after repeated installs, heavy Xcode sessions, or sleep/wake cycles. When `usbmuxd` loses the device, `iproxy` reports "No connected/matching device found" and the connection fails.

Note: `xcrun devicectl list devices` uses the CoreDevice framework and will still show the device even when `usbmuxd` has lost it. This is why Xcode works but `dn run` doesn't.

### Fix

**Restart the iPhone (or iPad).** This forces fresh USB negotiation and re-registers the device with `usbmuxd`. This resolves the issue in ~90% of cases.

If that doesn't work, try in order:

1. **Unplug and replug the USB cable.** Tap "Trust" on the device if prompted.
2. **Restart `usbmuxd`:**
   ```bash
   sudo launchctl kickstart -k system/com.apple.usbmuxd
   ```
3. **Restart your Mac.**

---

## White screen on launch: license error

### Symptom

App builds and installs. The device shows a blank white screen (or a dark error card) with logs:
```
DartNative License Error: No DartNative license found.
```

### Root cause

`runApp()` validates the license before rendering anything. Official demos
(the playground, tutorials, plugin examples) never need a license, because the free
trial starts automatically. So this screen means you're building **your own**
app (your own bundle id) without an active license key.

### Fix

Get a license at [dartpub.dev/framework](https://dartpub.dev/framework). The
Community license is free and lets you build and ship your apps at no cost;
[pricing](https://dartnative.com/#pricing) lists what each plan covers. Copy your
license key (`dnk_…`) and run the config command once. After that `dn run`
just works:

```bash
dn config --license-key dnk_...
dn run -d <device-id>
```

### "This app was built without a DartNative license key"

Older versions of DartNative say "This build did not carry a DartNative
license key". Both mean the build that made the app had no license key in
it, even though your license may be fine. Look at what `dn` printed while
it built the app:

- If it printed "This build carries no DartNative licence", no key was set
  where `dn` looked. Set it with `dn config --license-key` in the terminal you
  build from. `dn config --list` then shows a `license-key`, with most of it
  hidden.
- If it printed no such warning, the key was in the build, but `main()` did
  not hand it over. Call `DartNativePluginRegistrant.registerAll()` before
  `runApp()`.

From DartNative 1.17.0, `dn release`, `dn build ipa`, `dn build appbundle` and
an archive in Xcode stop with a message when no key is set. This screen can
still show in an app built another way, for example with `dn build apk`, or
when `registerAll()` is missing.

Don't use verbose output (`dn run -v`) to check this. It prints your whole
key, so it should never end up in an issue or a chat.

Or pass the key per build without storing it:

```bash
dn build apk --release --dart-define=DN_LICENSE_KEY=dnk_...
```

---

## Emoji render as "?" boxes (iOS Simulator only)

### Symptom

Emoji in your app render as empty boxes with a question mark on the iOS
Simulator. This happens in a `Text`, in a `TextField`, and on framework screens
like the license screen's key icon.

### Root cause

Some iOS Simulator runtimes ship with the Apple Color Emoji font missing or
broken. DartNative renders text with real platform text views using the fonts
the OS provides, so a simulator without that font shows a "?" box for every
emoji, in every app in that simulator, not just yours. It's a Simulator font
gap, not an app issue.

### Fix

Nothing to fix in your app: real iPhones and Android devices render emoji
correctly with their own emoji fonts. To restore emoji in the Simulator,
update Xcode (which ships the Simulator runtimes).

---

## A new emoji shows as an empty box (older Android phones)

### Symptom

On a phone with Android 11 or older, or without Google Play, a recent
emoji shows as an empty box, in a `Text` and in a `TextField`.

### Root cause

DartNative draws emoji with the phone's own emoji font, as it draws all
text. Android 12 and later with Google Play keep that font up to date;
older phones keep the font they shipped with, which has no picture for
emoji added since. A Flutter app shows the same box on those phones.

DartNative apps do not load Android's emoji compatibility library at
start: it costs every app about a megabyte of memory, and it only ever
reached text fields, Material buttons and dialogs.

### Fix

Nothing is needed for most apps. An app that wants newer emoji in its
text fields and buttons on older phones can turn the library back on in
`android/app/src/main/AndroidManifest.xml`, inside `<application>` (the
`tools` namespace, `xmlns:tools="http://schemas.android.com/tools"`, goes
on the `<manifest>` tag):

```xml
<provider
    android:name="androidx.startup.InitializationProvider"
    android:authorities="${applicationId}.androidx-startup"
    android:exported="false"
    tools:node="merge">
    <meta-data
        android:name="androidx.emoji2.text.EmojiCompatInitializer"
        android:value="androidx.startup"
        tools:node="replace" />
</provider>
```

Text shown with `Text` keeps the phone's font either way.

---

## Build or launch problems after porting a Flutter project in place

### Symptom

An app whose `ios/` folder came from a Flutter project builds but shows a white
screen with no crash, or fails to build with Swift errors about missing
DartNative symbols, `pod install` conflicts, or a deployment-target warning.

### Root cause

The iOS project still carries Flutter's bootstrap. A DartNative app starts
through two small delegate subclasses that the `dn create` scaffold provides,
and its Podfile installs every DartNative pod through the SDK's own helper.

### Fix

Make `ios/` match a `dn create` scaffold, which is the reference for every file:

- `Runner/AppDelegate.swift` subclasses `DartNativeAppDelegate` and
  `Runner/SceneDelegate.swift` subclasses `DartNativeSceneDelegate`, each a few
  lines. Keep the `UIApplicationSceneManifest` block in `Info.plist`; delete
  `UIMainStoryboardFile` if present.
- Take the scaffold's `Podfile` as is: `platform :ios, '15.0'`, the SDK
  podhelper, `dartnative_install_all_ios_pods`. Do not add `pod` lines by hand;
  pods are discovered from `pubspec.yaml`.
- Set `IPHONEOS_DEPLOYMENT_TARGET` to 15.0 in every configuration of
  `project.pbxproj`.

The simplest port is a fresh shell: `dn create` a new project and move `lib/`
and your assets into it.

---

## Icons rendering as "?" (CupertinoIcons / Material Symbols)

### Symptom

`Icon(Icons.*)` renders as `?` on device.

### Root cause

`Icons.*` constants use Flutter's classic Material Icons font, which DartNative
does not bundle. DartNative ships and registers `CupertinoIcons` and the
Material Symbols families; nothing else resolves.

### Fix

Replace `Icons.*` with the shipped classes:

| Instead of | Use |
|---|---|
| `Icons.close` | `CupertinoIcons.xmark` |
| `Icons.person` | `CupertinoIcons.person` |
| `Icons.arrow_back` | `CupertinoIcons.chevron_left` |
| `Icons.add` | `CupertinoIcons.add` |
| `Icons.delete` | `CupertinoIcons.trash` |
| any `Icons.*` | look up the same name in `MaterialSymbolsRounded.*` |

---

## Missing AppFrameworkInfo.plist

### Symptom

Build fails with:
```
PathNotFoundException: Cannot open file, path = '.../ios/Flutter/AppFrameworkInfo.plist'
```

### Fix

Copy the file from the DartNative playground or from any Flutter SDK example:

```bash
cp playground/ios/Flutter/AppFrameworkInfo.plist \
   ios/Flutter/AppFrameworkInfo.plist
```

Running `dn pub get` or `dn run` will auto-update its contents.

---

## `dn pub get` fails with "flutter_test not found" (exit code 69)

### Symptom

```
Because <app> depends on flutter_test from sdk which doesn't exist
(could not find package flutter_test in the Flutter SDK), version solving failed.
```

### Root cause

The `dn` toolchain does not include `flutter_test`. Apps created with `flutter create` include it in `dev_dependencies` by default.

### Fix

Remove `flutter_test` from `pubspec.yaml`:
```yaml
dev_dependencies:
  # flutter_test:         ← DELETE
  #   sdk: flutter        ← DELETE
```

Then re-run `dn pub get`. Widget tests written with `flutter_test` port to `package:dartnative/testing.dart` ([testing](testing.md)); the counter test a new Flutter app comes with can simply be deleted.

---

## `dn pub get` fails: "package X depends on flutter_web_plugins"

### Symptom

```
Because <app> depends on go_router X.Y.Z which requires flutter_web_plugins from sdk
which doesn't exist (could not find package flutter_web_plugins in the Flutter SDK),
version solving failed.
```

### Root cause

`dn` does not include `flutter_web_plugins`. Several popular packages depend on it, most notably `go_router`.

### Fix

Remove the offending package and replace its functionality:

| Remove | Replace with |
|---|---|
| `go_router` | `Navigator.push` / `Navigator.pop` / `Navigator.popUntil` |
| Other packages with `flutter_web_plugins` dependency | Check each individually |

---

## `dn pub get` fails: a package "requires SDK version"

### Symptom

```
The current Dart SDK version is 3.14.4.

Because <app> depends on some_package 2.0.0 which requires SDK version
>=3.15.0 <4.0.0, version solving failed.
```

### Root cause

Each DartNative release comes with one version of Dart, and each package
names the oldest Dart it works with. `dn doctor` prints the Dart you have,
and the notes of each release name the Dart it comes with.

### Fix

Use the newest version of the package that works with your Dart. On
pub.dev, a package's Versions tab lists the Dart each version needs; add
that version with `dn pub add some_package:1.4.0`. Once a DartNative release
with a newer Dart is out, `dn upgrade` installs it and the newer package
resolves.

Going back to an older release with `dn use` or `dn downgrade` can stop the
same way on your own app: a new app's `environment: sdk:` line asks for the
Dart it was created with. Lower that line to the older release's Dart, and
use package versions that work with it.

---

## A plugin's version changed after `dn upgrade`

### Symptom

After `dn upgrade`, getting packages reports a new version of a DartNative
plugin, and `dn_plugins.lock` records it.

### Root cause

`pubspec.yaml` says which versions of a DartNative plugin your app accepts;
`dn_plugins.lock` records the one it uses. Getting packages never changes
`pubspec.yaml`, and the recorded version stays until you run
`dn pub upgrade` or change `pubspec.yaml`. One exception: if the recorded
version cannot be used with the new DartNative release, `dn` takes the
newest version your `pubspec.yaml` accepts and tells you.

### Fix

If the app works with the new version, commit `dn_plugins.lock`. To accept
no change at all, write the exact version in `pubspec.yaml`
(`dartnative_lottie: 1.2.1`), or on a build server run
`dn pub get --enforce-lockfile` before the build: it stops instead of
changing the file.

---

## "This app was last built with DartNative …"

### Symptom

`dn pub get` or a build prints `This app was last built with DartNative
1.4.0; this SDK is 1.3.0`, followed by how to switch.

### Root cause

`dn_plugins.lock` records the DartNative release the app was last built
with, and the SDK on this machine is another one: you switched with
`dn upgrade`, `dn downgrade` or `dn use`, or the app comes from a machine on
another release. Nothing is stopped; the line only tells you.

### Fix

To build with the release you have, run `dn pub get` and commit
`dn_plugins.lock`: it records this release. To build with the recorded one,
switch to it with the command the line names, such as `dn use 1.4.0`.

---

## `dn use` refuses, or a release is "not recommended"

### Symptom

`dn use 1.3.0` prints why it cannot switch, or `dn` shows `DartNative 1.3.0
is not recommended: <reason>.` with the release to use instead.

### Root cause

A release can be withdrawn when a problem is found in it, or retired. Some
older releases come with a `dn` that has no `dn use` or `dn downgrade`, so
`dn use` asks for `--force` before switching to them.

### Fix

Run the command the message names; when `dn use` refuses, nothing was
changed. After switching to a release whose `dn` lacks these commands, come
back by running the install command again (Getting started, step 1).

---

## "The method 'showMediaPicker' isn't defined" after upgrading

### Symptom

An app that compiled before `dn upgrade` now fails with

```
Error: The method 'showMediaPicker' isn't defined for the type '_MyScreenState'.
Error: The getter 'MediaPickerType' isn't defined for the type '_MyScreenState'.
```

The error names the class that makes the call, not a missing import, so it
can point at a `part` file whose imports live in another file.

### Root cause

`showMediaPicker`, `MediaPickerType` and `MediaFile` used to come from
`package:dartnative`. They now come only from the `dartnative_media_picker`
plugin, and the plugin's `showMediaPicker` takes no `context:` argument.

### Fix

1. Add the plugin: `dn pub add dartnative_media_picker`.
2. Import `package:dartnative_media_picker/dartnative_media_picker.dart`
   in the file that holds the imports (for a `part`, its parent file).
3. Drop the `context:` argument: `showMediaPicker(type: ...)`.

The next `dn run` or `dn build` installs the plugin's native side on both
platforms; nothing else to run.

---

## Work started in a tap runs a moment late

### Symptom

Work a tap queues takes effect a few frames later than it should: the code after an `await` in `onTap`, a `Future.microtask`, a `Completer` completed in the callback or a stream event.

### Root cause

Gesture callbacks run synchronously inside the platform's own event, not as an event of the Dart event loop. The work an `await`, a `Completer` or a stream queues (a microtask) runs only after such an event, and before 1.4.0 the next one could be a few frames away.

### Fix

Fixed in 1.4.0: update the SDK with `dn upgrade`. DartNative now starts that event as soon as the callback returns, so the work runs right after it, with no polling and no second touch needed.

Use `setState()` directly without any scheduling wrapper. This is always safe and preferred:

```dart
onTap: () => setState(() { _myState = newValue; }),
```

If you genuinely need to defer the state update, `Timer.run` and `Future.microtask` both work: each runs right after the callback returns.

```dart
// ✓ runs right after the callback returns
onTap: () => Future.microtask(() => setState(() { ... })),

// ✓ fires promptly after the current event
onTap: () => Timer.run(() => setState(() { ... })),
```

---

## A badge or decoration past a Stack's edge is cut off

### Symptom

A child placed past a `Stack`'s edge with `Positioned`, such as a badge at `top: -8` or a dot that straddles a border, is cut where the `Stack` ends.

### Root cause

A `Stack` clips as Flutter's does: with its default `clipBehavior`, `Clip.hardEdge`, it cuts its children at its edges while a `Positioned` child reaches past it. Before 1.5.0 a `Stack` clipped only when you passed `clipBehavior: Clip.hardEdge`.

### Fix

Let the children draw outside the `Stack`, as you would in Flutter:

```dart
Stack(
  clipBehavior: Clip.none,
  children: [
    avatar,
    Positioned(top: -8, right: -8, child: badge),
  ],
)
```

---

## `sqflite` crashes or throws MissingPluginException

### Symptom

Adding `sqflite` to `pubspec.yaml` causes a crash at runtime or at `sqflite.openDatabase()`:

```
MissingPluginException(No implementation found for method getDatabasesPath
on channel com.tekartik.sqflite)
```

or a build-time linker error because the sqflite iOS plugin requires a Flutter engine present.

### Root cause

`sqflite` communicates through a Flutter MethodChannel, which DartNative apps do not have, so every platform method throws `MissingPluginException`.

### Fix

Replace `sqflite` with `dartnative_sqlite`, the official DartNative SQLite wrapper. It uses `sqflite_common_ffi` internally (direct FFI, no MethodChannel).

```yaml
# pubspec.yaml: remove sqflite, add dartnative_sqlite
dependencies:
  dartnative_sqlite:
    # from dartpub.dev
```

```dart
// Before (sqflite):
import 'package:sqflite/sqflite.dart';
final db = await openDatabase('app.db', version: 1, ...);

// After (dartnative_sqlite):
import 'package:dartnative_sqlite/dartnative_sqlite.dart';
Sqlite.ensureInitialized(); // call once at startup
final db = await Sqlite.open('${getApplicationDocumentsDirectory()}/app.db',
  version: 1, ...);
```

See the [`dartnative_sqlite`](https://dartpub.dev/plugins/dartnative_sqlite) page on dartpub.dev for the full API.

---

## Preferences background isolate fails silently

### Symptom

After spawning a background isolate, calls to `SharedPreferences.getInstance()` return unexpected values or appear to write values that the main isolate never sees.

### Root cause

This is **not an issue** with `dartnative_shared_preferences`. Unlike the Flutter `shared_preferences` package, it is backed by `NSUserDefaults` via Dart FFI and requires no platform-channel registration in secondary isolates. Any isolate can call `SharedPreferences.getInstance()` safely.

If values written in a background isolate are not visible on the main isolate, call `reload()` on the main isolate to refresh the in-memory snapshot from `NSUserDefaults`:

```dart
// Main isolate, after background work completes:
final prefs = await SharedPreferences.getInstance();
await prefs.reload();
final updatedValue = prefs.getString('background_result');
```

---

## Splash screen logo invisible (iOS)

### Symptom

The splash screen shows the correct background colour but the logo is not
visible. It appears as a blank area in the centre of the screen. The issue
persists regardless of which logo image is used.

### Root cause A: Template-image rendering (most common)

Xcode's `actool` auto-detects grayscale or near-monochrome PNGs as **template
images** (`"Template Mode": "automatic"` in `Assets.car`). Template images
are rendered in the view's `tintColor`, making the logo invisible against the
background.

**Fix:** in `LaunchImage.imageset/Contents.json`, add:
```json
"properties": {"template-rendering-intent": "original"}
```

### Root cause B: Image too large for `contentMode=center`

The storyboard sets `contentMode="center"` on the logo `UIImageView`, which
displays the image at its **native pixel size**. If the source image is wider
than the device, only the centre crop is visible. The `dartnative_splash`
generator scales images as `@Nx = source × N/4`.

### Root cause C: Splash screen dismissed by `makeKeyAndVisible()`

iOS shows the launch screen only until the window is up, before the Dart side
has drawn anything. DartNative keeps the splash on screen until the first frame
is ready, with the window background matched to the splash colour, so there is
no gap to fill by hand.

No manual configuration is needed. Run `dn run-tool dartnative_splash:setup`
after changing splash config in `pubspec.yaml`, then rebuild.

---

## Native-asset framework invalid signature (0xe8008014)

### Symptom

Installing the app on a physical iOS device fails with:

```
Failed to verify code signature of …/Runner.app/Frameworks/sqlite3.framework :
0xe8008014 (The executable contains an invalid signature.)
```

### Root cause

The `sqlite3` pub package (a transitive dependency of `sqflite_common_ffi` →
`dartnative_sqlite`) uses Dart's **native-assets** build hook to compile and
bundle `sqlite3.framework` at build time. The hook signs the resulting binary
**ad-hoc only** (`Signature=adhoc`, `TeamIdentifier=not set`). iOS's `installd`
rejects ad-hoc signed embedded frameworks during installation.

The same class of issue can affect any package that ships a pre-built or
build-hook-generated `.framework` without a real developer signature.

### Fix: automatic, via the standard DartNative Podfile

The standard DartNative Podfile handles this for every native-asset framework:
a build phase re-signs them with your app's identity before the IPA is
assembled. An app created with `dn create` already has it and needs nothing
beyond adding the dependency to `pubspec.yaml`. An app with an older Podfile
takes the scaffold's `post_install` block, then runs `pod install`.

### Verify

After a successful signed build, confirm the framework is properly signed:

```bash
codesign -dv build/ios/iphoneos/Runner.app/Frameworks/sqlite3.framework 2>&1 \
  | grep -E "TeamIdentifier|Authority"
# Should show your team ID and certificate, not "TeamIdentifier=not set"
```


---

## App stuck on splash screen after updating dartnative (iOS)

**Symptom:** After updating the `dartnative` package and running `pod install`, the app launches but never gets past the splash screen. No error is shown and the app does not crash. It just hangs.

**Cause:** The native binary needs to be fully rebuilt after a framework update. If Xcode is using a cached build that doesn't match the new package version, startup fails silently before the splash can be dismissed.

**Fix:**

```bash
# 1. Clean the project
dn clean

# 2. Delete Xcode's build cache
rm -rf ~/Library/Developer/Xcode/DerivedData

# 3. Run again (this will trigger a full rebuild)
dn run -d <your-device-id> --dart-define=...
```

A full rebuild after the cache is cleared will resolve the issue.

---

## App breaks after switching between simulator/emulator and a real device

After building for the iOS Simulator or an Android emulator, a build for a
real device (or the other way round) can fail at runtime with native-library
load errors. On iOS, for example:

```
... incompatible platform (have 'iOS-simulator', need 'iOS')
```

If it occurs, the fix is:

```
dn clean
```

then rebuild.

---

## Flashing around the screen corners during a push or pop (iOS 26)

### Symptom

On iOS 26, pushing or popping a screen flashes white (or a colour that is
not the screen's) at the four corners, and sometimes in the gap between the
two screens, for the length of the transition. Both screens look right
before and after. Dark screens show it most.

### Root cause

An iOS 26 push does not slide two opaque rectangles: both screens become
cards with the display's corner radius, and the surface behind them shows
at the corners. That surface is a backdrop the navigator owns, painted with
the destination route's background colour, which the `Scaffold` reports.
A Scaffold with no `backgroundColor` reports the white default, so a screen
that paints its page colour inside the body, below the root, is dark at
rest and white in the backdrop.

### Fix

Declare the page colour on the Scaffold, and the trait on dark screens:

```dart
Scaffold(
  backgroundColor: Colors.black,
  brightness: Brightness.dark, // iOS 26 renders its scroll-edge fades in the trait
  body: content,
)
```

A plain full-bleed colour box at the body's root (`Container(color:)` or
`ColoredBox`, with no size, margin, constraints, alignment, radius, border,
shadow or gradient) is read as the page automatically; a colour painted any
deeper is not. A screen with no Scaffold reports nothing and keeps the
system backdrop (white in light mode, black in dark), so give it a Scaffold.
See "The screen's background belongs on the Scaffold" in the widgets guide.

---

## A plugin's tests or dependencies will not resolve

### Symptom

In a plugin folder that has an `example/` app beside its `pubspec.yaml`,
`dn pub get` resolves the plugin itself and then stops on the example,
saying a DartNative package "doesn't exist" and could not be found on
pub.dev. `dn test` stops at the same point and never runs the tests.

### Root cause

The example was resolved without the SDK's packages prepared for it, so its
DartNative dependencies were looked up on the public package site, where
they are not published.

### Fix

Update the SDK: run `dn upgrade`, then `dn pub get` in the plugin folder.
Both the plugin and its example resolve in that one command.

Two things to know if it still will not resolve. An example app names its
own dependencies, so a DartNative package it uses belongs in
`example/pubspec.yaml`, not only in the plugin's; a new example from
`dn create` already names them. And the SDK's packages are resolved by the
`dn` commands: `dart test` and `dart pub get` cannot find them, so use
`dn test` and `dn pub get`.

## A Swift file you added to a plugin is "not in scope" (iOS)

### Symptom

You added a Swift file to your plugin's `ios/Classes` folder, and the
example app, or any app that takes the plugin through a `path:`
dependency, fails to build with `Cannot find 'MyNewType' in scope`, naming
code from the new file. Removing or renaming a file can fail the same way.

### Root cause

An app builds a plugin it takes by path from the plugin's own sources,
through CocoaPods, and the list of files that build compiles is written
when `pod install` runs. An older `dn` runs `pod install` again when the
app's Podfile or its set of plugins changes, not when a file inside a plugin
does, so the build keeps the old list. A plugin from dartpub never meets
this: its native code arrives built.

### Fix

Run `dn upgrade`. `dn` now runs `pod install` by itself when a file of such a
plugin is added, removed or renamed.

Without upgrading, run `pod install` in the app's `ios` folder, then build
again:

```bash
cd example/ios && pod install && cd ../..
dn run
```

## Keyboard warning about `TUIKeyplane.right` in the console (iOS 26)

### Symptom

While an app runs from `dn run` on an iOS 26 device, the console prints
"Unable to simultaneously satisfy constraints" with a constraint named
`TUIKeyplane.right` and a width of -1.5, three times. It appears when the
keyboard was closed and you tap another field to reopen it, most often a
number pad such as a one-time code field after an email field. Closing the
app from the app switcher with the keyboard open can print a similar one
about `TUIKeyplane.height`.

### Root cause

This comes from the system keyboard, not from your app or from DartNative.
A plain UIKit app with three text fields and no DartNative code prints the
same lines on the same taps. The keyboard builds its new key layout, finds
one of its own guides too narrow and fixes it by itself.

### Fix

Nothing to change. The keyboard recovers on its own and the screen is
correct. The line shows in the `dn run` console because the tool forwards
the app's error-level log lines; a release build does not print it.

## The swipe back does nothing on one screen (iOS)

### Symptom

Swiping from the left edge does nothing on one screen, while other screens
go back. That screen's `AppBar` has a `leading` widget that is not a
`BackButton`.

### Root cause

iOS enables the swipe back only for a screen that shows a back button. A
`leading` widget takes the back button's place, so iOS refuses the swipe
on that screen. A plain iOS app with a custom left bar item behaves the
same way.

### Fix

Keep the back button on screens that should swipe back: leave `leading`
out, or pass a `BackButton`. A screen with its own leading widget still
pops from that widget's tap.

## Something is wrong after a hot restart

### Symptom

In a debug session you press `R` for a hot restart while a sheet, an alert,
an action sheet, a date picker or the colour picker is open. On iOS,
closing it afterwards can crash the app; on Android an alert or a picker
stays on screen, and a tap on it runs code from before the restart. On iOS
26 a screen the restart brings back, or one pushed after it, can show no
title and no back button, and on iOS a list inside a scrolling list can
now and then come back blank.

### Root cause

A hot restart starts your Dart code again while the native screens stay
up. Before 1.4.0, what DartNative had opened over the screens stayed open
and still pointed at code from before the restart, and some of the screens'
state on iOS was kept from before it.

### Fix

Fixed in 1.4.0: update the SDK with `dn upgrade`. Sheets, alerts, action
sheets and pickers opened through DartNative now close at a hot restart,
and the screens it brings back keep their bars and their lists.

A share sheet, a photo picker or another screen shown by a plugin or by the
system is not DartNative's and stays open through the restart, unless on
iOS it was opened over a DartNative sheet, which takes it along; close it
by hand. Hot restart exists only while you develop: a release build never
meets any of this.

## A run misbehaves and nothing explains it

### Symptom

`dn run` fails, hangs or launches an app that behaves strangely, and nothing
in the project changed to explain it.

### Root cause

`dn run` is very reliable in normal use. What is left is usually a one-off
state on the device or the simulator: a half-finished install, a debugger
connection the system never released, or a stale process from an earlier run.

### Fix

Restart the device or the simulator, then run again. That clears most one-off
states, and it is the same first move as the connection failure at the top of
this page.

If the same failure comes back in the same project, it is not a one-off, so
read the entries above: each names a symptom and its own fix.
