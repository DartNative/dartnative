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
