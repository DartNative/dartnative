/// The chats of the WhatsApp demo. The people and what they write are
/// invented; the photos are from Unsplash, under its free license.
library;

import 'package:dartnative/dartnative.dart';

// ── Colors ────────────────────────────────────────────────────────────────────

const kWaInk = Color(0xFF0A0A0A);
const kWaGray = Color(0xFF6A6C6C);
const kWaGreen = Color(0xFF50A768);
const kWaRing = Color(0xFF65D072);
const kWaLine = Color(0xFFE5E5E5);
const kWaPaper = Color(0xFFF4F1EC);
const kWaSent = Color(0xFFE0FCD6);
const kWaSentPanel = Color(0xFFDBF3D2);
const kWaStamp = Color(0xFF596456);

// ── Icons ─────────────────────────────────────────────────────────────────────

/// The demo's own icon font (tool/generate_whatsapp_art.py draws it).
abstract final class WaIcons {
  static const _font = 'WhatsAppDemoIcons';
  static const phone = IconData(0xE001, fontFamily: _font);
  static const communities = IconData(0xE002, fontFamily: _font);
  static const chats = IconData(0xE003, fontFamily: _font);
  static const voiceCall = IconData(0xE004, fontFamily: _font);
  static const photo = IconData(0xE005, fontFamily: _font);
  static const stickerFilled = IconData(0xE006, fontFamily: _font);
  static const ticks = IconData(0xE007, fontFamily: _font);
  static const sticker = IconData(0xE008, fontFamily: _font);
  static const camera = IconData(0xE009, fontFamily: _font);
  static const mic = IconData(0xE00A, fontFamily: _font);
  static const forward = IconData(0xE00B, fontFamily: _font);
  static const plus = IconData(0xE00C, fontFamily: _font);
  static const play = IconData(0xE00D, fontFamily: _font);
  static const tailSent = IconData(0xE00E, fontFamily: _font);
  static const tailReceived = IconData(0xE00F, fontFamily: _font);
  static const select = IconData(0xE010, fontFamily: _font);
  static const readAll = IconData(0xE011, fontFamily: _font);
  static const leave = IconData(0xE012, fontFamily: _font);
  static const chatsAndroid = IconData(0xE013, fontFamily: _font);
  static const newChat = IconData(0xE014, fontFamily: _font);
  static const updates = IconData(0xE015, fontFamily: _font);
  static const tailSentAndroid = IconData(0xE016, fontFamily: _font);
  static const tailReceivedAndroid = IconData(0xE017, fontFamily: _font);
  static const communitiesAndroid = IconData(0xE018, fontFamily: _font);
  static const callAndroid = IconData(0xE019, fontFamily: _font);
  static const cameraAndroid = IconData(0xE01A, fontFamily: _font);
  static const searchAndroid = IconData(0xE01B, fontFamily: _font);
  static const archiveAndroid = IconData(0xE01C, fontFamily: _font);
  static const ticksAndroid = IconData(0xE01D, fontFamily: _font);
  static const videoAndroid = IconData(0xE01E, fontFamily: _font);
  static const stickersAndroid = IconData(0xE01F, fontFamily: _font);
  static const clipAndroid = IconData(0xE020, fontFamily: _font);
  static const sendAndroid = IconData(0xE021, fontFamily: _font);
  static const forwardAndroid = IconData(0xE022, fontFamily: _font);
}

// ── Model ─────────────────────────────────────────────────────────────────────

enum WaKind { text, link, photo, call, sticker }

class WaMessage {
  const WaMessage(this.text, this.time,
      {this.sent = false, this.kind = WaKind.text, this.day, this.photo});

  /// What it says. For a link, the title of its page; for a sticker, its
  /// emoji; for a photo, its caption.
  final String text;
  final String time;
  final bool sent;
  final WaKind kind;

  /// The day it opens, shown above it: the first message of each day has one.
  final String? day;

  /// The picture of a photo or a link.
  final String? photo;
}

class WaChat {
  WaChat({
    required this.name,
    required String photo,
    required this.time,
    required this.line,
    this.icon,
    this.unread = 0,
    this.hasStatus = false,
    this.isFavorite = false,
    this.isGroup = false,
    required List<WaMessage> messages,
  })  : photo = 'assets/whatsapp/$photo.jpg',
        messages = [...messages];

  final String name;
  final String photo;

  /// When the last message came, as the list says it.
  String time;

  /// The last message in the list, after its [icon].
  String line;
  IconData? icon;

  /// Messages not read yet. 0 once the chat has been opened.
  int unread;

  /// A green ring around the photo: this person posted an update.
  final bool hasStatus;

  /// What the filters of the list go by.
  final bool isFavorite;
  final bool isGroup;

  /// Whether [query] is in the name or in the last message.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return name.toLowerCase().contains(q) || line.toLowerCase().contains(q);
  }

  /// Oldest first.
  final List<WaMessage> messages;
}

const _preview = 'assets/whatsapp/preview.jpg';

