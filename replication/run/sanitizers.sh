#!/usr/bin/env bash
# Sanitizer runs on the library and its tests (Table 2, sanitizers): ASan+UBSan, then TSan.
# The same set as lex1dx/cpp/stress/run_sanitizers.sh, without GNU timeout. On macOS test_pool_ctor_fail is left out
# (dlsym(RTLD_NEXT)) and LeakSanitizer is off (Apple clang has none on arm64). QUICK=1 runs the unit tests only.
# SAN_CONFIGS="asan tsan" picks the configurations. Output: out/sanitizers/<config>/summary.txt.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
require_tools
OS=$(uname); BAD=0
TESTS="edge quality agree review pool_ex prof_isolation weighted_guard"; [[ "$OS" == Linux ]] && TESTS="$TESTS pool_ctor_fail"
INC="-Ilex1dx/cpp/include -Ilex1dx/cpp/src -Ilex1dx/third_party/kmeans1d -Ivendor/boost_sort"
for cfg in ${SAN_CONFIGS:-asan tsan}; do
  case $cfg in
    asan) SAN="-fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer"
          LEAK=1; [[ "$OS" == Darwin ]] && LEAK=0
          export ASAN_OPTIONS=detect_leaks=$LEAK:abort_on_error=1 UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1 ;;
    tsan) SAN="-fsanitize=thread"; export TSAN_OPTIONS=halt_on_error=1:second_deadlock_stack=1 ;;
    *) echo "unknown sanitizer config $cfg" >&2; exit 2 ;;
  esac
  RUN_TESTS="$TESTS"   # Clang's TSan crashes on the pthread_create interposer of test_pool_ctor_fail (seen with Clang 19 on Linux); GCC's TSan runs it
  if [[ $cfg == tsan ]] && "$CXX_BIN" --version | grep -qi clang; then RUN_TESTS="${TESTS/ pool_ctor_fail/}"; fi
  O=out/sanitizers/$cfg; B=work/sanitizers/$cfg; mkdir -p "$O"; : > "$O/summary.txt"
  FL="-std=c++17 -O1 -g -ffp-contract=off -pthread $SAN"
  { date; uname -a; "$CXX_BIN" --version | head -1; echo "FLAGS=$FL"; } > "$O/env.txt"
  build_lib "$B" "$FL" || { echo "BUILD FAIL lib" >> "$O/summary.txt"; BAD=1; continue; }
  PROGS=""
  for t in $RUN_TESTS; do X=""; [[ $t == pool_ctor_fail ]] && X="-ldl"
    "$CXX_BIN" $FL $INC "lex1dx/cpp/tests/test_$t.cpp" "$B/liblex1dx.a" $X -o "$B/test_$t" & PROGS="$PROGS test_$t"; done
  STRESS=""; [[ "${QUICK:-0}" == 1 ]] || { STRESS="stress_refine"; [[ $cfg == asan ]] && STRESS="$STRESS stress_collapse"; }
  for t in $STRESS; do "$CXX_BIN" $FL $INC "lex1dx/cpp/stress/$t.cpp" "$B/liblex1dx.a" -o "$B/$t" & done
  wait
  run1() {   # run1 NAME cmd...
    local name=$1; shift; local s rc=0 n; s=$(date +%s)
    "$@" > "$O/$name.log" 2>&1 || rc=$?
    n=$(grep -c -E "ERROR: (AddressSanitizer|LeakSanitizer)|runtime error:|WARNING: ThreadSanitizer" "$O/$name.log")
    echo "$name exit=$rc wall=$(( $(date +%s) - s ))s sanitizer_reports=$n" | tee -a "$O/summary.txt"
    [[ $rc == 0 && $n == 0 ]] || BAD=1
  }
  for t in edge quality agree review; do   # 8 threads, every parallel path on, minimum parallel size 1
    run1 "test_${t}_t8" env LEX1DX_PAR_THREADS=8 LEX1DX_PAR_SORT=1 LEX1DX_PAR_COLLAPSE=1 LEX1DX_PAR_MISC=1 LEX1DX_PAR_MINPAR=1 "$B/test_$t"
  done
  for t in $RUN_TESTS; do case $t in edge|quality|agree|review) ;; *) run1 "test_$t" "$B/test_$t" ;; esac; done
  for t in $STRESS; do run1 "$t" "$B/$t"; done
  echo DONE >> "$O/summary.txt"
done
exit $BAD
