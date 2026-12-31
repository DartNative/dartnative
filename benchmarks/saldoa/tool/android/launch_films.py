#!/usr/bin/env python3
"""launch_films.py: the benchmark's filmed run cut down to a launch, Log in, three number taps and the Activity tab, for more filmed
launches of each app in the time of one. The other steps of tools/v3/bench3_android.py, its arguments and its files are as they are.
measure.sh starts it, from the benchmark's checkout."""
import os, subprocess, sys, time

sys.path.insert(0, os.path.join(os.getcwd(), "tools", "v3"))
import bench3_android as B  # noqa: E402


def short(app, d, rid, kind="recorded"):
    pkg, trace, video = B.package(app), "/data/misc/perfetto-traces/v3.pb", "/sdcard/v3rec.mp4"
    log = {"app": app, "run": rid, "type": kind}
    B.perfetto_start(pkg, trace)
    B.sh(f"am force-stop {pkg}"); B.keepawake(); time.sleep(1.5)
    subprocess.run(B.ADB + ["logcat", "-c"]); B.sh(f"rm -f {video}")
    film = subprocess.Popen(B.ADB + ["shell", f"screenrecord --bit-rate 20000000 --time-limit 60 {video}"]); time.sleep(1.5)
    B.mono_ns(); B.sh(f"monkey -p {pkg} -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1"); time.sleep(3)
    B.G.run([("tap", *B.LOG_IN), ("sleep", 2000)])
    B.G.run([s for _ in range(3) for s in (("tap", *B.EYE), ("sleep", 900))])
    B.G.run([("tap", *B.TAB_ACTIVITY), ("sleep", 1500)])
    log["gestures"] = {"taps": 3, "chips": 0, "flings": []}
    B.sh("pkill -INT screenrecord"); film.wait(timeout=30); time.sleep(1); B.perfetto_stop()
    log["markers"] = B.markers(B.logcat()); log["launch_cmd_ns"] = log["markers"].get("launch_cmd")
    for f, ext in ((trace, "pb"), (video, "mp4")): subprocess.run(B.ADB + ["pull", f, str(d / f"{rid}.{ext}")], capture_output=True)
    B.sh(f"rm -f {video}; am force-stop {pkg}")
    return log


B.run_recorded = short
B.main()
