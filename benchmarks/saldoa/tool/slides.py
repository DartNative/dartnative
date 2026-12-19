#!/usr/bin/env python3
"""slides.py <android|iphone> <report json> <out.png> [--draft]: one benchmark slide, DartNative beside Flutter, NSH (Rust) and React Native,
the panels of the benchmark author's own slides plus the screen changes. HTML rendered by headless Chrome at 1638 x 2048.
The report json is the one the benchmark's report script writes. DN_LOGO, optional, is the path of a logo for the heading."""
import html, json, os, subprocess, sys, tempfile

kind, src, out = sys.argv[1], sys.argv[2], sys.argv[3]
draft = '--draft' in sys.argv
d = json.load(open(src))
NAMES = {'dartnative': 'DartNative', 'flutter': 'Flutter', 'nshrust': 'NSH (Rust)', 'reactnative': 'React Native'}
APPS = [a for a in ('dartnative', 'flutter', 'nshrust', 'reactnative') if a in d]

if kind == 'android':
    PANELS = [
        ('Cold start, ms', 'launch_p50', 0),
        ('Log in to Home, ms', 'login_p50', 0),
        ('Home to Activity tab, ms', 'tab_p50', 0),
        ('Eye tap to frame, P95 ms', 'eye_p95', 1),
        ('Filter chip to frame, P95 ms', 'chip_p95', 1),
        ('CPU per filter chip tap, ms', 'chip_cpu_ms', 0),
        ('Fling frames missed, %', 'fling_missed_pct', 1),
        ('Memory after scrolling, MB', 'pss_scrolled', 0),
    ]
    TITLE = 'Android'
    NOTE = 'Lower is better in every test. Tap times are input to frame on screen.'
    DEVICE = 'Xiaomi 11 Lite 5G NE, Android 14, 90 Hz, release builds, 6 rounds each: medians, and tap P95 over the taps of all rounds.'
    RANKED = 'first and second'
else:
    PANELS = [(t, k, p) for t, k, p in json.loads(os.environ['IPHONE_PANELS'])]
    TITLE = 'iPhone'
    NOTE = 'Lower is better in every test. CPU is the work each tap costs the app.'
    DEVICE = os.environ['IPHONE_DEVICE']
    RANKED = 'first and second'


LINEUP = ', '.join(NAMES[a] for a in APPS[:-1]) + ' and ' + NAMES[APPS[-1]]
RN_NOTE = (', and with React Native, which all our benchmarks include' if 'reactnative' in APPS else '')


def fmt(v, places):
    return f'{v:.{places}f}' if places else f'{round(v):d}'


def panel(title, key, places):
    # Ordered by the value as shown; equal shown values keep the APPS order.
    rows = sorted(((d[a][key], a) for a in APPS if d[a].get(key) is not None), key=lambda r: float(fmt(r[0], places)))
    top = max(v for v, _ in rows) or 1
    out = [f'<div class="panel"><h3>{html.escape(title)}</h3>']
    for v, a in rows:
        w = max(1.5, 100 * v / top)
        cls = 'row dn' if a == 'dartnative' else 'row'
        out.append(f'<div class="{cls}"><span class="name">{NAMES[a]}</span>'
                   f'<span class="track"><span class="bar" style="width:{w:.1f}%"></span></span>'
                   f'<span class="val">{fmt(v, places)}</span></div>')
    out.append('</div>')
    return ''.join(out)


page = f'''<!doctype html><html><head><meta charset="utf-8">
<link href="https://fonts.googleapis.com/css2?family=Geist:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>
:root {{ --bg:#09090b; --text:#f5f5f7; --muted:#9a9ca5; --faint:#5d5f66; --track:#26272c; --grey:#3f4147;
  --grad:linear-gradient(90deg,#fa60a6 0%,#ef388b 32%,#e99173 50%,#d7ba52 77%,#b5c75e 100%); }}
* {{ margin:0; padding:0; box-sizing:border-box; }}
html,body {{ width:819px; height:1024px; background:var(--bg); color:var(--text);
  font-family:"Geist",-apple-system,"Helvetica Neue",Arial,sans-serif; -webkit-font-smoothing:antialiased; }}
.page {{ padding:46px 54px 0 54px; height:1024px; position:relative; }}
.brand {{ display:flex; align-items:center; gap:10px; font-size:17px; color:var(--muted); letter-spacing:.1px; }}
.brand img {{ width:26px; height:26px; border-radius:6px; }}
.brand b {{ color:var(--text); font-weight:600; }}
h1 {{ font-size:62px; font-weight:700; letter-spacing:-2px; margin-top:26px; line-height:1; }}
h1 em {{ font-style:normal; color:var(--muted); }}
.note {{ font-size:17px; color:var(--muted); margin-top:18px; }}
.grid {{ display:grid; grid-template-columns:1fr 1fr; column-gap:44px; row-gap:30px; margin-top:34px; }}
.panel h3 {{ font-size:17px; font-weight:600; margin-bottom:12px; }}
.row {{ display:grid; grid-template-columns:104px 1fr 56px; align-items:center; height:25px; color:var(--muted); font-size:15.5px; }}
.track {{ height:11px; margin:0 12px 0 4px; }}
.bar {{ display:block; height:11px; border-radius:6px; background:var(--grey); }}
.val {{ text-align:right; font-variant-numeric:tabular-nums; }}
.row.dn {{ color:var(--text); font-weight:600; }}
.row.dn .bar {{ background:var(--text); }}
.foot {{ position:absolute; left:54px; right:54px; bottom:38px; border-top:1px solid #26272c; padding-top:18px;
  font-size:13.5px; line-height:1.5; color:var(--muted); }}
.foot b {{ color:var(--text); font-weight:600; }}
.draft {{ position:absolute; top:44px; right:54px; font-size:13px; font-weight:600; color:#09090b; background:#d7ba52;
  padding:4px 10px; border-radius:999px; }}
</style></head><body><div class="page">
<div class="brand">{f'<img src="file://{os.environ["DN_LOGO"]}">' if os.environ.get('DN_LOGO') else ''}<span><b>DartNative</b> on the Saldoa mobile benchmark</span></div>
{'<div class="draft">DRAFT</div>' if draft else ''}
<h1>{TITLE}, <em>test by test.</em></h1>
<div class="note">{html.escape(NOTE)}</div>
<div class="grid">{''.join(panel(*p) for p in PANELS)}</div>
<div class="foot"><b>{html.escape(LINEUP)} on the benchmark's three Saldoa screens and its own harness.</b>
We compared DartNative with the two frameworks that placed {RANKED} in the benchmark author's own Android ranking{RN_NOTE}; we did not have time to test all frameworks from the original benchmark.
{html.escape(DEVICE)} Benchmark: github.com/pythonhubdev/saldoa-mobile-bench (v2).</div>
</div></body></html>'''

tmp = tempfile.mkdtemp()
page_path = os.path.join(tmp, 'slide.html')
open(page_path, 'w').write(page)
chrome = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
subprocess.run([chrome, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run',
                f'--user-data-dir={tmp}/profile', '--force-device-scale-factor=2', '--window-size=819,1024',
                '--virtual-time-budget=6000', '--allow-file-access-from-files', f'--screenshot={out}', f'file://{page_path}'],
               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
print('wrote', out)
