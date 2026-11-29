#!/usr/bin/env bash
# Print sha256 of the shipped (box-generated) smoke-size files, generate the
# same families/sizes with the local NumPy into work/generated_local/, print
# those hashes, and report match/mismatch. Does not overwrite data/shipped/.
#   bash run/hash_synth.sh
#   bash run/hash_synth.sh --exp 14,16          # default
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
awake_wrap "$SCRIPT_DIR/hash_synth.sh" "$@"
require_tools
EXP="14,16"
if [[ "${1:-}" == "--exp" ]]; then EXP="${2:?}"; fi
SHIP="$PKG/data/shipped"
OUT="$PKG/out/hashes"
GEN="$PKG/work/generated_local"
mkdir -p "$OUT" "$GEN"
write_env "$OUT/env.txt"
{
  echo "shipped_manifest=data/SHIPPED.sha256"
  echo "exp=$EXP"
} >> "$OUT/env.txt"

if [[ ! -f "$PKG/data/SHIPPED.sha256" ]]; then
  echo "error: missing data/SHIPPED.sha256" >&2; exit 2
fi

echo "=== shipped (box, pinned in data/SHIPPED.sha256) ==="
cp "$PKG/data/SHIPPED.sha256" "$OUT/SHIPPED.sha256"
# also hash whatever is actually on disk in data/shipped
: > "$OUT/on_disk_shipped.sha256"
mismatch_ship=0
while read -r fam n digest file; do
  [[ -z "${fam:-}" || "$fam" == \#* ]] && continue
  path="$SHIP/$file"
  if [[ ! -f "$path" ]]; then
    echo "MISSING $file"; mismatch_ship=1; continue
  fi
  got=$(sha256_of "$path")
  echo "$got  $file"
  echo "$got  $file" >> "$OUT/on_disk_shipped.sha256"
  if [[ "$got" != "$digest" ]]; then
    echo "  != pinned $digest"; mismatch_ship=1
  fi
done < <(awk 'NF>=4 && $1 !~ /^#/ {print $1,$2,$3,$4}' "$PKG/data/SHIPPED.sha256")

echo "=== generating local copies with $($PYTHON_BIN -c 'import numpy; print("numpy="+numpy.__version__)' 2>/dev/null || echo numpy=?) ==="
"$PYTHON_BIN" "$PKG/run/gen_synth.py" --exp "$EXP" --out "$GEN"
: > "$OUT/generated_local.sha256"
mismatch_gen=0
echo "=== local vs shipped ==="
while read -r fam n digest file; do
  [[ -z "${fam:-}" || "$fam" == \#* ]] && continue
  g="$GEN/$file"
  if [[ ! -f "$g" ]]; then echo "LOCAL_MISSING $file"; mismatch_gen=1; continue; fi
  got=$(sha256_of "$g")
  echo "$got  $file" | tee -a "$OUT/generated_local.sha256"
  if [[ "$got" == "$digest" ]]; then
    echo "  MATCH shipped"
  else
    echo "  DIFFER from shipped $digest"
    mismatch_gen=1
  fi
done < <(awk 'NF>=4 && $1 !~ /^#/ {print $1,$2,$3,$4}' "$PKG/data/SHIPPED.sha256")

# Also hash optional empirical prefixes if present (they are already files, not generated).
: > "$OUT/empirical.sha256"
for f in audio_prefix_n65536.f64 gpt2_h17_prefix_n65536.f64; do
  if [[ -f "$PKG/data/$f" ]]; then
    echo "$(sha256_of "$PKG/data/$f")  $f" | tee -a "$OUT/empirical.sha256"
  fi
done

if [[ $mismatch_ship -ne 0 ]]; then
  echo "HASH_SYNTH FAIL (shipped files do not match data/SHIPPED.sha256)"
  exit 1
fi
if [[ $mismatch_gen -eq 0 ]]; then
  echo "HASH_SYNTH MATCH: local generator bit-identical to shipped box files"
else
  echo "HASH_SYNTH DIFFER: local generator produced different bytes than the shipped box files"
  echo "This is the expected outcome if NumPy/libm (exp/log) differs from the box (numpy 2.5.5, glibc)."
  echo "Use the shipped files (data/shipped/) for the cross-platform identity run."
fi
# A local/shipped difference is a RESULT, not a pack failure.
exit 0
