# Where the results come from

Two sets of outputs, both for lex1dx commit `b5ae34f` on `dev-0.2.0-on-0.1.7` (the library in `replication/lex1dx/`):

| Folder | Machine | Date (America/New_York) | What it is |
|---|---|---|---|
| `mac_run_20261202/` | Apple M3 Max, 16 hardware threads, macOS 15.8.1, Apple clang 17.0.0 | 2 December 2026, 12:19 to 13:03 | One invocation of `replication/run/toms_full.sh` with the real inputs present: the identity gate (`identity/`), the sixteen steps of `run/final.sh` (`final/`) and `run/collapse_threads.sh` (`collapse_threads/`). The unpacked tarball `toms_full-Mina-20261202T121908.tar.gz`, sha256 `9d641d86f443b6f9ad15dc0bce61543037fb9e0618e415589037865dc60a0e47`. |
| `box_out/` | Linux x86_64, 8 cores, GCC 14.2.0 and Clang 19.1.7 | 2 December 2026, 17:57 to 18:22 | Several invocations of `run/final.sh` steps and the two contraction scripts. `box_out/README.md` lists each folder and its command. |

## Mac run

- The files are as the script wrote them, with one change: the 8 CSV files that Python had written with CRLF line endings now have LF (the repository's `.gitattributes` rule), so the hashes in `SHA256SUMS` hold after a checkout. The logs keep the absolute paths and the host name of the Mac.
- `final/` is the `out/` folder of `run/final.sh`. It holds all sixteen steps, the 240-cell `identity_shipped/`, and `scaling/runs.csv` (342 rows, all `ok`) and `e2e/runs.csv` (96 rows, all `ok`).
- `final/summary.md` and `final/timeline.txt` give the wall time of each step. `EXIT.txt` has the exit codes of the three parts, all 0.
- `identity/summary.txt` is the identity gate: `identity_failures=0`. Lines marked `INFO` compare with the Linux box and are not pass criteria.
- `README.txt` is the script's note; it names result folders of an earlier layout that are no longer in this repository.
- `final/env.txt` records the package's `patches/` file hash and base commit `5ce6ecc` of the folder the run started from. The library sources were those of commit `b5ae34f` (git tree `bb6338f921c2cc2af68513e71fbff7f6ede47c11`, in `run_header.txt`), and the `lex1dx.cpp` and `par.hpp` hashes in `final/env.txt` equal `replication/MANIFEST.sha256`.
- Table sources: Tables 5, 9 and 10 and Figure 1 from `final/scaling/runs.csv`; Table 6 from `final/e2e/runs.csv`; Table 7 from `final/spread/coll/cells.log`; Table 8 from `collapse_threads/summary.txt`; Mac cells of Tables 2, 3 and 4 from `final/{stress,ctest,sanitizers,vs_serial,identity_shipped,fma}/`.

## Box outputs

Described in `box_out/README.md`. Edits to the files as written: absolute paths of the working folder replaced by `replication`, the host name replaced by `box`, and CRLF line endings of CSV files changed to LF.

`box_out/range_check_removed/` and `box_out/sig5_serial_exceptions/` are the 3 December 2026 (America/New_York) runs of `run/range_check_removed.sh` and `run/sig5_serial_exceptions.sh` on the same machine and library revision. The host name in their `env.txt` was replaced by `box`. The `.out` files are byte-identical to `replication/checks/expected/` of the same names.

## Hashes

`SHA256SUMS` lists the hash of every other file in `results/` (`shasum -a 256 -c SHA256SUMS` or `sha256sum -c SHA256SUMS` from this folder).
