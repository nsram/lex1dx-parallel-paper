#!/usr/bin/env bash
# Replication driver: every timed or checked step of the paper, on the lex1dx library in lex1dx/.
# From the replication/ folder:   bash run/final.sh
# Sixteen named steps. STEPS="sweep bigthr ..." runs only the named steps, in the order given.
# A step that finished writes out/STEP_DONE/NAME (NAME.quick for QUICK=1) and is skipped on a later run.
# sweep, bigthr and real are not marked finished while a real input is missing, so a later run with the inputs adds them. FORCE=1 reruns the selected steps:
# their earlier output folders move to out/_prev/ first. Inside a step, finished cells are skipped after an interruption.
# Every step run appends one row to out/manifest.tsv (step, status, start, end, command, outputs).
#   identity  cross-platform identity on the shipped inputs (240 cells vs the Linux reference) and the input hashes (run/identity_shipped.sh, run/hash_synth.sh)
#   sweep   serial sweep: 27 inputs (3 families x 2^16..2^23, audio, GPT-2 h17, h35) x k=64,256,512: sort, exact Wilber, Tuned, Sig5
#           (serial table, REE table, Wilber times and ratios, serial peak memory)         run/scaling_run.py --serial
#   bigthr  nine large inputs, k=256, Tuned and Sig5 at 1,2,4,8,max threads (Table 4 phases, thread speedups, memory)
#   real    repeated-call protocol (3 sessions x REPS calls, even sessions reversed) on audio, h17, h35: Sig5 and Tuned at 1 and 8 threads,
#           audio also at 16 (the nine-input headline range, the audio Collapse 8-vs-16 spread)
#   e2e     unsorted whole calls, 3 families, 2^14..2^23, std::sort vs parallel sort (Table 5)    run/e2e.sh --small --large
#   timer   clock resolution (timer_check)
#   bwtax   triad bandwidth, Tuned/Sig5 phase sweeps and the standalone ordered passes (3 sweeps)
#   controls  Boost.Sort-at-1-thread and Wilber controls, relaxed-vs-stock Tuned fit at 1,2,4,8,16 threads
#   collapse  Collapse stock path vs compact path, Tuned and Sig5, 1..16 threads (Table 6)
#   spread  six synthetic inputs (2^22, 2^23; uniform, normal, lognormal), Sig5 and Tuned at 1, 8 (and 16) threads, 3 sessions x REPS calls:
#           headline speedup range, Collapse split, stock-vs-relaxed fit at 8 and 16 threads, guard loops, Wilber DP
#   fma     FP-contraction check with this machine's compiler (instruction counts, bit identity)
#   stress  stress set, targeted tests, proof models (Table 2)
#   ctest   the library's CMake test suite (run/ctest.sh)
#   sanitizers  ASan+UBSan and TSan runs of the tests and two stress programs (run/sanitizers.sh)
#   guard_pool  pool floating-point mode, inputs near DBL_MAX and the weighted guard against the recorded outputs (run/guard_pool.sh)
#   vs_serial   public-API comparison with serial lex1dx 0.1.5 on 800 cases (run/vs_serial.sh)
# Real inputs (audio, GPT-2) are read from data/ (or REAL_DIR=path): dharini-abhogi.txt or .txt.gz, and the two
# gpt2-large_h17_attn_c_attn_weight.f32le / gpt2-large_h35_mlp_c_proj_weight.f32le files. Nothing is downloaded.
# Environment: STEPS, FORCE=1, SESSIONS=3, REPS=5, QUICK=1 (dry-run sizes: tiny sweep, 1 session, 1 sweep, test subset),
#              CORES=n (override the detected core count, for a dry run on a smaller machine; the Mac needs no setting)
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
awake_wrap "$SCRIPT_DIR/final.sh" "$@"
require_tools
mkdir -p out work
[[ -f out/manifest.tsv ]] || printf 'step\tstatus\tstart\tend\tcommand\toutputs\n' > out/manifest.tsv
T=out/timeline.txt
stamp() { echo "$1 $(date '+%Y-%m-%d %H:%M:%S %Z') epoch=$(date +%s)" | tee -a "$T"; }
FAILS=0
ALL_STEPS="identity sweep bigthr real e2e timer bwtax controls collapse spread fma stress ctest sanitizers guard_pool vs_serial"
step_outputs() {   # output files and folders of a step, relative to the replication folder
  case "$1" in
    identity) echo "out/identity_shipped out/hashes out/identity_run.log out/hash_run.log out/synth_local.sha256" ;;
    sweep|bigthr) echo "out/scaling" ;;          # both steps write out/scaling/runs.csv
    fma) echo "out/fma out/fma_run.log" ;;
    *) echo "out/$1" ;;
  esac
}
have_real() {   # all three real inputs present (data/ or REAL_DIR), or already converted in work/
  local d="${REAL_DIR:-data}"
  { [[ -f "$d/dharini-abhogi.txt" || -f "$d/dharini-abhogi.txt.gz" ]] || [[ -f work/audio.f64 ]]; } &&
  { [[ -f "$d/gpt2-large_h17_attn_c_attn_weight.f32le" ]] || [[ -f work/h17_c_attn.f64 ]]; } &&
  { [[ -f "$d/gpt2-large_h35_mlp_c_proj_weight.f32le" ]] || [[ -f work/h35_c_proj.f64 ]]; }
}
step_command() {
  case "$1" in
    identity) echo "bash run/hash_synth.sh; bash run/identity_shipped.sh" ;;
    sweep) echo "python3 run/scaling_run.py --serial" ;;
    bigthr) echo "python3 run/scaling_run.py --big-threads" ;;
    e2e) echo "bash run/e2e.sh --small --large" ;;
    fma) echo "bash run/fma.sh" ;;
    stress) echo "bash run/stress.sh" ;;
    ctest) echo "bash run/ctest.sh" ;;
    sanitizers) echo "bash run/sanitizers.sh" ;;
    guard_pool) echo "bash run/guard_pool.sh" ;;
    vs_serial) echo "bash run/vs_serial.sh" ;;
    *) echo "do_$1 in run/final.sh" ;;
  esac
}
force_step() {   # FORCE=1: move the step's earlier output aside and clear the markers of every step that shares it
  local name="$1" o s2 o2 ts; ts=$(date +%Y%m%d_%H%M%S)
  for o in $(step_outputs "$name"); do
    [[ -e "$o" ]] || continue
    mkdir -p out/_prev; mv "$o" "out/_prev/$(basename "$o").$ts"
    for s2 in $ALL_STEPS; do for o2 in $(step_outputs "$s2"); do [[ "$o2" == "$o" ]] && rm -f "out/STEP_DONE/$s2" "out/STEP_DONE/$s2.quick"; done; done
  done
  rm -f "out/STEP_DONE/$name" "out/STEP_DONE/$name.quick"
}
step() {
  local name="$1"; shift; local t0 status
  if [[ "$FORCE" == 1 ]]; then force_step "$name"; fi
  local mark="out/STEP_DONE/$name"; [[ "$QUICK" == 1 ]] && mark="$mark.quick"   # dry-run markers never stand in for a full run
  if [[ -f "$mark" ]]; then
    echo "$name: finished earlier ($(cat "$mark")); skipped. FORCE=1 reruns it."
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" skipped "-" "-" "$(step_command "$name")" "$(step_outputs "$name")" >> out/manifest.tsv
    return 0
  fi
  t0=$(date '+%Y-%m-%dT%H:%M:%S%z'); stamp "${name}_start"
  if "$@"; then
    stamp "${name}_end"; status=ok
    if [[ " sweep bigthr real " == *" $name "* ]] && ! have_real; then
      status=ok_without_real_inputs
      echo "$name: real inputs missing, so the step is not marked finished; a later run with them adds only the missing cells"
    else
      mkdir -p out/STEP_DONE; date '+%Y-%m-%dT%H:%M:%S%z' > "$mark"
    fi
  else
    stamp "${name}_FAILED"; status=FAILED; FAILS=$((FAILS + 1))
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$status" "$t0" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$(step_command "$name")" "$(step_outputs "$name")" >> out/manifest.tsv
}
STEPS=${STEPS:-$ALL_STEPS}; FORCE=${FORCE:-0}
for st in $STEPS; do [[ " $ALL_STEPS " == *" $st "* ]] || { echo "error: unknown step $st (steps: $ALL_STEPS)" >&2; exit 2; }; done
QUICK=${QUICK:-0}; SESSIONS=${SESSIONS:-3}; REPS=${REPS:-5}; K=256
if [[ "$QUICK" == 1 ]]; then SESSIONS=1; REPS=1; SM="--smoke"; export SWEEPS=1 STRESS_TESTS="test_pool_ex test_prof_isolation test_weighted_guard" PROOFS=0; else SM=""; fi
stamp all_start
echo "steps: $STEPS   force=$FORCE quick=$QUICK"
build_pack
bash assemble.sh > out/assemble.log 2>&1 || { echo "error: source check failed; see out/assemble.log" >&2; exit 2; }
write_env out/env.txt
echo "steps=$STEPS force=$FORCE quick=$QUICK sessions=$SESSIONS reps=$REPS real_dir=${REAL_DIR:-data}" >> out/env.txt
CELL=$(find_bin timing_cell); RELAXED=$(find_bin controls_relaxed); CTRL=$(find_bin controls_cell); BW=$(find_bin bw_tax_cell)
HW=$(cores)
T8=8; (( HW < 8 )) && T8=$HW
T16=""; (( HW >= 16 )) && T16=16
export PYTHON_BIN

