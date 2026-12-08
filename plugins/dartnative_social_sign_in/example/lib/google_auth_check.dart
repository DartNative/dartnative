/// A check of Google's tokens for Google APIs against Google itself, for
/// the example's "Run the check" button and for a run nobody taps:
///
/// ```sh
/// dn run -d <device> \
///   --dart-define=GOOGLE_IOS_CLIENT_ID=<iOS client ID> \
///   --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client ID> \
///   --dart-define=GOOGLE_AUTH_CHECK=true
/// ```
///
/// On iOS the iOS client ID is the one needed (and its reversed form in
/// `ios/Secrets.xcconfig`, see the README); on Android the web client ID,
/// with the app's signing certificate on the project's Android client.
///
/// It needs a user who has granted the Drive scopes on this device once
/// (the "Sign in for Drive" button). It shows no screen of Google's itself:
/// every call it makes is one that never does.
///
/// Two more defines run the steps that undo the grant, each needing the
/// button again afterwards: GOOGLE_AUTH_CHECK_SIGN_OUT=true and
/// GOOGLE_AUTH_CHECK_DISCONNECT=true. Disconnect takes back what the account
/// granted the app, so run it only with an account kept for tests.
///
/// Each line says what was checked and whether it held: `PASS …`, `FAIL …`,
/// or `NOTE …` for what depends on the device. No line holds a token or an
/// email address. The lines are also written to `google_auth_check.txt` in
/// the app's temporary folder, each run after the last.
///
/// ## Without an account
///
/// On a device where nobody has signed in, and without any client ID:
///
/// ```sh
/// dn run -d <device> \
///   --dart-define=GOOGLE_AUTH_CHECK=true \
///   --dart-define=GOOGLE_AUTH_CHECK_NO_ACCOUNT=true
/// ```
///
/// checks what the calls answer when nobody is signed in: signInSilently,
/// canAccessScopes, requestScopes (which then shows no screen),
/// clearAuthCache, signOut and disconnect. Then it keeps asking, a few calls
/// at a time, so that a hot restart meets calls that have not answered yet;
/// each hot restart runs the check again.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartnative_social_sign_in/social_sign_in.dart';

/// Whether the check runs without an account (see above).
const _noAccount = bool.fromEnvironment('GOOGLE_AUTH_CHECK_NO_ACCOUNT');

/// Adds [lines] to `google_auth_check.txt` in the app's temporary folder.
void _writeReport(List<String> lines) {
  try {
    File('${Directory.systemTemp.path}/google_auth_check.txt').writeAsStringSync(
      '${lines.join('\n')}\n',
      mode: FileMode.append,
      flush: true,
    );
  } on FileSystemException {
    // The lines are on the screen and in the log all the same.
  }
}

/// The scopes `dartnative_google_drive` needs: the app's hidden folder, and
/// the files the app makes in My Drive.
const driveScopes = <String>[
  'https://www.googleapis.com/auth/drive.appdata',
  'https://www.googleapis.com/auth/drive.file',
];

/// A scope the check never asks for.
const _neverAsked = 'https://www.googleapis.com/auth/drive.readonly';

/// The example's sign-in, with the IDs passed by --dart-define.
const GoogleSignIn exampleGoogleSignIn = GoogleSignIn(
  clientId: String.fromEnvironment('GOOGLE_IOS_CLIENT_ID'),
  serverClientId: String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
);

/// The same, asking for [driveScopes].
const GoogleSignIn exampleDriveSignIn = GoogleSignIn(
  clientId: String.fromEnvironment('GOOGLE_IOS_CLIENT_ID'),
  serverClientId: String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
  scopes: driveScopes,
);

/// The token function an app hands `dartnative_google_drive`.
class DriveTokenSource {
  GoogleSignInAccount? _account;

  /// With [refresh], Google refused the last token: get a new one.
  Future<String?> call({required bool refresh}) async {
    if (refresh) await _account?.clearAuthCache();
    try {
      _account = await exampleDriveSignIn.signInSilently(suppressErrors: false);
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignIn.kSignInRequiredError) rethrow;
      _account = null;
    }
    return _account?.authentication.accessToken;
  }
}

