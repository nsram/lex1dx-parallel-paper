#!/usr/bin/env python3
"""Rebuild tab_threads_phase, tab_ree, tab_memory and fig_phase_breakdown, and the sweep, stress and proof numbers, from one replication run (an out/ folder).
The files are named by content, not by paper table number (in the 2 December 2026 draft: Tables 5, 9 and 10 and Figure 1).
usage: bash scripts/figs_tables.sh [OUT_FOLDER]   (sets PACK18_OUT, PACK18_LABEL, PAPER_OUT)
Writes numbers.csv (fresh), tables/tab_threads_phase.tex, tab_ree.tex, tab_memory.tex, figs/fig_phase_breakdown.pdf.
Real inputs (audio, GPT-2) are used when the run has them; otherwise the second panel of the thread-sweep table and of Figure 1 is lognormal 2^23."""
import os, re, sys, csv
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, pandas as pd
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from lexdata import load, HASH
PO = os.environ['PACK18_OUT']; V = PO   # the run's out/ folder
RUN = os.environ.get('PACK18_LABEL', 'results/mac_run_20261202/final').rstrip('/')
OUT = os.environ['PAPER_OUT']                                  # writes OUT/numbers.csv, OUT/tables/, OUT/figs/
os.makedirs(OUT + '/tables', exist_ok=True); os.makedirs(OUT + '/figs', exist_ok=True)
SRC = f'{RUN}/scaling/runs.csv'
BLUE, ORANGE, GREEN = '#1f5fa8', '#d9542b', '#2e8b57'
plt.rcParams.update({'font.size': 9, 'axes.labelsize': 9, 'axes.titlesize': 9, 'xtick.labelsize': 8, 'ytick.labelsize': 8,
                     'axes.spines.top': False, 'axes.spines.right': False, 'pdf.fonttype': 42})
NUM = []
def reg(key, val, fmt, src):
    NUM.append((key, float(val), fmt.format(val) if fmt else str(val), src))
D = load(V + '/scaling/')
D['k'] = D['k'].astype(int)
LABEL = {'audio': 'Audio', 'h17_c_attn': 'GPT-2 h17', 'h35_c_proj': 'GPT-2 h35'}
def lab(ds):
    if ds in LABEL: return LABEL[ds]
    fam, n = ds.split('_n'); return f"{fam.capitalize()} $2^{{{int(np.log2(int(n)))}}}$"
def mvals(n): return f'{n/1e6:.1f}M values'
def get1(ds, m, thr, k=256):
    x = D[(D.dataset == ds) & (D.method == m) & (D.threads == thr) & (D.k == k)]
    assert len(x) == 1, (ds, m, thr, k, len(x)); return x.iloc[0]
def ms(x, d=1): return f'{1000*x:.{d}f}'
SORT = D[D.method == 'sort'].set_index('dataset').sort_s
WIL = D[D.method == 'wilber'].set_index(['dataset', 'k'])
NS = D[D.method == 'sort'].set_index('dataset').n
THR = D[(D.threads == '8') & D.method.isin(['tuned', 'sig5'])].dataset.unique().tolist()
ORDER = ['uniform_n4194304', 'uniform_n8388608', 'normal_n4194304', 'normal_n8388608', 'lognormal_n4194304', 'lognormal_n8388608', 'audio', 'h17_c_attn', 'h35_c_proj']
BIG = [d for d in ORDER if d in THR]                       # inputs with a thread sweep (N >= 4M)
SECOND = 'audio' if 'audio' in BIG else 'lognormal_n8388608'
reg('macInputs', D.dataset.nunique(), '{}', SRC + ': inputs in the serial sweep')
reg('macBigInputs', len(BIG), '{}', SRC + ': inputs with the thread sweep (N >= 4M)')
reg('macRealInputs', sum(d in LABEL for d in D.dataset.unique()), '{}', SRC + ': real inputs present in the run')

# ---- identity across thread counts in the sweep (all fields of the hash set + counters)
F = HASH + ['Dprime', 'refine_moves', 'k_eff']
d = D[D.method.isin(['tuned', 'sig5'])]
ref = d[d.threads == '1'].set_index(['dataset', 'method', 'k'])[F]
oth = d[d.threads != '1']
bad = sum(any(str(r[f]) != str(ref.loc[(r.dataset, r.method, r.k), f]) for f in F) for _, r in oth.iterrows())
reg('idSweepCells', len(oth), '{:,}', SRC + ': Tuned and Sig5 rows at threads 2, 4, 8, max compared with threads=1 (hashes, D\', moves, k_eff)')
reg('idSweepBad', bad, '{}', 'same')

