/// A check of every call of dartnative_icloud against a real container.
///
///   dn run --dart-define=ICLOUD_CONTAINER=iCloud.com.yourcompany.yourapp \
///          --dart-define=ICLOUD_CHECK=true
///
/// It works in a folder of its own in the container, `dn_icloud_check`, and
/// deletes it when it is done. What it finds is said on the screen and
/// written to `tmp/icloud_check.txt` in the app's own folder.
///
/// Without iCloud setup (see the README) only the checks that need no
/// container run, and the check says so.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dartnative_icloud/dartnative_icloud.dart';

import 'evict.dart';

class ICloudCheck {
  ICloudCheck(this.containerId, this._say);

  final String containerId;
  final void Function(String line) _say;

  int passed = 0;
  int failed = 0;

  late final File _report = File(
    '${Directory.systemTemp.path}/icloud_check.txt',
  )..writeAsStringSync('');

  /// The folder of this run in the container.
  late final String _folder =
      'dn_icloud_check/run_${DateTime.now().millisecondsSinceEpoch}';

  late final Directory _local = Directory(
    '${Directory.systemTemp.path}/dn_icloud_check',
  );

  void say(String line) {
    _report.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
    _say(line);
  }

  Future<void> check(String name, Future<void> Function() body) async {
    try {
      await body().timeout(const Duration(seconds: 180));
      passed++;
      say('PASS  $name');
    } catch (e) {
      failed++;
      say('FAIL  $name\n      $e');
    }
  }

  void expect(bool condition, String otherwise) {
    if (!condition) throw StateError(otherwise);
  }

