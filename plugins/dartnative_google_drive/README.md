# dartnative_google_drive

List, upload, download, move, rename and delete your app's files in the user's Google
Drive, and see each transfer's progress. Large uploads resume after a dropped connection.
Works with any sign-in, on iOS and Android.

<img width="300" alt="The example app on an iPhone: a button for each call, in the app's hidden Drive folder" src="https://github.com/user-attachments/assets/2601f89a-0b9d-41e4-a29c-00c66885a83a"> <img width="300" alt="The example app on an Android phone, with the same buttons" src="https://github.com/user-attachments/assets/f332585b-450c-4da8-b173-bb859bd52e70">

## Why you'll like it

- **The user's own storage.** What your app saves lives in the user's Google Drive, on
  every phone the user signs in on, and you run no server for it.
- **The calls you know from iCloud.** `gather` / `upload` / `download` / `delete` /
  `move` / `rename`, with the names and the parameters of `dartnative_icloud`, so one piece
  of code can offer both.
- **Large files, safely.** An upload goes out in parts and, after a dropped connection,
  goes on from where Drive is. A file in Drive, or on the device, is replaced only once
  the new one is complete.
- **Progress you can show.** An upload or a download hands you a stream of percentages
  that ends when the transfer does.
- **Any sign-in.** The plugin asks a function of yours for the access token, and for a
  fresh one when Google refuses it.

## Highlights

- **`GoogleDrive(root: ..., accessToken: ...)`** works in the app's hidden folder
  (`GoogleDriveRoot.appData`) or in the user's My Drive, among the files your app made
  (`GoogleDriveRoot.myDrive`).
- **`gather()`** lists every file under the root, with its path, its size and its dates.
- **`gatherFilesFromFolder(folderPath: ...)`** lists one folder and the folders under it.
- **`everyCopy: true`**, on either listing, also lists the copies no path reaches, when
  Drive holds several folders or files of one name.
- **`upload` / `download`** copy a file up or down, with an optional `onProgress`.
- **`delete` / `move` / `rename`** work on files and folders.
- **`downloadById` / `uploadById` / `deleteById`** reach one file or folder by its id,
  such as one of those copies, and **`uploadToFolder`** puts a file into a folder given
  by its id; each listed file gives its folder's id as `parentId`.
- **`folderIn`** finds or makes a folder inside a folder given by its id, from
  `GoogleDriveRoot.folderId` down, so an app can work by ids with no path at all.

## Install

```yaml
dependencies:
  dartnative_google_drive: ^1.1.0   # from dartpub.dev
```

```bash
dn pub get
```

```dart
void main() {
  DartNativePluginRegistrant.registerAll();
  runApp(const MyApp());
}
```

The plugin is written in Dart only. Its requests go through `dartnative_http`, which comes
with it, and which the plugin registrant `dn pub get` writes for your app loads.

## Google Cloud setup

Google lets an app reach a user's Drive through an OAuth client of a Google Cloud project
that has the Drive API turned on. Until that is set up, your sign-in cannot ask for the
scopes below, and a call made with a token that lacks its scope throws a
`GoogleDriveException` with the code `E_CTR`.

In the [Google Cloud console](https://console.cloud.google.com):

1. **A project.** Create one, or pick the one your app already uses.
2. **The Drive API.** Under **APIs & Services > Library**, find **Google Drive API** and
   click **Enable**.
3. **The consent screen.** Under **Google Auth platform > Branding**, give your app's name
   and a support email. Under **Audience**, pick **External** for an app anyone can use,
   and while it is in testing, add the Google accounts you test with as **test users**.
   Under **Data Access**, add the scope of each root you use:

   | Root | Scope |
   |---|---|
   | `GoogleDriveRoot.appData` | `https://www.googleapis.com/auth/drive.appdata` |
   | `GoogleDriveRoot.myDrive` | `https://www.googleapis.com/auth/drive.file` |

   Google lists both as non-sensitive scopes. In code, `GoogleDriveRoot.appData.scope`
   gives the first.
4. **An OAuth client for each platform**, under **Google Auth platform > Clients > Create
   client**:
   - **iOS.** The application type **iOS**, and your app's bundle ID (in Xcode, on the
     Runner target, under **General**). Google gives you a client ID that ends in
     `.apps.googleusercontent.com`.
   - **Android.** The application type **Android**, your app's package name (the
     `applicationId` in `android/app/build.gradle.kts`), and the SHA-1 fingerprint of the
     certificate the app is signed with. For the debug builds made on your computer, this
     prints it:

     ```bash
     keytool -list -v -keystore ~/.android/debug.keystore \
       -alias androiddebugkey -storepass android -keypass android
     ```

     For an app that Google Play signs, copy the SHA-1 from the app signing page of the
     Play Console. A debug build and a release build are signed with different
     certificates, so each gets an Android client of its own.
   - **Web application.** Google's Android guide asks for one too, and a sign-in built on
     Android's Credential Manager takes its client ID, often called the server client ID.
