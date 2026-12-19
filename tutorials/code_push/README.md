# Code push: send a fix straight to phones

Send a fix directly to phones, without a release to App Store and Google Play.
Every plan has it.

This app ships four deliberate mistakes: a total that forgets the tax, a
typo in the screen title, a total drawn far too small, and the wrong icon
next to "Paid". You release it, install it on a phone, fix the mistakes in
one file, and send the fixes with `dn patch`. The phone downloads them,
and the next time the app starts it is correct: no app store, no
reinstall. The screen labels each mistake as it goes from AS SHIPPED to
FIXED, and shows what the app reported when it started, so you can see
exactly what happened.

It takes about 20 minutes, most of it build time.

## Before you start

- **The `dn` command** installed, and a phone or emulator: a real iPhone
  (release builds do not run on the iOS Simulator), or an Android phone or
  emulator. See the getting started guide in the docs folder.
- **Your licence key**, configured once, and your dartpub.dev sign-in:

  ```sh
  dn config --license-key dnk_...
  dn login
  ```

  Code push works under your own account, in two halves. Every build you
  make carries the licence key you configured, and a phone downloads a fix
  only after the daily licence check that key allows. Sending a release or
  a fix uses your sign-in instead: the key travels inside every app you
  ship, so it is never what publishes anything. `dn login` opens
  dartpub.dev in the browser; sign in with the GitHub account that holds
  your DartNative plan. If you skip it, the first `dn release` asks you to
  sign in. If your `dn` has no `dn login`, run `dn upgrade` first. This app
  is not covered by the free demo licence.
- **Change the app id to one of your own**, on both platforms, before you
  run `dn release`. An app id belongs to the first account that ships it,
  so the id this tutorial comes with cannot work for everyone who tries
  it. Put your own name or domain in it, for example
  `com.yourname.codepushtutorial`. While the app still has the id it comes
  with, a yellow card at the top of its screen reminds you; the card goes
  away once the id is yours.
  - **iPhone:** open `ios/Runner.xcworkspace` in Xcode once, and under
    Signing & Capabilities pick your team and set the bundle identifier. A
    free Apple ID is enough.
  - **Android:** set `applicationId` in `android/app/build.gradle.kts`.

## The app, in three files

- `lib/fix_me.dart`: the four mistakes, each a small function that returns
  a plain value. **This is the only file you edit.**
- `lib/checkout_screen.dart`: the screen. It reads the four values while it
  draws and never changes. A fix reaches every caller of a fixed function,
  so a screen that never changed still shows the corrected values.
- `lib/main.dart`: only `main()`. It registers the platform bindings and
  starts the app. Code push needs no line of its own: `runApp` applies a
  fix the previous run downloaded before the first screen, and checks for
  a newer one once the screen is up.

Why the mistakes are plain values and not widgets: today a fix may build
only a handful of framework widgets (`Text`, `Column`, `Row`, `SizedBox`,
`Padding`, `Center`, `Container`, `EdgeInsets.all` and `Color`), and the
file it changes may declare no class.
Numbers, text and true/false keep every fix inside those rules; the screen
turns them into widgets. The comments in `fix_me.dart` say more.

## Step 1: See the mistakes (optional)

```sh
dn pub get
dn run
```

The title reads "Chekout", the total is a tiny red 100 under "Tax 8%", the
icon next to Paid is a shopping cart, and all four rows say AS SHIPPED. If
you have not changed the app id yet, a yellow card at the top says so.
Code push does nothing in a debug run like this one: the button at the
bottom says so when you tap it. Stop `dn run` before the next step.

On Android, uninstall this debug build before you install the release,
because the two are signed differently:

```sh
adb uninstall <your application id>
```

## Step 2: Make the release

```sh
dn release ios        # or:  dn release android
```

This builds the app in release mode and remembers everything a later fix
needs. It ends with:

```
✓ Released 1.0.0+1
  ...
Ship this build. When you need to fix something in it:
  dn patch ios
```

Two things appear in the project. Keep the first in version control, as
the file itself says; the second is machine-local and already listed in
`.gitignore`:

- `dn_code_push.yaml`: the app's own id, the release version (`1.0.0+1`,
  so a fix built for another release is left alone) and the address where
  this release asks about fixes. `dn release` also adds it to the app's
  assets in `pubspec.yaml`, so the installed app carries it.
