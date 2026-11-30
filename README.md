# lex1dx-parallel-paper

Replication material for the paper *Bit-Reproducible Multicore Scalar Quantization: Determinism Design and Verification of lex1dx* by N. Sriram (draft dated 29 November 2026).

lex1dx is the C++ library [nsram/lex1dx](https://github.com/nsram/lex1dx). The paper describes its multicore path, which returns the same bits as the serial path at every thread count. This repository holds:

- the replication package: the tested library source, the vendored third-party code, the shipped inputs, the driver `run/final.sh` and its step scripts;
- the outputs of the Mac run behind every Mac number in the paper;
- the generated tables and figure that the scripts rebuild from those outputs, and the scripts;
- `misc/`: files the paper does not use.

The paper TeX source and PDF are not included.

The package is archived on Zenodo. The concept DOI, which always resolves to the latest version, is [10.5281/zenodo.24667213](https://doi.org/10.5281/zenodo.24667213). The version that matches the paper is v1.1.0, [10.5281/zenodo.24670675](https://doi.org/10.5281/zenodo.24670675).

## Layout

| Path | What it holds |
|---|---|
| `tables/` | The generated fragments of Tables 5, 9 and 10. |
| `figs/` | Figure 1. |
| `scripts/` | `figs_tables.sh` rebuilds those tables and the figure from a run's `out/` folder and compares them with `tables/` and `figs/` (`make_figs.py`, `lexdata.py`). |
| `replication/` | The replication package. Run everything from this folder. |
| `replication/lex1dx/` | The C++ library at the tested revision, lex1dx dev-0.2.0 commit `c7e4db4` (v0.1.5 commit `5ce6ecc` plus the parallel changes in `replication/patches/`). |
| `replication/run/` | `final.sh` (the driver), the scripts its steps call, and `collapse_threads.sh` (not a driver step). |
| `replication/bench/`, `replication/stress/`, `replication/proof/` | Timing and control cells, stress and targeted tests, the two proof-model checks. |
| `.github/workflows/xplat-identity.yml` | Manual GitHub Actions run of the identity step on Linux, Windows (MSVC), macOS arm64 and macOS Intel (see "Cross-platform check on GitHub"). |
| `replication/checks/` | Guard, pool and 0.1.5-comparison programs, with the expected outputs (`checks/README.md`). |
| `replication/vendor/boost_sort/` | Boost.Sort 1.83 headers with the Boost.Config and Boost.TypeTraits headers they include (Boost Software License 1.0). |
| `replication/bench/weighted_wilber/` | The Wilber solver from kmeans1d (MIT), patched copy used for the Wilber baseline (see `ORIGIN`). |
| `replication/data/` | Shipped inputs, their hashes, the Linux reference outputs, and fetch instructions for the real inputs (`data/README.md`). |
| `replication/docs/discarded_designs.md` | The designs tried and dropped, with their numbers (paper Section 6). |
| `replication/assemble.sh`, `MANIFEST.sha256` | Source check: `cmp` of every `lex1dx.cpp` and `par.hpp` copy, and SHA-256 of both files and the patch. |
| `results/mac_out/` | The Mac run behind the paper, every step except identity (see "Results"). |
| `results/mac_identity_out/` | The identity step of the Mac run. |
| `results/mac_final4_out/` | The last four Mac steps: ctest, sanitizers, guard_pool and vs_serial. |
| `results/mac_collapse_threads_out/` | The Collapse thread scan behind Table 8. |
| `run/collapse_threads.sh` | Repo-root helper that runs `replication/run/collapse_threads.sh`. |
| `results/SOURCES.md`, `results/SHA256SUMS` | Where each results file came from, and its hash. |
| `misc/data_synth/` | Byte-identical copies of the six shipped inputs in the layout `run/gen_synth.py` writes, with their manifests. The driver does not read them. |
| `misc/shipped_manifests/` | Per-folder manifests of the shipped inputs. The driver checks `replication/data/SHIPPED.sha256`. |
| `misc/gpt2_fetch.py` | Optional helper that fetches the two GPT-2 tensors into `replication/data/` (see `replication/data/README.md`). |

## Requirements

- A C++17 compiler (Apple clang 17.0.0 and GCC 14.2 were used) and CMake 3.21 or later.
- Python 3 with NumPy. NumPy generates and sorts the large synthetic inputs.
- For `scripts/figs_tables.sh`: pandas and matplotlib as well (`requirements.txt`).
- No network access and no system Boost. On macOS the driver keeps the machine awake with `caffeinate`.

## Running the replication package

From `replication/`:

```
bash run/final.sh                          # all sixteen steps
STEPS="sweep bigthr" bash run/final.sh     # only the named steps, in that order
FORCE=1 STEPS=spread bash run/final.sh     # run a finished step again
QUICK=1 bash run/final.sh                  # dry-run sizes: tiny sweep, one session, one call per cell, test subset
REAL_DIR=/path/to/real bash run/final.sh   # real inputs from another folder
```

- A step that finished writes `out/STEP_DONE/NAME` (`NAME.quick` under `QUICK=1`). A later run skips it and says so.
- `FORCE=1` moves the step's earlier output to `out/_prev/` and runs it again. `sweep` and `bigthr` share `out/scaling/`, so forcing one clears the marker of the other as well.
- `sweep`, `bigthr` and `real` are not marked finished while a real input is missing. A later run with the inputs adds only the missing cells.
- Inside a step, finished cells are skipped after an interruption. A failed step does not stop the others. The driver exits non-zero if any step failed.
- Before the first step the driver runs `assemble.sh` (log in `out/assemble.log`) and writes `out/env.txt` (machine, compiler, source and patch hashes).
- Each step run appends a row to `out/manifest.tsv`: step, status, start, end, command, output folders.
- `out/summary.md` lists the steps, their wall times and the cell counts.

On an Apple M3 Max (16 threads) the first twelve steps took 29 minutes without the real inputs. A `QUICK=1` dry run of those twelve on an 8-core Linux machine took 7 minutes. The last four steps (`ctest`, `sanitizers`, `guard_pool`, `vs_serial`) took 2 minutes there under `QUICK=1`, and 3 minutes 40 seconds on the Mac: ctest 7/7, sanitizers 17 runs with 0 reports, guard_pool 3/3, vs_serial 800 cases with 736 identical, 64 guard rejects and 0 other differences. Those Mac outputs are in `results/mac_final4_out/`.

The `sanitizers` step builds with the driver's compiler. On macOS it leaves out `test_pool_ctor_fail`, which needs `dlsym(RTLD_NEXT)`, and turns LeakSanitizer off. The library's own script gives the full Linux set with GCC:

```
BOOST_SORT_INC=$PWD/vendor/boost_sort bash lex1dx/cpp/stress/run_sanitizers.sh asan out/sanitizers_asan
BOOST_SORT_INC=$PWD/vendor/boost_sort bash lex1dx/cpp/stress/run_sanitizers.sh tsan out/sanitizers_tsan
```

These runs include the Linux-only test `test_pool_ctor_fail`, which prints `cases=28 failures=0`. Results are in `summary.txt` of each output folder.

### Steps and outputs

| Step | What it runs | Output under `out/` | Paper evidence |
|---|---|---|---|
| `identity` | `run/hash_synth.sh`, `run/identity_shipped.sh`: 240 cells on the shipped inputs at 1, 2, 4, 8 and all threads, against `data/box_reference.csv` | `identity_shipped/`, `hashes/` | Tables 3 and 4 |
| `sweep` | `run/scaling_run.py --serial`: 27 inputs, k = 64, 256, 512: sort, exact Wilber, Tuned, Sig5 | `scaling/runs.csv`, `scaling/run.log` | Tables 9 and 10, serial and Wilber times |
| `bigthr` | `run/scaling_run.py --big-threads`: nine inputs of 4M values or more, k = 256, 1 to 16 threads | `scaling/runs.csv` | Table 5, Figure 1, thread speedups |
| `real` | repeated calls on audio, GPT-2 h17 and h35 (3 sessions of 5 calls) | `real/cells.log` | speedup ranges on the real inputs |
| `e2e` | `run/e2e.sh --small --large`: unsorted calls, `std::sort` and the parallel sort | `e2e/runs.csv` | Table 6, e2e rows of Table 4 |
| `timer` | clock resolution | `timer/timer.log` | timer check in Section 4 |
| `bwtax` | triad bandwidth, phase sweeps, standalone ordered passes | `bwtax/{stream,phases,tax}/cells.log` | Sections 5.4 and 5.5 |
| `controls` | Boost.Sort and Wilber controls, stock versus relaxed fit at 1 to 16 threads | `controls/{e2e,wilber,fit}.log` | sort and Wilber controls, relaxed fit |
| `collapse` | Collapse stock path versus compact path, 1 to 16 threads | `collapse/cells.log` | cross-check of Table 7 |
| `spread` | six inputs of 2^22 and 2^23 values, Sig5 and Tuned at 1, 8 and 16 threads, 3 sessions of 5 calls; Collapse split, relaxed control, guard loop, Wilber DP | `spread/{head,coll,ctrl,guard,wilber}/cells.log`, `spread/input.txt` | headline speedup range, Table 7, Sections 5.4 and 5.5 |
| `fma` | floating-point contraction check with the local compiler | `fma/summary.txt` | Table 2, Mac rows |
| `stress` | `run/stress.sh`: stress set, targeted tests, proof models | `stress/` | Table 3 |
| `ctest` | `run/ctest.sh`: the library's CMake tests (7 on macOS, 8 on Linux) | `ctest/` | Table 3, unit tests |
| `sanitizers` | `run/sanitizers.sh`: ASan with UBSan, then TSan, on the tests and two stress programs | `sanitizers/{asan,tsan}/summary.txt` | Table 3, sanitizers |
| `guard_pool` | `run/guard_pool.sh`: pool rounding mode, inputs near the largest double, weighted guard, each against `checks/expected/` | `guard_pool/summary.txt` | Section 3.1 |
| `vs_serial` | `run/vs_serial.sh`: 800 public-API cases against serial lex1dx 0.1.5, rebuilt by reversing the patch | `vs_serial/summary.txt` | Table 3, comparison with 0.1.5 |
| `collapse_threads` (script) | `run/collapse_threads.sh`: Tuned Collapse at every thread count from 1 to 16 on uniform 2^23 input, k=256. Not a step of `final.sh`. From the repository root or from `replication/`: `bash run/collapse_threads.sh` | `collapse_threads/summary.txt` | Table 8 |

### Cross-platform check on GitHub

The workflow `.github/workflows/xplat-identity.yml` runs only when started by hand. Start it from the repository's Actions tab: pick "xplat-identity", then "Run workflow". With the GitHub CLI, `gh workflow run xplat-identity.yml` does the same.

It uses the runners `ubuntu-latest` (GCC), `windows-latest` (MSVC), `macos-latest` (arm64, Apple clang) and `macos-15-intel` (x86_64, Apple clang). Each job builds only `scale_cell` and `fp_env` (`PACK_TARGETS="scale_cell fp_env"`) and runs `run/identity_shipped.sh`. That compares the 240 result hashes with `replication/data/box_reference.csv`. Then `run/ci_summary.sh` writes one summary row.

Where the results go:

- The run's summary page shows one table row per runner.
- The artifact `ci-identity-summary` holds `ci_identity_summary.tsv` and `.md`, with one row per runner. The columns are runner, OS, architecture, compiler, compiler version, floating-point flags, `sizeof(long double)`, `LDBL_MANT_DIG`, whether the compiler defines `__FP_FAST_FMA`, cells compared, mismatches against one thread, mismatches against the reference, groups missing from the reference, result, commit and date.
- Each runner's artifact `identity-<runner>` holds its own `ci_summary.tsv`, `ci_fp_env.txt` (the build's flags and the output of `bench/fp_env.cpp`), `identity_shipped/` (cells log, `identity.csv`, `summary.md`) and `build.log`.

The floating-point flags come from `lex_strict_fp` in `replication/lex1dx/cpp/cmake/LexFloatingPoint.cmake`. GCC and Clang get `-ffp-contract=off`. MSVC from Visual Studio 2022 on gets `/fp:precise`, under which MSVC generates no contractions. Older MSVC gets `/fp:strict`. No build uses `/fp:contract` or fast-math.

On Windows `scale_cell` does not report peak memory. A manual run of the workflow passed on all four runners: 240 cells, 0 mismatches against one thread and against the reference.

## Paper tables and figures

| Paper item | Step | Result file in this repository | Rebuilt by `scripts/figs_tables.sh` |
|---|---|---|---|
| Table 1 (phases) | none, descriptive | | |
| Table 2 (contraction), Mac rows | `fma` | `results/mac_out/fma/summary.txt` | |
| Table 3 (verification) | `stress`, `identity`, `sweep`/`bigthr`, `ctest`, `sanitizers`, `vs_serial` | `results/mac_out/stress/*.log`, `results/mac_identity_out/identity_shipped/summary.md`, `results/mac_out/scaling/runs.csv`, `results/mac_final4_out/ctest/ctest.log`, `results/mac_final4_out/sanitizers/{asan,tsan}/summary.txt`, `results/mac_final4_out/vs_serial/summary.txt` | stress, proof and thread-identity numbers, in `regen/numbers.csv` |
| Table 4 (cross-platform) | `identity`, `e2e` | `results/mac_identity_out/identity_shipped/identity.csv` against `replication/data/box_reference.csv`; `results/mac_out/e2e/runs.csv` | |
| Table 5 (thread sweep) | `bigthr` | `results/mac_out/scaling/runs.csv` | yes, `tables/tab_threads_phase.tex` |
| Figure 1 (phase breakdown) | `bigthr` | `results/mac_out/scaling/runs.csv` | yes, `figs/fig_phase_breakdown.pdf` |
| Table 6 (end-to-end) | `e2e` | `results/mac_out/e2e/runs.csv` | |
| Table 7 (Collapse split) | `spread` | `results/mac_out/spread/coll/cells.log` | |
| Table 8 (Collapse thread scan) | `run/collapse_threads.sh` | `results/mac_collapse_threads_out/summary.txt` | |
| Table 9 (REE) | `sweep` | `results/mac_out/scaling/runs.csv` | yes, `tables/tab_ree.tex` |
| Table 10 (memory) | `bigthr` | `results/mac_out/scaling/runs.csv` | yes, `tables/tab_memory.tex` |
| Table 11 (discarded designs) | none | `replication/docs/discarded_designs.md` | |
| Table 12 (package index) | none | this README | |
| Bandwidth, ordered passes, relaxed fit, guard loop | `bwtax`, `controls`, `spread` | `results/mac_out/bwtax/`, `results/mac_out/controls/`, `results/mac_out/spread/` | |
| Timer check, Mac | `timer` | `results/mac_out/timer/timer.log` | |
| Real-input speedups | `real` | `results/mac_out/real/cells.log` | |

All timings in the paper come from the Mac. Some checks in the paper come from Linux x86_64 with GCC 14.2: the reference outputs for the cross-platform check, the Linux FMA builds and the pool constructor test. The Mac also ran ctest, the sanitizers, the pool rounding and range-guard checks, and the serial-path comparison; those outputs are in `results/mac_final4_out/`. Apart from `replication/data/box_reference.csv` and `replication/checks/expected/`, the Linux outputs are not in this repository. Four numbers are quoted from the lex1dx paper (doi:10.5281/zenodo.24543220).

To check the rebuilt items:

```
pip install -r requirements.txt
bash scripts/figs_tables.sh                      # from results/mac_out; expect "same" for all four files
bash scripts/figs_tables.sh replication/out      # from your own run
```

## Results

The Mac run used Apple M3 Max (16 hardware threads), macOS 15.8.1, Apple clang 17.0.0, on 29 November 2026. It ran in two sessions in the same folder: the first without the real inputs, the second with them. `results/SOURCES.md` says which session each file comes from.

- `results/mac_out/` is the folder after the second session, without the identity outputs. The `real` step and the real-input cells of `sweep` and `bigthr` come from the second session.
- `results/mac_identity_out/` holds the identity outputs of the first session: 240 cells, 0 mismatches, `PASS`. The second session's identity outputs are not used. In that session an earlier version of the driver overwrote the identity step's sorted copy of `lognormal_n65536` with the sweep's locally generated input of the same name. The identity step now sorts into `work/shipped_<name>.sorted.f64`, so the two inputs no longer collide.
- The step now called `spread` was named `retime` when these outputs were written. The folder is renamed to `spread/`. File contents are unchanged, so `summary.md` and `timeline.txt` still say `retime`.
- The logs keep the absolute paths of the Mac folder they ran in.
- After the run, `replication/bench/scale_cell.cpp` gained a `_WIN32` guard around `getrusage` for the Windows job of the workflow. The code built on Linux and macOS is unchanged. `run/common.sh` gained `PACK_TARGETS` and the four new steps were added; the run used neither.
- After the twelve-step run, one test file changed: the unused variable `go` was removed from `test_prof_isolation.cpp` (in `replication/lex1dx/cpp/tests/`, `replication/stress/` and the patch). The last four Mac steps used that revised test file.
- `results/mac_final4_out/` holds the last four steps, run on the same Mac on 29 November 2026 from 13:24 to 13:27 (America/New_York): ctest 7/7, sanitizers 17 runs with 0 reports, guard_pool 3/3, vs_serial 800 cases with 736 identical, 64 guard rejects and 0 other differences.
- After the Mac runs, `replication/lex1dx/cpp/src/par.hpp` and `replication/lex1dx/CMakeLists.txt` were updated to lex1dx dev-0.2.0 commit `c7e4db4`, the Windows pool fix, and the patch was regenerated. The fix changes no numerical outputs. The `par.hpp` and patch hashes in the Mac `env.txt` files are the earlier files.
- `results/mac_collapse_threads_out/` holds the Collapse thread scan, run on the same Mac on 29 November 2026 from 22:23 to 22:24 (America/New_York): Tuned Collapse on uniform 2^23 input, k=256, five repeats at each thread count from 1 to 16, one result hash at all 85 timed calls. Collapse improved through 11 threads and was slower from 12 threads on. This is Table 8 of the paper. The `par.hpp` and patch hashes in its `env.txt` match `results/mac_final4_out/`, not the later c7e4db4 files.

## License

The code (`run/`, `replication/run/`, `replication/bench/` except vendored code, `replication/stress/`, `replication/proof/`, `scripts/`, `replication/assemble.sh`, `misc/gpt2_fetch.py`) is under the MIT License (`LICENSE`). The library in `replication/lex1dx/` keeps its own MIT license and notices. Vendored code keeps its license: Boost Software License 1.0 for `replication/vendor/boost_sort/`, MIT for `replication/bench/weighted_wilber/` and `replication/lex1dx/third_party/kmeans1d/`.

The figures, tables and results data are under Creative Commons Attribution 4.0 International (`LICENSE-CC-BY-4.0`), © 2026 Sriram Natarajan.

The real inputs are not redistributed here. The audio recording is CC BY 4.0 by its original authors (Carnatic Varnam Dataset, doi:10.34810/DATA2311). The GPT-2 Large weights are under the MIT license from OpenAI via Hugging Face.
