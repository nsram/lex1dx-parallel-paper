# Where the results come from

One Mac run of the replication driver (Apple M3 Max, 16 hardware threads, macOS 15.8.1, Apple clang 17.0.0) on 29 November 2026 (times ET): two sessions in the same folder, then a later run of the last four steps, then the Collapse thread scan:

- Session 1, 06:04 to 06:34: all twelve steps, without the real inputs.
- Session 2, 07:01 onward: the same folder with the real inputs added. All twelve steps ran again. Finished cells were skipped. The session added the real-input cells of `sweep` and `bigthr` and ran the `real` step. It rewrote the outputs of `identity`, `e2e`, `timer`, `fma` and `stress` (file times 07:07 to 07:17).
- Session 3, 13:24 to 13:27: the last four steps (`ctest`, `sanitizers`, `guard_pool`, `vs_serial`), written to `mac_final4_out/`.
- Session 4, 22:23 to 22:24: `run/collapse_threads.sh` on the same Mac, written to `mac_collapse_threads_out/`. Tuned Collapse on uniform 2^23 input, k=256, five repeats at each thread count from 1 to 16. One result hash at all 85 timed calls. This is Table 8 of the paper.

| Folder or file | Session | Notes |
|---|---|---|
| `mac_identity_out/identity_shipped/`, `mac_identity_out/hashes/`, `mac_identity_out/identity_run.log`, `mac_identity_out/hash_run.log` | 1 | 240 cells, 0 mismatches against `replication/data/box_reference.csv` and against one thread, `PASS`. |
| `mac_out/` | 2 (the folder at the end of session 2) | Every step except identity. Synthetic cells of `sweep` and `bigthr`, and the `bwtax`, `controls`, `collapse` and `spread` cells, were written in session 1 and kept. |
| `mac_out/real/` | 2 | The real step needs the real inputs. |
| `mac_out/scaling/runs.csv` | 1 and 2 | Real-input rows (`audio`, `h17_c_attn`, `h35_c_proj`) from session 2, all other rows from session 1. |
| `mac_out/e2e/`, `mac_out/timer/`, `mac_out/fma/`, `mac_out/stress/` | 2 | Rewritten in session 2. |
| `mac_out/timeline.txt`, `mac_out/summary.md` | 1 and 2 | Step start and end times of both sessions. |
| `mac_final4_out/` | 3 | The last four steps (`ctest`, `sanitizers`, `guard_pool`, `vs_serial`) on the same Mac, 29 November 2026, 13:24 to 13:27 (America/New_York). ctest 7/7, sanitizers 17 runs with 0 reports, guard_pool 3/3, vs_serial 800 cases, 736 identical, 64 guard rejects, 0 other differences. |
| `mac_collapse_threads_out/` | 4 | Collapse thread scan, 29 November 2026, 22:23 to 22:24 (America/New_York). `summary.txt` is the source of Table 8. The `par.hpp` and patch hashes in `env.txt` match `mac_final4_out/` (the sources used for the earlier Mac timings), not the later c7e4db4 Windows pool fix already in the tree. That fix changes no numerical outputs. The uniform input hash matches `replication/data/box_pins.txt`. |

Not used: the identity outputs of session 2 (220 of 240 cells matched). That session's identity step read a sorted cache file that the session 1 sweep had overwritten with the Mac-generated `lognormal_n65536` input, which differs from the shipped one. The driver now sorts the identity inputs into `work/shipped_<name>.sorted.f64`.

Two rows per configuration in `mac_out/e2e/runs.csv`: the file holds two rows for every (input, method, threads, sort) configuration, lines 2 to 97 and lines 98 to 193. Each row is the median of three repetitions (`reps=3` in `mac_out/e2e/run.log`). The paper cites the second row of each pair. For Tuned on `uniform_n8388608`, that is 0.915 s at one thread with `std::sort` and 0.170 s at eight threads with Boost.Sort. The first row gives 0.920 s and 0.172 s.

Renamed: the folder `mac_out/spread/` was `retime/` in the run. The step was renamed afterwards. File contents are unchanged.

`SHA256SUMS` lists the hash of every file here (`sha256sum -c SHA256SUMS` from this folder).
