## 1.2.0

- On Android `serverClientId` can be left out in an app that has Firebase's
  `google-services.json`: `signIn()` takes the web client ID from it, as
  google_sign_in does.

## 1.1.1

- For DartNative 1.16.0 and later, which come with Dart 3.14.4:
  `dn run-tool dartnative_social_sign_in:setup` runs on them.

## 1.1.0

- Access to Google APIs, such as Google Drive, with google_sign_in's calls:
  `GoogleSignIn(scopes: [...])` asks for the scopes at sign-in, and
  `requestScopes` asks for more later, from a tap.
- `signInSilently()` returns the account that signed in before, with an
  access token valid now, without showing anything: also after the app
  was closed, and in a background task. On Android it holds the email and
  the access token only.
- `account.clearAuthCache()` drops a token Google refused: the next
  `signInSilently()` gets a new one.
- `canAccessScopes`, `signOut` and `disconnect`.
- On Android, `clearAuthCache()` and `disconnect()` answer within a few
  seconds with any version of Google Play services. With an older one,
  which lacks Google's newer calls, they use the older ones.
- On iOS the client ID can be passed in code: `GoogleSignIn(clientId: ...)`.
  `GIDClientID` in Info.plist and `GoogleService-Info.plist` work as before.
- On iOS a missing URL scheme for the client ID no longer stops the app:
  the call throws a `GoogleSignInException`.
- `GoogleSignInException` has a `code`, one of google_sign_in's:
  `sign_in_required`, `sign_in_canceled`, `network_error` or
  `sign_in_failed`.

To check when you upgrade:

- On Android the plugin uses version 21.6.0 of Google Play services'
  sign-in library.
- On Android the plugin declares the `INTERNET` permission.
- On Android the plugin keeps the email of the account that signed in, in
  the app's storage that is not backed up, so that `signInSilently()` works
  after a restart. `signOut` and `disconnect` remove it. A user who signed
  in with an earlier version is not known to `signInSilently()` until the
  next `signIn()`.

## 1.0.4

- Google sign-in on Android now returns the access token.
- A Google account now has its `photoUrl`, on iOS and Android.

## 1.0.3

- For DartNative 1.10.1 and later, which come with Dart 3.12.2:
  `dn run-tool dartnative_social_sign_in:setup` runs on them.

## 1.0.2

- A sign-in that finishes after a hot restart no longer crashes the app.

## 1.0.1

- The Sign in with Apple setup tool now runs from your app with
  `dn run-tool dartnative_social_sign_in:setup`.

## 1.0.0

- First release: sign in with Google on iOS and Android, and with Apple on
  iOS.
