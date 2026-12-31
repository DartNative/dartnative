# dartnative_social_sign_in

Social sign-in for DartNative: Google Sign-In on both platforms, plus native Sign in with Apple
on iOS. Backed by the platform's own auth flows (GoogleSignIn / Android Credential Manager and
`ASAuthorizationController`).

## Why you'll like it

- **The native sign-in sheets**: the real Google account picker and the system Sign in with
  Apple sheet, not a web view you have to babysit.
- **Familiar API**: `GoogleSignIn().signIn()` and `SignInWithApple.getAppleIDCredential(...)`,
  mirroring the packages you already know.
- **The tokens you need**: ID token and access token from Google, the authorization credential
  from Apple, ready to hand to your backend or Supabase.
- **Google APIs from the device**: ask for a scope such as Google Drive's once, then get a valid
  access token without any screen, also after a restart and in a background task.

## Highlights

- **`GoogleSignIn({serverClientId}).signIn()`** → a `GoogleSignInAccount` (email, displayName,
  photoUrl, `authentication.idToken` / `accessToken`), or `null` if canceled. **iOS and Android.**
- **`signInSilently()`, `requestScopes()`, `canAccessScopes()`, `account.clearAuthCache()`,
  `signOut()`, `disconnect()`** → access tokens for Google APIs, with google_sign_in's calls.
  **iOS and Android.**
- **`SignInWithApple.getAppleIDCredential({scopes, nonce})`** → an `AuthorizationCredentialAppleID`.
  **iOS only**: Apple provides no native Android SDK.

## Install

```yaml
dependencies:
  dartnative_social_sign_in: ^1.2.0   # from dartpub.dev
```

```bash
dn pub get
```

Register the plugin once, in `main()`:

```dart
void main() {
  DartNativePluginRegistrant.registerAll();
  runApp(const MyApp());
}
```

## Quick look

**Google Sign-In** (iOS and Android)

```dart
import 'package:dartnative_social_sign_in/social_sign_in.dart';

final account = await GoogleSignIn(serverClientId: 'YOUR-WEB-CLIENT-ID').signIn();
if (account != null) {
  final idToken = account.authentication.idToken;   // send to your backend
  print('Signed in as ${account.email}');
}
```

**Sign in with Apple** (iOS only)

```dart
final credential = await SignInWithApple.getAppleIDCredential(
  scopes: [
    AppleIDAuthorizationScopes.email,
    AppleIDAuthorizationScopes.fullName,
  ],
);
// credential.identityToken / credential.authorizationCode → your backend
```

## Google APIs (Drive and others)

To call a Google API from the device, such as Google Drive, your app asks the user for the API's
scopes once, and then asks the plugin for an access token whenever it calls the API. The calls are
google_sign_in's.

```dart
const google = GoogleSignIn(
  scopes: [
    'https://www.googleapis.com/auth/drive.appdata', // the app's hidden folder
    'https://www.googleapis.com/auth/drive.file',    // the files the app makes
  ],
);

// From a tap, such as "Back up to Google Drive": the sign-in sheet, then
// Google's consent for the scopes.
final account = await google.signIn();

// Later, any time, without a screen: a valid access token for the scopes.
final again = await google.signInSilently();
final token = again?.authentication.accessToken;
```

- **Ask on the user's action.** Google asks apps to request a scope when the user does something
  that needs it. `signIn()` asks for the constructor's `scopes`; for a user already signed in,
  `requestScopes([...])` asks for more and says whether every one was granted. Both show Google's
  screens; call them from a tap. Google lets the user untick a scope: check with
  `canAccessScopes`.
- **A token without a screen.** `signInSilently()` returns the account with an access token that
  is valid now, or `null` when nobody is signed in or a scope is not granted. It never shows
  anything, works after the app was closed and restarted, and in a background task (load the
  plugin there first, as `main()` does). Call it before each use: a token lasts about an hour.
- **A token Google refused.** When an API answers 401, call `account.clearAuthCache()` and then
  `signInSilently()` again: it gets a new token from Google instead of the one the device holds.
- **Errors.** `signInSilently(suppressErrors: false)` throws a `GoogleSignInException` instead of
  returning `null`. Its `code` is one of google_sign_in's: `GoogleSignIn.kSignInRequiredError`
  (nobody signed in, or a scope not granted), `kNetworkError`, `kSignInFailedError`.
- **Signing out.** `signOut()` signs the user out on this device; Google keeps what the user
  granted. `disconnect()` takes it all back.

**The token function of `dartnative_google_drive`**, in a few lines:

```dart
GoogleSignInAccount? _account;

Future<String?> driveToken({required bool refresh}) async {
  if (refresh) await _account?.clearAuthCache();
  try {
    _account = await google.signInSilently(suppressErrors: false);
  } on GoogleSignInException catch (e) {
    if (e.code != GoogleSignIn.kSignInRequiredError) rethrow; // a network failure, …
    _account = null; // nobody signed in, or Drive not granted
  }
  return _account?.authentication.accessToken;
}
```

