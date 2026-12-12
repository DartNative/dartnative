# dartnative_icloud

List, upload, download, move, rename and delete your app's files in the user's iCloud, and
see each transfer's progress. The files follow the user to their other Apple devices.
iOS only.

<img width="300" alt="The example app on an iPhone after its check of every call: 21 passed, 0 failed" src="https://github.com/user-attachments/assets/16735b60-05af-4417-ae85-5b52e6c5e3df">

## Why you'll like it

- **The user's own storage.** What your app saves travels with the user's Apple account
  to their other devices, and you run no server for it.
- **Familiar API.** `gather` / `upload` / `download` / `delete` / `move` / `rename`: the
  calls of the Flutter plugin `icloud_storage`, as the Presence fork of it has them.
- **Progress you can show.** An upload or a download hands you a stream of percentages
  that ends when the transfer does.

## Highlights

- **`gather({containerId})`** lists every file of the container, with its size, its dates
  and whether it is uploaded or downloaded.
- **`gatherFilesFromFolder({containerId, folderPath})`** lists one folder.
- **`upload` / `download`** copy a file in or out, with an optional `onProgress`.
- **`delete` / `move` / `rename`** work on files and folders.
- **`onUpdate`** on a listing tells you when the files change, also from another device.

## Install

```yaml
dependencies:
  dartnative_icloud: ^1.0.0   # from dartpub.dev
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

## iCloud setup

The calls work in an app that has the iCloud capability and a container. Until then every
call throws an `ICloudException` with the code `E_CTR`.

1. In your Apple Developer account, create an iCloud container, named
   `iCloud.` followed by an id of yours, such as `iCloud.com.yourcompany.yourapp`.
2. Open `ios/Runner.xcworkspace` in Xcode. On the Runner target, under **Signing &
   Capabilities**, add the **iCloud** capability, tick **iCloud Documents**, and tick your
   container. Xcode writes the entitlements:

   ```xml
   <key>com.apple.developer.icloud-container-identifiers</key>
   <array><string>iCloud.com.yourcompany.yourapp</string></array>
   <key>com.apple.developer.icloud-services</key>
   <array><string>CloudDocuments</string></array>
   <key>com.apple.developer.ubiquity-container-identifiers</key>
   <array><string>iCloud.com.yourcompany.yourapp</string></array>
   ```

3. Pass that id as `containerId` in every call.

On the user's side, someone must be signed in to iCloud on the device, with iCloud Drive on
and not turned off for your app. Otherwise the calls throw `E_CTR`, which is your cue to
tell the user.

Where a file goes in the container is yours to choose. Files under `Documents/` are the
ones the user can see in the Files app, once your `Info.plist` declares the container under
`NSUbiquitousContainers`; anything elsewhere stays out of sight.

## Quick look

```dart
import 'package:dartnative_icloud/dartnative_icloud.dart';

const containerId = 'iCloud.com.yourcompany.yourapp';

// Put a local file in iCloud.
await ICloudStorage.upload(
  containerId: containerId,
  filePath: '/path/on/the/device/photo.jpg',
  destinationRelativePath: 'photos/photo.jpg',
);

// See what is there.
final files = await ICloudStorage.gather(containerId: containerId);
for (final file in files) {
  print('${file.relativePath}: ${file.sizeInBytes} bytes');
}

// Bring a file back.
await ICloudStorage.download(
  containerId: containerId,
  relativePath: 'photos/photo.jpg',
  destinationFilePath: '/path/on/the/device/photo.jpg',
);

// Remove it. Deleting a file that is not there is not an error.
await ICloudStorage.delete(containerId: containerId, relativePath: 'photos/photo.jpg');
```

## Following a transfer

`upload` and `download` return as soon as the transfer is under way, not when it ends:
iCloud moves the bytes in its own time, also after your app is closed. To know when a
transfer ends, pass `onProgress`. It is given a stream of percentages, from 0 to 100,
that closes when the transfer is done.

```dart
final done = Completer<void>();

await ICloudStorage.upload(
  containerId: containerId,
  filePath: localPath,
  destinationRelativePath: 'backup/data.db',
  onProgress: (progress) => progress.listen(
    (percent) => print('uploaded $percent%'),
    onDone: done.complete,          // iCloud has the file
    onError: (Object e) => print(e),
  ),
);

