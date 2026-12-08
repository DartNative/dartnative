/// Social sign-in demo.
///
/// Showcases dartnative_social_sign_in:
///   - Sign in with Apple (ASAuthorizationController via FFI)
///   - Sign in with Google (GIDSignIn via FFI)
///   - Tokens for Google APIs (Drive): signInSilently, requestScopes,
///     clearAuthCache, signOut, disconnect, and a check against Google
///     (google_auth_check.dart)
///
/// Requires:
///   • "Sign in with Apple" capability enabled in Runner.xcodeproj
///   • For Google on iOS: the iOS client ID (--dart-define=GOOGLE_IOS_CLIENT_ID,
///     or GIDClientID / GoogleService-Info.plist) and its reversed form as a
///     URL scheme (ios/Secrets.xcconfig, see README.md)
///
/// The demo handles missing configuration gracefully: buttons are shown,
/// and auth errors are displayed inline. See README.md for the setup matrix.
///
library;

import 'dart:io' show Platform;

import 'package:dartnative/dartnative.dart';
import 'package:dartnative_social_sign_in/social_sign_in.dart';

import 'google_auth_check.dart';

// ── Palette ───────────────────────────────────────────────────────────────────
//
// Dark colours used by this single-screen example.

const _kHomeBg = Color(0xFF000000);
const _kBarBg = Color(0xFF1C1C1E);
const _kRowBg = Color(0xFF1C1C1E);
const _kChipBg = Color(0xFF3A3A3C);
const _kTextPrimary = Color(0xFFFFFFFF);
const _kTextSecondary = Color(0xFF8E8E93);
const _kTextTertiary = Color(0xFF636366);

class SocialSignInDemoApp extends StatelessWidget {
  const SocialSignInDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return App(
      title: 'dartnative_social_sign_in',
      theme: ThemeData.dark(),
      home: const SocialSignInDemo(),
    );
  }
}

class SocialSignInDemo extends StatefulWidget {
  const SocialSignInDemo({super.key});

  @override
  State<SocialSignInDemo> createState() => _SocialSignInDemoState();
}

class _SocialSignInDemoState extends State<SocialSignInDemo> {
  // ── Apple state ───────────────────────────────────────────────────────────
  String _appleStatus = 'Not signed in';
  String? _appleIdToken;
  String? _appleGivenName;
  String? _appleEmail;
  bool _appleLoading = false;

  // ── Google state ──────────────────────────────────────────────────────────
  String _googleStatus = 'Not signed in';
  String? _googleIdToken;
  String? _googleDisplayName;
  String? _googleEmail;
  bool _googleLoading = false;

  // ── Google APIs state ─────────────────────────────────────────────────────
  // Shows whether a token is there, never the token.
  String _apiStatus = 'No token yet';
  Map<String, String> _apiRows = const {};
  bool _apiBusy = false;
  GoogleSignInAccount? _apiAccount;
  String _checkLog = '';

