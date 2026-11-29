#!/usr/bin/env python3
"""Model check of the C++ chunked merge + compaction (tuned_collapse_par.hpp, steps 3-4) against the
serial pass. Mirrors the C++: per-chunk flags/lead/cnt/trail, serial carry/flip/rank/write offsets,
then each chunk writes its survivors into ids2 starting at off[c], skipping marks with rank < cap.
Serial reference: walk i in order; drop i if eligible, i-1 was not dropped in this pass, and fewer
than cap drops so far. Exhaustive: all eligibility patterns of length 1..N, all cut sets with up to
C cuts, all caps 0..n+1 (so the cap falls inside every chunk position). Also checks the write-offset
invariant: chunk c writes exactly off[c+1]-off[c] entries, so the writes are disjoint and in order."""
import itertools, random, sys

def serial(e, cap):
    out, prev, k = [], False, 0
    for i, el in enumerate(e):
        drop = el and not prev and k < cap
        if drop: k += 1
        else: out.append(i)
        prev = drop
    return out

def chunked(e, cuts, cap):
    b = [0] + list(cuts) + [len(e)]
    nt = len(b) - 1
    flags = [0] * len(e); lead = []; cnt = []; trail = []; clen = []
    for t in range(nt):                        # step 3, per chunk
        lo, hi = b[t], b[t + 1]; run = c = 0; ld = hi - lo; done = False
        for i in range(lo, hi):
            if e[i]:
                mg = not (run & 1); flags[i] = mg; c += mg; run += 1
            else:
                flags[i] = 0
                if not done: ld = i - lo; done = True
                run = 0
        lead.append(ld); cnt.append(c); trail.append(run); clen.append(hi - lo)
    flip = [0] * nt; before = [0] * (nt + 1); off = [0] * (nt + 1)
    carry = rank = outpos = 0
    for t in range(nt):                        # serial over chunks
        allT = lead[t] == clen[t]
        flip[t] = 1 if carry & 1 else 0
        c = cnt[t] - ((lead[t] & 1) if flip[t] else 0)
        before[t] = rank
        removed = min(rank + c, cap) - min(rank, cap)
        off[t] = outpos; outpos += clen[t] - removed; rank += c
        carry = carry + clen[t] if allT else trail[t]
    before[nt] = rank; off[nt] = outpos
    ids2 = [None] * outpos
    for t in range(nt):                        # step 4, per chunk
        lo, hi = b[t], b[t + 1]; r = before[t]; w = off[t]; w0 = w
        for i in range(lo, hi):
            mg = flags[i]
            if flip[t] and i < lo + lead[t]: mg = not mg
            if mg:
                r += 1
                if r - 1 < cap: continue
            assert ids2[w] is None, 'overlapping write'
            ids2[w] = i; w += 1
        assert w - w0 == off[t + 1] - off[t], 'write-offset invariant'
    assert None not in ids2
    return ids2

N, C = int(sys.argv[1]) if len(sys.argv) > 1 else 12, 3
cases = 0; capin = 0
for n in range(1, N + 1):
    for bits in itertools.product((0, 1), repeat=n):
        e = list(bits)
        for nc in range(0, min(C, n - 1) + 1):
            for cuts in itertools.combinations(range(1, n), nc):
                for cap in range(0, n + 2):
                    assert chunked(e, cuts, cap) == serial(e, cap), (e, cuts, cap)
                    cases += 1
                    if len(serial(e, cap)) > len(serial(e, n + 1)): capin += 1   # the cap stops the pass early
rng = random.Random(2048); rnd = 0
for _ in range(20000):
    n = rng.randint(13, 300); e = [int(rng.random() < rng.choice((0.3, 0.6, 0.9))) for _ in range(n)]
    cuts = sorted(rng.sample(range(1, n), rng.randint(1, min(15, n - 1))))
    cap = rng.randint(0, n)
    assert chunked(e, cuts, cap) == serial(e, cap); rnd += 1
print(f'PASS exhaustive={cases} (patterns up to length {N}, up to {C} cuts, every cap 0..n+1; cap binding in {capin}) random={rnd}')
