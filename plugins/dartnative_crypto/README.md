# dartnative_crypto

RSA, AES and post-quantum key exchange for DartNative — generate keys, encrypt/decrypt,
sign/verify, and agree on a secret. iOS and Android, one API.

## Why you'll like it

- **RSA, done properly** — OAEP and PKCS#1 v1.5 encryption, PSS and PKCS#1 v1.5 signing.
- **AES-GCM** — authenticated symmetric encryption in two calls.
- **Post-quantum key exchange** — ML-KEM-768 with X25519 (X-Wing): two sides agree on an
  AES key that stays secret even from a future quantum computer.
- **Strings or bytes** — every RSA op has a `…Bytes` variant for raw `Uint8List`, plus key
  tooling (generate, PKCS#1 ↔ PKCS#8, derive the public key, PEM-encrypt a private key).

## Highlights

- **`RSA.generate(bits)`** → an `RSAKeyPair` (PEM public + private keys).
- **`RSA.encryptOAEP` / `decryptOAEP`** — OAEP encryption (with `…Bytes` variants).
- **`RSA.signPSS` / `verifyPSS`** (and `signPKCS1v15` / `verifyPKCS1v15`) — signatures.
- **`AES.encrypt(data, key)` / `AES.decrypt(data, key)`** — AES-GCM.
- **`AES.encryptFileRange(…)` / `AES.decryptFileRange(…)`**: AES-GCM from one file to another,
  for files of any size.
- **`AES.pbkdf2(…)`** — PBKDF2 key derivation; **`AES.digest(data, algorithm)`** — SHA-256/384/512.
- **RSA key tooling** — convert between PKCS#1 / PKCS#8 / PKIX / JWK, derive the public key, PEM-encrypt.
- **`XWing.generateKeyPair()` / `encapsulate` / `decapsulate`** — key exchange with ML-KEM-768 and
  X25519 together; **`MLKEM768`** and **`X25519`** on their own.
- **`HMAC.sha256(key, data)`** and **`HKDF.derive(salt, ikm, info, length)`** (with `extract` and
  `expand`): HMAC-SHA256 and HKDF-SHA256, to turn a shared secret into keys.

## Install

```yaml
dependencies:
  dartnative_crypto: ^1.3.0   # from dartpub.dev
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
import 'package:dartnative_crypto/dartnative_crypto.dart';
```

Generate a key pair, then encrypt + decrypt (OAEP):

```dart
final pair = await RSA.generate(2048);

final cipher = await RSA.encryptOAEP('hello', '', RSAHash.SHA256, pair.publicKey);
final clear  = await RSA.decryptOAEP(cipher, '', RSAHash.SHA256, pair.privateKey);
```

Sign + verify (PSS):

```dart
final sig = await RSA.signPSS('message', RSAHash.SHA256, SaltLength.AUTO, pair.privateKey);
final ok  = await RSA.verifyPSS(sig, 'message', RSAHash.SHA256, SaltLength.AUTO, pair.publicKey);
```

AES-GCM:

```dart
final encrypted = await AES.encrypt(data, key); // Uint8List
final decrypted = await AES.decrypt(encrypted, key);
```

The key has 16, 24 or 32 bytes. The result is a 12-byte nonce, the ciphertext and a 16-byte
tag, in that order, on both platforms, so other AES-GCM code can open it. `decrypt` throws
when the key is wrong or a byte was changed.

These two work on the thread that makes the call. For large data, call them from a background
isolate, which needs no setup; for a file, see [Large files](#large-files):

```dart
final encrypted = await runInBackground(() => AES.encrypt(data, key));
```

## Large files

`AES.encryptFileRange` encrypts a part of one file and appends the result to another. The bytes
never pass through Dart, so a video of any size takes the memory of one part at a time:

```dart
import 'dart:io';
import 'dart:math';

const piece = 8 * 1024 * 1024; // 8 MiB

final size = await File(video).length();
for (var at = 0; at < size; at += piece) {
  await AES.encryptFileRange(
      from: video, offset: at, length: min(piece, size - at), key: key, to: sealed);
}
```

And back. Each piece has grown by 28 bytes, its nonce and its tag:

```dart
final sealedSize = await File(sealed).length();
for (var at = 0; at < sealedSize; at += piece + 28) {
  await AES.decryptFileRange(
      from: sealed, offset: at, length: min(piece + 28, sealedSize - at), key: key, to: opened);
}
```

- **The result** is the number of bytes appended. The file to write is made if it is not there, and
  what it already holds stays, so you can start it with a header of your own.
- **The format** is that of `AES.encrypt`: nonce, ciphertext, tag. Either call opens what the other
  made.
- **The screen stays smooth.** The work runs on a thread of the plugin's own, with no background
  isolate to set up. It runs one part at a time, in the order of the calls, so parts started
  together for one file land in order.
- **Memory** is about twice the length of a part, freed when the call ends. On Android 11 and
  earlier the system's cipher keeps copies of its own, and it is up to four times.
- **Order is yours to protect.** A part says nothing about its place in the file. To notice parts
  that were moved, repeated or cut off, give each one a key of its own, made with `HKDF.expand`
  from its number and whether it is the last.

When something is wrong, the file being written is as it was before the call:

| What happened | What the call throws |
|---|---|
| The key is another, or a byte was changed | what `AES.decrypt` throws; nothing is written |
| The file to read is missing or cannot be read | `CryptoFileException`, `CryptoFileError.cannotRead` |
| The file to read ends before the part does | `CryptoFileException`, `CryptoFileError.tooShort` |
| The file to write cannot be made or written | `CryptoFileException`, `CryptoFileError.cannotWrite` |
| The disk is full | `CryptoFileException`, `CryptoFileError.diskFull` |

## Key exchange

Use this when one side must send a secret key to another over a channel others can read:
the first message of a chat, for example.

```dart
// Bob, once: make a key pair. Publish the public key, keep the secret key.
final bob = XWing.generateKeyPair();

// Alice, for a message to Bob:
final sealed = XWing.encapsulate(bob.publicKey);
final message = await AES.encrypt(data, sealed.sharedSecret);
// Send sealed.ciphertext with the message.

// Bob, on receiving them:
final key = XWing.decapsulate(sealed.ciphertext, bob.secretKey);
final clear = await AES.decrypt(message, key);
```

Three classes, the same three calls on each:

| Class | What it is | Public key | Secret key | Ciphertext |
|---|---|---|---|---|
| `XWing` | ML-KEM-768 and X25519 together. **Use this one.** | 1,216 bytes | 32 bytes | 1,120 bytes |
| `MLKEM768` | The post-quantum part alone (FIPS 203) | 1,184 bytes | 2,400 bytes | 1,088 bytes |
| `X25519` | The classical part alone (RFC 7748) | 32 bytes | 32 bytes | none: each side uses the other's public key |

The secret both sides get is 32 bytes.

- **Why two together.** ML-KEM resists a quantum computer but is new; X25519 is long proven
  but a quantum computer would break it. `XWing` stays secret as long as either holds.
- **A wrong ciphertext gives no error.** `decapsulate` with a ciphertext made for another key,
  or changed on the way, returns another secret. That is by design, so that an attacker learns
  nothing from trying. The mistake shows when the message does not decrypt, so encrypt with
  AES-GCM, which checks.
- **It does not say who sent it.** Anyone can encapsulate to a public key. If the receiver
  must know the sender, sign the message as well.
- **Keep the secret key in secure storage.** The public key and the ciphertext are not secret.
- **The calls are synchronous.** They are short: the example prints the time one takes on
  your device.
- **Works with Apple's.** `XWing` follows the X-Wing specification, as CryptoKit's
  `XWingMLKEM768X25519` does on iOS 26 and later: a key or a ciphertext made by one is read by
  the other.

A call the native side refuses throws a `KemException` (bytes that are not a public key, for
example); a value of the wrong length is an `ArgumentError`.

## Keys from a secret: HKDF and HMAC

A key exchange gives one 32-byte secret. HKDF (RFC 5869, with SHA-256) turns it into as many keys
as the app needs, each for a use its `info` names:

```dart
// A session key from the key exchange's secret. The salt need not be secret; empty is allowed.
final sessionKey = await HKDF.derive(salt, sealed.sharedSecret, utf8.encode('session'), 32);

// Then a key for each message, from the session key:
final messageKey = await HKDF.expand(sessionKey, utf8.encode('message 42'), 32);
final message = await AES.encrypt(data, messageKey);
```

- **`HKDF.derive(salt, ikm, info, length)`** does the whole derivation in one call.
  **`HKDF.extract(salt, ikm)`** and **`HKDF.expand(prk, info, length)`** are its two steps, for a
  protocol that keeps the 32-byte pseudorandom key and expands it again for each new key.
- **`length`** is 1 to 8,160 bytes; anything else is a `RangeError`. `expand` takes a key of at
  least 32 bytes; a shorter one is an `ArgumentError`.
- **An empty salt** stands for 32 zero bytes, as the RFC says. Empty `info` and empty input are
  allowed.
- **The same inputs always give the same key,** and a shorter length gives the start of a longer
  one: tell two keys apart by `info`, not by length.

HMAC-SHA256 on its own gives a 32-byte code over some data that only a holder of the key can make:

```dart
final code = await HMAC.sha256(key, data);
```

The key may have any length, none included. To check a code that came with a message, compute it
again and compare every byte before deciding.

Both use the platform's own crypto (CommonCrypto on iOS, `javax.crypto.Mac` on Android), and work
in a background isolate with no setup.

## Platform setup

### iOS

No native setup required (iOS 15+).

### Android

No native setup required (Android API 26+ / Android 8).

## Example

The [`example/`](./example) app generates keys and round-trips encrypt/decrypt and
sign/verify — borrow from it freely.

## Credits & license

Adapted from [`flutter-rsa`](https://github.com/jerson/flutter-rsa) (MIT) and
[`native-crypto-flutter`](https://github.com/hugo-pcl/native-crypto-flutter) (MIT),
reworked to FFI.

The key exchange is built on [`mlkem-native`](https://github.com/pq-code-package/mlkem-native)
(Apache-2.0, ISC or MIT) for ML-KEM-768 and on [Monocypher](https://monocypher.org)
(BSD-2-Clause or CC0) for X25519. Their notices are in `THIRD_PARTY_NOTICES`.

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
