#!/usr/bin/env python3
"""table.py: the table and the images' numbers, from what measure.sh wrote.

    python3 table.py --samples <name>-main-samples.jsonl <name>-drag-samples.jsonl <name>-films-samples.jsonl \\
        --earlier <name>-earlier.jsonl [--tappable <drags of apps whose rows can be tapped>.jsonl] [--loading <name>-loading.jsonl]
        [--size <what app_size.py wrote>.json] [--hz 90] [--share .3] [--out numbers.json]

Files of several runs can be given together: an app's number is over all its runs. Prints a Markdown table; --out is what chart.py reads.
Needs Python 3 alone.

How each number is made, for one app (all in ms unless said):
  launch, P95, CPU   as the benchmark's tools/report2.py makes them, from the earlier harness's rows
  content            median of the filmed launches: from Android's startup start to the first frame after which the first screen
                     stands, its buttons still fading in (stands()). Where the benchmark's own rule gives another number, that one is kept as "struck"
  working tap, Log in, Activity tab     median of the runs
  filter tap         median of the runs' medians
  behind the finger  median of the runs' medians. For an app in --tappable, from there; the number of its usual build is "struck"
  late frames        refreshes without a new frame while flings move, in % of all refreshes, all runs together
  empty rows         share of the list left empty in the hardest flings (15,000 dp/s), weighed by time, all filmed runs together
  memory             median of the runs: PSS ten seconds after the last of five flings
  CPU per second of fling    CPU per fling, over how long that fling moved the list (its frames at the display's rate)
  CPU per page of new rows   median of the runs of loading/loading.py. Late frames while rows load come from the same
                             test while the list is flung; the empty rows are printed
  app size           the app's file and what Android unpacks from it, in millions of bytes
"""
import argparse, json, math, statistics as st, sys

NAMES = {"dartnative": "DartNative", "flutter": "Flutter", "nshrust": "NativeShell", "nsh": "NativeShell (TS)", "reactnative": "React Native",
         "loom": "RN + Loom", "nitroui": "NitroUI", "one": "One", "whisker": "Whisker", "rune": "Rune", "lynx": "Lynx", "exact": "Exact",
         "views": "Kotlin", "kotlin": "Kotlin (Compose)"}
a = argparse.ArgumentParser()
a.add_argument("--samples", nargs="+", default=[]); a.add_argument("--earlier", nargs="+", default=[]); a.add_argument("--tappable", nargs="+", default=[]); a.add_argument("--loading", nargs="+", default=[]); a.add_argument("--size")
a.add_argument("--hz", type=float, default=90); a.add_argument("--share", type=float, default=.3); a.add_argument("--apps", help="which apps, with commas; all if left out"); a.add_argument("--out")
a = a.parse_args()


def rows(files):
    """The runs of these files. A run that failed is named and left out: the benchmark's script repeats it up to two times."""
    out = []
    for f in files:
        for r in map(json.loads, open(f)):
            if r.get("error"): print(f"left out: {r['app']} {r.get('run', '')}: {r['error']}", file=sys.stderr)
            else: out.append(r)
    return out


def med(xs): xs = [x for x in xs if x is not None]; return st.median(xs) if xs else None
def p95(xs): s = sorted(xs); return s[min(len(s) - 1, max(0, round(.95 * len(s) + .5) - 1))] if s else None
def after(series, ok): return series[min(max((i for i, x in enumerate(series) if not ok(*x[1:])), default=-1) + 1, len(series) - 1)][0]
def stands(r):
    """The first filmed frame after which the first screen stands, its buttons still fading in: what is not background is what stays, and three tenths
    (--share) of what the screen draws are as they stay. The header and the picture, which do not fade in, are almost half of it. A run's series is timed from the
    command that opens the app; the benchmark's own content, in both, gives the way to Android's startup start."""
    s = r["welcome_series"]; there = s[-1][1] + .05
    return after(s, lambda drawn, middle, near: drawn <= there and near >= a.share) - after(s, lambda drawn, middle, near: drawn <= there and middle >= .1) + r["content_stays_ms"]
def drag(rs): return med([med(r["drag_lag_ms"]) for r in rs if r.get("drag_lag_ms")])


