/// Encrypted push: make a key, encrypt a text, decrypt it here, then send it
/// to this phone as a real push and see it decrypted in the notification.
import 'package:dartnative/dartnative.dart';
import 'package:dartnative_firebase/dartnative_firebase.dart';
import 'package:dartnative_notifications/dartnative_notifications.dart';

import '../push_message.dart';
import 'home/demo_ui.dart';

class EncryptedPushDemo extends StatefulWidget {
  const EncryptedPushDemo({super.key});

  @override
  State<EncryptedPushDemo> createState() => _EncryptedPushDemoState();
}

class _EncryptedPushDemoState extends State<EncryptedPushDemo> {
  final _text = TextEditingController(text: 'See you at 5?');
  String? _sealed;
  String? _opened;
  String? _status;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _encrypt() async {
    var sealed = await sealMessage(_text.text);
    if (sealed == null) {
      await makeMessageKey();
      sealed = await sealMessage(_text.text);
    }
    if (!mounted) return;
    setState(() {
      _sealed = sealed;
      _opened = null;
      _status = null;
    });
  }

  Future<void> _decrypt() async {
    final text = await openMessage({'message': _sealed});
    if (mounted) setState(() => _opened = text ?? 'Not decrypted');
  }

  Future<void> _copyCommand() async {
    try {
      await DartNativeNotifications.requestPermission();
      final token = await FirebaseMessaging.getToken();
      final command = 'dn pub run scripts/send_push.dart '
          '--account <service-account.json> --token $token --message $_sealed';
      Clipboard.setData(ClipboardData(text: command));
      print(command);
      if (mounted) setState(() => _status = 'Copied. Close the app, then run it.');
    } catch (e) {
      if (mounted) setState(() => _status = 'No push token: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sealed = _sealed;
    return Scaffold(
      backgroundColor: kHomeBg,
      appBar: AppBar(title: const Text('Encrypted push')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const _Step('1 · Encrypt a message',
              'The key stays in the phone\'s secure storage.'),
          TextField(
            controller: _text,
            decoration: const InputDecoration(hintText: 'Your message'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _encrypt, child: const Text('Encrypt')),
          if (sealed != null) ...[
            const SizedBox(height: 12),
            _Result(sealed),
            const SizedBox(height: 32),
            const _Step('2 · Decrypt it here',
                'The same function runs when a push arrives.'),
            ElevatedButton(onPressed: _decrypt, child: const Text('Decrypt')),
            if (_opened != null) ...[
              const SizedBox(height: 12),
              _Result(_opened!),
            ],
            const SizedBox(height: 32),
            const _Step('3 · Send it as a real push',
                'Copy the command and run it on your computer. The README says '
                    'which file it needs.'),
            ElevatedButton(
                onPressed: _copyCommand, child: const Text('Copy the command')),
            if (_status != null) ...[
              const SizedBox(height: 12),
              _Result(_status!),
            ],
          ],
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.title, this.body);
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    color: kTextPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(body, style: TextStyle(color: kTextSecondary, fontSize: 13)),
          ],
        ),
      );
}

class _Result extends StatelessWidget {
  const _Result(this.value);
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: kRowBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(value, style: TextStyle(color: kTextSecondary, fontSize: 13)),
      );
}
