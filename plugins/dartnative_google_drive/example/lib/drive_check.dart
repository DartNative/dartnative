/// A check of every call of dartnative_google_drive against the real Google
/// Drive, through the transport of the GoogleDrive it is given: the
/// example app runs it on a phone over dartnative_http, and the plugin's
/// `tool/drive_check.dart` runs this same file on a computer over dart:io.
/// It imports nothing but Dart and the plugin, so that it runs in both.
///
/// It works in a folder of its own, `dn_drive_check/run_<time>`, deletes it
/// at the end, and deletes `dn_drive_check` too when nothing else is left in
/// it. Each case is said as `PASS` or `FAIL`, with `NOTE` lines for what
/// depends on Google rather than on the plugin, then a summary:
///
/// ```text
/// DONE  41 passed, 0 failed
/// ```
///
/// No line holds a token or an email address.
///
/// Beyond each call working once, it proves that a large file of random
/// bytes goes up and comes back the same, with progress; that a token
/// Drive refuses is replaced once and the call goes on; with
/// `expireMidTransfer`, that a token Drive refuses in the middle of a long
/// upload or download is replaced and the transfer goes on from where it
/// was, not from the start; and that a transfer stopped on the way leaves
/// nothing that breaks the next call. [GoogleDriveCheck.longUpload] is for
/// a real hot restart.
///
/// The plugin never makes a second folder of one name, but other code can.
/// So the check makes one behind the plugin's back, inside its own folder,
/// with a file named as one of the plugin's in it: a few requests of its
/// own, through the same transport and with the same token. It then proves
/// that the listing of every copy has that file and the plain listing does
/// not, that a download and a delete by id reach it, and that the uploads
/// by id put a file into that folder and replace it, keeping its id. With
/// folderIn it walks from the root's id down to its own folder, makes a
/// folder there once, and finds the first of the two folders named alike.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dartnative_google_drive/dartnative_google_drive.dart';

class GoogleDriveCheck {
  /// Checks [drive], saying each line through [say] and, when [report] is
  /// given, writing it there too. [local] is a folder the check may fill
  /// and empty.
  GoogleDriveCheck(
    this.drive,
    this._say, {
    required this.local,
    this.report,
    this.largeFileMegabytes = 20,
    this.expireMidTransfer = false,
  });

  final GoogleDrive drive;
  final void Function(String line) _say;
  final Directory local;
  final File? report;
  final int largeFileMegabytes;

  /// Whether to hand out, once, a token Drive refuses in the middle of a
  /// long upload and of a long download.
  final bool expireMidTransfer;

  int passed = 0;
  int failed = 0;

  static const _top = 'dn_drive_check';

  /// The folder of this run.
  late final String _folder =
      '$_top/run_${DateTime.now().millisecondsSinceEpoch}';

  void say(String line) {
    report?.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
    _say(line);
  }

  void note(String line) => say('NOTE  $line');

  Future<void> check(
    String name,
    Future<void> Function() body, {
    Duration within = const Duration(minutes: 15),
  }) async {
    try {
      await body().timeout(within);
      passed++;
      say('PASS  $name');
    } catch (e) {
      failed++;
      say('FAIL  $name\n      ${_describe(e)}');
    }
  }

  /// An error in words that hold no token and no address: the plugin's own
  /// exceptions and the check's say what happened; others only their type.
  static String _describe(Object e) => switch (e) {
    GoogleDriveException() || StateError() || TimeoutException() => '$e',
    _ => '${e.runtimeType}',
  };

  void expect(bool condition, String otherwise) {
    if (!condition) throw StateError(otherwise);
  }

  Future<void> expectCode(String code, Future<void> Function() call) async {
    try {
      await call();
    } on GoogleDriveException catch (e) {
      expect(e.code == code, 'the code is ${e.code} (${e.details})');
      return;
    }
    throw StateError('no GoogleDriveException $code');
  }

  File _localFile(String name, int bytes, String fill) {
    final file = File('${local.path}/$name');
    file.writeAsStringSync(fill * bytes);
    return file;
  }

  /// A file of [megabytes] of random bytes, written a megabyte at a time.
  File _randomFile(String name, int megabytes, int seed) {
    final file = File('${local.path}/$name');
    final random = Random(seed);
    final sink = file.openSync(mode: FileMode.write);
    final piece = Uint8List(1024 * 1024);
    for (var m = 0; m < megabytes; m++) {
      for (var i = 0; i < piece.length; i++) {
        piece[i] = random.nextInt(256);
      }
      sink.writeFromSync(piece);
    }
    sink.closeSync();
    return file;
  }

  /// Whether two local files hold the same bytes, read a megabyte at a time.
  bool _same(File a, File b) {
    if (a.lengthSync() != b.lengthSync()) return false;
    final ra = a.openSync();
    final rb = b.openSync();
    try {
      while (true) {
        final pa = ra.readSync(1024 * 1024);
        final pb = rb.readSync(1024 * 1024);
        if (pa.isEmpty) return pb.isEmpty;
        if (pa.length != pb.length) return false;
        for (var i = 0; i < pa.length; i++) {
          if (pa[i] != pb[i]) return false;
        }
      }
    } finally {
      ra.closeSync();
      rb.closeSync();
    }
  }

  Future<List<GoogleDriveFile>> _listed() =>
      drive.gatherFilesFromFolder(folderPath: _folder);

  Future<GoogleDriveFile?> _find(String path) async {
    for (final file in await _listed()) {
      if (file.relativePath == path) return file;
    }
    return null;
  }

