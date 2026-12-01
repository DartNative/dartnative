# dartnative_google_maps

Google Maps for DartNative — a native map widget with markers, lines, areas, camera control and gestures,
rendered on the platform's own Google Maps SDK (`GMSMapView` on iOS, `MapView` on Android). iOS and Android.

## Why you'll like it

- **A real native map widget** — drop `GoogleMaps` into your tree and you get a hardware-backed
  map, not a screenshot or a web view.
- **Markers, shapes, camera, gestures** — set the initial camera position, add and style markers
  (title, colour, your own icon, z-order), draw routes, areas and circles, and toggle zoom / scroll,
  all from Dart. VoiceOver and TalkBack read the markers.
- **The map types you expect** — normal, satellite, terrain, and hybrid.

## Highlights

- **`GoogleMaps(initialCameraPosition: …)`** — the native map widget.
- **`CameraPosition(latitude, longitude, zoom)`** — where the map opens.
- **`Marker(id, latitude, longitude, title:, color:, icon:)`** — pass a `markers` list, and `Polyline`, `Polygon`, `Circle` in `polylines`, `polygons`, `circles`; tap callbacks via `onMarkerTap`.
- **`mapType`** — `MapType.normal` / `satellite` / `terrain` / `hybrid`.
- **`zoomGesturesEnabled` / `scrollGesturesEnabled`**, plus `onMapReady` and `onCameraMove`.

## Install

