# Replication pack: run summary

## Steps

| step | seconds | result |
|---|---:|---|
| identity | 13 | ok |
| sweep | 1042 | ok |
| bigthr | 23 | ok |
| real | 25 | ok |
| e2e | 90 | ok |
| timer | 0 | ok |
| bwtax | 24 | ok |
| controls | 81 | ok |
| collapse | 11 | ok |
| spread | 206 | ok |
| fma | 33 | ok |
| stress | 495 | ok |
| ctest | 6 | ok |
| sanitizers | 178 | ok |
| guard_pool | 2 | ok |
| vs_serial | 36 | ok |

## Cell counts (status=ok / all rows)

- real inputs: 42 ok, 0 not ok
- controls: e2e controls: 8 ok, 0 not ok
- controls: wilber: 2 ok, 0 not ok
- controls: fit: 30 ok, 0 not ok
- bwtax: stream: 18 ok, 0 not ok
- bwtax: phases: 36 ok, 0 not ok
- bwtax: tax: 18 ok, 0 not ok
- collapse split: 20 ok, 0 not ok
- spread: head: 78 ok, 0 not ok
- spread: coll: 12 ok, 0 not ok
- spread: ctrl: 12 ok, 0 not ok
- spread: guard: 3 ok, 0 not ok
- spread: wilber: 6 ok, 0 not ok
- identity (cells vs the Linux reference): 240 rows, status counts {'ok': 240}
- scaling (sweep + bigthr): 342 rows, status counts {'ok': 342}
- e2e: 96 rows, status counts {'ok': 96}

## Stress and proof steps

```
stress_sig5 exit=0 wall=177s
stress_cluster exit=0 wall=141s
stress_collapse exit=0 wall=23s
stress_refine exit=0 wall=5s
test_pool_ex exit=0 wall=0s
test_prof_isolation exit=0 wall=1s
test_weighted_guard exit=0 wall=0s
check_flip exit=0 wall=20s
check_compact exit=0 wall=126s
```

## FMA check

```
stock flags="-O3 -DNDEBUG -ffp-contract=off" fma_insns_in_lib=0
fast flags="-O3 -DNDEBUG  -ffp-contract=fast" fma_insns_in_lib=78
nopragma_fast flags="-O3 -DNDEBUG  -ffp-contract=fast" fma_insns_in_lib=78
stock identity_exit=0 cells=96 box_mismatch=0 serial_mismatch=0
fast identity_exit=1 cells=96 box_mismatch=94 serial_mismatch=0
nopragma_fast identity_exit=1 cells=96 box_mismatch=94 serial_mismatch=0
script_failures=0
```

## Timer

```
TIMER clock=std::chrono::steady_clock
TIMER samples=200000 zero_deltas=41141 min_positive_s=4.100e-08 (41.0 ns)
TIMER busy_target_s=0.050 busy_measured_s=0.050000 rel_err=0.000
TIMER sleep_target_s=0.020 sleep_measured_s=0.030009 rel_err=0.500
TIMER status=ok
```

## Synthetic inputs vs the Linux machine (box pins, 2^22 and 2^23 only)

- uniform_n4194304: match
- normal_n4194304: differs
- lognormal_n4194304: differs
- uniform_n8388608: match
- normal_n8388608: differs
- lognormal_n8388608: differs
