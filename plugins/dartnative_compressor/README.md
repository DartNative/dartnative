# dartnative_compressor

Compress images and videos in DartNative with the platform's native codecs — fast, and
without the memory blow-up of doing it in Dart. iOS and Android.

## Why you'll like it

- **Native codecs** — AVFoundation on iOS, MediaCodec on Android.
- **Images and videos** — quality presets for video, a 0–100 quality for images.
- **Batteries included** — pull metadata, generate a video thumbnail, save to the gallery,
  and cancel an in-flight job.

## Highlights

- **`compressVideo(file, {quality, customBitRate, onProgress, onCompressionIdGenerated})`**: re-encode a video
  (`VideoQuality.p480` / `p720` / `p1080` / `p1440`; `customBitRate` in Mbps; `onProgress` 0→1;
  the id goes to `cancelVideoCompression(id)` to stop it).
- **`compressImage(path, {quality, maxDimension, onProgress})`** — recompress an image
  (`quality` 0–100; `maxDimension` caps the longer side).
- **`getVideoInfo` / `getImageInfo`**, **`getVideoThumbnail(file, {timeMs, maxDimension})`**,
  **`saveToGallery`**, **`cancelVideoCompression(id)`**.

## Videos

- A video that needs no compression is given back as a copy at the output path,
  never as the file you passed in, so your app can delete the result after an
  upload and the user's video stays. On iOS and Android alike that is an MP4
  under 7 MB, one under 2 Mbit a second, or one that already fits the quality
  at under 5 Mbit a second.
- An output path that is the source's own path is refused, for videos,
  pictures and still pictures alike: the call gives null and the file is left
  as it was.
- Several videos can be compressed at once, each with its own progress.
  `cancelVideoCompression(id)` stops only the compression with that id;
  `cancelAllCompressions()` stops them all.
- On Android the plugin leaves no copy of the video in the app's folders once a
  compression ends, whether it finished, failed or was cancelled.

## Gallery

`saveToGallery(file, mediaType:)` answers true only once the photo library has the
file. A missing file, a file that is not a picture or a video of that type, or a
refused permission gives false. On Android, before scoped storage, the app must hold
the permission to write to shared storage.

## Install

Requires **Android minSdk 26** (Android 8): set `minSdk = 26` in
`android/app/build.gradle.kts` — new projects default lower and the
manifest merge fails until it's raised.

```yaml
dependencies:
  dartnative_compressor: ^1.1.0   # from dartpub.dev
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

## Quick look

```dart
import 'package:dartnative_compressor/dartnative_compressor.dart';
```

Compress a video, then an image:

```dart
final smaller = await DartNativeCompressor.compressVideo(file, quality: VideoQuality.p720);
final thumb   = await DartNativeCompressor.compressImage('/path/photo.jpg', quality: 80);
```

Grab a thumbnail, then save the result to the gallery:

```dart
final poster = await DartNativeCompressor.getVideoThumbnail(file);
await DartNativeCompressor.saveToGallery(smaller!, mediaType: 'video');
```

## Platform setup

### iOS

Compression itself needs nothing. **`saveToGallery`** writes to Photos, so add an
add-only usage string to `ios/Runner/Info.plist` (without it `saveToGallery` gives
false):

```xml
<key>NSPhotoLibraryAddUsageDescription</key>
<string>Save compressed media to your photo library.</string>
```

### Android

No native setup required.

## Example

The [`example/`](./example) app compresses a picked video + image and shows the size
savings — borrow from it freely.

## Credits & license

Built directly on **AVFoundation** (iOS) and **MediaCodec** (Android).

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
