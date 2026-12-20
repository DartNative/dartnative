## 1.3.0

- AES-GCM from one file to another: `AES.encryptFileRange` and
  `AES.decryptFileRange` work on a part of a file and append the result to
  another file. A file of any size takes the memory of one part at a time,
  its bytes do not pass through Dart, and the screen stays smooth meanwhile.
- `AES.encrypt` and `AES.decrypt` and the two file calls open each other's
  results.
- A file that cannot be read or written throws a `CryptoFileException`, which
  says whether the disk is full, the file is too short, or it could not be
  read or written. The file being written is then as it was before the call.

## 1.2.1

- RSA is available on iOS, on devices and simulators.

## 1.2.0

- HMAC with SHA-256: `HMAC.sha256(key, data)` gives a 32-byte code.
- HKDF with SHA-256 turns a shared secret into keys:
  `HKDF.derive(salt, ikm, info, length)`, or its two steps
  `HKDF.extract` and `HKDF.expand`.

## 1.1.0

- On iOS, AES, PBKDF2 and digests work again: in 1.0.0 the plugin failed
  to load there, because its iOS build carried no RSA. RSA is not available
  on iOS in this version, and an RSA call there throws an
  `UnsupportedError`. Android is unchanged.
- Key exchange that a quantum computer does not break: `XWing` joins
  ML-KEM-768 and X25519 and gives both sides a 32-byte secret, ready to be
  an AES key.
- `MLKEM768` and `X25519` are also there on their own.
- `XWing` gives the same results as Apple's CryptoKit on iOS 26, so an app
  can talk to code that uses the system's.
- The key exchange works the same on iOS and Android, on every version the
  plugin supports.
- On Android, AES with a 192-bit key gives the same result as every other
  case: a 12-byte nonce, the ciphertext and the tag. In 1.0.0 the nonce
  there had 16 bytes, and the plugin could not open its own result.
- On Android, what 1.0.0 sealed under a 192-bit key opens now. iOS does not
  open it.
- On Android, opening takes about as long as sealing. In 1.0.0 it took over
  ten times as long.
- On Android, AES can be called from several isolates at once. In 1.0.0
  calls at the same time failed.
- AES, PBKDF2 and the digests work in a background isolate with no setup.
  In 1.0.0 the isolate had to call `CryptoFFIBindings.loadSymbols()` first.

## 1.0.0

- First release: encrypt, sign and hash with RSA, AES and SHA-2 on iOS and
  Android, using the platform's own crypto.