# ---- stress and proof models (Mac, this run)
def stresscount(f):
    t = open(f).read(); m = re.findall(r'(?:^|\n)cases=(\d+) mismatches=(\d+)', t)
    if m: return int(m[-1][0]), int(m[-1][1])
    m = re.search(r'refine stress: (\d+) cases, (\d+) mismatches', t); return int(m.group(1)), int(m.group(2))
st = {k: stresscount(f'{PO}/stress/stress_{k}.log') for k in ['sig5', 'cluster', 'collapse', 'refine']}
for k, nm in [('sig5', 'Sig'), ('cluster', 'Cluster'), ('collapse', 'Collapse'), ('refine', 'Refine')]:
    reg(f'stress{nm}Cases', st[k][0], '{:,}', f'{RUN}/stress/stress_{k}.log (Mac)'); reg(f'stress{nm}Bad', st[k][1], '{}', 'same')
reg('stressTotalCases', sum(v[0] for v in st.values()), '{:,}', 'sum of the four Mac stress logs'); reg('stressTotalBad', sum(v[1] for v in st.values()), '{}', 'same')
s5 = open(f'{PO}/stress/stress_sig5.log').read()
g = lambda p: int(re.search(p, s5).group(1))
reg('stressParCalls', g(r'group_par_calls_total = (\d+)'), '{:,}', f'{RUN}/stress/stress_sig5.log group_par_calls_total')
reg('stressSplitMoved', g(r'group_split_points_moved_off_even_split = (\d+)'), '{:,}', 'same, group_split_points_moved_off_even_split')
reg('stressAllFb', g(r'group_par_fallbacks_total = (\d+)'), '{:,}', 'same, group_par_fallbacks_total')
ex = {l.split()[0]: int(re.search(r'wall=(\d+)s', l).group(1)) for l in open(f'{PO}/stress/exits.txt') if 'wall=' in l}
reg('stressSigSeconds', ex['stress_sig5'], '{}', f'{RUN}/stress/exits.txt stress_sig5 wall')
reg('proofFlipCases', int(re.search(r'PASS: (\d+) cases', open(f'{PO}/stress/check_flip.log').read()).group(1)), '{:,}', f'{RUN}/stress/check_flip.log')
cc = open(f'{PO}/stress/check_compact.log').read()
reg('proofCompactCases', int(re.search(r'exhaustive=(\d+)', cc).group(1)), '{:,}', f'{RUN}/stress/check_compact.log')
reg('compactCases', int(re.search(r'exhaustive=(\d+)', cc).group(1)), '{:,}', 'same'); reg('compactBinding', int(re.search(r'cap binding in (\d+)', cc).group(1)), '{:,}', 'same')
reg('compactRandom', int(re.search(r'random=(\d+)', cc).group(1)), '{:,}', 'same')
reg('flipCases', int(re.search(r'PASS: (\d+) cases', open(f'{PO}/stress/check_flip.log').read()).group(1)), '{:,}', f'{RUN}/stress/check_flip.log')
pi = open(f'{PO}/stress/test_prof_isolation.log').read()
reg('profCalls', int(re.search(r'calls=(\d+)', pi).group(1)), '{}', f'{RUN}/stress/test_prof_isolation.log (Mac)')

# ---- Table 5: thread-phase table (uniform 2^23 and SECOND), k=256
def phase_row(r, thr_label, method_label, ref_post):
    vals = [r.prelude_s + r.sort_phase_s, r.atoms_s, r.collapse_s, r.dp_s, r.refine_s, r.summarize_s]
    return f"{method_label} & {thr_label} & " + ' & '.join(ms(v) for v in vals) + f" & {ms(r.post_s)} & {ref_post/r.post_s:.2f} \\\\"
