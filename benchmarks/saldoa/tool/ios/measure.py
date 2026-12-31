#!/usr/bin/env python3
"""measure.py: measures the benchmark's apps on an iPhone, over a cable or Wi-Fi, with no test runner.

    measure.py prepare --device <id> <signed app> [...]        puts the probe (probe.m) in a copy of each app, signs it as it was, installs it
    measure.py run --device <id> --out <name>.jsonl dartnative,flutter,nshrust,reactnative [--rounds 3] [--parts film,film,cpu,scroll]
    measure.py run --device <id> --out <name>-loading.jsonl <the apps' loading builds> --parts load,loadfling

The probe is a small library inside the app. It plays the touches, keeps the pictures the system draws of the app with their times, and reads
the processor time, the energy and the memory iOS counts for the app. It is the same for every app, and what its own threads use is taken off.
The start of the app is measured by apple_launch.py, with the same probe, inside Apple's launch test. It calls functions of iOS that Apple does not document, so it is for a phone of yours and never for an app you publish.

A run is one launch of one app. The apps take turns. The raw recordings go to <name>_raw/, one line for each run to <name>.jsonl, which is
what table.py reads. An app is given by the last part of its bundle id (in.saldoa.bench.flutter), or as name=bundle.
Needs Xcode, Python 3 and numpy."""
import argparse, json, os, plistlib, shutil, statistics as st, struct, subprocess, sys, tempfile, time
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
# Where to touch, in points, on a screen of 402 x 874 (iPhone 16 Pro): Log in, the eye, the Activity tab, the four chips.
LOGIN, EYE, TAB, CHIPS = '310,780', '271,90', '122,816', [f'{x},202' for x in (107, 196, 304, 36)]
SETTLE = 2200  # ms after the launch, before the first touch
PLANS = {
  # Log in, the taps and the tab, filmed
  'film': f'rec full;ready;wait {SETTLE};tap {LOGIN};wait 1100;' + ''.join(f'tap {EYE};wait 500;' for _ in range(12)) + f'tap {TAB};wait 1100;' + ''.join(f'tap {CHIPS[i % 4]};wait 550;' for i in range(12)) + 'rec off;lift',
  # for apple_launch.py: the first screen as it comes, and Log in tapped every 50 ms from the start of the process
  'launch': 'rec full;wait 1500;rec off',
  'tap': f'rec full;hammer {LOGIN},50,1000;wait 600;rec off',
  # processor time and memory, nothing filmed
  'cpu': f'ready;wait {SETTLE};mark welcome;tap {LOGIN};lift;wait 1500;mark home;' + ''.join(f'tap {EYE};lift;wait 640;mark eye;' for _ in range(16)) + f'tap {TAB};lift;wait 1500;mark tab;'
         + ''.join(f'tap {CHIPS[i % 4]};lift;wait 640;mark chip;' for i in range(16)) + 'wait 500;mark before;' + ''.join('drag 200,650,300,117,0;lift;wait 4500;mark fling;' for _ in range(4)) + 'wait 5000;mark rest;tap 40,816;lift;wait 2000;mark back',
  # the list, filmed as a strip: plain flings, the hardest ones, and slow drags
  'scroll': f'ready;wait {SETTLE};tap {LOGIN};wait 1000;tap {TAB};wait 1200;lift;' + ''.join('rec strip:60,60,240,540;ticks on;drag 200,650,300,117,0;wait 4200;ticks off;rec off;' for _ in range(3))
            + 'rec strip:60,60,240,540;ticks on;' + ''.join('drag 200,700,250,42,0;wait 260;' for _ in range(8)) + 'wait 4500;ticks off;rec off;'
            + ''.join('rec strip:60,60,240,540;ticks on;drag 200,650,250,1500,400;wait 700;ticks off;rec off;' for _ in range(3)) + 'lift',
  # sixteen pages of rows arrive with nobody touching the list, and once more while it is flung (the loading builds of the apps)
  'load': f'serve;ready;wait {SETTLE};tap {LOGIN};wait 1200;tap {TAB};lift;wait 9000',
  'loadfling': f'serve;ready;wait {SETTLE};tap {LOGIN};wait 1200;tap {TAB};wait 1300;lift;rec strip:60,60,240,540;ticks on;' + 'drag 200,650,300,57,0;wait 430;' * 9 + 'wait 2500;ticks off;rec off;lift',
}


