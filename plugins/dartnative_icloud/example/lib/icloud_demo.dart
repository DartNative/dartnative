/// The example screen of dartnative_icloud: one button a call, and what the
/// call answered underneath.
///
/// iCloud setup: the calls need an app with the iCloud capability and a
/// container, which this example cannot carry, since a container belongs to
/// one developer account. Without it every call answers
/// "iCloud setup needed". To see the calls work, give the example your own
/// bundle id, team and container in Xcode (README, "iCloud setup") and pass
/// the container's id:
///
///   dn run --dart-define=ICLOUD_CONTAINER=iCloud.com.yourcompany.yourapp
library;

import 'dart:async';
import 'dart:io';

import 'package:dartnative/dartnative.dart';
import 'package:dartnative_icloud/dartnative_icloud.dart';

import 'icloud_check.dart';

/// The container the example talks to.
const String containerId = String.fromEnvironment(
  'ICLOUD_CONTAINER',
  defaultValue: 'iCloud.com.dartnative.dartnativeIcloudExample',
);

/// Where the example keeps its file in the container.
const String _cloudPath = 'dartnative_icloud_example/hello.txt';
const String _renamedPath = 'dartnative_icloud_example/hello again.txt';

class ICloudDemo extends StatefulWidget {
  const ICloudDemo({super.key});

  @override
  State<ICloudDemo> createState() => _ICloudDemoState();
}

class _ICloudDemoState extends State<ICloudDemo> {
  String _log = '';
  bool _renamed = false;

  String get _path => _renamed ? _renamedPath : _cloudPath;

  @override
  void initState() {
    super.initState();
    // dn run --dart-define=ICLOUD_CHECK=true runs every call against the
    // container and says what passed.
    if (const bool.fromEnvironment('ICLOUD_CHECK')) unawaited(_check());
  }

  void _say(String line) => setState(() => _log = '$line\n$_log');

  /// Runs one call and says how it ended.
  Future<void> _try(String what, Future<String> Function() call) async {
    try {
      _say('$what: ${await call()}');
    } on ICloudException catch (e) {
      _say(
        e.code == ICloudExceptionCode.iCloudConnectionOrPermission
            ? '$what: iCloud setup needed. This app has no container named '
                  '$containerId, or nobody is signed in to iCloud on this '
                  'device, or iCloud is turned off for this app.'
            : '$what failed: $e',
      );
    } on UnsupportedError {
      _say('$what: iCloud is on iOS only.');
    } catch (e) {
      _say('$what failed: $e');
    }
  }

  Future<void> _list() => _try('List', () async {
    final files = await ICloudStorage.gather(containerId: containerId);
    if (files.isEmpty) return 'the container is empty';
    return [
      '${files.length} file(s)',
      for (final file in files)
        '  ${file.relativePath}  ${file.sizeInBytes} bytes'
            '${file.isUploaded ? '' : '  (not uploaded yet)'}',
    ].join('\n');
  });

  Future<void> _upload() => _try('Upload', () async {
    final local = File('${Directory.systemTemp.path}/hello.txt')
      ..writeAsStringSync('Hello from DartNative, at ${DateTime.now()}.\n');
    await ICloudStorage.upload(
      containerId: containerId,
      filePath: local.path,
      destinationRelativePath: _path,
      onProgress: (progress) => progress.listen(
        (percent) => _say('  uploaded ${percent.toStringAsFixed(0)}%'),
        onDone: () => _say('  iCloud has the file'),
        onError: (Object e) => _say('  upload: $e'),
      ),
    );
    return 'the file is in the container as $_path; iCloud uploads it now';
  });

  Future<void> _download() => _try('Download', () async {
    final local = File('${Directory.systemTemp.path}/hello_from_icloud.txt');
    await ICloudStorage.download(
      containerId: containerId,
      relativePath: _path,
      destinationFilePath: local.path,
      onProgress: (progress) => progress.listen(
        (percent) => _say('  downloaded ${percent.toStringAsFixed(0)}%'),
        onDone: () => _say('  it says: ${local.readAsStringSync().trim()}'),
        onError: (Object e) => _say('  download: $e'),
      ),
    );
    return 'asked iCloud for $_path';
  });

  Future<void> _rename() => _try('Rename', () async {
    await ICloudStorage.rename(
      containerId: containerId,
      relativePath: _path,
      newName: (_renamed ? _cloudPath : _renamedPath).split('/').last,
    );
    _renamed = !_renamed;
    return 'it is now $_path';
  });

  Future<void> _delete() => _try('Delete', () async {
    await ICloudStorage.delete(containerId: containerId, relativePath: _path);
    return '$_path is gone, or was not there';
  });

  Future<void> _check() async {
    final check = ICloudCheck(containerId, _say);
    // With ICLOUD_CHECK_TRANSFER a long upload comes first, to hot restart
    // the app while its progress is reported.
    if (const bool.fromEnvironment('ICLOUD_CHECK_TRANSFER')) {
      await check.longUpload();
    }
    await check.run();
    if (const bool.fromEnvironment('ICLOUD_CHECK_EXIT')) exit(0);
  }

  @override
  Widget build(BuildContext context) {
    final actions = <_Action>[
      _Action('List the files', 'gather', _list),
      _Action('Upload a file', 'upload, with its progress', _upload),
      _Action('Download it', 'download, with its progress', _download),
      _Action('Rename it', 'rename, which is a move', _rename),
      _Action('Delete it', 'delete', _delete),
      _Action('Check every call', 'against the container, about a minute', _check),
    ];
    return Scaffold(
      brightness: Brightness.light,
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(title: const Text('iCloud')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Files in the app\'s iCloud container',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Container: $containerId\n'
            'The calls need iCloud setup: an app with the iCloud capability '
            'and this container. See the README.',
            style: TextStyle(color: Color(0xFF6E6E73), fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 20),
          for (final action in actions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ActionButton(action),
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F2F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _log.isEmpty ? 'What a call answers appears here.' : _log,
              style: const TextStyle(
                color: Color(0xFF3A3A3C),
                fontSize: 13,
                fontFamily: 'Courier',
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Action {
  const _Action(this.label, this.hint, this.onTap);

  final String label;
  final String hint;
  final Future<void> Function() onTap;
}

class _ActionButton extends StatelessWidget {
  const _ActionButton(this.action);

  final _Action action;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: action.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F2F7),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              action.label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 2),
            Text(
              action.hint,
              style: const TextStyle(color: Color(0xFF6E6E73), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
