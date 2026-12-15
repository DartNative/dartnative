// Sends an encrypted message to a phone as a real push, through Firebase.
// Run it on your computer; the app's "Encrypted push" screen copies the
// whole command:
//
//   dn pub run scripts/send_push.dart \
//     --account ~/keys/service-account.json --token <token> --message <text>
//
// The service account file comes from the Firebase console: Project
// settings, Service accounts, Generate new private key. It can send pushes
// to all your users, so keep it out of the project and never commit it.
import 'dart:convert';
import 'dart:io';

import 'package:googleapis_auth/auth_io.dart';

Future<void> main(List<String> args) async {
  String option(String name) {
    final i = args.indexOf('--$name');
    if (i < 0 || i + 1 >= args.length) {
      stderr.writeln('Missing --$name. Copy the command from the app.');
      exit(64);
    }
    return args[i + 1];
  }

  final account = jsonDecode(File(option('account')).readAsStringSync())
      as Map<String, Object?>;
  final push = {
    'message': {
      'token': option('token'),
      // Both platforms: the encrypted text. Android gets only this part.
      'data': {
        'id': '${DateTime.now().millisecondsSinceEpoch}',
        'sender': 'Ada',
        'message': option('message'),
      },
      'android': {'priority': 'high'},
      // iOS: the general alert, and the key that starts the extension.
      'apns': {
        'payload': {
          'aps': {
            'alert': {'title': 'Ada', 'body': 'New message'},
            'sound': 'default',
            'mutable-content': 1,
          },
        },
      },
    },
  };

  final client = await clientViaServiceAccount(
    ServiceAccountCredentials.fromJson(account),
    ['https://www.googleapis.com/auth/firebase.messaging'],
  );
  final answer = await client.post(
    Uri.parse('https://fcm.googleapis.com/v1/projects/'
        '${account['project_id']}/messages:send'),
    headers: {'content-type': 'application/json'},
    body: jsonEncode(push),
  );
  client.close();
  if (answer.statusCode == 200) {
    print('Sent. The phone shows the decrypted text.');
  } else {
    stderr.writeln('Firebase refused it (${answer.statusCode}): ${answer.body}');
    exitCode = 1;
  }
}
