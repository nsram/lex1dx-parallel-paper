#!/usr/bin/env bash
# -ffast-math builds (Table 4, last row), with the FMA counter and the identity check of run/fma.sh.
# From the replication folder:  bash run/fma_fastmath.sh      (not a step of run/final.sh; use the default compiler, or CXX=...)
#   stock               -O3 -ffp-contract=off  (builds the sorted inputs only)
#   fastmath            -O3 -march=native -ffast-math  (pragmas in place)
#   nopragma_fastmath   same flags on a scratch copy with the contraction pragmas removed from all nine translation units
# Output: out/fma_gcc_fastmath/ (summary.txt: FMA counts, cells differing from data/box_reference.csv,
# one-thread versus eight-thread differences, and the per-field breakdown against the box reference).
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
require_tools
O=out/fma_gcc_fastmath; W=work/fma_gcc_fastmath; rm -rf "$W"; mkdir -p "$O" "$W"
ARCH=""; [[ "$(uname -m)" == "x86_64" ]] && ARCH="-march=native"
cp -R lex1dx/cpp lex1dx/third_party "$W/"
mkdir -p "$W/tree_nopragma"; mv "$W/cpp" "$W/third_party" "$W/tree_nopragma/"
for f in "$W"/tree_nopragma/cpp/src/*.cpp "$W"/tree_nopragma/third_party/kmeans1d/*.cpp; do
  "$PYTHON_BIN" - "$f" << 'PY'
import re, sys
p = sys.argv[1]; s = open(p).read()
s = re.sub(r'^[ \t]*#pragma STDC FP_CONTRACT OFF[ \t]*\n', '', s, flags=re.M)
s = re.sub(r'^[ \t]*#pragma GCC optimize\("-ffp-contract=off"\)[ \t]*\n', '', s, flags=re.M)
open(p, 'w').write(s)
PY
done
LEFT=$(cat "$W"/tree_nopragma/cpp/src/*.cpp "$W"/tree_nopragma/third_party/kmeans1d/*.cpp | grep -c -E "FP_CONTRACT|ffp-contract" || true)
PRAGMA_TUS=$(grep -l -E "FP_CONTRACT OFF" lex1dx/cpp/src/*.cpp lex1dx/third_party/kmeans1d/*.cpp | wc -l | tr -d ' ')
{ echo "compiler=$("$CXX_BIN" --version 2>&1 | head -1)"; echo "arch_flag=${ARCH:-(none)}"; echo "uname=$(uname -a)"
  echo "translation_units_with_pragma=$PRAGMA_TUS"; echo "pragma_lines_left_in_nopragma_copy=$LEFT"; } > "$O/env.txt"
SRCS="cpp/src/atoms.cpp cpp/src/collapse.cpp cpp/src/refine.cpp cpp/src/exact.cpp cpp/src/sort.cpp cpp/src/lex.cpp cpp/src/lex1dx.cpp third_party/kmeans1d/interval_sum.cpp third_party/kmeans1d/kmeans_wilber.cpp"
flags() { case "$1" in stock) echo "-O3 -DNDEBUG -ffp-contract=off";; *) echo "-O3 -DNDEBUG $ARCH -ffast-math";; esac; }
build() { # variant
  local v=$1 T=lex1dx; [[ $v == nopragma_* ]] && T=$W/tree_nopragma
  local ob=$W/obj_$v; mkdir -p "$ob"; local objs="" f F; F=$(flags "$v")
  for f in $SRCS; do
    "$CXX_BIN" -std=c++17 -pthread $F -I$T/cpp/include -I$T/cpp/src -I$T/third_party/kmeans1d -Ivendor/boost_sort -c "$T/$f" -o "$ob/$(basename "$f" .cpp).o" || return 1
    objs="$objs $ob/$(basename "$f" .cpp).o"
  done
  rm -f "$ob/liblex1dx.a"; ar rcs "$ob/liblex1dx.a" $objs || return 1
  "$CXX_BIN" -std=c++17 -pthread $F -I$T/cpp/include -I$T/cpp/src -Ibench -Ibench/weighted_wilber \
    bench/scale_cell.cpp bench/weighted_wilber/interval_sum.cpp bench/weighted_wilber/kmeans_wilber.cpp "$ob/liblex1dx.a" -o "$W/scale_cell_$v" || return 1
  echo "$objs" > "$ob/objs.txt"
}
count_fma() { local n=0 o
  for o in $(cat "$W/obj_$1/objs.txt"); do
    n=$(( n + $(objdump -d "$o" 2>/dev/null | grep -c -E $'[ \t](vfn?m(add|sub)[0-9a-z]*|fn?m(add|sub)|fml[as])[ \t]' || true) ))
  done; echo $n; }
count_fma_old_regex() {
  # narrower counter: objdump of the archive, vfmadd/vfmsub/vfnmadd/vfnmsub with a three-digit suffix
  objdump -d "$W/obj_$1/liblex1dx.a" 2>/dev/null | grep -c -E 'vfn?m(add|sub)[0-9]{3}' || true
}
FAIL=0; : > "$O/summary.txt"
for v in stock fastmath nopragma_fastmath; do
  if build "$v" > "$O/build_$v.log" 2>&1; then
    echo "$v flags=\"$(flags $v)\" fma_insns_in_lib=$(count_fma $v) fma_old_regex=$(count_fma_old_regex $v)" | tee -a "$O/summary.txt"
  else echo "$v BUILD_FAIL (see $O/build_$v.log)" | tee -a "$O/summary.txt"; FAIL=1; fi
done
LIST="uniform_n16384 uniform_n65536 normal_n16384 normal_n65536 lognormal_n16384 lognormal_n65536 audio_prefix_n65536 gpt2_h17_prefix_n65536"
for n in $LIST; do
  src=data/shipped/$n.f64; [[ -f "$src" ]] || src=data/$n.f64
  [[ -x "$W/scale_cell_stock" ]] && "$W/scale_cell_stock" sort "$src" "$W/$n.sorted.f64" "$n" 1 > /dev/null
done
for v in stock fastmath nopragma_fastmath; do
  [[ -x "$W/scale_cell_$v" ]] || continue
  D=$O/out_$v; mkdir -p "$D"; : > "$D/cells.log"
  for n in $LIST; do for m in tuned sig5; do for k in 64 256 512; do for th in 1 8; do
    "$W/scale_cell_$v" "$m" "$W/$n.sorted.f64" "$n" "$k" 1 --threads "$th" >> "$D/cells.log" 2>>"$D/cells.err" || FAIL=1
  done; done; done; done
  set +e
  "$PYTHON_BIN" run/identity_check.py "$D/cells.log" "$D/identity.csv" "$D/summary.md" --box-ref data/box_reference.csv --require-box-ref > "$D/check.log" 2>&1
  rc=$?; set -e
  cells=$(grep -c '^CELL' "$D/cells.log" || true); [[ "$cells" -eq 96 ]] || FAIL=1
  bb=$(awk -F, 'NR>1 && $10!="ok"' "$D/identity.csv" | wc -l | tr -d ' ')
  sb=$(awk -F, 'NR>1 && $9!="ok"' "$D/identity.csv" | wc -l | tr -d ' ')
  # field breakdown vs box (cells whose note mentions a given field mismatch)
  "$PYTHON_BIN" - "$D/identity.csv" << 'PY' | tee -a "$O/summary.txt"
import csv, sys, collections
from pathlib import Path
p = Path(sys.argv[1])
rows = list(csv.DictReader(p.open()))
fields = ["bounds_hash","centers_hash","upper_hash","sse_bits","D","Dprime","refine_sweeps","refine_moves"]
counts = collections.Counter()
for r in rows:
    note = r.get("note") or ""
    # only count box: field diffs
    for part in note.split("|"):
        part = part.strip()
        if not part.startswith("box:"):
            continue
        for f in fields:
            if f + ":" in part:
                counts[f] += 1
print(f"  field_breakdown_vs_box " + " ".join(f"{f}={counts[f]}" for f in fields))
PY
  echo "$v identity_exit=$rc cells=$cells box_mismatch=$bb serial_mismatch=$sb" | tee -a "$O/summary.txt"
done
echo "script_failures=$FAIL" | tee -a "$O/summary.txt"
rm -rf "$W"
exit $FAIL
