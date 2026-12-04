#!/usr/bin/env bash
# Comprehensive Mac run on lex1dx commit b5ae34f (branch dev-0.2.0-on-0.1.7).
# From the replication/ folder of lex1dx-parallel-paper:
#   bash run/toms_full.sh                          # uses the bundled library in lex1dx/ (checked by assemble.sh)
#   LEX1DX_DIR=../../lex1dx bash run/toms_full.sh  # or a git checkout of the library
# With a git checkout, the tree must be bb6338f9, the tree of b5ae34f.
# The commit hash is printed only; it is not required to match a fixed value.
# Builds Release, runs the bit-identity gate, then the same timing steps as
# run/final.sh so the outputs line up with results/mac_run_20261202/final of the repository,
# then run/collapse_threads.sh for Table 8 (skipped if the identity gate fails).
# Everything is written under out/toms_full/ and then tarred. Relative paths only.
# TOMS_SMOKE=1: short end-to-end dry run (tiny identity + QUICK=1 final.sh and collapse_threads).
# TOMS_ALLOW_TREE=1: continue if the tree does not match (not for the official run).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PKG"

WANT_TREE=bb6338f921c2cc2af68513e71fbff7f6ede47c11
SMOKE="${TOMS_SMOKE:-0}"
ALLOW="${TOMS_ALLOW_TREE:-0}"

sha256_of() {
  if command -v sha256sum >/dev/null; then sha256sum "$1" | awk '{print $1}'
  else shasum -a 256 "$1" | awk '{print $1}'; fi
}

# Keep the machine awake on macOS, same as run/final.sh.
if [[ "$(uname)" == "Darwin" && -z "${LEX_AWAKE:-}" ]] && command -v caffeinate >/dev/null; then
  export LEX_AWAKE="caffeinate -dims (toms_full.sh)"
  exec caffeinate -dims bash "$SCRIPT_DIR/toms_full.sh" "$@"
fi
export LEX_AWAKE="${LEX_AWAKE:-none}"

resolve_lex() {
  local c
  if [[ -n "${LEX1DX_DIR:-}" ]]; then echo "$LEX1DX_DIR"; return 0; fi
  for c in "$PKG/lex1dx" "$PKG/../lex1dx" "$PKG/../../lex1dx"; do
    if [[ -f "$c/cpp/src/lex1dx.cpp" ]]; then echo "$c"; return 0; fi
  done
  return 1
}

if ! LEX1DX_DIR=$(resolve_lex); then
  echo "error: set LEX1DX_DIR to the lex1dx checkout (tree $WANT_TREE)." >&2
  echo "  looked at lex1dx, ../lex1dx and ../../lex1dx relative to replication/." >&2
  exit 2
fi
# Resolve to an absolute path for the symlink; all script paths stay relative.
LEX1DX_DIR="$(cd "$LEX1DX_DIR" && pwd)"
if [[ ! -f "$LEX1DX_DIR/cpp/src/lex1dx.cpp" ]]; then
  echo "error: $LEX1DX_DIR has no cpp/src/lex1dx.cpp" >&2; exit 2
fi

echo "==== lex1dx checkout ===="
echo "LEX1DX_DIR=$LEX1DX_DIR"
TREE="(not a git checkout)"
COMMIT="(unknown)"
if [[ "$LEX1DX_DIR" != "$PKG/lex1dx" ]] && git -C "$LEX1DX_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  TREE=$(git -C "$LEX1DX_DIR" rev-parse 'HEAD^{tree}')
  COMMIT=$(git -C "$LEX1DX_DIR" log -1 --oneline)
  echo "commit: $COMMIT"
  echo "tree:   $TREE"
  if [[ "$TREE" == "$WANT_TREE" ]]; then
    echo "tree check: MATCH ($WANT_TREE). The commit hash above is whatever you created; it is not checked."
  else
    echo "tree check: DOES NOT MATCH the expected tree $WANT_TREE (lex1dx commit b5ae34f)"
    echo "  (only the tree is required; the commit hash may be new.)"
    if [[ "$ALLOW" == 1 ]]; then
      echo "  TOMS_ALLOW_TREE=1 set; continuing anyway."
    else
      echo "  Refusing to run. Check out lex1dx commit b5ae34f, or set TOMS_ALLOW_TREE=1 to override."
      exit 2
    fi
  fi
