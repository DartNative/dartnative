# Moving views: bouncing balls

Nobody should draw bouncing balls this way. A canvas draws them all in one
view; here every ball is a native view of its own, and the whole screen is
rebuilt on every frame. As an app it is silly. As a benchmark it still
measures something worth knowing: how many native views the framework can
create, update and move in each frame before it drops one, and what that
costs in CPU and memory.

The idea and the app come from
[Chinmay-KB/dn-silly-benchmark](https://github.com/Chinmay-KB/dn-silly-benchmark),
written by Chinmay Kabi to try DartNative on a demo often used to compare
frameworks.

## The app

[`dartnative/`](dartnative/) is the author's app at commit `5eaec14`, under
its MIT license (Copyright (c) 2026 Chinmay Kabi, in
[`dartnative/LICENSE`](dartnative/LICENSE)), with every ball in one `Stack`
and no signing team in the Xcode project (set your own to run it on an
iPhone).

Each ball is a `Positioned` holding a `Transform.translate` of a round
`Container`, so one native view per ball (a `UIView` on iOS, a `View` on
Android). A ticker moves every ball and rebuilds the whole `Stack` on every
frame. Each tap on **+50 balls** adds 50. The panel at the top shows the
frame rate, the CPU, the memory and the frames missed so far; the app's
[README](dartnative/README.md) explains each field and the log line it
prints every half second.

## Run

Use DartNative 1.10.1 or newer, a real phone and a release build.

```sh
cd dartnative
dn pub get
dn run --release
```

## Results

https://github.com/user-attachments/assets/a479064a-e008-4231-b0d2-3ae99c4a0649

iPhone 16 Pro, DartNative 1.10.1. The numbers are the app's own panel and
log line. The phone's display refreshes 120 times a second, so 120 fps is
the full rate: no frame dropped.

**Adding balls up to 2,500**, 50 every half second as the button adds
them, release build: 116 to 120 fps the whole way, 36 frames missed in
total, and at 2,500 balls 82% CPU and 86 MB of memory.

**Where it starts to drop frames**, the same ramp up to 5,000, profile
build (it prints the log line to the console):

| Balls | Frame rate | CPU | Memory | Frames missed so far |
| ---: | ---: | ---: | ---: | ---: |
| 1,000 | 119 fps | 69% | 75 MB | 2 |
| 2,000 | 120 fps | 49% | 86 MB | 2 |
| 2,500 | 120 fps | 61% | 100 MB | 2 |
| 3,000 | 116 fps | 81% | 104 MB | 9 |
| 3,500 | 104 fps | 100% | 108 MB | 53 |
| 4,000 | 89 fps | 99% | 113 MB | 172 |
| 4,500 | 75 fps | 99% | 118 MB | 373 |
| 5,000 | 64 fps | 97% | 124 MB | 642 |

CPU is a share of one core. The phone lowers its clock when the work is
light, so the CPU column does not grow in step with the balls.
