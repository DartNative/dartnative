#!/usr/bin/env python3
"""table.py: the table and the images' numbers for the iPhone, from what measure.py wrote.

    python3 table.py <name>.jsonl [more.jsonl] [--launch <apple_launch.py's>.jsonl] [--loading <name>-loading.jsonl]
                     [--tappable <slow drags of apps whose rows can be tapped>.jsonl] [--size <folder of apps, or .json>] [--apps a,b] [--out numbers.json]

Files of several runs can be given together. Prints a Markdown table; --out is what ../android/chart.py reads. Needs Python 3 alone.

How each number is made, for one app (times in ms):
  launch time        median of the launches of Apple's own launch test: until the app's first frame, the launch look or the first screen
  content            median of the same launches: Apple's value and the time from the app's first picture to the one after which the first
                     screen stands, its buttons still fading in (see start() in measure.py). By the benchmark's own rule it is "struck"
  working tap        the same, to the first picture of Home, in launches with Log in tapped every 50 ms from the start of the process
  Log in, Activity tab, filter tap     median of the taps: from the finger's lift to the picture as it stays
  slowest taps, P95  95 taps in 100 stayed within it, over the taps of all rounds
  behind the finger  median of the slow drags: how far the list lies behind the finger, over the finger's speed. For an app in --tappable,
                     from there; the number of its usual build is "struck"
  late frames        refreshes without a new picture while a flung list still moves by two points or more a refresh, in % of the refreshes
  empty rows         share of the list left empty in the hardest flings, weighed by time
  memory             median of the rounds, MB: what iOS counts for the app ten seconds after four flings, and its highest since the launch
  CPU                median, all threads of the app: for one tap (the first two of a round left out), or for one fling with the seconds after it,
                     over how long that fling moved the list
  CPU per page of new rows   median of the runs of the loading test. Late frames while rows load come from the same
                     test while the list is flung; the empty rows are printed with the second table
  app size           the app as built, in millions of bytes: of <name>.app in the folder given, without what the signing adds, or from a file with
                     each app's bytes
"""
import argparse, glob, json, math, os, statistics as st

NAMES = {"dartnative": "DartNative", "flutter": "Flutter", "nshrust": "NativeShell", "nsh": "NativeShell (TS)", "reactnative": "React Native", "swiftui": "SwiftUI"}
EYE, CHIPS, LOGIN, TAB = 90, 202, 780, 816  # where measure.py touches, down the screen
a = argparse.ArgumentParser(); a.add_argument("samples", nargs="+"); a.add_argument("--size"); a.add_argument("--launch", nargs="+", default=[]); a.add_argument("--loading", nargs="+", default=[]); a.add_argument("--tappable", nargs="+", default=[]); a.add_argument("--apps"); a.add_argument("--out"); a = a.parse_args()
rows = [json.loads(l) for f in a.samples for l in open(f)]; sizes = {}
launches = [json.loads(l) for f in a.launch for l in open(f)]; loading, tappable = ([json.loads(l) for f in files for l in open(f)] for files in (a.loading, a.tappable))
if a.size and os.path.isdir(a.size):
    for app in glob.glob(f"{a.size}/*.app"):
        files = [os.path.join(d, f) for d, _, fs in os.walk(app) for f in fs if f != "embedded.mobileprovision" and "_CodeSignature" not in d]
        sizes[os.path.basename(app)[:-4]] = sum(os.path.getsize(f) for f in files if not os.path.islink(f))
elif a.size: sizes = json.load(open(a.size))
found = {r["app"] for r in rows}; APPS = a.apps.split(",") if a.apps else [x for x in NAMES if x in found] + sorted(found - set(NAMES))


def med(xs): xs = [x for x in xs if x is not None]; return st.median(xs) if xs else None
def p95(xs):
    s = sorted(xs)
    if not s: return None
    k = .95 * (len(s) - 1); i = int(k); return s[i] + (s[min(i + 1, len(s) - 1)] - s[i]) * (k - i)


