/// The example screen of dartnative_google_drive: one button a call, and
/// what the call answered underneath.
///
/// The calls need a Google sign-in, which needs your own OAuth clients: the
/// example carries none. Without them every call says that setup or sign-in
/// is needed. The README says how to make them, and how to pass them:
///
/// ```sh
/// dn run --dart-define=GOOGLE_IOS_CLIENT_ID=<iOS client ID> \
///        --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client ID>
/// ```
///
/// `--dart-define=GOOGLE_DRIVE_ROOT=myDrive` starts in My Drive instead of
/// the app's hidden folder; the switch on the screen changes it too.
library;

import 'dart:async';
import 'dart:io';

import 'package:dartnative/dartnative.dart';
import 'package:dartnative_google_drive/dartnative_google_drive.dart';
import 'package:dartnative_social_sign_in/social_sign_in.dart';

import 'drive_check.dart';
import 'drive_sign_in.dart';

/// The root the app starts in.
const GoogleDriveRoot startRoot =
    String.fromEnvironment('GOOGLE_DRIVE_ROOT') == 'myDrive'
    ? GoogleDriveRoot.myDrive
    : GoogleDriveRoot.appData;

/// Where the example keeps its file under the root.
const String _cloudPath = 'dartnative_google_drive_example/hello.txt';
const String _renamedPath = 'dartnative_google_drive_example/hello again.txt';

String _rootName(GoogleDriveRoot root) => switch (root) {
  GoogleDriveRoot.appData => "the app's hidden folder",
  GoogleDriveRoot.myDrive => 'My Drive, among the files this app makes',
};

class DriveDemo extends StatefulWidget {
  const DriveDemo({super.key});

  @override
  State<DriveDemo> createState() => _DriveDemoState();
}

class _DriveDemoState extends State<DriveDemo> {
  GoogleDriveRoot _root = startRoot;
  late GoogleDrive _drive = _driveFor(_root);
  String _log = '';
  bool _renamed = false;

  String get _path => _renamed ? _renamedPath : _cloudPath;

  static GoogleDrive _driveFor(GoogleDriveRoot root) =>
      GoogleDrive(root: root, accessToken: DriveToken(googleFor(root)).call);

  @override
  void initState() {
    super.initState();
    // dn run --dart-define=GOOGLE_DRIVE_CHECK=true runs every call against
    // Drive and says what passed.
    if (const bool.fromEnvironment('GOOGLE_DRIVE_CHECK')) unawaited(_check());
  }

  @override
  void dispose() {
    _drive.close();
    super.dispose();
  }

  void _say(String line) => setState(() => _log = '$line\n$_log');

  void _useRoot(GoogleDriveRoot root) {
    if (root == _root) return;
    _drive.close();
    setState(() {
      _root = root;
      _drive = _driveFor(root);
      _renamed = false;
    });
    _say('Now in ${_rootName(root)}.');
  }

  /// What to say when no client ID was passed for this platform.
  String _setupHint() {
    final missing = missingClientId();
    return missing == null
        ? ''
        : ' This app was started without --dart-define=$missing=...: see '
              'the README.';
  }

  /// Runs one call and says how it ended.
  Future<void> _try(String what, Future<String> Function() call) async {
    try {
      _say('$what: ${await call()}');
    } on GoogleDriveException catch (e) {
      _say(switch (e.code) {
        GoogleDriveExceptionCode.signInOrPermission =>
          '$what: sign-in needed. Tap "Sign in for Drive" first.'
              '${_setupHint()}',
        GoogleDriveExceptionCode.fileNotFound =>
          '$what: there is no such file. Upload it first.',
        GoogleDriveExceptionCode.network =>
          '$what: the network failed. Try again.',
        GoogleDriveExceptionCode.storageFull =>
          "$what: the Google account's storage is full.",
        _ => '$what failed: $e',
      });
    } on GoogleSignInException catch (e) {
      _say(
        '$what: Google sign-in is not set up or failed (${e.code}: '
        '${e.message}).${_setupHint()}',
      );
    } on UnsupportedError {
      _say('$what: this runs on iOS and Android.');
    } catch (e) {
      _say('$what failed: ${e.runtimeType}');
    }
  }

  Future<void> _signIn() => _try('Sign in for Drive', () async {
    final missing = missingClientId();
    if (missing != null) {
      return 'setup needed. Start the app with --dart-define=$missing=... '
          '(see the README).';
    }
    final granted = await signInForDrive(_root);
    if (granted == null) return "you closed Google's screen";
    return granted
        ? 'signed in, with access to ${_rootName(_root)}'
        : 'signed in, but access to ${_rootName(_root)} was not granted';
  });

