# iPhone 16 Pro, iOS 27.2, 120 Hz, release builds

Lower is better in every row. What each row counts is in the [README](../README.md).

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
