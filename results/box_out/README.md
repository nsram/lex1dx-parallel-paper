# Linux box outputs

Outputs behind the box column of Table 2 and the Linux rows of Table 4. Machine: Linux x86_64, 8 cores, GCC 14.2.0 (Debian 14.2.0-19), Clang 19.1.7 (Debian 19.1.7 (3+b1)), CMake 3.31.6, Python 3.13.5, NumPy 2.5.5. Library: lex1dx commit `b5ae34f` on `dev-0.2.0-on-0.1.7`, from `replication/lex1dx/` (`lex1dx.cpp` sha256 `e7b6b0135095d793ed22192521cb42ccad3d3b1a4e3f1475cc37db0606b51408`). Times are 2 December 2026, America/New_York.

All folders below are the `out/` folders the scripts wrote, run from `replication/` with the commands shown.

| Folder | Command | Table | Result |
|---|---|---|---|
| `final_part1/` | `STEPS="identity ctest sanitizers guard_pool vs_serial fma" bash run/final.sh` (17:57 to 18:05) | 2 and 4 | identity: 240 cells, 0 mismatches against one thread and against `replication/data/box_reference.csv`. ctest 9 of 9. Sanitizers: 19 runs (ASan 10, TSan 9), 0 reports, `test_pool_ctor_fail: cases=28 failures=0`. guard_pool: 3 outputs equal to `checks/expected/`. vs_serial: 800 cases, 736 identical, 64 guard rejects, 0 other differences, thread settings identical. fma: GCC `-ffp-contract=fast` with pragmas 0 FMA instructions, 0 of 96 cells differ, 0 of 48 differ between 1 and 8 threads; pragmas removed 167, 94, 0. |
| `final_part2/` | `STEPS="stress e2e" bash run/final.sh` (18:08 to 18:22) | 2 and 3 | stress: `cases=117504`, `12372`, `7392` with 0 mismatches, and the refine stress `1500 cases, 0 mismatches`, `test_prof_isolation: calls=50 mixed_A=0 mixed_B=0`, `test_weighted_guard: failures=0`, both proof models `PASS` (6,082,120 cases; 20,340,710 exhaustive). e2e: 96 of 96 rows `ok`, 0 cross-thread or sort mismatches. |
| `fma_clang19/` | `CXX=clang++-19 FMA_TAG=fma_clang19 bash run/fma.sh` | 4 | Clang 19.1.7 `-ffp-contract=fast`: 339 FMA instructions with pragmas and 339 without, 94 of 96 cells differ from the box reference, 0 of 48 differ between 1 and 8 threads. |
| `fma_gcc_fastmath/` | `bash run/fma_fastmath.sh` | 4 | GCC `-ffast-math`, pragmas in place: 0 FMA instructions, 96 of 96 cells differ from the box reference, 39 of 48 differ between 1 and 8 threads, 2 partitions changed (`bounds_hash` differs in 2 cells). Pragmas removed: 256 FMA instructions, 96 of 96 cells, 41 differ between 1 and 8 threads. |
| `guard_pool_clang19/` | `CXX=clang++-19 bash run/guard_pool.sh` | | The same three guard_pool outputs with Clang 19.1.7, equal to `checks/expected/`. |
| `rerun_logs/` | | 4 | The Clang 19.1.7 and GCC `-ffast-math` summaries and environments from the first run of those two rows on this revision, with the same counts as `fma_clang19/` and `fma_gcc_fastmath/`. |
| `range_check_removed/` | `bash run/range_check_removed.sh` (3 Dec 2026, 01:47) | Section 3.7 | Seven weighted cases at 1 and 8 threads against a library copy with the weighted range check removed. Output equals `checks/expected/range_check_removed.out`: one weight-sum throw, three non-finite SSEs (one NaN, two infinite) and one SSE of 0 among the four range-rejected cases, two finite returns. |
| `sig5_serial_exceptions/` | `bash run/sig5_serial_exceptions.sh` (3 Dec 2026, 01:46 to 01:54) | Section 3.7 | Sig5 stress test with a serial-exception counter. Output equals `checks/expected/sig5_serial_exceptions.out`: 42,336 + 6,048 + 69,120 = 117,504 cases, `serial_exceptions_in_C=0`. |

`final_part1/` and `final_part2/` each hold the `summary.md`, `manifest.tsv`, `timeline.txt` and `env.txt` of their own invocation. `final_part2/` keeps only its own folders.

Edits to the files as the scripts wrote them: absolute paths of the working folder were replaced by `replication`, and the host name by `box`. `final_part1/identity_shipped/identity_shipped.zip` was rebuilt from the edited files. The 11 CSV files that Python wrote with CRLF line endings were changed to LF. Nothing else was changed.
