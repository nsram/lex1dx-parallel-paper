# Identity on the shipped input bytes

Datasets: 8. Methods: tuned, sig5. Threads compared: 1, 2, 4, 8, max.
A row matches serial if bounds_hash, centers_hash, upper_hash, sse_bits, D, Dprime,
refine_sweeps, refine_moves, solver, k_eff and sig equal the local threads=1 row.
A row matches the box if those same fields equal the shipped box-reference row
for that (dataset, method, k). The box reference was produced on Linux x86_64
from the same shipped little-endian .f64 files (see data/box_reference.csv).

Compared cells: 240.
Mismatches vs local threads=1: 0.
Box reference used: yes, /Users/sriram/Desktop/Learning/Lex/toms/run/lex1dx-parallel-paper/replication/work/toms_run/data/box_reference.csv.
Mismatches vs box reference: 0.
Compared groups missing from box reference: 0.

**PASS**: all 240 compared cells are bit-identical to local serial and to the box reference.