# ── the phone ────────────────────────────────────────────────────────────────
def devicectl(*a, wait=100): return subprocess.run(['xcrun', 'devicectl', 'device', *a], capture_output=True, text=True, timeout=wait)


def add_probe(app, dylib):
    """The app's program loads the library: one load command more, in the room the linker left."""
    info = plistlib.load(open(f'{app}/Info.plist', 'rb')); os.makedirs(f'{app}/Frameworks', exist_ok=True); shutil.copy(dylib, f'{app}/Frameworks/SaldoaProbe.dylib')
    exe = f"{app}/{info['CFBundleExecutable']}"; b = bytearray(open(exe, 'rb').read()); name = b'@executable_path/Frameworks/SaldoaProbe.dylib'
    magic, _, _, _, ncmds, size, _, _ = struct.unpack_from('<8I', b, 0); assert magic == 0xfeedfacf, f'{exe} is not a plain arm64 program'
    p, first = 32, len(b)
    for _ in range(ncmds):
        c, n = struct.unpack_from('<2I', b, p)
        if c == 0x19:  # LC_SEGMENT_64
            for k in range(struct.unpack_from('<I', b, p + 64)[0]):
                off = struct.unpack_from('<I', b, p + 72 + 80 * k + 48)[0]
                if off: first = min(first, off)
        p += n
    cmd = struct.pack('<6I', 0xC, 0, 24, 2, 0x10000, 0x10000) + name + b'\0'; cmd += b'\0' * (-len(cmd) % 8); cmd = cmd[:4] + struct.pack('<I', len(cmd)) + cmd[8:]
    assert p + len(cmd) <= first, f'no room in {exe}: {first - p} bytes'
    b[p:p + len(cmd)] = cmd; struct.pack_into('<2I', b, 16, ncmds + 1, size + len(cmd)); open(exe, 'wb').write(b)
    info.setdefault('NSAppTransportSecurity', {})['NSAllowsLocalNetworking'] = True; plistlib.dump(info, open(f'{app}/Info.plist', 'wb'))  # the loading test's pages come from this phone
    if 'CADisableMinimumFrameDurationOnPhone' not in info: print('note: this app does not ask for 120 Hz:', app)
    return info['CFBundleIdentifier']


def prepare(apps, device):
    tmp = tempfile.mkdtemp(); dylib = f'{tmp}/SaldoaProbe.dylib'
    subprocess.run(['xcrun', '-sdk', 'iphoneos', 'clang', '-dynamiclib', '-arch', 'arm64', '-mios-version-min=16.0', '-fobjc-arc', '-O2', '-Wno-objc-method-access', '-Wno-deprecated-declarations',
                    f'{HERE}/probe.m', '-o', dylib, '-install_name', '@executable_path/Frameworks/SaldoaProbe.dylib', *sum((['-framework', f] for f in ('UIKit', 'QuartzCore', 'IOSurface', 'Foundation', 'CoreGraphics')), [])], check=True)
    for i, src in enumerate(apps):
        app = f'{tmp}/{i}/{os.path.basename(src.rstrip("/"))}'; shutil.copytree(src, app, symlinks=True)
        about = subprocess.run(['codesign', '-dvv', src], capture_output=True, text=True).stderr
        who = next((l.split('=', 1)[1] for l in about.splitlines() if l.startswith('Authority=')), None); assert who, f'{src} is not signed: build it with your team first'
        rights = f'{tmp}/{i}/rights.plist'; open(rights, 'wb').write(subprocess.run(['codesign', '-d', '--entitlements', '-', '--xml', src], capture_output=True, check=True).stdout)
        bundle = add_probe(app, dylib)
        for f in sorted(os.listdir(f'{app}/Frameworks')): subprocess.run(['codesign', '-f', '-s', who, '--timestamp=none', f'{app}/Frameworks/{f}'], check=True, capture_output=True)
        subprocess.run(['codesign', '-f', '-s', who, '--timestamp=none', '--entitlements', rights, app], check=True, capture_output=True)
        r = devicectl('install', 'app', '--device', device, app, wait=300); print(bundle, 'installed' if r.returncode == 0 else 'NOT installed: ' + r.stderr.strip()[-300:])


