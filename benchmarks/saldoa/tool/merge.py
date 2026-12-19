#!/usr/bin/env python3
"""merge.py <out.jsonl> <run.jsonl>:<app,app> ...

One file of rows from several runs of the benchmark's harness: from each run,
the rows of the apps named after its colon. The contenders are measured once
and DartNative in runs of its own; the merged file is what the benchmark's
report script reads.

    python3 merge.py all.jsonl contenders.jsonl:flutter,nshrust,reactnative dartnative.jsonl:dartnative
"""
import json
import sys

out, runs = sys.argv[1], sys.argv[2:]
rows = []
for run in runs:
    path, apps = run.rsplit(':', 1)
    keep = set(apps.split(','))
    rows += [r for r in map(json.loads, open(path)) if r['app'] in keep]
with open(out, 'w') as f:
    for r in rows:
        f.write(json.dumps(r) + '\n')
print(f'{len(rows)} rows: ' + ', '.join(sorted({r["app"] for r in rows})))
