# Checks run by run/guard_pool.sh, run/vs_serial.sh, run/range_check_removed.sh and run/sig5_serial_exceptions.sh

- `r1b_fenv.cpp`: a pool created under downward rounding, then fits at 7 and 8 threads under round-to-nearest, compared with one thread.
- `r2_dblmax.cpp`: inputs near the largest finite double, at 1 and 8 threads.
- `r2a_weighted.cpp`: the weighted range guard, eight weighted cases at 1 and 8 threads.
- `cmp015.cpp`: 800 public-API cases, one line of output hashes per case, for the comparison with lex1dx 0.1.5.
- `common.hpp`: thread settings and hashing for the first two programs.
- `range_check_removed.cpp`: seven weighted cases at 1 and 8 threads, built against a scratch copy of the library with the weighted range check removed (`run/range_check_removed.sh`).
- `sig5_serial_exceptions.cpp`: the Sig5 stress test with a counter for serial exceptions in the complete-fit part (`run/sig5_serial_exceptions.sh`).

`expected/` holds the outputs of this library (lex1dx commit `b5ae34f` on `dev-0.2.0-on-0.1.7`) built with GCC 14.2 on the Linux box.

`expected/r1b_fenv.out`, `r2_dblmax.out` and `r2a_weighted.out` are unchanged from the earlier library revision, and the library at `b5ae34f` reproduces them. `guard_pool.sh` compares each output with these files byte for byte. A run on the box with GCC 14.2 matched all three, and so did a run with Clang 19.1.7 (`results/box_out/final_part1/guard_pool/`, `results/box_out/guard_pool_clang19/`). A run of the same programs on the Mac matched too (`results/mac_run_20261202/final/guard_pool/`).

`expected/range_check_removed.out` and `expected/sig5_serial_exceptions.out` are the outputs of those two scripts on the Linux box at the same revision. The scripts compare their output with these files byte for byte. The recorded range-check-removed output has one weight-sum throw, three non-finite SSEs (one NaN, two infinite) and one SSE of 0 among the four range-rejected cases, and two finite returns. The recorded Sig5 output has 42,336 + 6,048 + 69,120 = 117,504 cases and `serial_exceptions_in_C=0`. Copies of the box runs are in `results/box_out/`.
