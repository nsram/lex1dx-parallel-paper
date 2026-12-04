#!/usr/bin/env bash
# Bit-identity gate used by run/toms_full.sh. Run from the staged replication folder.
# Pass criterion: on this machine, battery dumps, 36 paper cells, and idt2 hashes
# are equal at every thread count (serial t=1 vs 2/4/8, and paper "default").
# Box hashes in data/toms_expected.txt and data/box_pins.txt, and Mac synth
# pins in data/toms_mac_pins.txt, are recorded as informational only.
# They are never a pass/fail criterion. std::normal_distribution, exp and pow
# (and NumPy normal/lognormal) are implementation-defined, so Linux pins will
# not match on Apple clang/libc++.
# TOMS_SMOKE=1 builds the tools and runs a short on-machine equality check.
# --compare-dumps DIR_A DIR_B  re-checks two existing dump directories and exits.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
require_tools
command -v cmake >/dev/null || { echo "error: CMake 3.21 or later is required" >&2; exit 2; }

EXP="$PKG/data/toms_expected.txt"
REF="$PKG/data/toms_paper_dumps"
MACPINS="$PKG/data/toms_mac_pins.txt"
BOXPINS="$PKG/data/box_pins.txt"
IDSRC="$SCRIPT_DIR/toms_identity"
OUT="$PKG/out/toms_identity"
B="$PKG/work/toms_identity_build"
mkdir -p "$OUT" "$B"
SMOKE="${TOMS_SMOKE:-0}"

load_exp() { [[ -f "$EXP" ]] && awk -F= -v k="$1" '$1==k {print $2}' "$EXP"; }
pin_of() {  # pin_of FILE NAME   FILE has "name hash" lines
  local f="$1" n="$2"
  [[ -f "$f" ]] && awk -v n="$n" '$1==n {print $2}' "$f"
}
WANT_BAT=$(load_exp battery_sha256)
WANT_SYN=$(load_exp idt2_synth)
WANT_GRD=$(load_exp idt2_guard)

par_env() {
  # Usage: par_env N cmd...   (N=default leaves the library thread rule alone)
  local n="$1"; shift
  if [[ "$n" == default ]]; then
    env -u LEX1DX_PAR_THREADS -u LEX1DX_PAR_AUTO -u LEX1DX_PAR_MINPAR \
       -u LEX1DX_PAR_SORT -u LEX1DX_PAR_COLLAPSE -u LEX1DX_PAR_MISC "$@"
  else
    env LEX1DX_PAR_THREADS="$n" LEX1DX_PAR_AUTO=0 LEX1DX_PAR_MINPAR=1 \
        LEX1DX_PAR_SORT=1 LEX1DX_PAR_COLLAPSE=1 LEX1DX_PAR_MISC=1 "$@"
  fi
}

FAILS=0
pass() { echo "PASS $*" | tee -a "$OUT/summary.txt"; }
fail() { echo "FAIL $*" | tee -a "$OUT/summary.txt"; FAILS=$((FAILS + 1)); }
info() { echo "INFO $*" | tee -a "$OUT/summary.txt"; }