### Differences from google_sign_in

- `account.authentication` is a field filled in when the account is returned, not a `Future`. Its
  access token was valid then; for one valid now, call `signInSilently()` again.
- `signInSilently()` asks the platform on every call, so `reAuthenticate` changes nothing.
- On Android, after `signInSilently()` the account holds the email and the access token only:
  `idToken`, `displayName` and `photoUrl` are null. Android gives them only from its sign-in sheet,
  so call `signIn()` when your server needs an ID token.
- On Android the plugin keeps the email of the account that signed in, in the app's storage that
  is not backed up, until `signOut()` or `disconnect()`; `signInSilently()` and `requestScopes()`
  use it. `disconnect()` can revoke access only for that account.
- `requestScopes()` needs someone signed in on this device; otherwise it throws with
  `kSignInRequiredError`.
- `canAccessScopes()` asks the platform; its `accessToken` argument is not used.
- There is no `currentUser`, `onCurrentUserChanged` or `isSignedIn()`: keep the account a call
  returns, or call `signInSilently()`.
- On iOS `clearAuthCache()` makes the next `signInSilently()` refresh the token even before it
  expires.

## Platform setup

### Google Cloud

Google sign-in works through OAuth clients of a Google Cloud project. In the
[Google Cloud console](https://console.cloud.google.com), under **Google Auth platform**:

1. **Branding**: the app's name and a support email. **Audience**: while the app is in testing,
   add the Google accounts you test with as test users. In testing, Google ends a grant after 7
   days; on iOS `signInSilently()` then returns `null` until the user signs in again.
2. **Data Access**: add every scope the app asks for besides `openid`, `email` and `profile`, and
   enable the API itself under **APIs & Services > Library** (for example the Google Drive API).
3. **Clients**: one per platform, below.

### iOS

**Google Sign-In:**

1. An OAuth client of the type **iOS**, with your app's bundle ID. Give the plugin its client ID
   in one of three ways, the first that is set wins:
   - in code: `GoogleSignIn(clientId: ...)`, for example from
     `--dart-define=GOOGLE_IOS_CLIENT_ID=...` and `String.fromEnvironment`;
   - `GIDClientID` in `Info.plist`;
   - a `GoogleService-Info.plist` in the app target, whose `CLIENT_ID` is read. It holds
     `CLIENT_ID` / `REVERSED_CLIENT_ID` only once the iOS OAuth client exists: enable the Google
     provider in Firebase Authentication (or create the iOS client in the Cloud console) and
     download the plist again.
2. The client ID reversed (`com.googleusercontent.apps.…`, the plist's `REVERSED_CLIENT_ID`) as a
   URL scheme in `Info.plist`, under `CFBundleURLTypes`: it's how Google's screen returns to your
   app. It is needed however the client ID is given.

If no client ID can be resolved, or the URL scheme is missing, the calls that show Google's screen
throw a `GoogleSignInException` explaining the missing configuration (it never crashes).

**Sign in with Apple:** enable the **Sign in with Apple** capability for your app target (adds
the `com.apple.developer.applesignin` entitlement, referenced from the target's
`CODE_SIGN_ENTITLEMENTS` build setting). Without it authorization fails with **error 1000**.
The capability needs an explicit App ID, so use a bundle identifier unique to your team.

### Android

**Google Sign-In** uses the Android Credential Manager for the sign-in and Google's authorization
client for access tokens: no config file needed, but two OAuth clients must exist in your Google
Cloud project:

1. A **web** client: pass its ID as `serverClientId` in code (the ID token is addressed to
   your server, which is what verifies it). `signIn()` needs it; the other calls do not. An app
   with Firebase's `google-services.json` and the `com.google.gms.google-services` Gradle plugin
   can leave it out: the plugin takes the web client of that file.
2. An **Android** client matching your app's package name and **SHA-1 signing fingerprint**
   (`./gradlew signingReport` prints the debug SHA-1; in Firebase: Project settings → your
   Android app → *Add fingerprint*). Without it Google recognizes no app and issues no
   credentials. A debug build and a release build are signed differently, so each needs its
   own; for an app that Google Play signs, take the SHA-1 from the Play Console.

Good to know on Android:

- `signInSilently()` asks Google Play services for the token on every call, which takes about a
  tenth of a second on a current phone. Keep the token yourself when you make many calls in a row.
- `clearAuthCache()` answers within 8 seconds and `disconnect()` within 10, with any version of
  Google Play services. With an older one, `disconnect()` revokes through Google's revocation
  endpoint; the plugin declares the `INTERNET` permission for it.

**Sign in with Apple** is not available on Android (Apple ships no native Android SDK).

## Credits & license

Based on [`google_sign_in`](https://pub.dev/packages/google_sign_in) (Flutter Authors, BSD-3) and
[`sign_in_with_apple`](https://pub.dev/packages/sign_in_with_apple) (About You GmbH, MIT),
reworked to run natively on DartNative.

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
