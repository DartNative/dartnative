## 1.2.0

- On iOS, with DartNative 1.14.0 or later, the plugin keeps the app from being
  suspended while a database operation is in flight: opening, each statement
  and query, a whole transaction, a batch's commit, and closing. A database in
  an App Group container can be shared between an app and its notification
  service extension; the README says how.
- A write that meets another connection's write waits for it, up to 5 seconds,
  instead of failing at once with "database is locked": for example the app
  and its notification service extension, or a push handled in the background
  and the app on Android.
- A transaction left open by an isolate that ends (a hot restart in the middle
  of it, or a push handler stopped when the app opens) now rolls back at once,
  instead of leaving the database locked until the app is restarted.

## 1.1.0

- A batch has `length`, the number of operations waiting, and `commit` takes
  `continueOnError` and `exclusive`, as sqflite's batch does.

## 1.0.0

- First release: store and query data in a SQLite database on iOS and Android.