- `.dn_code_push/`: the recorded release, and on Android the release app
  itself. Every fix is the difference from exactly this. It stays on this
  machine: `dn release` also sends the update service what a later fix
  needs, so a fix for this release can be sent from any machine where you
  are signed in.

## Step 3: Put the release on the phone

**Android.** `dn release android` keeps the release app with the recorded
release, and that is the one to install:

```sh
adb install -r .dn_code_push/apps/android/1.0.0+1/app-release.apk
```

Open it from the launcher.

**iPhone.** `dn release ios` builds without signing, so install with
`dn run`, and hand it the same list of fixable functions the release used:

```sh
dn run -d <your iPhone> --release \
  --extra-front-end-options=--dynamic-interface=$PWD/.dn_code_push/blocks/ios/1.0.0+1/build_iface.yaml
```

(`dn devices` lists the ids.) The long option matters: it marks every
function as fixable, exactly as the release build did. A plain
`dn run --release` installs an app that looks the same but ignores fixes.
The tool does not yet do this for you. Once the app is up you can stop
`dn run`; if that closes the app, open it again from the home screen.

**What you should see**, on either platform: the same screen as in step 1,
"Running as shipped" at the top, and under "What the app reported when it
started" a line saying no fix was applied.

iPhone on the left, Android on the right:

<p>
  <img src="screenshots/ios_1_as_shipped.png" width="260" alt="The app as shipped, with the four mistakes, on iPhone">
  <img src="screenshots/android_1_as_shipped.jpg" width="260" alt="The app as shipped, with the four mistakes, on Android">
</p>

From here on, do not run `dn run` again for this app: it would reinstall a
build with your later edits compiled in, and there would be nothing left to
fix.

## Step 4: Fix the number and send it

In `lib/fix_me.dart`, make `priceWithTax` add the tax:

```dart
int priceWithTax(int cents) {
  return cents + (cents * 8) ~/ 100;
}
```

Then:

```sh
dn patch ios          # or:  dn patch android
```

On iPhone it prints, in well under a minute:

```
✓ Fix 1 is live for 1.0.0+1
  4 functions to swap over, each in its own module
  module_1.bytecode: priceWithTax, 615 bytes ...
  ...
Phones pick it up at their next check and apply it at the launch after.
```

Four functions, not one: a fix carries every function of a file it
changes, the three you did not touch included. They behave exactly as
before. On Android the fix is a small binary difference instead, one per
processor type, and the message names those.

## Step 5: Let the phone pick it up

Nobody has to tap anything for this. Every time the app starts, right after
its screen comes up, it asks whether a fix is waiting and downloads it in
the background, ready for the next start.

Close the app completely (open the app switcher and swipe it away; putting
it in the background is not enough), open it again, and give it a few
seconds. At the bottom of the screen, under "What the app's own check
found", the line should read

```
fix 1 was downloaded over https and verified; restart the app to apply it
```

Nothing else changes: the total is still 100. A fix is never applied to an
app that is already running.

The app also opens an "Update ready" screen that asks to reopen the app to
apply the update. This callback is opt-in, and the screen is only an example
that you should adapt to your own app (see "Telling people a fix is waiting"
below). Tap the close button at the top to go back.

<p>
  <img src="https://github.com/user-attachments/assets/0aaa28d6-c77d-4029-bb30-0e55e638ab8a" width="260" alt="The update ready screen, playing the gesture that closes the app, on iPhone">
  <img src="https://github.com/user-attachments/assets/51a59f0c-b0ef-4ff9-9629-3adf67c1d1cc" width="260" alt="The update ready screen, playing the gesture that closes the app, on Android">
</p>

To watch a check happen, tap **Check for a fix**: it asks again and shows
the answer under the button. Once the app's own check has downloaded the
fix, the button's answer is

```
fix 1 is already downloaded, restart the app to apply it
```

If a line says the phone has not completed its daily licence check yet, the
app is still exchanging your key for the day's pass, which it does in the
background right after it starts: wait a few seconds and tap Check for a
fix, or start the app again. If it says it could not check for fixes, the
phone has no network.

## Step 6: Restart, and watch it correct itself

