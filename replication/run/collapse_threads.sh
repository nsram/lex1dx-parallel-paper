#!/usr/bin/env bash
# Collapse times at every thread count 1..16, for the M3 Max cluster hypothesis.
# From the replication/ folder:              bash run/collapse_threads.sh
# From the lex1dx-parallel-paper checkout:   bash run/collapse_threads.sh
#
# Hypothesis: on the 16-core M3 Max (12 performance cores in two 6-core
# clusters with separate L2, plus 4 efficiency cores), Tuned Collapse stops
# improving at 8 threads because threads 7 and up already span both P-clusters.
# The expected signature is a step in Collapse time between 6 and 7 threads.
#
# What is timed. Tuned (full-precision) on uniform 2^23 input, k=256, the
# compact / radix-select Collapse path (controls_cell phases ... par). That is
# the path the library uses above one thread, and the path Table tab:collsplit
# in Section 5.4 uses to isolate the threading gain. The stock linked-list
# path is also run at 1 thread, as the table's first row, and must return the
# same result hash. The driver is the pack's existing controls_cell; this
# script does not add C++.
#
# Each (path, thread count) is invoked REPS times with one timed call per
# invocation (the binary also does one untimed warmup). The script reports
# the median and the minimum of Collapse time and of post-sort time. All
# result hashes must be identical; a mismatch fails the run.
#
# Environment:
#   QUICK=1   small input (2^16), one repeat, still 1..min(16, cores)
#   REPS=n    timed repeats per cell (default 5; QUICK defaults to 1; minimum 3
#             on a full run if you need to shorten it)
#   FORCE=1   overwrite a previous out/collapse_threads/
#   CORES=n   cap the thread list (same meaning as in run/final.sh)
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
awake_wrap "$SCRIPT_DIR/collapse_threads.sh" "$@"
require_tools

QUICK=${QUICK:-0}
FORCE=${FORCE:-0}
K=256
METHOD=tuned
# Full run: five repeats stay well under 15 minutes on the M3 Max (see estimate).
if [[ "$QUICK" == 1 ]]; then
  LOG2N=${LOG2N:-16}
  REPS=${REPS:-1}
else
  LOG2N=${LOG2N:-23}
  REPS=${REPS:-5}
fi
if [[ "$QUICK" != 1 && "$REPS" -lt 3 ]]; then
  echo "error: REPS=$REPS; use at least 3 on a full run (default 5)" >&2
  exit 2
fi

N=$((1 << LOG2N))
HW=$(cores)
TMAX=$HW
(( TMAX > 16 )) && TMAX=16
(( TMAX < 1 )) && TMAX=1
THREADS=$(seq 1 "$TMAX")

OUT=out/collapse_threads
if [[ -d "$OUT" && "$FORCE" == 1 ]]; then
  mkdir -p out/_prev
  rm -rf out/_prev/collapse_threads
  mv "$OUT" out/_prev/collapse_threads
fi
mkdir -p "$OUT" work
RAW="work/synth/uniform_n${N}.f64"
SORTED="work/uniform_n${N}.sorted.f64"

# --- machine / compiler (Mac sysctls are recorded when present) ---------------
write_env "$OUT/env.txt"
{
  echo "step=collapse_threads"
  echo "quick=$QUICK"
  echo "reps=$REPS"
  echo "log2n=$LOG2N"
  echo "n=$N"
  echo "k=$K"
  echo "method=$METHOD"
  echo "collapse_path=par (stock also at 1 thread)"
  echo "thread_counts=$(echo $THREADS)"
  echo "cores_detected=$HW"
  echo "tmax=$TMAX"
  if [[ "$(uname)" == "Darwin" ]]; then
    echo "machdep.cpu.brand_string=$(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo missing)"
    echo "hw.perflevel0.physicalcpu=$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || echo missing)"
    echo "hw.perflevel1.physicalcpu=$(sysctl -n hw.perflevel1.physicalcpu 2>/dev/null || echo missing)"
    echo "hw.ncpu=$(sysctl -n hw.ncpu 2>/dev/null || echo missing)"
  else
    echo "machdep.cpu.brand_string=(not Darwin; sysctl keys skipped)"
    echo "hw.perflevel0.physicalcpu=(not Darwin)"
    echo "hw.perflevel1.physicalcpu=(not Darwin)"
    echo "hw.ncpu=(not Darwin)"
    if command -v lscpu >/dev/null; then
      lscpu | awk -F: '/Model name|Architecture|CPU\(s\)|Thread|Core|Socket|Vendor/{gsub(/^[ \t]+/,"",$2); print "lscpu."$1"="$2}'
    fi
  fi
} >> "$OUT/env.txt"