cell() {   # cell LOG KEY cmd...   (resumable; appends "KEY line" when the cell reports status=ok)
  local log="$1" key="$2"; shift 2
  mkdir -p "$(dirname "$log")"
  if [[ -f "$log" ]] && grep -Fq "$key " "$log"; then return 0; fi
  local line
  if line=$("$@" 2>>"${log%.log}.err" | grep -E 'status=' | tail -1) && [[ "$line" == *status=ok* ]]; then
    echo "$key $line" >> "$log"; echo "  $key $(echo "$line" | cut -c1-110)"
  else
    echo "  FAILED: $key :: $line" | tee -a "${log%.log}.err" >&2; return 1
  fi
}
ensure_uniform() {   # work/synth/uniform_n8388608.f64 and its sorted copy (also made by the sweep)
  if [[ ! -f work/synth/uniform_n8388608.f64 ]]; then "$PYTHON_BIN" run/gen_synth.py --exp 23 --families uniform --out work/synth --no-write-manifest > /dev/null; fi
  if [[ ! -f work/uniform_n8388608.sorted.f64 ]]; then
    "$PYTHON_BIN" -c "import numpy as np,sys; np.sort(np.fromfile(sys.argv[1],dtype='<f8')).astype('<f8').tofile(sys.argv[2])" work/synth/uniform_n8388608.f64 work/uniform_n8388608.sorted.f64.tmp
    mv work/uniform_n8388608.sorted.f64.tmp work/uniform_n8388608.sorted.f64
  fi
  { echo "raw_sha256=$(sha256_of work/synth/uniform_n8388608.f64)"; echo "box_raw_sha256=$(awk '$1=="uniform_n8388608" {print $2}' data/box_pins.txt)"; } > out/input_uniform.txt
}