await done.future;
```

- **Upload.** The future completes when the file is in the container on this device. From
  there iCloud uploads it, and the stream closes when iCloud reports it uploaded. A file
  already at that path is replaced; if the new file cannot be put in its place, the old one
  stays.
- **Download.** The future completes when iCloud has been asked for the file. The stream
  closes when the file is written to `destinationFilePath`; a file already there is
  replaced. An error iCloud may recover from arrives on the stream and does not close it.
  Without `onProgress` the file is written all the same, a moment later.
- Stop listening and the plugin stops following the transfer. iCloud carries on with it.

## Following the files

A listing can keep you informed. `onUpdate` is given a stream that sends the whole list
again each time something changes, whether your app changed it or another device did.

```dart
StreamSubscription<List<ICloudFile>>? subscription;

final files = await ICloudStorage.gather(
  containerId: containerId,
  onUpdate: (updates) => subscription = updates.listen(showFiles),
);
showFiles(files);

// Later:
await subscription?.cancel();   // stops the updates
```

`gatherFilesFromFolder` lists the files of one folder and the folders under it, and leaves
out files whose name has no extension.

## When a call fails

A call throws an `ICloudException`. Its `code` says which kind of failure:

| `ICloudExceptionCode` | Value | What happened |
|---|---|---|
| `iCloudConnectionOrPermission` | `E_CTR` | The container is not the app's, nobody is signed in to iCloud, or iCloud is off for the app. See [iCloud setup](#icloud-setup). |
| `fileNotFound` | `E_FNF` | There is no such file. `delete` does not throw it. |
| `nativeCodeError` | `E_NAT` | Anything else the system reported. `details` has its words. |
| `invalidArgument` | `E_ARG` | An argument did not reach the native side. |

An argument that cannot be right is refused before iCloud is asked, with an
`InvalidArgumentException`: an empty path, a name with `:` in it, a name that starts with a
dot, a path with `//` in it or that ends with `/`.

## Good to know

- **Call it from your app's main isolate**, after `DartNativePluginRegistrant.registerAll()`.
- **Paths are relative to the container**, with `/` between folders: `photos/2026/a.jpg`.
  Folders are made as needed. A listing gives a path back as you gave it, spaces and
  accents included. An accented letter is listed as one character (`é`, not `e` followed
  by an accent), which is how text written in Dart has it.
- **iCloud keeps its own copy on the device.** A file you upload is copied into the
  container, so for a while it takes its space twice; delete your own copy if you no longer
  need it.

## Platform setup

### iOS

See [iCloud setup](#icloud-setup).

### Android

iCloud is not on Android. The plugin adds nothing to an Android build, and every call
throws an `UnsupportedError` there, so an app for both platforms asks
`Platform.isIOS` before it offers iCloud.

## Example

The [`example/`](./example) app has a button for each call and a check that runs all of
them against a container. It needs the iCloud setup above with a container of your own:
without it, it shows what an app sees before the setup is done.

## Coming from `icloud_storage`

The plugin is ported from the Presence team's fork of the Flutter plugin `icloud_storage`,
and keeps its class and its calls. Code written for the original `icloud_storage` uses the
same names. Change the import, and catch `ICloudException` where you caught
`PlatformException`: the codes are the same, under `ICloudExceptionCode`. Five things
behave differently from the fork, on purpose:

- `delete` completes normally when the file is not there, and throws for any other failure.
- A listing gives each path as it was uploaded, where the fork gave spaces and accents as
  `%20` and the like.
- `upload` over a file that is there keeps the old file if the new one cannot take its
  place.
- A `delete` or a `move` that iOS cannot carry out throws an `ICloudException`, where the
  fork's call never completed.
- A `download` or a `move` of a file that is not there fails with `E_FNF`, where the fork
  said `E_NAT`.

## Credits & license

Ported from the Presence team's fork of the Flutter plugin `icloud_storage`. The plugin it started from is
[`icloud_storage`](https://github.com/deansyd/icloud_storage) by Dean Yuan (MIT). In the
port, the Flutter method channel and event channels are replaced with a native bridge over
FFI, built on the DartNative framework's runtime.

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
