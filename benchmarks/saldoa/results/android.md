# Xiaomi 11 Lite 5G NE, Android 14, 90 Hz, release builds

Lower is better in every row. What each row counts is in the [README](../README.md).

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
