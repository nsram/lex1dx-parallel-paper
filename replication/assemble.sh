#!/usr/bin/env bash
# Source check for the replication package. From the replication/ folder:  bash assemble.sh
# 1. Every copy of lex1dx.cpp and par.hpp in the package is byte-identical (cmp) to lex1dx/cpp/src/.
# 2. Those two files, and the patch, match the SHA-256 values recorded in MANIFEST.sha256.
# Exits non-zero on any difference. Changes nothing.
set -euo pipefail
cd "$(dirname "$0")"
sha() { if command -v sha256sum >/dev/null; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi; }
bad=0; n=0
for f in lex1dx.cpp par.hpp; do
  ref="lex1dx/cpp/src/$f"
  while IFS= read -r c; do
    n=$((n + 1))
    if cmp -s "$c" "$ref"; then echo "same   $c"; else echo "DIFFER $c (vs $ref)"; bad=1; fi
  done < <(find . -path ./build -prune -o -path ./work -prune -o -path ./out -prune -o -type f -name "$f" -print | sort)
done
while read -r want path; do
  [[ -z "$want" || "$want" == \#* ]] && continue
  got=$(sha "$path")
  if [[ "$got" == "$want" ]]; then echo "sha256 ok  $path"; else echo "sha256 BAD $path ($got, expected $want)"; bad=1; fi
done < MANIFEST.sha256
if (( bad )); then echo "assemble: FAIL"; exit 1; fi
echo "assemble: PASS ($n copies compared)"
