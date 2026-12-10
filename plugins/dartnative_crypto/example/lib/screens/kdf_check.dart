// A check of the plugin's HMAC-SHA256 and HKDF-SHA256 against published
// values, run on the device.
//
//   dn run --dart-define=CRYPTO_KDF_CHECK=true
//
// prints one line per check, each starting with [CryptoKdfCheck].
//
// The HMAC values are test cases 1 to 7 of RFC 4231, and the HKDF values
// test cases 1 to 3 of RFC 5869 (the SHA-256 ones). The other values (an
// empty key, empty data, the 8,160-byte result) were computed with Python's
// hmac and hashlib.

import 'dart:isolate';
import 'dart:typed_data';

import 'package:dartnative/dartnative.dart' show runInBackground;
import 'package:dartnative_crypto/dartnative_crypto.dart';

String _toHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _hex(String hex) => Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);

Uint8List _ascii(String text) => Uint8List.fromList(text.codeUnits);

Uint8List _repeat(int byte, int count) =>
    Uint8List.fromList(List.filled(count, byte));

Uint8List _range(int from, int to) =>
    Uint8List.fromList([for (var i = from; i < to; i++) i]);

/// RFC 4231, test cases 1 to 7: key, data, and the HMAC-SHA256. Case 5's
/// value is the first 16 bytes only, as the RFC truncates it.
final _rfc4231 = [
  (
    _repeat(0x0b, 20),
    _ascii('Hi There'),
    'b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7',
  ),
  (
    _ascii('Jefe'),
    _ascii('what do ya want for nothing?'),
    '5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843',
  ),
  (
    _repeat(0xaa, 20),
    _repeat(0xdd, 50),
    '773ea91e36800e46854db8ebd09181a72959098b3ef8c122d9635514ced565fe',
  ),
  (
    _range(1, 26),
    _repeat(0xcd, 50),
    '82558a389a443c0ea4cc819899f2083a85f0faa3e578f8077a2e3ff46729665b',
  ),
  (
    _repeat(0x0c, 20),
    _ascii('Test With Truncation'),
    'a3b6167473100ee06e0c796c2955552b',
  ),
  (
    _repeat(0xaa, 131),
    _ascii('Test Using Larger Than Block-Size Key - Hash Key First'),
    '60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54',
  ),
  (
    _repeat(0xaa, 131),
    _ascii('This is a test using a larger than block-size key and a larger '
        'than block-size data. The key needs to be hashed before being used '
        'by the HMAC algorithm.'),
    '9b09ffa71b942fcb27635fbcd5b0e944bfdc63644f0713938a7f51535c3a35e2',
  ),
];

/// RFC 5869, test cases 1 to 3: IKM, salt, info, L, PRK and OKM.
final _rfc5869 = [
  (
    _repeat(0x0b, 22),
    _range(0x00, 0x0d),
    _range(0xf0, 0xfa),
    42,
    '077709362c2e32df0ddc3f0dc47bba6390b6c73bb50f9c3122ec844ad7c2b3e5',
    '3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf'
        '34007208d5b887185865',
  ),
  (
    _range(0x00, 0x50),
    _range(0x60, 0xb0),
    _range(0xb0, 0x100),
    82,
    '06a6b88c5853361a06104c9ceb35b45cef760014904671014a193f40c15fc244',
    'b11e398dc80327a1c8e7f78c596a49344f012eda2d4efad8a050cc4c19afa97c'
        '59045a99cac7827271cb41c65e590e09da3275600c2f09b8367793a9aca3db71'
        'cc30c58179ec3e87c14c01d5c1f3434f1d87',
  ),
  (
    _repeat(0x0b, 22),
    Uint8List(0),
    Uint8List(0),
    42,
    '19ef24a32c717b167f33a91d6f648bdf96596776afdb6377ac434c1c293ccb04',
    '8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d'
        '9d201395faa4b61a96c8',
  ),
];

/// The SHA-256 of the 8,160 bytes HKDF gives for RFC 5869 test case 1's
/// inputs, computed with Python's hmac and hashlib.
const _maxLengthSha256 =
    '06ce7419405a88a66ba5c9795579cb05130c85101924d187552a0f7f57deb091';

