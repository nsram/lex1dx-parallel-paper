#!/usr/bin/env bash
# Public-API comparison of this library against serial lex1dx 0.1.5 (Section 4, Table 2): 800 cases from checks/cmp015.cpp
# (10 shapes x 3 sizes x 5 k x 3 modes x weighted or not). 0.1.5 is rebuilt here by reversing patches/lex1dx_0.2.0_vs_0.1.5.patch.
# Expected: 736 identical lines and 64 cases that 0.1.5 answers and this library rejects with the range-guard error;
# the three thread settings of this library give the same 800 lines. Output: out/vs_serial/.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
require_tools
O=out/vs_serial; B=work/vs_serial; mkdir -p "$O" "$B"
if [[ ! -f "$B/lex015/cpp/src/lex1dx.cpp" ]]; then
  rm -rf "$B/lex015"; cp -R lex1dx "$B/lex015"
  patch -R -s -p1 -d "$B/lex015" < "$PATCH_FILE" || { echo "error: could not reverse the patch" >&2; exit 2; }
fi
FL="-O2 -std=c++17 -ffp-contract=off -pthread"
build_lib "$B/new" "$FL" lex1dx & build_lib "$B/old" "$FL" "$B/lex015" & wait
"$CXX_BIN" $FL -Ilex1dx/cpp/include checks/cmp015.cpp "$B/new/liblex1dx.a" -o "$B/cmp_new" &
"$CXX_BIN" $FL -I"$B/lex015/cpp/include" checks/cmp015.cpp "$B/old/liblex1dx.a" -o "$B/cmp_old" &
wait
{ date; uname -a; "$CXX_BIN" --version | head -1; } > "$O/env.txt"
"$B/cmp_old" > "$O/out_015.txt"
"$B/cmp_new" > "$O/out_new_default.txt"
LEX1DX_PAR_THREADS=1 "$B/cmp_new" > "$O/out_new_t1.txt"
LEX1DX_PAR_THREADS=8 LEX1DX_PAR_SORT=1 LEX1DX_PAR_COLLAPSE=1 LEX1DX_PAR_MISC=1 LEX1DX_PAR_MINPAR=1 "$B/cmp_new" > "$O/out_new_t8.txt"
"$PYTHON_BIN" - "$O" <<'PY' | tee "$O/summary.txt"
import sys, os
o = sys.argv[1]
rd = lambda f: open(os.path.join(o, f)).read().splitlines()
old, new = rd("out_015.txt"), rd("out_new_default.txt")
same = sum(a == b for a, b in zip(old, new))
guard = sum(a != b and "throw:" in b and "range too large" in b and "throw:" not in a for a, b in zip(old, new))
other = len(old) - same - guard
threads_same = rd("out_new_t1.txt") == new == rd("out_new_t8.txt")
ok = len(old) == len(new) == 800 and other == 0 and threads_same
print(f"cases={len(old)} identical={same} guard_rejects={guard} other_differences={other} thread_settings_identical={int(threads_same)} status={'ok' if ok else 'FAILED'}")
sys.exit(0 if ok else 1)
PY
