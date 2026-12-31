#!/usr/bin/env python3
"""loading.py: what an app pays for data that arrives while you scroll. Activity opens empty and loads sixteen pages of 600 transactions
from server.py, one after the other, while the list is flung. Run it from the benchmark's checkout, with the apps' loading builds installed:

    SERIAL=<adb serial> INPUT=touch REFRESH_HZ=90 SCREEN_H=2400 python3 <this folder>/loading.py --apps dartnative,flutter,views --rounds 3 --out loading

Three runs of each app in a round, the apps in turns:
  timed   nine flings while the pages arrive, then nine more once all are there. Late frames: refreshes without a new frame while the list
          glides, from Android's own records. The second nine say what the same flings cost without loading.
  filmed  the same first nine flings with a film: the share of the list that is empty (the benchmark's magenta background).
  rest    no fling: the processor time of the whole app, all its threads, for one page: from the third page to the last, when the screen
          is set up and only pages arrive. Read from Android's record of what ran on the processor. The time with the first pages
          counted too, from just before the first one, is kept as cpu_ms_per_page_from_first.
The rows go to results/v3/android/raw/<out>-loading.jsonl, and the medians to the screen. The phone gets the density the benchmark's tap
positions are for, and its own back at the end."""
import argparse, json, os, random, statistics as st, subprocess, sys, time
from pathlib import Path
from perfetto.trace_processor import TraceProcessor

sys.path.insert(0, os.path.join(os.getcwd(), "tools", "v3"))
import analyze3_android as A, bench3_android as B  # noqa: E402

PAGES, FLINGS, GAP = 16, 9, 430
TRACE, FILM = "/data/misc/perfetto-traces/v3.pb", "/sdcard/v3rec.mp4"
STROKES = [s for _ in range(FLINGS) for s in (("swipe", B.MID_X, 2000, B.MID_X, 1000, 57), ("sleep", GAP))]


SCHED = """buffers { size_kb: 131072 fill_policy: RING_BUFFER }
data_sources { config { name: "linux.process_stats" process_stats_config { scan_all_processes_on_start: true } } }
data_sources { config { name: "linux.ftrace" ftrace_config { ftrace_events: "sched/sched_switch" ftrace_events: "task/task_newtask" ftrace_events: "task/task_rename" } } }
duration_ms: 60000
"""


def cpu(trace, pkg, a, b, pages):
    """Processor time of the app's threads from a to b (CLOCK_MONOTONIC, ns), a page; and the five busiest threads."""
    tp = TraceProcessor(trace=str(trace)); shift = next(iter(tp.query("select to_monotonic(ts) - ts d from sched limit 1"))).d; a -= shift; b -= shift
    t = {r.n: r.ms / pages for r in tp.query(f"select coalesce(t.name, '?') n, sum(min(s.ts + s.dur, {b}) - max(s.ts, {a})) / 1e6 ms from sched s join thread t using (utid) "
                                             f"join process p using (upid) where p.name glob '{pkg}*' and s.ts < {b} and s.ts + s.dur > {a} group by 1")}
    tp.close(); return sum(t.values()), {k: round(v, 1) for k, v in sorted(t.items(), key=lambda x: -x[1])[:5]}


def open_home(pkg):
    # The phone reaches server.py through the cable; the tunnel is gone after a break in the connection.
    subprocess.run(B.ADB + ["wait-for-device", "reverse", "tcp:8787", "tcp:8787"], capture_output=True)
    B.sh(f"am force-stop {pkg}"); B.keepawake(); time.sleep(1.5); subprocess.run(B.ADB + ["logcat", "-c"])


def start(pkg):
    B.mono_ns(); B.sh(f"monkey -p {pkg} -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1"); time.sleep(3)
    B.G.run([("tap", *B.LOG_IN), ("sleep", 2500)])