rows = [r'\begin{tabular}{@{}llrrrrrrrr@{}}', r'\toprule', r'Method & Threads & Prelude & Atoms & Collapse & DP & Refine & Summ. & Total & Speedup \\', r'\midrule']
for bi, ds in enumerate(['uniform_n8388608', SECOND]):
    rows.append(r'\multicolumn{10}{@{}l}{\emph{' + lab(ds) + ', ' + mvals(NS[ds]) + r', $k=256$; times in ms}} \\')
    for m in ('tuned', 'sig5'):
        ref1 = get1(ds, m, '1').post_s
        for thr in ['1', '2', '4', '8', 'max']:
            rows.append(phase_row(get1(ds, m, thr), '16' if thr == 'max' else thr, 'Full' if m == 'tuned' else 'Sig5', ref1))
    if bi == 0: rows.append(r'\midrule')
rows += [r'\bottomrule', r'\end{tabular}']
open(f'{OUT}/tables/tab_threads_phase.tex', 'w').write('\n'.join(rows) + '\n')
u1t, u8t, u16t = get1('uniform_n8388608', 'tuned', '1'), get1('uniform_n8388608', 'tuned', '8'), get1('uniform_n8388608', 'tuned', 'max')
u1s, u8s = get1('uniform_n8388608', 'sig5', '1'), get1('uniform_n8388608', 'sig5', '8')
s1, s8 = get1(SECOND, 'sig5', '1'), get1(SECOND, 'sig5', '8'); s8t, s16t = get1(SECOND, 'tuned', '8'), get1(SECOND, 'tuned', 'max')
S4 = SRC + ' (Table 5 cell, median of 3)'
reg('uniSigAtomsEightMs', 1000*u8s.atoms_s, '{:.1f}', S4 + ' Sig5 8 threads atoms_s'); reg('uniSigAtomsOneMs', 1000*u1s.atoms_s, '{:.1f}', S4)
reg('uniSigAtomsPct', 100*u8s.atoms_s/u8s.post_s, '{:.0f}', S4 + ' Sig5 8 threads atoms/post'); reg('uniSigAtomsSpeed', u1s.atoms_s/u8s.atoms_s, '{:.1f}', S4)
reg('uniTunedAtomsOneMs', 1000*u1t.atoms_s, '{:.1f}', S4); reg('uniTunedAtomsEightMs', 1000*u8t.atoms_s, '{:.1f}', S4); reg('uniTunedAtomsSpeed', u1t.atoms_s/u8t.atoms_s, '{:.1f}', S4)
reg('uniDpMs', 1000*u8s.dp_s, '{:.0f}', S4 + ' Sig5 8 threads dp_s'); reg('uniSummEightMs', 1000*u8s.summarize_s, '{:.1f}', S4)
reg('uniSigPostSerialMs', 1000*u1s.post_s, '{:.1f}', S4); reg('uniSigPostEightMs', 1000*u8s.post_s, '{:.1f}', S4)
reg('uniSigSpeedEight', u1s.post_s/u8s.post_s, '{:.2f}', S4 + ' Sig5 1/8 threads')
reg('uniTunedPostSerialMs', 1000*u1t.post_s, '{:.1f}', S4); reg('uniTunedPostEightMs', 1000*u8t.post_s, '{:.1f}', S4)
reg('uniTunedSpeedEight', u1t.post_s/u8t.post_s, '{:.2f}', S4 + ' Tuned 1/8 threads')
reg('secSigPostSerialMs', 1000*s1.post_s, '{:.1f}', S4 + f' {SECOND}'); reg('secSigPostEightMs', 1000*s8.post_s, '{:.1f}', 'same')
reg('secSigSpeedEight', s1.post_s/s8.post_s, '{:.2f}', 'same')
reg('collUniT8Ms', 1000*u8t.collapse_s, '{:.1f}', S4 + ' Tuned Collapse'); reg('collUniT16Ms', 1000*u16t.collapse_s, '{:.1f}', 'same')
reg('collSecT8Ms', 1000*s8t.collapse_s, '{:.1f}', S4 + f' Tuned Collapse, {SECOND}'); reg('collSecT16Ms', 1000*s16t.collapse_s, '{:.1f}', 'same')
reg('uniSortMs', 1000*SORT['uniform_n8388608'], '{:.0f}', SRC + ' sort row')
reg('uniWilberS', WIL.post_s[('uniform_n8388608', 256)], '{:.1f}', SRC + ' Wilber uniform 2^23 k=256 post_s (median of 3)')
vals = [float(x) for l in rows if re.match(r'^(Full|Sig5) &', l) for x in l.split('&')[2:8]]
reg('shortestPhaseMs', min(vals), '{:.1f}', 'tables/tab_threads_phase.tex (min over phase columns)')
# thread-sweep speedups over the large inputs
for nm, m in [('Tuned', 'tuned'), ('Sig', 'sig5')]:
    for thr in ('2', '4', '8', 'max'):
        sp = [get1(ds, m, '1').post_s / get1(ds, m, thr).post_s for ds in BIG]
        reg(f'thr{nm}{thr.capitalize()}Min', min(sp), '{:.2f}', f'{SRC}: post_s(1)/post_s(thr), {len(BIG)} large inputs, k=256'); reg(f'thr{nm}{thr.capitalize()}Max', max(sp), '{:.2f}', 'same')
    w = [WIL.post_s[(ds, 256)] / get1(ds, m, '8').post_s for ds in BIG]
    reg(f'thr{nm}WilberMin', min(w), '{:.0f}', f'{SRC}: Wilber post_s / 8-thread post_s, {len(BIG)} large inputs, k=256'); reg(f'thr{nm}WilberMax', max(w), '{:.0f}', 'same')
    for grp, dss in (('Syn', [d for d in BIG if d not in LABEL]), ('Real', [d for d in BIG if d in LABEL])):
        if not dss: continue
        sp = [get1(ds, m, '1').post_s / get1(ds, m, '8').post_s for ds in dss]
        reg(f'thr{nm}8{grp}Min', min(sp), '{:.2f}', f'{SRC}: post_s(1)/post_s(8), {grp} large inputs {dss}, k=256, median of 3'); reg(f'thr{nm}8{grp}Max', max(sp), '{:.2f}', 'same')
        w = [WIL.post_s[(ds, 256)] / get1(ds, m, '8').post_s for ds in dss]
        reg(f'thr{nm}Wilber{grp}Min', min(w), '{:.0f}', f'{SRC}: Wilber post_s / 8-thread post_s, {grp} large inputs, k=256'); reg(f'thr{nm}Wilber{grp}Max', max(w), '{:.0f}', 'same')