Close the app completely (open the app switcher and swipe it away; putting
it in the background is not enough), then open it again.

**What you should see:** "Running fix 1" at the top, the total now 108 in
green with a FIXED tag, and the other three rows still AS SHIPPED. Under
"What the app reported when it started", on iPhone, a line counting the
functions attached (4 attached, 0 failed) and one saying the first screen
is up and fix 1 is confirmed good; on Android, "fix 1 applied at launch
(android updater)". The app's own check now says fix 1 is already
running.

<p>
  <img src="screenshots/ios_2_first_fix.png" width="260" alt="After the first fix: the total is 108, the other three still as shipped, on iPhone">
  <img src="screenshots/android_2_first_fix.jpg" width="260" alt="After the first fix: the total is 108, the other three still as shipped, on Android">
</p>

## Step 7: Fix the other three

In `lib/fix_me.dart`, make the remaining three functions return
`'Checkout'`, `40` and `'check'` (each has the line in its comment), then
`dn patch` again. The service numbers it fix 2. On the phone: close and
reopen the app, give it a few seconds to download fix 2 by itself, then
close and reopen it once more. Now the title reads "Checkout", the total is
large, the icon is a check mark, all four rows say FIXED, and the top says
"Running fix 2".

<p>
  <img src="screenshots/ios_3_all_fixed.png" width="260" alt="After the last fix: all four rows fixed, on iPhone">
  <img src="screenshots/android_3_all_fixed.jpg" width="260" alt="After the last fix: all four rows fixed, on Android">
</p>

Fix 2 replaced fix 1. A phone holds one fix per release, and that fix
carries everything that differs from the release; you never have to send
fixes in order or worry about one stacking on another.

## What you have seen

- **The phone fetches a fix by itself.** The first start after you send
  it downloads it; the start after that applies it. The button only lets
  you watch.
- **A fix applies at the next full launch**, never during a session.
- **Release builds only.** A debug run does not take part.
- **A fix reaches every caller.** The screen that shows the values never
  changed and never knew about the fix.
- **Only your own Dart code can be fixed**, and only what it does, not its
  shape: change what a function returns, not its name or type.
- **On Android** a fix is ordinary compiled code and runs at full speed.
  **On iPhone** every function of the file a fix changes runs in an
  interpreter, the way a React Native app runs all of its code, all the
  time. So those functions run like React Native code, and the rest of your
  app keeps running compiled, at full speed. Keep the file you fix small, as
  `fix_me.dart` is, and the app as a whole stays fast. Your next store release
  compiles the fixed code in, and it runs at full speed too.

## Telling people a fix is waiting

A fix never changes the app while someone uses it. It takes effect the next
time the app starts from scratch, after the person closes it and opens it
again. For most fixes that is soon enough. For an urgent one, your app can
ask people to reopen it.

`CodePush.nextStart` says what the next start will run instead of what runs
now, or `null` when nothing is waiting. It changes when the app's check
downloads a newer fix, or finds that the fix running now was withdrawn
(`withdrawsRunningFix`). `CodePush.nextStartChanges` tells you when it
changes. This tutorial's app listens to it in the state of its screen, and
opens a screen of its own once for each change (`lib/checkout_screen.dart`):

```dart
class _CheckoutScreenState extends State<CheckoutScreen> {
  StreamSubscription<CodePushNextStart?>? _nextStartChanges;
  CodePushNextStart? _reopenShownFor;

  @override
  void initState() {
    super.initState();
    _nextStartChanges = CodePush.nextStartChanges.listen(_onNextStart);
  }

  @override
  void dispose() {
    _nextStartChanges?.cancel();
    super.dispose();
  }

  void _onNextStart(CodePushNextStart? next) {
    if (!mounted || next == null || next == _reopenShownFor) {
      return;
    }
    _reopenShownFor = next;
    Navigator.push(
      context,
      PageRoute(
        builder: (_) => const ReopenScreen(),
        fullscreenDialog: true,
      ),
    );
  }

  // build() as before
}
```

`ReopenScreen` is only an example, in `lib/reopen_screen.dart`, and your app
shows a screen of its own instead. An app cannot close itself, so this one
asks the person to close the app and open it again, and plays the gesture
that does it in a loop. Build yours in your app's style, or show something
lighter: a native alert with
`showAlert(context: context, title: 'Update ready', message: 'Close the app and open it again to finish the update.')`,
or a line on a screen while `CodePush.nextStart` is not `null`. Keep it for
the fixes that matter.

