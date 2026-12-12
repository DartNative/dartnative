## 1.1.0

- A map without an API key no longer stops the app on iOS and Android. It
  stays empty, and a warning says where the key goes.
- On iOS the plugin hands the Maps SDK the key from `GMSApiKey` in
  Info.plist itself, so the key code in `AppDelegate` can go.
- New `GoogleMaps.hasApiKey` tells whether the app has a key, so you can show
  something else in the map's place.
- The plugin's own log lines no longer show in release builds.
- Lines, areas and circles: `GoogleMaps` takes `polylines`, `polygons` and
  `circles`. A polyline also takes the encoded path the Directions and
  Routes APIs return.
- Markers take a `title` and `snippet` for their info window, a `color`, an
  image (`MarkerIcon.asset`), an `anchor`, a `zIndex`, `alpha`, `rotation`,
  `flat`, `visible` and, for VoiceOver, a `semanticsLabel`. VoiceOver and
  TalkBack read a marker's title.
- A marker that keeps its id is updated in place when its fields change.
- On Android, removing a marker and clearing the markers now work.
- Marker ids with accented letters or other non-ASCII characters work.
- `onMapReady`, `onMarkerTap` and `onCameraMove` are now called. Before,
  they never were.

## 1.0.0

- First release: a native Google Maps widget for iOS and Android, with
  markers, camera control and gestures.