Requires **iOS 15.0+** (the Google Maps SDK's floor): set
`platform :ios, '15.0'` in `ios/Podfile` and match the iOS Deployment
Target in Xcode — new projects default lower and `pod install` will
refuse to build until both are raised.

```yaml
dependencies:
  dartnative_google_maps: ^1.0.0   # from dartpub.dev
```

```bash
dn pub get
```

Register and initialize once, in `main()`:

```dart
void main() {
  DartNativePluginRegistrant.registerAll();
  initializeGoogleMapsPlugin();
  runApp(const MyApp());
}
```

## Quick look

```dart
import 'package:dartnative_google_maps/dartnative_google_maps.dart';

GoogleMaps(
  initialCameraPosition: const CameraPosition(
    latitude: 37.7749,
    longitude: -122.4194,
    zoom: 12,
  ),
  mapType: MapType.normal,
  markers: const [
    Marker(id: 'sf', latitude: 37.7749, longitude: -122.4194),
  ],
  onMarkerTap: (id) => print('tapped $id'),
  onCameraMove: (pos) => print('camera → ${pos.latitude}, ${pos.longitude}'),
);
```

## Setting up your API key

Google Maps needs an API key, **one per platform**, and the key is provided **natively** — never
passed in Dart. The bundled [`example/`](./example) already has all the wiring; you just create
your keys and drop them into two **gitignored** files, so nothing secret is ever committed.

### 1. Create the keys (Google Cloud console)

You need **two keys** — one for Android, one for iOS. In
[console.cloud.google.com](https://console.cloud.google.com/) (check you're in the right project),
open **APIs & Services → Credentials**, then **+ Create Credentials → API Key** twice:

**Android key**
1. Create the key, then **Edit API Key**.
2. **Application restrictions → Android apps → Add an item**:
   - **Package name** — e.g. `com.example.myapp`
   - **SHA-1 fingerprint** — from:
     ```bash
     keytool -list -v -keystore ~/.android/debug.keystore \
       -alias androiddebugkey -storepass android -keypass android
     ```
     (copy the `SHA1:` line). For release builds, add your release keystore's SHA-1 too.
3. **API restrictions → Restrict key → Maps SDK for Android → Save**.

**iOS key**
1. Create the key, then **Edit API Key**.
2. **Application restrictions → iOS apps → Add an item** → your **Bundle ID** (e.g. `com.example.myapp`).
3. **API restrictions → Restrict key → Maps SDK for iOS → Save**.

### 2. Give the keys to the app

The example already contains the wiring below — copy it into your app, then just create the two
gitignored files with your keys.

**iOS** — the key flows `Secrets.xcconfig → Info.plist`, and the plugin hands it to the Maps SDK
before the first map (no code in `AppDelegate`):

```xml
<!-- ios/Runner/Info.plist -->
<key>GMSApiKey</key>
<string>$(MAPS_API_KEY)</string>
```
```
# ios/DartNative/Debug.xcconfig and Release.xcconfig — add at the end:
#include? "Secrets.xcconfig"
```
```
# ios/DartNative/Secrets.xcconfig  ← gitignored; create it with your key
# (copy the example's ios/DartNative/Secrets.example.xcconfig template):
MAPS_API_KEY = your-ios-api-key
```

**Android** — the key flows `secrets.properties → manifestPlaceholders → manifest`
(a dedicated gitignored secrets file, NOT `local.properties`: the dn tool
rewrites `local.properties` on every run and drops unknown keys, and an empty
placeholder leaves the map empty):

```kotlin
// android/app/build.gradle.kts
import java.util.Properties
val mapsApiKey: String = run {
    val props = Properties()
    val f = rootProject.file("secrets.properties")
    if (f.exists()) f.inputStream().use { props.load(it) }
    props.getProperty("MAPS_API_KEY") ?: ""
}
// inside android { defaultConfig { … } }:
manifestPlaceholders["MAPS_API_KEY"] = mapsApiKey
```
```xml
<!-- android/app/src/main/AndroidManifest.xml, inside <application> -->
<meta-data android:name="com.google.android.geo.API_KEY" android:value="${MAPS_API_KEY}" />
```
```properties
# android/secrets.properties  ← gitignored; add your key:
MAPS_API_KEY=your-android-api-key
```

> Both `Secrets.xcconfig` and `secrets.properties` are gitignored, so your keys stay out of source
> control — the committed files only ever hold the `$(MAPS_API_KEY)` / `${MAPS_API_KEY}` placeholders.

### 3. Without a key

Without a key the map stays empty, and the plugin prints a warning that says where the key goes.
A wrong key shows a map with no tiles. `GoogleMaps.hasApiKey` tells whether a key is set, so you
can show something else in the map's place:

```dart
body: GoogleMaps.hasApiKey
    ? const GoogleMaps(initialCameraPosition: CameraPosition(latitude: 37.7749, longitude: -122.4194, zoom: 12))
    : const Center(child: Text('Add a Google Maps API key to show the map.')),
```

## API reference

### GoogleMaps

The map widget. The API key is **not** a prop — set it natively (see above).

| Prop | Type | Default | Description |
|------|------|---------|-------------|
| `initialCameraPosition` | `CameraPosition` | — | Initial camera position (required) |
| `mapType` | `MapType` | `normal` | Map rendering type |
| `zoomGesturesEnabled` | `bool` | `true` | Enable pinch-to-zoom |
| `scrollGesturesEnabled` | `bool` | `true` | Enable pan / scroll |
| `markers` | `List<Marker>` | `[]` | Markers, kept by id (see below) |
| `polylines` | `List<Polyline>` | `[]` | Lines: routes, tracks |
| `polygons` | `List<Polygon>` | `[]` | Areas with an outline and a fill |
| `circles` | `List<Circle>` | `[]` | Circles of a radius in metres |
| `onMapReady` | `void Function()` | — | Called once when the map is ready; not called without an API key |
| `onMarkerTap` | `void Function(String)` | — | Called with the marker id on tap; the info window still opens |
| `onCameraMove` | `void Function(CameraPosition)` | — | Called while the camera moves, at most once a frame |

`MapType`: `none` · `normal` · `satellite` · `terrain` · `hybrid`.

Markers and shapes are kept by `id`: one whose id stays from one build to the next is updated in
place, one whose id is gone is removed.

### Marker

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `id`, `latitude`, `longitude` | | — | Required |
| `title` | `String?` | — | Shown in the info window a tap opens; read by VoiceOver and TalkBack |
| `snippet` | `String?` | — | Shown under the title |
| `color` | `Color?` | the standard red | The pin's colour; on Android the pin takes the colour's hue |
| `icon` | `MarkerIcon?` | — | An image in place of the pin: `MarkerIcon.asset('assets/stop.png', size: Size(32, 32))` |
| `anchor` | `Offset` | `Offset(0.5, 1.0)` | The point of the icon placed on the position, as fractions of its size |
| `zIndex` | `double` | `0` | Higher is drawn on top |
| `alpha` | `double` | `1` | Opacity |
| `rotation` | `double` | `0` | Degrees, clockwise |
| `flat` | `bool` | `false` | Lies flat on the map instead of facing the screen |
| `visible` | `bool` | `true` | |
| `semanticsLabel` | `String?` | the title | What VoiceOver reads. On Android, TalkBack reads the title and snippet |

`MarkerIcon.asset` takes an image declared under `dartnative: assets:` in `pubspec.yaml`, and picks its
`2.0x/` or `3.0x/` variant for the screen.

### Polyline, Polygon, Circle

```dart
GoogleMaps(
  initialCameraPosition: const CameraPosition(latitude: 37.7749, longitude: -122.4194, zoom: 13),
  polylines: const [
    // points: [...], or the encoded path the Directions and Routes APIs return:
    Polyline(id: 'route', encodedPath: '_p~iF~ps|U_ulLnnqC_mqNvxq`@', color: Color(0xFF36E7A6), width: 5),
  ],
  polygons: const [
    Polygon(id: 'area', points: [LatLng(37.78, -122.42), LatLng(37.78, -122.40), LatLng(37.76, -122.41)],
        fillColor: Color(0x4436E7A6), strokeColor: Color(0xFF36E7A6), strokeWidth: 2),
  ],
  circles: const [
    Circle(id: 'zone', center: LatLng(37.7749, -122.4194), radius: 500,
        fillColor: Color(0x338B7CFF), strokeColor: Color(0xFF8B7CFF), strokeWidth: 2),
  ],
)
```

| Shape | Fields |
|-------|--------|
| `Polyline` | `id`, `points` or `encodedPath`, `color`, `width` (logical pixels, default 10), `geodesic`, `zIndex`, `visible` |
| `Polygon` | `id`, `points`, `holes`, `fillColor`, `strokeColor`, `strokeWidth`, `geodesic`, `zIndex`, `visible` |
| `Circle` | `id`, `center`, `radius` (metres), `fillColor`, `strokeColor`, `strokeWidth`, `zIndex`, `visible` |

Colours default to black and widths to 10, as in `google_maps_flutter`.

`GoogleMaps.hasApiKey` (static, `bool`): whether the app has a key, `GMSApiKey` in Info.plist on
iOS and the `com.google.android.geo.API_KEY` metadata on Android. It does not check that the key
is valid.

## Example

The [`example/`](./example) app shows a live map with markers and camera control — and the full,
working API-key wiring — borrow from it freely.

## Credits & license

Adapted from Flutter's official [`google_maps_flutter`](https://pub.dev/packages/google_maps_flutter)
(BSD-3-Clause), reworked to run natively on DartNative atop the Google Maps SDKs.

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
