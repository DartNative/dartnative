// A check of the plugin's AES-GCM, PBKDF2 and digests against published
// values, run on the device.
//
//   dn run --dart-define=CRYPTO_AES_CHECK=true
//
// prints one line per check, each starting with [CryptoAesCheck].
//
// The AES-GCM values are test cases 2, 8 and 14 of the GCM specification
// (McGrew and Viega): a key, a nonce and a text of zeros, for 128, 192 and
// 256 bits. The PBKDF2 and digest values were computed with Python's
// hashlib; the digests are also the "abc" examples of FIPS 180-4.

import 'dart:io' show Platform;
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dartnative/dartnative.dart' show runInBackground;
import 'package:dartnative_crypto/dartnative_crypto.dart';

/// Key size in bits, then the ciphertext and the tag of 16 zero bytes
/// under a key of zeros and a nonce of 12 zeros.
const _gcm = [
  (128, '0388dace60b6a392f328c2b971b2fe78', 'ab6e47d42cec13bdf53a67b21257bddf'),
  (192, '98e7247c07f0fe411c267e4384b0f600', '2ff58d80033927ab8ef4d4587514f0fb'),
  (256, 'cea7403d4d606b6e074ec5d3baf39d18', 'd0d1c8a799996bf0265b98b5d48ab919'),
];

/// What version 1.0.0 gave on Android for [_oldText] under [_oldKey], a
/// 192-bit key: a nonce of 16 bytes where every other result has 12.
const _oldSeal192 =
    'fd3cdddcea2eb5e50c5c89842aac6d0ae5d807cc358658fe1e39c9e46456e8566dd9cb92'
    'b1ff89ab63a0c04a11b2f843d1106ba97cd0295af46d07925cb1a12b3c4b11107a4bd625'
    'c37603df4d';
final _oldKey = Uint8List.fromList(List.generate(24, (i) => 200 - i));
final _oldText = _ascii('sealed by 1.0.0 on Android with a 192-bit key');

Uint8List _ascii(String text) => Uint8List.fromList(text.codeUnits);

String _toHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _hex(String hex) => Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Seals and opens [rounds] texts of growing size under a key of its own,
/// and returns what went wrong, or an empty string. Run in several isolates
/// at once: each one is a thread of its own in the platform's code.
Future<String> _sealAndOpen(int seed, int rounds) async {
  final key = Uint8List.fromList(List.generate(32, (i) => (seed * 31 + i) & 255));
  for (var round = 0; round < rounds; round++) {
    final text = Uint8List.fromList(
        List.generate(1 + (round * 37) % 3000, (i) => (seed + round + i) & 255));
    try {
      final sealed = await AES.encrypt(text, key);
      if (sealed.length != text.length + 28) {
        return 'round $round: ${sealed.length} bytes for ${text.length}';
      }
      final clear = await AES.decrypt(sealed, key);
      if (!_same(clear, text)) return 'round $round: opened to another text';
    } on Object catch (e) {
      return 'round $round: $e';
    }
  }
  return '';
}