samples, earlier, tappable = rows(a.samples), [r for r in rows(a.earlier) if r.get("input_events_ok")], rows(a.tappable)
loading, sizes = rows(a.loading), json.load(open(a.size)) if a.size else {}
found = {r["app"] for r in samples + earlier}
APPS = a.apps.split(",") if a.apps else [x for x in NAMES if x in found] + sorted(found - set(NAMES))
N = {}
for app in APPS:
    mine = [r for r in samples if r["app"] == app]; old = [r for r in earlier if r["app"] == app]; n = N[app] = {}
    timed = [r for r in mine if r["type"] == "timed"]; films = [r for r in mine if r["type"] == "recorded"]
    n["launch"] = med([r.get("launch_ms") for r in old])
    stays = [r for r in films if r.get("content_stays_ms") is not None]
    first, content = med([r.get("content_ms") for r in stays]), med([r["content_stays_ms"] for r in stays])
    screen = med([stands(r) for r in stays if r.get("welcome_series")]) or content
    n["content"] = screen if screen is None or abs(screen - first) < 1 else {"v": screen, "struck": first, "mark": "1"}
    n["tap"] = med([r.get("first_working_tap_ms") for r in mine if r["type"] == "firsttap"])
    n["login"] = med([r.get("login_to_home_ms") for r in timed]); n["tab"] = med([r.get("tab_to_activity_ms") for r in timed])
    n["filter"] = med([med(r["chip_first_ms"]) for r in timed if r.get("chip_first_ms")])
    n["number_p95"] = p95([x for r in old for x in r["eye_ms"]]); n["filter_p95"] = p95([x for r in old for x in r["chip_ms"]])
    n["drag"] = drag([r for r in mine if r["type"] == "dragrec"])
    if any(r["app"] == app for r in tappable): n["drag"] = {"v": drag([r for r in tappable if r["app"] == app]), "struck": max(0, n["drag"]), "mark": "2"}
    # A slow drag is left out of the late frames: it starts with a wait for the finger to pass Android's own threshold.
    gaps = [max(1, round(i * a.hz / 1000)) for r in timed for k, s in (r.get("scenarios") or {}).items() if k != "drag" for i in s.get("intervals", [])]
    n["late"] = 100 * sum(g - 1 for g in gaps) / sum(gaps) if gaps else None
    hard = [m for r in films for m in (r.get("scenarios") or {}).get("f15k", []) if m]
    n["empty"] = 100 * sum(m["blank_share"] * m["motion_ms"] for m in hard) / sum(m["motion_ms"] for m in hard) if hard else None
    n["memory"] = med([r.get("pss_after_mb") for r in timed])
    for k in ("eye", "chip", "fling"): n[f"{k}_cpu"] = med([r.get(f"{k}_cpu_ms") for r in old])
    lasts = med([f for r in old for f in r["fling_frames"]])
    page = lambda kind: [r for r in loading if r["app"] == app and r["kind"] == kind]
    n["page_cpu"] = med([r["cpu_ms_per_page"] for r in page("rest")]); moving, seen = page("timed"), page("filmed")
    n["page_late"] = 100 * sum(r["late"] for r in moving) / sum(r["refreshes"] for r in moving) if moving else None
    n["page_empty"] = 100 * med([r["empty_share"] for r in seen]) if seen else None
    n["size"] = sum(sizes[app].values()) / 1e6 if app in sizes else None
    n["fling_s"] = lasts / a.hz if lasts else None; n["fling_cpu_s"] = n["fling_cpu"] / n["fling_s"] if lasts and n["fling_cpu"] else None

# Title, digits after the point, key, what it counts. The first nine are the first image. "|3" puts that mark on the title.
PANELS = [("Launch time", 0, "launch", "Until the app draws its first screen"), ("Cold start to content", 0, "content", "Until you see the first screen\u2019s content"),
          ("Cold start to a working tap", 0, "tap", "Until the first screen answers a tap"),
          ("Log in to the dashboard", 0, "login", ""), ("Opening the Activity tab", 0, "tab", ""), ("Filter tap", 0, "filter", ""),
          ("Slowest number taps (P95)", 0, "number_p95", ""), ("Slowest filter taps (P95)", 0, "filter_p95", ""), ("Behind the finger, slow drag", 0, "drag", ""),
          ("Late frames in flings, %", 1, "late", ""), ("Empty rows, hardest flings, %", 1, "empty", ""), ("Memory after scrolling, MB", 0, "memory", ""),
          ("CPU per number tap, ms", 0, "eye_cpu", ""), ("CPU per filter tap, ms", 0, "chip_cpu", ""), ("CPU per second of fling, ms|3", 0, "fling_cpu_s", "")]


LOADING = [("Late frames while rows load, %|4", 1, "page_late", "Pages of 600 rows arrive during a fling"),
           ("CPU per page of new rows, ms|4", 0, "page_cpu", "To fetch a page, read it and add its rows")]  # the loading test
if any(N[x]["page_cpu"] is not None for x in APPS): PANELS += LOADING
else: LOADING = []
if any(N[x]["size"] is not None for x in APPS): PANELS += [("App size on the phone, MB|5", 1, "size", "The app alone, without its data")]


def shown(v, places): return f"{math.floor(v * 10 ** places + .5) / 10 ** places:.{places}f}"  # halves up


print("| Test | " + " | ".join(NAMES.get(x, x) for x in APPS) + " |\n| --- |" + " ---: |" * len(APPS))
for i, (title, places, key, _) in enumerate(PANELS):
    v = {x: N[x][key]["v"] if isinstance(N[x][key], dict) else N[x][key] for x in APPS}; have = [float(shown(y, places)) for y in v.values() if y is not None]
    cells = []
    for x in APPS:
        if v[x] is None: cells.append("-"); continue
        s = shown(v[x], places); s = f"**{s}**" if float(s) == min(have) else s
        cells.append((f"~~{shown(N[x][key]['struck'], places)}~~ " if isinstance(N[x][key], dict) else "") + s + (f"<sup>{N[x][key]['mark']}</sup>" if isinstance(N[x][key], dict) else ""))
    title, _, mark = title.partition("|")
    print(f"| {title}{', ms' if i < 9 else ''}{f'<sup>{mark}</sup>' if mark else ''} | " + " | ".join(cells) + " |")
for x in APPS if LOADING else []: print(f"{NAMES.get(x, x)}, while pages arrive: late frames {N[x]['page_late']:.2f} %, empty rows {N[x]['page_empty']:.2f} %", file=sys.stderr)
if a.out:
    json.dump({"apps": {x: NAMES.get(x, x) for x in APPS}, "fling_seconds": {x: N[x]["fling_s"] for x in APPS},
               "panels": [[t, p, {x: N[x][k] for x in APPS if N[x][k] is not None}] + ([says] if says else []) for t, p, k, says in PANELS]}, open(a.out, "w"), indent=1)
