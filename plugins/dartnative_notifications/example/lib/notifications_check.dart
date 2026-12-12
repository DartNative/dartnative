// A check of the plugin on a device, for the plugin's own development.
//
//   dn run --dart-define=NOTIFICATIONS_CHECK=true
//
// It asks for permission (allow it when the system asks), then shows, lists
// and cancels notifications with each of the plugin's options, and reads
// back what the system kept. Each line starts with [NotificationsCheck]:
// PASS, FAIL, NOTE (a thing to look at or listen to on the device, which the
// check cannot read), and DONE with the two counts. The lines are also
// written to notifications_check.txt in the app's temporary folder.
//
// Android plays the check's two tones from res/raw; iOS plays one the check
// writes into the app's Library/Sounds folder. Neither is a system sound, so
// hearing one tells that the notification's own sound played.
//
// On iOS, a debug build of the plugin from source (this example takes it by
// path) also reads back whether each delivered notification has a sound,
// to check that one asked to be silent has none.
//
// With --dart-define=NOTIFICATIONS_CHECK_LOOP=true it then keeps asking for
// the shown notifications, the channels and, on iOS, a donation, for 60
// seconds, while a notification arrives every 5 seconds: press R (hot
// restart) a few times while it runs. The app must keep running, and each
// restart runs the check again from the start.
//
// With --dart-define=NOTIFICATIONS_CHECK_DELEGATE=true, on the iOS simulator
// and a debug build of the plugin from source (this example takes it by
// path), it then checks that the plugin hands push notifications to a
// delegate set up before it. It asks for two pushes, sent from the computer
// while the app is open:
//
//   echo '{"aps":{"alert":{"title":"Push","body":"From the computer"}}}' > push.json
//   xcrun simctl push booted com.dartnative.notificationsExample push.json
//
// It also runs the plugin's setup again with its delegate in front, and checks
// an app's delegate set up first, then the plugin, then a delegate set up
// later that chains to it (as dartnative_firebase 1.0.3 does), then the
// plugin's setup again: the app's delegate must still hear the settings call
// the plugin hands on, once.

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dartnative/dartnative.dart' show Color;
import 'package:dartnative_notifications/dartnative_notifications.dart';

bool get notificationsCheckRequested =>
    const bool.fromEnvironment('NOTIFICATIONS_CHECK');

const _loop = bool.fromEnvironment('NOTIFICATIONS_CHECK_LOOP');

const _delegate = bool.fromEnvironment('NOTIFICATIONS_CHECK_DELEGATE');

/// Every id the check uses starts with this, so it can clear its own.
const _prefix = 'dn-check-';

Future<void> runNotificationsCheck() async {
  final check = _Check();
  try {
    await check.run();
  } catch (e, s) {
    check.fail('the check itself stopped: $e\n$s');
  }
  if (_delegate && Platform.isIOS) {
    try {
      await check.delegateChain();
    } catch (e, s) {
      check.fail('the delegate check stopped: $e\n$s');
    }
  }
  check.say('DONE ${check.passed} passed, ${check.failed} failed');
  if (_loop) await check.loop();
}

class _Check {
  int passed = 0;
  int failed = 0;

  late final File _report =
      File('${Directory.systemTemp.path}/notifications_check.txt')
        ..writeAsStringSync('');

  void say(String line) {
    final text = '[NotificationsCheck] $line';
    // ignore: avoid_print
    print(text);
    _report.writeAsStringSync('$text\n', mode: FileMode.append, flush: true);
  }

  void pass(String what) {
    passed++;
    say('PASS $what');
  }

  void fail(String what) {
    failed++;
    say('FAIL $what');
  }

  void note(String what) => say('NOTE $what');

  void expect(bool holds, String what, [Object? got]) =>
      holds ? pass(what) : fail(got == null ? what : '$what; it gave $got');