# Compare two directories of paper dumps (same basenames). Exit 0 iff every
# file in DIR_A has a bit-identical counterpart in DIR_B with a trailing #END.
compare_dumps() {
  local a="$1" b="$2" cell ok ncells=0 npass=0
  if [[ ! -d "$a" || ! -d "$b" ]]; then
    echo "compare_dumps: missing $a or $b" >&2
    return 1
  fi
  shopt -s nullglob
  local files=( "$a"/*.txt )
  shopt -u nullglob
  if [[ ${#files[@]} -eq 0 ]]; then
    echo "compare_dumps: no .txt dumps in $a" >&2
    return 1
  fi
  for f in "${files[@]}"; do
    cell=$(basename "$f")
    ncells=$((ncells + 1))
    ok=FAIL
    if [[ -s "$b/$cell" ]] && grep -qx '#END' "$f" && grep -qx '#END' "$b/$cell" && \
       cmp -s "$f" "$b/$cell"; then
      ok=PASS
      npass=$((npass + 1))
    fi
    echo "$cell $ok"
  done
  echo "compared $npass/$ncells dumps $a vs $b"
  [[ "$npass" -eq "$ncells" && "$ncells" -gt 0 ]]
}

if [[ "${1:-}" == --compare-dumps ]]; then
  mkdir -p "$OUT"
  : > "$OUT/summary.txt"
  if compare_dumps "${2:?dir A}" "${3:?dir B}" | tee "$OUT/compare_dumps.txt"; then
    pass "dumps bit-identical: $2 vs $3"
    exit 0
  else
    fail "dumps differ: $2 vs $3"
    exit 1
  fi
fi

echo "== identity build $(date '+%Y-%m-%d %H:%M:%S %Z')"
BOOST="$PKG/vendor/boost_sort"
cmake -S "$IDSRC" -B "$B" -DCMAKE_BUILD_TYPE=Release -DLEXSRC="$PKG/lex1dx" \
  -DBOOST_SORT_INC="$BOOST" ${CXX_BIN:+-DCMAKE_CXX_COMPILER="$CXX_BIN"} > "$OUT/build_configure.log" 2>&1
cmake --build "$B" --config Release -j 4 --target battery paper idt2 > "$OUT/build.log" 2>&1
BAT=$(find "$B" -name battery -type f -perm -100 | head -1)
PAP=$(find "$B" -name paper -type f -perm -100 | head -1)
IDT=$(find "$B" -name idt2 -type f -perm -100 | head -1)
if [[ -z "$BAT" || -z "$PAP" || -z "$IDT" ]]; then
  echo "error: failed to build battery/paper/idt2; see $OUT/build.log" >&2; exit 2
fi
echo "built battery paper idt2" | tee "$OUT/build_ok.txt"
: > "$OUT/summary.txt"

parse_idt2() {  # parse_idt2 FILE SECTION  -> hash (section is synth|guardcases)
  awk -v s="$2" '$1==s { sub(/^hash=/,"",$3); print $3; exit }' "$1"
}

info_box_mac_synth() {  # name sha
  local name="$1" got="$2"
  local box mac bm mm
  box=$(pin_of "$BOXPINS" "$name")
  mac=$(pin_of "$MACPINS" "$name")
  bm=no; mm=no
  [[ -n "$box" && "$got" == "$box" ]] && bm=yes
  [[ -n "$mac" && "$got" == "$mac" ]] && mm=yes
  info "synth $name sha256=$got box_pin=${box:-none} box_match=$bm mac_pin=${mac:-none} mac_match=$mm (informational; not a pass criterion)"
}

# ---- idt2: all thread counts must agree on this machine ----
run_idt2_set() {  # thread list...
  local t syn grd first_syn="" first_grd="" all_ok=1
  for t in "$@"; do
    echo "== idt2 t=$t $(date '+%Y-%m-%d %H:%M:%S %Z')"
    "$IDT" "$t" | tee "$OUT/idt2_t$t.txt"
    syn=$(parse_idt2 "$OUT/idt2_t$t.txt" synth)
    grd=$(parse_idt2 "$OUT/idt2_t$t.txt" guardcases)
    if [[ -z "$syn" || -z "$grd" ]]; then
      fail "idt2 t=$t did not print synth/guardcases hashes"
      all_ok=0
      continue
    fi
    echo "idt2 t=$t synth=$syn guard=$grd" | tee -a "$OUT/summary.txt"
    if [[ -z "$first_syn" ]]; then
      first_syn=$syn
      first_grd=$grd
    fi
    if [[ "$syn" == "$first_syn" && "$grd" == "$first_grd" ]]; then
      pass "idt2 t=$t equals t=$1 on this machine"
    else
      fail "idt2 t=$t synth=$syn guard=$grd differs from t=$1 synth=$first_syn guard=$first_grd"
      all_ok=0
    fi
  done
  if [[ -n "$WANT_SYN" || -n "$WANT_GRD" ]]; then
    info "idt2 box reference synth=$WANT_SYN guard=$WANT_GRD (informational; this machine synth=${first_syn:-none} guard=${first_grd:-none})"
  fi
  return $(( all_ok == 0 ))
}

# ---- one paper cell (used in smoke) or the full 36 ----
paper_cells_full() {
  local dist M k mode order cell
  for dist in normal uniform lognormal; do for M in 4096 8192; do for k in 128 512; do
    for mode in tuned sig5; do for order in sorted shuffled; do
      [[ $order == shuffled && $mode == sig5 ]] && continue
      echo "${dist}_M${M}_k${k}_${mode}_${order}_wilber $dist $mode $order $M $k"
    done; done
  done; done; done
}

run_paper() {
  local tag="$1" n="$2" cell dist mode order M k f
  mkdir -p "$OUT/pd_$tag"
  : > "$OUT/paper_$tag.txt"
  local nrun=0
  while read -r cell dist mode order M k; do
    [[ -z "${cell:-}" ]] && continue
    par_env "$n" "$PAP" "work/synth/${dist}_n8388608.f64" "$mode" "$order" wilber "$M" "$k" \
      "$OUT/pd_$tag/$cell.txt" 2>"$OUT/pd_$tag/$cell.err"
    nrun=$((nrun + 1))
    if [[ -s "$OUT/pd_$tag/$cell.txt" ]] && grep -qx '#END' "$OUT/pd_$tag/$cell.txt"; then
      echo "$cell wrote" >> "$OUT/paper_$tag.txt"
    else
      echo "$cell WRITE_FAIL" >> "$OUT/paper_$tag.txt"
    fi
  done
  echo "$tag wrote $nrun cells" | tee -a "$OUT/paper_$tag.txt" "$OUT/summary.txt"
}

score_paper_vs_serial() {
  local tag="$1" ncells npass nbox=0 cell
  : > "$OUT/paper_${tag}_vs_serial.txt"
  if compare_dumps "$OUT/pd_1" "$OUT/pd_$tag" | tee "$OUT/paper_${tag}_vs_serial.txt" | tee -a "$OUT/paper_$tag.txt"; then
    ncells=$(grep -c ' \(PASS\|FAIL\)$' "$OUT/paper_${tag}_vs_serial.txt" || true)
    npass=$(grep -c ' PASS$' "$OUT/paper_${tag}_vs_serial.txt" || true)
    if [[ -d "$REF" ]]; then
      shopt -s nullglob
      for f in "$OUT/pd_$tag"/*.txt; do
        cell=$(basename "$f")
        if [[ -f "$REF/$cell" ]] && cmp -s "$f" "$REF/$cell"; then nbox=$((nbox + 1)); fi
      done
      shopt -u nullglob
    fi
    info "paper $tag vs box dumps: $nbox/$ncells (informational; not a pass criterion)"
    pass "paper $npass/$ncells $tag equals serial t=1 on this machine"
  else
    ncells=$(grep -c ' \(PASS\|FAIL\)$' "$OUT/paper_${tag}_vs_serial.txt" || true)
    npass=$(grep -c ' PASS$' "$OUT/paper_${tag}_vs_serial.txt" || true)
    fail "paper $tag $npass/$ncells vs serial t=1"
  fi
}

if [[ "$SMOKE" == 1 ]]; then
  echo "TOMS_SMOKE=1: short on-machine equality check (full battery and 36 paper cells skipped)" | tee -a "$OUT/summary.txt"
  "$BAT" >/dev/null 2>"$OUT/battery_usage.txt" || true
  grep -q usage "$OUT/battery_usage.txt" && pass "battery binary runs (usage)" || fail "battery binary did not print usage"

  mkdir -p work/synth
  SYN=work/synth/zeros_n8388608.f64
  if [[ ! -f "$SYN" ]]; then
    "$PYTHON_BIN" -c "import numpy as np; np.zeros(8388608, dtype='<f8').tofile('work/synth/zeros_n8388608.f64')"
  fi
  # One paper cell at t=1 and t=2, compared to each other (not to box dumps).
  # Use a dummy dist filename: paper reads whatever path we pass.
  mkdir -p "$OUT/pd_1" "$OUT/pd_2"
  cell=smoke_tuned_sorted_wilber
  for t in 1 2; do
    # paper argv path is the f64; the "dist" in the cell name is unused by the binary.
    par_env "$t" "$PAP" "$SYN" tuned sorted wilber 64 4 "$OUT/pd_$t/$cell.txt" 2>"$OUT/pd_$t/$cell.err" || true
  done
  if compare_dumps "$OUT/pd_1" "$OUT/pd_2" | tee "$OUT/paper_smoke_compare.txt"; then
    pass "paper smoke t=1 and t=2 dumps are bit-identical"
  else
    fail "paper smoke t=1 and t=2 dumps differ (see $OUT/paper_smoke_compare.txt)"
  fi
  info "paper smoke not compared to box reference dumps (informational refs are unused as pass criteria)"

  run_idt2_set 1 2 || true

  echo "identity_smoke_failures=$FAILS" | tee -a "$OUT/summary.txt"
  exit $(( FAILS > 0 ))
fi

# ---- full battery at serial t=1 and at 2/4/8; PASS when all hashes agree ----
ref_bat=""
for t in 1 2 4 8; do
  echo "== battery t=$t $(date '+%Y-%m-%d %H:%M:%S %Z')"
  par_env "$t" "$BAT" "$OUT/battery_t$t.txt" 2>"$OUT/battery_t$t.err"
  got=$(sha256_of "$OUT/battery_t$t.txt")
  echo "battery t=$t sha256=$got" | tee -a "$OUT/summary.txt"
  if [[ -z "$ref_bat" ]]; then
    ref_bat=$got
    pass "battery t=$t (serial reference on this machine)"
  elif [[ "$got" == "$ref_bat" ]]; then
    pass "battery t=$t equals t=1 on this machine"
  else
    fail "battery t=$t hash $got differs from t=1 $ref_bat"
  fi
done
if [[ -n "$WANT_BAT" ]]; then
  bm=no
  [[ "$ref_bat" == "$WANT_BAT" ]] && bm=yes
  info "battery box reference $WANT_BAT match=$bm (informational; not a pass criterion)"
fi

# ---- 36 paper dumps on this machine's synth; compare every thread count to t=1 ----
echo "== paper dumps $(date '+%Y-%m-%d %H:%M:%S %Z')"
mkdir -p work/synth
"$PYTHON_BIN" run/gen_synth.py --exp 23 --out work/synth --no-write-manifest > "$OUT/gen_synth.log" 2>&1
for dist in normal uniform lognormal; do
  f=work/synth/${dist}_n8388608.f64
  got=$(sha256_of "$f")
  info_box_mac_synth "${dist}_n8388608" "$got"
done

# Serial reference first, then default / 2 / 4 / 8 against it.
for t in 1 default 2 4 8; do
  echo "== paper $t $(date '+%Y-%m-%d %H:%M:%S %Z')"
  paper_cells_full | run_paper "$t" "$t"
  nwrite=$(grep -c ' wrote$' "$OUT/paper_$t.txt" || true)
  nfailw=$(grep -c ' WRITE_FAIL$' "$OUT/paper_$t.txt" || true)
  if [[ "$nwrite" != 36 || "$nfailw" != 0 ]]; then
    fail "paper $t wrote $nwrite/36 cells ($nfailw write failures)"
  elif [[ "$t" == 1 ]]; then
    pass "paper 36/36 serial t=1 wrote dumps on this machine"
  else
    score_paper_vs_serial "$t"
  fi
done

# ---- idt2 at 1/2/4/8; PASS when hashes agree on this machine ----
run_idt2_set 1 2 4 8 || true

echo "identity_failures=$FAILS" | tee -a "$OUT/summary.txt"
exit $(( FAILS > 0 ))