/// Runs every check and returns one line for each, then a count.
Future<List<String>> runGoogleAuthCheck() async {
  final lines = <String>[
    'RUN ${DateTime.now().toIso8601String()}'
        '${_noAccount ? ' without an account' : ''}',
  ];
  void check(String what, bool held, [Object? got]) =>
      lines.add('${held ? 'PASS' : 'FAIL'} $what${held ? '' : ' (got $got)'}');
  void note(String what) => lines.add('NOTE $what');

  List<String> finish() {
    final failed = lines.where((l) => l.startsWith('FAIL')).length;
    final passed = lines.where((l) => l.startsWith('PASS')).length;
    lines.add('$passed passed, $failed failed');
    _writeReport(lines);
    return lines;
  }

  if (!Platform.isIOS && !Platform.isAndroid) {
    note('nothing to check on ${Platform.operatingSystem}');
    return finish();
  }
  note('platform: ${Platform.operatingSystem}');

  if (_noAccount) {
    await _checkWithoutAccount(check, note);
    unawaited(_keepAsking());
    return finish();
  }

  try {
    // A scope never granted: null and false, without a screen.
    const neverAsked = GoogleSignIn(scopes: [_neverAsked]);
    check(
      'signInSilently for a scope never granted gives null',
      await neverAsked.signInSilently() == null,
    );
    final canNever = await exampleGoogleSignIn.canAccessScopes([_neverAsked]);
    check('canAccessScopes for a scope never granted is false', !canNever);

    // The Drive scopes.
    GoogleSignInAccount? account;
    try {
      account = await exampleDriveSignIn.signInSilently(suppressErrors: false);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignIn.kSignInRequiredError) {
        note(
          'nobody has granted the Drive scopes on this device: tap '
          '"Sign in for Drive", then run the check again',
        );
      } else {
        check('signInSilently for the Drive scopes', false, e.code);
      }
      return finish();
    }
    final token = account?.authentication.accessToken;
    check(
      'signInSilently gives an access token',
      token != null && token.isNotEmpty,
    );
    if (account == null || token == null) return finish();
    check('the account has an email', account.email.isNotEmpty);
    if (Platform.isAndroid) {
      check(
        'Android: no ID token, name or picture after signInSilently',
        account.authentication.idToken == null &&
            account.displayName == null &&
            account.photoUrl == null,
      );
    } else {
      check(
        'iOS: an ID token after signInSilently',
        account.authentication.idToken != null,
      );
    }
    check(
      'canAccessScopes for the Drive scopes is true',
      await exampleGoogleSignIn.canAccessScopes(driveScopes),
    );

    // What Google says of the token.
    final info = await _tokenInfo(token);
    check('tokeninfo knows the token', info.status == 200, info.status);
    if (info.status == 200) {
      final scope = '${info.body['scope'] ?? ''}'.split(' ');
      check(
        'the token carries both Drive scopes',
        driveScopes.every(scope.contains),
        '${scope.length} scopes',
      );
      final expiresIn = int.tryParse('${info.body['expires_in'] ?? ''}') ?? -1;
      check(
        'the token lasts at most an hour',
        expiresIn > 0 && expiresIn <= 3600,
        expiresIn,
      );
    }

    // The token against Drive, reading only.
    check(
      'Drive lists the app folder with it',
      await _driveList(token, appData: true) == 200,
    );
    check(
      'Drive lists the files the app made with it',
      await _driveList(token, appData: false) == 200,
    );

    // A second call while the token is valid.
    final watch = Stopwatch()..start();
    String? again;
    for (var i = 0; i < 5; i++) {
      again = (await exampleDriveSignIn.signInSilently())
          ?.authentication
          .accessToken;
    }
    watch.stop();
    note(
      'five signInSilently calls in a row: '
      '${(watch.elapsedMilliseconds / 5).toStringAsFixed(0)} ms each',
    );
    note('the token stayed the same: ${again == token}');

    // Calls that overlap.
    final parallel = await Future.wait([
      for (var i = 0; i < 5; i++) exampleDriveSignIn.signInSilently(),
    ]);
    check(
      'five calls at once each give a token',
      parallel.every((a) => a?.authentication.accessToken != null),
    );

    // A token Google refused: a new one after clearAuthCache.
    final clearing = Stopwatch()..start();
    String? clearCode;
    try {
      await account.clearAuthCache();
    } on GoogleSignInException catch (e) {
      clearCode = e.code;
    }
    clearing.stop();
    check(
      'clearAuthCache completes within 10 s',
      clearCode == null && clearing.elapsed < _answerLimit,
      clearCode ?? '${clearing.elapsedMilliseconds} ms',
    );
    note('clearAuthCache took ${clearing.elapsedMilliseconds} ms');
    final renewing = Stopwatch()..start();
    final renewed = await exampleDriveSignIn.signInSilently(
      suppressErrors: false,
    );
    renewing.stop();
    note(
      'signInSilently after clearAuthCache took '
      '${renewing.elapsedMilliseconds} ms',
    );
    final newToken = renewed?.authentication.accessToken;
    check('after clearAuthCache, a token', newToken != null);
    check('after clearAuthCache, a different token', newToken != token);
    if (newToken != null) {
      final renewedInfo = await _tokenInfo(newToken);
      check(
        'tokeninfo knows the new token',
        renewedInfo.status == 200,
        renewedInfo.status,
      );
    }

    // The token function for dartnative_google_drive.
    final source = DriveTokenSource();
    final first = await source(refresh: false);
    final second = await source(refresh: true);
    check('the token function gives a token', first != null);
    check(
      'the token function with refresh gives a new token',
      second != null && second != first,
    );

    if (const bool.fromEnvironment('GOOGLE_AUTH_CHECK_SIGN_OUT')) {
      try {
        await exampleGoogleSignIn.signOut();
        check('signOut completes', true);
      } on GoogleSignInException catch (e) {
        check('signOut completes', false, e.code);
      }
      check(
        'after signOut, signInSilently gives null',
        await exampleDriveSignIn.signInSilently() == null,
      );
      check(
        'after signOut, canAccessScopes is false',
        !await exampleGoogleSignIn.canAccessScopes(driveScopes),
      );
    }

    // Takes back the app's grant for the account: run it only with an
    // account kept for tests.
    if (const bool.fromEnvironment('GOOGLE_AUTH_CHECK_DISCONNECT')) {
      final last = second ?? newToken ?? token;
      final disconnecting = Stopwatch()..start();
      String? disconnectCode;
      try {
        await exampleGoogleSignIn.disconnect();
      } on GoogleSignInException catch (e) {
        disconnectCode = e.code;
      }
      disconnecting.stop();
      check(
        'disconnect completes within 10 s',
        disconnectCode == null && disconnecting.elapsed < _answerLimit,
        disconnectCode ?? '${disconnecting.elapsedMilliseconds} ms',
      );
      note('disconnect took ${disconnecting.elapsedMilliseconds} ms');
      check(
        'after disconnect, signInSilently gives null',
        await exampleDriveSignIn.signInSilently() == null,
      );
      final revoked = await _tokenInfo(last);
      check(
        'after disconnect, Google no longer knows the token',
        revoked.status != 200,
        revoked.status,
      );
    }
  } catch (e) {
    // The error's type only: a message could hold what the lines leave out.
    check('the check ran to its end', false, e.runtimeType);
  }
  return finish();
}

