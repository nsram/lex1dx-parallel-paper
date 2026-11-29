#!/usr/bin/env python3
"""Check the chunked merge-pass rule used by tuned_collapse_par.hpp against the serial rule.

Serial rule (tuned_collapse.hpp): walk the active list in order; merge element i if cost[i] <= thr
and element i-1 was not merged; stop once `need` merges are done.
Chunked rule (tuned_collapse_par.hpp lines 11-16): each chunk marks offsets 0,2,4,... of its local
runs; the leading run of a chunk is flipped when the run entering the chunk has odd length; the cap
keeps the first `need` merges by global rank. This is a model of the rule, not the C++ code.
Prints the worked example of the paper and runs an exhaustive + random comparison."""
import itertools, random

def serial(flags, need):
    out, prev = [], False
    for i, f in enumerate(flags):
        m = f and not prev and len(out) < need
        if m: out.append(i)
        prev = m
    return out

def chunked(flags, need, cuts):
    n = len(flags); bounds = [0] + cuts + [n]
    marks = []
    carry = 0                                   # length of the run of True entering the chunk
    for c in range(len(bounds) - 1):
        lo, hi = bounds[c], bounds[c + 1]
        local = []
        run = 0
        for i in range(lo, hi):
            run = run + 1 if flags[i] else 0
            local.append(flags[i] and (run % 2 == 1))   # local offset 0,2,4 of the run
        # flip the leading run if the entering run had odd length
        if carry % 2 == 1:
            j = lo
            while j < hi and flags[j]:
                local[j - lo] = not local[j - lo]; j += 1
        marks += [i for i in range(lo, hi) if local[i - lo]]
        # update carry: run of True ending at hi-1, continuing from carry if chunk is all True
        r = 0
        for i in range(hi - 1, lo - 1, -1):
            if flags[i]: r += 1
            else: break
        carry = carry + r if r == hi - lo else r
    return marks[:need]                         # global merge-rank cap

# Worked example used in the paper: 8 elements, cut at 3, need large.
ex = [True, True, True, True, True, False, True, True]
print('example flags      ', ''.join('T' if f else 'F' for f in ex))
print('serial merges      ', serial(ex, 99))
print('chunked, cut at 3  ', chunked(ex, 99, [3]))
print('chunked, no flip   ', [0, 2] + [3, 6])  # what chunk 2 marks without the flip
assert serial(ex, 99) == chunked(ex, 99, [3]) == [0, 2, 4, 6]
assert serial(ex, 3) == chunked(ex, 3, [3]) == [0, 2, 4]

cases = 0
for n in range(1, 13):
    for flags in itertools.product([False, True], repeat=n):
        for ncut in range(0, min(3, n - 1) + 1):
            for cuts in itertools.combinations(range(1, n), ncut):
                for need in (0, 1, 2, n):
                    assert serial(list(flags), need) == chunked(list(flags), need, list(cuts)), (flags, cuts, need)
                    cases += 1
rng = random.Random(2048)
for _ in range(20000):
    n = rng.randint(1, 200); flags = [rng.random() < rng.random() for _ in range(n)]
    cuts = sorted(rng.sample(range(1, n), min(n - 1, rng.randint(0, 8)))) if n > 1 else []
    need = rng.randint(0, n)
    assert serial(flags, need) == chunked(flags, need, cuts); cases += 1
print(f'PASS: {cases} cases, chunked rule == serial rule')
