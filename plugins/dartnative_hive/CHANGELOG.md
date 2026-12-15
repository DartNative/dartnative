## 2.0.1

- A box has one opener at a time. Opening a box that another isolate or
  process has open now throws a `HiveError` that says so, instead of letting
  both write and lose each other's writes. The README says where to keep data
  that a background isolate also writes.
- On iOS, an app extension cannot open a box in an App Group container, and
  the app is warned once about a box there.
- An open retried right after a failed one (with the right encryption key,
  for example) now finds the box free.

## 2.0.0

- Hive now ships inside this package, and existing boxes open as they are.
- Writes are much faster, and nothing is lost if the app crashes or is
  killed.
- `Hive.initDartNative(path, mmap: false)` keeps the previous file storage.
- Generated adapters now come from `dartnative_hive_generator` 2.0.0.
- After upgrading, run `dn pub run build_runner build` once.

## 1.0.0

- First release: Hive for DartNative apps, started with
  `Hive.initDartNative(path)`.