/// The checks that need no account: what each call answers when nobody is
/// signed in on the device. None of them shows a screen.
Future<void> _checkWithoutAccount(
  void Function(String what, bool held, [Object? got]) check,
  void Function(String what) note,
) async {
  // The first call looks up the native calls added in 1.1.
  try {
    check(
      'signInSilently with nobody signed in gives null',
      await exampleGoogleSignIn.signInSilently() == null,
    );
  } catch (e) {
    check('the native calls are found on first use', false, e.runtimeType);
    return;
  }
  try {
    final account = await exampleGoogleSignIn.signInSilently(
      suppressErrors: false,
    );
    check(
      'signInSilently(suppressErrors: false) throws',
      false,
      account == null ? 'null' : 'an account',
    );
  } on GoogleSignInException catch (e) {
    check(
      'signInSilently(suppressErrors: false) says sign_in_required',
      e.code == GoogleSignIn.kSignInRequiredError,
      e.code,
    );
  }
  check(
    'signInSilently(reAuthenticate: true) gives null',
    await exampleGoogleSignIn.signInSilently(reAuthenticate: true) == null,
  );
  check(
    'signInSilently for the Drive scopes gives null',
    await exampleDriveSignIn.signInSilently() == null,
  );
  check(
    'canAccessScopes for the Drive scopes is false',
    !await exampleGoogleSignIn.canAccessScopes(driveScopes),
  );
  try {
    final granted = await exampleGoogleSignIn.requestScopes(driveScopes);
    check('requestScopes with nobody signed in throws', false, granted);
  } on GoogleSignInException catch (e) {
    check(
      'requestScopes with nobody signed in says sign_in_required',
      e.code == GoogleSignIn.kSignInRequiredError,
      e.code,
    );
  }
  final parallel = await Future.wait([
    for (var i = 0; i < 5; i++) exampleDriveSignIn.signInSilently(),
  ]);
  check('five calls at once each give null', parallel.every((a) => a == null));

  // A token the app made up: iOS only remembers it; Android asks Google
  // Play services, which may refuse it. Either way it answers in time.
  const madeUp = GoogleSignInAccount(
    email: '',
    displayName: null,
    authentication: GoogleSignInAuthentication(accessToken: 'not-a-token'),
  );
  final clearing = Stopwatch()..start();
  String? clearCode;
  try {
    await madeUp.clearAuthCache();
  } on GoogleSignInException catch (e) {
    clearCode = e.code;
  }
  clearing.stop();
  note(
    'clearAuthCache of a made-up token: '
    '${clearCode ?? 'completed'} in ${clearing.elapsedMilliseconds} ms',
  );
  check(
    Platform.isIOS
        ? 'clearAuthCache completes within 10 s'
        : 'clearAuthCache completes or says sign_in_failed, within 10 s',
    clearing.elapsed < _answerLimit &&
        (clearCode == null ||
            (Platform.isAndroid &&
                clearCode == GoogleSignIn.kSignInFailedError)),
    clearCode ?? '${clearing.elapsedMilliseconds} ms',
  );

  try {
    check(
      'signOut with nobody signed in gives null',
      await exampleGoogleSignIn.signOut() == null,
    );
  } on GoogleSignInException catch (e) {
    check('signOut with nobody signed in completes', false, e.code);
  }
  check(
    'after signOut, signInSilently gives null',
    await exampleGoogleSignIn.signInSilently() == null,
  );
  final disconnecting = Stopwatch()..start();
  try {
    final answer = await exampleGoogleSignIn.disconnect();
    disconnecting.stop();
    check(
      'disconnect with nobody signed in gives null within 10 s',
      answer == null && disconnecting.elapsed < _answerLimit,
      '${disconnecting.elapsedMilliseconds} ms',
    );
  } on GoogleSignInException catch (e) {
    check('disconnect with nobody signed in completes', false, e.code);
  }
}

