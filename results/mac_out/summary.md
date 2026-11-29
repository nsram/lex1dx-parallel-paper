# Replication pack: run summary

## Steps

| step | seconds | result |
|---|---:|---|
| identity | -3399 | FAILED |
| sweep | 301 | ok |
| bigthr | 9 | ok |
| real | 31 | ok |
| e2e | 94 | ok |
| timer | 0 | ok |
| bwtax | 1 | ok |
| controls | 0 | ok |
| collapse | 0 | ok |
| retime | 1 | ok |
| fma | 31 | ok |
| stress | 509 | ok |

Total wall time: -1661 s (-27.7 min).

## Cell counts (status=ok / all rows)

- real inputs: 42 ok, 0 not ok
- controls: e2e controls: 8 ok, 0 not ok
- controls: wilber: 2 ok, 0 not ok
- controls: fit: 30 ok, 0 not ok
- bwtax: stream: 18 ok, 0 not ok
- bwtax: phases: 36 ok, 0 not ok
- bwtax: tax: 18 ok, 0 not ok
- collapse split: 20 ok, 0 not ok
- retime: head: 78 ok, 0 not ok
- retime: coll: 12 ok, 0 not ok
- retime: ctrl: 12 ok, 0 not ok
- retime: guard: 3 ok, 0 not ok
- retime: wilber: 6 ok, 0 not ok
- identity (cells vs the Linux reference): 240 rows, status counts {'ok': 240}
- scaling (sweep + bigthr): 342 rows, status counts {'ok': 342}
- e2e: 192 rows, status counts {'ok': 192}

## Stress and proof steps

```
stress_sig5 exit=0 wall=185s
stress_cluster exit=0 wall=147s
stress_collapse exit=0 wall=23s
stress_refine exit=0 wall=5s
test_pool_ex exit=0 wall=1s
test_prof_isolation exit=0 wall=0s
test_weighted_guard exit=0 wall=0s
check_flip exit=0 wall=20s
check_compact exit=0 wall=127s
```

## FMA check

```
stock flags="-O3 -DNDEBUG -ffp-contract=off" fma_insns_in_lib=0
fast flags="-O3 -DNDEBUG  -ffp-contract=fast" fma_insns_in_lib=51
nopragma_fast flags="-O3 -DNDEBUG  -ffp-contract=fast" fma_insns_in_lib=51
stock identity_exit=0 cells=96 box_mismatch=0 serial_mismatch=0
fast identity_exit=1 cells=96 box_mismatch=94 serial_mismatch=0
nopragma_fast identity_exit=1 cells=96 box_mismatch=94 serial_mismatch=0
script_failures=0
```

## Timer

```
TIMER clock=std::chrono::steady_clock
TIMER samples=200000 zero_deltas=98052 min_positive_s=4.100e-08 (41.0 ns)
TIMER busy_target_s=0.050 busy_measured_s=0.050000 rel_err=0.000
TIMER sleep_target_s=0.020 sleep_measured_s=0.030022 rel_err=0.501
TIMER status=ok
```

## Synthetic inputs vs the Linux machine (box pins, 2^22 and 2^23 only)

- uniform_n4194304: match
- normal_n4194304: differs
- lognormal_n4194304: differs
- uniform_n8388608: match
- normal_n8388608: differs
- lognormal_n8388608: differs
