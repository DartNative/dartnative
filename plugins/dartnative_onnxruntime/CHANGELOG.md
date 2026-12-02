## 1.6.7

- iOS builds work again. ONNX Runtime now comes inside the plugin instead of
  being downloaded during the build from Microsoft's server, which stopped
  serving it. The iOS runtime is ONNX Runtime 1.26.0, the same build apps
  used before.

## 1.6.6

- A result that arrives after a hot restart, or after a background task
  ends, no longer crashes the app.

## 1.6.5

- On Android, the plugin no longer prints log lines when the app starts.

## 1.6.4

- First release: run ONNX models on the device on iOS and Android, with the
  same API as `flutter_onnxruntime`.
