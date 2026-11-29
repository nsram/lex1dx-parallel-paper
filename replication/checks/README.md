# Checks run by run/guard_pool.sh and run/vs_serial.sh

- `r1b_fenv.cpp`: a pool created under downward rounding, then fits at 7 and 8 threads under round-to-nearest, compared with one thread.
- `r2_dblmax.cpp`: inputs near the largest finite double, at 1 and 8 threads.
- `r2a_weighted.cpp`: the weighted range guard, eight weighted cases at 1 and 8 threads.
- `cmp015.cpp`: 800 public-API cases, one line of output hashes per case, for the comparison with lex1dx 0.1.5.
- `common.hpp`: thread settings and hashing for the first two programs.

`expected/` holds the outputs of this library built with GCC 14.2 on the Linux box (29 Nov 2026).
Clang 19.1.7 on the same box gave byte-identical outputs.
guard_pool.sh compares each output with these files byte for byte.
