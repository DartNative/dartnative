# Saldoa in Swift

The benchmark's app written in SwiftUI with no framework, to show how close
each framework comes to a native iPhone app. Its bundle id is
`in.saldoa.bench.swiftui`.

It follows the benchmark's `SPEC2.md`: the same three screens, the same
10,000 transactions and the same entrance animation. We wrote it, and the
benchmark is welcome to copy it: the folder builds unchanged as `apps/swift`
of its repository.

What it does to be fast:

- Release build, 120 Hz.
- The dashboard and the list are lazy, so what is below the screen is not
  built for the first frame.
- Each row of the list is one view, whichever kind of row it is. With the
  choice of a kind at the top, SwiftUI has to build all 10,000 rows to know
  how many there are, and a filter tap takes 170 ms instead of 36.
- Of the ways SwiftUI has to show a long list, `LazyVStack` was faster here
  than `List`: 62 ms against 78 to open Activity.
- Only the texts that show an amount listen to the eye button.

## Building

Needs Xcode, and a checkout of the
[benchmark](https://github.com/pythonhubdev/saldoa-mobile-bench) at its `v3`
branch, for the fonts:

```bash
./fonts.sh <path to the benchmark's checkout>
xcodebuild -project Saldoa.xcodeproj -scheme Saldoa -configuration Release \
  -destination generic/platform=iOS -derivedDataPath build \
  -allowProvisioningUpdates DEVELOPMENT_TEAM=<your team id>
```

The app is `build/Build/Products/Release-iphoneos/Saldoa.app`.
