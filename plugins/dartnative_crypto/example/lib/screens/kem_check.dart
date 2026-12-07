// A check of the plugin's key exchange (XWing, MLKEM768, X25519) against
// published values, run on the device.
//
//   dn run --dart-define=CRYPTO_KEM_CHECK=true
//
// prints one line per check, each starting with [CryptoKemCheck].
//
// Two more defines check the plugin against another implementation of
// X-Wing, such as Apple's CryptoKit, in both directions:
//
//   CRYPTO_KEM_OTHER_CIPHERTEXT, CRYPTO_KEM_OTHER_SECRET (hex): a ciphertext
//     the other side made for the test vector's public key, and its secret.
//     The plugin must open it to that secret.
//   CRYPTO_KEM_OTHER_PUBLIC_KEY (hex): a public key of the other side. The
//     plugin encapsulates to it and prints the ciphertext (in four numbered
//     pieces, to be joined) and the secret, for the other side to open and
//     compare.

import 'dart:typed_data';

import 'package:dartnative_crypto/dartnative_crypto.dart';

import 'kem_vectors.dart';

const _otherCiphertext = String.fromEnvironment('CRYPTO_KEM_OTHER_CIPHERTEXT');
const _otherSecret = String.fromEnvironment('CRYPTO_KEM_OTHER_SECRET');
const _otherPublicKey = String.fromEnvironment('CRYPTO_KEM_OTHER_PUBLIC_KEY');