/// Derives [rounds] keys with test case 1's inputs and an HMAC of each, and
/// returns what went wrong, or an empty string. Run in several isolates at
/// once, each on a thread of its own in the platform's code.
Future<String> _deriveMany(int rounds) async {
  final (ikm, salt, info, length, _, okm) = _rfc5869[0];
  final (key, data, mac) = _rfc4231[1];
  for (var round = 0; round < rounds; round++) {
    try {
      if (_toHex(await HKDF.derive(salt, ikm, info, length)) != okm) {
        return 'round $round: another key';
      }
      if (_toHex(await HMAC.sha256(key, data)) != mac) {
        return 'round $round: another HMAC';
      }
    } on Object catch (e) {
      return 'round $round: $e';
    }
  }
  return '';
}

/// Runs every check and returns its lines: `PASS …`, `FAIL …`, `NOTE …`,
/// and a last line with the counts.
Future<List<String>> runKdfCheck() async {
  final lines = <String>[];
  Future<void> check(String what, Future<bool> Function() holds) async {
    try {
      lines.add('${await holds() ? 'PASS' : 'FAIL'} $what');
    } on Object catch (e) {
      lines.add('FAIL $what (threw $e)');
    }
  }

  /// Whether [call] throws a [RangeError] for the length.
  Future<bool> lengthRefused(Future<Object?> Function() call) async {
    try {
      await call();
      return false;
    } on RangeError catch (e) {
      return e.name == 'length';
    }
  }

  /// Whether [call] throws anything.
  Future<bool> refused(Future<Object?> Function() call) async {
    try {
      await call();
      return false;
    } on Object {
      return true;
    }
  }

  // ── HMAC-SHA256: RFC 4231 ──────────────────────────────────────────────────
  for (var i = 0; i < _rfc4231.length; i++) {
    final (key, data, expected) = _rfc4231[i];
    final truncated = expected.length < 64;
    await check(
        'HMAC-SHA256: RFC 4231, test case ${i + 1}'
        '${truncated ? ' (the first 16 bytes, as the RFC truncates it)' : ''}',
        () async {
      final mac = await HMAC.sha256(key, data);
      return mac.length == 32 &&
          _toHex(mac).substring(0, expected.length) == expected;
    });
  }

  await check('HMAC-SHA256: an empty key gives what 32 zero bytes give',
      () async {
    final empty = await HMAC.sha256(Uint8List(0), _ascii('abc'));
    final zeros = await HMAC.sha256(Uint8List(32), _ascii('abc'));
    return _toHex(empty) ==
            'fd7adb152c05ef80dccf50a1fa4c05d5a3ec6da95575fc312ae7c5d091836351' &&
        _toHex(zeros) == _toHex(empty);
  });

  await check(
      'HMAC-SHA256: empty data',
      () async =>
          _toHex(await HMAC.sha256(_ascii('Jefe'), Uint8List(0))) ==
          '923598ca6d64af2a5dba79dcd021a8a0fe5c5f557519adaaf0ad532d4506dd30');

  // ── HKDF-SHA256: RFC 5869 ──────────────────────────────────────────────────
  for (var i = 0; i < _rfc5869.length; i++) {
    final (ikm, salt, info, length, prk, okm) = _rfc5869[i];
    final name = 'HKDF-SHA256: RFC 5869, test case ${i + 1}';
    await check('$name, extract gives the PRK',
        () async => _toHex(await HKDF.extract(salt, ikm)) == prk);
    await check('$name, expand gives the OKM',
        () async => _toHex(await HKDF.expand(_hex(prk), info, length)) == okm);
    await check('$name, one call gives the OKM',
        () async => _toHex(await HKDF.derive(salt, ikm, info, length)) == okm);
  }

  // ── The limits ─────────────────────────────────────────────────────────────
  final (ikm1, salt1, info1, _, prk1, okm1) = _rfc5869[0];
  await check(
      'HKDF-SHA256: 8,160 bytes, the most, from expand and from one call',
      () async {
    final expanded = await HKDF.expand(_hex(prk1), info1, HKDF.maxLength);
    final derived = await HKDF.derive(salt1, ikm1, info1, HKDF.maxLength);
    return expanded.length == 8160 &&
        _toHex(await AES.digest(expanded, 'sha256')) == _maxLengthSha256 &&
        _toHex(expanded.sublist(0, 42)) == okm1 &&
        _toHex(derived) == _toHex(expanded);
  });

  await check(
      'HKDF-SHA256: length 0 is refused by expand and by one call',
      () async =>
          await lengthRefused(() => HKDF.expand(_hex(prk1), info1, 0)) &&
          await lengthRefused(() => HKDF.derive(salt1, ikm1, info1, 0)));

  await check(
      'HKDF-SHA256: length 8,161 is refused by expand and by one call',
      () async =>
          await lengthRefused(() => HKDF.expand(_hex(prk1), info1, 8161)) &&
          await lengthRefused(() => HKDF.derive(salt1, ikm1, info1, 8161)));

  // The same lengths sent past Dart's checks, straight to the native side,
  // which must refuse them too.
  final native = CryptoFFIBindings.instance;
  await check(
      'HKDF-SHA256: the native side refuses length 0 and 8,161 too',
      () async =>
          await refused(() => native.hkdfSha256Expand(_hex(prk1), info1, 0)) &&
          await refused(
              () => native.hkdfSha256Expand(_hex(prk1), info1, 8161)) &&
          await refused(() => native.hkdfSha256(salt1, ikm1, info1, 0)) &&
          await refused(() => native.hkdfSha256(salt1, ikm1, info1, 8161)));

  await check('HKDF-SHA256: a PRK shorter than 32 bytes is refused', () async {
    try {
      await HKDF.expand(Uint8List(31), info1, 32);
      return false;
    } on ArgumentError catch (e) {
      return e.name == 'prk' &&
          await refused(() => native.hkdfSha256Expand(Uint8List(31), info1, 32));
    }
  });

  await check(
      'HKDF-SHA256: an empty salt gives what 32 zero bytes give, '
      'in extract and in one call', () async {
    final emptyPrk = await HKDF.extract(Uint8List(0), ikm1);
    final zerosPrk = await HKDF.extract(Uint8List(32), ikm1);
    final emptyOkm = await HKDF.derive(Uint8List(0), ikm1, info1, 42);
    final zerosOkm = await HKDF.derive(Uint8List(32), ikm1, info1, 42);
    return _toHex(emptyPrk) == _toHex(zerosPrk) &&
        _toHex(emptyOkm) == _toHex(zerosOkm);
  });

  await check(
      'HKDF-SHA256: an empty salt and empty input key material',
      () async =>
          _toHex(await HKDF.extract(Uint8List(0), Uint8List(0))) ==
          'b613679a0814d9ec772f95d778c35fc5ff1697c493715653c6c712144292c5ad');

  await check('HKDF-SHA256: 1 byte is the first byte of the longer result',
      () async {
    final one = await HKDF.expand(_hex(prk1), info1, 1);
    return one.length == 1 && _toHex(one) == okm1.substring(0, 2);
  });

  // ── Isolates ───────────────────────────────────────────────────────────────
  await check('HKDF and HMAC in a background isolate with no setup',
      () async {
    final results = await Future.wait([
      runInBackground(() => _deriveMany(1)),
      Isolate.run(() => _deriveMany(1)),
    ]);
    return results.every((r) => r.isEmpty);
  });

  await check('four isolates derive 500 keys each at the same time', () async {
    final found = await Future.wait([
      runInBackground(() => _deriveMany(500)),
      Isolate.run(() => _deriveMany(500)),
      Isolate.run(() => _deriveMany(500)),
      _deriveMany(500),
    ]);
    final wrong = found.where((f) => f.isNotEmpty).toList();
    if (wrong.isNotEmpty) lines.add('NOTE isolates: ${wrong.join('; ')}');
    return wrong.isEmpty;
  });

  // How long a key for one message takes: expand to 32 bytes, the best of
  // three runs of 1,000.
  var best = 1 << 62;
  final sessionKey = _hex(prk1);
  final messageInfo = _ascii('message 42');
  for (var run = 0; run < 3; run++) {
    final watch = Stopwatch()..start();
    for (var i = 0; i < 1000; i++) {
      await HKDF.expand(sessionKey, messageInfo, 32);
    }
    if (watch.elapsedMicroseconds < best) best = watch.elapsedMicroseconds;
  }
  lines.add('NOTE one 32-byte HKDF.expand takes '
      '${(best / 1000).toStringAsFixed(1)} microseconds '
      '(1,000 in ${(best / 1000).toStringAsFixed(1)} ms)');

  final passed = lines.where((l) => l.startsWith('PASS')).length;
  final failed = lines.where((l) => l.startsWith('FAIL')).length;
  lines.add('DONE $passed passed, $failed failed');
  return lines;
}
