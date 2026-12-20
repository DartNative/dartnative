import 'package:dartnative/dartnative.dart';

import 'dartnative_plugin_registrant.dart';
import 'screens/aes_check.dart';
import 'screens/aes_file_check.dart';
import 'screens/crypto_demo.dart';
import 'screens/kdf_check.dart';
import 'screens/kem_check.dart';
import 'screens/rsa_check.dart';

/// `--dart-define=CRYPTO_KEM_CHECK=true` runs the key-exchange check at
/// launch and prints the lines.
const _kemCheck = bool.fromEnvironment('CRYPTO_KEM_CHECK');

/// `--dart-define=CRYPTO_RSA_CHECK=true` runs the RSA check at launch and
/// prints the lines.
const _rsaCheck = bool.fromEnvironment('CRYPTO_RSA_CHECK');

/// `--dart-define=CRYPTO_AES_CHECK=true` runs the AES, PBKDF2 and digest
/// check at launch and prints the lines.
const _aesCheck = bool.fromEnvironment('CRYPTO_AES_CHECK');

/// `--dart-define=CRYPTO_KDF_CHECK=true` runs the HMAC and HKDF check at
/// launch and prints the lines.
const _kdfCheck = bool.fromEnvironment('CRYPTO_KDF_CHECK');

/// `--dart-define=CRYPTO_FILE_CHECK=true` runs the check of AES on files at
/// launch and prints the lines.
const _fileCheck = bool.fromEnvironment('CRYPTO_FILE_CHECK');

Future<void> main() async {
  DartNativePluginRegistrant.registerAll();
  if (_kemCheck) {
    for (final line in runKemCheck()) {
      debugPrint('[CryptoKemCheck] $line');
    }
  }
  if (_rsaCheck) {
    for (final line in await runRsaCheck()) {
      debugPrint('[CryptoRsaCheck] $line');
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
  if (_fileCheck) {
    for (final line in await runAesFileCheck()) {
      debugPrint('[CryptoFileCheck] $line');
    }
  }
  runApp(const CryptoDemo());
}
