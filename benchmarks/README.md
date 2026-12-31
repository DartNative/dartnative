# Benchmarks

Measurements of DartNative against other ways of building the same screen,
each in its own folder with everything needed to run it again: the apps,
the scripts that drive and measure them, and the numbers they produced.

| Folder | What it measures |
| --- | --- |
| [`scrollable/`](scrollable/) | Scrolling a list and a grid of cards: DartNative, React Native (Legend List, FlashList, FlatList) and the platform's own UIKit and RecyclerView, on the same phones. |
| [`json/`](json/) | Fetching JSON over HTTPS and decoding it to Dart objects: DartNative against Flutter's own routes (`jsonDecode`, `compute`, `package:http` and the platform clients). |
| [`frameworks_comparison/`](frameworks_comparison/) | The same shop app in DartNative, Flutter, React Native, Native Shell and Whisker, launched to its first frame and to its Home screen's content, measured with the tools of an independent benchmark whose own repository has every app it has built. |
| [`saldoa/`](saldoa/) | A personal finance app on an Android phone and an iPhone: cold start, screen changes, taps, scrolling, memory, CPU and app size, DartNative against Flutter, NativeShell, React Native and the same app in Kotlin or Swift, measured with an independent benchmark's own scripts and a few of ours, for anyone to reuse. |
| [`hot_reload/`](hot_reload/) | Hot reload, from saving a file to the change on the screen: DartNative and Flutter, a small and a medium app, from the editor and from the terminal, on the iOS simulator with debug builds, as hot reload runs. |
| [`shared_preferences/`](shared_preferences/) | Writing and reading values: Flutter's `shared_preferences` against `dartnative_shared_preferences`, every value type, on an iPhone and a mid-range Android phone. |
| [`moving_views/`](moving_views/) | Hundreds to thousands of native views moving at once: bouncing balls, each ball a view, the whole screen rebuilt on every frame. DartNative alone for now. |

Every benchmark here:

- **Takes the other side's own code.** Where another framework is
  measured, its screen comes from that framework's own example,
  unchanged, and is rebuilt for DartNative the way a DartNative developer
  would write it. Where the two had to differ, the folder says where and
  why.
- **Says how it was measured.** Each folder names its phones, its builds
  (release, profile or debug) and where its numbers come from: the
  operating system's own tools (`dumpsys gfxinfo` on Android, Instruments
  on iOS) or the benchmark app's own counters.
- **Has everything to run it again** in its folder, with the versions and
  commits pinned.

Where a benchmark has the same screen written in Swift on UIKit and in
Kotlin on Android views, its numbers have the platform's own result next
to them.