def late(presents, strokes, end):
    """While the list glides on its own: from each finger's lift to the next touch. A touch stops a moving list, and Android's lists then
    wait for the finger to pass their threshold, which has nothing to do with loading."""
    gaps = []
    for g, after in zip(strokes, strokes[1:] + [None]):
        ps = [p for p in presents if g["up"] <= p <= min(end, after["down"] if after else end)]; gaps += [(b - a) / 1e6 for a, b in zip(ps, ps[1:])]
    n = [max(1, round(x / A.P)) for x in gaps]
    return {"late": sum(k - 1 for k in n), "refreshes": sum(n), "longest_ms": max(gaps) if gaps else None}


def run(app, kind, d, rid):
    pkg = B.package(app); out = {"app": app, "kind": kind}
    open_home(pkg)
    if kind == "rest":
        B.sh(f"rm -f {TRACE}; perfetto -c - --txt -o {TRACE} --background-wait", input=SCHED); start(pkg)
        B.G.run([("tap", *B.TAB_ACTIVITY), ("sleep", 7500)]); B.perfetto_stop(); m = B.markers(B.logcat()); B.sh(f"am force-stop {pkg}")
        subprocess.run(B.ADB + ["pull", TRACE, str(d / f"{rid}.pb")], capture_output=True)
        t = [m[f"page_{p}"] for p in range(PAGES) if f"page_{p}" in m]; out["pages"] = len(t)
        if len(t) < PAGES: return out
        out["ms_between_pages"] = st.median((b - a) / 1e6 for a, b in zip(t, t[1:])); after = int(150e6)  # a page's own work ends within 150 ms
        end = t[-1] + after; out["cpu_ms_per_page"], out["threads"] = cpu(d / f"{rid}.pb", pkg, t[1] + after, end, PAGES - 2)
        out["cpu_ms_per_page_from_first"], _ = cpu(d / f"{rid}.pb", pkg, t[0] - int(300e6), end, PAGES); return out
    B.perfetto_start(pkg, TRACE)
    if kind == "filmed":
        B.sh(f"rm -f {FILM}"); film = subprocess.Popen(B.ADB + ["shell", f"screenrecord --bit-rate 20000000 --time-limit 60 {FILM}"]); time.sleep(1.5)
    start(pkg)
    B.G.run([("tap", *B.TAB_ACTIVITY), ("sleep", 1500)] + STROKES + [("sleep", 2500)])
    if kind == "timed": B.G.run([("sleep", 1500)] + STROKES + [("sleep", 2500)])
    else: B.sh("pkill -INT screenrecord"); film.wait(timeout=30); time.sleep(1)
    B.perfetto_stop(); m = B.markers(B.logcat()); B.sh(f"am force-stop {pkg}")
    subprocess.run(B.ADB + ["pull", TRACE, str(d / f"{rid}.pb")], capture_output=True)
    tr = A.read_trace(d / f"{rid}.pb", pkg); g = tr["gestures"]; out["pages"] = sum(f"page_{p}" in m for p in range(PAGES))
    want = 2 + FLINGS * (2 if kind == "timed" else 1)
    if len(g) != want: out["error"] = f"saw {len(g)} gestures, expected {want}"; return out
    first, end = g[2], min(m.get(f"page_{PAGES - 1}", 1 << 62), g[1 + FLINGS]["up"] + int(GAP * 1e6))
    out["pages_while_flung"] = sum(first["down"] < m.get(f"page_{p}", 0) <= end for p in range(PAGES)); out["seconds"] = (end - first["down"]) / 1e9
    if kind == "timed":
        out |= late(tr["presents"], g[2:2 + FLINGS], end)
        again = g[2 + FLINGS:]; out["after"] = late(tr["presents"], again, again[0]["up"] + (end - first["up"]))
    else:
        subprocess.run(B.ADB + ["pull", FILM, str(d / f"{rid}.mp4")], capture_output=True); B.sh(f"rm -f {FILM}")
        rows = A.scan_video(d / f"{rid}.mp4"); off, match = A.sync(rows, tr, {"markers": m}); out["film_matched"] = match
        seg = [r for r in rows if first["down"] <= r["t"] * 1e9 + off <= end]; whole = A.LIST_Y[1] - A.LIST_Y[0]
        time_ = sum(b["t"] - a["t"] for a, b in zip(seg, seg[1:]))
        out["empty_share"] = sum(a["blank_lines"] / whole * (b["t"] - a["t"]) for a, b in zip(seg, seg[1:])) / time_
        out["empty_worst"] = max(r["blank_lines"] for r in seg) / whole; out["moved_px"] = sum(abs(r["shift"]) for r in seg if r.get("shift"))
    return out