5. **Your sign-in** takes the client ID its documentation asks for, and asks the user for
   the scope of step 3. To keep IDs out of your source, pass them when you build:

   ```bash
   dn run --dart-define=GOOGLE_CLIENT_ID=1234-abcd.apps.googleusercontent.com
   ```

   ```dart
   const clientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
   ```

## Quick look

`myAccessToken` below is your app's function that asks its sign-in for the token: see
[The access token](#the-access-token).

```dart
import 'package:dartnative_google_drive/dartnative_google_drive.dart';

final drive = GoogleDrive(
  root: GoogleDriveRoot.appData,
  accessToken: myAccessToken,
);

// Put a local file in Drive. Folders are made as needed.
await drive.upload(
  filePath: '/path/on/the/device/notes.db',
  destinationRelativePath: 'backups/notes.db',
);

// See what is there.
final files = await drive.gather();
for (final file in files) {
  print('${file.relativePath}: ${file.sizeInBytes} bytes');
}

// Bring a file back.
await drive.download(
  relativePath: 'backups/notes.db',
  destinationFilePath: '/path/on/the/device/notes.db',
);

// Remove it. Deleting a file that is not there is not an error.
await drive.delete(relativePath: 'backups/notes.db');
```

## The access token

The plugin signs nobody in. It calls a function of yours before each request, and your
sign-in gives the token. With `dartnative_social_sign_in` (1.1.0 or later):

```dart
import 'package:dartnative_social_sign_in/social_sign_in.dart';

const google = GoogleSignIn(
  scopes: ['https://www.googleapis.com/auth/drive.appdata'],
);

GoogleSignInAccount? _account;

Future<String?> myAccessToken({required bool refresh}) async {
  if (refresh) await _account?.clearAuthCache();
  try {
    _account = await google.signInSilently(suppressErrors: false);
  } on GoogleSignInException catch (e) {
    if (e.code != GoogleSignIn.kSignInRequiredError) rethrow; // a network failure
    _account = null; // nobody signed in, or Drive not granted
  }
  return _account?.authentication.accessToken;
}
```

From a tap, such as "Back up to Google Drive", `await google.signIn()` shows the account
picker and asks the user for the scope; after that, the function above gets a token without
a screen, also after the app was closed.

- The token is an OAuth 2.0 access token of the signed-in Google account, with the scope
  of the root (`drive.appdata` or `drive.file`). Ask for that scope when the user turns on
  the feature that needs Drive.
- With `refresh: false`, give a token that is valid now. The function is called before
  every request, so it should not take long. The one above takes about a tenth of a
  second on a current Android phone.
- When Google refuses a token (it lasts about an hour), the plugin asks once with
  `refresh: true` and sends the request again; an upload or a download then goes on where
  it was. Requests refused at the same moment share that one fresh token.
- When the function returns null or an empty string, or Google refuses the fresh token
  too, the call throws `E_CTR`. An exception your function throws reaches the caller as
  it is.

## Following a transfer

`upload`, `download` and their versions by id complete when the transfer is over: the
plugin moves the bytes itself while your app runs. To show how far it is, pass
`onProgress`. It is given a stream of percentages, from 0 to 100, that ends with 100 when
the transfer is done.

```dart
final file = await drive.upload(
  filePath: localPath,
  destinationRelativePath: 'backups/photos.zip',
  onProgress: (progress) => progress.listen(
    (percent) => print('uploaded $percent%'),
    onError: (Object e) {}, // the call throws it too
  ),
);
print('Drive has ${file.sizeInBytes} bytes, as file ${file.id}');
```

- **Upload.** The file goes out in parts of `uploadChunkSize` bytes (8 MiB unless you set
  it), read from the local file one part at a time. When the connection drops or Google
  asks the app to slow down, the upload waits, asks Drive how far it is, and goes on from
  there, within the same call. A file already at that path keeps its old content until
  the last byte is in, and keeps its id.
- **Download.** The content is written as it arrives to a hidden file next to the
  destination, which takes the destination's name once it is complete. A file already
  there stays as it was until then, and stays if the download fails. When the connection
  drops, the download asks for the rest of the file.
- **A failure** is thrown by the call, and put on the stream before the stream ends.
- **Stop listening** and the figures stop; the transfer goes on.
- **A transfer lives inside its call.** When the app is closed or restarted in the middle,
  the next call starts that transfer again from the beginning; nothing left behind gets in
  its way.

## Working by id

Every file a listing or an upload gives has an `id`, which stays the same when the file is
replaced, moved or renamed, and a `parentId`, the id of the folder that holds it. With
them, your app can come back to a file or a folder without its path:

```dart
final files = await drive.gather();
final notes = files.firstWhere((f) => f.relativePath == 'backups/notes.db');

// Bring it back, put new content in it, and remove it, by its id.
await drive.downloadById(id: notes.id, destinationFilePath: localPath);
await drive.uploadById(id: notes.id, filePath: localPath);
await drive.deleteById(id: notes.id);

// Put a file into the same folder, by the folder's id.
await drive.uploadToFolder(
  folderId: notes.parentId!,
  name: 'notes-before.db',
  filePath: olderPath,
);
```

**Paths or ids.** A path is found by looking its names up, one folder at a time, and when
several items in a folder share a name, it means the one made first. An id always means
one item, wherever it is and whatever it is called, and a call by id looks no name up. Use
paths for the files your app names and finds by name; keep ids when it must come back to
exactly the file or folder it found, also one no path reaches.

**With no path at all.** Start at the root's id, find or make your folders with
`folderIn`, put files in with `uploadToFolder`, and keep the ids the calls give:

```dart
final root = GoogleDriveRoot.appData.folderId;
final backups = await drive.folderIn(folderId: root, name: 'backups');
final file = await drive.uploadToFolder(
  folderId: backups,
  name: 'notes.db',
  filePath: localPath,
);

// Keep backups and file.id. Later, also after the app was closed:
await drive.downloadById(id: file.id, destinationFilePath: localPath);
await drive.uploadById(id: file.id, filePath: localPath);
await drive.deleteById(id: file.id);
```

- **An id** comes from a listing, an upload or `folderIn`, and a folder's id also from a
  file's `parentId` or from the code that made the folder. A call by id reaches any file
  or folder the access token can reach, whichever root it was made in.
- **`folderIn`** gives the id of the folder of that name inside the folder given: the one
  made first when there are several, as a path chooses, and a new one, beside any file of
  that name, when there is none. It asks Drive each time, so it never gives the id of a
  folder that is gone: one request when the folder is there, four when it is made. A
  parent Drive does not have, a file, or a folder in the trash gets `E_FNF`, and nothing
  is made.
- **`downloadById`** writes the local file as `download` does, with the same progress.
  When the connection holds, it sends two requests: the file's description, then its
  content.
- **`uploadById`** puts new content in the file, which keeps its id, its name and its
  folder. The content goes out as `upload` sends it, with the same progress. When the
  connection holds, it sends two requests and one for each part.
- **`uploadToFolder`** puts a file into the folder under the name given: over the file of
  that name made first there, which keeps its id, or as a new file. It makes no folder.
  When the connection holds, it sends three requests and one for each part. A folder id
  Drive does not have, or the id of a file or of a folder in the trash, gets `E_FNF`, and
  nothing is made anywhere.
- **What the uploads by id give back**: the file with its `id`, its `parentId`, its size
  and its dates, and its name alone as `relativePath`, since they do not look at the
  folders above it.
- **Not a file**: the id of a folder, of one of Google's own documents, of a shortcut or of
  an item in the trash gets `E_FNF` from `downloadById` and `uploadById`, and nothing
  changes.
- **`deleteById`** removes that one item for good, with everything in it when it is a
  folder; another of the same name stays. It sends one request, and an id Drive does not
  have is not an error. After it, the next call by path looks its folders up again.
- **The root's id** is `GoogleDriveRoot.folderId`: the alias `appDataFolder` or `root`,
  which Drive takes wherever a folder's id goes. The listings and the calls by path give
  it as the `parentId` of a file at the top, and `uploadById` gives the id Drive gives the
  root. Drive, `uploadToFolder` and `folderIn` take either.
- **At the same moment**, calls on one id run one after the other, and so do two
  `uploadToFolder` calls for one folder and one name. Calls that need one folder at once,
  with `folderIn` or by path, make it once when they give its parent by the same id. An
  `upload` by path and an `uploadToFolder` that reach one folder and name at the same
  moment can make two files of that name, as two devices can.

### Copies of one name

Drive lets several folders, or several files, in one folder share a name. The plugin never
makes two of one name itself, but other code can, such as an earlier version of your app
built on another library; in My Drive the user can also rename or move a folder next to
one of the same name. A path then names the one made first, at every level:
`backups/notes.db` is the `notes.db` made first in the `backups` folder made first. The
listings follow the paths, so they show that file only.

To see the others, ask a listing for every copy. It walks every folder and lists every
file, so several files can come with one path, each with its own `id` and `parentId`. Files
with one path come in the order the paths choose among them, so when a path names one of
them, it is the first. The calls by id then reach exactly the file or folder you pick.

```dart
final files = await drive.gather(everyCopy: true);
for (final file in files) {
  print('${file.relativePath}: ${file.sizeInBytes} bytes, id ${file.id}');
}

// Bring one copy back, then remove it.
await drive.downloadById(id: files.last.id, destinationFilePath: localPath);
await drive.deleteById(id: files.last.id);
```

- **`delete`** by path removes every item of that name in the folder the path names; a
  copy in another folder of the same path stays.
- **`gatherFilesFromFolder(folderPath: ..., everyCopy: true)`** lists what is under every
  folder with that path: it looks into every copy of each folder on the way.
- **The cost.** A listing sends one request for each folder it walks, more for a folder of
  many items, and a listing of every copy walks every copy. `parentId` costs nothing.

## When a call fails

A call throws a `GoogleDriveException`. Its `code` says which kind of failure:

| `GoogleDriveExceptionCode` | Value | What happened |
|---|---|---|
| `signInOrPermission` | `E_CTR` | No token, a token Google refused twice, a token without the root's scope, or the Drive API is off for the project. See [Google Cloud setup](#google-cloud-setup). |
| `fileNotFound` | `E_FNF` | There is no such file, or for `uploadToFolder` no such folder. `delete` and `deleteById` do not throw it. |
| `storageFull` | `E_FULL` | The user's Google storage is full. Drive took nothing. |
| `network` | `E_NET` | The request did not get through, after a few tries. |
| `otherError` | `E_NAT` | Anything else; `details`, `statusCode` and `reason` have Google's words. Also a local file that cannot be read or written. |
| `invalidArgument` | `E_ARG` | An argument that cannot be right, refused before Google is asked: an empty path, a path with `//` in it or that starts or ends with `/`, a name that is empty, `.` or `..` or holds a `/`, an id with a character other than letters, digits, `-` and `_`, or `root` or `appDataFolder` as the id of a file. |

`E_CTR`, `E_FNF` and `E_NAT` mean the same as in `dartnative_icloud`.

Before a call gives up, a request that met a network failure, a 429, a 5xx or one of
Drive's rate limits is tried again, up to five times, waiting about 1, 2, 4, 8 and 16
seconds, as Google advises.

## Good to know

- **Use a `GoogleDrive` on one isolate**: the one that made it, usually your app's main
  isolate. Your token function runs there too. Call `close()` when you are done with it.
- **Paths are relative to the root**, with `/` between folders: `backups/phone/notes.db`.
  A name may hold any character but `/`, and folders are made as needed.
- **Two files with one name.** Drive lets two files in one folder share a name. When that
  happens, a path names the one made first, in every call and on every device; a listing
  shows that one only, and `upload` replaces its content. `delete` removes all of them.
  When a file and a folder share a name, the path names the file. A listing with
  `everyCopy: true` shows the others, and the calls by id reach them: see [Copies of one
  name](#copies-of-one-name).
- **The hidden folder** (`appData`) is your app's alone: the user does not see it in Drive.
  Google deletes it when the user uninstalls your app from their Drive, and the user can
  delete it. A file there cannot be moved to My Drive.
- **My Drive** (`myDrive`): the user sees the folders and files your app makes, and can
  rename, move or delete them; the plugin finds a file at the path where it is now. A
  `GoogleDrive` object remembers the folders it has found, so one made before such a change
  can still reach a folder by its old path: make a new object to start from what Drive
  holds now. Your app reaches only the files it made, or that the user opened with it.
- **`delete` is for good.** Drive deletes the files without putting them in the trash.
- **Google's own documents** (Docs, Sheets, Slides) and shortcuts are not listed, and their
  paths are not found: they have no bytes to download.
- **Memory.** An upload holds one part of the file at a time while it goes out; a smaller
  `uploadChunkSize` (a multiple of 256 KiB) holds less and sends more requests. A download
  holds about 1 MB at most before it is written.
- **No cache and no cookies.** Every answer comes from Drive itself.
- **While your consent screen is in testing**, only its test users can sign in, and Google
  makes their refresh tokens expire after 7 days.
- **Google's limits.** A user can upload 750 GB a day to Drive.
- **Logs.** The plugin prints nothing. In debug builds it notes its retries in the debug
  log, with no token, file name or path.

## Platform setup

### iOS

No native setup for the plugin. Your sign-in has its own, usually the iOS client ID and a
URL scheme in `Info.plist`.

### Android

No native setup for the plugin: `dartnative_http` declares the `INTERNET` permission. Your
sign-in has its own.

## Pairs with dartnative_icloud

The calls have the same names, so one interface of yours can serve both: iCloud for users
who prefer it on iPhone, Google Drive everywhere.

```dart
import 'dart:async';

import 'package:dartnative_google_drive/dartnative_google_drive.dart';
import 'package:dartnative_icloud/dartnative_icloud.dart';

/// Backups in the user's own cloud, whichever it is.
abstract interface class CloudBackup {
  Future<void> save(String localPath, String cloudPath);
  Future<void> restore(String cloudPath, String localPath);
  Future<List<String>> list();
}

class DriveBackup implements CloudBackup {
  DriveBackup(this.drive);
  final GoogleDrive drive;

  @override
  Future<void> save(String localPath, String cloudPath) =>
      drive.upload(filePath: localPath, destinationRelativePath: cloudPath);

  @override
  Future<void> restore(String cloudPath, String localPath) =>
      drive.download(relativePath: cloudPath, destinationFilePath: localPath);

  @override
  Future<List<String>> list() async =>
      [for (final file in await drive.gather()) file.relativePath];
}

class ICloudBackup implements CloudBackup {
  ICloudBackup(this.containerId);
  final String containerId;

  @override
  Future<void> save(String localPath, String cloudPath) async {
    final done = Completer<void>();
    await ICloudStorage.upload(
      containerId: containerId,
      filePath: localPath,
      destinationRelativePath: cloudPath,
      onProgress: (progress) => _endOf(progress, done),
    );
    await done.future; // iCloud has sent it
  }

  @override
  Future<void> restore(String cloudPath, String localPath) async {
    final done = Completer<void>();
    await ICloudStorage.download(
      containerId: containerId,
      relativePath: cloudPath,
      destinationFilePath: localPath,
      onProgress: (progress) => _endOf(progress, done),
    );
    await done.future; // the local file is written
  }

  @override
  Future<List<String>> list() async => [
    for (final file in await ICloudStorage.gather(containerId: containerId))
      file.relativePath,
  ];

  static void _endOf(Stream<double> progress, Completer<void> done) =>
      progress.listen(null, onDone: done.complete, onError: (Object e) {
        if (!done.isCompleted) done.completeError(e);
      });
}
```

Where they differ:

- **No container id.** A `GoogleDrive` holds its root and its token function, so the calls
  take neither.
- **When the future completes.** Drive's `upload` and `download` complete when the
  transfer is over; iCloud's complete when it is under way, and its stream ends when it is
  over. Waiting for the stream's end, as above, works for both.
- **No `onUpdate`.** A Drive listing is not told of later changes: list again.
- **`gatherFilesFromFolder`** lists files without an extension too.
- **Names.** Drive takes a `:` in a name and a name that starts with a dot, which iCloud
  refuses. For one piece of code for both, keep to names both take.
- **Arguments.** A wrong argument throws a `GoogleDriveException` with the code `E_ARG`;
  iCloud throws its `InvalidArgumentException`.
- **Copies and ids.** `everyCopy`, `parentId` and the calls by id are Drive's alone: an
  iCloud folder holds one item of a name.
- **Platforms.** Drive works on iOS and Android; iCloud on iOS only.

## Example

The [`example/`](./example) app has a button for each call, a switch between the app's
hidden folder and My Drive, and a check that runs every call against Drive, with a large
file and a token Drive refuses in the middle of a transfer. It signs in with
`dartnative_social_sign_in` and needs OAuth clients of your own, which it takes with
`--dart-define`; its README has the steps. Without them it shows what an app sees before
its setup is done.

## Credits & license

First-party DartNative plugin, free to use in any DartNative app. Distributed through
[dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