def play(bundle, label, steps, device, to):
    """Launches the app with the steps in its environment and fetches what the probe wrote."""
    env = json.dumps({'PROBE': f'{label};{steps};quit'})
    try: r = devicectl('process', 'launch', '--console', '--terminate-existing', '--environment-variables', env, '--device', device, bundle, wait=120)
    except subprocess.TimeoutExpired: return False
    if f'PROBE wrote {label}' not in r.stdout + r.stderr: return False
    return devicectl('copy', 'from', '--device', device, '--domain-type', 'appDataContainer', '--domain-identifier', bundle, '--source', f'Documents/probe-{label}.bin', '--destination', to).returncode == 0


# ── what a recording says ────────────────────────────────────────────────────
def read(path):
    b = open(path, 'rb').read(); a, z, n = struct.unpack_from('<3I', b); h = json.loads(b[12:12 + a]); raw = b''
    if n:
        with tempfile.TemporaryDirectory() as t:
            open(t + '/z', 'wb').write(b[12 + a:12 + a + z]); subprocess.run(['compression_tool', '-decode', '-a', 'lzfse', '-i', t + '/z', '-o', t + '/o'], check=True); raw = open(t + '/o', 'rb').read()
    assert len(raw) == n, (len(raw), n)
    for r in h['recs']:
        s = r['w'] * r['h']; r['img'] = np.stack([np.frombuffer(raw, np.uint8, s, f[3]).reshape(r['h'], r['w']) for f in r['frames']]) if r['frames'] else np.zeros((0, r['h'], r['w']), np.uint8)
        r['t'] = np.array([f[0] for f in r['frames']]) - h['began']; r['drawn'] = np.array([f[1] for f in r['frames']]) - h['began']; r['before'] = np.array([f[2] for f in r['frames']]) - h['began']
        r['looks'] = np.array(r['looks']) - h['began']
    for e in h['events']: e[0] -= h['began']
    for m in h['marks']: m['t'] -= h['began']
    return h

def med(x): x = [v for v in x if v is not None and v == v]; return st.median(x) if x else None
def mid(r, i): return r['t'][i] if i == 0 or r['before'][i] < 0 else (r['t'][i] + r['before'][i]) / 2  # drawn between the last look without it and the first with it

def start(h):
    """First frame, content and complete Welcome. "screen" is the first frame after which three tenths of what the screen draws are as they stay: the header
    and the picture, which do not fade in, are almost half of it. "content" is the benchmark's rule for its Android films, half of what the screen draws at a
    tenth of its color. The header and the picture are just under that half, so it times the buttons, which start to fade in 200 ms later."""
    r = h['recs'][0]; f = r['img'].astype(np.float32); t = r['t']; up = next((e[0] for e in h['events']), 1e9); k = [i for i in range(len(t)) if t[i] < up]; f = f[k]; ref = f[-1]
    m = np.ones(ref.shape, bool); m[:15] = False; m[-9:] = False; bg = float(np.bincount(ref[m].astype(int).ravel()).argmax()); ink = m & (abs(ref - bg) > 30)
    nonbg = (abs(f - bg)[:, m] > 30).mean(1); opac = np.median(np.clip((f[:, ink] - bg) / (ref[ink] - bg), 0, 1.2), axis=1); near = (abs(f - ref)[:, ink] <= 30).mean(1)
    shows = (nonbg <= nonbg[-1] + .05) & (opac >= .1); first = int(np.argmax(shows)); off = np.where(~shows)[0]; stays = int(off[-1]) + 1 if len(off) else 0; bad = np.where(near < .98)[0]
    there = (nonbg <= nonbg[-1] + .05) & (near >= .3); off = np.where(~there)[0]; screen = int(off[-1]) + 1 if len(off) else 0
    return {'first_frame': mid(r, 0), 'screen': mid(r, min(screen, len(t) - 1)), 'content_first': mid(r, first), 'content': mid(r, stays), 'complete': mid(r, int(bad[-1]) + 1 if len(bad) else 0)}

