/// Google sign-in for the example, with dartnative_social_sign_in, and the
/// token function dartnative_google_drive asks for.
///
/// The OAuth client IDs come from the command line, never from a file of
/// the example:
///
/// ```sh
/// dn run --dart-define=GOOGLE_IOS_CLIENT_ID=<your iOS client ID> \
///        --dart-define=GOOGLE_SERVER_CLIENT_ID=<your web client ID>
/// ```
///
/// iOS needs the first, and its reversed form in `ios/Secrets.xcconfig`;
/// Android needs the second. The README says how to make them.
library;

import 'dart:io';

import 'package:dartnative_google_drive/dartnative_google_drive.dart';
import 'package:dartnative_social_sign_in/social_sign_in.dart';

/// The iOS OAuth client ID.
const String iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

/// The web OAuth client ID, which Android's sign-in takes.
const String serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

/// The sign-in that asks for the scope of [root].
GoogleSignIn googleFor(GoogleDriveRoot root) => GoogleSignIn(
  clientId: iosClientId,
  serverClientId: serverClientId,
  scopes: [root.scope],
);

/// The define this platform's sign-in still needs, or null when it has it.
String? missingClientId() {
  if (Platform.isIOS && iosClientId.isEmpty) return 'GOOGLE_IOS_CLIENT_ID';
  if (Platform.isAndroid && serverClientId.isEmpty) {
    return 'GOOGLE_SERVER_CLIENT_ID';
  }
  return null;
}

/// Signs the user in, from a tap, and asks for the scope of [root]: only
/// Google's consent when someone is signed in already, the account picker
/// first otherwise. Returns whether the scope is granted; null when the user
/// closed Google's screen.
Future<bool?> signInForDrive(GoogleDriveRoot root) async {
  final google = googleFor(root);
  try {
    return await google.requestScopes([root.scope]);
  } on GoogleSignInException catch (e) {
    if (e.code != GoogleSignIn.kSignInRequiredError) rethrow;
  }
  final account = await google.signIn();
  if (account == null) return null;
  return google.canAccessScopes([root.scope]);
}

/// The token function a GoogleDrive asks for its access token, as the
/// sign-in plugin's README gives it. It never shows a screen.
class DriveToken {
  DriveToken(this.google);

  /// The sign-in whose scopes the token must carry.
  final GoogleSignIn google;

  GoogleSignInAccount? _account;

  /// With [refresh], Drive refused the last token: get a new one.
  Future<String?> call({required bool refresh}) async {
    if (refresh) await _account?.clearAuthCache();
    try {
      _account = await google.signInSilently(suppressErrors: false);
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignIn.kSignInRequiredError) rethrow;
      _account = null; // nobody signed in, or Drive not granted
    }
    return _account?.authentication.accessToken;
  }
}
