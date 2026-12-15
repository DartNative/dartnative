/// What the app, the iOS extension and the Android handler share: the key,
/// and how a push's text is encrypted and decrypted.
/// https://dartnative.com/docs/guides/push-notifications explains it.
import 'dart:convert';

import 'package:dartnative_crypto/dartnative_crypto.dart';
import 'package:dartnative_secure_storage/dartnative_secure_storage.dart';

// On iOS the app and the extension have the same Keychain Sharing group, so
// the extension reads what the app saves here.
const pushKeys = SecureStorage();

/// Makes a new key and saves it. In a real app the sender has the same key,
/// for example from a key exchange.
Future<void> makeMessageKey() async {
  final key = await AES.generateSecretKey(256);
  await pushKeys.write(key: 'message_key', value: base64Encode(key));
}

/// [text] encrypted with the saved key, as base64: what the sender puts in a
/// push's `message`. Null when there is no key yet.
Future<String?> sealMessage(String text) async {
  final key = await pushKeys.read(key: 'message_key');
  if (key == null) return null;
  final sealed = await AES.encrypt(utf8.encode(text), base64Decode(key));
  return base64Encode(sealed);
}

/// The text of a push, or null when we can't read it.
Future<String?> openMessage(Map<String, Object?> data) async {
  try {
    final sealed = data['message'];
    final key = await pushKeys.read(key: 'message_key');
    if (sealed is! String || key == null) return null;
    final bytes = await AES.decrypt(base64Decode(sealed), base64Decode(key));
    return utf8.decode(bytes);
  } catch (e) {
    print('push not decrypted: $e');
    return null; // the general alert shows instead
  }
}