  Future<void> _signOut() => _try('Sign out', () async {
    await googleFor(_root).signOut();
    return 'signed out on this device; Google keeps what you granted';
  });

  Future<void> _list() => _try('List', () async {
    final files = await _drive.gather();
    if (files.isEmpty) return 'no files yet';
    return [
      '${files.length} file(s)',
      for (final file in files)
        '  ${file.relativePath}  ${file.sizeInBytes} bytes',
    ].join('\n');
  });

  Future<void> _upload() => _try('Upload', () async {
    final local = File('${Directory.systemTemp.path}/hello.txt')
      ..writeAsStringSync('Hello from DartNative, at ${DateTime.now()}.\n');
    final file = await _drive.upload(
      filePath: local.path,
      destinationRelativePath: _path,
      onProgress: (progress) => progress.listen(
        (percent) => _say('  uploaded ${percent.toStringAsFixed(0)}%'),
        onError: (Object _) {}, // the call says it
      ),
    );
    return 'Drive has $_path, ${file.sizeInBytes} bytes';
  });

  Future<void> _download() => _try('Download', () async {
    final local = File('${Directory.systemTemp.path}/hello_from_drive.txt');
    await _drive.download(
      relativePath: _path,
      destinationFilePath: local.path,
      onProgress: (progress) => progress.listen(
        (percent) => _say('  downloaded ${percent.toStringAsFixed(0)}%'),
        onError: (Object _) {}, // the call says it
      ),
    );
    return 'it says: ${local.readAsStringSync().trim()}';
  });

  Future<void> _rename() => _try('Rename', () async {
    await _drive.rename(
      relativePath: _path,
      newName: (_renamed ? _cloudPath : _renamedPath).split('/').last,
    );
    _renamed = !_renamed;
    return 'it is now $_path';
  });

  Future<void> _delete() => _try('Delete', () async {
    await _drive.delete(relativePath: _path);
    return '$_path is gone, or was not there';
  });

  Future<void> _check() async {
    // Started from initState: let the first frame come before it speaks.
    await Future<void>.delayed(Duration.zero);
    final temp = Directory.systemTemp.path;
    final check = GoogleDriveCheck(
      _drive,
      _say,
      local: Directory('$temp/dn_drive_check'),
      report: File('$temp/drive_check.txt'),
      expireMidTransfer: const bool.fromEnvironment(
        'GOOGLE_DRIVE_CHECK_EXPIRE',
      ),
    );
    // With GOOGLE_DRIVE_CHECK_TRANSFER a long upload comes first, to hot
    // restart the app while its progress is reported.
    if (const bool.fromEnvironment('GOOGLE_DRIVE_CHECK_TRANSFER')) {
      await check.longUpload(File('$temp/drive_transfer.txt'));
    }
    try {
      await check.run();
    } catch (e) {
      _say('The check stopped: ${e.runtimeType}');
    }
    if (const bool.fromEnvironment('GOOGLE_DRIVE_CHECK_EXIT')) exit(0);
  }

  @override
  Widget build(BuildContext context) {
    final actions = <_Action>[
      _Action(
        'Sign in for Drive',
        "Google's account picker and consent",
        _signIn,
      ),
      _Action('List the files', 'gather', _list),
      _Action('Upload a file', 'upload, with its progress', _upload),
      _Action('Download it', 'download, with its progress', _download),
      _Action('Rename it', 'rename, which is a move', _rename),
      _Action('Delete it', 'delete', _delete),
      _Action('Sign out', 'on this device', _signOut),
      _Action('Check every call', 'against Drive, a few minutes', _check),
    ];
    return Scaffold(
      brightness: Brightness.light,
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(title: const Text('Google Drive')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            "Files in the user's Google Drive",
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Root: ${_rootName(_root)}.\n'
            'The calls need a Google sign-in with your own OAuth clients. '
            'See the README.',
            style: const TextStyle(
              color: Color(0xFF6E6E73),
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          SegmentedButton<GoogleDriveRoot>(
            segments: const [
              ButtonSegment(
                value: GoogleDriveRoot.appData,
                label: Text('Hidden folder'),
              ),
              ButtonSegment(
                value: GoogleDriveRoot.myDrive,
                label: Text('My Drive'),
              ),
            ],
            selected: {_root},
            onSelectionChanged: (selection) => _useRoot(selection.first),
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