  @override
  void initState() {
    super.initState();
    // `dn run --dart-define=GOOGLE_AUTH_CHECK=true` runs the check at launch,
    // for a run nobody is tapping.
    if (const bool.fromEnvironment('GOOGLE_AUTH_CHECK')) _runCheck();
  }

  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _signInWithApple() async {
    if (!Platform.isIOS) {
      setState(() => _appleStatus =
          'Sign in with Apple: iOS only (not supported on ${Platform.operatingSystem})');
      return;
    }
    setState(() {
      _appleLoading = true;
      _appleStatus = 'Waiting for Apple…';
    });
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      if (!mounted) return;
      setState(() {
        _appleStatus = 'Signed in ✓';
        _appleIdToken = _truncate(credential.identityToken);
        _appleGivenName = credential.givenName;
        _appleEmail = credential.email;
      });
    } on SignInWithAppleAuthorizationException catch (e) {
      if (!mounted) return;
      setState(() {
        _appleStatus = e.code == AuthorizationErrorCode.canceled
            ? 'Canceled by user'
            : 'Auth error: ${e.message}';
      });
    } catch (e) {
      if (mounted) setState(() => _appleStatus = 'Error: $e');
    } finally {
      if (mounted) setState(() => _appleLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _googleStatus = 'Waiting for Google…';
    });
    try {
      // Android: serverClientId (web OAuth 2.0 client ID) is required by
      // Credential Manager. iOS: the iOS client ID, or GIDClientID /
      // GoogleService-Info.plist when it is not passed. Pass them via:
      //   dn run --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client ID> \
      //          --dart-define=GOOGLE_IOS_CLIENT_ID=<iOS client ID>
      final account = await exampleGoogleSignIn.signIn();
      if (!mounted) return;
      if (account == null) {
        setState(() => _googleStatus = 'Canceled by user');
        return;
      }
      setState(() {
        _googleStatus = 'Signed in ✓';
        _googleIdToken = _truncate(account.authentication.idToken);
        _googleDisplayName = account.displayName;
        _googleEmail = account.email;
      });
    } on GoogleSignInException catch (e) {
      if (mounted) setState(() => _googleStatus = 'Error: ${e.message}');
    } catch (e) {
      if (mounted) setState(() => _googleStatus = 'Error: $e');
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  // ── Google APIs ───────────────────────────────────────────────────────────

  /// Runs [body] with the API buttons disabled, and shows what it says.
  Future<void> _api(String waiting, Future<String> Function() body) async {
    setState(() {
      _apiBusy = true;
      _apiStatus = waiting;
    });
    try {
      final status = await body();
      if (mounted) setState(() => _apiStatus = status);
    } on GoogleSignInException catch (e) {
      if (mounted) setState(() => _apiStatus = 'Error (${e.code}): ${e.message}');
    } catch (e) {
      if (mounted) setState(() => _apiStatus = 'Error: $e');
    } finally {
      if (mounted) setState(() => _apiBusy = false);
    }
  }

  void _showAccount(GoogleSignInAccount? account) {
    _apiAccount = account;
    final token = account?.authentication.accessToken;
    _apiRows = {
      if (account != null) 'Email:': account.email.isEmpty ? 'none' : 'present',
      'Token:': token == null ? 'none' : 'present (${token.length} characters)',
      if (account != null)
        'ID token:': account.authentication.idToken == null ? 'none' : 'present',
    };
  }

  /// Signs in and asks for the Drive scopes in the same step.
  Future<void> _signInForDrive() => _api('Waiting for Google…', () async {
    final account = await exampleDriveSignIn.signIn();
    if (account == null) return 'Canceled by user';
    final granted = await exampleGoogleSignIn.canAccessScopes(driveScopes);
    setState(() => _showAccount(account));
    return granted ? 'Signed in, Drive granted ✓' : 'Signed in, Drive not granted';
  });

  /// Asks the signed-in user for the Drive scopes.
  Future<void> _askForDrive() => _api('Waiting for Google…', () async {
    final granted = await exampleGoogleSignIn.requestScopes(driveScopes);
    return granted ? 'Drive granted ✓' : 'Drive not granted';
  });

  /// A token for the Drive scopes, without a screen.
  Future<void> _tokenWithoutScreen() => _api('Asking…', () async {
    final account = await exampleDriveSignIn.signInSilently(
      suppressErrors: false,
    );
    setState(() => _showAccount(account));
    return account == null ? 'No account' : 'Token without a screen ✓';
  });

  /// Drops the token held, then asks for a new one.
  Future<void> _newToken() => _api('Asking…', () async {
    final before = _apiAccount?.authentication.accessToken;
    await _apiAccount?.clearAuthCache();
    final account = await exampleDriveSignIn.signInSilently(
      suppressErrors: false,
    );
    setState(() => _showAccount(account));
    final after = account?.authentication.accessToken;
    if (after == null) return 'No token';
    return after != before ? 'A new token ✓' : 'The same token as before';
  });

  Future<void> _signOutGoogle() => _api('Signing out…', () async {
    await exampleGoogleSignIn.signOut();
    setState(() => _showAccount(null));
    return 'Signed out';
  });

  Future<void> _disconnectGoogle() => _api('Disconnecting…', () async {
    await exampleGoogleSignIn.disconnect();
    setState(() => _showAccount(null));
    return 'Disconnected';
  });

  /// Runs the check against Google (google_auth_check.dart).
  Future<void> _runCheck() => _api('Checking…', () async {
    final lines = await runGoogleAuthCheck();
    for (final line in lines) {
      dnLog('[GoogleAuthCheck] $line');
    }
    setState(() => _checkLog = lines.join('\n'));
    return lines.last;
  });

  /// Whether a token is there and how long it is: never any of the token.
  String? _truncate(String? s) {
    if (s == null || s.isEmpty) return null;
    return 'present (${s.length} characters)';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kHomeBg,
      extendBodyBehindAppBar: isIOS26,
      appBar: AppBar(
        title: const Text(
          'Social Sign-In',
          style: TextStyle(
            color: _kTextPrimary,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: _kBarBg,
      ),
      body: Container(
        color: _kHomeBg,
        child: ListView(
          padding: EdgeInsets.fromLTRB(24,
              isIOS26 ? MediaQuery.paddingOf(context).top + 64 : 24, 24, 24),
          children: [
            // ─── Apple ─────────────────────────────────────────────────────
            _SectionHeader(
                'Sign in with Apple (FFI → ASAuthorizationController)'),
            const SizedBox(height: 8),
            const Text(
              'Requires "Sign in with Apple" capability in Xcode.\n'
              'To enable: open Runner.xcworkspace → select the Runner target → '
              'Signing & Capabilities tab → tap + Capability → '
              'add "Sign in with Apple". Without it tapping the button returns error 1000.',
              style: TextStyle(color: _kTextTertiary, fontSize: 12),
            ),
            const SizedBox(height: 16),
            _VariantLabel('Native Button widget'),
            const SizedBox(height: 6),
            _NativeSignInButton(
              label: 'Sign in with Apple',
              assetIcon: 'assets/apple-logo.png',
              tintIcon: true,
              isLoading: _appleLoading,
              onTap: _signInWithApple,
            ),
            const SizedBox(height: 10),
            _VariantLabel('GestureDetector + Container'),
            const SizedBox(height: 6),
            _SignInButton(
              label: 'Sign in with Apple',
              assetIcon: 'assets/apple-logo.png',
              tintIcon: true,
              isLoading: _appleLoading,
              onTap: _signInWithApple,
            ),
            const SizedBox(height: 16),
            _ResultCard(
              status: _appleStatus,
              rows: {
                if (_appleGivenName != null) 'Name:': 'present',
                if (_appleEmail != null) 'Email:': 'present',
                'ID token:': ?_appleIdToken,
              },
            ),
            const SizedBox(height: 32),

            // ─── Google ────────────────────────────────────────────────────
            _SectionHeader(
                'Sign in with Google (FFI → GIDSignIn / Credential Manager)'),
            const SizedBox(height: 8),
            const Text(
              'iOS: requires the iOS client ID (--dart-define=GOOGLE_IOS_CLIENT_ID=…, '
              'or GoogleService-Info.plist) and its reversed form as a URL scheme '
              '(ios/Secrets.xcconfig).\n'
              'Android: requires the WEB OAuth 2.0 client ID. Pass it via\n'
              '  dn run --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client ID>',
              style: TextStyle(color: _kTextTertiary, fontSize: 12),
            ),
            const SizedBox(height: 16),
            _VariantLabel('Native Button widget'),
            const SizedBox(height: 6),
            _NativeSignInButton(
              label: 'Sign in with Google',
              assetIcon: 'assets/google-logo.png',
              tintIcon: false,
              isLoading: _googleLoading,
              onTap: _signInWithGoogle,
            ),
            const SizedBox(height: 10),
            _VariantLabel('GestureDetector + Container'),
            const SizedBox(height: 6),
            _SignInButton(
              label: 'Sign in with Google',
              assetIcon: 'assets/google-logo.png',
              tintIcon: false,
              isLoading: _googleLoading,
              onTap: _signInWithGoogle,
            ),
            const SizedBox(height: 16),
            _ResultCard(
              status: _googleStatus,
              rows: {
                if (_googleDisplayName != null) 'Name:': 'present',
                if (_googleEmail != null) 'Email:': 'present',
                'ID token:': ?_googleIdToken,
              },
            ),
            const SizedBox(height: 32),

            // ─── Google APIs ───────────────────────────────────────────────
            _SectionHeader('Tokens for Google APIs (Drive)'),
            const SizedBox(height: 8),
            const Text(
              'The Drive scopes an app needs for its own folder and files. '
              '"Sign in for Drive" asks for them; "Token without a screen" is '
              'what a backup calls, also after the app restarts.',
              style: TextStyle(color: _kTextTertiary, fontSize: 12),
            ),
            const SizedBox(height: 16),
            _ActionButton('Sign in for Drive', _apiBusy ? null : _signInForDrive),
            _ActionButton('Ask for Drive access', _apiBusy ? null : _askForDrive),
            _ActionButton(
              'Token without a screen',
              _apiBusy ? null : _tokenWithoutScreen,
            ),
            _ActionButton('New token', _apiBusy ? null : _newToken),
            _ActionButton('Sign out', _apiBusy ? null : _signOutGoogle),
            _ActionButton('Disconnect', _apiBusy ? null : _disconnectGoogle),
            _ActionButton('Run the check', _apiBusy ? null : _runCheck),
            const SizedBox(height: 16),
            _ResultCard(
              status: _apiStatus,
              rows: {
                ..._apiRows,
                if (_checkLog.isNotEmpty) 'Check:': _checkLog,
              },
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: _kTextTertiary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _SignInButton extends StatelessWidget {
  const _SignInButton({
    required this.label,
    required this.assetIcon,
    required this.tintIcon,
    required this.isLoading,
    required this.onTap,
  });

  final String label;
  final String assetIcon;
  final bool tintIcon;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFF0169FF),
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
        child: Row(
          children: [
            const SizedBox(width: 14),
            Image(
              image: AssetImage(assetIcon),
              width: 23,
              height: 23,
              color: tintIcon ? Colors.white : null,
            ),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 34),
          ],
        ),
      ),
    );
  }
}

class _NativeSignInButton extends StatelessWidget {
  const _NativeSignInButton({
    required this.label,
    required this.assetIcon,
    required this.tintIcon,
    required this.isLoading,
    required this.onTap,
  });

  final String label;
  final String assetIcon;
  final bool tintIcon;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Button(
      title: label,
      imageAsset: assetIcon,
      foregroundColor: Colors.white,
      color: const Color(0xFF0169FF),
      shape: const StadiumBorder(),
      height: 44,
      fontSize: 15,
      fontWeight: FontWeight.bold,
      imageSize: 23,
      onPressed: isLoading ? null : onTap,
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton(this.label, this.onPressed);

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Button(
        title: label,
        foregroundColor: Colors.white,
        color: _kChipBg,
        shape: const StadiumBorder(),
        height: 40,
        fontSize: 14,
        onPressed: onPressed,
      ),
    );
  }
}

class _VariantLabel extends StatelessWidget {
  const _VariantLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: _kTextTertiary,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.3,
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.status, required this.rows});

  final String status;
  final Map<String, String> rows;

  Color get _statusColor {
    if (status.contains('✓')) return const Color(0xFF30D158);
    if (status.contains('Error') || status.contains('error')) {
      return const Color(0xFFFF453A);
    }
    return _kTextSecondary;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kRowBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            status,
            style: TextStyle(
              color: _statusColor,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (rows.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(color: _kChipBg, height: 1),
            const SizedBox(height: 10),
            ...rows.entries.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 80,
                      child: Text(
                        e.key,
                        style: const TextStyle(
                          color: _kTextTertiary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Text(
                        e.value,
                        style: const TextStyle(
                          color: _kTextPrimary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
