// A check of the plugin's AES-GCM on files, run on the device against real
// files.
//
//   dn run --dart-define=CRYPTO_FILE_CHECK=true
//
// prints one line per check, each starting with [CryptoFileCheck].
//
// The published values are test cases 3, 9 and 15 of the GCM specification
// (McGrew and Viega): one text of 64 bytes under keys of 128, 192 and 256
// bits. The files are in a folder of their own, deleted at the end.

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dartnative/dartnative.dart' show runInBackground;
import 'package:dartnative_crypto/dartnative_crypto.dart';

const _mebibyte = 1024 * 1024;

/// What sealing adds: a nonce of 12 bytes and a tag of 16.
const _overhead = 28;

const _gcmKey =
    'feffe9928665731c6d6a8f9467308308feffe9928665731c6d6a8f9467308308';
const _gcmNonce = 'cafebabefacedbaddecaf888';
const _gcmText =
    'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a72'
    '1c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b391aafd255';

/// Key size in bits (the first bytes of [_gcmKey]), then the ciphertext and
/// the tag of [_gcmText] under [_gcmNonce].
const _gcm = [
  (
    128,
    '42831ec2217774244b7221b784d0d49ce3aa212f2c02a4e035c17e2329aca12e'
        '21d514b25466931c7d8f6a5aac84aa051ba30b396a0aac973d58e091473f5985',
    '4d5c2af327cd64a62cf35abd2ba6fab4',
  ),
  (
    192,
    '3980ca0b3c00e841eb06fac4872a2757859e1ceaa6efd984628593b40ca1e19c'
        '7d773d00c144c525ac619d18c84a3f4718e2448b2fe324d9ccda2710acade256',
    '9924a7c8587336bfb118024db8674a14',
  ),
  (
    256,
    '522dc1f099567d07f47f37a32a84427d643a8cdcbfe5c0c97598a2bd2555d1aa'
        '8cb08e48590dbb3da7b08b1056828838c5f61e6393ba7a0abcc9f662898015ad',
    'b094dac5d93471bdec1a502270e3cc6c',
  ),
];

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

/// [length] bytes that differ from one [seed] to the next.
Uint8List _bytes(int length, int seed) {
  final bytes = Uint8List(length);
  for (var i = 0; i < length; i++) {
    bytes[i] = (i * 31 + (i >> 8) * 7 + seed * 101) & 255;
  }
  return bytes;
}

Uint8List _key(int seed) => _bytes(32, 200 + seed);

Future<int> _encrypt(File from, File to, Uint8List key,
        {int offset = 0, int? length}) =>
    AES.encryptFileRange(
        from: from.path,
        offset: offset,
        length: length ?? from.lengthSync() - offset,
        key: key,
        to: to.path);

Future<int> _decrypt(File from, File to, Uint8List key,
        {int offset = 0, int? length}) =>
    AES.decryptFileRange(
        from: from.path,
        offset: offset,
        length: length ?? from.lengthSync() - offset,
        key: key,
        to: to.path);

/// Encrypts and decrypts [rounds] small files in [folder], and returns what
/// went wrong, or an empty string. Run in several isolates at once.
Future<String> _roundTrips(String folder, int seed, int rounds) async {
  final key = _key(seed);
  for (var round = 0; round < rounds; round++) {
    try {
      final text = _bytes(1 + (round * 977) % 70000, seed + round);
      final clear = File('$folder/$seed-$round.clear')..writeAsBytesSync(text);
      final sealed = File('$folder/$seed-$round.sealed');
      final opened = File('$folder/$seed-$round.opened');
      if (await _encrypt(clear, sealed, key) != text.length + _overhead) {
        return 'round $round: another length';
      }
      await _decrypt(sealed, opened, key);
      if (!_same(opened.readAsBytesSync(), text)) {
        return 'round $round: another text';
      }
    } on Object catch (e) {
      return 'round $round: $e';
    }
  }
  return '';
}

/// Starts more work than it lives to see.
Future<void> _startAndLeave((String, SendPort) arguments) async {
  final (folder, started) = arguments;
  for (var i = 0; i < 6; i++) {
    _encrypt(File('$folder/large'), File('$folder/left-$i'), _key(i)).ignore();
  }
  started.send(null);
}

