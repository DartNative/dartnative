// A check of the plugin's notification delegate on the iOS simulator, for the
// plugin's own development.
//
//   dn run --dart-define=FIREBASE_CHECK=true
//
// It needs a debug build of the plugin from source, which has the check hooks
// (this example takes the plugin by path), and a GoogleService-Info.plist in
// ios/Runner: any project's, or one with placeholder values, since the check
// reaches no Firebase server. It asks for permission (allow it when the system
// asks), then arranges the notification center's delegates with stand-ins and
// checks who receives a local notification and a push:
//
//   - no earlier delegate: Firebase receives both, as in 1.0.2;
//   - an earlier delegate: it receives the local notification, Firebase the
//     push;
//   - an earlier delegate that hands every call back: the call does not go
//     round, and the app keeps answering;
//   - a delegate set up after Firebase that chains to it, then Firebase's
//     setup again, as a hot restart runs it: Firebase stays behind it and
//     keeps its earlier delegate.
//
// When the example also links dartnative_notifications (for the run, add
// `dartnative_notifications: path: ../../dartnative_notifications` to the
// dependencies and run dn pub get), it then checks the two plugins together,
// in both start orders and with both setups run again.
//
// Pushes are sent from the computer while the app is open. The check says
// "push wanted: <id>" and waits 90 seconds for that push:
//
//   echo '{"aps":{"alert":{"title":"Push","body":"From the computer"}},"dn_check":"<id>"}' > push.json
//   xcrun simctl push booted com.dartnative.firebase.example push.json
//
// Each line starts with [FirebaseCheck]: PASS, FAIL, NOTE (a thing the check
// cannot read or did not get), and DONE with the two counts. The lines are
// also written to firebase_check.txt in the app's temporary folder.
//
// With --dart-define=FIREBASE_CHECK_LOOP=true it runs a loop instead: for 30
// seconds a local notification arrives every 2 seconds and the check asks for
// a push every 3 seconds, with the delegates as the app set them up. Press R
// (hot restart) a few times while it runs: the app must keep running, each
// restart starts the loop again, and no notification may reach Firebase twice.

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;

import 'package:dartnative_firebase/dartnative_firebase.dart';
import 'package:ffi/ffi.dart';

const _check = bool.fromEnvironment('FIREBASE_CHECK');
const _loop = bool.fromEnvironment('FIREBASE_CHECK_LOOP');

bool get firebaseCheckRequested => _check || _loop;

Future<void> runFirebaseCheck() async {
  final check = _Check();
  try {
    if (_loop) {
      await check.loop();
    } else {
      await check.run();
    }
  } catch (e, s) {
    check.fail('the check itself stopped: $e\n$s');
  }
  check.say('DONE ${check.passed} passed, ${check.failed} failed');
}

/// The plugin's check hooks, present in a debug build from source only.
class _Hooks {
  _Hooks._(DynamicLibrary lib)
    : chain = lib.lookupFunction<Void Function(Int32), void Function(int)>(
        'DNFirebaseCheckChain',
      ),
      state = lib
          .lookupFunction<Pointer<Utf8> Function(), Pointer<Utf8> Function()>(
            'DNFirebaseCheckChainState',
          ),
      postLocal = lib
          .lookupFunction<
            Void Function(Pointer<Utf8>, Int32),
            void Function(Pointer<Utf8>, int)
          >('DNFirebaseCheckPostLocal'),
      readDelivered = lib.lookupFunction<Void Function(), void Function()>(
        'DNFirebaseCheckReadDelivered',
      ),
      delivered = lib
          .lookupFunction<Pointer<Utf8> Function(), Pointer<Utf8> Function()>(
            'DNFirebaseCheckDelivered',
          ),
      clearDelivered = lib.lookupFunction<Void Function(), void Function()>(
        'DNFirebaseCheckClearDelivered',
      ),
      notificationsSetup = lib.providesSymbol('DNNotificationsSetup')
          ? lib.lookupFunction<Void Function(), void Function()>(
              'DNNotificationsSetup',
            )
          : null;

  static _Hooks? find() {
    if (!Platform.isIOS) return null;
    final lib = DynamicLibrary.process();
    if (!lib.providesSymbol('DNFirebaseCheckChain')) return null;
    return _Hooks._(lib);
  }

  final void Function(int mode) chain;
  final Pointer<Utf8> Function() state;
  final void Function(Pointer<Utf8> id, int present) postLocal;
  final void Function() readDelivered;
  final Pointer<Utf8> Function() delivered;
  final void Function() clearDelivered;

