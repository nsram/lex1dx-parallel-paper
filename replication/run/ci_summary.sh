#!/usr/bin/env bash
# One-row summary of an identity run, for the CI workflow: runner, OS, architecture, compiler and version,
# floating-point flags, long double format (sizeof, LDBL_MANT_DIG), cells compared and mismatches against
# local one thread and against data/box_reference.csv. Also writes out/ci_fp_env.txt.
# usage: bash run/ci_summary.sh RUNNER_LABEL    (after run/identity_shipped.sh)
# Writes out/ci_summary.tsv (header + one row) and out/ci_summary.md, and prints the Markdown.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."
label="${1:-local}"
S=out/identity_shipped/summary.md
num() { local v; v=$(tr -d '\r' < "$S" 2>/dev/null | sed -n "s/^$1 \([0-9][0-9]*\)\.$/\1/p" | head -1); echo "${v:-NA}"; }
cid=NA; cver=NA
f=$(ls build/CMakeFiles/*/CMakeCXXCompiler.cmake 2>/dev/null | head -1)
if [[ -n "$f" ]]; then
  cid=$(tr -d '\r' < "$f" | sed -n 's/^set(CMAKE_CXX_COMPILER_ID "\(.*\)")$/\1/p' | head -1)
  cver=$(tr -d '\r' < "$f" | sed -n 's/^set(CMAKE_CXX_COMPILER_VERSION "\(.*\)")$/\1/p' | head -1)
fi
cells=$(num "Compared cells:"); bad1=$(num "Mismatches vs local threads=1:"); badr=$(num "Mismatches vs box reference:")
miss=$(num "Compared groups missing from box reference:")
result=FAIL; [[ -f out/identity_shipped/PASS ]] && result=PASS
fpe=""; for b in build/fp_env build/Release/fp_env build/fp_env.exe build/Release/fp_env.exe; do [[ -f "$b" ]] && { fpe="$b"; break; }; done
envtxt=""; [[ -n "$fpe" ]] && envtxt=$("$fpe" | tr -d '\r')
kv() { local v; v=$(printf '%s\n' "$envtxt" | sed -n "s/^$1=//p" | head -1); echo "${v:-NA}"; }
ldsz=$(kv sizeof_long_double); ldmant=$(kv LDBL_MANT_DIG); fma=$(kv FP_FAST_FMA_macro)
ff=$(ls build/fp_flags_*.txt 2>/dev/null | head -1)
fl() { local v; v=$([[ -n "$ff" ]] && tr -d '\r' < "$ff" | sed -n "s/^$1=//p" | head -1 | sed 's/;/ /g; s/  */ /g; s/^ //; s/ $//'); echo "${v:-none}"; }
fpflags="lib: $(fl lex1dx_options); cell: $(fl scale_cell_options); cxx: $(fl CMAKE_CXX_FLAGS) $(fl config_flags)"
mkdir -p out; { [[ -n "$ff" ]] && cat "$ff"; printf '%s\n' "$envtxt"; } > out/ci_fp_env.txt
mkdir -p out
printf 'runner\tos\tarch\tcompiler\tcompiler_version\tfp_flags\tsizeof_long_double\tLDBL_MANT_DIG\tFP_FAST_FMA_macro\tcells_compared\tmismatches_vs_one_thread\tmismatches_vs_reference\tmissing_from_reference\tresult\tcommit\tdate_utc\n' > out/ci_summary.tsv
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$label" "$(uname -s)" "$(uname -m)" "$cid" "$cver" "$fpflags" "$ldsz" "$ldmant" "$fma" "$cells" "$bad1" "$badr" "$miss" "$result" \
  "${GITHUB_SHA:-local}" "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" >> out/ci_summary.tsv
"${PYTHON_BIN:-python3}" - out/ci_summary.tsv > out/ci_summary.md <<'PY'
import sys
rows = [l.rstrip("\n").split("\t") for l in open(sys.argv[1])]
print("| " + " | ".join(rows[0]) + " |"); print("|" + "---|" * len(rows[0]))
for r in rows[1:]: print("| " + " | ".join(r) + " |")
PY
cat out/ci_summary.md
[[ $result == PASS ]]
