## 1.2.0

- `showMediaPicker(source: MediaSource.camera)` takes a photo or a video with the camera, as `image_picker`'s `ImageSource.camera`.
- `MediaPickerCamera.front` opens the front camera, where the device has one.

## 1.1.2

- On Android, photo library results that arrive during a hot restart no
  longer reach the restarted app.

## 1.1.1

- On Android, the plugin no longer prints a log line when the app starts.
- Apps now build for the iOS simulator with Xcode 26.

## 1.1.0

- First release: pick photos and videos with the system picker, or read the
  photo library to build your own picker, on iOS and Android.
