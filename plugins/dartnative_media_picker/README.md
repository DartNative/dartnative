# dartnative_media_picker

Pick photos and videos in two ways: with the system picker, or with a picker you
design yourself. For your own design, the plugin gives you the albums, photos and
thumbnails from the device's library, and you build the screen with your own widgets.

| Example app | System picker | Custom UI |
|---|---|---|
| ![The example app's home screen](https://raw.githubusercontent.com/DartNative/dartnative/main/plugins/dartnative_media_picker/screenshots/demo.jpg) | ![The system picker on iOS](https://raw.githubusercontent.com/DartNative/dartnative/main/plugins/dartnative_media_picker/screenshots/system-picker.jpg) | ![A custom picker showing albums and photos from the library](https://raw.githubusercontent.com/DartNative/dartnative/main/plugins/dartnative_media_picker/screenshots/gallery.jpg) |

The example app and the two supported pickers: the system picker, which needs no photo
permission, and a custom UI that reads the photo library through `gallery.dart`, here
showing albums and a library of more than 50,000 photos.

## Why you'll like it

- **You can design your own picker.** Albums, photos and thumbnails come from the
  device's library, and the screen is made of your own widgets.
- **The system picker needs no photo permission.** It opens `PHPicker` on iOS. On
  Android it opens the Photo Picker for images, and the system file picker for videos.
- **Large libraries are fine.** Photos load one page at a time, and `GalleryThumb`
  draws the thumbnails natively.
- **`showMediaPicker()` covers the common cases.** It picks one or several images,
  videos or both, or opens the camera.

## System picker or custom UI

| | System picker | Custom UI |
|---|---|---|
| Import | `dartnative_media_picker.dart` | `gallery.dart` |
| What the user sees | `PHPicker` on iOS, the Photo Picker on Android (the system file picker for videos and mixed picks) | your own widgets |
| Photo permission | not needed | needed |
| What you can do | pick one or several images, videos or both, or open the camera | list albums and photos, show thumbnails, get the full files, save and delete |

You can use one or both. Only the custom UI needs photo permission, which is why it
has its own import. The plugin doesn't add that permission to your app, so an app that
only uses the system picker never asks for it.

## Install

```yaml
dependencies:
  dartnative_media_picker: ^1.2.0   # from dartpub.dev
```

```bash
dn pub get
```

Register your plugins once, in `main()`:

```dart
void main() {
  DartNativePluginRegistrant.registerAll();
  runApp(const MyApp());
}
```

## Use the system picker

```dart
import 'package:dartnative_media_picker/dartnative_media_picker.dart';

final files = await showMediaPicker(
  type: MediaPickerType.imagesAndVideos,
  maxSelection: 5,
);

for (final file in files) {
  print('${file.type}: ${file.path}');
}
```

Without arguments, `showMediaPicker()` picks one image. If the user cancels, you get
an empty list.

Each `MediaFile` has a `path`, a `name` and a `type` (`"image"` or `"video"`). The
file is a copy in your app's temporary folder, so move it somewhere else if you want
to keep it.

`maxSelection: 0` means no limit on iOS. Android works differently:

- `maxSelection: 0` picks a single item, so pass the limit you want.
- For images, keep the limit at 100 or less. Above the phone's own maximum, the
  picker doesn't open and you get an empty list.
- For videos and mixed picks, the system file picker can't show your limit. If the
  user selects more, you get the first `maxSelection` files.

## Take a photo or video

```dart
try {
  final photo = await showMediaPicker(source: MediaSource.camera);
  if (photo.isNotEmpty) setState(() => _avatar = File(photo.first.path));
} on MediaPickerException catch (e) {
  print(e.message);
}
```

Use `type: MediaPickerType.videos` to record a video, and
`camera: MediaPickerCamera.front` to start with the front camera. On Android, some
camera apps ignore this and open the back camera.

If the camera can't open, `e.code` tells you why:

| Code | Meaning |
|---|---|
| `no_camera` | The device has no camera, or no camera app |
| `camera_access_denied` | The user turned off camera access for your app |
| `missing_usage_description` | `Info.plist` has no `NSCameraUsageDescription` or, for videos, no `NSMicrophoneUsageDescription` (iOS) |

The iOS simulator can't take pictures. Use a real device or the Android emulator.

## Build a custom UI

Use this when the system picker doesn't fit your design, for example when you want the
photo grid inside your own sheet, with your own selection badges or album menu.

Ask for permission, then load the first photos:

```dart
import 'package:dartnative_media_picker/gallery.dart';

final status = await MediaGallery.permission(request: true);
if (status == GalleryPermission.granted || status == GalleryPermission.limited) {
  final photos = await MediaGallery.assets(limit: 60); // newest first
  setState(() => _photos = photos);
}
```

`limited` means the user shared only some of their photos (Selected Photos on iOS,
and the same option on Android 14 and later). Everything still works, but you only see
the ones they chose.

If the user says no, iOS doesn't ask again: calling `permission(request: true)` a
second time shows nothing. Send them to the Settings app instead.

Then show them however you like. Here is a grid with a check mark on the selected
photos:

```dart
GridView.builder(
  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3),
  itemCount: _photos.length,
  itemBuilder: (context, index) {
    final photo = _photos[index];
    return GestureDetector(
      onTap: () => setState(() {
        if (!_selected.remove(photo.id)) _selected.add(photo.id);
      }),
      behavior: HitTestBehavior.opaque,
      child: Stack(
        children: [
          Positioned.fill(child: GalleryThumb(assetId: photo.id, size: 120)),
          if (_selected.contains(photo.id))
            const Positioned(
              top: 6,
              right: 6,
              child: Icon(Icons.check_circle, color: Colors.white),
            ),
        ],
      ),
    );
  },
)
```

`GalleryThumb` is a native image view. It gets the thumbnail straight from the photo
library, so the images never pass through Dart. `assets()` loads one page at a time,
so you don't have to read a library of thousands of photos to show the first screen.

When the user is done, get the full files:

```dart
for (final id in _selected) {
  final file = await MediaGallery.file(id);
  print(file.path);
}
```

Only do this for photos the user picked. On iOS the original may still be in iCloud,
and then it has to download first.

| You want to | Use |
|---|---|
| Load more as the user scrolls | `MediaGallery.assets(offset: 60, limit: 60)` |
| Include videos | `type: GalleryMediaType.all` in `assets()` and `albums()` |
| Tell videos from photos | `photo.isVideo`, and `photo.duration` for the length |
| List the albums | `MediaGallery.albums()`, each with its name and photo count. The first one holds everything |
| Show one album | `MediaGallery.assets(albumId: album.id)` |
| Get a thumbnail as a file | `MediaGallery.thumbnail(photo.id)` |
| Know when the library changes | Listen to `MediaGallery.changes`, then load your photos again |

If something goes wrong, for example because the permission is missing, `MediaGallery`
throws a `MediaGalleryException`. Its `message` says what happened.

### Save and delete

```dart
final id = await MediaGallery.save(path, albumName: 'My App');
final deleted = await MediaGallery.delete([id]);
```

On iOS, call `MediaGallery.permission(request: true)` before you save, even if your app
does nothing else with the library. Without it, `save()` throws.

`save()` creates the album if it doesn't exist yet. For a video, pass `isVideo: true`.

`delete()` may ask the user to confirm first:

- **iOS** always asks.
- **Android 11 and later** asks, except for photos your app saved itself.
- **Android 10 and older** never asks, and can usually delete only the photos your app
  saved itself.

You get back the ids of the photos that were deleted. If the user says no, the photos
stay and their ids are not in the list.

## Platform setup

The system picker needs no setup. The rest depends on what you use.

### iOS

Add the keys you need to `ios/Runner/Info.plist`. iOS shows the text of each one to the
user when it asks for permission.

| If you | Add |
|---|---|
| Take photos | `NSCameraUsageDescription` |
| Record videos | `NSCameraUsageDescription` and `NSMicrophoneUsageDescription` |
| Build a custom UI | `NSPhotoLibraryUsageDescription` |
| Save to the library | `NSPhotoLibraryUsageDescription` and `NSPhotoLibraryAddUsageDescription` |

```xml
<key>NSCameraUsageDescription</key>
<string>Take a photo for your profile.</string>
```

### Android

The camera needs no setup. If your app already declares
`android.permission.CAMERA` for something else, the user is asked for it first.

To build a custom UI, add these to your app's `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
<uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
<uses-permission android:name="android.permission.READ_MEDIA_VISUAL_USER_SELECTED" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"
    android:maxSdkVersion="32" />
```

`READ_MEDIA_VISUAL_USER_SELECTED` is for users who share only some of their photos on
Android 14 and later. Without it, you never get `limited`.

Saving needs no permission on Android 10 and later. To save on older versions, add
`WRITE_EXTERNAL_STORAGE` with `android:maxSdkVersion="28"`, and ask the user for it in
your app: `MediaGallery.permission()` only asks for read access.

## Example

The app in [`example/`](./example) shows the system picker, and a custom UI with
albums, a photo grid, selection, saving and deleting.

```bash
cd example && dn run
```

## Credits & license

Adapted from Flutter's
[`image_picker`](https://github.com/flutter/packages/tree/main/packages/image_picker)
(`image_picker_ios` / `image_picker_android`, BSD-3-Clause) and
[`photo_manager`](https://github.com/fluttercandies/flutter_photo_manager)
(Apache-2.0, by way of a private Presence Network Inc. fork), reworked to run
natively on DartNative.

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