def med(xs): xs = [x for x in xs if x is not None]; return st.median(xs) if xs else float("nan")


def main():
    a = argparse.ArgumentParser(); a.add_argument("--density", default="352"); a.add_argument("--apps", required=True); a.add_argument("--rounds", type=int, default=3); a.add_argument("--out", default="loading")
    a.add_argument("--kinds", default="timed,filmed,rest"); a.add_argument("--keep", action="store_true", help="keep the traces and films"); a = a.parse_args()
    apps = a.apps.split(","); d = B.ROOT / "results/v3/android/data" / a.out; d.mkdir(parents=True, exist_ok=True)
    raw = B.ROOT / f"results/v3/android/raw/{a.out}-loading.jsonl"; raw.parent.mkdir(parents=True, exist_ok=True); rows = []
    B.sh(f"wm density {a.density}; wm fixed-to-user-rotation enabled; wm user-rotation lock 0; input keyevent KEYCODE_WAKEUP")
    for app in apps: B.sh(f"cmd package compile -m speed -f {B.package(app)}")
    with open(raw, "a") as f:
        for r in range(a.rounds):
            order = apps[:]; random.Random(700 + r).shuffle(order)
            for app in order:
                for kind in a.kinds.split(","):
                    rid = f"r{r}-{app}-{kind}"
                    for attempt in range(3):  # a failed run is kept in the file, and repeated up to two times
                        try: x = run(app, kind, d, rid)
                        except Exception as e: x = {"app": app, "kind": kind, "error": repr(e)}; B.perfetto_stop()
                        if not x.get("error") and x["pages"] < PAGES: x["error"] = f"{x['pages']} of {PAGES} pages"
                        x |= {"round": r}; rows.append(x); f.write(json.dumps(x) + "\n"); f.flush(); print({k: round(v, 3) if isinstance(v, float) else v for k, v in x.items()}, flush=True)
                        if not x.get("error"): break
                    if not a.keep:
                        for e in ("pb", "mp4"): (d / f"{rid}.{e}").unlink(missing_ok=True)
    print(f"\n{'':14}{'late %':>9}{'late % after':>14}{'longest ms':>12}{'empty %':>9}{'CPU ms a page':>15}{'from the first':>16}{'pages while flung':>19}")
    for app in apps:
        o = lambda k: [x for x in rows if x["app"] == app and x["kind"] == k and not x.get("error")]
        t, v, c = o("timed"), o("filmed"), o("rest"); share = lambda xs: 100 * sum(x["late"] for x in xs) / max(1, sum(x["refreshes"] for x in xs))
        print(f"{app:14}{share(t):9.2f}{share([x['after'] for x in t]):14.2f}{med([x['longest_ms'] for x in t]):12.1f}{100 * med([x['empty_share'] for x in v]):9.2f}{med([x['cpu_ms_per_page'] for x in c]):15.1f}{med([x['cpu_ms_per_page_from_first'] for x in c]):16.1f}{med([x['pages_while_flung'] for x in t]):19.0f}")


if __name__ == "__main__":
    old = [x.split(":")[1].strip() for x in B.sh("wm density").splitlines() if x.startswith("Override")]; turn = B.sh("settings get system accelerometer_rotation").strip()
    try: main()
    finally: B.sh(f"wm density {old[0] if old else 'reset'}; wm fixed-to-user-rotation default; settings put system accelerometer_rotation {turn}")
