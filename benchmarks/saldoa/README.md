# Saldoa: a personal finance app, on Android and iPhone

The [Saldoa mobile benchmark](https://github.com/pythonhubdev/saldoa-mobile-bench)
builds the same personal finance app, Saldoa, with many frameworks and
measures each one with the same harness on real phones. The app has three
screens:

- **Welcome**, with a Log in button;
- **Home**: net worth, the month so far, insights, and an eye button that
  hides every amount;
- **Activity**: a list of 10,000 transactions with filter chips.

On Android, its scripts drive each app by touch and read every time from
Android's own records: the moment the touch happened, and the moment the
display showed the app's next frame. Launches and lists are also filmed. Its
iPhone script measures fewer things, so on iPhone we run the Android tests with
[a script of our own](#what-is-different-on-iphone).

**Every app the benchmark has built, and all its results, are in its own
repository**, in
[`apps/`](https://github.com/pythonhubdev/saldoa-mobile-bench/tree/19af1e711e1c1e84be7e21c8a0c4dfadabf677ed/apps)
and
[`results/`](https://github.com/pythonhubdev/saldoa-mobile-bench/tree/19af1e711e1c1e84be7e21c8a0c4dfadabf677ed/results),
DartNative's app included: the benchmark's author wrote it. This folder
holds our results, the scripts we made them with, and the same app in
Kotlin, in [`apps/kotlin`](apps/kotlin/), and in Swift, in
[`apps/swift`](apps/swift/), which we added to see how close each framework
comes to an app with no framework.

## Four of the benchmark's frameworks

The benchmark measures many more frameworks. We compared DartNative with
three:

- **Flutter** and **NativeShell (NSH)**, because they are the two best
  placed frameworks in the benchmark author's own Android ranking.
  NativeShell's app is the one in Rust. We didn't have time to test every
  framework in the benchmark, so we picked the two at the top.
- **React Native**, because every DartNative benchmark includes it.

The other frameworks, and the author's ranking, are in the
[benchmark's repository](https://github.com/pythonhubdev/saldoa-mobile-bench).

## Results on Android

![The Saldoa app on Android, how long you wait: launch, content and first working tap, Log in, the Activity tab, taps and a slow drag, for DartNative, Flutter, NativeShell, React Native and Kotlin](https://github.com/user-attachments/assets/0f4658ad-9024-4368-bbcd-6d4c8d7eb94f)

![The Saldoa app on Android, smoothness and cost: late frames, empty rows, memory, CPU, new rows that arrive while scrolling, and app size, for DartNative, Flutter, NativeShell, React Native and Kotlin](https://github.com/user-attachments/assets/59c69c1a-8ead-42a5-9032-7e20292e68a7)

Lower is better in every row. The best in each row is in bold.

| Test | DartNative | Flutter | NativeShell | React Native | Kotlin |
| --- | ---: | ---: | ---: | ---: | ---: |
| Launch time, ms | 282 | 364 | 275 | 362 | **267** |
| Cold start to content, ms | ~~617~~ **460**<sup>1</sup> | ~~692~~ 724<sup>1</sup> | ~~510~~ 594<sup>1</sup> | ~~783~~ 634<sup>1</sup> | 589 |
| Cold start to a working tap, ms | 527 | 552 | **502** | 549 | 552 |
| Log in to the dashboard, ms | **77** | **77** | 132 | 143 | 113 |
| Opening the Activity tab, ms | 96 | **95** | 141 | 207 | 99 |
| Filter tap, ms | **42** | 51 | 67 | 88 | 53 |
| Slowest number taps (P95), ms | **47** | 48 | 54 | 71 | 49 |
| Slowest filter taps (P95), ms | **49** | 59 | 77 | 109 | 59 |
| Behind the finger, slow drag, ms | 30 | ~~0~~ **28**<sup>2</sup> | 37 | 38 | 31 |
| Late frames in flings, % | 0.1 | 0.4 | **0.0** | 0.1 | 0.1 |
| Empty rows, hardest flings, % | **0.0** | **0.0** | **0.0** | 1.0 | **0.0** |
| Memory after scrolling, MB | 123 | 129 | 111 | 178 | **77** |
| CPU per number tap, ms | **11** | 13 | 16 | 50 | 13 |
| CPU per filter tap, ms | 23 | 25 | 45 | 115 | **21** |
| CPU per second of fling, ms<sup>3</sup> | 528 | **400** | 772 | 465 | 559 |
| Late frames while rows load, %<sup>4</sup> | **0.0** | **0.0** | **0.0** | **0.0** | **0.0** |
| CPU per page of new rows, ms<sup>4</sup> | **14** | 23 | 39 | 51 | 26 |
| App size on the phone, MB<sup>5</sup> | 15.4 | 15.4 | 24.7 | 16.0 | **0.9** |

<sup>1</sup> The benchmark stops at a tenth of the color on half of the first
screen (struck). That is a different moment in each app: in Flutter all of it
is still faint, in DartNative the picture has been there for 157 ms. We count
the same moment in every app: the logo and the picture are fully there, the
buttons still fading in.

<sup>2</sup> Flutter's list follows the finger early only when its rows can't be
tapped, as in this app: 0 (struck). In most apps, tapping a row opens
something. We made the rows tappable, and Flutter's list then follows later:
28.

<sup>3</sup> A fling covers the same distance in every app, but not in the
same time, so the row shows the CPU of one second.

<sup>4</sup> A test we added: sixteen pages of 600 transactions arrive, one
every quarter of a second. The late frames are from a list that is flung
meanwhile, and no app leaves a row empty. The CPU is from a list at rest.

<sup>5</sup> The app's file, and in NativeShell also the library Android unpacks
from it.

- DartNative is first in nine of the eighteen rows, three of them shared: the
  content of a cold start, Log in, the filter tap, the slowest number and filter
  taps, empty rows, late frames while rows load, and the CPU of a number tap and
  of a page of new rows.
- It is second in six: the first working tap, the Activity tab, the slow drag,
  late frames, the CPU of a filter tap, and app size, which it shares with
  Flutter.
- It is third in three: launch time, memory and the CPU of a fling.

The numbers are in [`results/`](results/): `android.md` is this table,
`android.json` what the images are drawn from, and the `.jsonl` files every
run's measurements.

## What each number counts

The three launch numbers start when Android begins to open the app, which was
not running.

- **Launch time** is until Android reports that the app's first window has
  drawn, or until the first frame after the app says its first screen is ready
  if that comes later, as it does by about 50 ms in React Native. That frame can
  still show no content.
- **Cold start to content** is read from a film of the screen, until the
  Welcome screen stands: the first frame after which three tenths of what it
  draws are at their full color and stay so. That is its logo and its picture,
  which come first and are almost half of it. The benchmark's rule, half of it
  at a tenth of the color, stops at another point in each app. In Flutter the
  whole screen is still faint then. In DartNative the picture has been there for
  about 150 ms, and the rule waits for the buttons. Any share from one to four
  tenths gives the same order as ours, with Kotlin and NativeShell level at a
  quarter (`--share` of `table.py`). The buttons come later by the app's own
  design: nineteen twentieths of the screen are there after 1,133 ms in Kotlin,
  1,169 in Flutter, 1,181 in DartNative, 1,222 in NativeShell and 1,329 in React
  Native.
- **Cold start to a working tap** is until the display shows Home, with the Log
  in button tapped every 50 ms from before the launch.
- **Log in and the Activity tab** are from the finger leaving the screen until
  the display shows the whole new screen.
- **The filter tap** is from the finger leaving the screen until the first frame
  that shows the change.
- **Slowest taps (P95)** is the time 95 taps in 100 stayed within, over all the
  taps of all rounds, 20 of each kind in a round. A number tap is the eye
  button, which hides and shows every amount.
- **Behind the finger** is how far the list stays behind a slow drag,
  divided by the finger's speed.
- **Late frames** are the display's refreshes that came without a new frame
  while a flung list was moving.
- **Empty rows** is the part of the list left empty in the hardest flings,
  15,000 dp per second, read from a film.
- **Memory** is Android's figure for the whole app (PSS), ten seconds after
  five flings.
- **CPU** is the processor time of the whole app, all its threads, for one
  tap, for one second of a fling, or for one page of new rows.
- **App size** is the room the app takes once it is installed: its file, and
  the library Android unpacks from it, which only NativeShell's app has. The
  code Android compiles on the phone later is not in it. A MB is a million
  bytes here. Kotlin's app is so small because the parts it is built from are
  in Android already.
- **A page of new rows** is a test we added, described next.

## New rows that arrive while you scroll

The benchmark's list has all of its 10,000 transactions from the start. Most
apps fetch theirs while the user scrolls, so we made a second version of each
app that does. Activity opens empty and asks a small server for sixteen pages, one
after the other. A page is 600 transactions, 143 kB of JSON, and the server
takes a quarter of a second to answer. The list is flung nine times while
they come.

A page has to be downloaded, read, turned into rows and added to the list. An
app that does much of this on the thread that draws the screen drops frames.
None of the five does: no late frame and no empty row in any round. What
differs is the work, so the table has the processor time of one page. It is
measured with the list at rest, from the third page on, because the first
pages also set the screen up. With those counted in, a page takes 22 ms in
DartNative, 24 in Flutter, 27 in Kotlin, 44 in NativeShell and 54 in React
Native.

Each app fetches and reads the pages in the fastest way we know for it:

- **DartNative** with `getJson` of
  [`dartnative_http`](https://dartpub.dev/packages/dartnative_http), which
  downloads and reads the JSON off the UI thread;
- **Flutter** with the `http` package and Dart's fastest JSON decoder, in an
  isolate for each page, which hands its result over without a copy. We also
  tried one connection kept open, and one isolate for all the pages: both cost
  more;
- **NativeShell** with its own `fetch` and `serde`, on a background thread;
- **React Native** with `fetch` and its `json()`;
- **Kotlin** with Android's own connection and `kotlinx.serialization`, on a
  background thread.

## The numbers we struck

Two of the benchmark's numbers do not compare the same thing in every app.
We keep them, struck, beside ours.

**The content of a cold start.** The benchmark takes the first filmed frame
that shows the Welcome screen's content. NativeShell's app shows its buttons,
hides them about 130 ms later, then fades them in, in every launch we filmed.
We take the frame after which the content stays, by the same rule. The other
four apps have the same number both ways. Every filmed frame of every launch
is in `results/android.jsonl`, under `welcome_series`.

**The slow drag.** Android's lists wait until the finger has moved 8 dp, so
that a tap is not taken for a scroll, and stay that far behind it. Flutter's
list skips that wait when nothing in it can be tapped. In this app no row can.
With one tap handler on each row, which most lists have, the same Flutter app
measures 28 ms.

A fling is not struck, but it needs a word too. One fling moves the list 5,270
to 5,430 pixels in all five apps. The three on Android's own lists take 2.4
seconds for it, as every list on this phone does, NativeShell takes 1.5 and
Flutter 1.2. The CPU of a whole fling is therefore mostly a matter of how long
it lasts: 1,256 ms for DartNative, 498 for Flutter, 1,149 for NativeShell,
1,106 for React Native and 1,323 for Kotlin.

## How it was measured on Android

- **The phone** is a Xiaomi 11 Lite 5G NE on Android 14, with a 90 Hz
  display, connected to the computer by cable. The benchmark's own results
  come from other phones, so compare these numbers with each other, not with
  its.
- **The scripts** are the benchmark's own, from its `v3` branch at commit
  `19af1e7`: `tools/v3/bench3_android.py`, its current one, for most rows, and
  `tools/bench2_android.py`, its earlier one, for launch time, P95 and CPU,
  which the current one no longer measures. What we added is in
  [`tool/android`](tool/android/) and is described below.
- **The builds** are release builds of every app, made as each app's folder
  describes: Flutter 3.50.3, NativeShell 0.11.1, React Native 0.89.1, and
  Kotlin with Android's own views. DartNative's app is built with a build of
  DartNative 1.18.0 made before its release. Only build settings differ from the
  benchmark's copy: the path to its author's Java installation is gone, Gradle
  gets less memory, and one line lets Android's own profiler read the app.
- **The rounds** are three of each app with the current script, and six filmed
  launches, and six with the earlier one, five of them complete for React
  Native. DartNative has nine rounds for Log in, the Activity tab and the working tap,
  and DartNative and Flutter have seven filmed launches. The apps take turns
  within a run, and every app is compiled ahead of time in the same way.
- **The runs** are not all one. DartNative and Flutter were measured together,
  the other three apps in runs of their own on the same phone. The test of the
  new rows has three rounds for late frames and empty rows and four for the
  processor time. DartNative was measured again there, later and in three
  rounds, after decoding JSON had become faster in DartNative 1.18.0.
- **The engine** of DartNative 1.18.0 was finished after most of these runs. We
  measured the app with it and with the one before on the same evening: every
  row came out the same or a little better, so the table keeps the first runs.
- **App size** is read from the phone, from the same builds. DartNative's is a
  later build of 1.18.0, in which an app that draws no
  [GPU canvas](../../docs/skia.md) no longer carries the library for it.

## Running it yourself on Android

Needs a Mac with Python 3, `ffmpeg` and the Android SDK in
`~/Library/Android/sdk`, where the benchmark's scripts look for `adb`, an
Android phone with USB debugging on, and the tools each app's folder in the
benchmark lists. A release build of DartNative's app needs a license; the
Community license is free, from
[dartpub.dev/framework](https://dartpub.dev/framework).

1. Clone the benchmark at the commit we measured and apply our additions to its
   analyzer:

   ```bash
   git clone -b v3 https://github.com/pythonhubdev/saldoa-mobile-bench
   cd saldoa-mobile-bench
   git checkout 19af1e7
   git apply <this folder>/tool/android/analyze3_android.patch
   python3 -m pip install perfetto numpy pillow matplotlib
   ```

2. Put the benchmark's two helpers on the phone: build `tools/touchplay` and
   push it, as its README says, and install the black screen the first tap
   starts from:

   ```bash
   adb install tools/keepawake/keepawake.apk
   ```

3. Build each app in release and install it, as its folder in `apps/`
   describes. For DartNative's:

   ```bash
   cd apps/dartnative
   dn pub get
   dn build apk --release
   adb install -r build/app/outputs/dn-apk/app-release.apk
   cd ../..
   ```

   The Kotlin app is in this folder, in [`apps/kotlin`](apps/kotlin/).

4. Measure, from the benchmark's folder. One command runs both scripts and the
   filmed launches, for any of the benchmark's apps. It changes the phone's
   density, brightness, rotation and connections while it runs and puts them
   back at the end. If your phone's screen is not 1080 × 2400, see the settings
   at the top of the script:

   ```bash
   SERIAL=<the phone's adb serial> <this folder>/tool/android/measure.sh myphone dartnative,flutter,nshrust,reactnative,views
   ```

5. Make the table, and the two images (needs Google Chrome):

   ```bash
   RAW=results/v3/android/raw
   python3 <this folder>/tool/android/table.py --out myphone.json --hz 90 \
     --samples $RAW/myphone-main-samples.jsonl $RAW/myphone-drag-samples.jsonl $RAW/myphone-films-samples.jsonl \
     --earlier results/android2/raw/myphone-earlier.jsonl
   python3 <this folder>/tool/android/chart.py myphone.json myphone.png --mark dartnative
   ```

   The images are `myphone_speed.png` and `myphone_cost.png`.

6. For Flutter's slow drag with rows that can be tapped, apply
   `tool/android/flutter_rows_that_can_be_tapped.patch`, build and install
   Flutter's app again, measure it alone, and give the result to `table.py`:

   ```bash
   SERIAL=<the phone's adb serial> PARTS=drag <this folder>/tool/android/measure.sh mytaps flutter
   ```

   and `--tappable $RAW/mytaps-drag-samples.jsonl`.

7. For the pages that arrive while you scroll, build the apps with that change,
   install them, start the server, and give the result to `table.py` as
   `--loading $RAW/mypages-loading.jsonl`. On a display that is not 90 Hz or
   not 2400 high, change the two settings:

   ```bash
   git apply <this folder>/tool/android/loading/apps.patch      # in the benchmark's folder, for its apps
   patch -p1 < tool/android/loading/kotlin.patch                # in this folder, for the Kotlin app
   python3 <this folder>/tool/android/loading/server.py &
   SERIAL=<the phone's adb serial> INPUT=touch REFRESH_HZ=90 SCREEN_H=2400 python3 <this folder>/tool/android/loading/loading.py \
     --apps dartnative,flutter,nshrust,reactnative,views --rounds 3 --out mypages
   ```

8. For the app size, with the apps still installed, give the result to
   `table.py` as `--size myphone-size.json`:

   ```bash
   SERIAL=<the phone's adb serial> python3 <this folder>/tool/android/app_size.py \
     --apps dartnative,flutter,nshrust,reactnative,views --out myphone-size.json
   ```

Our own table and images come from the same two scripts and the files in
`results/`. These commands make them again:

```bash
cd <this folder>
python3 tool/android/table.py --out results/android.json --samples results/android.jsonl \
  --earlier results/android_earlier.jsonl --tappable results/android_rows_that_can_be_tapped.jsonl \
  --loading results/android_loading.jsonl --size results/android_app_size.json
python3 tool/android/chart.py results/android.json charts/android.png --foot results/android_footnotes.html \
  --mark dartnative --heading "<b>DartNative</b> on the Saldoa mobile benchmark" --logo ../../docs/assets/dn-logo.png
```

## The scripts, for reuse

The benchmark and anyone else are welcome to copy them. They take any of the
benchmark's apps, and the images grow with their number.

- **`measure.sh`** prepares the phone, runs the benchmark's two scripts and the
  filmed launches, analyzes them, and puts the phone back.
- **`analyze3_android.patch`** adds to the benchmark's analyzer. It reads the
  content of a cold start from the film on every phone, not only on those
  without Android's own frame records. It keeps the frame after which the
  content stays, beside the first one that shows it. It keeps every filmed
  frame's figures and Android's own launch time. And it counts the last frames
  before a list goes still, which some phones record without the moment they
  were shown.
- **`launch_films.py`** is the benchmark's filmed run cut down to the launch and
  a few taps, for more launches in less time.
- **`table.py`** makes the table and the images' numbers. How each one is made
  is at the top of the file.
- **`chart.py`** draws the two images, one with the times and one with the rest.
- **`loading/`** is the test of the rows that arrive while you scroll:
  `server.py` gives the pages, `loading.py` measures, and the two patches change
  the apps.
- **`app_size.py`** reads from the phone how much room each installed app takes.
- **`fling_film.py`** films one fling and says how far the list went, and for
  how long.

## Results on iPhone

![The Saldoa app on iPhone, how long you wait: launch, content and first working tap, Log in, the Activity tab, taps and a slow drag, for DartNative, Flutter, NativeShell, React Native and SwiftUI](https://github.com/user-attachments/assets/b1d1b288-7242-4b92-a5ce-a1ea528e5974)

![The Saldoa app on iPhone, smoothness and cost: late frames, empty rows, memory, CPU, new rows that arrive while scrolling, and app size, for DartNative, Flutter, NativeShell, React Native and SwiftUI](https://github.com/user-attachments/assets/fadc1bb4-b5ee-4193-8691-2615c2268d7e)

Lower is better in every row. The best in each row is in bold.

| Test | DartNative | Flutter | NativeShell | React Native | SwiftUI |
| --- | ---: | ---: | ---: | ---: | ---: |
| Launch time, ms | **137** | 160 | 161 | 153 | 167 |
| Cold start to content, ms | ~~403~~ 170<sup>1</sup> | ~~372~~ 333<sup>1</sup> | ~~412~~ 196<sup>1</sup> | ~~426~~ 192<sup>1</sup> | ~~357~~ **167**<sup>1</sup> |
| Cold start to a working tap, ms | **224** | 432 | 276 | 516 | 246 |
| Log in to the dashboard, ms | **47** | 50 | 62 | 75 | 70 |
| Opening the Activity tab, ms | **48** | 57 | 52 | 89 | 62 |
| Filter tap, ms | **26** | 33 | 33 | 46 | 36 |
| Slowest number taps (P95), ms | **23** | 30 | 30 | 31 | 28 |
| Slowest filter taps (P95), ms | **32** | 36 | 38 | 72 | 40 |
| Behind the finger, slow drag, ms | **47** | ~~41~~ 112<sup>2</sup> | 48 | 49 | 48 |
| Late frames in flings, % | **0.0** | **0.0** | **0.0** | 0.1 | 0.1 |
| Empty rows, hardest flings, % | **0.0** | **0.0** | 0.8 | 4.3 | **0.0** |
| Memory after scrolling, MB | 32 | 126 | **22** | 58 | 26 |
| CPU per number tap, ms | 14 | 12 | **10** | 18 | 22 |
| CPU per filter tap, ms | 26 | **17** | 26 | 67 | 37 |
| CPU per second of fling, ms<sup>3</sup> | 150 | 272 | **83** | 210 | 201 |
| Late frames while rows load, %<sup>4</sup> | **0.0** | **0.0** | 0.1 | 0.2 | 1.7 |
| CPU per page of new rows, ms<sup>4</sup> | 13 | 19 | **7** | 29 | 13 |
| App size on the phone, MB<sup>5</sup> | 14.6 | 15.3 | 16.9 | 15.9 | **2.2** |

<sup>1</sup> The benchmark stops at a tenth of the color on half of the first
screen (struck). That is a different moment in each app: the picture has been
there for 39 ms in Flutter and for 233 in DartNative. We count the same moment
in every app: the logo and the picture are fully there, the buttons still
fading in.

<sup>2</sup> Flutter's list follows the finger early only when its rows can't be
tapped, as in this app: 41 (struck). In most apps, tapping a row opens
something. We made the rows tappable, and Flutter's list then follows later:
112.

<sup>3</sup> A fling covers the same distance in every app, but Flutter takes
3.1 seconds for it and the others 2.9, so the row shows the CPU of
one second.

<sup>4</sup> The test we added: sixteen pages of 600 transactions arrive, one
every quarter of a second. The late frames are from a list that is flung
meanwhile, the CPU from a list at rest.

<sup>5</sup> The app as it is built, before Apple's own compression.

- DartNative is first in eleven of the eighteen rows, three of them shared:
  launch time, the first working tap, Log in, the Activity tab, the filter tap,
  the slowest number and filter taps, the slow drag, late frames and empty rows
  in flings, and late frames while rows load.
- It is second in five: the content of a cold start, where SwiftUI is 3 ms
  ahead, the CPU of a filter tap, shared with NativeShell, the CPU of a fling,
  the CPU of a page of new rows, shared with SwiftUI, and app size.
- It is third in memory and in the CPU of a number tap.

More of the same runs:

| Test | DartNative | Flutter | NativeShell | React Native | SwiftUI |
| --- | ---: | ---: | ---: | ---: | ---: |
| Memory at its peak, MB | 42 | 196 | **26** | 69 | 64 |
| Number tap (median), ms | **17.6** | 24.8 | 25.1 | 26.2 | 22.5 |
| Processor time to log in, ms | 71 | **50** | 66 | 83 | 82 |
| Processor time, Activity tab, ms | 65 | 70 | **62** | 111 | 64 |
| Processor time per fling, ms | 429 | 832 | **237** | 597 | 573 |
| Energy to log in, mJ | 12.8 | **9.9** | 18.4 | 31.6 | 24.6 |
| Energy per number tap, mJ | 1.0 | **0.8** | **0.8** | 1.3 | 1.5 |
| Energy per filter tap, mJ | 2.4 | **1.4** | 2.8 | 12.3 | 3.7 |
| Energy per fling, mJ | 28.1 | 57.6 | **12.7** | 39.2 | 33.2 |
| Empty rows while pages arrive, % | **0.0** | **0.0** | 0.1 | 1.1 | **0.0** |

The numbers are in [`results/`](results/): `iphone.md` is these two tables,
`iphone.json` what the images are drawn from, and the `.jsonl` files every
run's measurements.

## What is different on iPhone

The tests are the same as on Android, and each number counts the same thing.
What reads them is not:

- **Launch time** is Apple's own launch test, five launches in a run: until
  the app's first frame. That frame can be the launch screen.
- **Cold start to content and to a working tap** come from launches of that
  same test. We keep the pictures of the app while it opens, and add to Apple's
  number how much later than the app's first picture the content came, or Home.
  Apple's number always comes 7 to 10 ms after that first picture, in all five
  apps, so the three numbers have one clock.
- **The content** is there when the first screen stands: at the first
  picture after which three tenths of what the screen draws are as they stay.
  The header and the picture do not fade in, and they are almost half of it.
  The buttons start to fade in about 200 ms later, and the benchmark's rule,
  half of what the screen draws, times them. Any share from two to four
  tenths gives the same order. The whole screen, buttons included, is there
  after 934 ms in SwiftUI, 949 in DartNative, 953 in Flutter, 973 in NativeShell
  and 981 in React Native.
- **The clock is the phone's.** The benchmark's current iPhone script starts
  its own on the Mac, before the command that opens the app, and that command
  took between 630 and 920 ms here, so the start of an app that takes 150 ms
  is lost in it.
- **Touches, pictures, processor time and memory** come from a small library
  that we put in a copy of each app, the same in all five
  ([`tool/ios/probe.m`](tool/ios/probe.m)). It plays the touches, keeps every
  picture iOS draws of the app with its time, and leaves out what it uses
  itself. The apps need no test runner, and nothing else reads the screen
  while they run.
- **Memory** is what iOS counts for the app, ten seconds after four flings.
- **The new rows** come from the same library, which answers as the server on
  Android does, so the phone's connection plays no part.
  The answers say nothing about being kept. iOS writes such an answer to disk
  all the same, about 4 ms of work for a page, and never uses it. DartNative
  leaves that out by itself, and Flutter's client has no such cache. In the
  Swift app and in NativeShell's we switched it off. React Native's `fetch` has
  no setting for it, so its number has that work in it.

## How it was measured on iPhone

- **The phone** is an iPhone 16 Pro on iOS 27.2, with a 120 Hz display, on Do
  Not Disturb. All five apps ask iOS for 120 Hz.
- **The builds** are release builds of every app from the benchmark's `v3`
  branch at commit `19af1e7`, as each app's folder describes: Flutter 3.50.3,
  NativeShell 0.11.1 and React Native 0.89.1. The Swift app is our own, in
  [`apps/swift`](apps/swift/), written in SwiftUI. DartNative's app is built
  with a build of DartNative 1.18.0 made before its release.
- **The rounds** are three of each app, and six of DartNative. Each has two
  filmed runs with twelve number taps and twelve filter taps, one that reads
  processor time and memory, and one with the list. The launch test has
  fifteen launches of each app, and fifteen more with the Log in button tapped
  from the start; for DartNative, thirty of each. The new rows are three rounds
  of every app.
- **The runs** are not all one: DartNative was measured on its own, after the
  others, on the same phone, once the engine of DartNative 1.18.0 was finished.

## Running it yourself on iPhone

Needs a Mac with Xcode, and Python 3 with `numpy`, an iPhone with Developer
Mode on, an Apple development team to sign the apps, and the tools each app's
folder in the benchmark lists. Before a run, turn on Do Not Disturb on the
phone and set Auto-Lock to Never. If your iPhone's screen is not 402 × 874
points, change the places to touch at the top of `tool/ios/measure.py`.

1. Get the benchmark as in step 1 on Android, build each app in release as
   its folder in `apps/` describes, signed for your phone, and put them in one
   folder as `dartnative.app`, `flutter.app`, `nshrust.app`,
   `reactnative.app` and `swiftui.app`. For DartNative's, with your team set
   in `apps/dartnative/ios/Runner.xcodeproj`:

   ```bash
   cd apps/dartnative
   dn pub get
   dn build ios --release
   cp -R build/ios/iphoneos/Runner.app <the folder>/dartnative.app
   cd ../..
   ```

2. `prepare` puts our library in a copy of each app, signs the copy as the app
   was signed, and installs it:

   ```bash
   python3 <this folder>/tool/ios/measure.py prepare --device <the iPhone's id> <the folder>/*.app
   ```

3. The start of the apps. Build the benchmark's test runner, then run Apple's
   launch test on each app:

   ```bash
   xcodebuild build-for-testing -project tools/ios-runner/SaldoaBench.xcodeproj \
     -scheme SaldoaBench -destination generic/platform=iOS \
     -derivedDataPath tools/ios-runner/build/dev -allowProvisioningUpdates \
     DEVELOPMENT_TEAM=<your team id>
   python3 <this folder>/tool/ios/apple_launch.py --device <the iPhone's id> \
     --runner tools/ios-runner/build/dev/Build/Products --out myphone-launch.jsonl \
     dartnative,flutter,nshrust,reactnative,swiftui
   ```

4. The other tests:

   ```bash
   cd <this folder>/tool/ios
   python3 measure.py run --device <the iPhone's id> --out myphone.jsonl \
     dartnative,flutter,nshrust,reactnative,swiftui
   ```

5. For Flutter's slow drag with rows that can be tapped, apply
   `tool/android/flutter_rows_that_can_be_tapped.patch`, build Flutter's app
   again, prepare it, and measure it alone:

   ```bash
   python3 measure.py run --device <the iPhone's id> --out mytaps.jsonl flutter --parts scroll
   ```

6. For the pages that arrive while you scroll, build the apps with that
   change and prepare them:

   ```bash
   git apply <this folder>/tool/android/loading/apps.patch      # in the benchmark's folder, for its apps
   patch -p1 < tool/ios/loading_swift.patch                     # in this folder, for the Swift app
   python3 measure.py run --device <the iPhone's id> --out mypages.jsonl \
     dartnative,flutter,nshrust,reactnative,swiftui --parts load,loadfling
   ```

7. The table and the images. `--size` takes the folder with the apps:

   ```bash
   python3 table.py myphone.jsonl --launch myphone-launch.jsonl --loading mypages.jsonl \
     --tappable mytaps.jsonl --size <the folder> --out myphone.json
   python3 ../android/chart.py myphone.json myphone.png --title iPhone --mark dartnative
   ```

Our own table and images come from the files in `results/`:

```bash
cd <this folder>
python3 tool/ios/table.py results/iphone.jsonl --launch results/iphone_launch.jsonl \
  --loading results/iphone_loading.jsonl --tappable results/iphone_rows_that_can_be_tapped.jsonl \
  --size results/iphone_app_size.json --out results/iphone.json
python3 tool/android/chart.py results/iphone.json charts/iphone.png --title iPhone --foot results/iphone_footnotes.html \
  --mark dartnative --heading "<b>DartNative</b> on the Saldoa mobile benchmark" --logo ../../docs/assets/dn-logo.png
```

The iPhone scripts, in [`tool/ios`](tool/ios/), are for reuse too:

- **`measure.py`** puts the library in the apps, plays the tests and reads the
  recordings.
- **`probe.m`** is that library. It calls functions of iOS that Apple does not
  document, so it is for a phone of yours and never for an app you publish.
- **`apple_launch.py`** runs Apple's launch test on each app, and reads the
  content and the first working tap from the same launches.
- **`table.py`** makes the table and the images' numbers. How each one is made
  is at the top of the file.