DartNative does not show this screen for you. If you want one, write it, as
above. If you don't, skip all of this: the fix is applied the next time the
app starts anyway.

## Getting a fix to phones sooner

A phone asks for a fix each time the app starts, and runs it at the start
after. An app that people open rarely therefore runs the old code once more,
and that may be the start that matters. After `dn patch` you can send a push
without a notification, through your own Firebase project. It wakes
the app, the app downloads the fix, and the next time the person opens the
app, the fix runs.

DartNative sends nothing itself, and an app that does not set this up works
as before. It needs the `dartnative_firebase` plugin, set up as its page
explains.

In the app:

```dart
Future<void> handleFixPush(RemoteMessage message) async {
  if (message.data['code_push'] == 'fix') {
    await CodePush.checkFromPush();
  }
}

@pragma('vm:entry-point')
Future<void> onBackgroundPush(RemoteMessage message) async {
  DartNativePluginRegistrant.registerAll();
  await handleFixPush(message);
}

void main() {
  DartNativePluginRegistrant.registerAll();
  Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(onBackgroundPush);
  FirebaseMessaging.subscribeToTopic('code_push');
  runApp(const MyApp());
}
```

If your app listens to `FirebaseMessaging.onMessage`, a push that arrives
while it is open goes there instead: call `handleFixPush` from there too.

After `dn patch`, send one push to the topic, as data only, for example with
Firebase's Admin SDK for Node.js and a service account key of your project.
The `android` part asks for high priority. The `apns` part makes it a silent
push on iPhones: `contentAvailable` is sent as `"content-available": 1`, with
the background push type and priority 5 that Apple asks for.

```js
const admin = require('firebase-admin');
admin.initializeApp({ credential: admin.credential.cert(require('./service-account.json')) });
admin.messaging().send({
  topic: 'code_push',
  data: { code_push: 'fix' },
  android: { priority: 'high' },
  apns: {
    headers: { 'apns-push-type': 'background', 'apns-priority': '5' },
    payload: { aps: { contentAvailable: true } },
  },
}).then((id) => console.log('sent', id));
```

What happens on the phone:

- **The app is closed, on Android.** The push starts it in the background,
  without a screen, and the fix downloads. The app then closes itself, so
  that the next time the person opens it, it starts fresh with the fix. If
  the person opens it while the fix is still downloading, that open runs the
  old code, and the one after runs the fix.
- **The app is closed, on iPhone.** iOS starts the app in the background for
  the push, and the fix downloads. The app is not closed: the fix runs at the
  next start, and if the app is still in memory when the person opens it,
  `CodePush.nextStart` tells it that a fix waits.
- **The app is open, on screen or behind another app.** The fix downloads
  and waits for the next start. The app is never closed while someone uses
  it; `CodePush.nextStart` tells it that a fix waits (see above).
- **You withdrew a fix** with `dn withdraw`. The same push takes the
  withdrawal to phones sooner.

Good to know:

- It is best effort. Android delivers nothing to an app the person stopped
  with "Force stop" in the settings, and a phone that is off or offline gets
  the push later, or the fix at the app's next start as before.
- Every phone that gets the push downloads the fix, including the phones of
  people who would not have opened the app again soon. Those downloads count
  toward your plan's fix installs.
- Send one push for each fix. `CodePush.checkFromPush` waits a random few
  seconds before it asks, so that the phones do not all ask in the same
  second.
- iOS decides when a push without a notification arrives: sometimes minutes
  after you sent it, and it may hold some back, for example in Low Power Mode.
  It does not wake an app the person closed from the app switcher: that app
  gets the fix at its next start.

## What a fix can use

On iPhone a fix changes what the plain functions of a file do. Inside them you
can use:

- **Text, numbers and dates**, with their methods: `trim()`, `toUpperCase()`,
  `price * 1.5`, `toStringAsFixed(2)`, `Duration`, `DateTime`.
- **Everyday Dart**: `if`, `switch`, `for … in` over a list or a set your app
  hands over, records, closures, `try` and `catch`.
