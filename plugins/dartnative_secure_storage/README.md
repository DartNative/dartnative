# dartnative_secure_storage

Encrypted key–value storage for DartNative — the iOS Keychain and Android
EncryptedSharedPreferences behind the familiar `flutter_secure_storage` API. iOS and Android.

## Why you'll like it

- **Encrypted at rest** — Keychain on iOS, EncryptedSharedPreferences on Android.
- **Familiar API** — `read` / `write` / `delete` / `readAll` / `deleteAll` / `containsKey`, like `flutter_secure_storage`.
- **Zero setup** — self-contained native bridge over FFI; no MethodChannel, no extra wiring.

## Highlights

- **`read({key})` / `write({key, value})` / `delete({key})`**
- **`readAll()` / `deleteAll()` / `containsKey({key})`** — enumerate, clear, or test for a key.

- **`IOSOptions`** — on iOS, choose the Keychain service, share values with your extensions
  through an access group, let them travel with iCloud Keychain, and say when they can be read.

> With no options the plugin uses sensible defaults: on iOS its own Keychain service, readable
> after the first unlock, on this device only; on Android EncryptedSharedPreferences AES-256.
> `AndroidOptions.resetOnError` (default `true`, Android-only, matching upstream): if the
> encrypted keyset can't be decrypted (e.g. after a backup-restore), the store is wiped and
> recreated instead of failing. The other `AndroidOptions` are accepted and ignored.

## Install

```yaml
dependencies:
  dartnative_secure_storage: ^1.1.0   # from dartpub.dev
```

```bash
dn pub get
```

```dart
void main() {
  DartNativePluginRegistrant.registerAll();
  runApp(const MyApp());
}
```

## Quick look

```dart
import 'package:dartnative_secure_storage/dartnative_secure_storage.dart';

final storage = SecureStorage();

await storage.write(key: 'token', value: 'abc123');
final token = await storage.read(key: 'token');   // 'abc123' or null
await storage.delete(key: 'token');
```

Read everything, or clear it:

```dart
final all = await storage.readAll();   // Map<String, String>
await storage.deleteAll();
```

## iOS options

```dart
const storage = SecureStorage(
  iOptions: IOSOptions(
    accountName: 'com.example.app.keys',            // the Keychain service
    groupId: 'ABCDE12345.com.example.app.keychain', // shared with your extensions
    accessibility: KeychainAccessibility.first_unlock,
    synchronizable: true,                           // travels with iCloud Keychain
  ),
);
```

Each field you leave out keeps the default. A call can pass its own `iOptions` in place of
the storage's. A value that syncs cannot have a "this device" accessibility.

Coming from Flutter? Pass the options your Flutter build passed and the app reads what
`flutter_secure_storage` saved on iOS. If it passed none, pass
`IOSOptions(accountName: IOSOptions.flutterDefaultAccountName, accessibility: KeychainAccessibility.unlocked)`:
that is the service and the level `flutter_secure_storage` uses by default.

## When a call fails

A call the platform could not carry out throws a `SecureStorageException`, on iOS and on
Android. A key with no value is not a failure: it reads as `null`.

```dart
try {
  await storage.write(key: 'token', value: token);
} on SecureStorageException catch (e) {
  // e.operation: 'write'. e.status: the Keychain's OSStatus on iOS, a small code on Android.
  // e.reason says what it usually means.
}
```

On iOS the usual ones are a phone that is still locked (-25308) and a `groupId` the app is
not entitled to (-34018). On Android it is a store that cannot be read while
`resetOnError` is `false`; with the default `true` the store is wiped and made again.

## Platform setup

### iOS

No native setup required, unless you pass a `groupId`: the app, and each extension that reads
the values, then needs that group in its Keychain Sharing entitlement.

### Android

No native setup required.

## Example

The [`example/`](./example) app writes, reads, and clears a secret — borrow from it freely.

## Credits & license

API mirrors
[`flutter_secure_storage`](https://github.com/juliansteenbakker/flutter_secure_storage)
(BSD-3-Clause); the plugin ships its own native bridge — Keychain on iOS,
EncryptedSharedPreferences on Android — over FFI, built on the DartNative framework's
runtime (FFI loader, and the Android application context).

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