def taps(h):
    """For each touch: from the finger's lift to the first frame that differs, and to the first that is as it stays."""
    r = h['recs'][0]; f = r['img'].astype(np.int16); ups = [e for e in h['events'] if e[1] == 2]; downs = [e for e in h['events'] if e[1] == 0]; out = []
    for i, u in enumerate(ups):
        end = downs[i + 1][0] if i + 1 < len(downs) else r['looks'][-1]; k = [j for j in range(len(f)) if u[0] < r['t'][j] < end]; b = [j for j in range(len(f)) if r['t'][j] <= u[0]]
        if not k: out.append(None); continue
        last = f[k[-1]]; m = np.ones(last.shape, bool); m[:14] = False
        was = f[b[-1]]; first = next((j for j in k if (abs(f[j] - was)[m] > 12).sum() > 3), None); done = [j for j in k if (abs(f[j] - last)[m] > 30).sum() > 0.004 * m.sum()]
        n = next((j for j in k if not done or j > done[-1]), k[-1])
        out.append({'x': u[2], 'y': u[3], 'first': mid(r, first) - u[0] if first else None, 'whole': mid(r, n) - u[0], 'frames': len(k)})
    return out

def shift(a, b, about, reach):
    """How far b's content lies above a's, in points, to a fraction of one: the shift with the least difference between the two grey profiles."""
    H_ = len(a); err = {}
    for d in range(max(-H_ + 160, int(about) - reach), min(H_ - 160, int(about) + reach) + 1):
        x, y = (a[d:], b[:H_ - d]) if d >= 0 else (a[:d], b[-d:]); err[d] = float(abs(x - y).mean())
    d = min(err, key=lambda k: err[k] + .004 * abs(k - about)); e = err[d]
    if d - 1 in err and d + 1 in err:  # between two points: the lowest of the lines through its neighbours
        l, r = err[d - 1] - e, err[d + 1] - e
        if l > 0 and r > 0: return d + .5 * (l - r) / max(l, r), e
    return float(d), e

def moves(r):
    """Where the list is at each kept look, in points from its first place. Each look is laid over a reference, changed as the list goes, so rounding does not add up."""
    p = r['img'][:, :, 0].astype(np.float32); pos = [0.0]; ref, at, v = p[0], 0.0, 0.0
    for b in p[1:]:
        d, e = shift(ref, b, pos[-1] - at + v, 70 if abs(v) < 40 else 110); now = at + d; v = .5 * v + .5 * (now - pos[-1]); pos.append(now)
        if abs(d) > 150: ref, at = b, now
    return np.array(pos)

def late(g):
    """The refreshes without a new picture, from the times between one picture and the next. The probe looks every four milliseconds, so it can catch one
    picture as it comes and see the next at the usual moment: less than half a refresh, then a long gap. The two together are two refreshes, none missed."""
    whole = lambda x: round(x / 8.333); return int(sum(max(0, whole(g[i - 1] + x) - 2 if i and whole(g[i - 1]) == 0 else whole(x) - 1) for i, x in enumerate(g)))