List<WaChat> waChats() => [
      WaChat(
        name: 'Mom',
        isFavorite: true,
        photo: 'mom',
        time: '20:15',
        line: 'https://recipes.example.com/sunday-tomato-sauce',
        icon: WaIcons.ticks,
        messages: const [
          WaMessage('Are you coming for lunch on Sunday?', '16:52',
              day: 'Yesterday'),
          WaMessage('Your brother is bringing the kids', '16:52'),
          WaMessage('Of course! What are we having?', '17:20', sent: true),
          WaMessage('I have not decided yet. Any wishes?', '17:31'),
          WaMessage(
              'Then let me cook for once. Tomato sauce, roast chicken, '
              'baked potatoes',
              '17:39',
              sent: true),
          WaMessage('Dentist on Wednesday at 15:15', '10:39',
              sent: true, day: 'Today'),
          WaMessage('Sunday tomato sauce, one pot and one hour', '20:15',
              sent: true, kind: WaKind.link, photo: _preview),
        ],
      ),
      WaChat(
        name: 'Dad',
        isFavorite: true,
        photo: 'dad',
        time: '10:41',
        line: 'The ladder was behind the garage all along!',
        messages: const [
          WaMessage('Did you borrow my ladder?', '09:58', day: 'Today'),
          WaMessage('No, you had it last weekend for the gutters', '10:12',
              sent: true),
          WaMessage('The ladder was behind the garage all along!', '10:41'),
        ],
      ),
      WaChat(
        name: 'Daniel Foster',
        photo: 'daniel',
        time: '10:36',
        line: 'Voice call',
        icon: WaIcons.voiceCall,
        messages: const [
          WaMessage('Just landed in Rome, it is beautiful tonight', '22:04',
              day: 'Yesterday'),
          WaMessage('Lucky you! Call me tomorrow?', '22:10', sent: true),
          WaMessage('Voice call', '10:36',
              sent: true, kind: WaKind.call, day: 'Today'),
        ],
      ),
      WaChat(
        name: 'Aunt Grace',
        photo: 'grace',
        time: '08:58',
        line: 'Photo',
        icon: WaIcons.photo,
        unread: 2,
        hasStatus: true,
        messages: const [
          WaMessage('Good morning dear, look where we are!', '08:57',
              day: 'Today'),
          WaMessage('', '08:58',
              kind: WaKind.photo, photo: 'assets/whatsapp/hike.jpg'),
        ],
      ),
      WaChat(
        name: 'Olivia Bennett',
        photo: 'olivia',
        time: 'Yesterday',
        line: 'Good morning! Could we move the visit to Thursday? The '
            'afternoon would be best for my mother.',
        icon: WaIcons.ticks,
        messages: const [
          WaMessage(
              'Good morning! Could we move the visit to Thursday? The '
              'afternoon would be best for my mother.',
              '09:12',
              sent: true,
              day: 'Yesterday'),
        ],
      ),
      WaChat(
        name: 'Samuel Ortiz',
        photo: 'samuel',
        time: 'Sunday',
        line: 'Reacted 🙏 to "Thank you for the ride. We would have missed '
            'the train without you"',
        messages: const [
          WaMessage(
              'Thank you for the ride. We would have missed the train '
              'without you',
              '19:47',
              sent: true,
              day: 'Sunday'),
        ],
      ),
      WaChat(
        name: 'Clara Hughes',
        photo: 'clara',
        time: 'Sunday',
        line: 'No',
        messages: const [
          WaMessage('Did the parcel arrive in the end?', '11:02',
              sent: true, day: 'Sunday'),
          WaMessage('No', '11:20'),
        ],
      ),
      WaChat(
        name: 'Andrew Blake',
        photo: 'andrew',
        time: 'Saturday',
        line: 'Sticker',
        icon: WaIcons.stickerFilled,
        unread: 1,
        messages: const [
          WaMessage('I passed the exam!!', '18:30', sent: true, day: 'Saturday'),
          WaMessage('🥳', '18:31', kind: WaKind.sticker),
        ],
      ),
      WaChat(
        name: 'Nina Keller',
        photo: 'nina',
        time: 'Friday',
        line: 'Dinner is at eight, bring bread 😄',
        messages: const [
          WaMessage('Can I bring anything tonight?', '16:05',
              sent: true, day: 'Friday'),
          WaMessage('Dinner is at eight, bring bread 😄', '16:20'),
        ],
      ),
      WaChat(
        name: 'Robert Silva',
        photo: 'robert',
        time: 'Friday',
        line: 'You reacted ❤️ to "Happy birthday to the little one!"',
        messages: const [
          WaMessage('Happy birthday to the little one!', '08:15', day: 'Friday'),
        ],
      ),
      WaChat(
        name: 'Sunday Hikes',
        isGroup: true,
        photo: 'hike',
        time: 'Thursday',
        line: 'Emma: The path by the lake is open again',
        messages: const [
          WaMessage('Who is in for this Sunday?', '18:00', day: 'Thursday'),
          WaMessage('Me, if it does not rain', '18:04', sent: true),
          WaMessage('The path by the lake is open again', '18:22'),
        ],
      ),
      WaChat(
        name: 'Emma Lindqvist',
        photo: 'emma',
        time: 'Thursday',
        line: 'See you there',
        icon: WaIcons.ticks,
        messages: const [
          WaMessage('Library at six?', '14:10', day: 'Thursday'),
          WaMessage('See you there', '14:12', sent: true),
        ],
      ),
      WaChat(
        name: 'Green Park Vets',
        photo: 'vet',
        time: 'Wednesday',
        line: 'Biscuit is ready to be picked up. He was a very good boy!',
        messages: const [
          WaMessage('Biscuit is ready to be picked up. He was a very good boy!',
              '12:40',
              day: 'Wednesday'),
        ],
      ),
      WaChat(
        name: 'Leo Marchetti',
        photo: 'leo',
        time: 'Tuesday',
        line: 'Voice call',
        icon: WaIcons.voiceCall,
        messages: const [
          WaMessage('Voice call', '21:03',
              sent: true, kind: WaKind.call, day: 'Tuesday'),
        ],
      ),
    ];