do_sweep()  { "$PYTHON_BIN" run/scaling_run.py --serial $SM; }
do_bigthr() { "$PYTHON_BIN" run/scaling_run.py --big-threads $SM; }

do_real() {
  local s rc=0 f m t specs=() REALS=()
  for f in audio h17_c_attn h35_c_proj; do [[ -f work/$f.sorted.f64 ]] && REALS+=("$f"); done
  if [[ ${#REALS[@]} -eq 0 ]]; then echo "no real input prepared (not found in ${REAL_DIR:-data}); step skipped"; return 0; fi
  for (( s = 1; s <= SESSIONS; s++ )); do
    specs=()
    for f in "${REALS[@]}"; do for m in sig5 tuned; do
      for t in 1 $T8; do specs+=("s=$s in=$f m=$m t=$t|$f|$m|$t"); done
      if [[ "$f" == audio && -n "$T16" ]]; then specs+=("s=$s in=$f m=$m t=$T16|$f|$m|$T16"); fi
    done; done
    local n=${#specs[@]} i idx sp key
    for (( i = 0; i < n; i++ )); do
      if (( s % 2 )); then idx=$i; else idx=$((n - 1 - i)); fi
      sp="${specs[$idx]}"; key="${sp%%|*}"; IFS='|' read -r _ f m t <<< "$sp"
      cell out/real/cells.log "$key" "$CELL" rep "work/$f.sorted.f64" "$m" $K "$t" "$REPS" auto || rc=1
    done
  done
  return $rc
}
do_e2e() { bash run/e2e.sh --small --large; }   # small shipped inputs and the six 2^22/2^23 inputs (Table 5, the e2e identity rows)
do_timer() { mkdir -p out/timer; "$(find_bin timer_check)" | tee out/timer/timer.log; grep -q 'TIMER status=ok' out/timer/timer.log; }
do_bwtax() {
  ensure_uniform
  local N=8388608 SORTED=work/uniform_n8388608.sorted.f64 sweeps=${SWEEPS:-3} s m t rc=0
  mkdir -p out/bwtax/stream out/bwtax/phases out/bwtax/tax
  for s in $(seq 1 "$sweeps"); do for t in $(thread_list); do
    CELL_PREFIX="sweep=$s " bw_run_cell out/bwtax/stream/cells.log "sweep=$s STREAM log2n=25 n=[0-9]+ threads=$t " "$BW" stream 25 "$t" 10 || rc=1
  done; done
  for s in $(seq 1 "$sweeps"); do for m in tuned sig5; do for t in $(thread_list); do
    CELL_PREFIX="sweep=$s " bw_run_cell out/bwtax/phases/cells.log "sweep=$s PHASES n=$N method=$m k=$K threads=$t " "$BW" phases "$SORTED" "$m" $K "$t" 3 || rc=1
  done; done; done
  for s in $(seq 1 "$sweeps"); do for t in $(thread_list); do
    CELL_PREFIX="sweep=$s " bw_run_cell out/bwtax/tax/cells.log "sweep=$s TAX n=$N threads=$t " "$BW" tax "$SORTED" "$t" 5 || rc=1
  done; done
  return $rc
}
do_controls() {
  ensure_uniform
  local RAW=work/synth/uniform_n8388608.f64 SORTED=work/uniform_n8388608.sorted.f64 rc=0 m t s THRS="" tt
  for tt in 1 2 4 8 16; do (( tt <= HW )) && THRS="$THRS $tt"; done
  local R3=3; [[ "$QUICK" == 1 ]] && R3=1
  mkdir -p out/controls
  for m in sig5 tuned; do for t in 1 $T8; do for s in std boost; do
    cell out/controls/e2e.log "m=$m t=$t s=$s" "$CTRL" e2e "$RAW" "$m" $K "$t" "$R3" "$s" || rc=1
  done; done; done
  cell out/controls/wilber.log "t=1 s=std" "$CTRL" wilber "$RAW" $K 1 1 std || rc=1
  cell out/controls/wilber.log "t=$T8 s=boost" "$CTRL" wilber "$RAW" $K "$T8" 1 boost || rc=1
  for s in $(seq 1 "$SESSIONS"); do for t in $THRS; do
    if (( s % 2 )); then
      cell out/controls/fit.log "s=$s t=$t v=stock" "$CTRL" fit "$SORTED" $K "$t" "$R3" || rc=1
      cell out/controls/fit.log "s=$s t=$t v=relaxed" "$RELAXED" fit "$SORTED" $K "$t" "$R3" || rc=1
    else
      cell out/controls/fit.log "s=$s t=$t v=relaxed" "$RELAXED" fit "$SORTED" $K "$t" "$R3" || rc=1
      cell out/controls/fit.log "s=$s t=$t v=stock" "$CTRL" fit "$SORTED" $K "$t" "$R3" || rc=1
    fi
  done; done
  return $rc
}
do_identity() {
  local rc=0
  bash run/hash_synth.sh > out/hash_run.log 2>&1 || rc=$?; tail -1 out/hash_run.log
  THRS="${ID_THRS:-1 2 4 8 max}" bash run/identity_shipped.sh > out/identity_run.log 2>&1 || rc=$?; tail -1 out/identity_run.log
  return $rc
}
do_collapse() {
  ensure_uniform
  local SORTED=work/uniform_n8388608.sorted.f64 rc=0 m t c THR="" tt R3=3
  [[ "$QUICK" == 1 ]] && R3=1
  for tt in 1 2 4 8 16; do (( tt <= HW )) && THR="$THR $tt"; done
  mkdir -p out/collapse
  for m in tuned sig5; do for t in $THR; do for c in stock par; do
    cell out/collapse/cells.log "m=$m t=$t c=$c" "$CTRL" phases "$SORTED" "$m" $K "$t" "$R3" "$c" || rc=1
  done; done; done
  return $rc
}
SPREAD_INPUTS="uniform_n4194304 uniform_n8388608 normal_n4194304 normal_n8388608 lognormal_n4194304 lognormal_n8388608"
spread_prepare() {
  local e f
  for e in 22 23; do
    if [[ $(ls work/synth/*_n$((1 << e)).f64 2>/dev/null | wc -l) -lt 3 ]]; then "$PYTHON_BIN" run/gen_synth.py --exp $e --out work/synth --no-write-manifest > /dev/null; fi
  done
  mkdir -p out/spread; : > out/spread/input.txt
  for f in $SPREAD_INPUTS; do
    if [[ ! -f work/$f.sorted.f64 ]]; then
      "$PYTHON_BIN" -c "import numpy as np,sys; np.sort(np.fromfile(sys.argv[1],dtype='<f8')).astype('<f8').tofile(sys.argv[2])" work/synth/$f.f64 work/$f.sorted.f64.tmp
      mv work/$f.sorted.f64.tmp work/$f.sorted.f64
    fi
    local pin got; pin=$(awk -v f="$f" '$1==f {print $2}' data/box_pins.txt); got=$(sha256_of work/synth/$f.f64)
    echo "$f raw_sha256=$got box_pin=$pin match=$([[ "$pin" == "$got" ]] && echo yes || echo no)" >> out/spread/input.txt
  done
}
spread_session() {
  local s="$1" rc=0 specs=() f m t U=uniform_n8388608
  local TREL; TREL=$(find_bin timing_relaxed)
  local T8R="$T8" T16R="$T16" tt
  for f in $SPREAD_INPUTS; do for m in sig5 tuned; do for t in 1 $T8R; do
    specs+=("head|s=$s in=$f m=$m t=$t|$CELL rep work/$f.sorted.f64 $m $K $t $REPS auto")
  done; done; done
  for m in sig5 tuned; do for t in $T16R; do
    specs+=("head|s=$s in=$U m=$m t=$t|$CELL rep work/$U.sorted.f64 $m $K $t $REPS auto")
  done; done
  specs+=("coll|s=$s c=stock t=1|$CELL rep work/$U.sorted.f64 tuned $K 1 $REPS stock")
  specs+=("coll|s=$s c=par t=1|$CELL rep work/$U.sorted.f64 tuned $K 1 $REPS par")
  for t in $T8R $T16R; do specs+=("coll|s=$s c=par t=$t|$CELL rep work/$U.sorted.f64 tuned $K $t $REPS par"); done
  for t in $T8R $T16R; do
    specs+=("ctrl|s=$s v=stock t=$t|$CELL rep work/$U.sorted.f64 tuned $K $t $REPS auto")
    specs+=("ctrl|s=$s v=relaxed t=$t|$TREL rep work/$U.sorted.f64 tuned $K $t $REPS auto")
  done
  specs+=("guard|s=$s|$CELL guard work/$U.sorted.f64 11")
  specs+=("wilber|s=$s t=1 s=std|$CTRL wilber work/synth/$U.f64 $K 1 1 std")
  specs+=("wilber|s=$s t=$T8 s=boost|$CTRL wilber work/synth/$U.f64 $K $T8 1 boost")
  local n=${#specs[@]} i idx sp d key cmd
  for (( i = 0; i < n; i++ )); do
    if (( s % 2 )); then idx=$i; else idx=$((n - 1 - i)); fi
    sp="${specs[$idx]}"; d="${sp%%|*}"; sp="${sp#*|}"; key="${sp%%|*}"; cmd="${sp#*|}"
    cell "out/spread/$d/cells.log" "$key" $cmd || rc=1   # unquoted on purpose: no path contains a space
  done
  return $rc
}
do_spread() { local rc=0 s; spread_prepare; for (( s = 1; s <= SESSIONS; s++ )); do echo "spread session $s of $SESSIONS"; spread_session "$s" || rc=1; done; return $rc; }
do_fma() { local rc=0; bash run/fma.sh > out/fma_run.log 2>&1 || rc=$?; tail -5 out/fma_run.log; return $rc; }
do_stress() { bash run/stress.sh; }
do_ctest() { bash run/ctest.sh; }
do_sanitizers() { QUICK=$QUICK bash run/sanitizers.sh; }
do_guard_pool() { bash run/guard_pool.sh; }
do_vs_serial() { bash run/vs_serial.sh; }

for st in $STEPS; do step "$st" "do_$st"; done
"$PYTHON_BIN" run/summarize_final.py out > /dev/null || FAILS=$((FAILS + 1))
stamp all_end
echo "summary: out/summary.md   failures: $FAILS"
echo "done. Step records: out/manifest.tsv"
exit $(( FAILS > 0 ))
