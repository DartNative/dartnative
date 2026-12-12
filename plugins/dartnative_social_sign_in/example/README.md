# social_sign_in_example

Example app for **dartnative_social_sign_in**: the same Social Sign-In screen
the framework playground ships, running standalone.

It exercises both providers, each through two button styles:

- **Sign in with Apple**: `ASAuthorizationController` via FFI (iOS only).
- **Sign in with Google**: `GIDSignIn` (iOS) / Credential Manager (Android) via FFI.

and tokens for Google APIs (Google Drive's scopes): a sign-in that asks for them,
`requestScopes`, `signInSilently`, `clearAuthCache`, `signOut`, `disconnect`, and a
check of the tokens against Google (`lib/google_auth_check.dart`).

Result cards show the returned name, email and a truncated ID token; failures
(cancel, missing capability, missing client ID) are rendered inline rather than
thrown, so the app stays usable while you work through the setup below.

## Run it

```sh
dn pub get
dn run -d <device-id>
```

**It runs unconfigured.** No `GoogleService-Info.plist` is committed and the
Sign in with Apple capability is not pre-enabled: both require credentials tied
to *your* Apple team and Google Cloud project. Out of the box the buttons appear
and report their missing configuration when tapped. Wire up whichever provider
you want to try, per the next section.

The example is an official demo: free to run, no license setup.

Always use **`dn`** for run/build/pub commands, not the underlying SDK CLI.

## Configuring the providers

This example's identifiers, for the console entries below:

|          | Identifier                             |
| -------- | -------------------------------------- |
| iOS      | `com.dartnative.socialSignInExample`    |
| Android  | `com.dartnative.social_sign_in_example` |

### Sign in with Apple (iOS)

Open `ios/Runner.xcworkspace` → select the **Runner** target → **Signing &
Capabilities** → **+ Capability** → **Sign in with Apple**.

The capability needs an *explicit* App ID registered to your team, so if the
bundle identifier above is already taken, change it to one of your own first.
Without the capability, authorization fails with **error 1000**, which the demo
surfaces in the Apple result card.

Apple ships no native Android SDK, so this section is iOS-only. On Android the
demo reports that instead of failing.

### Google Sign-In on iOS

1. Pass the iOS client ID at run time, which is what the demo reads:
   ```sh
   dn run -d <device-id> --dart-define=GOOGLE_IOS_CLIENT_ID=<iOS client ID>
   ```
   (Adding your `GoogleService-Info.plist` to the Runner target, or setting
   `GIDClientID` in `Info.plist`, also works when the define is left out.)
2. Give the client ID reversed as the app's URL scheme: that's how the OAuth
   redirect gets back into the app. `Info.plist` already lists
   `$(GOOGLE_REVERSED_CLIENT_ID)`; create `ios/Secrets.xcconfig`, which git
   ignores, with one line:
   ```
   GOOGLE_REVERSED_CLIENT_ID = com.googleusercontent.apps.<the client ID's first part>
   ```
   (the plist's `REVERSED_CLIENT_ID`). Without it, a tap on a Google button
   reports the missing URL scheme.

### Google Sign-In on Android

Credential Manager needs no config file, but two OAuth clients must exist in your
Google Cloud project:

1. A **web** client: pass its ID at run time, which is what the demo reads:
   ```sh
   dn run -d <device-id> --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
   ```
2. An **Android** client matching the package name above and your **SHA-1 signing
   fingerprint** (`./gradlew signingReport` prints the debug SHA-1; in Firebase:
   Project settings → your Android app → *Add fingerprint*). Without it Google
   recognizes no app and issues no credentials.

### Tokens for Google APIs (Drive)

On top of the setup above, in the same Google Cloud project:

1. Enable the **Google Drive API** (APIs & Services > Library).
2. Under **Google Auth platform > Data Access**, add the two scopes the demo
   asks for: `https://www.googleapis.com/auth/drive.appdata` and
   `https://www.googleapis.com/auth/drive.file`. While the app is in testing,
   add the Google account you test with under **Audience > Test users**.

Then tap **Sign in for Drive** once on the device and grant both scopes. From
then on the check runs without a tap, also after the app was closed:

```sh
dn run -d <device-id> \
  --dart-define=GOOGLE_IOS_CLIENT_ID=<iOS client ID> \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client ID> \
  --dart-define=GOOGLE_AUTH_CHECK=true
```

It prints `[GoogleAuthCheck] PASS …` / `FAIL …` / `NOTE …` lines and a count;
no line holds a token or an email. It asks Google's `tokeninfo` which scopes
the token carries and lists one file of the app's Drive folder with it, reading
only. Two more defines end with the steps that undo the grant (tap **Sign in
for Drive** again afterwards): `GOOGLE_AUTH_CHECK_SIGN_OUT=true` and
`GOOGLE_AUTH_CHECK_DISCONNECT=true`.

## Where the code lives

- `lib/social_sign_in_demo.dart`: the whole demo: both flows and the UI. Ported
  verbatim from the playground screen; the only edits are inlining the
  playground's theme-aware palette as dark-mode literals and adding the root
  `App` wrapper.
- `lib/google_auth_check.dart`: the check of the tokens for Google APIs, and
  the token function an app hands `dartnative_google_drive`.
- `lib/main.dart`: `registerAll()` then `runApp`.
- `lib/dartnative_plugin_registrant.dart`: generated; loads the plugin's FFI
  symbols. Regenerated by `dn pub get`, don't hand-edit.
