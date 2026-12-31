#!/usr/bin/env python3
"""apple_launch.py: the start of each app on an iPhone over the cable, for table.py's --launch.

    python3 apple_launch.py --device <id> --runner <the benchmark's test runner, built> --out <name>-launch.jsonl [--rounds 3] dartnative,flutter,nshrust,reactnative

Apple's own launch test opens the app (XCTest's launch measure, XCTApplicationLaunchMetric, five launches in a run), and the probe that `measure.py prepare`
put in the app keeps the pictures of those same launches. So the three numbers of a start have one clock and come from the same kind of launch:
  launch time   Apple's own value: from the app's start until its first frame, the launch look or the first screen
  content       to the picture after which the first screen stands (see start() in measure.py), and by the benchmark's own rule
  working tap   to the first picture of Home, with Log in tapped every 50 ms, in runs of their own
Apple's value is that of the app's first picture, 7 to 10 ms after the probe sees it, in every app we measured. So table.py adds to Apple's value how much
later than that picture the content, or Home, came in the same launch. Each row keeps the values and the pictures' times.

The runner is the benchmark's tools/ios-runner, whose testLaunch does nothing else; the README says how to build it. The apps take turns. Xcode sometimes
gives no values for a run: it is then taken again, up to three times, and the row says so. Needs Xcode, Python 3 and numpy."""
import argparse, glob, json, os, statistics as st, subprocess, tempfile, time
from pathlib import Path
from measure import PLANS, devicectl, read, start, working, mid

a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
a.add_argument('--device', required=True); a.add_argument('--runner', required=True, help='its build folder, or the .xctestrun file in it'); a.add_argument('--out', required=True); a.add_argument('--rounds', type=int, default=3)
a.add_argument('--parts', default='launch,tap'); a.add_argument('apps', help='the last part of the bundle ids, or name=bundle'); a = a.parse_args()
runner = Path(a.runner); runner = runner if runner.suffix == '.xctestrun' else next(runner.rglob('*iphoneos*.xctestrun'))
apps = dict(x.split('=') if '=' in x else (x, f'in.saldoa.bench.{x}') for x in a.apps.split(',')); raw = os.path.splitext(a.out)[0] + '_raw'


def container(bundle): return ['--device', a.device, '--domain-type', 'appDataContainer', '--domain-identifier', bundle]


def plan(bundle, text):
    with tempfile.TemporaryDirectory() as d:
        open(f'{d}/launches.txt', 'w').write(text); return devicectl('copy', 'to', *container(bundle), '--source', f'{d}/launches.txt', '--destination', 'Documents/launches.txt').returncode == 0


def five(bundle):
    """The five launches of one run, in ms; empty with what Xcode said when it gives none."""
    with tempfile.TemporaryDirectory() as d:
        r = f'{d}/run.xcresult'; said = ''
        run = lambda *c, **k: subprocess.run(c, capture_output=True, text=True, **k)
        try:
            t = run('xcodebuild', 'test-without-building', '-xctestrun', str(runner), '-destination', f'id={a.device}', '-resultBundlePath', r, '-collect-test-diagnostics', 'never',
                    '-only-testing:SaldoaBenchUITests/Device2Tests/testLaunch', env=os.environ | {'TEST_RUNNER_BUNDLE_ID': bundle, 'TEST_RUNNER_ITERATIONS': '5'}, timeout=180)
            said = '; '.join(l for l in (t.stdout + t.stderr).splitlines() if 'error:' in l)[:300]
        except subprocess.TimeoutExpired: return [], 'over 3 minutes'
        m = json.loads(run('xcrun', 'xcresulttool', 'get', 'test-results', 'metrics', '--path', r).stdout or '[]')
        v = [x['measurements'] for t in m for u in t['testRuns'] for x in u['metrics'] if 'Duration' in x['displayName'] or 'Launch' in x['displayName']]
        return [x * 1000 for x in v[0]] if v else [], said


def picture(h):
    """When the app's first picture came: the first that is not an empty window."""
    r = h['recs'][0]; return next((mid(r, k) for k, f in enumerate(r['img']) if (f[15:-9] > 30).mean() > .001), None)


names = list(apps); have = 1 + max([json.loads(l)['round'] for l in open(a.out)], default=-1) if os.path.exists(a.out) else 0
for n in range(have, have + a.rounds):
    order = names[n % len(names):] + names[:n % len(names)]
    for part in a.parts.split(','):
        for app in order[::-1] if n % 2 else order:
            for again in range(4):
                folder = f'{part}-{int(time.time())}'; there = f'{raw}/{app}-{part}{n}'
                if not plan(apps[app], f'{folder};{PLANS[part]}'): time.sleep(3); continue
                v, said = five(apps[app]); os.makedirs(there, exist_ok=True)
                devicectl('copy', 'from', *container(apps[app]), '--source', f'Documents/{folder}', '--destination', there)
                kept = sorted(glob.glob(f'{there}/**/*.bin', recursive=True), key=os.path.basename)[-5:] if len(v) == 5 else []  # Apple's test opens the app once more, before the five it counts
                if len(kept) == 5: break
                print('again:', app, part, n, said, len(v), 'values', len(kept), 'recordings', flush=True)
            else: print('left out:', app, part, n, flush=True); continue
            hs = [read(f) for f in kept]; row = {'app': app, 'part': part, 'round': n, 'again': again, 'values': v, 'picture': [picture(h) for h in hs]}
            if part == 'tap': row['tap'] = [working(h) for h in hs]
            else:
                s = [start(h) for h in hs]; row.update(screen=[x['screen'] for x in s], content=[x['content'] for x in s], complete=[x['complete'] for x in s])
            open(a.out, 'a').write(json.dumps(row) + '\n'); print(app, part, n, *(f"{k} {[round(x) if x else None for x in row[k]]}" for k in ('values', 'picture', 'screen', 'content', 'tap') if k in row), flush=True)
for b in apps.values(): plan(b, '')
