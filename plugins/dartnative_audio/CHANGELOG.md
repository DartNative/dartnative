## 1.1.1

- On iOS, starting a track no longer holds up the screen. Loading the file
  and turning the app's audio on happen in the background, so a screen that
  starts its music as it opens slides in at once; the sound follows a moment
  later.
- On iOS, the lock screen artwork from a bundled picture loads in the
  background too.
- On iOS, a hot restart while a track loads, ends or answers a lock screen
  button no longer closes the app.

## 1.1.0

- Your tracks can now show on the lock screen, in Control Center and in the
  media notification, with play, pause, the scrubber, next and previous. Call
  `setNowPlaying` on the player with the track's title, artist, album and
  artwork; every press comes on the new `remoteCommands` stream. The README
  has the few lines of platform setup.
- With the video player in the same app, use dartnative_video_player 1.4.0
  or later: the two then share the lock screen, and the player shown last
  answers its buttons.
- On iOS, `AudioSession.setCategory` calls made one after another now take
  effect in that order, so the last one always stays.
- On Android, the plugin uses media3 1.9.2, the version the video player
  uses, so an app with both gets one.

## 1.0.3

- `PcmStreamPlayer` says when your audio has really been heard.
  `feedChunk` now returns a number for the chunk, and the new `chunkPlayed`
  stream reports that number once the chunk has finished playing: on iOS
  once the speaker has played it, on Android once the track's playback
  position has passed it. A chunk thrown away by `flush()` (or by `stop()`
  on iOS) is never reported.
- Use it instead of adding up durations to know when speech has ended. When
  the next chunk arrives late, the speaker waits in silence, and a sum of
  durations runs ahead of it by that wait. Stopping the player on such a sum
  cuts off the end of the audio.
- `stop()`'s description now says what each platform does with the audio not
  yet played.

## 1.0.2

- On Android, a player event that arrives during a hot restart no longer
  reaches the restarted app.

## 1.0.1

- On Android, the plugin no longer prints log lines when the app starts.
- Apps now build for the iOS simulator with Xcode 26.

## 1.0.0

- First release: play audio files, stream raw audio in real time and record
  the microphone on iOS and Android.
