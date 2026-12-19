#!/usr/bin/env python3
"""iphone_medians.py <rows.jsonl>...: the medians the benchmark's iPhone report computes (summarise in
tools/report2_iphone.py), as a Markdown table, without the report's frame pass. Run it from the benchmark's
checkout:

    python3 <this folder>/tool/iphone_medians.py results/ios2/raw/iphone.jsonl
"""
import os, sys

sys.path.insert(0, os.path.join(os.getcwd(), "tools"))
from report2 import NAMES  # noqa: E402
from report2_iphone import summarise  # noqa: E402

ROWS = [
    ("Cold start, ms", "launch_ms", "{:.0f}"),
    ("CPU per eye tap, ms", "eye_cpu", "{:.1f}"),
    ("CPU per filter chip tap, ms", "chip_cpu", "{:.1f}"),
    ("CPU per fling, ms", "fling_cpu", "{:.0f}"),
    ("Memory on Home, MB", "home_mb", "{:.1f}"),
    ("Memory after the flings, MB", "activity_mb", "{:.1f}"),
    ("Peak memory, MB", "peak_mb", "{:.1f}"),
    ("Rounds", "rounds", "{}"),
]

s = summarise(sys.argv[1:])
apps = [a for a in ("dartnative", "flutter", "nshrust", "reactnative") if a in s] + sorted(set(s) - {"dartnative", "flutter", "nshrust", "reactnative"})
print("| Test | " + " | ".join(NAMES.get(a, a) for a in apps) + " |")
print("| --- |" + " ---: |" * len(apps))
for title, key, fmt in ROWS:
    print(f"| {title} | " + " | ".join(fmt.format(s[a][key]) for a in apps) + " |")