  /// Another GoogleDrive on the same root and transport, with the check's
  /// own hold on the token and on what goes through.
  (GoogleDrive, _SpoilingTokens, _Watch) _sibling({int chunk = 1024 * 1024}) {
    final tokens = _SpoilingTokens(drive.accessToken);
    final watch = _Watch(drive.transport);
    return (
      GoogleDrive(
        root: drive.root,
        accessToken: tokens.call,
        transport: watch,
        uploadChunkSize: chunk,
      ),
      tokens,
      watch,
    );
  }

  /// One request to Drive behind the plugin's back, through the plugin's
  /// own transport and with the token the app gives it: its status and its
  /// JSON. When Drive refuses the token, a fresh one is asked for once.
  Future<(int, Map<String, Object?>)> _raw(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    List<int>? body,
  }) async {
    for (var refresh = false; ; refresh = true) {
      final token = await drive.accessToken(refresh: refresh);
      if (token == null || token.isEmpty) throw StateError('no access token');
      final response = await drive.transport.send(
        GoogleDriveRequest(
          method,
          Uri.https('www.googleapis.com', path, query.isEmpty ? null : query),
          headers: {...headers, 'authorization': 'Bearer $token'},
          body: body == null ? null : Uint8List.fromList(body),
        ),
      );
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response.body) {
        bytes.add(chunk);
      }
      if (response.statusCode == 401 && !refresh) continue;
      Object? json;
      try {
        json = jsonDecode(utf8.decode(bytes.takeBytes()));
      } on FormatException {
        json = null;
      }
      return (
        response.statusCode,
        json is Map<String, Object?> ? json : const <String, Object?>{},
      );
    }
  }

  /// [_raw] for a request that must succeed; [what] names it in a failure.
  Future<Map<String, Object?>> _rawOk(
    String what,
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    List<int>? body,
  }) async {
    final (status, json) = await _raw(
      method,
      path,
      query: query,
      headers: headers,
      body: body,
    );
    expect(status >= 200 && status < 300, 'Drive answered $status to $what');
    return json;
  }

  /// The one folder a file or a folder is in, as Drive described it.
  String _onlyParent(Map<String, Object?> json) {
    final parents = json['parents'];
    if (parents is List && parents.length == 1 && parents.single is String) {
      return parents.single as String;
    }
    throw StateError('Drive gave no single parent');
  }

  static String _figures(List<double> figures) {
    String f(double v) => v.toStringAsFixed(1);
    if (figures.length <= 8) return figures.map(f).join(', ');
    return '${figures.take(4).map(f).join(', ')}, ... '
        '${figures.skip(figures.length - 3).map(f).join(', ')} '
        '(${figures.length} figures)';
  }

  /// Runs every check; true when none failed.
  Future<bool> run() async {
    report?.writeAsStringSync('');
    say('dartnative_google_drive check, root ${drive.root.name}');
    if (local.existsSync()) local.deleteSync(recursive: true);
    local.createSync(recursive: true);

    // ── What needs no sign-in ───────────────────────────────────────────

    await check('paths that cannot be right are refused before Google is '
        'asked', () async {
      for (final path in ['', 'a//b', 'a/', '/a', '.', 'a/..']) {
        await expectCode(
          GoogleDriveExceptionCode.invalidArgument,
          () => drive.delete(relativePath: path),
        );
      }
    });

    await check('a token function that gives no token: E_CTR, and nothing '
        'is sent', () async {
      final watch = _Watch(drive.transport);
      final nobody = GoogleDrive(
        root: drive.root,
        accessToken: ({required bool refresh}) async => null,
        transport: watch,
      );
      await expectCode(
        GoogleDriveExceptionCode.signInOrPermission,
        () => nobody.gather(),
      );
      expect(watch.requests == 0, '${watch.requests} request(s) went out');
    });

    // ── Is there a signed-in user with access? ──────────────────────────

    try {
      final there = await drive.gatherFilesFromFolder(folderPath: _top);
      say('Drive answers: ${there.length} file(s) under $_top');
    } on GoogleDriveException catch (e) {
      say(
        'Sign-in or setup needed (${e.code}, ${e.reason ?? e.message}): '
        'the checks that need Drive were not run.',
      );
      return _summary();
    } catch (e) {
      say(
        'Sign-in or setup needed (${_describe(e)}): the checks that need '
        'Drive were not run.',
      );
      return _summary();
    }

    // ── Small files ─────────────────────────────────────────────────────

    // A space, an accent and a quote: a listing must give the name back as
    // it was given.
    final firstPath = "$_folder/first file é's.txt";
    final first = _localFile('first.txt', 2000, 'a');
    final second = _localFile('second.txt', 3000, 'b');
    String? firstId;

    await check('upload with progress: the figures end with 100', () async {
      final figures = <double>[];
      final file = await drive.upload(
        filePath: first.path,
        destinationRelativePath: firstPath,
        onProgress: (progress) => progress.listen(figures.add),
      );
      await Future<void>.delayed(Duration.zero);
      say('      progress figures: ${_figures(figures)}');
      expect(figures.isNotEmpty && figures.last == 100, 'no 100 at the end');
      expect(file.sizeInBytes == 2000, 'its size is ${file.sizeInBytes}');
      expect(file.relativePath == firstPath, 'another path');
      firstId = file.id;
    });

    await check('a folder listing has it, under the name it was given, with '
        'its size and dates', () async {
      final file = await _find(firstPath);
      expect(file != null, 'not listed (${(await _listed()).length} listed)');
      expect(file!.sizeInBytes == 2000, 'its size is ${file.sizeInBytes}');
      expect(file.id == firstId, 'another id');
      final age = DateTime.now().difference(file.creationDate).abs();
      expect(age < const Duration(hours: 1), 'made $age ago');
      expect(
        !file.contentChangeDate.isBefore(file.creationDate),
        'changed before it was made',
      );
    });

    await check('the listing of the whole root has it too', () async {
      final all = await drive.gather();
      expect(all.any((f) => f.relativePath == firstPath), 'not listed');
    });

    await check('upload over it gives it the new content and keeps its '
        'id', () async {
      final file = await drive.upload(
        filePath: second.path,
        destinationRelativePath: firstPath,
      );
      expect(file.id == firstId, 'another id: a second file was made');
      expect(file.sizeInBytes == 3000, 'its size is ${file.sizeInBytes}');
      final listed = (await _listed()).where(
        (f) => f.relativePath == firstPath,
      );
      expect(listed.length == 1, '${listed.length} listed under its path');
      expect(listed.single.sizeInBytes == 3000, 'the listing has another size');
    });

    await check('an upload whose local file is missing: E_NAT, and the file '
        'in Drive stays', () async {
      await expectCode(
        GoogleDriveExceptionCode.otherError,
        () => drive.upload(
          filePath: '${local.path}/not_there.txt',
          destinationRelativePath: firstPath,
        ),
      );
      expect((await _find(firstPath))?.sizeInBytes == 3000, 'it changed');
    });

    await check('download with progress: the local file is the one uploaded '
        'last', () async {
      final target = File('${local.path}/down_1.txt');
      final figures = <double>[];
      await drive.download(
        relativePath: firstPath,
        destinationFilePath: target.path,
        onProgress: (progress) => progress.listen(figures.add),
      );
      await Future<void>.delayed(Duration.zero);
      say('      progress figures: ${_figures(figures)}');
      expect(figures.isNotEmpty && figures.last == 100, 'no 100 at the end');
      expect(target.readAsStringSync() == 'b' * 3000, 'another content');
    });

    await check('download without progress replaces a local file that is '
        'there', () async {
      final target = File('${local.path}/down_2.txt')..writeAsStringSync('old');
      await drive.download(
        relativePath: firstPath,
        destinationFilePath: target.path,
      );
      expect(target.readAsStringSync() == 'b' * 3000, 'another content');
    });

    await check('a download of a file that is not there: E_FNF', () async {
      await expectCode(
        GoogleDriveExceptionCode.fileNotFound,
        () => drive.download(
          relativePath: '$_folder/not_there.txt',
          destinationFilePath: '${local.path}/down_3.txt',
        ),
      );
      expect(!File('${local.path}/down_3.txt').existsSync(), 'a file was made');
    });

    // ── A large file ────────────────────────────────────────────────────

    final big = _randomFile('big.bin', largeFileMegabytes, 1);
    final bigPath = '$_folder/large/big.bin';
    final bigSize = big.lengthSync();

    await check('a large file ($largeFileMegabytes MB of random bytes) goes '
        'up, with progress', () async {
      final figures = <double>[];
      final watch = Stopwatch()..start();
      final file = await drive.upload(
        filePath: big.path,
        destinationRelativePath: bigPath,
        onProgress: (progress) => progress.listen(figures.add),
      );
      await Future<void>.delayed(Duration.zero);
      say(
        '      ${watch.elapsed.inMilliseconds} ms; progress figures: '
        '${_figures(figures)}',
      );
      expect(file.sizeInBytes == bigSize, 'its size is ${file.sizeInBytes}');
      expect(figures.length > 10, 'only ${figures.length} figures');
      expect(figures.last == 100, 'no 100 at the end');
    });

    await check('and comes back the same, with progress', () async {
      final target = File('${local.path}/big_back.bin');
      final figures = <double>[];
      final watch = Stopwatch()..start();
      await drive.download(
        relativePath: bigPath,
        destinationFilePath: target.path,
        onProgress: (progress) => progress.listen(figures.add),
      );
      await Future<void>.delayed(Duration.zero);
      say(
        '      ${watch.elapsed.inMilliseconds} ms; progress figures: '
        '${_figures(figures)}',
      );
      expect(_same(big, target), 'the bytes differ');
      expect(figures.length > 10, 'only ${figures.length} figures');
    });

    // ── Tokens ──────────────────────────────────────────────────────────

    await check('a token Drive refuses at the start of a call: one fresh '
        'token, and the call goes on', () async {
      final (sibling, tokens, watch) = _sibling();
      tokens.armed = true;
      final files = await sibling.gatherFilesFromFolder(folderPath: _folder);
      expect(files.isNotEmpty, 'nothing listed');
      expect(
        tokens.spoiled == 1,
        'the changed token went out ${tokens.spoiled} time(s)',
      );
      expect(watch.refusals == 1, 'Drive refused ${watch.refusals} time(s)');
      expect(tokens.refreshes == 1, '${tokens.refreshes} fresh token(s)');
    });

    if (expireMidTransfer) {
      await _expireDuringUpload(big, bigSize);
      await _expireDuringDownload(big, bigPath, bigSize);
    } else {
      note(
        'a token refused in the middle of a transfer was not tried: run '
        'with GOOGLE_DRIVE_CHECK_EXPIRE=true',
      );
    }

    // ── A transfer stopped on the way ───────────────────────────────────

    await check('an upload stopped on the way leaves the file that was '
        'there, and the next upload works', () async {
      final (sibling, _, watch) = _sibling(chunk: 256 * 1024);
      watch.before = (request) {
        if (watch.chunkPuts == 2) {
          throw StateError('the check stopped this upload on purpose');
        }
      };
      final stopped = _localFile('stopped.txt', 900 * 1024, 'c');
      try {
        await sibling.upload(
          filePath: stopped.path,
          destinationRelativePath: firstPath,
        );
        throw StateError('the upload was not stopped');
      } on StateError catch (e) {
        if (!'$e'.contains('on purpose')) rethrow;
      }
      expect((await _find(firstPath))?.sizeInBytes == 3000, 'the file changed');
      watch.before = null;
      final file = await sibling.upload(
        filePath: stopped.path,
        destinationRelativePath: firstPath,
      );
      expect(file.sizeInBytes == 900 * 1024, 'its size is ${file.sizeInBytes}');
      expect(file.id == firstId, 'another id');
      // Back as it was, for the checks that follow.
      await drive.upload(
        filePath: second.path,
        destinationRelativePath: firstPath,
      );
    });

    await check('a download stopped on the way leaves the local file as it '
        'was, and no other file', () async {
      final (sibling, _, watch) = _sibling();
      watch.stopMediaAfter = bigSize ~/ 2;
      final folder = Directory('${local.path}/stopped')..createSync();
      final target = File('${folder.path}/big.bin')..writeAsStringSync('old');
      try {
        await sibling.download(
          relativePath: bigPath,
          destinationFilePath: target.path,
        );
        throw StateError('the download was not stopped');
      } on StateError catch (e) {
        if (!'$e'.contains('on purpose')) rethrow;
      }
      expect(target.readAsStringSync() == 'old', 'the local file changed');
      final names = folder.listSync().map((e) => e.uri.pathSegments.last);
      expect(names.length == 1, 'files left: ${names.length}');
      await sibling.download(
        relativePath: bigPath,
        destinationFilePath: target.path,
      );
      expect(_same(big, target), 'the bytes differ');
    });

    // ── Move, rename, delete ────────────────────────────────────────────

    final secondPath = '$_folder/second.txt';
    try {
      await drive.upload(
        filePath: first.path,
        destinationRelativePath: secondPath,
      );
    } catch (e) {
      note('the file for the move checks did not go up: ${_describe(e)}');
    }

    final movedPath = '$_folder/moved/deeper/second.txt';
    await check('move: the file is listed at its new place, in new folders, '
        'with its id', () async {
      final before = (await _find(secondPath))?.id;
      await drive.move(fromRelativePath: secondPath, toRelativePath: movedPath);
      final moved = await _find(movedPath);
      expect(moved != null, 'not listed at its new place');
      expect(await _find(secondPath) == null, 'still listed at its old place');
      expect(moved!.id == before, 'another id');
    });

    final renamedPath = '$_folder/moved/deeper/third.txt';
    await check('rename: the file is listed under its new name', () async {
      await drive.rename(relativePath: movedPath, newName: 'third.txt');
      expect(await _find(renamedPath) != null, 'not listed under its new name');
      expect(await _find(movedPath) == null, 'still listed under its old name');
    });

    await check('a folder moves with its files', () async {
      await drive.move(
        fromRelativePath: '$_folder/moved',
        toRelativePath: '$_folder/carried',
      );
      expect(
        await _find('$_folder/carried/deeper/third.txt') != null,
        'the file is not under the moved folder',
      );
      await drive.move(
        fromRelativePath: '$_folder/carried',
        toRelativePath: '$_folder/moved',
      );
    });

    await check('a move of a file that is not there: E_FNF', () async {
      await expectCode(
        GoogleDriveExceptionCode.fileNotFound,
        () => drive.move(
          fromRelativePath: '$_folder/not_there.txt',
          toRelativePath: '$_folder/nowhere.txt',
        ),
      );
    });

    await check('a move onto a file that is there: E_NAT, and both '
        'stay', () async {
      await expectCode(
        GoogleDriveExceptionCode.otherError,
        () => drive.move(
          fromRelativePath: renamedPath,
          toRelativePath: firstPath,
        ),
      );
      expect(await _find(renamedPath) != null, 'the file moved');
      expect(
        (await _find(firstPath))?.sizeInBytes == 3000,
        'the other changed',
      );
    });

    await check('delete: the file is no longer listed', () async {
      await drive.delete(relativePath: renamedPath);
      expect(await _find(renamedPath) == null, 'still listed');
    });

    await check('deleting it a second time completes normally', () async {
      await drive.delete(relativePath: renamedPath);
    });

    await check('several calls at once each get their own answer', () async {
      final paths = [for (var i = 0; i < 5; i++) '$_folder/many/f_$i.txt'];
      await Future.wait([
        for (final path in paths)
          drive.upload(filePath: first.path, destinationRelativePath: path),
      ]);
      final lists = await Future.wait([
        _listed(),
        drive.gather(),
        drive.gatherFilesFromFolder(folderPath: '$_folder/many'),
      ]);
      final names = lists[2].map((f) => f.relativePath).toSet();
      expect(paths.every(names.contains), 'not every file is listed');
      // Two folders `many` would leave some files out of its listing.
      expect(lists[2].length == 5, '${lists[2].length} listed');
    });

    // ── Copies of one name ──────────────────────────────────────────────

    final copiesPath = '$_folder/copies';
    final keptPath = '$copiesPath/kept.txt';
    final kept = _localFile('kept.txt', 1000, 'k');
    // The plugin's file, the second folder `copies`, and the file in it;
    // the run's folder and the first `copies`, as Drive gives their ids.
    String? keptId;
    String? secondFolderId;
    String? hiddenId;
    String? runFolderId;
    String? firstFolderId;
    String madeBehind(String? id) =>
        id ?? (throw StateError('the second folder was not made'));

    await check(
      "a second folder of one name, with a file named as the plugin's in "
      "it, made behind the plugin's back",
      () async {
        final file = await drive.upload(
          filePath: kept.path,
          destinationRelativePath: keptPath,
        );
        keptId = file.id;
        final firstFolder = _onlyParent(
          await _rawOk(
            "the file's folder",
            'GET',
            '/drive/v3/files/${file.id}',
            query: {'fields': 'parents'},
          ),
        );
        final runFolder = _onlyParent(
          await _rawOk(
            "the folder's own folder",
            'GET',
            '/drive/v3/files/$firstFolder',
            query: {'fields': 'parents'},
          ),
        );
        firstFolderId = firstFolder;
        runFolderId = runFolder;
        final folder = await _rawOk(
          'the making of the second folder',
          'POST',
          '/drive/v3/files',
          query: {'fields': 'id,parents'},
          headers: {'content-type': 'application/json; charset=UTF-8'},
          body: utf8.encode(
            jsonEncode({
              'name': 'copies',
              'mimeType': 'application/vnd.google-apps.folder',
              'parents': [runFolder],
            }),
          ),
        );
        final second = folder['id'];
        if (second is! String) throw StateError('Drive gave the folder no id');
        secondFolderId = second;
        expect(second != firstFolder, 'Drive gave the first folder back');
        expect(_onlyParent(folder) == runFolder, 'the folder is elsewhere');
        // A multipart upload: the description, then the content.
        const boundary = 'dn_drive_check_part';
        final description = jsonEncode({
          'name': 'kept.txt',
          'parents': [second],
        });
        final upload = await _rawOk(
          'the upload into the second folder',
          'POST',
          '/upload/drive/v3/files',
          query: {'uploadType': 'multipart', 'fields': 'id,parents,size'},
          headers: {'content-type': 'multipart/related; boundary=$boundary'},
          body: utf8.encode(
            '--$boundary\r\n'
            'content-type: application/json; charset=UTF-8\r\n'
            '\r\n'
            '$description\r\n'
            '--$boundary\r\n'
            'content-type: text/plain\r\n'
            '\r\n'
            '${'h' * 1500}\r\n'
            '--$boundary--\r\n',
          ),
        );
        final hidden = upload['id'];
        if (hidden is! String) throw StateError('Drive gave the file no id');
        hiddenId = hidden;
        expect(_onlyParent(upload) == second, 'the file is elsewhere');
        expect(upload['size'] == '1500', 'its size is ${upload['size']}');
      },
    );

    await check('the plain listing does not have the file in the second '
        "folder, and lists the plugin's at the path", () async {
      final hidden = madeBehind(hiddenId);
      final all = await drive.gather();
      final atPath = [
        for (final f in all)
          if (f.relativePath == keptPath) f.id,
      ];
      expect(
        atPath.length == 1 && atPath.single == keptId,
        '${atPath.length} listed at the path',
      );
      expect(!all.any((f) => f.id == hidden), 'it is listed');
    });

    await check('the listing of every copy has both at one path, the '
        "plugin's first, and so has the folder's", () async {
      final hidden = madeBehind(hiddenId);
      final all = await drive.gather(everyCopy: true);
      final atPath = [
        for (final f in all)
          if (f.relativePath == keptPath) f.id,
      ];
      expect(atPath.length == 2, '${atPath.length} listed at the path');
      expect(atPath.first == keptId && atPath.last == hidden, 'another order');
      final inFolder = await drive.gatherFilesFromFolder(
        folderPath: copiesPath,
        everyCopy: true,
      );
      expect(
        inFolder.map((f) => f.id).join(',') == atPath.join(','),
        "the folder's listing of every copy has ${inFolder.length} file(s)",
      );
      final plain = await drive.gatherFilesFromFolder(folderPath: copiesPath);
      expect(
        plain.length == 1 && plain.single.id == keptId,
        "the folder's plain listing has ${plain.length} file(s)",
      );
    });

    await check('download by id brings the file no path reaches, with '
        "progress, and the path still brings the plugin's", () async {
      final hidden = madeBehind(hiddenId);
      final target = File('${local.path}/by_id.txt');
      final figures = <double>[];
      await drive.downloadById(
        id: hidden,
        destinationFilePath: target.path,
        onProgress: (progress) => progress.listen(figures.add),
      );
      await Future<void>.delayed(Duration.zero);
      say('      progress figures: ${_figures(figures)}');
      expect(figures.isNotEmpty && figures.last == 100, 'no 100 at the end');
      expect(target.readAsStringSync() == 'h' * 1500, 'another content');
      final byPath = File('${local.path}/by_path.txt');
      await drive.download(
        relativePath: keptPath,
        destinationFilePath: byPath.path,
      );
      expect(
        byPath.readAsStringSync() == 'k' * 1000,
        'the path brings another',
      );
    });

    await check('download by the id of a folder: E_FNF, and nothing is '
        'written', () async {
      final folder = madeBehind(secondFolderId);
      final target = File('${local.path}/folder_by_id.txt');
      await expectCode(
        GoogleDriveExceptionCode.fileNotFound,
        () => drive.downloadById(id: folder, destinationFilePath: target.path),
      );
      expect(!target.existsSync(), 'a file was made');
    });

    await check("delete by id removes that file only, and a download by its "
        'id then gets E_FNF', () async {
      final hidden = madeBehind(hiddenId);
      await drive.deleteById(id: hidden);
      final inFolder = await drive.gatherFilesFromFolder(
        folderPath: copiesPath,
        everyCopy: true,
      );
      expect(!inFolder.any((f) => f.id == hidden), 'still listed');
      expect(inFolder.any((f) => f.id == keptId), "the plugin's file went too");
      await expectCode(
        GoogleDriveExceptionCode.fileNotFound,
        () => drive.downloadById(
          id: hidden,
          destinationFilePath: '${local.path}/gone.txt',
        ),
      );
    });

    // ── Uploads by id, in the second folder ─────────────────────────────

    final into = _localFile('into_1.txt', 1200, 'i');
    String? intoId;
    String putInto(String? id) =>
        id ?? (throw StateError('no file was put into the second folder'));

    await check('uploadToFolder puts a file into the second folder: the plain '
        'listing does not have it, the listing of every copy does, with that '
        "folder's id", () async {
      final folder = madeBehind(secondFolderId);
      final file = await drive.uploadToFolder(
        folderId: folder,
        name: 'into.txt',
        filePath: into.path,
      );
      intoId = file.id;
      expect(file.parentId == folder, 'it gives another folder id');
      expect(file.relativePath == 'into.txt', 'it gives another path');
      expect(file.sizeInBytes == 1200, 'its size is ${file.sizeInBytes}');
      final plain = await drive.gather();
      expect(!plain.any((f) => f.id == file.id), 'the plain listing has it');
      final every = await drive.gather(everyCopy: true);
      final listed = [
        for (final f in every)
          if (f.id == file.id) f,
      ];
      expect(listed.length == 1, '${listed.length} listed');
      expect(
        listed.single.relativePath == '$copiesPath/into.txt',
        'it is listed at another path',
      );
      expect(listed.single.parentId == folder, 'listed in another folder');
    });

    await check('uploadById replaces its content and keeps its id; downloaded '
        'by id, it is the new content', () async {
      final folder = madeBehind(secondFolderId);
      final id = putInto(intoId);
      final newer = _localFile('into_2.txt', 1700, 'j');
      final figures = <double>[];
      final file = await drive.uploadById(
        id: id,
        filePath: newer.path,
        onProgress: (progress) => progress.listen(figures.add),
      );
      await Future<void>.delayed(Duration.zero);
      say('      progress figures: ${_figures(figures)}');
      expect(figures.isNotEmpty && figures.last == 100, 'no 100 at the end');
      expect(file.id == id, 'another id');
      expect(file.parentId == folder, 'it gives another folder id');
      expect(file.sizeInBytes == 1700, 'its size is ${file.sizeInBytes}');
      final target = File('${local.path}/into_back.txt');
      await drive.downloadById(id: id, destinationFilePath: target.path);
      expect(target.readAsStringSync() == 'j' * 1700, 'another content');
    });

    await check('uploadToFolder again with the same name replaces that file '
        'and keeps its id', () async {
      final folder = madeBehind(secondFolderId);
      final id = putInto(intoId);
      final again = _localFile('into_3.txt', 900, 'm');
      final file = await drive.uploadToFolder(
        folderId: folder,
        name: 'into.txt',
        filePath: again.path,
      );
      expect(file.id == id, 'a second file was made');
      final target = File('${local.path}/into_again.txt');
      await drive.downloadById(id: id, destinationFilePath: target.path);
      expect(target.readAsStringSync() == 'm' * 900, 'another content');
      final inFolder = await drive.gatherFilesFromFolder(
        folderPath: copiesPath,
        everyCopy: true,
      );
      final named = inFolder.where(
        (f) => f.relativePath == '$copiesPath/into.txt',
      );
      expect(named.length == 1, '${named.length} files of that name');
    });

    await check("uploadToFolder with a folder id Drive does not have, or a "
        "file's id: E_FNF, and nothing is made", () async {
      // The file made behind the plugin's back is deleted by now.
      final gone = madeBehind(hiddenId);
      final file = keptId ?? (throw StateError("no plugin's file"));
      final before = await drive.gather(everyCopy: true);
      for (final folderId in [gone, file]) {
        await expectCode(
          GoogleDriveExceptionCode.fileNotFound,
          () => drive.uploadToFolder(
            folderId: folderId,
            name: 'nowhere.txt',
            filePath: into.path,
          ),
        );
      }
      final after = await drive.gather(everyCopy: true);
      expect(
        after.length == before.length &&
            !after.any((f) => f.relativePath.endsWith('/nowhere.txt')),
        'a file was made',
      );
    });

    // ── Folders by id ───────────────────────────────────────────────────

    String? runById;
    String? madeById;
    String reached(String? id) =>
        id ?? (throw StateError("folderIn did not reach the run's folder"));

    await check("folderIn from the root's id, step by step, gives the folders "
        'the paths made', () async {
      var id = drive.root.folderId;
      for (final name in _folder.split('/')) {
        id = await drive.folderIn(folderId: id, name: name);
      }
      runById = id;
      final listed = await _find(firstPath);
      expect(listed != null, 'the first file is not listed');
      expect(listed!.parentId == id, 'another folder than the path reaches');
      expect(
        runFolderId == null || runFolderId == id,
        "another folder than the one Drive gives as the file's parent",
      );
    });

    await check('folderIn makes a new folder there once: five calls at once '
        'give one id, and a second call the same', () async {
      final run = reached(runById);
      final ids = await Future.wait([
        for (var i = 0; i < 5; i++)
          drive.folderIn(folderId: run, name: 'made_by_id'),
      ]);
      expect(ids.toSet().length == 1, '${ids.toSet().length} ids');
      madeById = ids.first;
      final again = await drive.folderIn(folderId: run, name: 'made_by_id');
      expect(again == ids.first, 'a second call gave another id');
      final (status, json) = await _raw(
        'GET',
        '/drive/v3/files',
        query: {
          'q':
              "'$run' in parents and name = 'made_by_id' and "
              "mimeType = 'application/vnd.google-apps.folder' and "
              'trashed = false',
          'spaces': drive.root == GoogleDriveRoot.appData
              ? 'appDataFolder'
              : 'drive',
          'fields': 'files(id)',
        },
      );
      final folders = json['files'];
      expect(
        status == 200 && folders is List && folders.length == 1,
        'Drive holds ${folders is List ? folders.length : 'no answer for'} '
        'folder(s) of that name ($status)',
      );
    });

    await check('uploadToFolder into that id: the listing by path shows the '
        'file at that path', () async {
      final folder = madeById ?? (throw StateError('folderIn made no folder'));
      final file = await drive.uploadToFolder(
        folderId: folder,
        name: 'by_id.txt',
        filePath: first.path,
      );
      final listed = await _find('$_folder/made_by_id/by_id.txt');
      expect(listed != null, 'not listed at that path');
      expect(listed!.id == file.id, 'another file at that path');
      expect(listed.parentId == folder, 'listed in another folder');
    });

    await check('in the pair of folders named alike, folderIn gives the one '
        'made first', () async {
      final run = reached(runById);
      final second = madeBehind(secondFolderId);
      final madeFirst =
          firstFolderId ?? (throw StateError('the first folder is not known'));
      final id = await drive.folderIn(folderId: run, name: 'copies');
      expect(
        id == madeFirst,
        id == second ? 'it gave the one made second' : 'it gave another one',
      );
    });

    await check('folderIn in a parent Drive does not have: E_FNF', () async {
      // The file made behind the plugin's back is deleted by now.
      final gone = madeBehind(hiddenId);
      await expectCode(
        GoogleDriveExceptionCode.fileNotFound,
        () => drive.folderIn(folderId: gone, name: 'nowhere'),
      );
    });

    await check('delete by id of the second folder removes it, with the file '
        'put into it, and a second time completes normally', () async {
      final folder = madeBehind(secondFolderId);
      await drive.deleteById(id: folder);
      final (status, _) = await _raw(
        'GET',
        '/drive/v3/files/$folder',
        query: {'fields': 'id'},
      );
      expect(status == 404, 'Drive answers $status for it');
      final put = intoId;
      if (put != null) {
        final (inside, _) = await _raw(
          'GET',
          '/drive/v3/files/$put',
          query: {'fields': 'id'},
        );
        expect(inside == 404, 'Drive answers $inside for the file in it');
      }
      await drive.deleteById(id: folder);
    });

    await check('an upload by path into that folder path still works '
        'afterwards', () async {
      await drive.upload(
        filePath: first.path,
        destinationRelativePath: '$copiesPath/after.txt',
      );
      final inFolder = await drive.gatherFilesFromFolder(
        folderPath: copiesPath,
        everyCopy: true,
      );
      expect(
        inFolder.map((f) => f.relativePath).join(',') ==
            '$copiesPath/after.txt,$keptPath',
        '${inFolder.length} file(s) listed in the folder',
      );
      expect(inFolder.last.id == keptId, 'another file at its path');
    });

    await check("deleting the run's folder removes everything in it", () async {
      await drive.delete(relativePath: _folder);
      await drive.delete(relativePath: '$_top/transfer');
      expect(
        (await drive.gatherFilesFromFolder(folderPath: _folder)).isEmpty,
        'files of the run are still listed',
      );
      if ((await drive.gatherFilesFromFolder(folderPath: _top)).isEmpty) {
        await drive.delete(relativePath: _top);
      }
    });

    return _summary();
  }

  /// A long upload in which, once a quarter is sent, the token function
  /// hands out once a token Drive refuses.
  Future<void> _expireDuringUpload(File big, int bigSize) async {
    final (sibling, tokens, watch) = _sibling();
    final chunk = sibling.uploadChunkSize;
    final path = '$_folder/large/expire_upload.bin';
    await check(
      'a token Drive refuses in the middle of a long upload: the '
      'upload goes on from where it was, and the file arrives whole',
      () async {
        final figures = <double>[];
        double? armedAt;
        await sibling.upload(
          filePath: big.path,
          destinationRelativePath: path,
          onProgress: (progress) => progress.listen((figure) {
            figures.add(figure);
            if (figure >= 25 && !tokens.armed) {
              tokens.armed = true;
              armedAt = figure;
            }
          }),
        );
        say(
          '      changed token handed out at ${armedAt?.toStringAsFixed(1)}%; '
          'Drive refused ${watch.refusals} request(s); fresh tokens: '
          '${tokens.refreshes}; sessions: ${watch.sessionStarts}; bytes sent: '
          '${watch.chunkBytes} for $bigSize',
        );
        expect(
          tokens.spoiled == 1,
          'the changed token went out ${tokens.spoiled} time(s)',
        );
        expect(watch.sessionStarts == 1, 'the upload started over');
        expect(
          watch.chunkBytes <= bigSize + 2 * chunk,
          'more was sent than the file and two chunks: it started over',
        );
        final target = File('${local.path}/expire_upload_back.bin');
        await drive.download(
          relativePath: path,
          destinationFilePath: target.path,
        );
        expect(_same(big, target), 'the bytes differ');
      },
    );
    if (watch.refusals == 0) {
      note(
        'Drive took the changed token on the upload session without '
        'refusing it, so no fresh token was needed in the middle of the '
        'upload',
      );
    } else {
      await check('in that upload, the plugin asked once for a fresh '
          'token', () async {
        expect(tokens.refreshes == 1, '${tokens.refreshes} fresh token(s)');
      });
    }
  }

  /// A long download whose connection drops at a third, after which the
  /// token function hands out once a token Drive refuses.
  Future<void> _expireDuringDownload(
    File big,
    String bigPath,
    int bigSize,
  ) async {
    await check('a token Drive refuses in the middle of a long download, '
        'with the connection lost: one fresh token, and the download goes on '
        'from where it was', () async {
      final (sibling, tokens, watch) = _sibling();
      final cut = bigSize ~/ 3;
      watch.cutMediaAfter = cut;
      watch.onCut = () => tokens.armed = true;
      final target = File('${local.path}/expire_download.bin');
      await sibling.download(
        relativePath: bigPath,
        destinationFilePath: target.path,
      );
      say(
        '      Drive refused ${watch.refusals} request(s); fresh tokens: '
        '${tokens.refreshes}; ranges asked: ${watch.mediaRanges}; bytes '
        'received: ${watch.mediaBytes} for $bigSize',
      );
      expect(_same(big, target), 'the bytes differ');
      expect(
        tokens.spoiled == 1,
        'the changed token went out ${tokens.spoiled} time(s)',
      );
      expect(watch.refusals == 1, 'Drive refused ${watch.refusals} time(s)');
      expect(tokens.refreshes == 1, '${tokens.refreshes} fresh token(s)');
      expect(
        watch.mediaRanges.length == 3 && watch.mediaRanges.last != null,
        'the rest was not asked for with a Range',
      );
      expect(
        watch.mediaBytes < bigSize + 2 * 1024 * 1024,
        'it started over: ${watch.mediaBytes} bytes received',
      );
    });
  }

  /// A long upload that says each progress figure, for a hot restart while
  /// it is under way. Press R while the figures arrive: the app starts
  /// again, and so does the upload. Left alone, it ends and the app goes on.
  /// What is said goes to [notes] too, added to at each start.
  Future<void> longUpload(File notes, {int megabytes = 64}) async {
    void line(String text) {
      notes.writeAsStringSync('$text\n', mode: FileMode.append, flush: true);
      _say(text);
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    line('START $now');
    local.createSync(recursive: true);
    // Bytes Drive has not seen before, so that it has to take them all.
    final big = _randomFile('transfer_$now.bin', megabytes, now);
    try {
      await drive
          .upload(
            filePath: big.path,
            destinationRelativePath: '$_top/transfer/big_$now.bin',
            onProgress: (progress) => progress.listen(
              (figure) => line('FIGURE ${figure.toStringAsFixed(1)}'),
              onError: (Object _) {},
            ),
          )
          .timeout(const Duration(minutes: 10));
      line('UPLOADED');
    } on GoogleDriveException catch (e) {
      line('ERROR ${e.code} ${e.reason ?? ''}');
    } on TimeoutException {
      line('TIMEOUT');
    } finally {
      if (big.existsSync()) big.deleteSync();
    }
  }

  bool _summary() {
    if (local.existsSync()) local.deleteSync(recursive: true);
    say('DONE  $passed passed, $failed failed');
    return failed == 0;
  }
}