String _toHex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _hex(String hex) => Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Runs every check and returns its lines: `PASS …`, `FAIL …`, `NOTE …`,
/// and a last line with the counts.
List<String> runKemCheck() {
  final lines = <String>[];
  void check(String what, bool Function() holds) {
    try {
      lines.add('${holds() ? 'PASS' : 'FAIL'} $what');
    } on Object catch (e) {
      lines.add('FAIL $what (threw $e)');
    }
  }

  /// Whether [call] throws a [KemException] with [code].
  bool refused(int code, void Function() call) {
    try {
      call();
      return false;
    } on KemException catch (e) {
      return e.code == code;
    }
  }

  /// Whether [call] throws an [ArgumentError].
  bool badArgument(void Function() call) {
    try {
      call();
      return false;
    } on ArgumentError {
      return true;
    }
  }

  // ── X25519: the values of RFC 7748 ────────────────────────────────────────
  check('X25519: RFC 7748, section 5.2, first vector', () {
    final out = X25519.sharedSecret(
        _hex('a546e36bf0527c9d3b16154b82465edd'
            '62144c0ac1fc5a18506a2244ba449ac4'),
        _hex('e6db6867583030db3594c1a424b15f7c'
            '726624ec26b3353b10a903a6d0ab1c4c'));
    return _same(
        out,
        _hex('c3da55379de9c6908e94ea4df28d084f'
            '32eccf03491c71f754b4075577a28552'));
  });
  final alice = _hex('77076d0a7318a57d3c16c17251b26645'
      'df4c2f87ebc0992ab177fba51db92c2a');
  final bob = _hex('5dab087e624a8a4b79e17f8b83800ee6'
      '6f3bb1292618b6fd1c2f8b27ff88e0eb');
  final shared = _hex('4a5d9d5ba4ce2de1728e3bf480350f25'
      'e07e21c947d19e3376f09b3c1e161742');
  check(
      'X25519: RFC 7748, section 6.1, the two public keys',
      () =>
          _same(
              X25519.publicKeyOf(alice),
              _hex('8520f0098930a754748b7ddcb43ef75a'
                  '0dbf3a0d26381af4eba4a98eaa9b4e6a')) &&
          _same(
              X25519.publicKeyOf(bob),
              _hex('de9edb7d7b7dc1b4d35b61c2ece43537'
                  '3f8343c85b78674dadfc7e146f882b4f')));
  check(
      'X25519: RFC 7748, section 6.1, both sides get the shared secret',
      () =>
          _same(X25519.sharedSecret(alice, X25519.publicKeyOf(bob)), shared) &&
          _same(X25519.sharedSecret(bob, X25519.publicKeyOf(alice)), shared));
  check('X25519: two fresh pairs agree', () {
    final a = X25519.generateKeyPair();
    final b = X25519.generateKeyPair();
    return a.publicKey.length == 32 &&
        !_same(a.secretKey, b.secretKey) &&
        _same(X25519.sharedSecret(a.secretKey, b.publicKey),
            X25519.sharedSecret(b.secretKey, a.publicKey));
  });
  check(
      'X25519: a weak public key is refused',
      () => refused(KemException.weakPublicKey,
          () => X25519.sharedSecret(alice, Uint8List(32))));
  check('X25519: a key of the wrong length is an argument error',
      () => badArgument(() => X25519.publicKeyOf(Uint8List(31))));

  // ── ML-KEM-768 ────────────────────────────────────────────────────────────
  check('MLKEM768: the sizes are those of FIPS 203', () {
    final pair = MLKEM768.generateKeyPair();
    final sealed = MLKEM768.encapsulate(pair.publicKey);
    return pair.publicKey.length == 1184 &&
        pair.secretKey.length == 2400 &&
        sealed.ciphertext.length == 1088 &&
        sealed.sharedSecret.length == 32;
  });
  check('MLKEM768: the owner of the key gets the same secret', () {
    final pair = MLKEM768.generateKeyPair();
    final sealed = MLKEM768.encapsulate(pair.publicKey);
    return _same(MLKEM768.decapsulate(sealed.ciphertext, pair.secretKey),
        sealed.sharedSecret);
  });
  check('MLKEM768: a changed ciphertext gives another secret, not an error',
      () {
    final pair = MLKEM768.generateKeyPair();
    final sealed = MLKEM768.encapsulate(pair.publicKey);
    sealed.ciphertext[7] ^= 0x10;
    return !_same(MLKEM768.decapsulate(sealed.ciphertext, pair.secretKey),
        sealed.sharedSecret);
  });
  check('MLKEM768: the same seed gives the same pair, another seed another',
      () {
    final seed = Uint8List.fromList(List.generate(64, (i) => i * 3 + 1));
    final one = MLKEM768.generateKeyPair(seed: seed);
    final two = MLKEM768.generateKeyPair(seed: seed);
    seed[0] ^= 1;
    final three = MLKEM768.generateKeyPair(seed: seed);
    return _same(one.publicKey, two.publicKey) &&
        _same(one.secretKey, two.secretKey) &&
        !_same(one.publicKey, three.publicKey);
  });
  check(
      'MLKEM768: bytes that are not a public key are refused',
      () => refused(
          KemException.invalidPublicKey,
          () => MLKEM768.encapsulate(
              Uint8List(1184)..fillRange(0, 1184, 0xff))));
  check('MLKEM768: a damaged secret key is refused', () {
    final pair = MLKEM768.generateKeyPair();
    final sealed = MLKEM768.encapsulate(pair.publicKey);
    pair.secretKey[2400 - 40] ^= 1;
    return refused(KemException.invalidSecretKey,
        () => MLKEM768.decapsulate(sealed.ciphertext, pair.secretKey));
  });

  // ── X-Wing: the specification's first test vector ─────────────────────────
  final secretKey = _hex(xwingVectorSecretKey);
  final publicKey = _hex(xwingVectorPublicKey);
  final ciphertext = _hex(xwingVectorCiphertext);
  final secret = _hex(xwingVectorSharedSecret);
  check('XWing: the vector\'s public key comes from its secret key',
      () => _same(XWing.publicKeyOf(secretKey), publicKey));
  check('XWing: the vector\'s ciphertext and secret come from its seed', () {
    final sealed = XWing.encapsulateWithSeed(
        publicKey, _hex(xwingVectorEncapsulationSeed));
    return _same(sealed.ciphertext, ciphertext) &&
        _same(sealed.sharedSecret, secret);
  });
  check('XWing: the vector\'s ciphertext opens to its secret',
      () => _same(XWing.decapsulate(ciphertext, secretKey), secret));
  check('XWing: the sizes are those of the specification', () {
    final pair = XWing.generateKeyPair();
    final sealed = XWing.encapsulate(pair.publicKey);
    return pair.publicKey.length == 1216 &&
        pair.secretKey.length == 32 &&
        sealed.ciphertext.length == 1120 &&
        sealed.sharedSecret.length == 32;
  });
  check('XWing: 50 fresh key pairs each give both sides the same secret', () {
    for (var i = 0; i < 50; i++) {
      final pair = XWing.generateKeyPair();
      final sealed = XWing.encapsulate(pair.publicKey);
      if (!_same(XWing.decapsulate(sealed.ciphertext, pair.secretKey),
          sealed.sharedSecret)) {
        return false;
      }
    }
    return true;
  });
  check('XWing: two encapsulations to one key differ', () {
    final pair = XWing.generateKeyPair();
    final one = XWing.encapsulate(pair.publicKey);
    final two = XWing.encapsulate(pair.publicKey);
    return !_same(one.ciphertext, two.ciphertext) &&
        !_same(one.sharedSecret, two.sharedSecret);
  });
  check('XWing: someone else\'s secret key gives another secret', () {
    final pair = XWing.generateKeyPair();
    final other = XWing.generateKeyPair();
    final sealed = XWing.encapsulate(pair.publicKey);
    return !_same(XWing.decapsulate(sealed.ciphertext, other.secretKey),
        sealed.sharedSecret);
  });
  check('XWing: a public key of the wrong length is an argument error',
      () => badArgument(() => XWing.encapsulate(Uint8List(1215))));

  // ── With another implementation of X-Wing ────────────────────────────────
  if (_otherCiphertext.isNotEmpty) {
    check(
        'XWing: a ciphertext made by another implementation opens to its secret',
        () => _same(XWing.decapsulate(_hex(_otherCiphertext), secretKey),
            _hex(_otherSecret)));
  }
  if (_otherPublicKey.isNotEmpty) {
    try {
      final sealed = XWing.encapsulate(_hex(_otherPublicKey));
      // In pieces: a log line is cut after about a thousand characters.
      final ciphertext = _toHex(sealed.ciphertext);
      const piece = 560;
      for (var i = 0; i < ciphertext.length; i += piece) {
        final end = i + piece < ciphertext.length ? i + piece : ciphertext.length;
        lines.add('NOTE other ciphertext ${i ~/ piece + 1} '
            '${ciphertext.substring(i, end)}');
      }
      lines.add('NOTE other secret ${_toHex(sealed.sharedSecret)}');
    } on Object catch (e) {
      lines.add('FAIL encapsulating to the other implementation\'s key '
          '(threw $e)');
    }
  }

  // How long one exchange takes on this device.
  try {
    final pair = XWing.generateKeyPair();
    const runs = 200;
    final sealing = Stopwatch()..start();
    late KemEncapsulation sealed;
    for (var i = 0; i < runs; i++) {
      sealed = XWing.encapsulate(pair.publicKey);
    }
    sealing.stop();
    final opening = Stopwatch()..start();
    for (var i = 0; i < runs; i++) {
      XWing.decapsulate(sealed.ciphertext, pair.secretKey);
    }
    opening.stop();
    String ms(Stopwatch w) =>
        (w.elapsedMicroseconds / runs / 1000).toStringAsFixed(3);
    lines.add('NOTE XWing here: encapsulate ${ms(sealing)} ms, '
        'decapsulate ${ms(opening)} ms');
  } on Object catch (e) {
    lines.add('FAIL timing (threw $e)');
  }

  final failed = lines.where((l) => l.startsWith('FAIL')).length;
  final passed = lines.where((l) => l.startsWith('PASS')).length;
  lines.add('$passed passed, $failed failed');
  return lines;
}

/// What RSA does on this platform: it works on Android, and on iOS every
/// call throws an [UnsupportedError] until RSA is written for iOS.
Future<List<String>> runRsaCheck({required bool isIOS}) async {
  try {
    final pair = await RSA.generate(2048);
    final sealed = await RSA.encryptPKCS1v15('hello', pair.publicKey);
    final clear = await RSA.decryptPKCS1v15(sealed, pair.privateKey);
    return [
      isIOS
          ? 'FAIL RSA: expected an UnsupportedError on iOS, and it worked'
          : '${clear == 'hello' ? 'PASS' : 'FAIL'} RSA: a 2048-bit pair '
              'encrypts and decrypts (PKCS1v15)',
    ];
  } on UnsupportedError catch (e) {
    return [
      isIOS
          ? 'PASS RSA: on iOS a call throws UnsupportedError (${e.message})'
          : 'FAIL RSA: UnsupportedError on Android (${e.message})',
    ];
  } on Object catch (e) {
    return ['FAIL RSA: threw $e'];
  }
}
