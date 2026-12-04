# Identity on the shipped input bytes

Datasets: 8. Methods: tuned, sig5. Threads compared: 1, 8.
A row matches serial if bounds_hash, centers_hash, upper_hash, sse_bits, D, Dprime,
refine_sweeps, refine_moves, solver, k_eff and sig equal the local threads=1 row.
A row matches the box if those same fields equal the shipped box-reference row
for that (dataset, method, k). The box reference was produced on Linux x86_64
from the same shipped little-endian .f64 files (see data/box_reference.csv).

Compared cells: 96.
Mismatches vs local threads=1: 39.
Box reference used: yes, data/box_reference.csv.
Mismatches vs box reference: 96.
Compared groups missing from box reference: 0.

**FAIL**: serial_mismatches=39  box_mismatches=96  missing_box=0.
- audio_prefix_n65536 sig5 k=64 threads=1: box: centers_hash:fd6477a0f35217f3!=1a6d4b2773018199; sse_bits:3fec7560553782d7!=3fec7560553782db; Dprime:54116!=54106; refine_moves:90!=98
- audio_prefix_n65536 sig5 k=64 threads=8: box: centers_hash:fd6477a0f35217f3!=1a6d4b2773018199; sse_bits:3fec7560553782d7!=3fec7560553782db; Dprime:54116!=54106; refine_moves:90!=98
- audio_prefix_n65536 sig5 k=256 threads=1: box: bounds_hash:bfa9f8edc1d773f9!=80b04e406b7478cc; centers_hash:37e2bcd1dc7641ac!=209ea249bedb1073; upper_hash:f2165a381264fc36!=0b2c78cdfd9f4314; sse_bits:3fab99bdfae2acdb!=3fab99be4311ac43; Dprime:54116!=54106; refine_moves:184!=189
- audio_prefix_n65536 sig5 k=256 threads=8: box: bounds_hash:bfa9f8edc1d773f9!=80b04e406b7478cc; centers_hash:37e2bcd1dc7641ac!=209ea249bedb1073; upper_hash:f2165a381264fc36!=0b2c78cdfd9f4314; sse_bits:3fab99bdfae2acdb!=3fab99be4311ac43; Dprime:54116!=54106; refine_moves:184!=189
- audio_prefix_n65536 sig5 k=512 threads=1: box: centers_hash:37c13428fd8f5af9!=89a308214cf578a4; sse_bits:3f8ac1e76785e31e!=3f8ac1e76785e320; Dprime:54116!=54106
- audio_prefix_n65536 sig5 k=512 threads=8: sse_bits:3f8ac1e76785e31f!=3f8ac1e76785e31e | box: centers_hash:37c13428fd8f5af9!=89a308214cf578a4; sse_bits:3f8ac1e76785e31f!=3f8ac1e76785e320; Dprime:54116!=54106
- audio_prefix_n65536 tuned k=64 threads=1: box: centers_hash:8ae0a16f9c979d0a!=4e9db1754a24260a; sse_bits:3fec75562aa3d81f!=3fec75562aa3d817
- audio_prefix_n65536 tuned k=64 threads=8: sse_bits:3fec75562aa3d821!=3fec75562aa3d81f | box: centers_hash:8ae0a16f9c979d0a!=4e9db1754a24260a; sse_bits:3fec75562aa3d821!=3fec75562aa3d817
- audio_prefix_n65536 tuned k=256 threads=1: box: centers_hash:f8ff16dabd2d4b6b!=05b73e6b0332163e; sse_bits:3fab99cbb0d5a910!=3fab99cbb0d5a911
- audio_prefix_n65536 tuned k=256 threads=8: sse_bits:3fab99cbb0d5a912!=3fab99cbb0d5a910 | box: centers_hash:f8ff16dabd2d4b6b!=05b73e6b0332163e; sse_bits:3fab99cbb0d5a912!=3fab99cbb0d5a911
- audio_prefix_n65536 tuned k=512 threads=1: box: centers_hash:0208cd1026cda680!=af006e01b8740990; sse_bits:3f8ac1ec76e5dab2!=3f8ac1ec76e5dab0
- audio_prefix_n65536 tuned k=512 threads=8: sse_bits:3f8ac1ec76e5daae!=3f8ac1ec76e5dab2 | box: centers_hash:0208cd1026cda680!=af006e01b8740990; sse_bits:3f8ac1ec76e5daae!=3f8ac1ec76e5dab0
- gpt2_h17_prefix_n65536 sig5 k=64 threads=1: box: centers_hash:c8cf90b1b0ce36ca!=414b36df94690a3f; sse_bits:3fbe6e9647d47692!=3fbe6e9647d4768f
- gpt2_h17_prefix_n65536 sig5 k=64 threads=8: sse_bits:3fbe6e9647d47690!=3fbe6e9647d47692 | box: centers_hash:c8cf90b1b0ce36ca!=414b36df94690a3f; sse_bits:3fbe6e9647d47690!=3fbe6e9647d4768f
- gpt2_h17_prefix_n65536 sig5 k=256 threads=1: box: centers_hash:b3f266acf4682655!=dfcbdc99f2439300; sse_bits:3f7c0943c78e35e1!=3f7c0943c78e35de
- gpt2_h17_prefix_n65536 sig5 k=256 threads=8: sse_bits:3f7c0943c78e35e0!=3f7c0943c78e35e1 | box: centers_hash:b3f266acf4682655!=dfcbdc99f2439300; sse_bits:3f7c0943c78e35e0!=3f7c0943c78e35de
- gpt2_h17_prefix_n65536 sig5 k=512 threads=1: box: centers_hash:a92fb10e96bf1f33!=de8d61c4399112a7; sse_bits:3f5a79a902beda3d!=3f5a79a902beda41
- gpt2_h17_prefix_n65536 sig5 k=512 threads=8: sse_bits:3f5a79a902beda42!=3f5a79a902beda3d | box: centers_hash:a92fb10e96bf1f33!=de8d61c4399112a7; sse_bits:3f5a79a902beda42!=3f5a79a902beda41
- gpt2_h17_prefix_n65536 tuned k=64 threads=1: box: centers_hash:b323e035dc40214d!=18de23c65345bf9c; sse_bits:3fbe6e9865aef91a!=3fbe6e9865aef917
- gpt2_h17_prefix_n65536 tuned k=64 threads=8: box: centers_hash:b323e035dc40214d!=18de23c65345bf9c; sse_bits:3fbe6e9865aef91a!=3fbe6e9865aef917
- gpt2_h17_prefix_n65536 tuned k=256 threads=1: box: centers_hash:37bf5330e36fad82!=2c49ef9d53a3c562; sse_bits:3f7c0941d64e5ee9!=3f7c0941d64e5ee5
- gpt2_h17_prefix_n65536 tuned k=256 threads=8: sse_bits:3f7c0941d64e5eea!=3f7c0941d64e5ee9 | box: centers_hash:37bf5330e36fad82!=2c49ef9d53a3c562; sse_bits:3f7c0941d64e5eea!=3f7c0941d64e5ee5
- gpt2_h17_prefix_n65536 tuned k=512 threads=1: box: centers_hash:59fd8bba4e7018db!=453c4ea1f026fb34; sse_bits:3f5a79a526bb8f19!=3f5a79a526bb8f1d
- gpt2_h17_prefix_n65536 tuned k=512 threads=8: sse_bits:3f5a79a526bb8f1f!=3f5a79a526bb8f19 | box: centers_hash:59fd8bba4e7018db!=453c4ea1f026fb34; sse_bits:3f5a79a526bb8f1f!=3f5a79a526bb8f1d
- lognormal_n16384 sig5 k=64 threads=1: box: centers_hash:1863f353a9b43414!=df8db657fc84b4d0; sse_bits:40433f9b1939aa1e!=40433f9b1939aa1b
- lognormal_n16384 sig5 k=64 threads=8: sse_bits:40433f9b1939aa20!=40433f9b1939aa1e | box: centers_hash:1863f353a9b43414!=df8db657fc84b4d0; sse_bits:40433f9b1939aa20!=40433f9b1939aa1b
- lognormal_n16384 sig5 k=256 threads=1: box: centers_hash:206e227928747829!=a2f5882b33a4ff3d; sse_bits:3ff8df39eb54a37d!=3ff8df39eb54a37f
- lognormal_n16384 sig5 k=256 threads=8: sse_bits:3ff8df39eb54a37e!=3ff8df39eb54a37d | box: centers_hash:206e227928747829!=a2f5882b33a4ff3d; sse_bits:3ff8df39eb54a37e!=3ff8df39eb54a37f
- lognormal_n16384 sig5 k=512 threads=1: box: centers_hash:e9ec350e95b3a2d6!=d01727ed026d64b1
- lognormal_n16384 sig5 k=512 threads=8: sse_bits:3fd308032daaf15b!=3fd308032daaf15d | box: centers_hash:e9ec350e95b3a2d6!=d01727ed026d64b1; sse_bits:3fd308032daaf15b!=3fd308032daaf15d
- lognormal_n16384 tuned k=64 threads=1: box: centers_hash:97b2c4a05db2f0c6!=daba667f7e36b372; sse_bits:40433f9b35966bf0!=40433f9b35966bee
- lognormal_n16384 tuned k=64 threads=8: sse_bits:40433f9b35966bf2!=40433f9b35966bf0 | box: centers_hash:97b2c4a05db2f0c6!=daba667f7e36b372; sse_bits:40433f9b35966bf2!=40433f9b35966bee
- lognormal_n16384 tuned k=256 threads=1: box: centers_hash:a753a411c0ed2613!=50f3089b6b48d706; sse_bits:3ff8df3b2b4e9fd9!=3ff8df3b2b4e9fdb
- lognormal_n16384 tuned k=256 threads=8: sse_bits:3ff8df3b2b4e9fdb!=3ff8df3b2b4e9fd9 | box: centers_hash:a753a411c0ed2613!=50f3089b6b48d706
- lognormal_n16384 tuned k=512 threads=1: box: centers_hash:e9ec350e95b3a2d6!=d01727ed026d64b1
- lognormal_n16384 tuned k=512 threads=8: sse_bits:3fd308032daaf15b!=3fd308032daaf15d | box: centers_hash:e9ec350e95b3a2d6!=d01727ed026d64b1; sse_bits:3fd308032daaf15b!=3fd308032daaf15d
- lognormal_n65536 sig5 k=64 threads=1: box: centers_hash:2369da2c4bd0d81f!=202d1ba8d9207bfc; sse_bits:406952aeb988b28c!=406952aeb988b28a
- lognormal_n65536 sig5 k=64 threads=8: sse_bits:406952aeb988b28d!=406952aeb988b28c | box: centers_hash:2369da2c4bd0d81f!=202d1ba8d9207bfc; sse_bits:406952aeb988b28d!=406952aeb988b28a
- lognormal_n65536 sig5 k=256 threads=1: box: centers_hash:ebd6948419277d4e!=da76d090364f3fce; sse_bits:4024196a665eeffe!=4024196a665eefff
- lognormal_n65536 sig5 k=256 threads=8: sse_bits:4024196a665eeffc!=4024196a665eeffe | box: centers_hash:ebd6948419277d4e!=da76d090364f3fce; sse_bits:4024196a665eeffc!=4024196a665eefff
- lognormal_n65536 sig5 k=512 threads=1: box: centers_hash:c78bd3ac09274661!=dd829186d58d844c; sse_bits:4000dfd14966dd96!=4000dfd14966dd97
- lognormal_n65536 sig5 k=512 threads=8: sse_bits:4000dfd14966dd99!=4000dfd14966dd96 | box: centers_hash:c78bd3ac09274661!=dd829186d58d844c; sse_bits:4000dfd14966dd99!=4000dfd14966dd97
- lognormal_n65536 tuned k=64 threads=1: box: centers_hash:6b63e0f9be7bd2f2!=aa0a4fa7f19acb3a; sse_bits:406952aeb279085a!=406952aeb2790858
- lognormal_n65536 tuned k=64 threads=8: box: centers_hash:6b63e0f9be7bd2f2!=aa0a4fa7f19acb3a; sse_bits:406952aeb279085a!=406952aeb2790858
- lognormal_n65536 tuned k=256 threads=1: box: centers_hash:2e1e30977a0054a4!=b63d3b3d88cc4f9c; sse_bits:40241969cf39215a!=40241969cf39215b
- lognormal_n65536 tuned k=256 threads=8: sse_bits:40241969cf392158!=40241969cf39215a | box: centers_hash:2e1e30977a0054a4!=b63d3b3d88cc4f9c; sse_bits:40241969cf392158!=40241969cf39215b
- lognormal_n65536 tuned k=512 threads=1: box: centers_hash:038b3dbcbfb48e90!=ac344086bbfdd451; sse_bits:4000dfd0c834aaa2!=4000dfd0c834aaa3
- lognormal_n65536 tuned k=512 threads=8: sse_bits:4000dfd0c834aaa5!=4000dfd0c834aaa2 | box: centers_hash:038b3dbcbfb48e90!=ac344086bbfdd451; sse_bits:4000dfd0c834aaa5!=4000dfd0c834aaa3
- normal_n16384 sig5 k=64 threads=1: box: centers_hash:36f0cefd2f4edbb9!=84737733e4667edf
- normal_n16384 sig5 k=64 threads=8: sse_bits:4022a24c57f76bf5!=4022a24c57f76bf3 | box: centers_hash:36f0cefd2f4edbb9!=84737733e4667edf; sse_bits:4022a24c57f76bf5!=4022a24c57f76bf3
- normal_n16384 sig5 k=256 threads=1: box: centers_hash:68546455fd8cf11d!=cbe3e1e7357b68d5
- normal_n16384 sig5 k=256 threads=8: box: centers_hash:68546455fd8cf11d!=cbe3e1e7357b68d5
- normal_n16384 sig5 k=512 threads=1: box: centers_hash:626e0a4f21ca8f7e!=39f7e823c8da7a17; sse_bits:3fbeb697d303a347!=3fbeb697d303a34a
- normal_n16384 sig5 k=512 threads=8: sse_bits:3fbeb697d303a351!=3fbeb697d303a347 | box: centers_hash:626e0a4f21ca8f7e!=39f7e823c8da7a17; sse_bits:3fbeb697d303a351!=3fbeb697d303a34a
- normal_n16384 tuned k=64 threads=1: box: centers_hash:36f0cefd2f4edbb9!=84737733e4667edf
- normal_n16384 tuned k=64 threads=8: sse_bits:4022a24c57f76bf5!=4022a24c57f76bf3 | box: centers_hash:36f0cefd2f4edbb9!=84737733e4667edf; sse_bits:4022a24c57f76bf5!=4022a24c57f76bf3
- normal_n16384 tuned k=256 threads=1: box: centers_hash:68546455fd8cf11d!=cbe3e1e7357b68d5
- normal_n16384 tuned k=256 threads=8: box: centers_hash:68546455fd8cf11d!=cbe3e1e7357b68d5
- normal_n16384 tuned k=512 threads=1: box: centers_hash:626e0a4f21ca8f7e!=39f7e823c8da7a17; sse_bits:3fbeb697d303a347!=3fbeb697d303a34a
- normal_n16384 tuned k=512 threads=8: sse_bits:3fbeb697d303a351!=3fbeb697d303a347 | box: centers_hash:626e0a4f21ca8f7e!=39f7e823c8da7a17; sse_bits:3fbeb697d303a351!=3fbeb697d303a34a
- normal_n65536 sig5 k=64 threads=1: box: centers_hash:1a7845ef59d26e46!=bbaafc489ec944c9; sse_bits:4044a09a4e233d68!=4044a09a4e233d66
- normal_n65536 sig5 k=64 threads=8: sse_bits:4044a09a4e233d67!=4044a09a4e233d68 | box: centers_hash:1a7845ef59d26e46!=bbaafc489ec944c9; sse_bits:4044a09a4e233d67!=4044a09a4e233d66
- normal_n65536 sig5 k=256 threads=1: box: centers_hash:5fd6997148654b09!=9f2a5edcc2361b1d; sse_bits:4003a3df8e173010!=4003a3df8e17300e
- normal_n65536 sig5 k=256 threads=8: sse_bits:4003a3df8e173012!=4003a3df8e173010 | box: centers_hash:5fd6997148654b09!=9f2a5edcc2361b1d; sse_bits:4003a3df8e173012!=4003a3df8e17300e
- normal_n65536 sig5 k=512 threads=1: box: centers_hash:aa80fdd83eacb3ec!=77958667b2a45338; sse_bits:3fe2a4b8a8b92f42!=3fe2a4b8a8b92f44
- normal_n65536 sig5 k=512 threads=8: sse_bits:3fe2a4b8a8b92f41!=3fe2a4b8a8b92f42 | box: centers_hash:aa80fdd83eacb3ec!=77958667b2a45338; sse_bits:3fe2a4b8a8b92f41!=3fe2a4b8a8b92f44
- normal_n65536 tuned k=64 threads=1: box: centers_hash:fe736bfab8130f1e!=38fe845b31ba06c1
- normal_n65536 tuned k=64 threads=8: box: centers_hash:fe736bfab8130f1e!=38fe845b31ba06c1
- normal_n65536 tuned k=256 threads=1: box: centers_hash:97e756cf7d0b399a!=d390d2fd19c3a5ea; sse_bits:4003a3f061dcc096!=4003a3f061dcc093
- normal_n65536 tuned k=256 threads=8: sse_bits:4003a3f061dcc098!=4003a3f061dcc096 | box: centers_hash:97e756cf7d0b399a!=d390d2fd19c3a5ea; sse_bits:4003a3f061dcc098!=4003a3f061dcc093
- normal_n65536 tuned k=512 threads=1: box: centers_hash:6ee0a1040dd3e48a!=cb0b3feac94d301a; sse_bits:3fe2a4bd9a4b6305!=3fe2a4bd9a4b6307
- normal_n65536 tuned k=512 threads=8: sse_bits:3fe2a4bd9a4b6304!=3fe2a4bd9a4b6305 | box: centers_hash:6ee0a1040dd3e48a!=cb0b3feac94d301a; sse_bits:3fe2a4bd9a4b6304!=3fe2a4bd9a4b6307
- uniform_n16384 sig5 k=64 threads=1: box: centers_hash:746d8ed8cda9f2f9!=7c86fdf43794f42a
- uniform_n16384 sig5 k=64 threads=8: sse_bits:3fd48a8bb4501dc0!=3fd48a8bb4501dbd | box: centers_hash:746d8ed8cda9f2f9!=7c86fdf43794f42a; sse_bits:3fd48a8bb4501dc0!=3fd48a8bb4501dbd
- uniform_n16384 sig5 k=256 threads=1: box: centers_hash:25ac4fb21191f84d!=5e11f08ef49a73d6; sse_bits:3f939f779bed25db!=3f939f779bed25dd
- uniform_n16384 sig5 k=256 threads=8: sse_bits:3f939f779bed25d6!=3f939f779bed25db | box: centers_hash:25ac4fb21191f84d!=5e11f08ef49a73d6; sse_bits:3f939f779bed25d6!=3f939f779bed25dd
- uniform_n16384 sig5 k=512 threads=1: box: centers_hash:d3563c8dff242c6d!=dbe6907230ac370a; sse_bits:3f726eae714cf12d!=3f726eae714cf12e
- uniform_n16384 sig5 k=512 threads=8: sse_bits:3f726eae714cf12a!=3f726eae714cf12d | box: centers_hash:d3563c8dff242c6d!=dbe6907230ac370a; sse_bits:3f726eae714cf12a!=3f726eae714cf12e
- uniform_n16384 tuned k=64 threads=1: box: centers_hash:5ccd059ffc0939d1!=834ff18245c314e2
- uniform_n16384 tuned k=64 threads=8: sse_bits:3fd48a8f57f8d4bb!=3fd48a8f57f8d4b9 | box: centers_hash:5ccd059ffc0939d1!=834ff18245c314e2; sse_bits:3fd48a8f57f8d4bb!=3fd48a8f57f8d4b9
- uniform_n16384 tuned k=256 threads=1: box: centers_hash:25ac4fb21191f84d!=5e11f08ef49a73d6; sse_bits:3f939f779bed25db!=3f939f779bed25dd
- uniform_n16384 tuned k=256 threads=8: sse_bits:3f939f779bed25d6!=3f939f779bed25db | box: centers_hash:25ac4fb21191f84d!=5e11f08ef49a73d6; sse_bits:3f939f779bed25d6!=3f939f779bed25dd
- uniform_n16384 tuned k=512 threads=1: box: centers_hash:d3563c8dff242c6d!=dbe6907230ac370a; sse_bits:3f726eae714cf12d!=3f726eae714cf12e
- uniform_n16384 tuned k=512 threads=8: sse_bits:3f726eae714cf12a!=3f726eae714cf12d | box: centers_hash:d3563c8dff242c6d!=dbe6907230ac370a; sse_bits:3f726eae714cf12a!=3f726eae714cf12e
- uniform_n65536 sig5 k=64 threads=1: box: centers_hash:9c65f8251a2e3080!=ddb61cd8cb1fdae5; sse_bits:3ff510fe1df76c5d!=3ff510fe1df76c64
- uniform_n65536 sig5 k=64 threads=8: sse_bits:3ff510fe1df76c60!=3ff510fe1df76c5d | box: centers_hash:9c65f8251a2e3080!=ddb61cd8cb1fdae5; sse_bits:3ff510fe1df76c60!=3ff510fe1df76c64
- uniform_n65536 sig5 k=256 threads=1: box: centers_hash:52caef7edf054ba4!=2dbf95c75b3f6f29; sse_bits:3fb494b2d10744c7!=3fb494b2d10744c6
- uniform_n65536 sig5 k=256 threads=8: sse_bits:3fb494b2d10744c0!=3fb494b2d10744c7 | box: centers_hash:52caef7edf054ba4!=2dbf95c75b3f6f29; sse_bits:3fb494b2d10744c0!=3fb494b2d10744c6
- uniform_n65536 sig5 k=512 threads=1: box: centers_hash:1bc05709e5a65750!=e4b802e8e03b6328
- uniform_n65536 sig5 k=512 threads=8: box: centers_hash:1bc05709e5a65750!=e4b802e8e03b6328
- uniform_n65536 tuned k=64 threads=1: box: centers_hash:c54178be65b5a243!=72c9752446164bab; sse_bits:3ff511016034adc4!=3ff511016034adcb
- uniform_n65536 tuned k=64 threads=8: sse_bits:3ff511016034adc6!=3ff511016034adc4 | box: centers_hash:c54178be65b5a243!=72c9752446164bab; sse_bits:3ff511016034adc6!=3ff511016034adcb
- uniform_n65536 tuned k=256 threads=1: box: centers_hash:40a7deeb945ff804!=90c1434ec66be169; sse_bits:3fb494be53741584!=3fb494be53741582
- uniform_n65536 tuned k=256 threads=8: sse_bits:3fb494be5374157c!=3fb494be53741584 | box: centers_hash:40a7deeb945ff804!=90c1434ec66be169; sse_bits:3fb494be5374157c!=3fb494be53741582
- uniform_n65536 tuned k=512 threads=1: box: centers_hash:8d001d4069324f9e!=ada15c8f2bb9daab
- uniform_n65536 tuned k=512 threads=8: box: centers_hash:8d001d4069324f9e!=ada15c8f2bb9daab