/// The app's token, with the check's hold on it: once [armed], the next
/// token it hands out is the app's own with one character changed, which
/// Drive refuses, and only that once.
class _SpoilingTokens {
  _SpoilingTokens(this._real);

  final GoogleDriveTokenSource _real;

  /// Set to hand out the changed token once.
  bool armed = false;

  /// How many changed tokens went out, and how many fresh ones were asked.
  int spoiled = 0;
  int refreshes = 0;

  Future<String?> call({required bool refresh}) async {
    if (refresh) refreshes++;
    final token = await _real(refresh: refresh);
    if (refresh || !armed || spoiled > 0 || token == null || token.isEmpty) {
      return token;
    }
    spoiled++;
    final i = token.length ~/ 2;
    final changed = token[i] == 'A' ? 'B' : 'A';
    return '${token.substring(0, i)}$changed${token.substring(i + 1)}';
  }
}

/// The transport, watched: what goes through is counted, and a request can
/// be stopped, or a download cut or stopped, on purpose.
class _Watch implements GoogleDriveTransport {
  _Watch(this._inner);

  final GoogleDriveTransport _inner;

  int requests = 0;

  /// Answers 401: requests Drive refused for their token.
  int refusals = 0;

  /// Upload sessions opened, upload chunks sent, and their bytes.
  int sessionStarts = 0;
  int chunkPuts = 0;
  int chunkBytes = 0;

