/// DartNative tutorial: notifications, local and push.
///
/// - lib/screens/notifications_demo.dart has permission, a local alert, the
///   chat-style banner, the push token and the messages that arrive while the
///   app is open.
/// - lib/screens/encrypted_push.dart encrypts a message, decrypts it, and
///   sends it to this phone as a real push.
/// - lib/push_message.dart has the decryption that the app, the iOS extension
///   and the Android handler share.
///
/// The local notifications and the decryption on screen run with no setup.
/// Real pushes need your own Firebase project: see README.md.

import 'package:dartnative/dartnative.dart';
import 'package:dartnative_firebase/dartnative_firebase.dart';
import 'package:dartnative_notifications/dartnative_notifications.dart';

import 'dartnative_plugin_registrant.dart';
import 'push_message.dart';
import 'screens/encrypted_push.dart';
import 'screens/home/demo_ui.dart';
import 'screens/notifications_demo.dart';

/// iOS: the notification service extension (ios/NotificationServiceExt)
/// starts this for a push, before it shows, with the app closed too.
@pragma('vm:entry-point')
void notificationServiceMain() {
  DartNativePluginRegistrant.registerAll();
  runNotificationService((request) async {
    final text = await openMessage(request.payload);
    if (text == null) return null; // show the push as it came
    return NotificationContent(body: text);
  });
}

/// Android: runs for each data message while the app is not on screen.
@pragma('vm:entry-point')
Future<void> onPush(RemoteMessage message) async {
  DartNativePluginRegistrant.registerAll();
  final text = await openMessage(message.data);
  DartNativeNotifications.show(
    id: message.data['id'] ?? message.messageId,
    title: message.data['sender'] ?? 'New message',
    body: text ?? 'New message',
  );
}

Future<void> main() async {
  DartNativePluginRegistrant.registerAll();
  // Light look (white background), matching the site's light styling.
  playgroundPalette = kLightPalette;
  // Firebase loads its symbols + inits the default app from the platform
  // config (GoogleService-Info.plist / google-services.json), then
  // installs the FCM delegate — done in main() so the token is ready
  // before any screen asks for it.
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.setup();
    FirebaseMessaging.onBackgroundMessage(onPush);
  } catch (e) {
    print('Firebase init failed — continuing without push: $e');
  }
  try {
    DartNativeNotifications.setup(onTap: (payload) {
      // A tapped notification lands here — route on the payload.
      print('notification tapped: $payload');
    });
  } catch (e) {
    print('Notifications init failed: $e');
  }
  runApp(const HomeScreen());
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kHomeBg,
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DemoRow(
            icon: MaterialIcons.notifications,
            tint: const Color(0xFFFF3B30),
            title: 'Local and push',
            tagline: 'Permission, alerts, chat banners and the push token',
            onTap: (context) => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsDemo()),
            ),
          ),
          DemoRow(
            icon: MaterialIcons.lock,
            tint: const Color(0xFF34C759),
            title: 'Encrypted push',
            tagline: 'Decrypted in Dart before the notification shows',
            onTap: (context) => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EncryptedPushDemo()),
            ),
          ),
        ],
      ),
    );
  }
}
