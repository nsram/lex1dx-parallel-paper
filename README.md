# lex1dx-parallel-paper

Replication material for the paper *Bit-Reproducible Multicore Scalar Quantization: Determinism Design and Verification of lex1dx* by N. Sriram (draft dated 2 December 2026). The draft leads with Proposition 3.1; the table and figure numbers are unchanged.

lex1dx is the C++ library [nsram/lex1dx](https://github.com/nsram/lex1dx). The paper describes its multicore path, which returns the same bits as the serial path at every thread count. This repository holds:

- the replication package: the tested library source (lex1dx commit `b5ae34f` on `dev-0.2.0-on-0.1.7`), the vendored third-party code, the shipped inputs, the driver `run/final.sh` and its step scripts;
- the outputs of the Mac run behind every Mac number in the paper, and the Linux box outputs behind the box rows of Tables 2 and 4;
- the generated tables and figure that the scripts rebuild from those outputs, and the scripts;
- `misc/`: files the paper does not use.

The paper TeX source and PDF are not included.

The package is archived on Zenodo. The concept DOI, which always resolves to the latest version, is [10.5281/zenodo.24667213](https://doi.org/10.5281/zenodo.24667213). The earlier release v1.1.0 is [10.5281/zenodo.24670675](https://doi.org/10.5281/zenodo.24670675). TODO (version DOI of the release that matches this draft, once deposited).

## Layout

| Path | What it holds |
|---|---|
| `tables/` | The generated fragments of Tables 5, 9 and 10 (the paper's Table 5 is the thread sweep, Table 9 the REE table, Table 10 the memory table). |
| `figs/` | Figure 1. |
| `scripts/` | `figs_tables.sh` rebuilds those tables and the figure from a run's `out/` folder and compares them with `tables/` and `figs/` (`make_figs.py`, `lexdata.py`). |
| `replication/` | The replication package. Run everything from this folder. |
| `replication/lex1dx/` | The C++ library at the tested revision, lex1dx commit `b5ae34f` on `dev-0.2.0-on-0.1.7` (v0.1.5 commit `5ce6ecc` plus the parallel changes in `replication/patches/`). The patch applied with `patch -p1` to the same files of `5ce6ecc` gives these sources, and `run/vs_serial.sh` reverses it to rebuild 0.1.5. |
| `replication/run/` | `final.sh` (the driver), the scripts its steps call, and six scripts that are not driver steps: `collapse_threads.sh`, `fma_fastmath.sh`, `toms_full.sh`, `toms_identity.sh`, `range_check_removed.sh` and `sig5_serial_exceptions.sh`. |
| `replication/bench/`, `replication/stress/`, `replication/proof/` | Timing and control cells, stress and targeted tests, the two proof-model checks. |
| `.github/workflows/xplat-identity.yml` | Manual GitHub Actions run of the identity step on Linux, Windows (MSVC), macOS arm64 and macOS Intel (see "Cross-platform check on GitHub"). |
| `replication/checks/` | Guard, pool and 0.1.5-comparison programs, the range-check-removed driver, the Sig5 serial-exception counter, and their expected outputs (`checks/README.md`). |
| `replication/vendor/boost_sort/` | Boost.Sort 1.83 headers with the Boost.Config and Boost.TypeTraits headers they include (Boost Software License 1.0). |
| `replication/bench/weighted_wilber/` | The Wilber solver from kmeans1d (MIT), patched copy used for the Wilber baseline (see `ORIGIN`). |
| `replication/data/` | Shipped inputs, their hashes, the Linux reference outputs, and fetch instructions for the real inputs (`data/README.md`). |
| `replication/docs/discarded_designs.md` | The designs tried and dropped, with their numbers (paper Section 6). |
| `replication/assemble.sh`, `MANIFEST.sha256` | Source check: `cmp` of every `lex1dx.cpp` and `par.hpp` copy, and SHA-256 of both files and the patch. |
| `results/mac_run_20261202/` | The Mac run behind the paper: identity gate, the sixteen steps of `final.sh` (`final/`) and the Collapse thread scan (`collapse_threads/`), verbatim as `toms_full.sh` wrote them (see "Results"). |
| `results/box_out/` | The Linux x86_64 box outputs behind the box rows of Tables 2 and 4, and the two Section 3.7 checks (see "Results"). |
| `run/collapse_threads.sh` | Repo-root helper that runs `replication/run/collapse_threads.sh`. |
| `results/SOURCES.md`, `results/SHA256SUMS` | Where each results file came from, and its hash. |
| `misc/data_synth/` | Byte-identical copies of the six shipped inputs in the layout `run/gen_synth.py` writes, with their manifests. The driver does not read them. |
| `misc/shipped_manifests/` | Per-folder manifests of the shipped inputs. The driver checks `replication/data/SHIPPED.sha256`. |
| `misc/gpt2_fetch.py` | Optional helper that fetches the two GPT-2 tensors into `replication/data/` (see `replication/data/README.md`). |

## Requirements

- A C++17 compiler (Apple clang 17.0.0 on the Mac; GCC 14.2 and Clang 19.1.7 on Linux x86_64) and CMake 3.21 or later.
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

On an Apple M3 Max (16 threads) the sixteen steps took 37 minutes 45 seconds with the real inputs (the sum of the step times in `results/mac_run_20261202/final/summary.md`); the whole `toms_full.sh` run, with the identity gate and the Collapse thread scan, took 44 minutes. On an 8-core Linux machine, without the real inputs, a `QUICK=1` run of all sixteen steps took 9 minutes. The Mac figures for the last four steps are ctest 8/8, sanitizers 17 runs with 0 reports, guard_pool 3/3 and vs_serial 800 cases with 736 identical, 64 guard rejects and 0 other differences. On Linux the same steps give ctest 9/9, sanitizers 19 runs with 0 reports, guard_pool 3/3 and the same vs_serial counts (`results/box_out/`).

The `sanitizers` step builds with the driver's compiler. On macOS it leaves out `test_pool_ctor_fail`, which needs `dlsym(RTLD_NEXT)`, and turns LeakSanitizer off. The library's own script gives the full Linux set with GCC:

```
BOOST_SORT_INC=$PWD/vendor/boost_sort bash lex1dx/cpp/stress/run_sanitizers.sh asan out/sanitizers_asan
BOOST_SORT_INC=$PWD/vendor/boost_sort bash lex1dx/cpp/stress/run_sanitizers.sh tsan out/sanitizers_tsan
```

These runs include the Linux-only test `test_pool_ctor_fail`, which prints `cases=28 failures=0`. The `sanitizers` step gives 19 runs on Linux (ASan 10, TSan 9) and 17 on macOS (ASan 9, TSan 8). Results are in `summary.txt` of each output folder.

### Steps and outputs

| Step | What it runs | Output under `out/` | Paper evidence |
|---|---|---|---|
| `identity` | `run/hash_synth.sh`, `run/identity_shipped.sh`: 240 cells on the shipped inputs at 1, 2, 4, 8 and all threads, against `data/box_reference.csv` | `identity_shipped/`, `hashes/` | Tables 2 and 3 |
| `sweep` | `run/scaling_run.py --serial`: 27 inputs, k = 64, 256, 512: sort, exact Wilber, full (`tuned` in the logs), Sig5 | `scaling/runs.csv`, `scaling/run.log` | Tables 9 and 10, serial and Wilber times |
| `bigthr` | `run/scaling_run.py --big-threads`: nine inputs of 4M values or more, k = 256, 1 to 16 threads | `scaling/runs.csv` | Table 5, Figure 1, thread speedups |
| `real` | repeated calls on audio, GPT-2 h17 and h35 (3 sessions of 5 calls) | `real/cells.log` | speedup ranges on the real inputs |
| `e2e` | `run/e2e.sh --small --large`: unsorted calls, `std::sort` and the parallel sort | `e2e/runs.csv` | Table 6, e2e rows of Table 3 |
| `timer` | clock resolution | `timer/timer.log` | timer check in Section 4 |
| `bwtax` | triad bandwidth, phase sweeps, standalone ordered passes | `bwtax/{stream,phases,tax}/cells.log` | Sections 5.4 and 5.5 |
| `controls` | Boost.Sort and Wilber controls, stock versus relaxed fit at 1 to 16 threads | `controls/{e2e,wilber,fit}.log` | sort and Wilber controls, relaxed fit |
| `collapse` | Collapse stock path versus compact path, 1 to 16 threads | `collapse/cells.log` | cross-check of Table 7 |
| `spread` | six inputs of 2^22 and 2^23 values, Sig5 and full at 1, 8 and 16 threads, 3 sessions of 5 calls; Collapse split, relaxed control, guard loop, Wilber DP | `spread/{head,coll,ctrl,guard,wilber}/cells.log`, `spread/input.txt` | headline speedup range, Table 7, Sections 5.4 and 5.5 |
| `fma` | floating-point contraction check with the local compiler | `fma/summary.txt` | Table 4, GCC and Apple clang rows (Clang 19.1.7 and `-ffast-math`: `run/fma.sh` with `CXX=clang++-19 FMA_TAG=fma_clang19`, and `run/fma_fastmath.sh`) |
| `stress` | `run/stress.sh`: stress set, targeted tests, proof models | `stress/` | Table 2 |
| `ctest` | `run/ctest.sh`: the library's CMake tests (8 on macOS, 9 on Linux) | `ctest/` | Table 2, unit tests |
| `sanitizers` | `run/sanitizers.sh`: ASan with UBSan, then TSan, on the tests and two stress programs | `sanitizers/{asan,tsan}/summary.txt` | Table 2, sanitizers |
| `guard_pool` | `run/guard_pool.sh`: pool rounding mode, inputs near the largest double, weighted guard, each against `checks/expected/` | `guard_pool/summary.txt` | Section 3.1 |
| `vs_serial` | `run/vs_serial.sh`: 800 public-API cases against serial lex1dx 0.1.5, rebuilt by reversing the patch | `vs_serial/summary.txt` | Table 2, comparison with 0.1.5 |
| `collapse_threads` (script) | `run/collapse_threads.sh`: Collapse of full (method `tuned`) at every thread count from 1 to 16 on uniform 2^23 input, k=256. Not a step of `final.sh`. From the repository root or from `replication/`: `bash run/collapse_threads.sh` | `collapse_threads/summary.txt` | Table 8 |
| `range_check_removed` (script) | `run/range_check_removed.sh`: seven weighted cases at 1 and 8 threads against a scratch copy of the library with the two weighted range-check throws removed. Not a step of `final.sh`. From `replication/`: `bash run/range_check_removed.sh` | `range_check_removed/range_check_removed.out` | Section 3.7, the build without the range check |
| `sig5_serial_exceptions` (script) | `run/sig5_serial_exceptions.sh`: the Sig5 stress test with a counter for serial exceptions in the complete-fit part. Not a step of `final.sh`. From `replication/`: `bash run/sig5_serial_exceptions.sh` | `sig5_serial_exceptions/sig5_serial_exceptions.out` | Section 3.7, 117,504 cases and 0 serial exceptions |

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

Mac paths are under `results/mac_run_20261202/final/` (abbreviated `M/`) and `results/mac_run_20261202/` (`M0/`). Box paths are under `results/box_out/`.

| Paper item | Step | Result file in this repository | Rebuilt by `scripts/figs_tables.sh` |
|---|---|---|---|
| Table 1 (phases) | none, descriptive | | |
| Table 2 (verification), Mac column | `stress`, `ctest`, `sanitizers`, `vs_serial`, `guard_pool` | `M/stress/*.log`, `M/ctest/ctest.log`, `M/sanitizers/{asan,tsan}/summary.txt`, `M/vs_serial/summary.txt`, `M/guard_pool/summary.txt` | |
| Table 2 (verification), box column | the same steps | `results/box_out/` (see its `README.md`) | |
| Table 3 (cross-platform) | `identity`, `e2e` | `M/identity_shipped/identity.csv` against `replication/data/box_reference.csv`; `M/e2e/runs.csv`; `M0/identity/summary.txt` | |
| Table 4 (contraction), Apple clang rows | `fma` | `M/fma/summary.txt` | |
| Table 4 (contraction), GCC and Clang 19.1.7 rows | `fma`, `fma_fastmath.sh` | `results/box_out/` | |
| Table 5 (thread sweep) | `bigthr` | `M/scaling/runs.csv` | yes, `tables/tab_threads_phase.tex` |
| Figure 1 (phase breakdown) | `bigthr` | `M/scaling/runs.csv` | yes, `figs/fig_phase_breakdown.pdf` |
| Table 6 (end-to-end) | `e2e` | `M/e2e/runs.csv` | |
| Table 7 (Collapse split) | `spread` | `M/spread/coll/cells.log` | |
| Table 8 (Collapse thread scan) | `run/collapse_threads.sh` | `M0/collapse_threads/summary.txt` | |
| Table 9 (REE) | `sweep` | `M/scaling/runs.csv` | yes, `tables/tab_ree.tex` |
| Table 10 (memory) | `bigthr` | `M/scaling/runs.csv` | yes, `tables/tab_memory.tex` |
| Table 11 (discarded designs) | none | `replication/docs/discarded_designs.md` | |
| Table 12 (package index) | none | this README | |
| Bandwidth, ordered passes, relaxed fit, guard loop | `bwtax`, `controls`, `spread` | `M/bwtax/`, `M/controls/`, `M/spread/` | |
| Timer check, Mac | `timer` | `M/timer/timer.log` | |
| Real-input speedups | `real` | `M/real/cells.log` | |
| Section 3.7, range check removed | `run/range_check_removed.sh` | `results/box_out/range_check_removed/` against `replication/checks/expected/range_check_removed.out` | |
| Section 3.7, Sig5 serial exceptions | `run/sig5_serial_exceptions.sh` | `results/box_out/sig5_serial_exceptions/` against `replication/checks/expected/sig5_serial_exceptions.out` | |

All timings in the paper come from the Mac. The checks that ran on Linux x86_64 with GCC 14.2 (the box) are the reference outputs for the cross-platform check, the Linux contraction builds with GCC and Clang 19.1.7, the box column of Table 2, the pool constructor test, the build without the weighted range check, and the Sig5 serial-exception counter; their outputs are in `results/box_out/`, apart from `replication/data/box_reference.csv` and `replication/checks/expected/`, which hold the recorded expected outputs. The Mac also ran ctest, the sanitizers, the pool rounding and range-guard checks, and the serial-path comparison. Four numbers are quoted from the lex1dx paper (doi:10.5281/zenodo.24543220).

To check the rebuilt items:

```
pip install -r requirements.txt
bash scripts/figs_tables.sh                      # from results/mac_run_20261202/final; expect "same" for all four files
bash scripts/figs_tables.sh replication/out      # from your own run
```

The three fragments and Figure 1 are named by content (`tab_threads_phase`, `tab_ree`, `tab_memory`, `fig_phase_breakdown`), not by table number. The script writes fresh copies under `regen/`. To refresh the committed copies after a paper restructure, copy those files into `tables/` and `figs/` and update the table numbers in this README if they change.

To check the results files against their hashes: `cd results && shasum -a 256 -c SHA256SUMS` (or `sha256sum -c SHA256SUMS`). The file lists every file under `results/` except itself.

## Results

### Mac run: `results/mac_run_20261202/`

The Mac run used an Apple M3 Max (16 hardware threads), macOS 15.8.1 and Apple clang 17.0.0. It ran on 2 December 2026 from 12:19 to 13:03 (America/New_York, 2664 s) as one invocation of `replication/run/toms_full.sh`, with the real inputs present, on lex1dx commit `b5ae34f` (git tree `bb6338f9`). The folder is the tarball the script wrote (`toms_full-Mina-20261202T121908.tar.gz`, sha256 `9d641d86f443b6f9ad15dc0bce61543037fb9e0618e415589037865dc60a0e47`), unpacked; only the line endings of its CSV files were changed from CRLF to LF (see `results/SOURCES.md`).

- `identity/` is the identity gate, which runs first: a battery and the 36 paper dumps at 1, 2, 4 and 8 threads (and the default), and the two-input `idt2` check. The gate passes on cross-thread equality on that machine (`identity_failures=0`). Comparisons with the Linux box's hashes are printed as `INFO` and are not pass criteria, because the normal and lognormal inputs depend on the local NumPy and libm.
- `final/` is `out/` of `run/final.sh`: all sixteen steps. `final/identity_shipped/` holds the 240 shipped-input cells: 0 mismatches against one thread and against `replication/data/box_reference.csv`. Counts of the last four steps: ctest 8/8 (no `test_pool_ctor_fail` on macOS), sanitizers 17 runs (ASan 9, TSan 8) with 0 reports, guard_pool 3/3, vs_serial 800 cases with 736 identical, 64 guard rejects and 0 other differences.
- `collapse_threads/` is the Collapse thread scan behind Table 8: Collapse of full (method `tuned`) on uniform 2^23 input, k=256, five repeats at each thread count from 1 to 16, one result hash at all 85 timed calls.
- `EXIT.txt`, `run_header.txt` and `README.txt` are the script's own notes. The `README.txt` points at result folders of an earlier layout; the names under `final/` are the ones in this repository.
- The logs keep the absolute paths and the host name of the Mac. The `env.txt` of `final/` records the package's patch file and commit `5ce6ecc` from the folder it ran in. The library sources of the run were the checkout of `b5ae34f`: `lex1dx_cpp_sha256` and `par_hpp_sha256` in that `env.txt` equal the values in `replication/MANIFEST.sha256`.
- `replication/data/toms_mac_pins.txt` lists the hashes of the Mac's generated synthetic inputs (informational), and `replication/data/toms_paper_dumps/` the reference dumps that the gate compares at the thread counts above.

### Box outputs: `results/box_out/`

`results/box_out/README.md` describes the Linux x86_64 outputs behind the box column of Table 2, every row of Table 4 that ran on Linux, and the two Section 3.7 checks, and how they were produced.

## License

The code (`run/`, `replication/run/`, `replication/bench/` except vendored code, `replication/stress/`, `replication/proof/`, `scripts/`, `replication/assemble.sh`, `misc/gpt2_fetch.py`) is under the MIT License (`LICENSE`). The library in `replication/lex1dx/` keeps its own MIT license and notices. Vendored code keeps its license: Boost Software License 1.0 for `replication/vendor/boost_sort/`, MIT for `replication/bench/weighted_wilber/` and `replication/lex1dx/third_party/kmeans1d/`.

The figures, tables and results data are under Creative Commons Attribution 4.0 International (`LICENSE-CC-BY-4.0`), © 2026 Sriram Natarajan.

The real inputs are not redistributed here. The audio recording is CC BY 4.0 by its original authors (Carnatic Varnam Dataset, doi:10.34810/DATA2311). The GPT-2 Large weights are under the MIT license from OpenAI via Hugging Face.