/// The longest a call may take to answer in the checks: the plugin answers
/// clearAuthCache within 8 seconds and disconnect within 10 on Android.
const _answerLimit = Duration(seconds: 10);

/// Keeps a few calls in flight until the isolate goes, so that a hot
/// restart meets answers still on their way. Says every five seconds how
/// many have answered.
Future<void> _keepAsking() async {
  var answered = 0;
  var sinceSaid = Stopwatch()..start();
  while (true) {
    try {
      await Future.wait([
        exampleDriveSignIn.signInSilently(),
        exampleGoogleSignIn.canAccessScopes(driveScopes),
        exampleGoogleSignIn.signInSilently(),
      ]);
    } on GoogleSignInException catch (e) {
      _writeReport(['LOOP a call failed: ${e.code}']);
    }
    answered += 3;
    if (sinceSaid.elapsed >= const Duration(seconds: 5)) {
      _writeReport(['LOOP $answered calls answered']);
      sinceSaid = Stopwatch()..start();
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// Google's tokeninfo for [token]: the HTTP status and the JSON body.
Future<({int status, Map<String, Object?> body})> _tokenInfo(
  String token,
) async {
  final client = HttpClient();
  try {
    // The token goes in the body, not in a URL.
    final request = await client.postUrl(
      Uri.parse('https://oauth2.googleapis.com/tokeninfo'),
    );
    request.headers.contentType = ContentType(
      'application',
      'x-www-form-urlencoded',
      charset: 'utf-8',
    );
    request.write(Uri(queryParameters: {'access_token': token}).query);
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    Map<String, Object?> body = const {};
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, Object?>) body = decoded;
    } on FormatException {
      // Not JSON: the status says enough.
    }
    return (status: response.statusCode, body: body);
  } finally {
    client.close();
  }
}

/// Lists one file of the app's folder ([appData]) or of the files the app
/// made, with [token]; returns the HTTP status.
Future<int> _driveList(String token, {required bool appData}) async {
  final client = HttpClient();
  try {
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      if (appData) 'spaces': 'appDataFolder',
      'pageSize': '1',
      'fields': 'files(id)',
    });
    final request = await client.getUrl(uri);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close();
  }
}