# ---- REE table (all inputs of the serial sweep)
sd = D[D.method.isin(['tuned', 'sig5']) & (D.status == 'ok') & (D.threads == '1')].copy(); sd['ree'] = pd.to_numeric(sd.ree_pct, errors='coerce')
rows = [r'\begin{tabular}{@{}lrrrr@{}}', r'\toprule', r'Input & Cells & Full max REE (\%) & Sig5 max REE (\%) & Sig5 median REE (\%) \\', r'\midrule']
for nm, pre in [('Uniform', 'uniform'), ('Normal', 'normal'), ('Lognormal', 'lognormal'), ('Audio', 'audio'), ('GPT-2 h17', 'h17_c_attn'), ('GPT-2 h35', 'h35_c_proj')]:
    x = sd[sd.dataset.str.startswith(pre)]
    if not len(x): continue
    t = x[x.method == 'tuned']; s = x[x.method == 'sig5']
    rows.append(f"{nm} & {len(t)} & {t.ree.max():.4f} & {s.ree.max():.4f} & {s.ree.median():.4f} \\\\")
T_, S_ = sd[sd.method == 'tuned'], sd[sd.method == 'sig5']
rows += [r'\midrule', f"All & {len(T_)} & {T_.ree.max():.4f} & {S_.ree.max():.4f} & {S_.ree.median():.4f} \\\\", r'\bottomrule', r'\end{tabular}']
open(f'{OUT}/tables/tab_ree.tex', 'w').write('\n'.join(rows) + '\n')
reg('reeTunedMax', T_.ree.max(), '{:.4f}', SRC + ' serial sweep, all inputs and k'); reg('reeSigMax', S_.ree.max(), '{:.4f}', 'same')
reg('reeCellsPerMethod', len(T_), '{}', 'same')
s256 = S_[S_.dataset.isin(BIG) & (S_.k == 256)]
reg('reeBigSigKTwoMax', s256.ree.max(), '{:.4f}', SRC + ' Sig5 k=256 on the large inputs'); reg('reeBigSigKTwoCells', len(s256), '{}', 'same')