  /// Bytes of download bodies received, and the Range of each download.
  int mediaBytes = 0;
  final List<String?> mediaRanges = [];

  /// Called before each request goes; may throw to stop it.
  void Function(GoogleDriveRequest request)? before;

  /// The next download's connection drops after this many bytes; [onCut]
  /// is called then.
  int? cutMediaAfter;
  void Function()? onCut;

  /// The next download stops after this many bytes, as a stopped app stops
  /// it.
  int? stopMediaAfter;

  @override
  Future<GoogleDriveResponse> send(
    GoogleDriveRequest request, {
    void Function(int sent, int total)? onUploadProgress,
  }) async {
    before?.call(request);
    requests++;
    final body = request.body;
    if (request.url.path.startsWith('/upload/') && request.method != 'PUT') {
      sessionStarts++;
    }
    if (request.method == 'PUT' && body != null && body.isNotEmpty) {
      chunkPuts++;
      chunkBytes += body.length;
    }
    final response = await _inner.send(
      request,
      onUploadProgress: onUploadProgress,
    );
    if (response.statusCode == 401) refusals++;
    if (request.url.queryParameters['alt'] == 'media') {
      mediaRanges.add(request.headers['range']);
      return GoogleDriveResponse(
        response.statusCode,
        response.headers,
        _watched(response.body),
      );
    }
    return response;
  }

  Stream<List<int>> _watched(Stream<List<int>> body) async* {
    var seen = 0;
    await for (final chunk in body) {
      seen += chunk.length;
      mediaBytes += chunk.length;
      yield chunk;
      final cut = cutMediaAfter;
      if (cut != null && seen >= cut) {
        cutMediaAfter = null;
        onCut?.call();
        throw const GoogleDriveException(
          code: GoogleDriveExceptionCode.network,
          message: 'the check cut this download on purpose',
        );
      }
      final stop = stopMediaAfter;
      if (stop != null && seen >= stop) {
        stopMediaAfter = null;
        throw StateError('the check stopped this download on purpose');
      }
    }
  }

  @override
  void close() {}
}
