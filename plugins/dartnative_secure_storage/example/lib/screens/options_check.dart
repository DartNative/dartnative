/// A check of the plugin against the real store, for the example's "Check
/// the store" button. Each line of the result says what was checked and
/// whether it held.
///
/// On iOS it checks `IOSOptions` against the Keychain. It keeps its values
/// under services of its own and removes them when it is done, so it does
/// not touch what the rest of the example saved.
///
/// On Android it checks the ordinary calls, and what happens when the store
/// cannot be read. Two defines steer it, for a run nobody is tapping:
///
///  * `SECURE_STORAGE_RESET=false` opens the store with
///    `AndroidOptions(resetOnError: false)`.
///  * `SECURE_STORAGE_EXPECT_UNREADABLE=true` expects every call to throw,
///    for a run after the store's file was damaged on purpose.
library;

import 'dart:io' show Platform;

import 'package:dartnative_secure_storage/dartnative_secure_storage.dart';

const _serviceA = 'dn_secure_storage_check_a';
const _serviceB = 'dn_secure_storage_check_b';

/// Runs every check and returns one line for each: `PASS …` or `FAIL …`,
/// and `NOTE …` for what depends on the device.
Future<List<String>> runOptionsCheck() async {
  if (Platform.isAndroid) return _androidCheck();
  if (!Platform.isIOS) {
    return ['NOTE nothing to check on ${Platform.operatingSystem}'];
  }
  final lines = <String>[];
  void check(String what, bool held, [Object? got]) =>
      lines.add('${held ? 'PASS' : 'FAIL'} $what${held ? '' : ' (got $got)'}');

  const plain = SecureStorage();
  const a = SecureStorage(iOptions: IOSOptions(accountName: _serviceA));
  const b = SecureStorage(iOptions: IOSOptions(accountName: _serviceB));

  Future<void> clean() async {
    await a.deleteAll();
    await b.deleteAll();
    await plain.delete(key: 'check_plain');
    await plain.delete(key: 'check_own');
    await const SecureStorage(
      iOptions: IOSOptions(accountName: IOSOptions.flutterDefaultAccountName),
    ).delete(key: 'check_flutter');
  }

  try {
    await clean();

    // No option named: as 1.0.
    await plain.write(key: 'check_plain', value: 'one');
    check('no options: a value is read back',
        await plain.read(key: 'check_plain') == 'one');
    check('no options: containsKey', await plain.containsKey(key: 'check_plain'));
    check('no options: readAll has the key',
        (await plain.readAll())['check_plain'] == 'one');
    await plain.write(key: 'check_plain', value: 'two');
    check('no options: a second write replaces the value',
        await plain.read(key: 'check_plain') == 'two');

    // The plugin's own service: a key is one value, found wherever it is
    // kept. 1.0 ignored these options, so this is what an app that already
    // passed them has: a local value at the default level.
    const level = IOSOptions(accessibility: KeychainAccessibility.unlocked);
    const synced = IOSOptions(synchronizable: true);
    await plain.write(key: 'check_own', value: 'kept as 1.0 kept it');
    check('own service: found when an accessibility is named',
        await plain.read(key: 'check_own', iOptions: level) == 'kept as 1.0 kept it');
    check('own service: found when synchronizable is named',
        await plain.read(key: 'check_own', iOptions: synced) == 'kept as 1.0 kept it');
    check('own service: containsKey and readAll find it with options',
        await plain.containsKey(key: 'check_own', iOptions: synced) &&
            (await plain.readAll(iOptions: synced))['check_own'] ==
                'kept as 1.0 kept it');
    await plain.write(key: 'check_own', value: 'synced now', iOptions: synced);
    check('own service: a write with synchronizable moves the value',
        await plain.read(key: 'check_own', iOptions: synced) == 'synced now' &&
            await plain.read(key: 'check_own') == 'synced now');
    await plain.write(key: 'check_own', value: 'at a level', iOptions: level);
    check('own service: a write with an accessibility keeps one value',
        await plain.read(key: 'check_own') == 'at a level' &&
            (await plain.readAll())['check_own'] == 'at a level');
    await plain.delete(key: 'check_own', iOptions: synced);
    check('own service: a delete removes it wherever it was',
        !await plain.containsKey(key: 'check_own') &&
            await plain.read(key: 'check_own', iOptions: level) == null);

    // accountName: one service does not see another's values.
    await a.write(key: 'k', value: 'in a');
    check('accountName: read under the same service',
        await a.read(key: 'k') == 'in a');
    check('accountName: another service does not see it',
        await b.read(key: 'k') == null, await b.read(key: 'k'));
    check('accountName: the plugin\'s own service does not see it',
        await plain.read(key: 'k') == null);
    await b.write(key: 'k', value: 'in b');
    final allA = await a.readAll();
    check('accountName: readAll lists that service only',
        allA.length == 1 && allA['k'] == 'in a', allA);
    await b.deleteAll();
    check('accountName: deleteAll leaves the other services',
        await a.read(key: 'k') == 'in a' &&
            await plain.read(key: 'check_plain') == 'two');
    check('accountName: deleteAll emptied its own', (await b.readAll()).isEmpty);

    // A per-call option takes the place of the storage's.
    check(
        'a call\'s own iOptions are used',
        await plain.read(
                key: 'k', iOptions: const IOSOptions(accountName: _serviceA)) ==
            'in a');

    // synchronizable, as upstream: read looks in the state it is given,
    // containsKey and delete in both.
    const sync = IOSOptions(accountName: _serviceA, synchronizable: true);
    const local = IOSOptions(accountName: _serviceA, synchronizable: false);
    await a.write(key: 's', value: 'synced', iOptions: sync);
    check('synchronizable: read with synchronizable finds it',
        await a.read(key: 's', iOptions: sync) == 'synced');
    check('synchronizable: read without it does not',
        await a.read(key: 's', iOptions: local) == null);
    check('synchronizable: containsKey finds it either way',
        await a.containsKey(key: 's', iOptions: local));
    await a.write(key: 's', value: 'local now', iOptions: local);
    check('synchronizable: a write in the other state replaces the item',
        await a.read(key: 's', iOptions: local) == 'local now' &&
            await a.read(key: 's', iOptions: sync) == null);
    await a.write(key: 's', value: 'synced again', iOptions: sync);
    await a.delete(key: 's', iOptions: local);
    check('synchronizable: delete removes it in either state',
        !await a.containsKey(key: 's', iOptions: sync));

    // accessibility, as upstream: a named level is part of the query.
    const first = IOSOptions(
        accountName: _serviceA, accessibility: KeychainAccessibility.first_unlock);
    const unlocked = IOSOptions(
        accountName: _serviceA, accessibility: KeychainAccessibility.unlocked);
    await a.write(key: 'x', value: 'after first unlock', iOptions: first);
    check('accessibility: read at the same level finds it',
        await a.read(key: 'x', iOptions: first) == 'after first unlock');
    check('accessibility: read at another level does not',
        await a.read(key: 'x', iOptions: unlocked) == null);
    check('accessibility: read with none named finds it',
        await a.read(key: 'x') == 'after first unlock');
    await a.write(key: 'x', value: 'while unlocked', iOptions: unlocked);
    check('accessibility: a write at another level replaces the item',
        await a.read(key: 'x', iOptions: unlocked) == 'while unlocked' &&
            await a.read(key: 'x', iOptions: first) == null);

    // Apple's rule is that a value that syncs cannot be "this device only".
    // A device refuses the pair; a simulator has been seen to accept it.
    const pair = IOSOptions(
      accountName: _serviceA,
      synchronizable: true,
      accessibility: KeychainAccessibility.first_unlock_this_device,
    );
    try {
      await a.write(key: 'pair', value: 'v', iOptions: pair);
      lines.add('NOTE synchronizable with a "this device" level was accepted '
          '(seen on a simulator; a device refuses it)');
    } on SecureStorageException catch (e) {
      lines.add('NOTE synchronizable with a "this device" level was refused '
          'with status ${e.status}');
    }

    // The options the port of an app with keys shared with its extensions
    // passes, less the group: a long value, synced, after the first unlock.
    const keys = IOSOptions(
      accountName: _serviceA,
      synchronizable: true,
      accessibility: KeychainAccessibility.first_unlock,
    );
    final long = 'k' * 10000;
    await a.write(key: 'long', value: long, iOptions: keys);
    check('a 10,000-byte value with options is read back whole',
        await a.read(key: 'long', iOptions: keys) == long);
    await a.write(key: 'emoji', value: 'chiave 🔑 è sicura ✅ 漢字', iOptions: keys);
    check('text outside ASCII with options is read back as written',
        await a.read(key: 'emoji', iOptions: keys) == 'chiave 🔑 è sicura ✅ 漢字');

    // What flutter_secure_storage keeps for an app that passes no options.
    const flutter = SecureStorage(
      iOptions: IOSOptions(
        accountName: IOSOptions.flutterDefaultAccountName,
        accessibility: KeychainAccessibility.unlocked,
      ),
    );
    await flutter.write(key: 'check_flutter', value: 'as Flutter');
    check('flutter_secure_storage\'s default service and level round-trip',
        await flutter.read(key: 'check_flutter') == 'as Flutter');

    // No value is null, not an error.
    check('a key with no value reads as null',
        await a.read(key: 'never written') == null);
    check('a key with no value is not contained',
        !await a.containsKey(key: 'never written'));
    await a.delete(key: 'never written');
    lines.add('PASS deleting a key with no value is not an error');

    // An access group the app is not entitled to. A device refuses it; a
    // simulator does not check entitlements the same way.
    try {
      await a.write(
        key: 'grouped',
        value: 'v',
        iOptions: const IOSOptions(
          accountName: _serviceA,
          groupId: 'NOTATEAM00.dn.secure.storage.check',
        ),
      );
      lines.add('NOTE a group the app is not entitled to was accepted');
    } on SecureStorageException catch (e) {
      lines.add('NOTE a group the app is not entitled to was refused with '
          'status ${e.status}');
      // A write the Keychain refuses takes nothing away.
      await a.write(key: 'kept', value: 'still here');
      try {
        await a.write(
          key: 'kept',
          value: 'never saved',
          iOptions: const IOSOptions(
            accountName: _serviceA,
            groupId: 'NOTATEAM00.dn.secure.storage.check',
          ),
        );
      } on SecureStorageException catch (_) {
        // Expected.
      }
      check('a refused write leaves the value that was there',
          await a.read(key: 'kept') == 'still here');
    }
  } on Object catch (e, st) {
    lines.add('FAIL the check stopped: $e\n$st');
  } finally {
    try {
      await clean();
      await a.delete(
        key: 'grouped',
        iOptions: const IOSOptions(
          accountName: _serviceA,
          groupId: 'NOTATEAM00.dn.secure.storage.check',
        ),
      );
    } on Object catch (_) {
      // Nothing more to remove.
    }
  }
  final failed = lines.where((l) => l.startsWith('FAIL')).length;
  final passed = lines.where((l) => l.startsWith('PASS')).length;
  lines.add('$passed passed, $failed failed');
  return lines;
}