/// Runs every check and returns its lines: `PASS …`, `FAIL …`, `NOTE …`,
/// and a last line with the counts.
Future<List<String>> runAesCheck() async {
  final lines = <String>[];
  Future<void> check(String what, Future<bool> Function() holds) async {
    try {
      lines.add('${await holds() ? 'PASS' : 'FAIL'} $what');
    } on Object catch (e) {
      lines.add('FAIL $what (threw $e)');
    }
  }

  /// Whether [call] throws.
  Future<bool> refused(Future<Object?> Function() call) async {
    try {
      await call();
      return false;
    } on Object {
      return true;
    }
  }

  final text = _ascii('The quick brown fox jumps over the lazy dog, twice.');

  for (final (bits, cipher, tag) in _gcm) {
    final key = Uint8List(bits ~/ 8);
    final published = _hex('${'00' * 12}$cipher$tag');
    await check('AES-$bits opens the published value',
        () async => _same(await AES.decrypt(published, key), Uint8List(16)));

    final own = Uint8List.fromList(List.generate(bits ~/ 8, (i) => 255 - i));
    Uint8List? sealed;
    await check('AES-$bits seals to a 12-byte nonce, the text and a 16-byte tag',
        () async {
      sealed = await AES.encrypt(text, own);
      return sealed!.length == 12 + text.length + 16;
    });
    await check('AES-$bits opens its own seal',
        () async => _same(await AES.decrypt(sealed!, own), text));
    await check('AES-$bits refuses a changed byte', () {
      final damaged = Uint8List.fromList(sealed!);
      damaged[damaged.length ~/ 2] ^= 1;
      return refused(() => AES.decrypt(damaged, own));
    });
    await check('AES-$bits refuses another key', () {
      final other = Uint8List.fromList(own)..[0] ^= 1;
      return refused(() => AES.decrypt(sealed!, other));
    });
    await check('AES-$bits in two parts: a 12-byte nonce, and the rest opens',
        () async {
      final parts = await AES.encryptAsList(text, own);
      return parts.length == 2 &&
          parts[0].length == 12 &&
          parts[1].length == text.length + 16 &&
          _same(await AES.decryptAsList(parts, own), text);
    });
  }

  await check('an empty text seals to 28 bytes and opens to nothing', () async {
    final key = Uint8List(32);
    final sealed = await AES.encrypt(Uint8List(0), key);
    return sealed.length == 28 && (await AES.decrypt(sealed, key)).isEmpty;
  });

  await check('two seals of one text differ', () async {
    final key = Uint8List(32);
    return !_same(await AES.encrypt(text, key), await AES.encrypt(text, key));
  });

  for (final bits in const [128, 192, 256]) {
    await check('a new $bits-bit key has ${bits ~/ 8} bytes, and two differ',
        () async {
      final a = await AES.generateSecretKey(bits);
      final b = await AES.generateSecretKey(bits);
      return a.length == bits ~/ 8 && !_same(a, b);
    });
  }

  // What 1.0.0 sealed on Android under a 192-bit key.
  if (Platform.isAndroid) {
    await check('opens what 1.0.0 sealed on Android under a 192-bit key',
        () async =>
            _same(await AES.decrypt(_hex(_oldSeal192), _oldKey), _oldText));
  } else {
    lines.add('NOTE what 1.0.0 sealed on Android under a 192-bit key is '
        '${await refused(() => AES.decrypt(_hex(_oldSeal192), _oldKey)) ? 'refused' : 'opened'} '
        'here');
  }

  // PBKDF2.
  const derived = [
    ('sha256', 1, 32,
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b'),
    ('sha256', 4096, 32,
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a'),
    ('sha384', 2, 48,
        '54f775c6d790f21930459162fc535dbf04a939185127016a04176a0730c6f1f4'
            'fb48832ad1261baadd2cedd50814b1c8'),
    ('sha512', 2, 64,
        'e1d9c16aa681708a45f5c7c4e215ceb66e011a2e9f0040713f18aefdb866d53c'
            'f76cab2868a39b9f7840edce4fef5a82be67335c77a6068e04112754f27ccf4e'),
  ];
  for (final (hash, rounds, length, expected) in derived) {
    await check('PBKDF2 with $hash, $rounds rounds, $length bytes',
        () async => _toHex(await AES.pbkdf2(
                'password', 'salt', length, rounds, hash)) ==
            expected);
  }
  // Text goes to the platform as UTF-8, whatever it holds. The keys were
  // computed with Python's hashlib.pbkdf2_hmac.
  for (final (what, password, salt, key) in const [
    (
      'accents',
      'perché',
      'säl',
      '6bd39d1d2c7319572801fa1f2bac79f67b165e72ba7c2f64d51f767c7964612e'
    ),
    (
      'emoji',
      'pass\u{1F600}word\u{1F1EE}\u{1F1F9}',
      'salt\u{1F600}',
      '37f9398b50de0fefe2b4cdb93cea831d442069fb1e08197eb68ff7a22556410d'
    ),
  ]) {
    await check(
        'PBKDF2-SHA256: a password and a salt with $what',
        () async =>
            _toHex(await AES.pbkdf2(password, salt, 32, 1000, 'sha256')) ==
            key);
  }

  // Digests of "abc".
  const digests = [
    ('sha256',
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'),
    ('sha384',
        'cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed'
            '8086072ba1e7cc2358baeca134c825a7'),
    ('sha512',
        'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a'
            '2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f'),
  ];
  for (final (hash, expected) in digests) {
    await check('$hash of "abc"',
        () async => _toHex(await AES.digest(_ascii('abc'), hash)) == expected);
  }

  // Opening should cost about what sealing costs. The best of three, on
  // four megabytes.
  await check('opening four megabytes takes no more than five times sealing',
      () async {
    final key = Uint8List(32);
    final data = Uint8List(4 << 20);
    var seal = 1 << 62;
    var open = 1 << 62;
    for (var i = 0; i < 3; i++) {
      final watch = Stopwatch()..start();
      final sealed = await AES.encrypt(data, key);
      final sealTime = watch.elapsedMicroseconds;
      watch.reset();
      await AES.decrypt(sealed, key);
      final openTime = watch.elapsedMicroseconds;
      if (sealTime < seal) seal = sealTime;
      if (openTime < open) open = openTime;
    }
    lines.add('NOTE four megabytes: sealed in '
        '${(seal / 1000).toStringAsFixed(1)} ms, opened in '
        '${(open / 1000).toStringAsFixed(1)} ms');
    return open <= 5 * seal + 5000;
  });

  // The app's isolate and three more, at once: the framework's background
  // isolate and two started here.
  await check('four isolates seal and open 1,500 texts each at the same time',
      () async {
    final found = await Future.wait([
      runInBackground(() => _sealAndOpen(1, 1500)),
      Isolate.run(() => _sealAndOpen(2, 1500)),
      Isolate.run(() => _sealAndOpen(3, 1500)),
      _sealAndOpen(4, 1500),
    ]);
    final wrong = found.where((f) => f.isNotEmpty).toList();
    if (wrong.isNotEmpty) lines.add('NOTE isolates: ${wrong.join('; ')}');
    return wrong.isEmpty;
  });

  final passed = lines.where((l) => l.startsWith('PASS')).length;
  final failed = lines.where((l) => l.startsWith('FAIL')).length;
  lines.add('DONE $passed passed, $failed failed');
  return lines;
}
