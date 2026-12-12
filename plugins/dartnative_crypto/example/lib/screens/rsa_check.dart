// A check of the plugin's RSA, run on the device or the simulator.
//
//   dn run --dart-define=CRYPTO_RSA_CHECK=true
//
// prints one line per check, each starting with [CryptoRsaCheck].
//
// The fixed values were made with OpenSSL 3.6 from the 2048-bit test key
// below, made for this check only: a PKCS #1 v1.5 signature and a PSS
// signature (SHA-256, 32-byte salt) of the message, and the secret sealed
// to the public key with PKCS #1 v1.5 and with OAEP (SHA-256). The plugin
// must give the same signature, open both, and accept both signatures. The
// rest are round trips with a key the plugin makes.

import 'dart:typed_data';

import 'package:dartnative_crypto/dartnative_crypto.dart';

const _testPrivateKey = '''
-----BEGIN RSA PRIVATE KEY-----
MIIEpAIBAAKCAQEAn37uO5Ca6MFYqpr1FCUWxj3Jy5TceVPp5gVvw26LbpkQoeXM
2igk6tK6Wm4MDHVfSGiGfHZmY23+gyPvlQqLHnkJ/R6QHvi6t5VYoJ8CVGBVo1mQ
3QNM+lq2q6BVC4CwrDHu4HYq0qVFPDJwikZReNc6cz6thfdkgBbkvEh5kQFPuJFn
WCIHtbc29WX1/Bx/P2gCJg4W4S5aJmtOyxVYbAqysZ+Mt6L3qSHM8rkusWaInj3P
wjCfIgg3S7cDhtCYhR5ZxX86vXquh3gneAzvVZJg5p1yyBIvjTcwbmvJD1CUkU2F
Q2vflEC7kHD27wH4fXHspn4MS5kM3Qu94CZ/3wIDAQABAoIBABxzHbeOQbOG2XQF
E/Y172wJFXe04+bYav5WtercSw69StQ2E2ZOhtdEI22B97A5N3fI/UQyMm1F74Ig
5Nlm+g3DdV6rFvYPU+7vOtHbyySV0nDCxy5FKnP1vmO6w7C7kcgFWCC9s0HDrSfh
r2VayamOaqSn53ff+xNGAiL7ooOUufiZVhHSTNipz8RRd1onqslzcT+44M9Y62gW
/rPQbcmnDAp5Bv2MRoxGOIX8NkVYlckWBh/NE6Yv9wJQSfJuefuFtnDf3XNXujP2
o/BzO555Mdb+P1+YoYiWc8AmExxmcbmA9ao9MIjXxi8whl0qcJUmMEhx+Y/Bey/g
7b5JGyECgYEA22w4ANCEz1likIYP98pA1XsglRzBnc4WeSWzpEbA45uFViN9Uxod
bX2wEbSkpKuGjgzciRC4A0x73ls0OFYWE1g3empUfdafPPRTbFDFVMjMSERIJ+jG
BQjKgMdoTwYYTL8LxnvmKGQlpY84XyT/1CiA8k2S5ld6liHOWo8ZffkCgYEAuhVa
nLn5UB83xxr/XhO/Fg4S5YsR3AJ0tuQFWLplU8n6C+O8UY9vScZA93Xc6PFyPV4C
S5o7WOIKBZXocYUTEilcYjZIQC6d1GPd6WFfx1yfMlbpMNDYE4pWbeX0jskyXXVv
AcOmPZqHSeJqW3xhaIjTQF3csdnGA8Z+Thd7QpcCgYAvazSzIF0DPmrplr9OqnvW
ZtSExQEmrEn5BmfLIas/xPVMx0CnO+aOKfJp8SL/nz3l5uumB2Hs/JNsW0NuxVPh
/FeI8f+ubjpdfuOkbdQnXXmgSHlbfpeEsQCqUe293jBULZlK3K3Bntrv64KgNSvA
Wrx7IL6VXuRUG5wvv+sfaQKBgQCwrHuWmB/0iV885A4XNSpU91HLrKltOMu1pXLK
FlcEIZ0NUtDGoydnZRrjmH0AkdUEHNCTFUFJl3sqaHUD6vP7Z1e2S5F3lor1T0gv
P+te7jqb4daPKYotq0d6Gj2Cn9X40/lsNGUO0jum05hlegdF57qivzs9hOUzSm87
F6JIywKBgQDMmIvVaq/hKeuChk4qUwEK9DJgRizXAk0mc2AdMVI3w/s4nuwCVI3V
23IqTOv8ZGLVO96/jD8CNr5kBTttrHEjLrnEDVDih9JeGsJWsfYmSwHGxp8ehNG9
Rydl1VnNyMZ7GrPfP/YIzxKogpoCVW5gUvQXWsogETzwitbOFC9pQA==
-----END RSA PRIVATE KEY-----
''';