# --- estimated runtime, printed before the build --------------------------------
# Mac post-sort times for Tuned compact path, uniform 2^23, from the paper's
# collapse step (results/mac_out/collapse/cells.log, median of 3). Missing
# counts are filled from neighbours. Each script repeat is one warmup call
# plus one timed call, so wall time is about 2 * post_s * REPS per count.
estimate_mac_s() {
  "$PYTHON_BIN" - "$REPS" "$TMAX" "$LOG2N" << 'PY'
import sys
reps, tmax, log2n = map(int, sys.argv[1:])
# Known post_s (seconds) at 1,2,4,8,16 on the M3 Max, compact path.
known = {1: 0.289, 2: 0.184, 4: 0.145, 8: 0.119, 16: 0.122}
# Piecewise: interpolate in log-thread for the gaps; hold the 8-thread
# value from 8 to 15, then 16.
def post(t):
    if t in known:
        return known[t]
    keys = sorted(known)
    if t < keys[0]:
        return known[keys[0]]
    if t > keys[-1]:
        return known[keys[-1]]
    a = max(k for k in keys if k <= t)
    b = min(k for k in keys if k >= t)
    if a == b:
        return known[a]
    # linear in thread count is fine for a wall-time estimate
    fa, fb = known[a], known[b]
    return fa + (fb - fa) * (t - a) / (b - a)
# Scale roughly with n (Collapse is linear-ish). Full run is 2^23.
scale = (2 ** log2n) / float(2 ** 23)
# stock-at-1: about 0.355 s post_s on the Mac at 2^23, plus its warmup.
stock1 = 0.355 * scale * 2 * reps
total = stock1 + sum(post(t) * scale * 2 * reps for t in range(1, tmax + 1))
# Process start and loading the 64 MiB file, ~0.05 s per invocation.
overhead = 0.05 * (tmax * reps + reps)
print("%.0f" % (total + overhead))
PY
}

EST=$(estimate_mac_s)
if [[ "$QUICK" == 1 ]]; then
  echo "QUICK=1 dry run: uniform n=$N (2^$LOG2N), k=$K, Tuned compact path, threads 1..$TMAX, reps=$REPS."
  echo "This is not a timing source. Expected wall time: under a couple of minutes including the build."
else
  echo "Full run: Tuned, compact Collapse path, uniform n=$N (2^$LOG2N), k=$K."
  echo "Thread counts: 1..$TMAX. Repeats per count: $REPS (plus one untimed warmup each)."
  echo "Also one stock-path cell at 1 thread, $REPS repeats."
  echo "Estimated Mac timing time, excluding the first-time build: about $EST seconds ($(
    "$PYTHON_BIN" -c "s=int('$EST'); print('%d min %d s' % (s//60, s%60))"
  ))."
  echo "The first-time build of controls_cell may add one to two minutes. Total should stay under 15 minutes."
fi
echo "Output: $PKG/$OUT/"
echo

PACK_TARGETS="controls_cell" build_pack
CTRL=$(find_bin controls_cell)

# --- input -------------------------------------------------------------------
ensure_input() {
  mkdir -p work/synth
  if [[ ! -f "$RAW" ]]; then
    echo "generating $RAW ..."
    "$PYTHON_BIN" run/gen_synth.py --exp "$LOG2N" --families uniform --out work/synth --no-write-manifest > /dev/null
  fi
  if [[ ! -f "$SORTED" ]]; then
    echo "sorting $RAW -> $SORTED ..."
    "$PYTHON_BIN" -c "import numpy as np,sys; np.sort(np.fromfile(sys.argv[1],dtype='<f8')).astype('<f8').tofile(sys.argv[2])" \
      "$RAW" "$SORTED.tmp"
    mv "$SORTED.tmp" "$SORTED"
  fi
  local raw_sha sorted_sha pin
  raw_sha=$(sha256_of "$RAW")
  sorted_sha=$(sha256_of "$SORTED")
  pin=$(awk -v n="uniform_n$N" '$1==n {print $2}' data/box_pins.txt 2>/dev/null || true)
  {
    echo "raw=$RAW"
    echo "sorted=$SORTED"
    echo "raw_sha256=$raw_sha"
    echo "sorted_sha256=$sorted_sha"
    echo "box_raw_sha256=${pin:-}"
  } >> "$OUT/env.txt"
  if [[ -n "$pin" && "$raw_sha" != "$pin" ]]; then
    echo "error: generated $RAW hash $raw_sha does not match data/box_pins.txt $pin" >&2
    exit 2
  fi
}
ensure_input

