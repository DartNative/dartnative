## 1.1.0

- Two videos compressed at the same time on Android each get their own
  progress and result, and the app no longer stops.
- A square cut from a picture that is not square has the size asked for,
  cut from the middle. A custom shape and a crop are sized the same way.
- A video's still picture is the frame at the time asked for, not the key
  frame before it.
- `getVideoThumbnail` takes `maxDimension`, a limit on the still picture's
  longer side.
- On iOS a video is encoded again only when it needs it: an MP4 under 7 MB,
  or one that fits the quality asked for at under 5 Mbit a second, is
  given back as it is, a video that is not an MP4 is always converted, and
  the bit rate follows the output's size.
- An MP4 under 2 Mbit a second that is larger than the quality asked for is
  given back as it is on iOS too, as on Android, since encoding it again
  would make it larger.
- A video given back as it is is always a copy at the output path, never
  the file passed in, so the app can delete the result and keep the user's
  video.
- A running video compression can be stopped: `compressVideo` gives its id
  to `onCompressionIdGenerated`, and `cancelVideoCompression`,
  `cancelAllCompressions`, `getActiveCompressions` and
  `getLastCompressionId` work with it.
- On Android cancelling a video compression stops only that one; the others
  go on.
- On Android the copy of the video the encoder makes in the app's folder is
  removed when the compression ends, however it ends.
- On iOS a video compression that cannot write its output, or cannot read
  its video (a damaged file, or one cut short), gives null instead of
  stopping the app or never answering.
- An output path that is the source's own path is refused: `compressVideo`,
  `compressImage` and `getVideoThumbnail` give null, and nothing is written
  or deleted.
- `saveToGallery` answers true only when the gallery has the file, and false
  for a missing file, a file that is not media of that type, or a refused
  permission. It always answers: a picture saved on iOS no longer leaves the
  call waiting, a file Photos cannot take no longer stops the app, and on
  Android the answer is read correctly.
- Files the plugin names itself no longer share a name when several are
  made at once.
- The plugin prints nothing unless the framework's verbose log is on.
- The plugin needs iOS 15 or later.

## 1.0.2

- Apps now build with Xcode 26.3 and later.
- On DartNative 1.8.0, run `dn pub upgrade dartnative_compressor` to get
  this version.

## 1.0.1

- On Android, a compression that finishes during a hot restart no longer
  reaches the restarted app.

## 1.0.0

- First release: compress images and videos on iOS and Android.