# ---- memory table (large inputs, k=256)
rows = [r'\begin{tabular}{@{}lrrrrr@{}}', r'\toprule', r'Input ($k=256$) & Wilber & Full, 1 thr & Full, 8 thr & Sig5, 1 thr & Sig5, 8 thr \\', r'\midrule']
mem = {c: [] for c in ['w', 't1', 't8', 's1', 's8']}
for ds in BIG:
    v = [WIL.peak_rss_mb[(ds, 256)], get1(ds, 'tuned', '1').peak_rss_mb, get1(ds, 'tuned', '8').peak_rss_mb, get1(ds, 'sig5', '1').peak_rss_mb, get1(ds, 'sig5', '8').peak_rss_mb]
    for c, x in zip(mem, v): mem[c].append(x)
    rows.append(f"{lab(ds)} & " + ' & '.join(f'{x:.0f}' for x in v) + r' \\')
rows += [r'\bottomrule', r'\end{tabular}']
open(f'{OUT}/tables/tab_memory.tex', 'w').write('\n'.join(rows) + '\n')
for c, nm in zip(mem, ['Wilber', 'TunedOne', 'TunedEight', 'SigOne', 'SigEight']):
    reg(f'mem{nm}Min', min(mem[c]), '{:.0f}', SRC + f' peak_rss_mb, {len(BIG)} large inputs, k=256'); reg(f'mem{nm}Max', max(mem[c]), '{:.0f}', 'same')

# ---- Fig. 1: Sig5 at 1 and 8 threads, phase breakdown, uniform 2^23 and SECOND
fig, axs = plt.subplots(1, 2, figsize=(6.8, 2.7))
cols = {'Prelude': '#bdbdbd', 'Atoms (grouping)': ORANGE, 'Collapse': '#e8a33d', 'DP': BLUE, 'Refine': GREEN, 'Summarize': '#6b4c9a'}
xmax = 1000 * max(get1(ds, 'sig5', '1').post_s for ds in ['uniform_n8388608', SECOND]) * 1.22
for a_, ds in zip(axs, ['uniform_n8388608', SECOND]):
    for i, (nm, r) in enumerate([('1 thread', get1(ds, 'sig5', '1')), ('8 threads', get1(ds, 'sig5', '8'))]):
        left = 0
        for (lbl, c), v in zip(cols.items(), [r.prelude_s + r.sort_phase_s, r.atoms_s, r.collapse_s, r.dp_s, r.refine_s, r.summarize_s]):
            a_.barh(i, 1000*v, left=left, color=c, edgecolor='white', lw=0.5, label=lbl if (i == 0 and ds == 'uniform_n8388608') else None); left += 1000*v
        a_.text(left + 1.5, i, f'{1000*r.post_s:.0f} ms', va='center', fontsize=8)
    a_.set_yticks([0, 1]); a_.set_yticklabels(['1 thread', '8 threads']); a_.invert_yaxis()
    a_.set_title(f"{lab(ds).replace('$2^{23}$', '')}".strip() + ', ' + mvals(NS[ds]) + ', $k=256$', loc='left')
    a_.set_xlabel('Post-sort time (ms)'); a_.set_xlim(0, xmax)
fig.legend(loc='lower center', ncol=6, frameon=False, fontsize=8, bbox_to_anchor=(0.5, -0.02))
fig.tight_layout(rect=(0, 0.08, 1, 1)); fig.savefig(OUT + '/figs/fig_phase_breakdown.pdf'); plt.close(fig)
NUM.append(('figSecondLabel', 0.0, lab(SECOND).replace('$', '').replace('{', '').replace('}', '').replace('^', ''), 'second panel of Table 5 and Fig. 1'))

_r, _ls = [], ''
for k, v, t, src in NUM:
    if src.startswith('same'): src = _ls.split(' || ')[0] + ' || ' + src
    else: _ls = src
    _r.append((k, v, t, src))
NUM = _r
with open(OUT + '/numbers.csv', 'w', newline='') as f:
    w = csv.writer(f); w.writerow(['key', 'value', 'text', 'source']); [w.writerow(r) for r in NUM]
open(OUT + '/numbers_keys.txt', 'w').write('\n'.join(k for k, *_ in NUM) + '\n')
print(len(NUM), 'numbers; second panel =', SECOND, '; large inputs =', BIG)