# --- run cells ---------------------------------------------------------------
# cells.csv columns, one row per timed repeat.
CSV="$OUT/cells.csv"
LOG="$OUT/cells.log"
ERR="$OUT/cells.err"
: > "$LOG"
: > "$ERR"
printf 'path,threads,rep,n,k,method,collapse,post_s,collapse_s,c_cost_s,c_thresh_s,c_merge_s,c_compact_s,c_heap_s,result_hash,status\n' > "$CSV"

run_one() {   # path threads rep   path is stock|par
  local path="$1" t="$2" r="$3" line
  if ! line=$("$CTRL" phases "$SORTED" "$METHOD" "$K" "$t" 1 "$path" 2>>"$ERR" | grep -E 'status=' | tail -1); then
    echo "FAILED: path=$path threads=$t rep=$r" | tee -a "$ERR" >&2
    echo "$line" | tee -a "$ERR" >&2
    return 1
  fi
  echo "path=$path t=$t r=$r $line" | tee -a "$LOG"
  # Parse the PHASES line. Values are key=value tokens.
  "$PYTHON_BIN" - "$CSV" "$path" "$t" "$r" "$line" << 'PY'
import csv, sys
out, path, t, r, line = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
kv = {}
for tok in line.split():
    if "=" in tok:
        k, v = tok.split("=", 1)
        kv[k] = v
need = ("n", "k", "method", "collapse", "post_s", "collapse_s", "c_cost_s",
        "c_thresh_s", "c_merge_s", "c_compact_s", "c_heap_s", "result_hash", "status")
missing = [k for k in need if k not in kv]
if missing or kv.get("status") != "ok":
    sys.stderr.write("error: could not parse or status is not ok: %s\nmissing=%s\n" % (line, missing))
    sys.exit(1)
with open(out, "a") as f:
    w = csv.writer(f)
    w.writerow([path, t, r, kv["n"], kv["k"], kv["method"], kv["collapse"],
                kv["post_s"], kv["collapse_s"], kv["c_cost_s"], kv["c_thresh_s"],
                kv["c_merge_s"], kv["c_compact_s"], kv["c_heap_s"],
                kv["result_hash"], kv["status"]])
PY
}

echo "running stock path at 1 thread ($REPS repeats) ..."
for r in $(seq 1 "$REPS"); do
  run_one stock 1 "$r"
done
echo "running compact (par) path at threads 1..$TMAX ($REPS repeats each) ..."
for t in $THREADS; do
  echo "  threads=$t"
  for r in $(seq 1 "$REPS"); do
    run_one par "$t" "$r"
  done
done

# --- summarise, and fail if hashes differ ------------------------------------
"$PYTHON_BIN" - "$CSV" "$OUT/summary.txt" "$OUT/summary.csv" "$REPS" "$TMAX" << 'PY'
import csv, collections, statistics, sys

csv_path, summary_txt, summary_csv, reps, tmax = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5])

rows = list(csv.DictReader(open(csv_path)))
if not rows:
    sys.stderr.write("error: no rows in %s\n" % csv_path)
    sys.exit(1)

hashes = sorted(set(r["result_hash"] for r in rows))
hash_ok = len(hashes) == 1
ref = hashes[0] if hashes else ""