// ── Android ──────────────────────────────────────────────────────────────────

const _reset = bool.fromEnvironment('SECURE_STORAGE_RESET', defaultValue: true);
const _expectUnreadable =
    bool.fromEnvironment('SECURE_STORAGE_EXPECT_UNREADABLE');

/// A value this check leaves behind, so that a later run can tell whether
/// the store it finds is the same one.
const _marker = 'check_marker';

Future<List<String>> _androidCheck() async {
  final lines = <String>[
    'NOTE resetOnError is $_reset; the store is expected to be '
        '${_expectUnreadable ? 'unreadable' : 'readable'}',
  ];
  void check(String what, bool held, [Object? got]) =>
      lines.add('${held ? 'PASS' : 'FAIL'} $what${held ? '' : ' (got $got)'}');
  const storage = SecureStorage(aOptions: AndroidOptions(resetOnError: _reset));

  if (_expectUnreadable) {
    // Every call must say that the store could not be opened, with the
    // platform's reason, and none may pass for "no value".
    Future<void> throws(String operation, Future<Object?> Function() call) async {
      try {
        final result = await call();
        check('$operation throws on an unreadable store', false,
            'no exception, result $result');
      } on SecureStorageException catch (e) {
        check(
            '$operation throws on an unreadable store',
            e.operation == operation &&
                e.status == SecureStorageException.storeUnavailable &&
                (e.message ?? '').isNotEmpty,
            e);
        if (operation == 'read') lines.add('NOTE the reason given: ${e.message}');
      }
    }

    await throws('read', () => storage.read(key: _marker));
    await throws('write', () => storage.write(key: 'k', value: 'v'));
    await throws('containsKey', () => storage.containsKey(key: _marker));
    await throws('readAll', () => storage.readAll());
    await throws('delete', () => storage.delete(key: _marker));
    await throws('deleteAll', () => storage.deleteAll());
  } else {
    try {
      final before = await storage.read(key: _marker);
      lines.add('NOTE the marker of an earlier run is '
          '${before == null ? 'not there' : 'there'}');

      await storage.write(key: 'check_a', value: 'one');
      check('a value is read back', await storage.read(key: 'check_a') == 'one');
      check('containsKey', await storage.containsKey(key: 'check_a'));
      check('readAll has the key',
          (await storage.readAll())['check_a'] == 'one');
      await storage.write(key: 'check_a', value: 'two');
      check('a second write replaces the value',
          await storage.read(key: 'check_a') == 'two');
      check('a key with no value reads as null',
          await storage.read(key: 'never written') == null);
      check('a key with no value is not contained',
          !await storage.containsKey(key: 'never written'));
      await storage.delete(key: 'never written');
      lines.add('PASS deleting a key with no value is not an error');
      final long = 'k' * 10000;
      await storage.write(key: 'check_long', value: long);
      check('a 10,000-byte value is read back whole',
          await storage.read(key: 'check_long') == long);
      await storage.write(key: 'check_emoji', value: 'chiave 🔑 è sicura ✅ 漢字');
      check('text outside ASCII is read back as written',
          await storage.read(key: 'check_emoji') == 'chiave 🔑 è sicura ✅ 漢字');
      await storage.write(key: 'check_a', value: null);
      check('writing null deletes', await storage.read(key: 'check_a') == null);
      await storage.delete(key: 'check_long');
      await storage.delete(key: 'check_emoji');
      check('delete removes the value',
          !await storage.containsKey(key: 'check_long'));

      await storage.write(key: _marker, value: 'left by the check');
      check('the marker is kept for the next run',
          await storage.read(key: _marker) == 'left by the check');
    } on Object catch (e, st) {
      lines.add('FAIL the check stopped: $e\n$st');
    }
  }
  final failed = lines.where((l) => l.startsWith('FAIL')).length;
  final passed = lines.where((l) => l.startsWith('PASS')).length;
  lines.add('$passed passed, $failed failed');
  return lines;
}
