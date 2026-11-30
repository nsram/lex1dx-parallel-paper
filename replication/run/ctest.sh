#!/usr/bin/env bash
# The library's own CMake test suite (Table 3, unit tests). On macOS test_pool_ctor_fail is not built (it needs dlsym(RTLD_NEXT)).
# Output: out/ctest/ (configure, build and ctest logs).
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
require_tools
O=out/ctest; B=work/ctest; mkdir -p "$O"
command -v cmake >/dev/null || { echo "error: the build needs CMake 3.21 or later" >&2; exit 2; }
cmake -S lex1dx -B "$B" -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_COMPILER="$CXX_BIN" -DLEX1DX_BUILD_TESTS=ON \
  -DLEX1DX_BOOST_SORT_INCLUDE="$PWD/vendor/boost_sort" > "$O/configure.log" 2>&1
cmake --build "$B" --config Release -j 4 > "$O/build.log" 2>&1
{ date; uname -a; "$CXX_BIN" --version | head -1; } > "$O/env.txt"
grep -c -E "warning:" "$O/build.log" | sed 's/^/compiler_warnings=/' >> "$O/env.txt" || true
rc=0; (cd "$B" && ctest -C Release --output-on-failure) > "$O/ctest.log" 2>&1 || rc=$?
tail -3 "$O/ctest.log"
exit $rc