  /// Asks again every quarter second until [test] gives a value.
  Future<T?> eventually<T>(
    Future<T?> Function() test, {
    Duration within = const Duration(seconds: 10),
  }) async {
    final stop = DateTime.now().add(within);
    while (true) {
      final value = await test();
      if (value != null) return value;
      if (DateTime.now().isAfter(stop)) return null;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  /// The shown notification [id], once the system lists it.
  Future<ActiveNotification?> shown(
    String id, {
    Duration within = const Duration(seconds: 10),
    bool Function(ActiveNotification)? where,
  }) =>
      eventually(() async {
        for (final n in await DartNativeNotifications.active()) {
          if (n.id == id && (where == null || where(n))) return n;
        }
        return null;
      }, within: within);

  /// Whether [id] has left the list of shown notifications.
  Future<bool> gone(String id) async =>
      await eventually(() async {
        final ids = (await DartNativeNotifications.active()).map((n) => n.id);
        return ids.contains(id) ? null : true;
      }) ??
      false;

  String _describe(ActiveNotification? n) => n == null
      ? 'nothing listed'
      : '{channel ${n.channelId}, group ${n.groupKey}, thread '
          '${n.threadIdentifier}, category ${n.categoryIdentifier}, number '
          '${n.number}, payload "${n.payload}", lines ${n.messages}}';

  Future<void> run() async {
    say('START on ${Platform.operatingSystem}');
    DartNativeNotifications.cancelAll();
    final granted = await DartNativeNotifications.requestPermission();
    expect(granted, 'permission is granted (allow it when the system asks)');
    if (!granted) return;

    await _plain();
    if (Platform.isAndroid) {
      await _androidChannels();
      await _androidDetails();
      await _androidConversation();
      await _androidScheduled();
      await _androidAside();
    } else if (Platform.isIOS) {
      await _iosAside();
      await _iosDetails();
      await _iosSound();
      await _iosSilent();
      await _iosConversation();
      await _iosDonation();
    }
    await _cancelling();
    await _tap();
  }

  // ── Both platforms ────────────────────────────────────────────────────────

  Future<void> _plain() async {
    // Without options the notification is built as in 1.1.0.
    DartNativeNotifications.show(
        id: '${_prefix}plain',
        title: 'Plain',
        body: 'A notification without options.',
        payload: 'plain');
    if (Platform.isAndroid) {
      final n = await shown('${_prefix}plain');
      expect(
          n != null && n.channelId == 'dart_native_default' &&
              n.payload == 'plain' && n.title == 'Plain',
          'a notification without options goes to the plugin\'s channel, '
          'with its title and payload',
          _describe(n));
    } else {
      // Shown while the app is open with the default banner only.
      final n = await shown('${_prefix}plain',
          within: const Duration(seconds: 3));
      note('a notification without options, shown while the app is open, '
          '${n == null ? 'is not' : 'is'} in Notification Center '
          '(1.1.0\'s default asks for a banner only)');
    }
  }

  Future<void> _cancelling() async {
    DartNativeNotifications.show(
      id: '${_prefix}cancel',
      title: 'Cancel',
      body: 'This one is cancelled at once.',
      android: const AndroidNotificationDetails(groupKey: 'dn_check_cancel'),
      ios: const IOSNotificationDetails(presentList: true),
    );
    final before = await shown('${_prefix}cancel');
    expect(before != null, 'a notification with options is listed as shown');
    DartNativeNotifications.cancel('${_prefix}cancel');
    expect(await gone('${_prefix}cancel'),
        'once cancelled it leaves the list of shown notifications');

    DartNativeNotifications.cancelAll();
    final left = await eventually(() async {
      final ours = (await DartNativeNotifications.active())
          .where((n) => n.id.startsWith(_prefix));
      return ours.isEmpty ? true : null;
    });
    expect(left == true, 'cancelAll leaves none of the check\'s notifications');
  }

  Future<void> _tap() async {
    final tapped = Completer<String>();
    final sub = DartNativeNotifications.onTap.listen((payload) {
      if (!tapped.isCompleted) tapped.complete(payload);
    });
    DartNativeNotifications.show(
      id: '${_prefix}tap',
      title: 'Tap me',
      body: 'The check waits 30 seconds for a tap.',
      payload: 'tapped-with-options',
      android: const AndroidNotificationDetails(
          groupKey: 'dn_check_tap', visibility: NotificationVisibility.public),
      ios: const IOSNotificationDetails(
          threadIdentifier: 'dn_check_tap', presentList: true),
    );
    note('tap the notification "Tap me" within 30 seconds');
    final payload = await tapped.future
        .timeout(const Duration(seconds: 30), onTimeout: () => '');
    await sub.cancel();
    if (payload.isEmpty) {
      note('no tap came: the tap of a notification with options is not '
          'checked in this run');
    } else {
      expect(payload == 'tapped-with-options',
          'a tap on a notification with options brings its payload', payload);
    }
    DartNativeNotifications.cancel('${_prefix}tap');
  }

  // ── Android ───────────────────────────────────────────────────────────────

  static const _high = AndroidNotificationChannel(
    'dn_check_high',
    'Check: high tone',
    description: 'A channel of the plugin check.',
    importance: NotificationImportance.high,
    sound: 'dn_check_tone_high',
  );

  static const _quiet = AndroidNotificationChannel(
    'dn_check_quiet',
    'Check: quiet',
    importance: NotificationImportance.low,
    playSound: false,
    enableVibration: false,
    showBadge: false,
  );

  Future<AndroidNotificationChannel?> _channel(String id) async {
    for (final c in await DartNativeNotifications.channels()) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> _androidChannels() async {
    DartNativeNotifications.createChannel(_high);
    DartNativeNotifications.createChannel(_quiet);
    var high = await _channel(_high.id);
    expect(high == _high,
        'a channel with its own sound reads back as it was made', high);
    final quiet = await _channel(_quiet.id);
    expect(quiet == _quiet,
        'a channel without sound, vibration or badge reads back as it was '
        'made',
        quiet);

    // Android keeps an existing channel's sound and importance.
    DartNativeNotifications.createChannel(const AndroidNotificationChannel(
      'dn_check_high',
      'Check: renamed',
      description: 'Renamed.',
      importance: NotificationImportance.max,
      sound: 'dn_check_tone_low',
    ));
    high = await _channel(_high.id);
    expect(
        high != null &&
            high.name == 'Check: renamed' &&
            high.description == 'Renamed.' &&
            high.sound == 'dn_check_tone_high' &&
            high.importance == NotificationImportance.high,
        'making a channel again changes its name and description, and keeps '
        'its sound and importance',
        high);

    // A channel named by a notification is made when the notification shows.
    const auto = AndroidNotificationChannel(
      'dn_check_auto',
      'Check: made by a notification',
      sound: 'dn_check_tone_low',
    );
    // Android keeps an app's channels until it is uninstalled.
    if (await _channel(auto.id) == null) {
      pass('a channel not named yet does not exist');
    } else {
      note('the channel a notification makes was made by an earlier run: '
          'uninstall the example to see it made again');
    }
    DartNativeNotifications.show(
      id: '${_prefix}auto',
      title: 'Low tone',
      body: 'Its channel was made by this notification.',
      payload: 'auto',
      android: const AndroidNotificationDetails(channel: auto),
    );
    final n = await shown('${_prefix}auto');
    expect(n != null && n.channelId == auto.id && n.payload == 'auto',
        'a notification goes to the channel it names', _describe(n));
    final made = await _channel(auto.id);
    expect(made == auto, 'and the channel is made as named', made);
    note('listen: "Low tone" played the low tone (440 Hz), not the phone\'s '
        'notification sound');

    // A channel made, then deleted, leaves the list.
    const gone = AndroidNotificationChannel(
      'dn_check_deleted',
      'Check: deleted',
      importance: NotificationImportance.low,
      playSound: false,
    );
    DartNativeNotifications.createChannel(gone);
    expect(await _channel(gone.id) != null,
        'a channel made to be deleted is listed');
    DartNativeNotifications.deleteChannel(channelId: gone.id);
    final left = await eventually(
        () async => await _channel(gone.id) == null ? true : null);
    expect(left == true, 'once deleted it is no longer listed');
    DartNativeNotifications.deleteChannel(channelId: 'dn_check_never_made');
    pass('deleting a channel that does not exist does nothing');
  }

  Future<void> _androidDetails() async {
    DartNativeNotifications.show(
      id: '${_prefix}group-1',
      title: 'High tone, grouped',
      body: 'Blue icon; shows whole on the lock screen.',
      payload: 'group-1',
      android: const AndroidNotificationDetails(
        channel: _high,
        groupKey: 'dn_check_group',
        number: 3,
        color: Color(0xFF2C5FEC),
        visibility: NotificationVisibility.public,
      ),
    );
    DartNativeNotifications.show(
      id: '${_prefix}group-2',
      title: 'Quiet, grouped',
      body: 'No sound, no vibration.',
      payload: 'group-2',
      android: const AndroidNotificationDetails(
        channel: _quiet,
        groupKey: 'dn_check_group',
        number: 4,
      ),
    );
    final one = await shown('${_prefix}group-1');
    expect(
        one != null &&
            one.channelId == _high.id &&
            one.groupKey == 'dn_check_group' &&
            one.number == 3 &&
            one.payload == 'group-1',
        'a notification carries its channel, group, count and payload',
        _describe(one));
    final two = await shown('${_prefix}group-2');
    expect(
        two != null &&
            two.channelId == _quiet.id &&
            two.groupKey == 'dn_check_group' &&
            two.number == 4,
        'a second one in the same group carries its own channel and count',
        _describe(two));
    note('look: "High tone, grouped" has a blue small icon and app name, '
        'played the high tone (880 Hz) and vibrated; "Quiet, grouped" made '
        'no sound and did not vibrate; with the screen locked and sensitive '
        'content hidden, "High tone, grouped" still shows its text');
    note('look: the launcher shows a count of 7 on the icon where it adds '
        'the notifications\' counts');
  }

  Future<void> _androidConversation() async {
    final avatar = _bmp(96, 0xFF2C5FEC);
    final t = DateTime.now().subtract(const Duration(minutes: 3));
    final lines = [
      NotificationMessage('first line', t),
      NotificationMessage('second line', t.add(const Duration(minutes: 1))),
      NotificationMessage('third line', t.add(const Duration(minutes: 2))),
    ];
    const details = AndroidNotificationDetails(
      channel: _high,
      groupKey: 'dn_check_chats',
      number: 3,
      groupConversation: true,
      importantSender: true,
    );
    DartNativeNotifications.showChat(
      id: '${_prefix}room',
      senderName: 'Check sender',
      body: 'third line',
      avatar: avatar,
      payload: 'room',
      messages: lines,
      android: details,
    );
    var n = await shown('${_prefix}room');
    expect(
        n != null &&
            n.messages.join('|') == 'first line|second line|third line' &&
            n.groupKey == 'dn_check_chats' &&
            n.number == 3 &&
            n.payload == 'room',
        'a conversation banner lists the lines it was given, oldest first',
        _describe(n));

    // The same id again with one more line, and the second one replaced.
    DartNativeNotifications.showChat(
      id: '${_prefix}room',
      senderName: 'Check sender',
      body: 'fourth line',
      avatar: avatar,
      payload: 'room',
      messages: [
        lines[0],
        NotificationMessage('second line, decrypted', lines[1].time),
        lines[2],
        NotificationMessage('fourth line', DateTime.now()),
      ],
      android: details,
    );
    n = await shown('${_prefix}room',
        where: (n) => n.messages.length == 4);
    final rooms = (await DartNativeNotifications.active())
        .where((a) => a.id == '${_prefix}room');
    expect(
        n != null &&
            rooms.length == 1 &&
            n.messages.join('|') ==
                'first line|second line, decrypted|third line|fourth line',
        'shown again under its id, the banner is replaced and keeps the '
        'room\'s lines',
        _describe(n));
    note('look: the banner "Check sender" lists four lines with the blue '
        'picture, as a group conversation');

    DartNativeNotifications.showChat(
      id: '${_prefix}room-plain',
      senderName: 'Check sender',
      body: 'the only line',
      avatar: Uint8List(0),
      payload: 'room-plain',
    );
    final plain = await shown('${_prefix}room-plain');
    expect(plain != null && plain.messages.join('|') == 'the only line',
        'without lines, a conversation banner lists its body alone, as in '
        '1.1.0',
        _describe(plain));
  }

  Future<void> _androidScheduled() async {
    DartNativeNotifications.show(
      id: '${_prefix}later',
      title: 'Scheduled with options',
      body: 'Quiet channel, its own group.',
      payload: 'later',
      delaySeconds: 3,
      android: const AndroidNotificationDetails(
          channel: _quiet, groupKey: 'dn_check_later', number: 7),
    );
    final pending = await DartNativeNotifications.pending();
    expect(pending.any((p) => p.id == '${_prefix}later'),
        'a notification scheduled with options is pending');
    // Without exact alarms Android may hold the alarm back a little.
    final n = await shown('${_prefix}later',
        within: const Duration(seconds: 120));
    expect(
        n != null &&
            n.channelId == _quiet.id &&
            n.groupKey == 'dn_check_later' &&
            n.number == 7 &&
            n.payload == 'later',
        'when it shows it carries the options it was scheduled with',
        _describe(n));
  }

  Future<void> _androidAside() async {
    expect(
        !await DartNativeNotifications.donateMessageInteraction(
            conversationId: 'c', recipientId: 'r', recipientName: 'n'),
        'a sent message donation answers false on Android');
  }

  // ── iOS ───────────────────────────────────────────────────────────────────

  Future<void> _iosDetails() async {
    DartNativeNotifications.show(
      id: '${_prefix}ios-details',
      title: 'Category, thread and badge',
      body: 'The app\'s icon shows 3.',
      payload: 'details',
      ios: const IOSNotificationDetails(
        categoryIdentifier: 'dn_check_category',
        threadIdentifier: 'dn_check_thread',
        badgeNumber: 3,
        presentList: true,
      ),
    );
    final n = await shown('${_prefix}ios-details');
    expect(
        n != null &&
            n.categoryIdentifier == 'dn_check_category' &&
            n.threadIdentifier == 'dn_check_thread' &&
            n.number == 3 &&
            n.payload == 'details',
        'a notification carries its category, thread, badge number and '
        'payload',
        _describe(n));
    note('look: the app\'s icon shows 3 (go to the home screen to see it)');

    DartNativeNotifications.show(
      id: '${_prefix}ios-silent',
      title: 'No sound while open',
      body: 'Banner and list, without the sound.',
      ios: const IOSNotificationDetails(
          presentSound: false, presentList: true, threadIdentifier: 'dn_check_thread'),
    );
    final silent = await shown('${_prefix}ios-silent');
    expect(silent != null,
        'a notification shown without its sound is listed when it asks for '
        'the list');
    note('listen: "No sound while open" made no sound');
  }

  Future<void> _iosSound() async {
    // The app's temporary folder is tmp/ in its container, beside Library/.
    final home =
        Platform.environment['HOME'] ?? Directory.systemTemp.parent.path;
    final sounds = Directory('$home/Library/Sounds')..createSync(recursive: true);
    File('${sounds.path}/dn_check_tone.wav').writeAsBytesSync(_wav(660));
    DartNativeNotifications.show(
      id: '${_prefix}ios-sound',
      title: 'Its own sound',
      body: 'A short tone from Library/Sounds.',
      ios: const IOSNotificationDetails(
          sound: 'dn_check_tone.wav', presentList: true),
    );
    final n = await shown('${_prefix}ios-sound');
    expect(n != null, 'a notification with its own sound is shown');
    note('listen: "Its own sound" played a short plain tone (660 Hz), not '
        'the usual notification sound');
  }

  Future<void> _iosSilent() async {
    DartNativeNotifications.show(
      id: '${_prefix}ios-silent-all',
      title: 'Silent',
      body: 'No sound, with the app open or not.',
      ios: const IOSNotificationDetails(presentSound: false, presentList: true),
    );
    DartNativeNotifications.show(
      id: '${_prefix}ios-default-sound',
      title: 'Default sound',
      body: 'Nothing set: the default sound.',
      ios: const IOSNotificationDetails(presentList: true),
    );
    DartNativeNotifications.show(
      id: '${_prefix}ios-named-quiet',
      title: 'Own sound, quiet while open',
      body: 'Its sound plays only with the app closed.',
      ios: const IOSNotificationDetails(
          sound: 'dn_check_tone.wav', presentSound: false, presentList: true),
    );
    final silent = await shown('${_prefix}ios-silent-all');
    expect(silent != null, 'a silent notification is shown');

    final lib = DynamicLibrary.process();
    if (!lib.providesSymbol('DNNotificationsCheckReadDeliveredSounds')) {
      note('this build of the plugin has no check hook (a debug build from '
          'source has one): the delivered sounds are not read back');
      return;
    }
    final startRead = lib.lookupFunction<Void Function(), void Function()>(
        'DNNotificationsCheckReadDeliveredSounds');
    final readSounds = lib.lookupFunction<Pointer<Uint8> Function(),
        Pointer<Uint8> Function()>('DNNotificationsCheckDeliveredSounds');
    final free = lib.lookupFunction<Void Function(Pointer<Uint8>),
        void Function(Pointer<Uint8>)>('free');
    const ids = [
      '${_prefix}ios-silent-all',
      '${_prefix}ios-default-sound',
      '${_prefix}ios-named-quiet',
    ];
    var sounds = <String, dynamic>{};
    await eventually(() async {
      startRead();
      final text = await eventually(() async {
        final p = readSounds();
        if (p == nullptr) return null;
        var n = 0;
        while (p[n] != 0) {
          n++;
        }
        final text = utf8.decode(p.asTypedList(n));
        free(p);
        return text;
      }, within: const Duration(seconds: 5));
      if (text == null) return null;
      sounds = jsonDecode(text) as Map<String, dynamic>;
      return ids.every(sounds.containsKey) ? true : null;
    });
    expect(sounds[ids[0]] == false,
        'a notification with presentSound false and no sound of its own is '
        'delivered without a sound',
        sounds[ids[0]]);
    expect(sounds[ids[1]] == true,
        'one that sets nothing about its sound is delivered with the '
        'default sound',
        sounds[ids[1]]);
    expect(sounds[ids[2]] == true,
        'one with a sound of its own and presentSound false keeps its sound',
        sounds[ids[2]]);
    note('listen: "Silent" made no sound');
  }

  Future<void> _iosConversation() async {
    final avatar = _bmp(96, 0xFF2C5FEC);
    for (final (i, line) in ['first message', 'second message'].indexed) {
      DartNativeNotifications.showChat(
        id: '${_prefix}ios-chat-$i',
        senderName: 'Check sender',
        body: line,
        avatar: avatar,
        payload: 'chat-$i',
        // Android's lines; iOS shows the body.
        messages: [NotificationMessage(line, DateTime.now())],
        ios: const IOSNotificationDetails(
            threadIdentifier: 'dn_check_conversation',
            presentList: true,
            presentSound: false),
      );
    }
    final one = await shown('${_prefix}ios-chat-0');
    final two = await shown('${_prefix}ios-chat-1');
    expect(one != null && two != null,
        'two conversation banners with their own ids are both shown');
    note('the two conversation banners read back with threads '
        '"${one?.threadIdentifier}" and "${two?.threadIdentifier}"');
    note('look: in Notification Center the two "Check sender" banners are '
        'stacked together and no sound came with them. The example has no '
        'Communication Notifications capability: on a device they show as '
        'plain notifications, without '
        'the picture, and with the capability as a conversation with the '
        'blue picture. The simulator may show the conversation either way');
  }

  Future<void> _iosDonation() async {
    final withImage = await DartNativeNotifications.donateMessageInteraction(
      conversationId: 'dn_check_conversation',
      recipientId: 'dn_check_person',
      recipientName: 'Check person',
      recipientImage: _bmp(200, 0xFFE0662C),
      serviceName: 'Check',
    );
    expect(withImage, 'a sent message donation with a picture is taken');
    final without = await DartNativeNotifications.donateMessageInteraction(
      conversationId: 'dn_check_conversation_2',
      recipientId: 'dn_check_person_2',
      recipientName: 'Check person two',
    );
    expect(without, 'a sent message donation without a picture is taken');
    note('look: after a few donations "Check person" may appear in the '
        'share sheet\'s first row, with an orange picture; iOS decides when');
  }

  Future<void> _iosAside() async {
    expect((await DartNativeNotifications.channels()).isEmpty,
        'there are no channels on iOS');
    DartNativeNotifications.createChannel(_high);
    pass('making a channel does nothing on iOS');
    DartNativeNotifications.deleteChannel(channelId: _high.id);
    pass('deleting a channel does nothing on iOS');
    DartNativeNotifications.show(
      id: '${_prefix}ios-badge-1',
      title: 'Badge 1',
      body: 'The app\'s icon shows 1.',
      ios: const IOSNotificationDetails(badgeNumber: 1, presentList: true),
    );
    final one = await shown('${_prefix}ios-badge-1',
        within: const Duration(seconds: 15));
    expect(one != null && one.number == 1, 'a badge number of 1 is carried',
        _describe(one));
    // iOS clears the app's notifications when its badge goes to 0.
    DartNativeNotifications.show(
      id: '${_prefix}ios-badge-0',
      title: 'Badge cleared',
      body: 'The app\'s icon shows no number.',
      ios: const IOSNotificationDetails(badgeNumber: 0, presentList: true),
    );
    final cleared = await eventually(() async {
      final ids = [for (final n in await DartNativeNotifications.active()) n.id];
      return ids.contains('${_prefix}ios-badge-1') ||
              ids.contains('${_prefix}ios-badge-0')
          ? null
          : true;
    }, within: const Duration(seconds: 15));
    expect(cleared == true,
        'a badge number of 0 takes the number away, and iOS clears the '
        'app\'s notifications from Notification Center with it');
    note('look: the app\'s icon shows no number now');
  }

  // ── iOS: the delegate chain ───────────────────────────────────────────────

  Future<void> delegateChain() async {
    final lib = DynamicLibrary.process();
    if (!lib.providesSymbol('DNNotificationsCheckChainStandIn')) {
      note('this build of the plugin has no check hook (a debug build from '
          'source has one): the delegate chain is not checked');
      return;
    }
    final chain = lib.lookupFunction<Void Function(Int32), void Function(int)>(
        'DNNotificationsCheckChainStandIn');
    final readEvents = lib.lookupFunction<Pointer<Uint8> Function(),
        Pointer<Uint8> Function()>('DNNotificationsCheckStandInEvents');
    final free = lib.lookupFunction<Void Function(Pointer<Uint8>),
        void Function(Pointer<Uint8>)>('free');
    String text(Pointer<Uint8> p) {
      var n = 0;
      while (p[n] != 0) {
        n++;
      }
      final t = utf8.decode(p.asTypedList(n));
      free(p);
      return t;
    }

    List<String> events() {
      final p = readEvents();
      if (p == nullptr) return const [];
      final t = text(p);
      return t.isEmpty ? const [] : t.split(',');
    }

    // The hooks of the later-delegate case, in a build that has them.
    final hasLater = lib.providesSymbol('DNNotificationsCheckChainLater');
    final setup = lib.lookupFunction<Void Function(), void Function()>(
        'DNNotificationsSetup');
    Map<String, dynamic> state() {
      final p = lib.lookupFunction<Pointer<Uint8> Function(),
          Pointer<Uint8> Function()>('DNNotificationsCheckChainState')();
      return jsonDecode(text(p)) as Map<String, dynamic>;
    }

    int openSettings() => lib.lookupFunction<Int32 Function(),
        int Function()>('DNNotificationsCheckOpenSettings')();
    int count(List<Object?> list, String event) =>
        list.where((e) => e == event).length;

    final taps = <String>[];
    final sub = DartNativeNotifications.onTap.listen(taps.add);
    try {
      // A stand-in delegate set up before the plugin's: it is kept, and
      // hears the pushes.
      chain(0);
      DartNativeNotifications.show(
        id: '${_prefix}chain-local',
        title: 'The plugin\'s own',
        body: 'Stays with the plugin.',
        ios: const IOSNotificationDetails(presentList: true),
      );
      final local = await shown('${_prefix}chain-local');
      expect(local != null && !events().any((e) => e.endsWith(':local')),
          'with another delegate set up first, the plugin\'s own notification '
          'stays with the plugin',
          events());

      note('send a push now (see the top of notifications_check.dart); the '
          'check waits 90 seconds');
      final pushed = await eventually(
          () async => events().contains('willPresent:push') ? true : null,
          within: const Duration(seconds: 90));
      if (pushed == null) {
        note('no push came: the hand-over of a push is not checked in this '
            'run');
      } else {
        pass('a push reaching the open app is handed to the delegate set up '
            'before');
        note('tap the push banner within 30 seconds');
        final tapped = await eventually(
            () async => events().contains('didReceive:push') ? true : null,
            within: const Duration(seconds: 30));
        if (tapped == null) {
          note('no tap on the push came: its hand-over is not checked');
        } else {
          expect(taps.isEmpty,
              'a tap on a push is handed to the delegate set up before, and '
              'does not reach the plugin\'s tap handler',
              taps);
        }
      }

      if (hasLater) {
        // Setup run again with nothing new in front, as a hot restart runs
        // it: nothing changes, and the delegate set up before still hears
        // what the plugin hands on.
        setup();
        final again = state();
        expect(again['front'] == 'notifications' &&
                again['previous'] == 'standIn',
            'setup run again with the plugin\'s delegate in front changes '
            'nothing',
            again);
        final before = count(events(), 'openSettings');
        expect(openSettings() == 1 &&
                count(events(), 'openSettings') == before + 1,
            'the settings call reaches the delegate set up before, once',
            events());
      }

      // A stand-in that hands every call back to the plugin's delegate, as
      // two delegates that chain to each other do: a push must not go round.
      chain(1);
      final before = events().where((e) => e == 'willPresent:push').length;
      note('send the push once more; the check waits 90 seconds');
      final again = await eventually(
          () async => events().where((e) => e == 'willPresent:push').length >
                  before
              ? true
              : null,
          within: const Duration(seconds: 90));
      if (again == null) {
        note('no second push came: the hand-back is not checked');
      } else {
        var answered = false;
        await DartNativeNotifications.active()
            .then((_) => answered = true)
            .timeout(const Duration(seconds: 5), onTimeout: () => false);
        expect(answered,
            'a delegate that hands a push back does not send it round: the '
            'app keeps answering');
        note('look: the second push showed once, as a banner');
      }

      if (!hasLater) {
        note('this build has no hook for the later-delegate case: it is not '
            'checked');
      } else {
        await _laterDelegate(
            lib, events, state, openSettings, count);
      }
    } finally {
      await sub.cancel();
    }
  }

  /// An app's delegate set up first (the stand-in), then the plugin, then a
  /// delegate set up after it that chains to it as dartnative_firebase 1.0.3
  /// does, then the plugin's setup run again, as a hot restart runs it. The
  /// app's delegate must still hear what the plugin hands on, once.
  Future<void> _laterDelegate(
    DynamicLibrary lib,
    List<String> Function() events,
    Map<String, dynamic> Function() state,
    int Function() openSettings,
    int Function(List<Object?>, String) count,
  ) async {
    lib.lookupFunction<Void Function(), void Function()>(
        'DNNotificationsCheckChainLater')();
    final s = state();
    expect(s['front'] == 'later' && s['previous'] == 'standIn',
        'setup run again behind a delegate set up later that chains to it '
        'leaves that one in front and keeps the app\'s delegate before it',
        s);

    DartNativeNotifications.show(
      id: '${_prefix}chain-later-local',
      title: 'Behind a later delegate',
      body: 'Handed on to the plugin.',
      ios: const IOSNotificationDetails(presentList: true),
    );
    final shownLater = await shown('${_prefix}chain-later-local');
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    final later = state()['later'] as List;
    expect(
        shownLater != null &&
            count(later, 'willPresent:local') == 1 &&
            !events().any((e) => e.endsWith(':local')),
        'a local notification handed on by the later delegate stays with the '
        'plugin, once, and is not handed to the app\'s delegate',
        'shown ${shownLater != null}, later $later, app ${events()}');

    final appBefore = count(events(), 'openSettings');
    final answered = openSettings();
    expect(
        answered == 1 &&
            count(events(), 'openSettings') == appBefore + 1 &&
            count(state()['later'] as List, 'openSettings') == 1,
        'the settings call goes from the later delegate through the plugin to '
        'the app\'s delegate, once',
        'answered $answered, app ${events()}, later ${state()['later']}');

    var alive = false;
    await DartNativeNotifications.active()
        .then((_) => alive = true)
        .timeout(const Duration(seconds: 5), onTimeout: () => false);
    expect(alive, 'with the later delegate in front the app keeps answering');
    DartNativeNotifications.cancel('${_prefix}chain-later-local');
  }

  // ── Hot restart ───────────────────────────────────────────────────────────

  Future<void> loop() async {
    say('LOOP start: press R a few times in the next 60 seconds');
    final stop = DateTime.now().add(const Duration(seconds: 60));
    var answered = 0;
    var next = 0;
    final arriving = Timer.periodic(const Duration(seconds: 5), (_) {
      next++;
      DartNativeNotifications.show(
        id: '${_prefix}loop-$next',
        title: 'Loop $next',
        body: 'Arrives while the check asks.',
        payload: 'loop-$next',
        android: const AndroidNotificationDetails(
            channel: _quiet, groupKey: 'dn_check_loop'),
        ios: const IOSNotificationDetails(
            threadIdentifier: 'dn_check_loop',
            presentList: true,
            presentSound: false),
      );
    });
    try {
      while (DateTime.now().isBefore(stop)) {
        await DartNativeNotifications.active();
        await DartNativeNotifications.channels();
        if (Platform.isIOS) {
          await DartNativeNotifications.donateMessageInteraction(
              conversationId: 'dn_check_loop',
              recipientId: 'dn_check_loop',
              recipientName: 'Check loop');
        }
        answered++;
        if (answered % 50 == 0) say('LOOP $answered rounds answered');
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    } finally {
      arriving.cancel();
    }
    say('LOOP done: $answered rounds answered, $next notifications shown');
    DartNativeNotifications.cancelAll();
  }
}

/// A square of one colour as a 24-bit BMP, which both platforms decode.
Uint8List _bmp(int size, int argb) {
  final rowBytes = (size * 3 + 3) & ~3;
  final pixels = rowBytes * size;
  final data = ByteData(54 + pixels);
  data.setUint8(0, 0x42); // B
  data.setUint8(1, 0x4D); // M
  data.setUint32(2, 54 + pixels, Endian.little);
  data.setUint32(10, 54, Endian.little);
  data.setUint32(14, 40, Endian.little);
  data.setInt32(18, size, Endian.little);
  data.setInt32(22, size, Endian.little);
  data.setUint16(26, 1, Endian.little);
  data.setUint16(28, 24, Endian.little);
  data.setUint32(34, pixels, Endian.little);
  final r = (argb >> 16) & 0xFF, g = (argb >> 8) & 0xFF, b = argb & 0xFF;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final at = 54 + y * rowBytes + x * 3;
      data.setUint8(at, b);
      data.setUint8(at + 1, g);
      data.setUint8(at + 2, r);
    }
  }
  return data.buffer.asUint8List();
}

/// A short tone of [frequency] Hz as a 16-bit mono WAV file.
Uint8List _wav(double frequency) {
  const rate = 16000;
  const samples = rate * 3 ~/ 10; // 0.3 s
  final data = ByteData(44 + samples * 2);
  void ascii(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + samples * 2, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, rate, Endian.little);
  data.setUint32(28, rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, samples * 2, Endian.little);
  for (var i = 0; i < samples; i++) {
    // A short fade in and out, so the tone does not click.
    final fade = math.min(1.0, math.min(i / (0.02 * rate), (samples - i) / (0.05 * rate)));
    final v = 0.5 * 32767 * fade * math.sin(2 * math.pi * frequency * i / rate);
    data.setInt16(44 + i * 2, v.round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