def glide(t, pos, tk, up, end):
    """Late frames from the finger's lift to its next touch or the list's rest. They count while the list still moves by two points or more a refresh
    (its slow end moves by less than a pixel a refresh, in every app): the refreshes of the display that came without a new picture."""
    q = np.diff(np.interp(np.arange(up, end, 8.333), t, pos)); until = up + 8.333 * (int(np.where(q >= 2)[0][-1]) + 1) if (q >= 2).any() else up
    k = [x for x in tk if up <= x[0] <= until]; g = np.diff([x for x in t if up <= x <= until])
    return {'refreshes': k[-1][1] - k[0][1] if k else 0, 'shown': k[-1][2] - k[0][2] if k else 0, 'fast_ms': float(until - up), 'gaps': late(g), 'longest': float(g.max()) if len(g) else 0}

def bare(r, end):
    """The share of the list with no row, weighed by time, and the most of it."""
    b = (r['img'][:, :, 1] > 127).mean(1); d = np.diff(np.append(r['t'], end)); return {'blank': float((b * d).sum() / max(1, d.sum())), 'blank_worst': float(b.max()) if len(b) else 0}

def scroll(h):
    out = {'plain': [], 'hard': [], 'drag': []}; ups = [e for e in h['events'] if e[1] == 2]
    for n, r in enumerate(h['recs']):
        kind = 'plain' if n < 3 else 'hard' if n == 3 else 'drag'; t0, t1 = r['looks'][0], r['looks'][-1]; tk = [[x[0] - h['began'], *x[1:]] for x in h['ticks'] if t0 <= x[0] - h['began'] <= t1]; d = {**bare(r, t1), 'thermal': h['thermal']}
        evs = [e for e in h['events'] if t0 <= e[0] <= t1]
        if kind != 'hard':
            pos = moves(r); mv = np.diff(pos, prepend=0.0); t = r['t']; d['moved'] = float(pos[-1])
        if kind == 'plain':
            up = next(e[0] for e in evs if e[1] == 2); w = np.where(abs(mv) > .2)[0]; a, b = t[w[0]], t[w[-1]]; d['lasts'] = float(b - up); d['frames'] = int(len(w))
            d.update(glide(t, pos, tk, up, b))
        if kind == 'drag':
            e = np.array([[x[0], x[3]] for x in evs if x[1] != 2]); fy = np.interp(t, e[:, 0], e[:, 1]); travelled = fy[0] - fy; v = (e[0, 1] - e[-1, 1]) / 1500
            mid_ = [i for i in range(len(t)) if 0.35 * 1500 < t[i] - e[0, 0] < 0.95 * 1500]; d['lag'] = float(np.median([(travelled[i] - pos[i]) / v for i in mid_])) if mid_ else None; d['end_gap'] = float(travelled[-1] - pos[-1])
        out[kind].append(d)
    return out

def cpu(h):
    m = h['marks']; out = {}
    for a, b in zip(m[:-1], m[1:]):
        out.setdefault(b['name'], []).append({'cpu': (b['cpu'] - a['cpu']) - (b['own'] - a['own']), 'mj': (b['raw'][40] - a['raw'][40]) / 1e6, 'minstr': (b['raw'][29] - a['raw'][29]) / 1e6, 'mb': b['footprint'] / 1e6, 'peak': b['peak'] / 1e6, 'frames': b['dirty'] - a['dirty'], 'ms': b['t'] - a['t']})
    return out

def pages(h):
    """The processor time of one page, from the third page on, when the screen is set up and only pages arrive."""
    m = {x['name']: x for x in h['marks']}; n = sum(f'page {p}' in m for p in range(16)); used = lambda x: x['cpu'] - x['own']
    return {'pages': n, 'cpu_ms_per_page': (used(m['pages done']) - used(m['page 2'])) / 14 if n == 16 and 'pages done' in m else None, 'ms_between_pages': (m['page 15']['t'] - m['page 2']['t']) / 13 if n == 16 else None}

