part of 'upload_check.dart';

// The upload check's cases for a body that is a file, or a part of one:
// `putFile` and `FileRequest`.

/// Writes a file of [length] bytes, a piece at a time.
Future<File> _file(Directory folder, String name, int length) async {
  final file = File('${folder.path}/$name');
  final out = await file.open(mode: FileMode.write);
  final piece = _bytes(1024 * 1024 + 7);
  for (var left = length; left > 0; left -= piece.length) {
    await out.writeFrom(piece, 0, left < piece.length ? left : piece.length);
  }
  await out.close();
  return file;
}

/// The [_Seen.sum] of a part of [file], read here to compare with what the
/// server got.
int _sumOf(File file, [int offset = 0, int? length]) {
  final bytes = file.readAsBytesSync();
  final part = Uint8List.sublistView(
      bytes, offset, length == null ? bytes.length : offset + length);
  return _Seen('', '')._add(part).sum;
}

/// How many times this process has the file called [name] open. Android
/// lists its open files in /proc; iOS gives a descriptor's path.
int _timesOpen(String name) {
  var count = 0;
  if (Platform.isAndroid) {
    for (final entry in Directory('/proc/self/fd').listSync(followLinks: false)) {
      try {
        if (Link(entry.path).targetSync().endsWith('/$name')) count++;
      } on FileSystemException {
        // Closed since it was listed.
      }
    }
    return count;
  }
  final process = DynamicLibrary.process();
  final path = process.lookupFunction<Pointer<Uint8> Function(Size),
      Pointer<Uint8> Function(int)>('malloc')(1024);
  final fcntl = process.lookupFunction<
      Int32 Function(Int32, Int32, VarArgs<(Pointer<Uint8>,)>),
      int Function(int, int, Pointer<Uint8>)>('fcntl');
  for (var fd = 0; fd < 1024; fd++) {
    if (fcntl(fd, 50 /* F_GETPATH */, path) != 0) continue;
    var end = 0;
    while (path[end] != 0) {
      end++;
    }
    if (utf8.decode(path.asTypedList(end), allowMalformed: true).endsWith('/$name')) count++;
  }
  process.lookupFunction<Void Function(Pointer<Uint8>),
      void Function(Pointer<Uint8>)>('free')(path);
  return count;
}

