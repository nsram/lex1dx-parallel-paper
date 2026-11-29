#!/usr/bin/env python3
"""out/summary.md for the final pack: step wall times, cell counts per step, failures. Numbers are taken from the raw logs later."""
import csv, re, sys, glob, os
out = sys.argv[1] if len(sys.argv) > 1 else 'out'
L = ['# Replication pack: run summary', '']
tl = {}
if os.path.exists(f'{out}/timeline.txt'):
    for line in open(f'{out}/timeline.txt'):
        m = re.match(r'(\w+?)_(start|end|FAILED) .*epoch=(\d+)', line)
        if m: tl.setdefault(m.group(1), {})[m.group(2)] = int(m.group(3))
L += ['## Steps', '', '| step | seconds | result |', '|---|---:|---|']
for k, v in tl.items():
    if k == 'all': continue
    sec = (v.get('end') or v.get('FAILED') or 0) - v.get('start', 0)
    L.append(f"| {k} | {sec} | {'FAILED' if 'FAILED' in v else ('ok' if 'end' in v else 'incomplete')} |")
a = tl.get('all', {})
if 'start' in a and 'end' in a: L += ['', f"Total wall time: {a['end'] - a['start']} s ({(a['end'] - a['start']) / 60:.1f} min)."]
L += ['', '## Cell counts (status=ok / all rows)', '']
def n_log(pattern):
    ok = bad = 0
    for f in glob.glob(f'{out}/{pattern}'):
        for line in open(f):
            if 'status=ok' in line: ok += 1
            elif 'status=' in line: bad += 1
    return ok, bad
for name, pat in [('real inputs', 'real/cells.log'), ('controls: e2e controls', 'controls/e2e.log'),
                  ('controls: wilber', 'controls/wilber.log'), ('controls: fit', 'controls/fit.log'), ('bwtax: stream', 'bwtax/stream/cells.log'),
                  ('bwtax: phases', 'bwtax/phases/cells.log'), ('bwtax: tax', 'bwtax/tax/cells.log'),
                  ('collapse split', 'collapse/cells.log'), ('spread: head', 'spread/head/cells.log'), ('spread: coll', 'spread/coll/cells.log'),
                  ('spread: ctrl', 'spread/ctrl/cells.log'), ('spread: guard', 'spread/guard/cells.log'), ('spread: wilber', 'spread/wilber/cells.log')]:
    ok, bad = n_log(pat); L.append(f'- {name}: {ok} ok, {bad} not ok')
for name, p in [('identity (cells vs the Linux reference)', f'{out}/identity_shipped/identity.csv'), ('scaling (sweep + bigthr)', f'{out}/scaling/runs.csv'), ('e2e', f'{out}/e2e/runs.csv')]:
    if os.path.exists(p):
        rows = list(csv.DictReader(open(p)))
        st = {}
        for r in rows: st[r.get('status') or r.get(list(r)[-1])] = st.get(r.get('status') or r.get(list(r)[-1]), 0) + 1
        L.append(f'- {name}: {len(rows)} rows, status counts {st}')
if os.path.exists(f'{out}/stress/exits.txt'):
    L += ['', '## Stress and proof steps', '', '```', open(f'{out}/stress/exits.txt').read().strip(), '```']
if os.path.exists(f'{out}/fma/summary.txt'):
    L += ['', '## FMA check', '', '```', open(f'{out}/fma/summary.txt').read().strip(), '```']
if os.path.exists(f'{out}/timer/timer.log'):
    L += ['', '## Timer', '', '```', open(f'{out}/timer/timer.log').read().strip(), '```']
if os.path.exists(f'{out}/synth_local.sha256'):
    pins = {l.split()[0]: l.split()[1] for l in open('data/box_pins.txt') if len(l.split()) >= 2} if os.path.exists('data/box_pins.txt') else {}
    L += ['', '## Synthetic inputs vs the Linux machine (box pins, 2^22 and 2^23 only)', '']
    for l in open(f'{out}/synth_local.sha256'):
        h, f = l.split(); k = f.replace('.f64', '')
        if k in pins: L.append(f"- {k}: {'match' if pins[k] == h else 'differs'}")
open(f'{out}/summary.md', 'w').write('\n'.join(L) + '\n')
print('\n'.join(L))