elif [[ "$LEX1DX_DIR" == "$PKG/lex1dx" ]]; then
  # The bundled copy has no git history. assemble.sh compares it with the SHA-256 values in MANIFEST.sha256.
  COMMIT="b5ae34f (bundled copy in lex1dx/)"
  TREE="(bundled copy, checked by assemble.sh)"
  echo "bundled library: $LEX1DX_DIR"
  if bash "$PKG/assemble.sh" > /dev/null; then
    echo "bundle check: assemble.sh PASS (lex1dx.cpp and par.hpp match MANIFEST.sha256)"
  else
    echo "bundle check: assemble.sh FAILED; the bundled library does not match MANIFEST.sha256."
    if [[ "$ALLOW" == 1 ]]; then echo "  TOMS_ALLOW_TREE=1 set; continuing anyway."; else exit 2; fi
  fi
else
  echo "warning: $LEX1DX_DIR is not a git checkout; cannot verify the tree."
  if [[ "$ALLOW" == 1 ]]; then
    echo "  TOMS_ALLOW_TREE=1 set; continuing anyway."
  else
    echo "  Refusing to run. Point LEX1DX_DIR at the git checkout, or set TOMS_ALLOW_TREE=1."
    exit 2
  fi
fi

# Stage a private pack root so the vendored lex1dx/ in this checkout is left alone,
# and so run/final.sh's PKG=.../ (parent of run/) is the staged tree.
STAGE="$PKG/work/toms_run"
echo "==== staging $STAGE ===="
rm -rf "$STAGE"
mkdir -p "$STAGE/run" "$STAGE/out" "$STAGE/work" "$STAGE/build"
# Scripts must be real files (not a symlink to this run/) so SCRIPT_DIR/.. is STAGE.
cp -a "$PKG/run/." "$STAGE/run/"
cp -a "$PKG/CMakeLists.txt" "$PKG/assemble.sh" "$PKG/MANIFEST.sha256" "$STAGE/"
[[ -f "$PKG/requirements.txt" ]] && cp -a "$PKG/requirements.txt" "$STAGE/"
for d in bench data vendor patches checks stress proof docs; do
  if [[ -e "$PKG/$d" ]]; then ln -sfn "../../$d" "$STAGE/$d"; fi
done
ln -sfn "$LEX1DX_DIR" "$STAGE/lex1dx"

# assemble.sh checks MANIFEST.sha256 against lex1dx/cpp/src; rewrite for this tree.
{
  echo "# SHA-256 of the lex1dx tree under test, rewritten by run/toms_full.sh."
  printf '%s  lex1dx/cpp/src/lex1dx.cpp\n' "$(sha256_of "$STAGE/lex1dx/cpp/src/lex1dx.cpp")"
  printf '%s  lex1dx/cpp/src/par.hpp\n' "$(sha256_of "$STAGE/lex1dx/cpp/src/par.hpp")"
  awk '/patches\// {print}' "$PKG/MANIFEST.sha256"
} > "$STAGE/MANIFEST.sha256"

STAMP=$(date '+%Y%m%dT%H%M%S')
HOST=$(hostname -s 2>/dev/null || hostname)
DEST="$PKG/out/toms_full"
mkdir -p "$DEST"
{
  echo "toms_full start $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "host=$HOST"
  echo "uname=$(uname -a)"
  echo "LEX1DX_DIR=$LEX1DX_DIR"
  echo "commit=$COMMIT"
  echo "tree=$TREE"
  echo "want_tree=$WANT_TREE"
  echo "smoke=$SMOKE"
  echo "allow_tree=$ALLOW"
  echo "cores=${CORES:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo unknown)}"
} | tee "$DEST/run_header.txt"

t0=$(date +%s)
rc_id=0
rc_fin=0
rc_ct=0
echo "==== identity gate ===="
# Run from STAGE so gen_synth, vendor, and lex1dx resolve as in final.sh.
( cd "$STAGE" && TOMS_SMOKE="$SMOKE" bash run/toms_identity.sh ) || rc_id=$?
mkdir -p "$DEST/identity"
if [[ -d "$STAGE/out/toms_identity" ]]; then cp -a "$STAGE/out/toms_identity/." "$DEST/identity/"; fi
echo "identity_exit=$rc_id" | tee -a "$DEST/run_header.txt"
if [[ "$rc_id" != 0 ]]; then
  echo "identity gate failed; skipping the timing steps. See identity/summary.txt."
