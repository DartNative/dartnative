## 1.1.0

- On iOS, `IOSOptions` is honoured: `accountName`, `groupId`,
  `synchronizable` and `accessibility` choose where in the Keychain a value
  is kept.
- An app shares its values with its extensions through a Keychain access
  group (`groupId`).
- Values marked `synchronizable` travel with iCloud Keychain to the user's
  other devices.
- An app ported from Flutter reads what `flutter_secure_storage` saved on
  iOS, when it passes the options its Flutter build passed.
- A failure is no longer silent, on iOS and on Android: the calls throw a
  `SecureStorageException` with the platform's code and reason. A key with
  no value still reads as null.
- On Android, a store that cannot be read with `resetOnError: false` now
  throws on every call. It used to answer null and save nothing.
- On iOS a value written for the first time can be read after the first
  unlock, as documented. It used to need a second write for that.
- An app that passes no option finds its values where 1.0 kept them.
- An app that already passed `groupId`, `synchronizable` or `accessibility`
  still finds its values. 1.0 ignored those options; a value moves to where
  they say at its next write.

To check when you upgrade:

- `IOSOptions.accessibility` is a `KeychainAccessibility` now. It was an
  `Object?` that nothing read, so code that passed another type no longer
  compiles.
- A `read` can throw. Guard a read that runs while the phone may be locked,
  such as one in a background launch: see MIGRATION.md.
- A `groupId` needs the group in the app's Keychain Sharing entitlement.
  Without it every call with that option throws.

## 1.0.1

- A value longer than 4 KB, such as a private key, is read back whole. It
  used to come back cut short, with no error.
- On Android a value with an emoji, or any character outside the most common
  set, is read back exactly as it was written.

## 1.0.0

- First release: keep passwords, tokens and other secrets encrypted on the
  device, on iOS and Android.
