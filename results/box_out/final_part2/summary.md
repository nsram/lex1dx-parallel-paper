# Replication pack: run summary

## Steps

| step | seconds | result |
|---|---:|---|
| identity | 17 | ok |
| ctest | 11 | ok |
| sanitizers | 314 | ok |
| guard_pool | 5 | ok |
| vs_serial | 47 | ok |
| fma | 61 | ok |
| stress | 661 | ok |
| e2e | 137 | ok |

Total wall time: -182 s (-3.0 min).

## Cell counts (status=ok / all rows)

- real inputs: 0 ok, 0 not ok
- controls: e2e controls: 0 ok, 0 not ok
- controls: wilber: 0 ok, 0 not ok
- controls: fit: 0 ok, 0 not ok
- bwtax: stream: 0 ok, 0 not ok
- bwtax: phases: 0 ok, 0 not ok
- bwtax: tax: 0 ok, 0 not ok
- collapse split: 0 ok, 0 not ok
- spread: head: 0 ok, 0 not ok
- spread: coll: 0 ok, 0 not ok
- spread: ctrl: 0 ok, 0 not ok
- spread: guard: 0 ok, 0 not ok
- spread: wilber: 0 ok, 0 not ok
- identity (cells vs the Linux reference): 240 rows, status counts {'ok': 240}
- e2e: 96 rows, status counts {'ok': 96}

## Stress and proof steps

```
stress_sig5 exit=0 wall=262s
stress_cluster exit=0 wall=210s
stress_collapse exit=0 wall=40s
stress_refine exit=0 wall=8s
test_pool_ex exit=0 wall=0s
test_prof_isolation exit=0 wall=1s
test_weighted_guard exit=0 wall=0s
check_flip exit=0 wall=21s
check_compact exit=0 wall=112s
```

## FMA check

```
stock flags="-O3 -DNDEBUG -ffp-contract=off" fma_insns_in_lib=0
fast flags="-O3 -DNDEBUG -march=native -ffp-contract=fast" fma_insns_in_lib=0
nopragma_fast flags="-O3 -DNDEBUG -march=native -ffp-contract=fast" fma_insns_in_lib=167
stock identity_exit=0 cells=96 box_mismatch=0 serial_mismatch=0
fast identity_exit=0 cells=96 box_mismatch=0 serial_mismatch=0
nopragma_fast identity_exit=1 cells=96 box_mismatch=94 serial_mismatch=0
script_failures=0
```
