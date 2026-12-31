# Saldoa in Kotlin

The benchmark's app written twice in Kotlin with no framework, to show how
close each framework comes to a native Android app:

- **`compose/`** uses Jetpack Compose, the way new Android apps are written.
  Its package is `in.saldoa.bench.kotlin`.
- **`views/`** uses Android's own views and a `RecyclerView`, with nothing
  between the app and the system. Its package is `in.saldoa.bench.views`.

Both follow the benchmark's `SPEC2.md`: the same three screens, the same
10,000 transactions, the same entrance animation and the same log lines, so
the benchmark's own scripts can measure them. We wrote them, and the
benchmark is welcome to copy them: the folder builds unchanged as
`apps/kotlin` of its repository.

What each does to be fast:

- Release builds, with R8 and resource shrinking.
- Compose reads the entrance animation while drawing, so no screen is
  composed or laid out again for it. The list gives every row a content
  type, and only the texts that show an amount listen to the eye button.
- The Views app reuses its rows, and draws a card's edges in one drawable
  instead of nested views.

## Building

Needs the Android SDK, a JDK 17 or newer, and a checkout of the
[benchmark](https://github.com/pythonhubdev/saldoa-mobile-bench) at its `v3`
branch, for the fonts:

```bash
./fonts.sh <path to the benchmark's checkout>
./gradlew :compose:assembleRelease :views:assembleRelease
adb install -r compose/build/outputs/apk/release/compose-release.apk
adb install -r views/build/outputs/apk/release/views-release.apk
```

Compile both ahead of time before measuring, as the benchmark does with
every app:

```bash
adb shell cmd package compile -m speed -f in.saldoa.bench.kotlin
adb shell cmd package compile -m speed -f in.saldoa.bench.views
```
