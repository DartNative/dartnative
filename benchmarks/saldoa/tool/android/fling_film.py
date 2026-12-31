#!/usr/bin/env python3
"""fling_film.py <app> [<app> ...]: films one fling from the top of the Activity list and prints how far the list moved and for how long.
SERIAL is the phone's adb serial; EARLIER_POINTS the tap positions, as in measure.sh (the default is the Xiaomi 11 Lite 5G NE's).
Needs ffmpeg and numpy. The list's place in the film is for a 1080 x 2400 screen."""
import json, os, subprocess, sys, tempfile
import numpy as np

ADB = [os.path.expanduser("~/Library/Android/sdk/platform-tools/adb"), "-s", os.environ["SERIAL"]]
P = json.loads(os.environ.get("EARLIER_POINTS", '{"LOG_IN":[849,2188],"TAB_ACTIVITY":[328,2270]}'))
X, W, Y, H = 100, 200, 700, 1200  # the strip of the list that is compared: 600 pixels wide, at a third of the width


def moved(a, b, most=520):
    """How many pixels the strip moved up from one frame to the next: the shift with the least difference, in 16 columns."""
    a, b = (np.stack([c.mean(1) for c in np.array_split(f, 16, axis=1)], 1) for f in (a, b))
    if np.abs(a - b).mean() < .15: return 0
    return min((np.abs(a[d:] - b[:H - d]).mean(), d) for d in range(most))[1]


for app in sys.argv[1:]:
    pkg = "com.saldoa.bench.whisker" if app == "whisker" else f"in.saldoa.bench.{app}"
    tap = "input tap {} {}"
    subprocess.run(ADB + ["shell", f"am force-stop {pkg}; monkey -p {pkg} -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 4; "
                          f"{tap.format(*P['LOG_IN'])}; sleep 2; {tap.format(*P['TAB_ACTIVITY'])}; sleep 2; "
                          "(screenrecord --bit-rate 16000000 --time-limit 6 /sdcard/fling.mp4 &); sleep 1; input swipe 540 2000 540 900 120; sleep 6"],
                   stdin=subprocess.DEVNULL)
    film = os.path.join(tempfile.mkdtemp(), f"{app}.mp4")
    subprocess.run(ADB + ["pull", "/sdcard/fling.mp4", film], capture_output=True, check=True)
    subprocess.run(ADB + ["shell", f"rm /sdcard/fling.mp4; am force-stop {pkg}"])
    at = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "frame=pts_time", "-of", "csv=p=0", film],
                        capture_output=True, text=True).stdout.split()
    at = [float(t.strip(",")) for t in at if t.strip(",")]
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", film, "-fps_mode", "passthrough", "-vf",
                          f"crop={3 * W}:{H}:{X}:{Y},scale={W}:{H}:flags=area,format=gray", "-f", "rawvideo", "-"], capture_output=True).stdout
    f = np.frombuffer(raw, np.uint8).reshape(-1, H, W).astype(np.float32)
    moves = [(at[i], moved(f[i - 1], f[i])) for i in range(1, min(len(f), len(at)))]
    on = [i for i, (_, d) in enumerate(moves) if d]
    if not on: print(f"{app}: the list did not move"); continue
    fling = moves[on[0]:on[-1] + 1]
    print(f"{app}: {sum(d for _, d in fling):,} pixels in {fling[-1][0] - fling[0][0]:.2f} s")