const _testPublicKey = '''
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAn37uO5Ca6MFYqpr1FCUW
xj3Jy5TceVPp5gVvw26LbpkQoeXM2igk6tK6Wm4MDHVfSGiGfHZmY23+gyPvlQqL
HnkJ/R6QHvi6t5VYoJ8CVGBVo1mQ3QNM+lq2q6BVC4CwrDHu4HYq0qVFPDJwikZR
eNc6cz6thfdkgBbkvEh5kQFPuJFnWCIHtbc29WX1/Bx/P2gCJg4W4S5aJmtOyxVY
bAqysZ+Mt6L3qSHM8rkusWaInj3PwjCfIgg3S7cDhtCYhR5ZxX86vXquh3gneAzv
VZJg5p1yyBIvjTcwbmvJD1CUkU2FQ2vflEC7kHD27wH4fXHspn4MS5kM3Qu94CZ/
3wIDAQAB
-----END PUBLIC KEY-----
''';

const _message = 'DartNative RSA check';
const _secret = 'secret for RSA';

const _signaturePKCS1v15 =
    '976806bfff6050325ace1019041abe81db3da8b00753eea35be444e10bf76a649d56b04d954a0ccda78d1f29c3c1f8bc249bd1eefde0217de1937fc4927c75b299efcc2cca7bed1d919651f31d97929d9215f12d7fa831624ff061463ddd5ca686aa745f0b30735572b6bf7a3b78c85755fade5a2f3f6e04649b32556ea02f85f9273114de35a5c7534b456f8e48694dbe8d82d1fa29761575a466849835b44f2e3121b97247f1a45716c927e8fecdcfc6430ee6e774f7e328417b625b098322566245165eb67a2db25c31cc98f370f88bc2244d7226fda0185d72c14a4cac39ff4e205350e2e2d486adac25863b9c63bebad11cc164077709a03bff8883347f';
const _signaturePSS =
    '7a156caa9fffa47535992c24ba5301594ab995fabaab97a16600d01e101fea7f41bf098081dec957cf105f2785eb2340ceaf3f3d05e7b73181c59f5953aa8071d05e7f936ab8c63855599c3441ebedc80b37077e6a93d6010b839bfa1ba98fc91bc281a5b32a47f72232161809357fc9cfd3e13fe082a500e03f6fe5a5e901663110a4cede378dbb42abb0ded07d24e7f6cf2458aad58077b19b576c2ff61d48cda80dc41c9df49903e5d9d4c2b664404bd13a6e076375dc7dbe5c23974cd2c5ede5e4ffe625ff43075c22ccaf39732540157bba189f07ec242d60c58f4b546edcc1c9017607acbaa418283ec58df7d879a779b8c4ddaf55b1f758a6d3b3090f';
const _sealedPKCS1v15 =
    '3c8a8a68f751e52bc6032a5d996af6b6f18195df180e7384d53b0b925f24d818240cebf19d6e09a05da505a904b6e855b553c2ae0fb2ab82426e46fb083cf6e259b6db63bb68f89c67b04cb3703a3d1a817dbec66afee1f04d7faaf605da37d7283028fad4f52dc0a46d13b157743d09e4c8c2a32f85d2cd63d02d3bb7a7248e52b44e67826340acd5aef9a03882882ebcc17cfbc743c5c183bda263e21b89ec257a6f4a4fe17ea94c6c6497e6ef87e89945a672067bb53b420aa1a6d10b2ad59685482ec3dbc6b2795df7a2a1cb98bce55a3a279a91bbe45019f0b2c22cf4a6b8f380ab1791c8f12960758857fa47c90d7048a684dad590146aeac644a5d3e3';
const _sealedOAEP =
    '08437278527ba2d07de4eb43af5c780df6ed485ca48d81f20e447ae9fbcadd209ae5704af21004c7db0c0069196578ff3fb597482879b4d2e0ae22deb1f3dcc0b6279f22f064c55978ac7ad570d65b8b863e4e878b89dd3180e9108abc63762680322f66c18e12fa99b7ad59777f3c26a946e9e84e01a246d679a4642a1add40dad789c06946270e99492293de97ac6c011ec4ea99f98002e550821b5c7d80a832c3b3530c4b4a735dccf83031c4ad259e2da134c52268daf3a139caea071b74c528cc313ed51918f49aaca2598480edfa67f8b56f4700c9f4f443c4d03ab3e5d49c44454588ec772ca7732d160eeeed7941fe8d4f70fa0288617962e997d6fd';

String _toHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _hex(String hex) => Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);

Uint8List _ascii(String text) => Uint8List.fromList(text.codeUnits);

/// A verify call refuses a signature by throwing the bridge's
/// "verification error", as upstream fast_rsa does, on every platform.
Future<bool> _refused(Future<bool> Function() verify) async {
  try {
    return !await verify();
  } on Exception catch (e) {
    return '$e'.contains('verification error');
  }
}

