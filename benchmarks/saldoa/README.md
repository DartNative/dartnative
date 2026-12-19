# Saldoa: a personal finance app, on Android and iPhone

The [Saldoa mobile benchmark](https://github.com/pythonhubdev/saldoa-mobile-bench)
builds the same personal finance app, Saldoa, with many frameworks and
measures each one with the same harness on real phones. The app has three
screens:

- **Welcome**, with a Log in button;
- **Home**: net worth, the month so far, insights, and an eye button that
  hides every amount;
- **Activity**: a list of 10,000 transactions with filter chips.

On Android, its harness drives each app by touch and reads every time from
Android's own records: the moment the touch happened, and the moment the
display showed the app's next frame. On iPhone, it drives each app with
Apple's test tool, XCTest, and reads the processor time and memory XCTest
measures for the app.

**Every app the benchmark has built, and all its results, are in its own
repository**, in
[`apps/`](https://github.com/pythonhubdev/saldoa-mobile-bench/tree/9c296c36ade5e1f869b1f3c6a7cdaa0b348155d0/apps)
and
[`results/`](https://github.com/pythonhubdev/saldoa-mobile-bench/tree/9c296c36ade5e1f869b1f3c6a7cdaa0b348155d0/results),
DartNative's app included: the benchmark's author wrote it. This folder
holds our results, the scripts we ran them with, and the charts.

## Four of the benchmark's frameworks

The benchmark measures many more frameworks. We compared DartNative with
three:

- **Flutter** and **NSH (Rust)**, because they came first and second in
  the benchmark author's own Android ranking. We didn't have time to test
  every framework in the benchmark, so we picked the two at the top.
- **React Native**, because every DartNative benchmark includes it.

The other frameworks, and the author's ranking, are in the
[benchmark's repository](https://github.com/pythonhubdev/saldoa-mobile-bench).

## Results on Android

![The Saldoa app on Android, test by test: cold start, Log in, the Activity tab, the eye tap, the filter chip tap, CPU per chip tap, fling frames missed and memory after scrolling, for DartNative, Flutter, NSH (Rust) and React Native](https://github.com/user-attachments/assets/fa563612-5797-4bb4-9754-f3039cc2722a)

Lower is better in every row. Medians of six rounds; tap times are from
the touch to the frame on screen, and a P95 is the time 95 taps in 100
stayed within. The best in each row is in bold.

| Test | DartNative | Flutter | NSH (Rust) | React Native |
| --- | ---: | ---: | ---: | ---: |
| Cold start, ms | 298 | 352.5 | **263.5** | 340.7 |
| Log in to Home, ms | 131.0 | **88.6** | 139.1 | 160.8 |
| Home to the Activity tab, ms | 111.9 | **84.2** | 124.6 | 141.3 |
| Eye tap to frame, P95 ms | 49.74 | **49.66** | 53.17 | 69.75 |
| Filter chip to frame, P95 ms | **66.8** | 67.4 | 72.9 | 90.6 |
| CPU per filter chip tap, ms | 36.5 | **27.0** | 39.8 | 74.5 |
| Fling frames missed | **0.0 %** | **0.0 %** | **0.0 %** | **0.0 %** |
| Memory after scrolling, MB | **133.6** | 142.6 | 136.3 | 167.0 |

- DartNative is first on the filter chip tap and on memory after the list
  is scrolled, and level with the others on flings: no app missed a frame.
- It is second everywhere else: after NSH on cold start, and after
  Flutter on Log in, the tab change, the CPU a chip tap costs, and the eye
  tap, where the two are less than a tenth of a millisecond apart.

The benchmark's own chart of the same runs, with every number its report
gives (frame intervals, the P50 and P99 of each tap, memory on Home):

![The benchmark's own report chart of the same runs](https://github.com/user-attachments/assets/25564200-c547-4f36-b4da-7456865af7a4)

The numbers, app by app and round by round, are in [`results/`](results/):
`android.md` is the benchmark's report table, `android.json` its medians,
and `android.jsonl` every round's measurements.

## How it was measured on Android

- **The phone**: a Xiaomi 11 Lite 5G NE on Android 14, with a 90 Hz
  display, connected to the computer by cable. The benchmark's own results
  come from other phones, so compare these numbers with each other, not
  with its.
- **The harness**: the benchmark's own, `tools/bench2_android.py`,
  unchanged, given the tap positions for this phone's screen. Each round
  starts the app cold, logs in, taps the eye 20 times, opens Activity, taps
  the filter chips 20 times, flings the list 16 times and drags it 6
  times. Six rounds for each app.
- **What is measured**: from the touch to the first frame the display
  shows after the app received it; memory as Android reports it (PSS), one
  second after the last drag; CPU as the app's processor time over the
  taps, per tap.
- **The builds**: release builds of every app, from the benchmark at
  commit `9c296c3`, as each app's folder describes. The harness compiles
  every app ahead of time the same way before measuring. DartNative's app
  is the benchmark's own, built with a build of DartNative 1.15.1 made
  before its release; only two build settings differ from the benchmark's
  copy: a path to its author's Java installation is gone, and its
  packages were resolved by DartNative's tool. The benchmark's own
  DartNative numbers come from a profile build; these come from a release
  build, as the other apps' do.
- **The runs**: Flutter, NSH and React Native were each measured once, and
  DartNative in a run of its own, on the same phone the same day. Later
  DartNative runs are compared with the same rows of the other three.
- **The report**: the benchmark's report script, which marks DartNative
  "(profile)" because its author ran a profile build; for these release
  builds the mark is left out.

## Running it yourself on Android

Needs a computer with Python 3 and `adb`, an Android phone with USB
debugging on, and the tools each app's folder in the benchmark lists. A
release build of DartNative's app needs a license; the Community license
is free, from [dartpub.dev/framework](https://dartpub.dev/framework).

1. Clone the benchmark at the commit we measured, with the two Python
   packages its scripts use:

   ```bash
   git clone https://github.com/pythonhubdev/saldoa-mobile-bench
   cd saldoa-mobile-bench
   git checkout 9c296c3
   python3 -m pip install perfetto matplotlib
   ```

2. Build each app in release and install it on the phone, as its folder in
   `apps/` describes. For DartNative's:

   ```bash
   cd apps/dartnative
   dn pub get
   dn build apk --release
   adb install -r build/app/outputs/dn-apk/app-release.apk
   cd ../..
   ```

3. Measure the other three apps once, then DartNative, from the
   benchmark's folder. `tool/` is this folder's; set `POINTS` if your
   phone's screen is not 1080 × 2400 (see `tool/run.sh`):

   ```bash
   SERIAL=<the phone's adb serial> <this folder>/tool/run.sh flutter,nshrust,reactnative contenders
   SERIAL=<the phone's adb serial> <this folder>/tool/run.sh dartnative dartnative
   ```

4. Put the two runs in one file and make the report. For a release build
   of DartNative, take `"dartnative"` out of `PROFILE` in
   `tools/report2.py` first:

   ```bash
   python3 <this folder>/tool/merge.py results/android2/raw/all.jsonl \
     results/android2/raw/contenders.jsonl:flutter,nshrust,reactnative \
     results/android2/raw/dartnative.jsonl:dartnative
   python3 tools/report2.py results/android2/raw/all.jsonl --hz 90 \
     --title "Your phone, release, 4 frameworks" --out all
   ```

5. The chart at the top of this page, from the report's medians (needs
   Google Chrome):

   ```bash
   python3 <this folder>/tool/slides.py android all.json android.png
   ```

## Results on iPhone

![The Saldoa app on iPhone, test by test: cold start, CPU per eye tap, CPU per filter chip tap, CPU per fling, and memory on Home, after the flings and at its peak, for DartNative, Flutter, NSH (Rust) and React Native](https://github.com/user-attachments/assets/25bb24e9-314f-4608-8873-2267aaf860fc)

Lower is better in every row. Medians of three rounds, each with five
measurements of every test, from the benchmark's own iPhone harness, run
as its author wrote it. The best in each row is in bold.

| Test | DartNative | Flutter | NSH (Rust) | React Native |
| --- | ---: | ---: | ---: | ---: |
| Cold start, ms | **140** | 165 | 159 | 159 |
| CPU per eye tap, ms | 33.4 | **29.2** | 45.6 | 80.4 |
| CPU per filter chip tap, ms | 58.0 | **32.5** | 72.7 | 93.7 |
| CPU per fling, ms | 431 | 641 | **301** | 749 |
| Memory on Home, MB | 27.9 | 119.9 | **21.4** | 31.9 |
| Memory after the flings, MB | 38.9 | 166.3 | **27.1** | 79.7 |
| Peak memory, MB | 43.1 | 197.6 | **29.0** | 80.1 |

- DartNative starts the fastest, and is second in every other row.
- Flutter uses the least processor time on the two taps, and NSH (Rust)
  on the fling and in all three memory rows.
- DartNative uses about a quarter of Flutter's memory in all three memory
  rows.

The numbers, round by round, are in [`results/`](results/): `iphone.md`
has the medians and `iphone.jsonl` every round.

## How it was measured on iPhone

- The phone is an iPhone 16 Pro on iOS 27.2, with a 120 Hz display, on Do
  Not Disturb, connected to the computer by cable. All four apps ask iOS
  for 120 Hz.
- The harness is the benchmark's own, `tools/bench2_iphone.py` and its
  XCTest tests, unchanged, with the tap positions for this phone's screen.
  Cold start is XCTest's launch measure, up to the app's first frame. For
  the other tests the app starts fresh and logs in, then XCTest measures
  five times: eight eye taps on Home, eight filter chip taps on Activity,
  or four flings of the Activity list followed by a second of rest. Three
  rounds for each app.
- The table gives XCTest's processor time per tap or fling, and the app's
  physical memory at the end of the eye taps (on Home) and of the flings,
  and the highest it reached.
- The builds are release builds of every app, from the benchmark at commit
  `9c296c3`, as each app's folder describes, signed for this phone.
  DartNative's app is built with a build of DartNative 1.15.1 made before
  its release.
- Flutter, NSH and React Native were measured in one run and DartNative in
  another, on the same phone.

## Running it yourself on iPhone

Needs a Mac with Xcode and Python 3, an iPhone with Developer Mode on, an
Apple development team to sign the apps and the test runner, and the tools
each app's folder in the benchmark lists. Before a run, turn on Do Not
Disturb on the phone and set Auto-Lock to Never.

1. In the benchmark's checkout (step 1 on Android), build the test runner:

   ```bash
   xcodebuild build-for-testing -project tools/ios-runner/SaldoaBench.xcodeproj \
     -scheme SaldoaBench -destination generic/platform=iOS \
     -derivedDataPath tools/ios-runner/build/dev -allowProvisioningUpdates \
     DEVELOPMENT_TEAM=<your team id>
   ```

2. Build each app in release as its folder in `apps/` describes, sign it
   for your phone, and put the four in one folder as `dartnative.app`,
   `flutter.app`, `nshrust.app` and `reactnative.app`. For DartNative's,
   with your team set in `apps/dartnative/ios/Runner.xcodeproj`:

   ```bash
   cd apps/dartnative
   dn pub get
   dn build ios --release
   cp -R build/ios/iphoneos/Runner.app <the folder>/dartnative.app
   cd ../..
   ```

3. Measure the four apps, from the benchmark's folder. Set `POINTS` if
   your iPhone's screen is not 402 × 874 points (see
   `tool/run_iphone.sh`):

   ```bash
   DEVICE=<the iPhone's id> APPS_DIR=<the folder> <this folder>/tool/run_iphone.sh dartnative,flutter,nshrust,reactnative iphone
   ```

4. The medians:

   ```bash
   python3 <this folder>/tool/iphone_medians.py results/ios2/raw/iphone.jsonl
   ```
