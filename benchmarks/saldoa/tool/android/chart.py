#!/usr/bin/env python3
"""chart.py <numbers.json> <out.png>: the two results images, from what table.py wrote: <out>_speed.png has the times, <out>_cost.png the rest.
The pages are drawn by Google Chrome, 2048 pixels wide, both as high as the taller one needs.

    python3 chart.py numbers.json android.png --foot footnotes.html --mark dartnative --heading "<b>DartNative</b> on the Saldoa mobile benchmark"

--mark is the app drawn in white. --heading and --foot are HTML; --logo is an image for the heading. The images grow with the number of apps.
In --foot, the line <!-- cost --> starts the second image's notes. Each image counts its marks from 1, in the order they appear in it.
A value of {"v": 28, "struck": 0, "mark": "2"} shows the struck number beside the one that counts, with a mark for the foot."""
import argparse, html, json, math, os, re, subprocess, tempfile

a = argparse.ArgumentParser(); a.add_argument('numbers'); a.add_argument('out')
a.add_argument('--foot'); a.add_argument('--mark', default=''); a.add_argument('--heading', default='<b>Saldoa</b> mobile benchmark'); a.add_argument('--logo')
a.add_argument('--title', default='Android'); a.add_argument('--chrome', default='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
a = a.parse_args()
d = json.load(open(a.numbers)); out = os.path.splitext(os.path.abspath(a.out))[0]; foot = (open(a.foot).read() if a.foot else '').partition('<!-- cost -->')
APPS = d['apps']
P = d['panels']


def fmt(v, places): return f'{math.floor(v * 10 ** places + .5) / 10 ** places:.{places}f}'  # halves up


def panel(title, places, values, says=''):
    title, _, mark = title.partition('|')  # 'Title|3': a mark on the title
    # In the order of the value as shown; equal ones keep the order of APPS.
    fix = {x: v for x, v in values.items() if isinstance(v, dict)}; values = {x: v['v'] if isinstance(v, dict) else v for x, v in values.items()}
    struck = any('struck' in v for v in fix.values())
    rows = sorted(((values[x], x) for x in APPS if values.get(x) is not None), key=lambda r: float(fmt(r[0], places)))
    top = max(float(fmt(v, places)) for v, _ in rows) or 1
    o = [f'<div class="panel{" fixed" if struck else ""}"><h3{" class=says" if says else ""}>{html.escape(title)}{f"<sup>{mark}</sup>" if mark else ""}</h3>' + (f'<p>{html.escape(says)}</p>' if says else '')]
    for v, x in rows:
        w = 100 * max(0.0, float(fmt(v, places))) / top
        o.append(f'<div class="row{" dn" if x == a.mark else ""}"><span class="name">{html.escape(APPS[x])}</span>'
                 f'<span class="track"><span class="bar" style="width:max(3px,{w:.1f}%)"></span></span>'
                 + (f'<span class="struck">{"<s>" + fmt(fix[x]["struck"], places) + "</s>" if "struck" in fix.get(x, {}) else ""}</span>' if struck else '')
                 + f'<span class="val">{fmt(v, places)}{"<sup>" + fix[x]["mark"] + "</sup>" if x in fix else ""}</span></div>')
    return ''.join(o) + '</div>'


def page(title, note, panels, foot, high=0):
    seen = []
    def count(m):
        if m[1] not in seen: seen.append(m[1])
        return f'<sup>{seen.index(m[1]) + 1}</sup>'
    panels = re.sub(r'<sup>(\d+)</sup>', count, panels)
    return f'''<!doctype html><html><head><meta charset="utf-8">
<link href="https://fonts.googleapis.com/css2?family=Geist:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>
:root {{ --bg:#09090b; --text:#f5f5f7; --muted:#9a9ca5; --grey:#4a4c54; --line:#26272c; }}
* {{ margin:0; padding:0; box-sizing:border-box; }}
html,body {{ width:1024px; background:var(--bg); color:var(--text);
  font-family:"Geist",-apple-system,"Helvetica Neue",Arial,sans-serif; -webkit-font-smoothing:antialiased; }}
.page {{ padding:38px 56px 22px; min-height:{high}px; display:flex; flex-direction:column; }}
.brand {{ display:flex; align-items:center; gap:10px; font-size:18px; color:var(--muted); }}
.brand img {{ width:28px; height:28px; border-radius:6px; }}
.brand b {{ color:var(--text); font-weight:600; }}
h1 {{ font-size:56px; font-weight:700; letter-spacing:-1.9px; margin-top:16px; line-height:1; }}
h1 em {{ font-style:normal; color:var(--muted); }}
.note {{ font-size:17px; color:var(--muted); margin-top:10px; }}
.grid {{ display:grid; grid-template-columns:repeat(3,1fr); column-gap:38px; row-gap:26px; margin:24px 0 28px; padding-top:24px; border-top:1px solid var(--line); }}
.panel h3 {{ font-size:17px; font-weight:600; margin-bottom:6px; }}
.panel h3.says {{ margin-bottom:3px; }}
.panel h3 sup {{ font-size:10px; font-weight:500; color:var(--muted); line-height:0; margin-left:1px; }}
.panel p {{ font-size:13px; color:var(--muted); margin-bottom:6px; }}
.row {{ display:grid; grid-template-columns:98px 1fr 46px; align-items:center; height:22px; color:var(--muted); font-size:14.5px; }}
.track {{ height:10px; margin:0 8px 0 2px; }}
.bar {{ display:block; height:10px; border-radius:0 5px 5px 0; background:var(--grey); }}
.val {{ text-align:right; font-variant-numeric:tabular-nums; }}
.fixed .row {{ grid-template-columns:98px 1fr 34px 46px; }}
.struck {{ text-align:right; font-size:14.5px; font-weight:500; color:#c4c6ce; font-variant-numeric:tabular-nums; }}
.struck s {{ position:relative; text-decoration:none; }}
.struck s::after {{ content:""; position:absolute; left:-4px; right:-4px; top:50%; height:1.5px; margin-top:-.5px; background:#ff6b5e; border-radius:1px; }}
.val {{ position:relative; }}
.val sup {{ position:absolute; left:100%; top:-3px; font-size:10px; font-weight:500; color:var(--muted); }}
.row.dn {{ color:var(--text); font-weight:600; }}
.row.dn .bar {{ background:var(--text); }}
.foot {{ margin-top:auto; border-top:1px solid var(--line); padding-top:10px;
  font-size:12.5px; line-height:1.42; color:var(--muted); }}
.foot sup {{ font-size:9px; line-height:0; }}
.foot b {{ color:var(--text); font-weight:600; }}
</style></head><body><div class="page">
<div class="brand">{f'<img src="file://{os.path.abspath(a.logo)}">' if a.logo else ''}<span>{a.heading}</span></div>
<h1>{html.escape(a.title)}, <em>{title}</em></h1>
<div class="note">{note}</div>
<div class="grid">{panels}</div>
<div class="foot">{foot}</div>
</div><script>document.fonts.ready.then(() => document.body.dataset.high = Math.ceil(document.querySelector(".page").getBoundingClientRect().height))</script></body></html>'''


tmp = tempfile.mkdtemp()


def chrome(content, *more):
    p = os.path.join(tmp, 'page.html'); open(p, 'w').write(content)
    return subprocess.run([a.chrome, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run', f'--user-data-dir={tmp}/profile',
                           '--force-device-scale-factor=2', '--virtual-time-budget=6000', '--allow-file-access-from-files', *more, f'file://{p}'],
                          stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=True, timeout=90).stdout.decode()


IMAGES = {'speed': ('how long you wait.', 'In milliseconds. Lower is better in every test.', ''.join(panel(*p) for p in P[:9]), foot[0].strip()),
          'cost': ('smoothness and cost.', 'Lower is better in every test.', ''.join(panel(*p) for p in P[9:]), (foot[2] or foot[0]).strip())}
high = max(int(re.search(r'data-high="(\d+)"', chrome(page(*i), '--window-size=1024,1000', '--dump-dom'))[1]) for i in IMAGES.values())
for name, i in IMAGES.items():
    chrome(page(*i, high), f'--window-size=1024,{high}', f'--screenshot={out}_{name}.png'); print('wrote', f'{out}_{name}.png')