def median(xs):
    xs = sorted(xs)
    return xs[len(xs)//2]  # same rule as controls_cell.cpp

def ms(x):
    return 1000.0 * x

groups = collections.OrderedDict()
for r in rows:
    key = (r["path"], int(r["threads"]))
    groups.setdefault(key, []).append(r)

# summary.csv: one row per (path, threads)
fields = ["path", "threads", "reps", "collapse_med_ms", "collapse_min_ms",
          "post_med_ms", "post_min_ms", "result_hash"]
with open(summary_csv, "w") as f:
    w = csv.DictWriter(f, fieldnames=fields)
    w.writeheader()
    lines = []
    for (path, t), rs in groups.items():
        col = [float(x["collapse_s"]) for x in rs]
        post = [float(x["post_s"]) for x in rs]
        rec = {
            "path": path,
            "threads": t,
            "reps": len(rs),
            "collapse_med_ms": "%.3f" % ms(median(col)),
            "collapse_min_ms": "%.3f" % ms(min(col)),
            "post_med_ms": "%.3f" % ms(median(post)),
            "post_min_ms": "%.3f" % ms(min(post)),
            "result_hash": rs[0]["result_hash"],
        }
        w.writerow(rec)
        lines.append(rec)

def get(path, t):
    for rec in lines:
        if rec["path"] == path and int(rec["threads"]) == t:
            return rec
    return None

par6, par7 = get("par", 6), get("par", 7)
par8, par16 = get("par", 8), get("par", 16)
stock1, par1 = get("stock", 1), get("par", 1)

out = []
out.append("Collapse thread scan")
out.append("  method=tuned  k=%s  n=%s  compact path=par  reps=%d  threads=1..%d"
           % (rows[0]["k"], rows[0]["n"], reps, tmax))
out.append("  result_hash %s across %d timed calls%s"
           % ("identical" if hash_ok else "DIFFERS",
              len(rows),
              "" if hash_ok else "  hashes=" + ",".join(hashes)))
out.append("")
out.append("%-8s %8s %6s %16s %16s %13s %13s  %s"
           % ("path", "threads", "reps", "collapse_med_ms", "collapse_min_ms",
              "post_med_ms", "post_min_ms", "hash"))
for rec in lines:
    out.append("%-8s %8s %6s %16s %16s %13s %13s  %s"
               % (rec["path"], rec["threads"], rec["reps"],
                  rec["collapse_med_ms"], rec["collapse_min_ms"],
                  rec["post_med_ms"], rec["post_min_ms"], rec["result_hash"]))
out.append("")
if stock1 and par1:
    out.append("Stock vs compact at 1 thread (Table tab:collsplit first two rows):")
    out.append("  stock linked-list median Collapse %s ms; compact median %s ms."
               % (stock1["collapse_med_ms"], par1["collapse_med_ms"]))
out.append("")
out.append("6-to-7 step (hypothesis: Collapse time changes when threads cross the 6-core P-cluster):")
if par6 and par7:
    d = float(par7["collapse_med_ms"]) - float(par6["collapse_med_ms"])
    out.append("  compact Collapse median: 6 threads %s ms -> 7 threads %s ms  (delta %+.3f ms)."
               % (par6["collapse_med_ms"], par7["collapse_med_ms"], d))
    out.append("  minima: 6 threads %s ms, 7 threads %s ms."
               % (par6["collapse_min_ms"], par7["collapse_min_ms"]))
else:
    out.append("  not computed (need times at 6 and 7 threads; this machine has tmax=%d)." % tmax)
if par8 and par16:
    d = float(par16["collapse_med_ms"]) - float(par8["collapse_med_ms"])
    out.append("  8 vs 16 threads: %s ms -> %s ms  (delta %+.3f ms)."
               % (par8["collapse_med_ms"], par16["collapse_med_ms"], d))
out.append("")
out.append("These numbers are a diagnostic, not paper table entries. The script does not interpret the step.")
text = "\n".join(out) + "\n"
open(summary_txt, "w").write(text)
sys.stdout.write(text)
if not hash_ok:
    # Spell out which (path, threads, rep) disagreed.
    sys.stderr.write("error: result_hash is not identical at every thread count\n")
    by = collections.defaultdict(list)
    for r in rows:
        by[r["result_hash"]].append("path=%s t=%s r=%s" % (r["path"], r["threads"], r["rep"]))
    for h, locs in by.items():
        sys.stderr.write("  %s: %s\n" % (h, "; ".join(locs)))
    sys.exit(1)
PY

echo "done. CSV: $PKG/$CSV   summary: $PKG/$OUT/summary.txt"
