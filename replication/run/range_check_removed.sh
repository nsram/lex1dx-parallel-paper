#!/usr/bin/env bash
# Scratch build of the library with the weighted range check removed (Section 3.7).
# From the replication folder:  bash run/range_check_removed.sh
# Copies lex1dx/, replaces the two overflow_error throws in lex1dx.cpp that implement
# the weighted range check with (void)0, builds the library, runs
# checks/range_check_removed.cpp (seven weighted cases at 1 and 8 threads), and
# compares the output with checks/expected/range_check_removed.out.
# Output: out/range_check_removed/
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
require_tools
O=out/range_check_removed; W=work/range_check_removed; rm -rf "$W"; mkdir -p "$O" "$W"
cp -R lex1dx/cpp lex1dx/third_party "$W/"
"$PYTHON_BIN" - "$W/cpp/src/lex1dx.cpp" << 'PY'
import sys
p = sys.argv[1]
s = open(p).read()
old = '        throw std::overflow_error("lex1dx: input range times total weight too large for binary64 weighted sums");'
new = '        (void)0;'
n = s.count(old)
if n != 2:
    sys.exit("error: expected 2 weighted range-check throws in lex1dx.cpp, found %d" % n)
open(p, "w").write(s.replace(old, new))
PY
# The weight-sum check must still be present; only the range-check throws are gone.
LEFT=$(grep -c 'input range times total weight too large' "$W/cpp/src/lex1dx.cpp" || true)
if [[ "$LEFT" != 0 ]]; then echo "error: range-check throws still present after the edit" >&2; exit 2; fi
F="-O2 -std=c++17 -ffp-contract=off -pthread"
INC="-I$W/cpp/include -I$W/cpp/src -I$W/third_party/kmeans1d -Ivendor/boost_sort"
objs=""
for f in "$W"/cpp/src/{atoms,collapse,refine,exact,sort,lex,lex1dx}.cpp "$W"/third_party/kmeans1d/{interval_sum,kmeans_wilber}.cpp; do
  o="$W/$(basename "$f" .cpp).o"
  "$CXX_BIN" $F $INC -c "$f" -o "$o"
  objs="$objs $o"
done
ar rcs "$W/liblex1dx.a" $objs
"$CXX_BIN" $F $INC checks/range_check_removed.cpp "$W/liblex1dx.a" -o "$W/range_check_removed"
{ date; uname -a; "$CXX_BIN" --version | head -1; } > "$O/env.txt"
"$W/range_check_removed" > "$O/range_check_removed.out"
if cmp -s "$O/range_check_removed.out" checks/expected/range_check_removed.out; then
  echo "range_check_removed vs_expected=same" | tee "$O/summary.txt"
  exit 0
else
  echo "range_check_removed vs_expected=DIFFERENT" | tee "$O/summary.txt"
  diff -u checks/expected/range_check_removed.out "$O/range_check_removed.out" || true
  exit 1
fi
