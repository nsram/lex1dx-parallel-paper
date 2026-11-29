# Other discarded designs (lex1dx 0.2, TOMS draft v1.6)

These designs were tried and dropped. The two that would break bit identity (chunked prefix sums, fast-math and FMA contraction) and the Wilber tie case are in Section 6 of the paper.
Numbers are from the runs named in `numbers.csv`.

| Design | Why it was dropped |
|---|---|
| Hand-written parallel sort-merge | Replaced by Boost.Sort, which gives the same unique array with less code. |
| Parallel Refine | Refine was only 0.3 to 3.7 percent of the call at k <= 512. A serial active-set skip that is exact made it 1.4 to 4 times faster instead. |
| Two-bin Refine moves (r=2) | Lower mean REE over 600 cases (0.014275 vs 0.015483 percent), but worse than the one-bin version in 19 cases; not adopted. Changes accuracy of the serial method. |
| Refine inside Collapse | Final REE moved in both directions; dropped. Changes accuracy of the serial method. |
| Cube-root seeding of Collapse | Collapse time fell from about 60 ms to 7-15 ms, but REE moved in both directions (worst case 0.87 vs 0.58 percent); fails the no-REE-change rule. |

The exact DP on the M groups is not parallelized and no parallel DP was attempted (Section 2 of the paper).