  /// Asks again every second until [test] is true: what iCloud's index
  /// reports follows a change by a moment.
  Future<void> eventually(
    Future<bool> Function() test,
    String otherwise, {
    Duration within = const Duration(seconds: 60),
  }) async {
    final stop = DateTime.now().add(within);
    while (true) {
      if (await test()) return;
      if (DateTime.now().isAfter(stop)) throw StateError(otherwise);
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }

  File _localFile(String name, int bytes, String fill) {
    final file = File('${_local.path}/$name');
    file.writeAsStringSync(fill * bytes);
    return file;
  }

  Future<List<ICloudFile>> _listed() => ICloudStorage.gatherFilesFromFolder(
    containerId: containerId,
    folderPath: _folder,
  );

  Future<ICloudFile?> _find(String relativePath) async {
    for (final file in await _listed()) {
      if (file.relativePath == relativePath) return file;
    }
    return null;
  }

  /// Uploads and waits until iCloud reports the file uploaded.
  Future<List<double>> _uploadAndWait(File local, String cloudPath) async {
    final figures = <double>[];
    final done = Completer<void>();
    await ICloudStorage.upload(
      containerId: containerId,
      filePath: local.path,
      destinationRelativePath: cloudPath,
      onProgress: (progress) => progress.listen(
        figures.add,
        onDone: done.complete,
        onError: (Object e) {
          if (!done.isCompleted) done.completeError(e);
        },
      ),
    );
    await done.future;
    return figures;
  }

  /// A long upload that says each progress figure, for a hot restart while
  /// a transfer is under way:
  ///
  ///   dn run --dart-define=ICLOUD_CONTAINER=iCloud.com.yourcompany.yourapp \
  ///          --dart-define=ICLOUD_CHECK=true \
  ///          --dart-define=ICLOUD_CHECK_TRANSFER=true
  ///
  /// Press R while the figures arrive: the app starts again, and so does the
  /// upload. Left alone, the upload ends and the check runs. What is said
  /// goes to `tmp/icloud_transfer.txt`, which is added to at each start.
  Future<void> longUpload({int megabytes = 32}) async {
    final notes = File('${Directory.systemTemp.path}/icloud_transfer.txt');
    void note(String line) {
      notes.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
      _say(line);
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    note('START $now');
    _local.createSync(recursive: true);
    // Bytes iCloud has not seen before, so that it has to send them all.
    final random = Random(now);
    final bytes = Uint8List(megabytes * 1024 * 1024);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = random.nextInt(256);
    }
    final big = File('${_local.path}/big_$now.bin')..writeAsBytesSync(bytes);

    final done = Completer<void>();
    try {
      await ICloudStorage.upload(
        containerId: containerId,
        filePath: big.path,
        destinationRelativePath: 'dn_icloud_check/transfer/big_$now.bin',
        onProgress: (progress) => progress.listen(
          (figure) => note('FIGURE $figure'),
          onDone: () {
            note('UPLOADED');
            done.complete();
          },
          onError: (Object e) {
            note('ERROR $e');
            if (!done.isCompleted) done.complete();
          },
        ),
      );
    } on ICloudException catch (e) {
      note('ERROR ${e.code}');
      return;
    }
    await done.future.timeout(
      const Duration(minutes: 5),
      onTimeout: () => note('TIMEOUT'),
    );
  }

  Future<void> run() async {
    say('dartnative_icloud check, container $containerId');
    if (_local.existsSync()) _local.deleteSync(recursive: true);
    _local.createSync(recursive: true);

    // ── What needs no container ─────────────────────────────────────────

    await check('an empty local path is refused before iCloud is asked', () async {
      try {
        await ICloudStorage.upload(
          containerId: containerId,
          filePath: ' ',
          destinationRelativePath: 'file.txt',
        );
      } on InvalidArgumentException {
        return;
      }
      throw StateError('no InvalidArgumentException');
    });

    await check('a name with a colon, or that starts with a dot, is refused', () async {
      for (final path in ['a:b.txt', '.hidden', 'dir//file.txt', 'dir/']) {
        try {
          await ICloudStorage.delete(containerId: containerId, relativePath: path);
        } on InvalidArgumentException {
          continue;
        }
        throw StateError('"$path" was let through');
      }
    });

    await check("a container that is not the app's is refused with E_CTR", () async {
      try {
        await ICloudStorage.gather(containerId: 'iCloud.dartnative.not.a.container');
      } on ICloudException catch (e) {
        expect(
          e.code == ICloudExceptionCode.iCloudConnectionOrPermission,
          'the code is ${e.code}',
        );
        return;
      }
      throw StateError('no ICloudException');
    });

    // ── Is there a container? ───────────────────────────────────────────

    try {
      final all = await ICloudStorage.gather(
        containerId: containerId,
      ).timeout(const Duration(seconds: 60));
      say('the container answers: ${all.length} file(s) in it');
    } on ICloudException catch (e) {
      say(
        'iCloud setup needed (${e.code}): the checks that need a container '
        'were not run.',
      );
      _summary();
      return;
    } catch (e) {
      say('the container did not answer: $e');
      failed++;
      _summary();
      return;
    }

    // ── With the container ──────────────────────────────────────────────

    // A space and an accent: a listing must give the name back as it was
    // given.
    final firstPath = '$_folder/first file é.txt';
    final first = _localFile('first.txt', 2000, 'a');
    final second = _localFile('second.txt', 3000, 'b');

    await check('upload: the call returns and the progress ends', () async {
      final figures = await _uploadAndWait(first, firstPath);
      say('      progress figures: $figures');
    });

    await check('a folder listing has the file, under the name it was given', () async {
      await eventually(
        () async => await _find(firstPath) != null,
        'not listed; listed instead: '
        '${(await _listed()).map((f) => f.relativePath).toList()}',
      );
      final file = (await _find(firstPath))!;
      expect(file.sizeInBytes == 2000, 'its size is ${file.sizeInBytes}');
    });

    await check('the listing of the whole container has it too', () async {
      await eventually(
        () async => (await ICloudStorage.gather(
          containerId: containerId,
        )).any((f) => f.relativePath == firstPath),
        'not in the listing of the container',
      );
    });

    await check('a folder with an accent in its name lists its files', () async {
      final folder = '$_folder/dossier é';
      final inside = '$folder/inside.txt';
      await ICloudStorage.upload(
        containerId: containerId,
        filePath: first.path,
        destinationRelativePath: inside,
      );
      await eventually(
        () async => (await ICloudStorage.gatherFilesFromFolder(
          containerId: containerId,
          folderPath: folder,
        )).any((f) => f.relativePath == inside),
        'not listed under its folder',
      );
    });

    await check('a folder listing leaves out a folder beside it whose name '
        'starts the same', () async {
      final inPair = '$_folder/pair/a.txt';
      final inPairOld = '$_folder/pair_old/b.txt';
      for (final path in [inPair, inPairOld]) {
        await ICloudStorage.upload(
          containerId: containerId,
          filePath: first.path,
          destinationRelativePath: path,
        );
      }
      // Both are in iCloud's index before the one folder is listed.
      await eventually(() async {
        final names = (await _listed()).map((f) => f.relativePath).toSet();
        return names.contains(inPair) && names.contains(inPairOld);
      }, 'the two files are not both listed in the run folder');
      final listed = (await ICloudStorage.gatherFilesFromFolder(
        containerId: containerId,
        folderPath: '$_folder/pair',
      )).map((f) => f.relativePath).toList();
      expect(listed.contains(inPair), 'pair/a.txt is not listed: $listed');
      expect(!listed.contains(inPairOld), 'pair_old/b.txt is listed: $listed');
    });

    await check('upload over a file that is there replaces it', () async {
      await ICloudStorage.upload(
        containerId: containerId,
        filePath: second.path,
        destinationRelativePath: firstPath,
      );
      await eventually(
        () async => (await _find(firstPath))?.sizeInBytes == 3000,
        'the listing still gives ${(await _find(firstPath))?.sizeInBytes} bytes',
      );
    });

    await check('an upload whose local file is missing fails, and the file '
        'in the container stays', () async {
      try {
        await ICloudStorage.upload(
          containerId: containerId,
          filePath: '${_local.path}/not_there.txt',
          destinationRelativePath: firstPath,
        );
        throw StateError('no ICloudException');
      } on ICloudException catch (e) {
        expect(e.code == ICloudExceptionCode.nativeCodeError, 'code ${e.code}');
      }
      expect(
        (await _find(firstPath))?.sizeInBytes == 3000,
        'the file in the container is gone or changed',
      );
    });

    await check('download with progress: the stream ends and the local file '
        'is the one uploaded last', () async {
      final target = File('${_local.path}/down_1.txt');
      final figures = <double>[];
      final done = Completer<void>();
      await ICloudStorage.download(
        containerId: containerId,
        relativePath: firstPath,
        destinationFilePath: target.path,
        onProgress: (progress) => progress.listen(
          figures.add,
          onDone: done.complete,
          onError: (Object e) {
            if (!done.isCompleted) done.completeError(e);
          },
        ),
      );
      await done.future;
      say('      progress figures: $figures');
      expect(target.existsSync(), 'no local file');
      expect(target.readAsStringSync() == 'b' * 3000, 'another content');
    });

    await check('download without progress writes the local file all the same', () async {
      final target = File('${_local.path}/down_2.txt')..writeAsStringSync('old');
      await ICloudStorage.download(
        containerId: containerId,
        relativePath: firstPath,
        destinationFilePath: target.path,
      );
      await eventually(
        () async =>
            target.existsSync() && target.readAsStringSync() == 'b' * 3000,
        'the local file was not written',
      );
    });

    await check('a download of a file that is not on the device brings it '
        'from iCloud', () async {
      const size = 4 * 1024 * 1024;
      final path = '$_folder/away.bin';
      await _uploadAndWait(_localFile('away.bin', size, 'c'), path);
      evictFromDevice(containerId, path);
      await eventually(
        () async =>
            (await _find(path))?.downloadStatus == DownloadStatus.notDownloaded,
        'the file is still on the device: '
        '${(await _find(path))?.downloadStatus}',
      );
      final target = File('${_local.path}/away_back.bin');
      final figures = <double>[];
      final done = Completer<void>();
      await ICloudStorage.download(
        containerId: containerId,
        relativePath: path,
        destinationFilePath: target.path,
        onProgress: (progress) => progress.listen(
          figures.add,
          onDone: done.complete,
          onError: (Object e) {
            if (!done.isCompleted) done.completeError(e);
          },
        ),
      );
      await done.future;
      say('      progress figures: $figures');
      expect(target.existsSync(), 'no local file');
      expect(target.lengthSync() == size, 'its size is ${target.lengthSync()}');
      expect(target.readAsStringSync() == 'c' * size, 'another content');
    });

    await check('deleting a file that is not on the device removes it from '
        'iCloud', () async {
      final path = '$_folder/away_delete.txt';
      await _uploadAndWait(_localFile('away_delete.txt', 2000, 'd'), path);
      evictFromDevice(containerId, path);
      await eventually(
        () async =>
            (await _find(path))?.downloadStatus == DownloadStatus.notDownloaded,
        'the file is still on the device: '
        '${(await _find(path))?.downloadStatus}',
      );
      await ICloudStorage.delete(containerId: containerId, relativePath: path);
      // What is listed at the end of the wait is said, with its download
      // status.
      ICloudFile? left;
      try {
        await eventually(
          () async => (left = await _find(path)) == null,
          'still listed',
        );
      } on StateError {
        throw StateError(
          'still listed after the delete, download status '
          '${left?.downloadStatus}',
        );
      }
    });

    await check(
      'a download of a file that is not there fails with E_FNF',
      () async {
        final errors = <Object>[];
        final done = Completer<void>();
        try {
          await ICloudStorage.download(
            containerId: containerId,
            relativePath: '$_folder/not_there.txt',
            destinationFilePath: '${_local.path}/down_3.txt',
            onProgress: (progress) => progress.listen(
              (_) {},
              onError: errors.add,
              onDone: done.complete,
            ),
          );
        } on ICloudException catch (e) {
          // Refused at once. The whole exception is said, so that a failure
          // shows what the system answered.
          expect(e.code == ICloudExceptionCode.fileNotFound, 'refused with $e');
          return;
        }
        // Or it is said on the stream.
        await eventually(
          () async => errors.isNotEmpty,
          'no error at the call and none on the stream',
          within: const Duration(seconds: 30),
        );
        final error = errors.first;
        expect(
          error is ICloudException &&
              error.code == ICloudExceptionCode.fileNotFound,
          'the stream said $error',
        );
      },
    );

    final secondPath = '$_folder/second.txt';
    await check('a listing with updates is told of a new file, until it is '
        'cancelled', () async {
      final seen = Completer<void>();
      late StreamSubscription<List<ICloudFile>> subscription;
      await ICloudStorage.gatherFilesFromFolder(
        containerId: containerId,
        folderPath: _folder,
        onUpdate: (updates) => subscription = updates.listen((files) {
          if (!seen.isCompleted &&
              files.any((f) => f.relativePath == secondPath)) {
            seen.complete();
          }
        }),
      );
      await ICloudStorage.upload(
        containerId: containerId,
        filePath: first.path,
        destinationRelativePath: secondPath,
      );
      await seen.future.timeout(const Duration(seconds: 90));
      await subscription.cancel();
    });

    final movedPath = '$_folder/moved/second.txt';
    await check('move: the file is listed at its new place, in a new folder', () async {
      await ICloudStorage.move(
        containerId: containerId,
        fromRelativePath: secondPath,
        toRelativePath: movedPath,
      );
      await eventually(
        () async =>
            await _find(movedPath) != null && await _find(secondPath) == null,
        'listed: ${(await _listed()).map((f) => f.relativePath).toList()}',
      );
    });

    final renamedPath = '$_folder/moved/third.txt';
    await check('rename: the file is listed under its new name', () async {
      await ICloudStorage.rename(
        containerId: containerId,
        relativePath: movedPath,
        newName: 'third.txt',
      );
      await eventually(
        () async =>
            await _find(renamedPath) != null && await _find(movedPath) == null,
        'listed: ${(await _listed()).map((f) => f.relativePath).toList()}',
      );
    });

    await check('a move of a file that is not there throws E_FNF and leaves '
        'no folder behind', () async {
      try {
        await ICloudStorage.move(
          containerId: containerId,
          fromRelativePath: '$_folder/not_there.txt',
          toRelativePath: '$_folder/ghost/nowhere.txt',
        );
        throw StateError('no ICloudException');
      } on ICloudException catch (e) {
        expect(e.code == ICloudExceptionCode.fileNotFound, 'refused with $e');
      }
      // A listing shows files only, so a move of the folder tells whether
      // the failed move made it: with no such folder, it fails too.
      try {
        await ICloudStorage.move(
          containerId: containerId,
          fromRelativePath: '$_folder/ghost',
          toRelativePath: '$_folder/ghost2',
        );
      } on ICloudException catch (e) {
        expect(
          e.code == ICloudExceptionCode.fileNotFound,
          'the move of the folder was refused with $e',
        );
        return;
      }
      throw StateError('the failed move left its destination folder behind');
    });

    await check('delete: the file is no longer listed', () async {
      await ICloudStorage.delete(containerId: containerId, relativePath: renamedPath);
      await eventually(
        () async => await _find(renamedPath) == null,
        'still listed',
      );
    });

    await check('deleting it a second time completes normally', () async {
      await ICloudStorage.delete(containerId: containerId, relativePath: renamedPath);
    });

    await check('several calls at once each get their own answer', () async {
      final paths = [for (var i = 0; i < 5; i++) '$_folder/many_$i.txt'];
      await Future.wait([
        for (final path in paths)
          ICloudStorage.upload(
            containerId: containerId,
            filePath: first.path,
            destinationRelativePath: path,
          ),
      ]);
      final lists = await Future.wait([
        _listed(),
        ICloudStorage.gather(containerId: containerId),
        _listed(),
      ]);
      expect(lists.length == 3, 'a listing is missing');
      await eventually(
        () async {
          final names = (await _listed()).map((f) => f.relativePath).toSet();
          return paths.every(names.contains);
        },
        'not every file is listed',
      );
    });

    await check('deleting the check\'s folder removes everything in it', () async {
      await ICloudStorage.delete(
        containerId: containerId,
        relativePath: 'dn_icloud_check',
      );
      await eventually(
        () async => (await ICloudStorage.gather(
          containerId: containerId,
        )).every((f) => !f.relativePath.startsWith('dn_icloud_check/')),
        'files of the check are still listed',
      );
    });

    _summary();
  }

  void _summary() {
    if (_local.existsSync()) _local.deleteSync(recursive: true);
    say('DONE  $passed passed, $failed failed');
  }
}
