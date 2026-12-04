# Identity on the shipped input bytes

Datasets: 8. Methods: tuned, sig5. Threads compared: 1, 8.
A row matches serial if bounds_hash, centers_hash, upper_hash, sse_bits, D, Dprime,
refine_sweeps, refine_moves, solver, k_eff and sig equal the local threads=1 row.
A row matches the box if those same fields equal the shipped box-reference row
for that (dataset, method, k). The box reference was produced on Linux x86_64
from the same shipped little-endian .f64 files (see data/box_reference.csv).

Compared cells: 96.
Mismatches vs local threads=1: 0.
Box reference used: yes, data/box_reference.csv.
Mismatches vs box reference: 94.
Compared groups missing from box reference: 0.

**FAIL**: serial_mismatches=0  box_mismatches=94  missing_box=0.
- audio_prefix_n65536 sig5 k=64 threads=1: box: centers_hash:54baca780cfa91fc!=1a6d4b2773018199; sse_bits:3fec7560553782dd!=3fec7560553782db
- audio_prefix_n65536 sig5 k=64 threads=8: box: centers_hash:54baca780cfa91fc!=1a6d4b2773018199; sse_bits:3fec7560553782dd!=3fec7560553782db
- audio_prefix_n65536 sig5 k=256 threads=1: box: centers_hash:7dd5b2f2c89ba4ce!=209ea249bedb1073
- audio_prefix_n65536 sig5 k=256 threads=8: box: centers_hash:7dd5b2f2c89ba4ce!=209ea249bedb1073
- audio_prefix_n65536 sig5 k=512 threads=1: box: centers_hash:1d10912609ef1704!=89a308214cf578a4; sse_bits:3f8ac1e76785e31e!=3f8ac1e76785e320
- audio_prefix_n65536 sig5 k=512 threads=8: box: centers_hash:1d10912609ef1704!=89a308214cf578a4; sse_bits:3f8ac1e76785e31e!=3f8ac1e76785e320
- audio_prefix_n65536 tuned k=64 threads=1: box: centers_hash:f131f6a06f64ff5a!=4e9db1754a24260a; sse_bits:3fec75562aa3d819!=3fec75562aa3d817
- audio_prefix_n65536 tuned k=64 threads=8: box: centers_hash:f131f6a06f64ff5a!=4e9db1754a24260a; sse_bits:3fec75562aa3d819!=3fec75562aa3d817
- audio_prefix_n65536 tuned k=256 threads=1: box: centers_hash:0922770d2a71d348!=05b73e6b0332163e; sse_bits:3fab99cbb0d5a90f!=3fab99cbb0d5a911
- audio_prefix_n65536 tuned k=256 threads=8: box: centers_hash:0922770d2a71d348!=05b73e6b0332163e; sse_bits:3fab99cbb0d5a90f!=3fab99cbb0d5a911
- audio_prefix_n65536 tuned k=512 threads=1: box: centers_hash:ed97e9c3dab8fd14!=af006e01b8740990
- audio_prefix_n65536 tuned k=512 threads=8: box: centers_hash:ed97e9c3dab8fd14!=af006e01b8740990
- gpt2_h17_prefix_n65536 sig5 k=64 threads=1: box: centers_hash:2ad9c851193727c5!=414b36df94690a3f
- gpt2_h17_prefix_n65536 sig5 k=64 threads=8: box: centers_hash:2ad9c851193727c5!=414b36df94690a3f
- gpt2_h17_prefix_n65536 sig5 k=256 threads=1: box: centers_hash:9c10bd53029b8017!=dfcbdc99f2439300
- gpt2_h17_prefix_n65536 sig5 k=256 threads=8: box: centers_hash:9c10bd53029b8017!=dfcbdc99f2439300
- gpt2_h17_prefix_n65536 sig5 k=512 threads=1: box: centers_hash:f455bc809c580fd9!=de8d61c4399112a7; sse_bits:3f5a79a902beda42!=3f5a79a902beda41
- gpt2_h17_prefix_n65536 sig5 k=512 threads=8: box: centers_hash:f455bc809c580fd9!=de8d61c4399112a7; sse_bits:3f5a79a902beda42!=3f5a79a902beda41
- gpt2_h17_prefix_n65536 tuned k=64 threads=1: box: centers_hash:ab9737bc63335ddd!=18de23c65345bf9c
- gpt2_h17_prefix_n65536 tuned k=64 threads=8: box: centers_hash:ab9737bc63335ddd!=18de23c65345bf9c
- gpt2_h17_prefix_n65536 tuned k=256 threads=1: box: centers_hash:3315dbcdb3eebed9!=2c49ef9d53a3c562
- gpt2_h17_prefix_n65536 tuned k=256 threads=8: box: centers_hash:3315dbcdb3eebed9!=2c49ef9d53a3c562
- gpt2_h17_prefix_n65536 tuned k=512 threads=1: box: centers_hash:b521fb9a8ab229ff!=453c4ea1f026fb34
- gpt2_h17_prefix_n65536 tuned k=512 threads=8: box: centers_hash:b521fb9a8ab229ff!=453c4ea1f026fb34
- lognormal_n16384 sig5 k=64 threads=1: box: centers_hash:fd98dd64fea8a29b!=df8db657fc84b4d0; sse_bits:40433f9b1939aa1c!=40433f9b1939aa1b
- lognormal_n16384 sig5 k=64 threads=8: box: centers_hash:fd98dd64fea8a29b!=df8db657fc84b4d0; sse_bits:40433f9b1939aa1c!=40433f9b1939aa1b
- lognormal_n16384 sig5 k=256 threads=1: box: centers_hash:efdf358f13912d15!=a2f5882b33a4ff3d; sse_bits:3ff8df39eb54a37e!=3ff8df39eb54a37f
- lognormal_n16384 sig5 k=256 threads=8: box: centers_hash:efdf358f13912d15!=a2f5882b33a4ff3d; sse_bits:3ff8df39eb54a37e!=3ff8df39eb54a37f
- lognormal_n16384 sig5 k=512 threads=1: box: centers_hash:89dd7d1dc6786841!=d01727ed026d64b1; sse_bits:3fd308032daaf15e!=3fd308032daaf15d
- lognormal_n16384 sig5 k=512 threads=8: box: centers_hash:89dd7d1dc6786841!=d01727ed026d64b1; sse_bits:3fd308032daaf15e!=3fd308032daaf15d
- lognormal_n16384 tuned k=64 threads=1: box: centers_hash:f54a61b94af4eec5!=daba667f7e36b372; sse_bits:40433f9b35966bef!=40433f9b35966bee
- lognormal_n16384 tuned k=64 threads=8: box: centers_hash:f54a61b94af4eec5!=daba667f7e36b372; sse_bits:40433f9b35966bef!=40433f9b35966bee
- lognormal_n16384 tuned k=256 threads=1: box: centers_hash:400fb29db9090782!=50f3089b6b48d706; sse_bits:3ff8df3b2b4e9fda!=3ff8df3b2b4e9fdb
- lognormal_n16384 tuned k=256 threads=8: box: centers_hash:400fb29db9090782!=50f3089b6b48d706; sse_bits:3ff8df3b2b4e9fda!=3ff8df3b2b4e9fdb
- lognormal_n16384 tuned k=512 threads=1: box: centers_hash:89dd7d1dc6786841!=d01727ed026d64b1; sse_bits:3fd308032daaf15e!=3fd308032daaf15d
- lognormal_n16384 tuned k=512 threads=8: box: centers_hash:89dd7d1dc6786841!=d01727ed026d64b1; sse_bits:3fd308032daaf15e!=3fd308032daaf15d
- lognormal_n65536 sig5 k=64 threads=1: box: centers_hash:760f5a0248443ca7!=202d1ba8d9207bfc
- lognormal_n65536 sig5 k=64 threads=8: box: centers_hash:760f5a0248443ca7!=202d1ba8d9207bfc
- lognormal_n65536 sig5 k=256 threads=1: box: centers_hash:ac9d7cd0ab6e602b!=da76d090364f3fce
- lognormal_n65536 sig5 k=256 threads=8: box: centers_hash:ac9d7cd0ab6e602b!=da76d090364f3fce
- lognormal_n65536 sig5 k=512 threads=1: box: centers_hash:3482942e61701670!=dd829186d58d844c
- lognormal_n65536 sig5 k=512 threads=8: box: centers_hash:3482942e61701670!=dd829186d58d844c
- lognormal_n65536 tuned k=64 threads=1: box: centers_hash:1f56d7cddfe5349d!=aa0a4fa7f19acb3a
- lognormal_n65536 tuned k=64 threads=8: box: centers_hash:1f56d7cddfe5349d!=aa0a4fa7f19acb3a
- lognormal_n65536 tuned k=256 threads=1: box: centers_hash:4a978ad60248bf75!=b63d3b3d88cc4f9c
- lognormal_n65536 tuned k=256 threads=8: box: centers_hash:4a978ad60248bf75!=b63d3b3d88cc4f9c
- lognormal_n65536 tuned k=512 threads=1: box: centers_hash:af7726c05923f065!=ac344086bbfdd451
- lognormal_n65536 tuned k=512 threads=8: box: centers_hash:af7726c05923f065!=ac344086bbfdd451
- normal_n16384 sig5 k=64 threads=1: box: centers_hash:98f12c6f1ade9b93!=84737733e4667edf
- normal_n16384 sig5 k=64 threads=8: box: centers_hash:98f12c6f1ade9b93!=84737733e4667edf
- normal_n16384 sig5 k=256 threads=1: box: centers_hash:3b35882a3f7dd3d6!=cbe3e1e7357b68d5; sse_bits:3fe10e38d8d5b6ec!=3fe10e38d8d5b6ee
- normal_n16384 sig5 k=256 threads=8: box: centers_hash:3b35882a3f7dd3d6!=cbe3e1e7357b68d5; sse_bits:3fe10e38d8d5b6ec!=3fe10e38d8d5b6ee
- normal_n16384 sig5 k=512 threads=1: box: centers_hash:9be0c3f8903dabf7!=39f7e823c8da7a17; sse_bits:3fbeb697d303a349!=3fbeb697d303a34a
- normal_n16384 sig5 k=512 threads=8: box: centers_hash:9be0c3f8903dabf7!=39f7e823c8da7a17; sse_bits:3fbeb697d303a349!=3fbeb697d303a34a
- normal_n16384 tuned k=64 threads=1: box: centers_hash:98f12c6f1ade9b93!=84737733e4667edf
- normal_n16384 tuned k=64 threads=8: box: centers_hash:98f12c6f1ade9b93!=84737733e4667edf
- normal_n16384 tuned k=256 threads=1: box: centers_hash:3b35882a3f7dd3d6!=cbe3e1e7357b68d5; sse_bits:3fe10e38d8d5b6ec!=3fe10e38d8d5b6ee
- normal_n16384 tuned k=256 threads=8: box: centers_hash:3b35882a3f7dd3d6!=cbe3e1e7357b68d5; sse_bits:3fe10e38d8d5b6ec!=3fe10e38d8d5b6ee
- normal_n16384 tuned k=512 threads=1: box: centers_hash:9be0c3f8903dabf7!=39f7e823c8da7a17; sse_bits:3fbeb697d303a349!=3fbeb697d303a34a
- normal_n16384 tuned k=512 threads=8: box: centers_hash:9be0c3f8903dabf7!=39f7e823c8da7a17; sse_bits:3fbeb697d303a349!=3fbeb697d303a34a
- normal_n65536 sig5 k=64 threads=1: box: centers_hash:cf19b0631a217418!=bbaafc489ec944c9
- normal_n65536 sig5 k=64 threads=8: box: centers_hash:cf19b0631a217418!=bbaafc489ec944c9
- normal_n65536 sig5 k=256 threads=1: box: centers_hash:1252826fca082e75!=9f2a5edcc2361b1d; sse_bits:4003a3df8e17300f!=4003a3df8e17300e
- normal_n65536 sig5 k=256 threads=8: box: centers_hash:1252826fca082e75!=9f2a5edcc2361b1d; sse_bits:4003a3df8e17300f!=4003a3df8e17300e
- normal_n65536 sig5 k=512 threads=1: box: centers_hash:5baec76545474bc9!=77958667b2a45338
- normal_n65536 sig5 k=512 threads=8: box: centers_hash:5baec76545474bc9!=77958667b2a45338
- normal_n65536 tuned k=256 threads=1: box: centers_hash:f325e7a13c74ca87!=d390d2fd19c3a5ea; sse_bits:4003a3f061dcc092!=4003a3f061dcc093
- normal_n65536 tuned k=256 threads=8: box: centers_hash:f325e7a13c74ca87!=d390d2fd19c3a5ea; sse_bits:4003a3f061dcc092!=4003a3f061dcc093
- normal_n65536 tuned k=512 threads=1: box: centers_hash:7cb072c793476e43!=cb0b3feac94d301a; sse_bits:3fe2a4bd9a4b6306!=3fe2a4bd9a4b6307
- normal_n65536 tuned k=512 threads=8: box: centers_hash:7cb072c793476e43!=cb0b3feac94d301a; sse_bits:3fe2a4bd9a4b6306!=3fe2a4bd9a4b6307
- uniform_n16384 sig5 k=64 threads=1: box: centers_hash:ca962c3fc459d4a9!=7c86fdf43794f42a; sse_bits:3fd48a8bb4501dbc!=3fd48a8bb4501dbd
- uniform_n16384 sig5 k=64 threads=8: box: centers_hash:ca962c3fc459d4a9!=7c86fdf43794f42a; sse_bits:3fd48a8bb4501dbc!=3fd48a8bb4501dbd
- uniform_n16384 sig5 k=256 threads=1: box: centers_hash:99d12c8b44e53c1c!=5e11f08ef49a73d6
- uniform_n16384 sig5 k=256 threads=8: box: centers_hash:99d12c8b44e53c1c!=5e11f08ef49a73d6
- uniform_n16384 sig5 k=512 threads=1: box: centers_hash:344493b027c2cc8a!=dbe6907230ac370a
- uniform_n16384 sig5 k=512 threads=8: box: centers_hash:344493b027c2cc8a!=dbe6907230ac370a
- uniform_n16384 tuned k=64 threads=1: box: centers_hash:5dffbc7786a58d79!=834ff18245c314e2; sse_bits:3fd48a8f57f8d4b8!=3fd48a8f57f8d4b9
- uniform_n16384 tuned k=64 threads=8: box: centers_hash:5dffbc7786a58d79!=834ff18245c314e2; sse_bits:3fd48a8f57f8d4b8!=3fd48a8f57f8d4b9
- uniform_n16384 tuned k=256 threads=1: box: centers_hash:99d12c8b44e53c1c!=5e11f08ef49a73d6
- uniform_n16384 tuned k=256 threads=8: box: centers_hash:99d12c8b44e53c1c!=5e11f08ef49a73d6
- uniform_n16384 tuned k=512 threads=1: box: centers_hash:344493b027c2cc8a!=dbe6907230ac370a
- uniform_n16384 tuned k=512 threads=8: box: centers_hash:344493b027c2cc8a!=dbe6907230ac370a
- uniform_n65536 sig5 k=64 threads=1: box: centers_hash:efc6b65188858a11!=ddb61cd8cb1fdae5
- uniform_n65536 sig5 k=64 threads=8: box: centers_hash:efc6b65188858a11!=ddb61cd8cb1fdae5
- uniform_n65536 sig5 k=256 threads=1: box: centers_hash:17d29b730e841cfa!=2dbf95c75b3f6f29
- uniform_n65536 sig5 k=256 threads=8: box: centers_hash:17d29b730e841cfa!=2dbf95c75b3f6f29
- uniform_n65536 sig5 k=512 threads=1: box: centers_hash:2f9be2df7d31421f!=e4b802e8e03b6328; sse_bits:3f942c409a4495dd!=3f942c409a4495df
- uniform_n65536 sig5 k=512 threads=8: box: centers_hash:2f9be2df7d31421f!=e4b802e8e03b6328; sse_bits:3f942c409a4495dd!=3f942c409a4495df
- uniform_n65536 tuned k=64 threads=1: box: centers_hash:d1043050f419da6b!=72c9752446164bab; sse_bits:3ff511016034adca!=3ff511016034adcb
- uniform_n65536 tuned k=64 threads=8: box: centers_hash:d1043050f419da6b!=72c9752446164bab; sse_bits:3ff511016034adca!=3ff511016034adcb
- uniform_n65536 tuned k=256 threads=1: box: centers_hash:98dfbddc13a6a52e!=90c1434ec66be169
- uniform_n65536 tuned k=256 threads=8: box: centers_hash:98dfbddc13a6a52e!=90c1434ec66be169
- uniform_n65536 tuned k=512 threads=1: box: centers_hash:864fcd5ed9c0395f!=ada15c8f2bb9daab
- uniform_n65536 tuned k=512 threads=8: box: centers_hash:864fcd5ed9c0395f!=ada15c8f2bb9daab