Future<List<String>> runRsaCheck() async {
  final lines = <String>[];
  var passed = 0;
  var failed = 0;

  Future<void> check(String name, Future<bool> Function() body) async {
    try {
      if (await body()) {
        passed++;
        lines.add('PASS $name');
      } else {
        failed++;
        lines.add('FAIL $name');
      }
    } on Object catch (e) {
      failed++;
      lines.add('FAIL $name: threw $e');
    }
  }

  final message = _ascii(_message);

  await check('PKCS1v15 signature equals OpenSSL\'s', () async {
    final signature = await RSA.signPKCS1v15Bytes(
        message, RSAHash.SHA256, _testPrivateKey);
    return _toHex(signature) == _signaturePKCS1v15;
  });
  await check('PKCS1v15 accepts OpenSSL\'s signature', () async {
    return RSA.verifyPKCS1v15Bytes(
        _hex(_signaturePKCS1v15), message, RSAHash.SHA256, _testPublicKey);
  });
  await check('PSS accepts OpenSSL\'s signature', () async {
    return RSA.verifyPSSBytes(_hex(_signaturePSS), message, RSAHash.SHA256,
        SaltLength.EQUALS_HASH, _testPublicKey);
  });
  await check('PKCS1v15 opens what OpenSSL sealed', () async {
    final opened =
        await RSA.decryptPKCS1v15Bytes(_hex(_sealedPKCS1v15), _testPrivateKey);
    return String.fromCharCodes(opened) == _secret;
  });
  await check('OAEP (SHA-256) opens what OpenSSL sealed', () async {
    final opened = await RSA.decryptOAEPBytes(
        _hex(_sealedOAEP), '', RSAHash.SHA256, _testPrivateKey);
    return String.fromCharCodes(opened) == _secret;
  });
  await check('the public key from the private key equals OpenSSL\'s',
      () async {
    final public = await RSA.convertPrivateKeyToPublicKey(_testPrivateKey);
    final pkix = await RSA.convertPublicKeyToPKIX(public);
    return pkix.trim() == _testPublicKey.trim();
  });
  await check('a changed message is refused', () {
    final changed = _ascii('$_message!');
    return _refused(() => RSA.verifyPKCS1v15Bytes(
        _hex(_signaturePKCS1v15), changed, RSAHash.SHA256, _testPublicKey));
  });

  RSAKeyPair? pair;
  await check('generate a 2048-bit pair', () async {
    pair = await RSA.generate(2048);
    return pair!.privateKey.contains('PRIVATE KEY') &&
        pair!.publicKey.contains('PUBLIC KEY');
  });
  final made = pair;
  if (made != null) {
    await check('PKCS1v15 seals and opens', () async {
      final sealed = await RSA.encryptPKCS1v15(_secret, made.publicKey);
      return await RSA.decryptPKCS1v15(sealed, made.privateKey) == _secret;
    });
    await check('OAEP (SHA-256, with a label) seals and opens', () async {
      final sealed = await RSA.encryptOAEP(
          _secret, 'label', RSAHash.SHA256, made.publicKey);
      return await RSA.decryptOAEP(
              sealed, 'label', RSAHash.SHA256, made.privateKey) ==
          _secret;
    });
    await check('PSS signs and verifies', () async {
      final signature = await RSA.signPSS(
          _message, RSAHash.SHA256, SaltLength.AUTO, made.privateKey);
      return RSA.verifyPSS(signature, _message, RSAHash.SHA256,
          SaltLength.AUTO, made.publicKey);
    });
    await check('PKCS1v15 signs and verifies', () async {
      final signature =
          await RSA.signPKCS1v15(_message, RSAHash.SHA256, made.privateKey);
      return RSA.verifyPKCS1v15(
          signature, _message, RSAHash.SHA256, made.publicKey);
    });
    await check('another key\'s signature is refused', () {
      return _refused(() => RSA.verifyPKCS1v15Bytes(
          _hex(_signaturePKCS1v15), message, RSAHash.SHA256, made.publicKey));
    });
  }

  await check('a private key sealed with a password (AES-256) opens',
      () async {
    final sealed = await RSA.encryptPrivateKey(
        _testPrivateKey, 'password', PEMCipher.AES256);
    final opened = await RSA.decryptPrivateKey(sealed, 'password');
    return await RSA.convertPrivateKeyToPKCS1(opened) ==
        await RSA.convertPrivateKeyToPKCS1(_testPrivateKey);
  });
  await check('a private key goes to JWK and back', () async {
    final jwk = await RSA.convertPrivateKeyToJWK(_testPrivateKey);
    final back = await RSA.convertJWKToPrivateKey(jwk, '');
    return await RSA.convertPrivateKeyToPKCS1(back) ==
        await RSA.convertPrivateKeyToPKCS1(_testPrivateKey);
  });

  lines.add('$passed passed, $failed failed');
  return lines;
}