def flung(h):
    """Late frames and empty rows while the pages arrive, over nine flings one after the other. Between a finger's lift and its next touch the list is
    always fast, so every refresh of the display there should bring a new picture."""
    r = h['recs'][0]; t = r['t']; ev = [e for e in h['events'] if r['looks'][0] <= e[0]]; done = next((x['t'] for x in h['marks'] if x['name'] == 'pages done'), 1e12)
    downs = [e[0] for e in ev if e[1] == 0]; g = [(u, next((d for d in downs if d > u), u + 430)) for u in (e[0] for e in ev if e[1] == 2) if u < done]
    gaps = [np.diff([y for y in t if u <= y <= d]) for u, d in g]; k = [[x for x in h['ticks'] if u <= x[0] - h['began'] <= d] for u, d in g]
    return {'late': sum(map(late, gaps)), 'refreshes': sum(x[-1][1] - x[0][1] for x in k if x), 'longest': float(max((x for y in gaps for x in y), default=0)), 'flings': len(g), **bare(r, r['looks'][-1])}

def working(h):
    """From the process's start to the first frame that shows Home, with Log in tapped every 50 ms all along."""
    r = h['recs'][0]; f = r['img'].astype(np.int16); last = f[-1]; m = np.ones(last.shape, bool); m[:14] = False
    bad = [j for j in range(len(f)) if (abs(f[j] - last)[m] > 30).sum() > .01 * m.sum()]; j = bad[-1] + 1 if bad else 0; return mid(r, j) if j < len(f) else None


def run(name, bundle, part, n, device, raw):
    label = f'{name}-{part}{n}'
    if os.path.exists(f'{raw}/{label}.bin'): label += 'b'  # the second of its kind in the round
    f = f'{raw}/{label}.bin'
    for _ in range(4):  # after a quiet spell the first call to a phone on Wi-Fi can fail
        if play(bundle, label, PLANS[part], device, f): break
        print('again:', label, file=sys.stderr); time.sleep(3)
    else: print('left out:', label, file=sys.stderr); return None
    h = read(f); row = {'app': name, 'part': part, 'round': n, 'thermal': h['thermal'], 'lowpower': h['lowpower']}
    if part == 'film': row['taps'] = taps(h)
    if part == 'cpu': row['cpu'] = cpu(h)
    if part == 'scroll': row['scroll'] = scroll(h)
    if part.startswith('load'): row.update(pages(h))
    if part == 'loadfling': row['flung'] = flung(h)
    return row


if __name__ == '__main__':
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); s = a.add_subparsers(dest='what', required=True)
    p = s.add_parser('prepare'); p.add_argument('--device', required=True); p.add_argument('apps', nargs='+')
    r = s.add_parser('run'); r.add_argument('--device', required=True); r.add_argument('--out', required=True); r.add_argument('apps'); r.add_argument('--rounds', type=int, default=3); r.add_argument('--parts', default='film,film,cpu,scroll')
    a = a.parse_args()
    if a.what == 'prepare': prepare(a.apps, a.device); sys.exit()
    apps = [x.split('=') if '=' in x else (x, f'in.saldoa.bench.{x}') for x in a.apps.split(',')]; raw = os.path.splitext(a.out)[0] + '_raw'; os.makedirs(raw, exist_ok=True)
    have = 1 + max([json.loads(l)['round'] for l in open(a.out)], default=-1) if os.path.exists(a.out) else 0
    for name, bundle in apps: play(bundle, 'warm', f'ready;wait 2000;tap {LOGIN};wait 1200;tap {TAB};wait 3000', a.device, f'{raw}/warm.bin')  # once, not counted
    for n in range(have, have + a.rounds):
        for part in a.parts.split(','):
            for name, bundle in apps[n % len(apps):] + apps[:n % len(apps)]:
                row = run(name, bundle, part, n, a.device, raw)
                if row: open(a.out, 'a').write(json.dumps(row) + '\n'); print(name, part, n, flush=True)