  /// dartnative_notifications' setup, when the example links that plugin.
  final void Function()? notificationsSetup;
}

class _Check {
  int passed = 0;
  int failed = 0;

  final _Hooks? _hooks = _Hooks.find();

  /// How many times each "dn_check" id reached onMessage.
  final Map<String, int> _firebaseGot = {};
  StreamSubscription<RemoteMessage>? _sub;

  /// Ids of this run start with it, so a push meant for an earlier run counts
  /// for nothing.
  final String _run = math.Random().nextInt(1 << 30).toRadixString(36);

  late final File _report = File(
    '${Directory.systemTemp.path}/firebase_check.txt',
  )..writeAsStringSync('');

  void say(String line) {
    final text = '[FirebaseCheck] $line';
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

  /// Time for a second delivery of the same notification to show.
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 1500));

  void _listen() {
    _sub ??= FirebaseMessaging.onMessage.listen((message) {
      final id = message.data['dn_check'];
      if (id != null) _firebaseGot[id] = (_firebaseGot[id] ?? 0) + 1;
    });
  }

  int _firebase(String id) => _firebaseGot[id] ?? 0;

  Map<String, dynamic> _state() {
    final p = _hooks!.state();
    final text = p.toDartString();
    calloc.free(p);
    return jsonDecode(text) as Map<String, dynamic>;
  }

  String _arrangement() {
    final s = _state();
    return 'front ${s['front']}, Firebase\'s previous ${s['previous']}';
  }

  /// How many times [call] of [kind] [id] reached the stand-in [who].
  int _standIn(String who, String call, String kind, String id) =>
      (_state()[who] as List)
          .where((e) => e == '$call:$kind:$id')
          .length;

  void _postLocal(String id, {int present = -1}) {
    final p = id.toNativeUtf8();
    _hooks!.postLocal(p, present);
    calloc.free(p);
  }

  Future<List<String>?> _delivered() async {
    final hooks = _hooks!;
    hooks.readDelivered();
    return eventually(() async {
      final p = hooks.delivered();
      if (p == nullptr) return null;
      final text = p.toDartString();
      calloc.free(p);
      return (jsonDecode(text) as List).cast<String>();
    }, within: const Duration(seconds: 5));
  }

  /// Asks for push [id] and waits for it to reach Firebase or a stand-in.
  Future<bool> _push(String id) async {
    note('push wanted: $id');
    final came = await eventually(() async {
      if (_firebase(id) > 0) return true;
      final s = _state();
      final seen = [
        ...(s['earlier'] as List),
        ...(s['later'] as List),
      ].any((e) => '$e'.endsWith(':push:$id'));
      return seen ? true : null;
    }, within: const Duration(seconds: 90));
    if (came == null) {
      note('no push $id came: what it would show is not checked in this run');
      return false;
    }
    await settle();
    return true;
  }

  // ── The check ─────────────────────────────────────────────────────────────

  Future<void> run() async {
    say('START on ${Platform.operatingSystem}');
    if (!Platform.isIOS) {
      note('the delegate chain is iOS only: nothing to check here');
      return;
    }
    final hooks = _hooks;
    if (hooks == null) {
      note('this build of the plugin has no check hooks (a debug build from '
          'source has them): the delegate chain is not checked');
      return;
    }
    final granted = await FirebaseMessaging.requestPermission();
    expect(granted, 'notification permission is granted (allow it when the '
        'system asks)');
    if (!granted) return;
    _listen();
    hooks.clearDelivered();
    try {
      await _noEarlier();
      await _earlierKeeps();
      await _earlierHandsBack();
      await _laterChains();
      await _withNotifications();
    } finally {
      // Back to the app's own arrangement: dartnative_notifications sets up
      // when its symbols load, Firebase in main().
      hooks.chain(0);
      hooks.notificationsSetup?.call();
      FirebaseMessaging.setup();
      hooks.clearDelivered();
      note('delegates as the app set them up: ${_arrangement()}');
      await _sub?.cancel();
    }
  }

  Future<void> _noEarlier() async {
    _hooks!.chain(0);
    FirebaseMessaging.setup();
    final s = _state();
    expect(
      s['front'] == 'firebase' && s['previous'] == 'none',
      'with no earlier delegate, Firebase\'s delegate is the notification '
      'center\'s, with none before it',
      _arrangement(),
    );

    final local = '$_run-none-local';
    _postLocal(local);
    await eventually(() async => _firebase(local) > 0 ? true : null);
    await settle();
    expect(
      _firebase(local) == 1,
      'with no earlier delegate, a local notification reaches onMessage once, '
      'as in 1.0.2',
      _firebase(local),
    );

    final push = '$_run-none-push';
    if (await _push(push)) {
      expect(
        _firebase(push) == 1,
        'with no earlier delegate, a push reaches onMessage once',
        _firebase(push),
      );
    }
  }

  Future<void> _earlierKeeps() async {
    _hooks!.chain(1);
    final s = _state();
    expect(
      s['front'] == 'firebase' && s['previous'] == 'earlier',
      'Firebase\'s setup keeps the delegate set up before it as its previous '
      'delegate',
      _arrangement(),
    );

    final local = '$_run-keeps-local';
    _postLocal(local);
    await eventually(
      () async =>
          _standIn('earlier', 'willPresent', 'local', local) > 0 ? true : null,
    );
    await settle();
    expect(
      _standIn('earlier', 'willPresent', 'local', local) == 1 &&
          _firebase(local) == 0,
      'a local notification goes to the earlier delegate, once, and not to '
      'onMessage',
      'earlier ${_standIn('earlier', 'willPresent', 'local', local)}, '
          'onMessage ${_firebase(local)}',
    );

    final push = '$_run-keeps-push';
    if (await _push(push)) {
      expect(
        _firebase(push) == 1 &&
            _standIn('earlier', 'willPresent', 'push', push) == 0,
        'a push stays with Firebase: onMessage once, the earlier delegate '
        'never',
        'onMessage ${_firebase(push)}, earlier '
            '${_standIn('earlier', 'willPresent', 'push', push)}',
      );
    }
  }

  Future<void> _earlierHandsBack() async {
    _hooks!.chain(2);
    final local = '$_run-back-local';
    _postLocal(local);
    await eventually(
      () async =>
          _standIn('earlier', 'willPresent', 'local', local) > 0 ? true : null,
    );
    await settle();
    expect(
      _standIn('earlier', 'willPresent', 'local', local) == 1 &&
          _firebase(local) == 1,
      'an earlier delegate that hands a local notification back gets it once, '
      'and Firebase then handles it once: it does not go round',
      'earlier ${_standIn('earlier', 'willPresent', 'local', local)}, '
          'onMessage ${_firebase(local)}',
    );
    var answered = false;
    await FirebaseMessaging.getAPNSToken()
        .then((_) => answered = true)
        .timeout(const Duration(seconds: 5), onTimeout: () => false);
    expect(answered, 'after the hand-back the app keeps answering');

    final push = '$_run-back-push';
    if (await _push(push)) {
      expect(
        _firebase(push) == 1 &&
            _standIn('earlier', 'willPresent', 'push', push) == 0,
        'with an earlier delegate that hands calls back, a push reaches '
        'onMessage once and is not handed on',
        'onMessage ${_firebase(push)}, earlier '
            '${_standIn('earlier', 'willPresent', 'push', push)}',
      );
    }
  }

  Future<void> _laterChains() async {
    _hooks!.chain(3);
    final s = _state();
    expect(
      s['front'] == 'later' && s['previous'] == 'earlier',
      'Firebase\'s setup run again behind a delegate set up later that chains '
      'to it leaves that one in front and keeps the earlier one: it does not '
      'chain to itself',
      _arrangement(),
    );

    final local = '$_run-later-local';
    _postLocal(local);
    await eventually(
      () async =>
          _standIn('later', 'willPresent', 'local', local) > 0 ? true : null,
    );
    await settle();
    expect(
      _standIn('later', 'willPresent', 'local', local) == 1 &&
          _standIn('earlier', 'willPresent', 'local', local) == 0 &&
          _firebase(local) == 0,
      'with a later delegate in front, its local notification stays with it, '
      'once',
      'later ${_standIn('later', 'willPresent', 'local', local)}, earlier '
          '${_standIn('earlier', 'willPresent', 'local', local)}, onMessage '
          '${_firebase(local)}',
    );

    final push = '$_run-later-push';
    if (await _push(push)) {
      expect(
        _standIn('later', 'willPresent', 'push', push) == 1 &&
            _firebase(push) == 1 &&
            _standIn('earlier', 'willPresent', 'push', push) == 0,
        'a push handed on by the later delegate reaches onMessage once',
        'later ${_standIn('later', 'willPresent', 'push', push)}, onMessage '
            '${_firebase(push)}, earlier '
            '${_standIn('earlier', 'willPresent', 'push', push)}',
      );
    }
  }

  // ── With dartnative_notifications ─────────────────────────────────────────

  Future<void> _withNotifications() async {
    final hooks = _hooks!;
    final notifications = hooks.notificationsSetup;
    if (notifications == null) {
      note('dartnative_notifications is not linked: the two plugins together '
          'are not checked in this run');
      return;
    }
    // dartnative_notifications first, as when its symbols load before main()
    // sets Firebase up.
    hooks.chain(0);
    notifications();
    FirebaseMessaging.setup();
    await _pair(
      'notifications first',
      'nf',
      front: 'firebase',
      previous: 'notifications',
    );
    notifications();
    FirebaseMessaging.setup();
    await _pair(
      'notifications first, both set up again as a hot restart does',
      'nf2',
      front: 'notifications',
      previous: 'none',
    );

    hooks.chain(0);
    FirebaseMessaging.setup();
    notifications();
    await _pair(
      'Firebase first',
      'fn',
      front: 'notifications',
      previous: 'none',
    );
    FirebaseMessaging.setup();
    notifications();
    await _pair(
      'Firebase first, both set up again as a hot restart does',
      'fn2',
      front: 'notifications',
      previous: 'none',
    );
  }

  Future<void> _pair(
    String order,
    String tag, {
    required String front,
    required String previous,
  }) async {
    final s = _state();
    expect(
      s['front'] == front && s['previous'] == previous,
      'with dartnative_notifications, $order: front $front, Firebase\'s '
      'previous $previous',
      _arrangement(),
    );

    // Asks dartnative_notifications for a place in Notification Center only,
    // which Firebase's own presentation never gives.
    final local = '$_run-$tag-local';
    _postLocal(local, present: 2);
    final listed = await eventually(() async {
      final ids = await _delivered();
      return ids != null && ids.contains(local) ? true : null;
    });
    await settle();
    expect(
      listed == true && _firebase(local) == 0,
      'with dartnative_notifications, $order: a local notification reaches '
      'dartnative_notifications, which presents it, and not onMessage',
      'listed ${listed == true}, onMessage ${_firebase(local)}',
    );

    final push = '$_run-$tag-push';
    if (await _push(push)) {
      expect(
        _firebase(push) == 1,
        'with dartnative_notifications, $order: a push reaches onMessage once',
        _firebase(push),
      );
    }
  }

  // ── Hot restart ───────────────────────────────────────────────────────────

  Future<void> loop() async {
    final session = math.Random().nextInt(1 << 30).toRadixString(36);
    say('LOOP start $session: press R a few times in the next 30 seconds');
    final hooks = _hooks;
    if (hooks == null) {
      note('this build of the plugin has no check hooks: the loop needs them');
      return;
    }
    _listen();
    final arrangement = _arrangement();
    note('delegates: $arrangement');
    final withNotifications = _state()['front'] == 'notifications' ||
        _state()['previous'] == 'notifications';

    final doubled = <String>{};
    var locals = 0;
    var pushes = 0;
    final arriving = Timer.periodic(const Duration(seconds: 2), (_) {
      locals++;
      _postLocal('$session-l$locals', present: 2);
    });
    final asking = Timer.periodic(const Duration(seconds: 3), (_) {
      pushes++;
      note('push wanted: $session-p$pushes');
    });
    final stop = DateTime.now().add(const Duration(seconds: 30));
    try {
      while (DateTime.now().isBefore(stop)) {
        // The app answers while notifications arrive.
        await FirebaseMessaging.getAPNSToken();
        for (final e in _firebaseGot.entries) {
          if (e.value > 1 && doubled.add(e.key)) {
            fail('${e.key} reached onMessage ${e.value} times');
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    } finally {
      arriving.cancel();
      asking.cancel();
    }
    await settle();
    final localsToFirebase = _firebaseGot.keys
        .where((k) => k.startsWith('$session-l'))
        .length;
    final pushesToFirebase = _firebaseGot.keys
        .where((k) => k.contains('-p'))
        .length;
    say('LOOP done $session: $locals local notifications posted, '
        '$localsToFirebase reached onMessage; $pushes pushes asked for, '
        '$pushesToFirebase reached onMessage');
    expect(doubled.isEmpty, 'no notification reached onMessage twice');
    if (withNotifications) {
      expect(localsToFirebase == 0,
          'with dartnative_notifications, no local notification reached '
          'onMessage', localsToFirebase);
    }
    expect(pushesToFirebase > 0, 'pushes reached onMessage during the loop',
        pushesToFirebase);
    note('delegates: ${_arrangement()}');
    hooks.clearDelivered();
    await _sub?.cancel();
  }
}
