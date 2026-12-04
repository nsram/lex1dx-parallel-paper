#!/usr/bin/env bash
# Sig5 stress test with a counter for serial exceptions in the complete-fit part (Section 3.7).
# From the replication folder:  bash run/sig5_serial_exceptions.sh
# Builds checks/sig5_serial_exceptions.cpp (the Sig5 stress test plus the counter)
# against the shipped library and compares the output with
# checks/expected/sig5_serial_exceptions.out.
# The recorded output has 42,336 + 6,048 + 69,120 = 117,504 cases and
# serial_exceptions_in_C=0. Output: out/sig5_serial_exceptions/
# This is not a step of run/final.sh.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
awake_wrap "$SCRIPT_DIR/sig5_serial_exceptions.sh" "$@"
require_tools
O=out/sig5_serial_exceptions; W=work/sig5_serial_exceptions; mkdir -p "$O" "$W"
F="-O3 -std=c++17 -ffp-contract=off -pthread"
INC="-Ilex1dx/cpp/include -Ilex1dx/cpp/src -Ilex1dx/third_party/kmeans1d -Ivendor/boost_sort"
if [[ ! -f "$W/liblex1dx.a" ]]; then
  objs=""
  for f in lex1dx/cpp/src/{atoms,collapse,refine,exact,sort,lex,lex1dx}.cpp lex1dx/third_party/kmeans1d/{interval_sum,kmeans_wilber}.cpp; do
    o="$W/$(basename "$f" .cpp).o"
    "$CXX_BIN" $F $INC -c "$f" -o "$o" &
    objs="$objs $o"
  done
  wait
  ar rcs "$W/liblex1dx.a" $objs
fi
"$CXX_BIN" $F -Wall -Wextra $INC checks/sig5_serial_exceptions.cpp "$W/liblex1dx.a" -o "$W/sig5_serial_exceptions"
{ date; uname -a; "$CXX_BIN" --version | head -1; } > "$O/env.txt"
"$W/sig5_serial_exceptions" > "$O/sig5_serial_exceptions.out"
if cmp -s "$O/sig5_serial_exceptions.out" checks/expected/sig5_serial_exceptions.out; then
  echo "sig5_serial_exceptions vs_expected=same" | tee "$O/summary.txt"
  exit 0
else
  echo "sig5_serial_exceptions vs_expected=DIFFERENT" | tee "$O/summary.txt"
  diff -u checks/expected/sig5_serial_exceptions.out "$O/sig5_serial_exceptions.out" || true
  exit 1
fi
