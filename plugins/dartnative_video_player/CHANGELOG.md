## 1.4.1

- On Android, videos keep playing after several hot restarts in a row: the
  players of the ended session give back their video decoders at once.

## 1.4.0

- `initialize()` returns a future that completes when the video is ready,
  as in Flutter's video player, so an app that opens on a video can wait
  for it during its splash screen. A video that cannot be opened completes
  it with a `VideoPlayerException`.
- On iOS, the first video screen opened after the app starts no longer
  pauses before it slides in.
- On iOS, making a player no longer stops music playing in other apps:
  the sound switches over when the video starts playing, as in Flutter's
  video player. A player made ahead of its screen disturbs nothing.
- On iOS, the lock screen's time for a looping video starts over with the
  video, instead of stopping at the end.
- On iOS, the video player shares the lock screen with dartnative_audio
  1.1.0 and later: the player shown last answers its buttons.
- On iOS, coming back from Picture in Picture through the floating
  window no longer shows a black screen: the video flies back into its
  place in the app.
- On iOS, `pipStopped` comes as the video starts back into the app, so
  what the app shows in the video's place during Picture in Picture no
  longer flashes over the video as it lands.

## 1.3.3

- Apps built with Xcode 26 build for iOS again. The iOS part of 1.3.2 was
  built with a newer Xcode, and Xcode 26 could not link it.

## 1.3.2

- On iOS, a video left before it finished downloading now shows its first
  frame at once when it plays again.
- On Android, a player created before `runApp` keeps playing after a hot
  restart.
- On Android, player events that arrive during a hot restart no longer reach
  the restarted app.

## 1.3.1

- On iOS, opening several cached videos at once, as a feed does, no longer
  freezes the app for a moment.

## 1.3.0

- Videos can now play in Picture in Picture on iOS and Android.
- Videos can keep playing in the background, with play and pause on the lock
  screen.
- On iOS, the new `AirPlayButton` sends the video to a TV the user picks.

## 1.0.1

- On Android, the next video in a feed is already showing when it slides in.
- On Android, a cached video now plays from the phone instead of the network.
- On iOS, a video that runs out of buffer now waits and resumes instead of
  freezing.

## 1.0.0

- First release: play videos with the platform's own player on iOS and
  Android, with pre-caching and built-in or custom controls.