/// Whether the file called [name] is closed, now or within two seconds.
Future<bool> _closes(String name) async {
  for (var i = 0; i < 40; i++) {
    if (_timesOpen(name) == 0) return true;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  return false;
}

/// What [request] failed with, or null when it did not fail.
Future<Object?> _failureOf(Future<Object?> request) async {
  try {
    await request;
    return null;
  } on Object catch (e) {
    return e;
  }
}

/// Whether [error] is a [RequestFileException] for [problem] that does not
/// name the file.
bool _isAbout(Object? error, RequestFileProblem problem, String path) =>
    error is RequestFileException &&
    error.problem == problem &&
    !'$error'.contains(path) &&
    !'$error'.contains(path.split('/').last);

/// How much more memory the process holds, at most, while [work] runs.
Future<int> _memoryFor(Future<void> Function() work) async {
  final before = ProcessInfo.currentRss;
  var most = before;
  final watch = Timer.periodic(const Duration(milliseconds: 20), (_) {
    final now = ProcessInfo.currentRss;
    if (now > most) most = now;
  });
  try {
    await work();
  } finally {
    watch.cancel();
  }
  return most - before;
}

Future<void> _checkFiles(
    List<String> lines,
    Future<void> Function(String what, Future<bool> Function() holds) check,
    _Server server,
    _SlowServer slow,
    NativeHttpClient client) async {
  const kb = 1024;
  const mb = 1024 * 1024;
  final folder = await Directory.systemTemp.createTemp('upload_check');
  server.sums = true;
  try {
    // ── The bytes that arrive ──────────────────────────────────────────────
    // A name with an accent and an emoji: it must reach the platform whole.
    final file = await _file(folder, 'perché 🎬.bin', 3 * mb + 123);
    final size = file.lengthSync();

    /// Sends a part of [file] and tells whether it arrived byte for byte,
    /// with its exact length announced.
    Future<bool> arrives(Future<http.Response> Function() put, int offset, int length) async {
      server.requests.clear();
      final response = await put();
      final seen = server.requests.single;
      return response.statusCode == 200 &&
          jsonDecode(response.body)['read'] == length &&
          seen.method == 'PUT' &&
          seen.length == length &&
          seen.announced == length &&
          !seen.chunked &&
          seen.sum == _sumOf(file, offset, length);
    }

    await check('putFile: the whole file arrives, its length announced', () =>
        arrives(() => client.putFile(server.url('/file'), file.path), 0, size));
    await check('a part of the file arrives, its length announced', () =>
        arrives(
            () => client.putFile(server.url('/part'), file.path,
                offset: 1234567, length: 654321),
            1234567,
            654321));
    await check('a part up to the end of the file arrives', () =>
        arrives(() => client.putFile(server.url('/rest'), file.path, offset: 2 * mb + 1),
            2 * mb + 1, size - 2 * mb - 1));
    await check('the file is closed afterwards', () => _closes('perché 🎬.bin'));

    await check('two uploads at once from one file: each part arrives',
        () async {
      final half = size ~/ 2;
      server.requests.clear();
      await Future.wait([
        client.putFile(server.url('/first'), file.path, length: half),
        client.putFile(server.url('/second'), file.path, offset: half),
      ]);
      final sums = {for (final r in server.requests) r.path: (r.length, r.sum)};
      return sums['/first'] == (half, _sumOf(file, 0, half)) &&
          sums['/second'] == (size - half, _sumOf(file, half));
    });

    await check('send with a FileRequest: its headers go, and the answer streams',
        () async {
      server.requests.clear();
      final request = FileRequest('POST', server.url('/send'), file.path, length: 500 * kb)
        ..headers['content-type'] = 'video/mp4';
      final response = await client.send(request);
      final answer = await response.stream.bytesToString();
      final seen = server.requests.single;
      return jsonDecode(answer)['read'] == 500 * kb &&
          seen.method == 'POST' &&
          seen.type == 'video/mp4' &&
          seen.sum == _sumOf(file, 0, 500 * kb);
    });

    await check('an empty file, and an empty part: sent with the length 0',
        () async {
      final empty = await _file(folder, 'empty.bin', 0);
      var calls = 0;
      server.requests.clear();
      final answers = [
        await client.putFile(server.url('/empty'), empty.path,
            onUploadProgress: (s, t) => calls++),
        await client.putFile(server.url('/none'), file.path, offset: 10, length: 0),
        await client.putFile(server.url('/end'), file.path, offset: size),
      ];
      return answers.every((a) => a.statusCode == 200) &&
          server.requests.length == 3 &&
          server.requests.every((r) => r.length == 0 && r.announced == 0 && !r.chunked) &&
          calls == 0;
    });

    // ── The progress ───────────────────────────────────────────────────────
    await check('the progress grows, and ends at the size of the part',
        () async {
      final _Calls calls = [];
      final big = await _file(folder, 'progress.bin', 9 * mb);
      final response = await client.putFile(slow.url('/progress'), big.path,
          offset: mb, length: 8 * mb, onUploadProgress: (s, t) => calls.add((s, t)));
      lines.add('NOTE 8 MB of a file to a server that reads 4 MB a second: ${calls.length} calls');
      return response.statusCode == 200 &&
          calls.length >= 3 &&
          calls.length <= 260 &&
          calls.every((c) => c.$2 == 8 * mb && c.$1 > 0 && c.$1 <= c.$2) &&
          _neverBack(calls) &&
          calls.last == (8 * mb, 8 * mb);
    });

    await check('after a 307 the part goes out again, and is counted again from the start',
        () async {
      final big = await _file(folder, 'again.bin', 13 * mb);
      const length = 12 * mb;
      final _Calls calls = [];
      server.requests.clear();
      server.readRate = 6 * mb;
      final http.Response response;
      try {
        response = await client.putFile(server.url('/redirect'), big.path,
            offset: 777, length: length, onUploadProgress: (s, t) => calls.add((s, t)));
      } finally {
        server.readRate = 0;
      }
      final sum = _sumOf(big, 777, length);
      lines.add('NOTE 12 MB of a file through a 307: ${calls.length} calls; the server saw '
          '${server.requests.map((r) => '${r.method} ${r.path} ${r.length}').join(', ')}');
      return response.statusCode == 200 &&
          server.requests.length == 2 &&
          server.requests.every((r) =>
              r.method == 'PUT' &&
              r.length == length &&
              r.announced == length &&
              !r.chunked &&
              r.sum == sum) &&
          calls.where((c) => c.$1 == c.$2).length == 2 &&
          calls.every((c) => c.$2 == length && c.$1 <= length) &&
          calls.last == (length, length);
    });

    // ── Cancelling ─────────────────────────────────────────────────────────
    await check('a cancel in the middle: it fails as aborted, and tells no more',
        () async {
      final big = await _file(folder, 'cancelled.bin', 16 * mb);
      final abort = Completer<void>();
      var calls = 0;
      var afterAbort = 0;
      var last = 0;
      var openMeanwhile = 0;
      final failure = await _failureOf(client.putFile(slow.url('/cancelled'), big.path,
          abortTrigger: abort.future, onUploadProgress: (sent, total) {
        calls++;
        last = sent;
        if (abort.isCompleted) {
          afterAbort++;
        } else if (calls == 1) {
          openMeanwhile = _timesOpen('cancelled.bin');
          Timer(const Duration(milliseconds: 200), abort.complete);
        }
      }));
      await Future<void>.delayed(const Duration(seconds: 1));
      lines.add('NOTE the cancel came after $calls call(s), with ${last ~/ kb} KB sent');
      return failure is http.RequestAbortedException &&
          openMeanwhile == 1 &&
          afterAbort == 0 &&
          last < 16 * mb;
    });
    await check('and the file is closed', () => _closes('cancelled.bin'));

    // ── A file that cannot be sent ─────────────────────────────────────────
    await check('a missing file, and a folder: an error of their own, with no path in it',
        () async {
      final missing = '${folder.path}/missing.bin';
      server.requests.clear();
      return _isAbout(await _failureOf(client.putFile(server.url('/missing'), missing)),
              RequestFileProblem.unreadable, missing) &&
          _isAbout(await _failureOf(client.send(FileRequest('PUT', server.url('/missing'), missing))),
              RequestFileProblem.unreadable, missing) &&
          _isAbout(await _failureOf(client.putFile(server.url('/folder'), folder.path)),
              RequestFileProblem.unreadable, folder.path) &&
          server.requests.isEmpty;
    });

    await check('a part past the end of the file: an error of its own', () async {
      server.requests.clear();
      Future<bool> refused(int offset, int? length) async => _isAbout(
          await _failureOf(client.putFile(server.url('/past'), file.path,
              offset: offset, length: length)),
          RequestFileProblem.outOfRange,
          file.path);
      return await refused(size + 1, null) &&
          await refused(size + 1, 0) &&
          await refused(size - 10, 11) &&
          await refused(0, size + 1) &&
          server.requests.isEmpty &&
          await _closes('perché 🎬.bin');
    });

    await check('a file that gets shorter while it is sent: an error of its own',
        () async {
      final big = await _file(folder, 'shorter.bin', 16 * mb);
      var cut = false;
      final failure = await _failureOf(client.putFile(slow.url('/shorter'), big.path,
          onUploadProgress: (sent, total) {
        if (cut) return;
        cut = true;
        big.openSync(mode: FileMode.append)
          ..truncateSync(mb)
          ..closeSync();
      }));
      return cut &&
          _isAbout(failure, RequestFileProblem.shortened, big.path) &&
          await _closes('shorter.bin');
    });

    await check('a server that cannot be reached is no error of the file',
        () async {
      final unused = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final url = Uri.parse('http://127.0.0.1:${unused.port}/');
      await unused.close();
      final failure = await _failureOf(client.putFile(url, file.path));
      return failure is http.ClientException &&
          failure is! RequestFileException &&
          await _closes('perché 🎬.bin');
    });

    // ── The memory ─────────────────────────────────────────────────────────
    // A server that takes 32 KB at a time, so that what it holds is small.
    final steady = _SlowServer(48 * mb);
    await steady.start();
    try {
      await check('a file of 64 MB is not held in memory', () async {
        final big = await _file(folder, 'big.bin', 64 * mb);
        http.Response? response;
        final held = await _memoryFor(() async =>
            response = await client.putFile(steady.url('/big'), big.path,
                onUploadProgress: (s, t) {}));
        // The same file read into Dart and passed on, to show that the
        // measure sees a body held in memory. It comes second: memory the
        // process once had may stay with it.
        final read = await _memoryFor(() async =>
            client.put(steady.url('/read'), body: await big.readAsBytes()));
        lines.add('NOTE 64 MB: ${held ~/ mb} MB more memory while the file is sent, '
            '${read ~/ mb} MB more when it is read into Dart first');
        return response?.statusCode == 200 &&
            jsonDecode(response!.body)['read'] == 64 * mb &&
            // Held whole, it would take 64 MB at least.
            held < 48 * mb;
      });
    } finally {
      await steady.stop();
    }
  } finally {
    server.sums = false;
    await folder.delete(recursive: true);
  }
}
