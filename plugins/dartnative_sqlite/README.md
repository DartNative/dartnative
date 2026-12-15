# dartnative_sqlite

SQLite databases for DartNative apps on iOS and Android.

## Why you'll like it

- **Familiar `sqflite`-style API** — `execute` / `insert` / `query` / `rawQuery` / batches.
- **Transactions & batches** — group writes efficiently, with `ConflictAlgorithm` for upserts.

## Highlights

- **`Sqlite.open(path, version: 1)`** → a `SqliteDatabase`.
- **`db.execute` / `rawInsert` / `rawUpdate` / `rawDelete`**, **`db.query` / `rawQuery`**.
- **`db.batch()`** — batched writes, as sqflite's: `length` counts the operations waiting, and
  `commit(continueOnError: true)` runs past a failing one.

## Install

```yaml
dependencies:
  dartnative_sqlite: ^1.2.0   # from dartpub.dev
```

```bash
dn pub get
```

## Quick look

```dart
import 'package:dartnative_sqlite/dartnative_sqlite.dart';
import 'package:dartnative_path_provider/dartnative_path_provider.dart';

final docsDir = getApplicationDocumentsDirectory();
final db = await Sqlite.open('$docsDir/app.db', version: 1);

await db.execute('CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT)');
await db.rawInsert("INSERT INTO users (name) VALUES ('Ada')");

final rows = await db.rawQuery('SELECT * FROM users'); // List<Map<String, Object?>>
```

## Platform setup

**None** — just add the dependency to your `pubspec.yaml` (above) and `dn pub get`. No iOS or
Android configuration is required.

## Sharing a database with an app extension (iOS)

An app and its notification service extension can share one database file in
an App Group container. iOS ends an app or extension that is suspended while it
holds a lock on a database there, so:

- **Every operation is guarded.** From DartNative 1.14.0 the plugin keeps the
  app or extension from being suspended while an operation is in flight:
  opening, each statement and query, a whole transaction, a batch's commit, and
  closing. There is nothing to set up. With an earlier DartNative the plugin
  works the same, without the guard.
- **Keep the database idle when the app leaves the screen.** The time iOS gives
  in the background is short: finish quick writes, and start no long
  transaction once the app is in the background.
- **A write waits for the other side's write,** up to 5 seconds, instead of
  failing with "database is locked". The same holds for two isolates of one
  app, on iOS and Android.
- **Use `transaction()` for a transaction,** not a raw `BEGIN` statement: the
  guard covers a transaction as a whole only when it runs through
  `transaction()`.
- **In a notification service extension, open the database for each push** and
  close it before you hand the notification back.
- **Keep other files that are held locked, such as Hive boxes, out of the App
  Group container.** The guard covers this plugin's own operations only.

## Example

The [`example/`](./example) app creates a table and reads it back — borrow from it freely.

Run it:

```sh
cd example
dn pub get
dn run -d <device-id>
```

The example is an official demo: free to run, no license setup. Always use `dn` for
run/build/pub commands — not the underlying SDK CLI.

## Credits & license

A thin facade over
[`sqflite_common_ffi`](https://pub.dev/packages/sqflite_common_ffi) (BSD-2-Clause).

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
