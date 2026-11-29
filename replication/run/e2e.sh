#!/usr/bin/env bash
# Unsorted end-to-end timing: serial std::sort vs parallel Boost.Sort, at
# 1..max threads, on unsorted input (one lex1dx::cluster() wall time).
# Small-first. Resumable: skips cells already in out/e2e/runs.csv with status=ok.
#
#   bash run/e2e.sh --tiny          # N=2^14, k=64, threads 1,8, both sorts, 1 timed rep (box check)
#   bash run/e2e.sh --small         # shipped 2^14 and 2^16, k=256, threads 1,8 (default Mac start)
#   bash run/e2e.sh --large         # also 2^22,2^23 synth (generated, hashed) and real files if present, k=256
#   bash run/e2e.sh --small --large # Mac full timing set (no Wilber, no S0-S2)
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
awake_wrap "$SCRIPT_DIR/e2e.sh" "$@"
require_tools
build_pack
E2E=$(find_bin e2e_cell)

TINY=0; SMALL=0; LARGE=0
for a in "$@"; do
  case "$a" in
    --tiny) TINY=1 ;;
    --small) SMALL=1 ;;
    --large) LARGE=1 ;;
  esac
done
if [[ $TINY -eq 0 && $SMALL -eq 0 && $LARGE -eq 0 ]]; then SMALL=1; fi

OUT="$PKG/out/e2e"
mkdir -p "$OUT" "$PKG/work/e2e"
write_env "$OUT/env.txt"
{ echo "tiny=$TINY"; echo "small=$SMALL"; echo "large=$LARGE"; echo "protocol=1 warmup inside e2e_cell plus REPS timed, median"; } >> "$OUT/env.txt"

# Resume file
CSV="$OUT/runs.csv"
if [[ ! -f "$CSV" ]]; then
  echo "dataset,method,k,n,threads,sort_mode,sort_impl,e2e_s,sort_phase_s,atoms_s,collapse_s,dp_s,refine_s,summarize_s,sse,bounds_hash,centers_hash,upper_hash,sse_bits,status" > "$CSV"
fi
LOG="$OUT/run.log"
: >> "$LOG"

already_ok() {
  # dataset method k threads sort_mode
  awk -F, -v d="$1" -v m="$2" -v k="$3" -v th="$4" -v sm="$5" '
    NR>1 && $1==d && $2==m && $3==k && $5==th && $6==sm && $NF=="ok" { found=1 }
    END { exit found?0:1 }' "$CSV"
}

append_cell() {
  # parse a CELL line into csv
  local line="$1"
  "$PYTHON_BIN" - "$CSV" "$line" << 'PY'
import csv, sys, shlex
csv_path, line = sys.argv[1], sys.argv[2]
kv = {}
for tok in line.split():
    if tok=="CELL": continue
    if "=" in tok:
        k,v = tok.split("=",1)
        kv[k]=v
    else:
        pass
row = [
    kv.get("dataset",""), kv.get("method",""), kv.get("k",""), kv.get("n",""),
    kv.get("threads",""), kv.get("sort_mode",""), kv.get("sort_impl",""),
    kv.get("e2e_s",""), kv.get("sort_phase_s",""), kv.get("atoms_s",""),
    kv.get("collapse_s",""), kv.get("dp_s",""), kv.get("refine_s",""),
    kv.get("summarize_s",""), kv.get("sse",""),
    kv.get("bounds_hash",""), kv.get("centers_hash",""), kv.get("upper_hash",""),
    kv.get("sse_bits",""), kv.get("status","ok"),
]
with open(csv_path,"a",newline="") as f:
    csv.writer(f).writerow(row)
PY
}

# Build the input list: name path  (UNSORTED)
INPUTS=()
add_input() {
  local name="$1" path="$2"
  if [[ -f "$path" ]]; then INPUTS+=("$name|$path"); fi
}

if [[ $TINY -eq 1 ]]; then
  add_input uniform_n16384 "$PKG/data/shipped/uniform_n16384.f64"
  add_input lognormal_n16384 "$PKG/data/shipped/lognormal_n16384.f64"
  KS="64"; THRS="1 8"; METHODS="tuned sig5"; SORTS="serial parallel"; REPS=1
elif [[ $SMALL -eq 1 || $LARGE -eq 1 ]]; then
  for fam in uniform normal lognormal; do
    for n in 16384 65536; do
      add_input "${fam}_n${n}" "$PKG/data/shipped/${fam}_n${n}.f64"
    done
  done
  KS="256"; THRS="1 8"; METHODS="tuned sig5"; SORTS="serial parallel"; REPS=3
