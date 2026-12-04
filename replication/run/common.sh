# Shared helpers. Source from the pack's run/*.sh after setting SCRIPT_DIR.
# Expects to be sourced, not executed.
# shellcheck disable=SC2034
PKG="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PKG"
LEX_COMMIT=5ce6ecc084588ed271a5cda3ff0a41bea5882019   # lex1dx v0.1.5; patches/ turns that release into the library in lex1dx/
LIB_COMMIT=b5ae34f944d92e06e4cff32bd6863882d8292b2e   # the library in lex1dx/ (dev-0.2.0-on-0.1.7)
PATCH_FILE="$PKG/patches/lex1dx_0.2.0_vs_0.1.5.patch"
export OMP_NUM_THREADS=1
export OMP_DYNAMIC=FALSE

sha256_of() {
  if command -v sha256sum >/dev/null; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

find_python() {
  if [[ -n "${PYTHON:-}" ]] && command -v "$PYTHON" >/dev/null; then command -v "$PYTHON"; return 0; fi
  local p
  for p in python3 python3.13 python3.12 python3.11 python3.10 python; do
    if command -v "$p" >/dev/null; then command -v "$p"; return 0; fi
  done
  return 1
}

find_cxx() {
  if [[ -n "${CXX:-}" ]] && command -v "$CXX" >/dev/null; then command -v "$CXX"; return 0; fi
  local c
  for c in c++ clang++ g++ /usr/bin/c++ /usr/bin/clang++; do
    if command -v "$c" >/dev/null; then command -v "$c"; return 0; fi
  done
  return 1
}

awake_wrap() {
  local script="$1"; shift
  if [[ "$(uname)" == "Darwin" && -z "${LEX_AWAKE:-}" ]] && command -v caffeinate >/dev/null; then
    export LEX_AWAKE="caffeinate -dims ($(basename "$script"))"
    exec caffeinate -dims bash "$script" "$@"
  fi
  if [[ "$(uname)" == "Linux" && -z "${LEX_AWAKE:-}" ]]; then
    export LEX_AWAKE="none (Linux; no caffeinate)"
  fi
}

require_tools() {
  if [[ ! -f "$PKG/lex1dx/cpp/src/lex1dx.cpp" ]]; then
    echo "error: missing lex1dx sources" >&2; exit 2
  fi
  if [[ ! -f "$PATCH_FILE" ]]; then
    echo "error: missing $PATCH_FILE" >&2; exit 2
  fi
  PATCH_SHA=$(sha256_of "$PATCH_FILE")
  if ! PYTHON_BIN=$(find_python); then
    echo "error: no Python found" >&2; exit 2
  fi
  if [[ -n "${PACK_GENERATOR_DEFAULT:-}" ]]; then CXX_BIN="cmake-default"; return 0; fi   # CI on Windows: CMake picks MSVC
  if ! CXX_BIN=$(find_cxx); then
    echo "error: no C++ compiler found" >&2; exit 2
  fi
}

write_env() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  {
    echo "pack=$(basename "$PKG")"
    echo "library=lex1dx dev-0.2.0-on-0.1.7, commit $LIB_COMMIT; lex1dx/ is the library as built (v0.1.5 commit $LEX_COMMIT plus patches/)"
    echo "lex1dx_cpp_sha256=$(sha256_of "$PKG/lex1dx/cpp/src/lex1dx.cpp")"
    echo "par_hpp_sha256=$(sha256_of "$PKG/lex1dx/cpp/src/par.hpp")"
    echo "has_weighted_guard=$(grep -c check_weighted_range "$PKG/lex1dx/cpp/src/lex1dx.cpp")"
    echo "lex1dx_commit=$LIB_COMMIT"
    echo "lex1dx_base_commit=$LEX_COMMIT"
    echo "patch_file=patches/lex1dx_0.2.0_vs_0.1.5.patch"
    echo "patch_sha256=$PATCH_SHA"
    echo "date=$(date)"
    echo "uname=$(uname -a)"
    if [[ "$(uname)" == "Darwin" ]] && command -v sw_vers >/dev/null; then sw_vers; fi
    echo "python=$PYTHON_BIN"
    "$PYTHON_BIN" --version 2>&1 | sed 's/^/python_version=/'
    "$PYTHON_BIN" -c 'import numpy; print("numpy="+numpy.__version__)' 2>/dev/null || echo "numpy=(none)"
    echo "cxx=$CXX_BIN"
    if [[ "$CXX_BIN" != cmake-default ]]; then "$CXX_BIN" --version 2>&1 | sed 's/^/cxx_version=/'; fi
    if command -v cmake >/dev/null; then cmake --version 2>&1 | head -1 | sed 's/^/cmake=/'; else echo "cmake=(none)"; fi
    echo "awake=${LEX_AWAKE:-}"
    echo "omp_num_threads=${OMP_NUM_THREADS}"
    echo "cwd=$PKG"
    echo "nproc=$(getconf _NPROCESSORS_ONLN 2>/dev/null || true)"
    echo "cores_used=$(cores)"
  } > "$dest"
}