N = {}
for app in APPS:
    of = lambda part: [r for r in rows if r["app"] == app and r["part"] == part]
    tapped = lambda y: [t["whole"] for r in of("film") for t in r["taps"] if t and abs(t["y"] - y) < 2 and t["whole"] is not None]
    used = lambda what, key, skip=0: [x[key] for r in of("cpu") for x in r["cpu"].get(what, [])[skip:]]
    listed = lambda kind, key: [x[key] for r in of("scroll") for x in r["scroll"][kind] if x.get(key) is not None]
    # Apple's value is that of the app's first picture; what comes later is as much later on Apple's clock as it is in the pictures.
    since = lambda part, key: med([v + t - p for r in launches if r["app"] == app and r["part"] == part for v, p, t in zip(r["values"], r["picture"], r[key]) if None not in (p, t)])
    n = N[app] = {}; n["first"] = med([v for r in launches if r["app"] == app and r["part"] == "launch" for v in r["values"]])
    n["content"], n["fades"], n["tap"] = since("launch", "screen"), since("launch", "content"), since("tap", "tap"); n["login"], n["tab"], n["filter"], n["number"] = (med(tapped(y)) for y in (LOGIN, TAB, CHIPS, EYE))
    n["number_p95"], n["filter_p95"] = p95(tapped(EYE)), p95(tapped(CHIPS)); n["drag"] = med(listed("drag", "lag"))
    lags = [x["lag"] for r in tappable if r["app"] == app and r["part"] == "scroll" for x in r["scroll"]["drag"] if x.get("lag") is not None]
    if lags: n["drag"] = {"v": med(lags), "struck": max(0, n["drag"]), "mark": "2"}
    if None not in (n["content"], n["fades"]) and abs(n["content"] - n["fades"]) >= 1: n["content"] = {"v": n["content"], "struck": n["fades"], "mark": "1"}
    n["late"] = 100 * sum(listed("plain", "gaps")) / sum(listed("plain", "refreshes")) if listed("plain", "refreshes") else None
    n["empty"] = 100 * st.mean(listed("hard", "blank")) if listed("hard", "blank") else None
    n["memory"], n["peak"] = med(used("rest", "mb")), med(used("back", "peak"))
    n["number_mj"], n["filter_mj"], n["fling_mj"], n["login_mj"] = med(used("eye", "mj", 2)), med(used("chip", "mj", 2)), med(used("fling", "mj")), med(used("home", "mj"))
    page = lambda part: [r for r in loading if r["app"] == app and r["part"] == part and r["pages"] == 16]; moving = [r["flung"] for r in page("loadfling")]
    n["page_cpu"] = med([r["cpu_ms_per_page"] for r in page("load")]); n["page_late"] = 100 * sum(x["late"] for x in moving) / sum(x["refreshes"] for x in moving) if moving else None
    n["page_empty"] = 100 * med([x["blank"] for x in moving]) if moving else None
    n["size"] = sizes[app] / 1e6 if app in sizes else None
    for k, what, skip in (("number", "eye", 2), ("filter", "chip", 2), ("fling", "fling", 0), ("login", "home", 0), ("tab", "tab", 0)): n[k + "_cpu"] = med(used(what, "cpu", skip))
    lasts = med(listed("plain", "lasts")); n["fling_s"] = lasts / 1000 if lasts else None; n["fling_cpu_s"] = n["fling_cpu"] / n["fling_s"] if lasts and n["fling_cpu"] else None

# Title, digits after the point, key, what it counts. The first nine are the first image. "|3" puts that mark on the title.
PANELS = [("Launch time", 0, "first", "Until the app draws its first frame"), ("Cold start to content", 0, "content", "Until you see the first screen\u2019s content"),
          ("Cold start to a working tap", 0, "tap", "Until the first screen answers a tap"),
          ("Log in to the dashboard", 0, "login", ""), ("Opening the Activity tab", 0, "tab", ""), ("Filter tap", 0, "filter", ""),
          ("Slowest number taps (P95)", 0, "number_p95", ""), ("Slowest filter taps (P95)", 0, "filter_p95", ""), ("Behind the finger, slow drag", 0, "drag", ""),
          ("Late frames in flings, %", 1, "late", ""), ("Empty rows, hardest flings, %", 1, "empty", ""), ("Memory after scrolling, MB", 0, "memory", ""),
          ("CPU per number tap, ms", 0, "number_cpu", ""), ("CPU per filter tap, ms", 0, "filter_cpu", ""), ("CPU per second of fling, ms|3", 0, "fling_cpu_s", "")]
LOADING = [("Late frames while rows load, %|4", 1, "page_late", "Pages of 600 rows arrive during a fling"),
           ("CPU per page of new rows, ms|4", 0, "page_cpu", "To fetch a page, read it and add its rows")]  # the loading test
if loading: PANELS += LOADING
if sizes: PANELS += [("App size on the phone, MB|5", 1, "size", "The app alone, without its data")]
MORE = [("Memory at its peak, MB", 0, "peak"), ("Number tap (median), ms", 1, "number"), ("Processor time to log in, ms", 0, "login_cpu"), ("Processor time, Activity tab, ms", 0, "tab_cpu"), ("Processor time per fling, ms", 0, "fling_cpu"),
        ("Energy to log in, mJ", 1, "login_mj"), ("Energy per number tap, mJ", 1, "number_mj"), ("Energy per filter tap, mJ", 1, "filter_mj"), ("Energy per fling, mJ", 1, "fling_mj")]
if loading: MORE += [("Empty rows while pages arrive, %", 1, "page_empty")]


def shown(v, places): return f"{math.floor(v * 10 ** places + .5) / 10 ** places:.{places}f}"  # halves up


def line(title, places, key):
    v = {x: N[x][key]["v"] if isinstance(N[x][key], dict) else N[x][key] for x in APPS}; have = [float(shown(y, places)) for y in v.values() if y is not None]; cells = []
    for x in APPS:
        if v[x] is None: cells.append("-"); continue
        s = shown(v[x], places); s = f"**{s}**" if float(s) == min(have) else s; d = N[x][key] if isinstance(N[x][key], dict) else None
        cells.append((f"~~{shown(d['struck'], places)}~~ " if d else "") + s + (f"<sup>{d['mark']}</sup>" if d else ""))
    title, _, mark = title.partition("|"); print(f"| {title}{f'<sup>{mark}</sup>' if mark else ''} | " + " | ".join(cells) + " |")


head = "| Test | " + " | ".join(NAMES.get(x, x) for x in APPS) + " |\n| --- |" + " ---: |" * len(APPS)
print(head)
for i, (t, p, k, _) in enumerate(PANELS): line(t + (", ms" if i < 9 else ""), p, k)
print("\nMore of the same runs:\n\n" + head)
for t, p, k in MORE: line(t, p, k)
if a.out:
    json.dump({"apps": {x: NAMES.get(x, x) for x in APPS}, "fling_seconds": {x: N[x]["fling_s"] for x in APPS},
               "panels": [[t, p, {x: N[x][k] for x in APPS if N[x][k] is not None}] + ([says] if says else []) for t, p, k, says in PANELS]}, open(a.out, "w"), indent=1)