/// Runs every check and returns its lines: `PASS …`, `FAIL …`, `NOTE …`,
/// and a last line with the counts.
Future<List<String>> runAesFileCheck() async {
  final folder = await Directory.systemTemp.createTemp('crypto_file_check');
  try {
    return await _run(folder.path);
  } finally {
    await folder.delete(recursive: true);
  }
}

Future<List<String>> _run(String folder) async {
  final lines = <String>[];
  Future<void> check(String what, Future<bool> Function() holds) async {
    try {
      lines.add('${await holds() ? 'PASS' : 'FAIL'} $what');
    } on Object catch (e) {
      lines.add('FAIL $what (threw $e)');
    }
  }

  var files = 0;
  File file([List<int>? bytes]) {
    final file = File('$folder/${files++}');
    if (bytes != null) file.writeAsBytesSync(bytes);
    return file;
  }

  /// What [call] throws, or null.
  Future<Object?> thrown(Future<Object?> Function() call) async {
    try {
      await call();
      return null;
    } on Object catch (e) {
      return e;
    }
  }

  final key = _key(0);
  // What AES.decrypt throws for bytes that do not open.
  final notOpened = '${await thrown(() => AES.decrypt(Uint8List(40), key))}';

  /// Whether [call] throws the same.
  Future<bool> refused(Future<Object?> Function() call) async =>
      '${await thrown(call)}' == notOpened;

  /// Whether [call] throws a [CryptoFileException] with [error].
  Future<bool> fails(
      CryptoFileError error, Future<Object?> Function() call) async {
    final e = await thrown(call);
    return e is CryptoFileException && e.error == error;
  }

  // ── Round trips ────────────────────────────────────────────────────────────
  for (final size in const [0, 1, 16, 8 * _mebibyte, 8 * _mebibyte + 1]) {
    await check('$size bytes, there and back', () async {
      final text = _bytes(size, size & 7);
      final clear = file(text);
      final sealed = file();
      final opened = file();
      return await _encrypt(clear, sealed, key) == size + _overhead &&
          sealed.lengthSync() == size + _overhead &&
          await _decrypt(sealed, opened, key) == size &&
          _same(opened.readAsBytesSync(), text) &&
          _same(clear.readAsBytesSync(), text);
    });
  }

  await check('a path with an accent and an emoji', () async {
    final text = _bytes(100, 1);
    final clear = File('$folder/perché \u{1F600}')..writeAsBytesSync(text);
    final sealed = File('$folder/città \u{1F3D9}');
    final opened = file();
    await _encrypt(clear, sealed, key);
    await _decrypt(sealed, opened, key);
    return sealed.lengthSync() == 128 && _same(opened.readAsBytesSync(), text);
  });

  // ── Several ranges into one file ───────────────────────────────────────────
  final text = _bytes(3 * _mebibyte + 12345, 3);
  final source = file(text);
  // Offset and length of four ranges, one of them empty, and a key for each.
  final ranges = [
    (0, _mebibyte),
    (_mebibyte, _mebibyte),
    (2 * _mebibyte, 0),
    (2 * _mebibyte, _mebibyte + 12345),
  ];
  const header = [1, 2, 3, 4, 5];
  final container = file(header);
  await check('four ranges after a header, each under its own key', () async {
    for (final (i, (offset, length)) in ranges.indexed) {
      final written = await _encrypt(source, container, _key(i),
          offset: offset, length: length);
      if (written != length + _overhead) return false;
    }
    return container.lengthSync() ==
            header.length + text.length + 4 * _overhead &&
        _same(container.readAsBytesSync().sublist(0, header.length), header);
  });
  await check('and back into one file', () async {
    final opened = file();
    var at = header.length;
    for (final (i, (_, length)) in ranges.indexed) {
      await _decrypt(container, opened, _key(i),
          offset: at, length: length + _overhead);
      at += length + _overhead;
    }
    return _same(opened.readAsBytesSync(), text);
  });
  await check('a range opens under its own key only', () async {
    return refused(() => _decrypt(container, file(), _key(1),
        offset: header.length, length: _mebibyte + _overhead));
  });
  await check('ranges started together land in the order they were started',
      () async {
    const piece = 100000;
    final sealed = file();
    final opened = file();
    final pieces = (text.length / piece).ceil();
    int lengthOf(int i) => i == pieces - 1 ? text.length - i * piece : piece;
    await Future.wait([
      for (var i = 0; i < pieces; i++)
        _encrypt(source, sealed, _key(i),
            offset: i * piece, length: lengthOf(i)),
    ]);
    await Future.wait([
      for (var i = 0; i < pieces; i++)
        _decrypt(sealed, opened, _key(i),
            offset: i * (piece + _overhead), length: lengthOf(i) + _overhead),
    ]);
    return _same(opened.readAsBytesSync(), text);
  });

  // ── The same as AES.encrypt and AES.decrypt ────────────────────────────────
  for (final bits in const [128, 192, 256]) {
    final own = _key(bits).sublist(0, bits ~/ 8);
    final some = _bytes(50000, bits);
    await check('AES-$bits: AES.decrypt opens what a file call sealed',
        () async {
      final sealed = file();
      await _encrypt(file(some), sealed, own);
      return _same(await AES.decrypt(sealed.readAsBytesSync(), own), some);
    });
    await check('AES-$bits: a file call opens what AES.encrypt sealed',
        () async {
      final opened = file();
      final written =
          await _decrypt(file(await AES.encrypt(some, own)), opened, own);
      return written == some.length && _same(opened.readAsBytesSync(), some);
    });
  }
  for (final (bits, cipher, tag) in _gcm) {
    await check('AES-$bits opens the published value from a file', () async {
      final opened = file();
      await _decrypt(file(_hex('$_gcmNonce$cipher$tag')), opened,
          _hex(_gcmKey).sublist(0, bits ~/ 8));
      return _same(opened.readAsBytesSync(), _hex(_gcmText));
    });
  }

  await check('two seals of one range differ', () async {
    final a = file();
    final b = file();
    await _encrypt(source, a, key, length: 1000);
    await _encrypt(source, b, key, length: 1000);
    return !_same(a.readAsBytesSync(), b.readAsBytesSync());
  });

  // ── What is refused, with the file to write as it was ──────────────────────
  final sealedText = await AES.encrypt(_bytes(100000, 9), key);
  final kept = _bytes(777, 5);

  /// Whether [holds], and [to], which holds [kept], was not touched.
  Future<bool> untouched(Future<bool> Function(File to) holds) async {
    final to = file(kept);
    return await holds(to) && _same(to.readAsBytesSync(), kept);
  }

  for (final (what, at) in const [
    ('nonce', 3),
    ('text', 50000),
    ('tag', 100027),
  ]) {
    await check('a changed byte in the $what is refused, and nothing written',
        () {
      final damaged = Uint8List.fromList(sealedText)..[at] ^= 1;
      return untouched((to) => refused(() => _decrypt(file(damaged), to, key)));
    });
  }
  await check('another key is refused, and nothing written', () {
    final other = Uint8List.fromList(key)..[31] ^= 1;
    return untouched(
        (to) => refused(() => _decrypt(file(sealedText), to, other)));
  });
  await check('a range cut short is refused, and nothing written', () {
    return untouched((to) => refused(() =>
        _decrypt(file(sealedText), to, key, length: sealedText.length - 1)));
  });
  await check('27 bytes and no bytes are refused, and nothing written', () {
    return untouched((to) async =>
        await refused(() => _decrypt(file(sealedText), to, key, length: 27)) &&
        await refused(() => _decrypt(file(sealedText), to, key, length: 0)));
  });
  await check('a refused range makes no file', () async {
    final to = file();
    return await refused(() => _decrypt(file(sealedText), to, _key(1))) &&
        !to.existsSync();
  });
  await check('a file that ends before the range, and nothing written', () {
    return untouched((to) async =>
        await fails(CryptoFileError.tooShort,
            () => _encrypt(file(kept), to, key, length: 778)) &&
        await fails(CryptoFileError.tooShort,
            () => _encrypt(file(kept), to, key, offset: 778, length: 0)) &&
        await fails(
            CryptoFileError.tooShort,
            () => _decrypt(file(sealedText), to, key,
                offset: 1, length: sealedText.length)));
  });
  await check('a missing file to read, and nothing written', () {
    return untouched((to) async =>
        await fails(CryptoFileError.cannotRead,
            () => _encrypt(file(), to, key, length: 10)) &&
        await fails(CryptoFileError.cannotRead,
            () => _decrypt(file(), to, key, length: 100)));
  });
  await check('a folder in place of a file', () async {
    return await fails(CryptoFileError.cannotRead,
            () => _encrypt(File(folder), file(), key, length: 0)) &&
        await fails(CryptoFileError.cannotWrite,
            () => _encrypt(source, File(folder), key, length: 10));
  });
  await check('a file to write in a folder that is not there', () {
    return fails(CryptoFileError.cannotWrite,
        () => _encrypt(source, File('$folder/none/a'), key, length: 10));
  });
  await check('a file onto its own end', () async {
    final both = file(kept);
    await _encrypt(both, both, key);
    final after = both.readAsBytesSync();
    return after.length == 2 * kept.length + _overhead &&
        _same(after.sublist(0, kept.length), kept) &&
        _same(await AES.decrypt(after.sublist(kept.length), key), kept);
  });

  // ── Threads and isolates ───────────────────────────────────────────────────
  final large = File('$folder/large')
    ..writeAsBytesSync(_bytes(8 * _mebibyte, 1));
  await check('the isolate runs on while a range is encrypted', () async {
    var done = false;
    var turns = 0;
    final call = _encrypt(large, file(), key).whenComplete(() => done = true);
    while (!done) {
      await Future<void>.delayed(Duration.zero);
      turns++;
    }
    await call;
    lines.add('NOTE the event loop turned $turns times meanwhile');
    return turns > 1;
  });
  await check('a background isolate with no setup', () async {
    final found = await Future.wait([
      runInBackground(() => _roundTrips(folder, 11, 3)),
      Isolate.run(() => _roundTrips(folder, 12, 3)),
    ]);
    return found.every((f) => f.isEmpty);
  });
  await check('four isolates, 100 files each, at the same time', () async {
    final found = await Future.wait([
      runInBackground(() => _roundTrips(folder, 21, 100)),
      Isolate.run(() => _roundTrips(folder, 22, 100)),
      Isolate.run(() => _roundTrips(folder, 23, 100)),
      _roundTrips(folder, 24, 100),
    ]);
    final wrong = found.where((f) => f.isNotEmpty).toList();
    if (wrong.isNotEmpty) lines.add('NOTE isolates: ${wrong.join('; ')}');
    return wrong.isEmpty;
  });
  await check('an isolate that ends in the middle of its calls', () async {
    final started = ReceivePort();
    final isolate =
        await Isolate.spawn(_startAndLeave, (folder, started.sendPort));
    await started.first;
    final ended = ReceivePort();
    isolate.addOnExitListener(ended.sendPort);
    isolate.kill(priority: Isolate.immediate);
    await ended.first;
    // This call waits behind the ones the isolate left.
    return (await _roundTrips(folder, 31, 1)).isEmpty;
  });

  // ── Time ───────────────────────────────────────────────────────────────────
  // The best of three, on 8 MiB, beside the calls that go through Dart.
  final took = <String, int>{};
  Future<void> time(String what, Future<void> Function() call) async {
    for (var i = 0; i < 3; i++) {
      final watch = Stopwatch()..start();
      await call();
      final time = watch.elapsedMicroseconds;
      if (time < (took[what] ?? 1 << 62)) took[what] = time;
    }
  }

  await check('8 MiB, timed', () async {
    final sealed = file();
    await _encrypt(large, sealed, key);
    await time('encryptFileRange', () => _encrypt(large, file(), key));
    await time('decryptFileRange', () => _decrypt(sealed, file(), key));
    await time('read, AES.encrypt and write', () async {
      file(await AES.encrypt(await large.readAsBytes(), key));
    });
    await time('read, AES.decrypt and write', () async {
      file(await AES.decrypt(await sealed.readAsBytes(), key));
    });
    lines.add('NOTE 8 MiB: ${[
      for (final MapEntry(key: what, value: time) in took.entries)
        '$what ${(time / 1000).toStringAsFixed(1)} ms',
    ].join(', ')}');
    return true;
  });

  final passed = lines.where((l) => l.startsWith('PASS')).length;
  final failed = lines.where((l) => l.startsWith('FAIL')).length;
  lines.add('DONE $passed passed, $failed failed');
  return lines;
}