else
  echo "==== timing steps (run/final.sh) ===="
  # vs_serial rebuilds serial 0.1.5 by reversing patches/lex1dx_0.2.0_vs_0.1.5.patch, which applies
  # to the library at b5ae34f. When LEX1DX_DIR is a git checkout that holds commit 5ce6ecc (v0.1.5),
  # seed work/vs_serial/lex015 from that commit instead (the hash is LEX_COMMIT in run/common.sh).
  # The two trees are byte-identical for the files the patch covers.
  LEX015_COMMIT=5ce6ecc084588ed271a5cda3ff0a41bea5882019
  if [[ ! -f "$STAGE/work/vs_serial/lex015/cpp/src/lex1dx.cpp" ]]; then
    if git -C "$LEX1DX_DIR" cat-file -t "$LEX015_COMMIT" >/dev/null 2>&1; then
      mkdir -p "$STAGE/work/vs_serial/lex015"
      git -C "$LEX1DX_DIR" archive "$LEX015_COMMIT" | tar -x -C "$STAGE/work/vs_serial/lex015"
      echo "vs_serial: seeded lex1dx 0.1.5 from $LEX015_COMMIT"
    else
      echo "note: $LEX1DX_DIR does not contain $LEX015_COMMIT; vs_serial reverses the 0.2.0-vs-0.1.5 patch instead." | tee -a "$DEST/run_header.txt"
    fi
  fi
  # QUICK=1 under TOMS_SMOKE; otherwise the official full step list, same as final.sh.
  if [[ "$SMOKE" == 1 ]]; then export QUICK=1; fi
  set +e
  ( cd "$STAGE" && bash run/final.sh )
  rc_fin=$?
  set -e
  echo "final_exit=$rc_fin" | tee -a "$DEST/run_header.txt"
  mkdir -p "$DEST/final"
  if [[ -d "$STAGE/out" ]]; then
    # Keep identity outputs only under identity/; copy the rest as the final.sh layout.
    cp -a "$STAGE/out/." "$DEST/final/"
    rm -rf "$DEST/final/toms_identity"
  fi
  # Table 8: not a final.sh step. Same staged tree, after the 16 steps.
  # QUICK=1 is already exported under TOMS_SMOKE=1; collapse_threads.sh honors it.
  echo "==== collapse_threads (Table 8) ===="
  set +e
  ( cd "$STAGE" && bash run/collapse_threads.sh )
  rc_ct=$?
  set -e
  echo "collapse_threads_exit=$rc_ct" | tee -a "$DEST/run_header.txt"
  mkdir -p "$DEST/collapse_threads"
  if [[ -d "$STAGE/out/collapse_threads" ]]; then
    cp -a "$STAGE/out/collapse_threads/." "$DEST/collapse_threads/"
  fi
fi

t1=$(date +%s)
echo "wall_s=$((t1 - t0))" | tee -a "$DEST/run_header.txt"
echo "toms_full end $(date '+%Y-%m-%d %H:%M:%S %Z')" | tee -a "$DEST/run_header.txt"
echo "identity_exit=$rc_id final_exit=$rc_fin collapse_threads_exit=$rc_ct" > "$DEST/EXIT.txt"

# Tarball of out/toms_full only (no work/ or build/).
TAR="$PKG/out/toms_full-${HOST}-${STAMP}.tar.gz"
# Write a short note inside the folder being packed.
cat > "$DEST/README.txt" << NOTE
TOMS comprehensive Mac run. Identity first, then the run/final.sh steps,
then run/collapse_threads.sh (Table 8) into collapse_threads/.
lex1dx tree: $TREE
commit: $COMMIT
Compare timing files under final/ with an earlier run's out/ folder
(same names: scaling/runs.csv, e2e/, spread/, summary.md, ...).
identity_exit=$rc_id final_exit=$rc_fin collapse_threads_exit=$rc_ct
NOTE
tar -czf "$TAR" -C "$PKG/out" toms_full
echo "==== tarball ===="
echo "$TAR"
sha256_of "$TAR" | awk '{print "sha256="$1}'
ls -l "$TAR"

if [[ "$rc_id" != 0 || "$rc_fin" != 0 || "$rc_ct" != 0 ]]; then
  echo "done with failures (identity=$rc_id final=$rc_fin collapse_threads=$rc_ct). Send the tarball anyway."
  exit 1
fi
echo "done. Send the tarball back."
exit 0
