#!/usr/bin/env bash
# Range guard and pool checks on the shipped library (Section 3.1 and Table 3): the floating-point mode of the pool
# workers (checks/r1b_fenv.cpp), inputs near DBL_MAX (checks/r2_dblmax.cpp) and the weighted guard (checks/r2a_weighted.cpp).
# Each output must equal the recorded Linux output in checks/expected/. Output: out/guard_pool/.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
require_tools
O=out/guard_pool; B=work/guard_pool; mkdir -p "$O"
FL="-O2 -std=c++17 -ffp-contract=off -pthread"
INC="-Ilex1dx/cpp/include -Ilex1dx/cpp/src -Ichecks"
build_lib "$B" "$FL" || { echo "error: library build failed" >&2; exit 2; }
for t in r1b_fenv r2_dblmax r2a_weighted; do "$CXX_BIN" $FL $INC "checks/$t.cpp" "$B/liblex1dx.a" -o "$B/$t" & done
wait
{ date; uname -a; "$CXX_BIN" --version | head -1; } > "$O/env.txt"
BAD=0
{ "$B/r1b_fenv" 0; "$B/r1b_fenv" 1; } > "$O/r1b_fenv.out" 2>&1
"$B/r2_dblmax" > "$O/r2_dblmax.out" 2>&1
"$B/r2a_weighted" > "$O/r2a_weighted.out" 2>&1
: > "$O/summary.txt"
for t in r1b_fenv r2_dblmax r2a_weighted; do
  if cmp -s "$O/$t.out" "checks/expected/$t.out"; then r=same; else r=DIFFERENT; BAD=1; fi
  echo "$t lines=$(wc -l < "$O/$t.out" | tr -d ' ') vs_expected=$r" | tee -a "$O/summary.txt"
done
exit $BAD