- **Everything public in your app's other files**: classes, fields, methods,
  enums, extensions, and your own widgets.
- **A new function** in the file you change, called from a fixed function in
  that same file.

**This needs a release made with the current `dn`.** An app released with an
earlier `dn` kept less, so `dn patch ios` refuses even `price * 1.5` for it and
tells you why. Run `dn upgrade`, then ship one store release, and the fixes
after it get the full set.

## What a fix cannot do

These are the limits of an iPhone fix today. `dn patch ios` refuses each of
these before anything is sent, and says what to do instead:

- **Change a function's type.** Making `priceWithTax` return a `double` is
  refused with "it changes the shape of the released code".
- **Change a file that declares a class**, a mixin, an enum or an extension
  type. So every screen's file is refused: a widget is a class. Keep the code
  you may want to fix in files of plain functions, as this app does.
- **Add a class or a file.** Both need a store release, and so does a new
  method on a class the app was released with.
- **Use a variable of the changed file.** Keep variables in another file. A
  constant, or a `final` with a plain value, is fine to use.
- **Change a value, a getter or an extension of the changed file.** Put the new
  value inside the function that needs it.
- **Hand over a function of the changed file by its name**, as in
  `onPressed: save` or `list.map(format)`. Write `() => save()` or
  `(item) => format(item)` instead.
- **Use a list's or a map's own members**: `length`, `list[0]`, `add`,
  `contains`, `keys`. Going through a list with `for … in` works.
- **Use `Future`**, so most `async` code.
- **Use patterns that look inside a list, a map or an object**, or compare, such
  as `case > 5`.
- **Build widgets outside the small allowed set.** `Text`, `Row` and `Column`
  are in it; `TextStyle` and `Icon` are not. That is why the screen, not
  `fix_me.dart`, turns the icon's name into an icon.
- **Bring a new picture, font or sound file.** A fix carries Dart code
  only. Files are packed into the app by the store build, so a fix can
  choose among the files the app already has, or show one differently, but
  cannot add one. The same goes for a plugin's native code and for the
  framework itself.

One limit no refusal catches: **a fix cannot show an icon the store release
does not draw.** A store build keeps only the icons your code uses and
trims the rest of each icon font, which keeps the app small. A fix brings
code, not fonts, so an icon that first appears in a fix shows as a blank
space. Use an icon the release already shows, or ship the new one in a
store release.

## If something does not look right

- **`dn` says the GitHub account you signed in with has no DartNative
  plan**: you chose another GitHub account than the one that holds your
  plan. Run `dn login` again and choose that one.
- **"Update dn, then run dn login."**: the `dn` you ran still publishes
  with the licence key, which the update service no longer accepts.
  Update `dn` and sign in.
- **A line says the app's id belongs to another DartNative account**: the
  id this tutorial comes with was left in place (the yellow card is then at
  the top of the screen), or you used an id someone else already released.
  The app keeps running, but gets no fixes. Set an id of your own on both
  platforms (see Before you start), make a new release from step 2 and
  install it again.
- **The phone never changes after a restart (iPhone)**: you probably
  installed with a plain `dn run --release`. Delete the app from the phone
  and install again with the command in step 3.
- **"fix N was built for another framework revision"** in the line under
  the button: the app on the phone and the tool that built the fix come
  from different DartNative builds. Update the SDK, make a new release, and
  start again from step 2.
- **"It was released with DartNative 1.3.0"** from `dn patch`: you have
  another DartNative release than the one the app was released with. To
  build fixes for that release, switch back with the command it names
  (`dn use 1.3.0`); or make a new release. When that release is no longer
  available, only a new release works. (A `dn` from before `dn use` says
  "This app was released with a different DartNative than you have now":
  make a new release.)
- **`adb install` fails with a signature message**: a debug build is
  installed. `adb uninstall <your application id>` first.
- **Taking a fix down**: a fix that turns out wrong can be withdrawn by
  its number:

  ```sh
  dn withdraw ios 2     # or:  dn withdraw android 2
  ```

  Phones that already have fix 2 remove it at their next start, and the
  start after that runs the newest fix you have not withdrawn, or the
  release as shipped.

This walkthrough was written on a Mac. On Windows the Android commands are
expected to work the same way, but that has not been walked yet.