find_bin() {
  local name="$1"
  local BUILD="$PKG/build"
  if [[ -x "$BUILD/$name" ]]; then echo "$BUILD/$name"; return 0; fi
  if [[ -x "$BUILD/Release/$name" ]]; then echo "$BUILD/Release/$name"; return 0; fi
  if [[ -f "$BUILD/Release/$name.exe" ]]; then echo "$BUILD/Release/$name.exe"; return 0; fi
  if [[ -f "$BUILD/$name.exe" ]]; then echo "$BUILD/$name.exe"; return 0; fi
  return 1
}

build_pack() {
  mkdir -p "$PKG/build" "$PKG/out" "$PKG/work"
  local BUILD="$PKG/build"
  echo "building pack binaries ..."
  if command -v cmake >/dev/null; then
    local cc=(-DCMAKE_CXX_COMPILER="$CXX_BIN") tg=() t
    if [[ "$CXX_BIN" == cmake-default ]]; then cc=(); fi
    for t in ${PACK_TARGETS:-}; do tg+=(--target "$t"); done
    cmake -S "$PKG" -B "$BUILD" -DCMAKE_BUILD_TYPE=Release ${cc[@]+"${cc[@]}"} > "$PKG/out/build.log" 2>&1 \
      && cmake --build "$BUILD" --config Release -j 4 ${tg[@]+"${tg[@]}"} >> "$PKG/out/build.log" 2>&1 \
      || { echo "error: build failed; see out/build.log" >&2; exit 2; }
  else
    echo "error: the build needs CMake 3.21 or later (for example: brew install cmake)" >&2; exit 2
  fi
  for b in ${PACK_TARGETS:-scale_cell e2e_cell timer_check controls_cell controls_relaxed timing_cell timing_relaxed bw_tax_cell f32_to_f64 txt_to_f64}; do
    if ! find_bin "$b" >/dev/null; then
      echo "error: failed to build $b" >&2; exit 2
    fi
  done
}

cores() { echo "${CORES:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)}"; }   # CORES=n overrides the detected core count (dry runs on a smaller machine)
thread_list() {   # bandwidth step: 1 2 4 8 12 16, those up to the core count
  local hw; hw=$(cores)
  local list="${THREADS:-1 2 4 8 12 16}" out="" t
  for t in $list; do (( t <= hw )) && out="$out $t"; done
  echo $out
}
bw_run_cell() {   # bw_run_cell LOG KEY_REGEX cmd...   (bw_tax_cell prints a status=ok line itself)
  local log="$1" key="$2"; shift 2
  if [[ -f "$log" ]] && grep -Eq "^$key.*status=ok" "$log"; then return 0; fi
  local line
  if line=$("$@" 2>>"${log%.log}.err"); then
    echo "${CELL_PREFIX:-}$line" >> "$log"; echo "  ${CELL_PREFIX:-}$line" | cut -c1-160
  else
    echo "  FAILED: $*" | tee -a "${log%.log}.err" >&2; return 1
  fi
}

build_lib() {   # build_lib DIR "FLAGS" [TREE]: static library from TREE (default lex1dx) into DIR/liblex1dx.a
  local d="$1" fl="$2" tree="${3:-lex1dx}" f o objs="" rc=0
  mkdir -p "$d"
  [[ -f "$d/liblex1dx.a" ]] && return 0
  for f in "$tree"/cpp/src/*.cpp "$tree"/third_party/kmeans1d/*.cpp; do
    o="$d/$(basename "$f" .cpp).o"
    "$CXX_BIN" $fl -I"$tree/cpp/include" -I"$tree/cpp/src" -I"$tree/third_party/kmeans1d" -Ivendor/boost_sort -c "$f" -o "$o" & objs="$objs $o"
  done
  for f in $(jobs -p); do wait "$f" || rc=1; done
  [[ $rc == 0 ]] && ar rcs "$d/liblex1dx.a" $objs
}