fi

if [[ $LARGE -eq 1 ]]; then
  # Generate 2^22 and 2^23 if needed; record hashes. Do not overwrite shipped smoke files.
  echo "generating or verifying large synth (2^22, 2^23) ..."
  LARGE_OUT="$PKG/work/synth_large"
  mkdir -p "$LARGE_OUT"
  "$PYTHON_BIN" "$PKG/run/gen_synth.py" --exp 22,23 --out "$LARGE_OUT"
  : > "$OUT/large_synth.sha256"
  for fam in uniform normal lognormal; do
    for n in 4194304 8388608; do
      f="$LARGE_OUT/${fam}_n${n}.f64"
      if [[ -f "$f" ]]; then
        echo "$(sha256_of "$f")  ${fam}_n${n}.f64" | tee -a "$OUT/large_synth.sha256"
        add_input "${fam}_n${n}" "$f"
      fi
    done
  done
  # Real large files, if the operator has placed them (placed in data/ by hand).
  for cand in \
    "audio|$PKG/data/audio.f64" \
    "audio|$PKG/data/audio_s0.raw.f64" \
    "h17_c_attn|$PKG/data/h17_c_attn.f64" \
    "h35_c_proj|$PKG/data/h35_c_proj.f64"; do
    name="${cand%%|*}"; path="${cand#*|}"
    if [[ -f "$path" ]]; then
      echo "$(sha256_of "$path")  $(basename "$path")" | tee -a "$OUT/large_synth.sha256"
      add_input "$name" "$path"
    fi
  done
fi

echo "e2e inputs: ${#INPUTS[@]}  k=$KS  threads=$THRS  sorts=$SORTS  reps=$REPS"
for entry in "${INPUTS[@]}"; do
  name="${entry%%|*}"
  path="${entry#*|}"
  for method in $METHODS; do
    for k in $KS; do
      for th in $THRS; do
        for sm in $SORTS; do
          if already_ok "$name" "$method" "$k" "$th" "$sm"; then
            echo "skip (already ok) $name $method k=$k threads=$th sort=$sm"
            continue
          fi
          echo "RUN $name $method k=$k threads=$th sort=$sm"
          line=$("$E2E" "$method" "$path" "$name" "$k" "$REPS" --threads "$th" --sort "$sm" | tee -a "$LOG" | grep '^CELL ' | tail -1) || true
          if [[ -z "${line:-}" ]]; then
            echo "error: no CELL line for $name $method k=$k th=$th sort=$sm" | tee -a "$LOG"
            continue
          fi
          append_cell "$line"
        done
      done
    done
  done
done

"$PYTHON_BIN" - "$CSV" "$OUT/summary.md" << 'PY'
import csv, collections, pathlib, sys
rows=list(csv.DictReader(open(sys.argv[1])))
ok=[r for r in rows if r.get("status")=="ok"]
lines=["# Unsorted end-to-end summary", "", f"ok cells: {len(ok)} of {len(rows)}", ""]
# identity: same dataset,method,k should match hashes across threads and sort modes
groups=collections.defaultdict(list)
for r in ok:
    groups[(r["dataset"],r["method"],r["k"])].append(r)
bad=0
for key,rs in groups.items():
    ref=rs[0]
    for r in rs[1:]:
        for f in ("bounds_hash","centers_hash","upper_hash","sse_bits"):
            if r[f]!=ref[f]:
                bad+=1
                lines.append(f"- HASH MISMATCH {key} {r['threads']}/{r['sort_mode']} {f}")
                break
lines.append(f"cross-thread/sort identity mismatches: {bad}")
# e2e ranges at 8 threads if present
def fnum(s):
    try: return float(s)
    except: return None
lines += ["", "## e2e_s at threads=8, k=256 (if present)", ""]
for sm in ("serial","parallel"):
    xs=[fnum(r["e2e_s"]) for r in ok if r.get("threads")=="8" and r.get("sort_mode")==sm and r.get("k")=="256" and r.get("method")=="sig5"]
    xs=[x for x in xs if x is not None]
    if xs:
        lines.append(f"- sig5 sort={sm}: {min(xs):.4f}–{max(xs):.4f} s ({len(xs)} inputs)")
pathlib.Path(sys.argv[2]).write_text("\n".join(lines)+"\n")
print("\n".join(lines))
PY
echo "E2E written to $OUT"
