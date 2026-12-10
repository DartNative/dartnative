import 'dart:io' show Platform;

import 'package:dartnative/dartnative.dart';

import 'dartnative_plugin_registrant.dart';
import 'screens/aes_check.dart';
import 'screens/crypto_demo.dart';
import 'screens/kdf_check.dart';
import 'screens/kem_check.dart';

/// `--dart-define=CRYPTO_KEM_CHECK=true` runs the key-exchange check at
/// launch, then says what RSA does on this platform, and prints the lines.
const _kemCheck = bool.fromEnvironment('CRYPTO_KEM_CHECK');

/// `--dart-define=CRYPTO_AES_CHECK=true` runs the AES, PBKDF2 and digest
/// check at launch and prints the lines.
const _aesCheck = bool.fromEnvironment('CRYPTO_AES_CHECK');

/// `--dart-define=CRYPTO_KDF_CHECK=true` runs the HMAC and HKDF check at
/// launch and prints the lines.
const _kdfCheck = bool.fromEnvironment('CRYPTO_KDF_CHECK');

Future<void> main() async {
  DartNativePluginRegistrant.registerAll();
  if (_kemCheck) {
    final lines = [
      ...runKemCheck(),
      ...await runRsaCheck(isIOS: Platform.isIOS),
    ];
    for (final line in lines) {
      debugPrint('[CryptoKemCheck] $line');
    }
  }
  if (_aesCheck) {
    for (final line in await runAesCheck()) {
      debugPrint('[CryptoAesCheck] $line');
    }
  }
  if (_kdfCheck) {
    for (final line in await runKdfCheck()) {
      debugPrint('[CryptoKdfCheck] $line');
    }
  }
  runApp(const CryptoDemo());
}
