#!/usr/bin/env bash
# Stress set, targeted tests and the two proof-model checks, on the final library (Sections 4.1, 4.2; Table 3).
# test_pool_ctor_fail is NOT included: it interposes pthread_create with dlsym(RTLD_NEXT), which does not work on macOS
# (two-level namespaces), so it is Linux-only. STRESS_TESTS="name ..." selects a subset. Output: out/stress/.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
awake_wrap "$SCRIPT_DIR/stress.sh" "$@"
require_tools
O=out/stress; B=work/stress; mkdir -p "$O" "$B"
INC="-Ilex1dx/cpp/include -Ilex1dx/cpp/src -Ilex1dx/third_party/kmeans1d -Ivendor/boost_sort"
F="-O3 -std=c++17 -ffp-contract=off -pthread"
if [[ ! -f "$B/liblex1dx.a" ]]; then
  objs=""
  for f in lex1dx/cpp/src/{atoms,collapse,refine,exact,sort,lex,lex1dx}.cpp lex1dx/third_party/kmeans1d/{interval_sum,kmeans_wilber}.cpp; do
    o="$B/$(basename "$f" .cpp).o"; "$CXX_BIN" $F $INC -c "$f" -o "$o" & objs="$objs $o"
  done
  wait
  ar rcs "$B/liblex1dx.a" $objs
fi
TESTS=${STRESS_TESTS:-"stress_sig5 stress_cluster stress_collapse stress_refine test_pool_ex test_prof_isolation test_weighted_guard"}
for t in $TESTS; do
  "$CXX_BIN" $F -Wall -Wextra $INC "stress/$t.cpp" "$B/liblex1dx.a" -o "$B/$t" &
done
wait
{ date; uname -a; "$CXX_BIN" --version | head -1; } > "$O/env.txt"
: > "$O/exits.txt"; BAD=0
for t in $TESTS; do
  s=$(date +%s); rc=0; "$B/$t" > "$O/$t.log" 2>&1 || rc=$?
  echo "$t exit=$rc wall=$(( $(date +%s) - s ))s" | tee -a "$O/exits.txt"
  [[ $rc -eq 0 ]] || BAD=1
done
if [[ "${PROOFS:-1}" == 1 ]]; then
  for p in check_flip check_compact; do
    s=$(date +%s); rc=0; "$PYTHON_BIN" "proof/$p.py" > "$O/$p.log" 2>&1 || rc=$?
    echo "$p exit=$rc wall=$(( $(date +%s) - s ))s" | tee -a "$O/exits.txt"; tail -n 1 "$O/$p.log"
    [[ $rc -eq 0 ]] || BAD=1
  done
fi
exit $BAD
