# Identity on the shipped input bytes

Datasets: 8. Methods: tuned, sig5. Threads compared: 1, 8.
A row matches serial if bounds_hash, centers_hash, upper_hash, sse_bits, D, Dprime,
refine_sweeps, refine_moves, solver, k_eff and sig equal the local threads=1 row.
A row matches the box if those same fields equal the shipped box-reference row
for that (dataset, method, k). The box reference was produced on Linux x86_64
from the same shipped little-endian .f64 files (see data/box_reference.csv).

Compared cells: 96.
Mismatches vs local threads=1: 41.
Box reference used: yes, data/box_reference.csv.
Mismatches vs box reference: 96.
Compared groups missing from box reference: 0.

**FAIL**: serial_mismatches=41  box_mismatches=96  missing_box=0.
- audio_prefix_n65536 sig5 k=64 threads=1: box: centers_hash:82c2d1a9a4e4a0dd!=1a6d4b2773018199; sse_bits:3fec7560553782d6!=3fec7560553782db; Dprime:54116!=54106; refine_moves:90!=98
- audio_prefix_n65536 sig5 k=64 threads=8: box: centers_hash:82c2d1a9a4e4a0dd!=1a6d4b2773018199; sse_bits:3fec7560553782d6!=3fec7560553782db; Dprime:54116!=54106; refine_moves:90!=98
- audio_prefix_n65536 sig5 k=256 threads=1: box: bounds_hash:bfa9f8edc1d773f9!=80b04e406b7478cc; centers_hash:93e99c5a750fd8e5!=209ea249bedb1073; upper_hash:f2165a381264fc36!=0b2c78cdfd9f4314; sse_bits:3fab99bdfae2acdb!=3fab99be4311ac43; Dprime:54116!=54106; refine_moves:184!=189
- audio_prefix_n65536 sig5 k=256 threads=8: sse_bits:3fab99bdfae2acda!=3fab99bdfae2acdb | box: bounds_hash:bfa9f8edc1d773f9!=80b04e406b7478cc; centers_hash:93e99c5a750fd8e5!=209ea249bedb1073; upper_hash:f2165a381264fc36!=0b2c78cdfd9f4314; sse_bits:3fab99bdfae2acda!=3fab99be4311ac43; Dprime:54116!=54106; refine_moves:184!=189
- audio_prefix_n65536 sig5 k=512 threads=1: box: centers_hash:1b0336d509ee45bc!=89a308214cf578a4; sse_bits:3f8ac1e76785e31d!=3f8ac1e76785e320; Dprime:54116!=54106
- audio_prefix_n65536 sig5 k=512 threads=8: sse_bits:3f8ac1e76785e31e!=3f8ac1e76785e31d | box: centers_hash:1b0336d509ee45bc!=89a308214cf578a4; sse_bits:3f8ac1e76785e31e!=3f8ac1e76785e320; Dprime:54116!=54106
- audio_prefix_n65536 tuned k=64 threads=1: box: centers_hash:133b035b7fe6fa3b!=4e9db1754a24260a; sse_bits:3fec75562aa3d81e!=3fec75562aa3d817
- audio_prefix_n65536 tuned k=64 threads=8: sse_bits:3fec75562aa3d821!=3fec75562aa3d81e | box: centers_hash:133b035b7fe6fa3b!=4e9db1754a24260a; sse_bits:3fec75562aa3d821!=3fec75562aa3d817
- audio_prefix_n65536 tuned k=256 threads=1: box: centers_hash:d452a9e3f97a40d7!=05b73e6b0332163e
- audio_prefix_n65536 tuned k=256 threads=8: sse_bits:3fab99cbb0d5a912!=3fab99cbb0d5a911 | box: centers_hash:d452a9e3f97a40d7!=05b73e6b0332163e; sse_bits:3fab99cbb0d5a912!=3fab99cbb0d5a911
- audio_prefix_n65536 tuned k=512 threads=1: box: centers_hash:338dfd97fb31e375!=af006e01b8740990; sse_bits:3f8ac1ec76e5daaf!=3f8ac1ec76e5dab0
- audio_prefix_n65536 tuned k=512 threads=8: sse_bits:3f8ac1ec76e5daad!=3f8ac1ec76e5daaf | box: centers_hash:338dfd97fb31e375!=af006e01b8740990; sse_bits:3f8ac1ec76e5daad!=3f8ac1ec76e5dab0
- gpt2_h17_prefix_n65536 sig5 k=64 threads=1: box: centers_hash:3237c4455ed6436c!=414b36df94690a3f; sse_bits:3fbe6e9647d47693!=3fbe6e9647d4768f
- gpt2_h17_prefix_n65536 sig5 k=64 threads=8: sse_bits:3fbe6e9647d47690!=3fbe6e9647d47693 | box: centers_hash:3237c4455ed6436c!=414b36df94690a3f; sse_bits:3fbe6e9647d47690!=3fbe6e9647d4768f
- gpt2_h17_prefix_n65536 sig5 k=256 threads=1: box: centers_hash:881bfd7011c008ee!=dfcbdc99f2439300; sse_bits:3f7c0943c78e35e1!=3f7c0943c78e35de
- gpt2_h17_prefix_n65536 sig5 k=256 threads=8: sse_bits:3f7c0943c78e35e0!=3f7c0943c78e35e1 | box: centers_hash:881bfd7011c008ee!=dfcbdc99f2439300; sse_bits:3f7c0943c78e35e0!=3f7c0943c78e35de
- gpt2_h17_prefix_n65536 sig5 k=512 threads=1: box: centers_hash:fcc27ffebd76f3c3!=de8d61c4399112a7; sse_bits:3f5a79a902beda3e!=3f5a79a902beda41
- gpt2_h17_prefix_n65536 sig5 k=512 threads=8: sse_bits:3f5a79a902beda42!=3f5a79a902beda3e | box: centers_hash:fcc27ffebd76f3c3!=de8d61c4399112a7; sse_bits:3f5a79a902beda42!=3f5a79a902beda41
- gpt2_h17_prefix_n65536 tuned k=64 threads=1: box: centers_hash:bf01ab3291dd148a!=18de23c65345bf9c; sse_bits:3fbe6e9865aef91b!=3fbe6e9865aef917
- gpt2_h17_prefix_n65536 tuned k=64 threads=8: sse_bits:3fbe6e9865aef91a!=3fbe6e9865aef91b | box: centers_hash:bf01ab3291dd148a!=18de23c65345bf9c; sse_bits:3fbe6e9865aef91a!=3fbe6e9865aef917
- gpt2_h17_prefix_n65536 tuned k=256 threads=1: box: centers_hash:d840e62bd9e1dd69!=2c49ef9d53a3c562; sse_bits:3f7c0941d64e5ee9!=3f7c0941d64e5ee5
- gpt2_h17_prefix_n65536 tuned k=256 threads=8: sse_bits:3f7c0941d64e5eea!=3f7c0941d64e5ee9 | box: centers_hash:d840e62bd9e1dd69!=2c49ef9d53a3c562; sse_bits:3f7c0941d64e5eea!=3f7c0941d64e5ee5
- gpt2_h17_prefix_n65536 tuned k=512 threads=1: box: centers_hash:3e55083f2956a1e9!=453c4ea1f026fb34; sse_bits:3f5a79a526bb8f1a!=3f5a79a526bb8f1d
- gpt2_h17_prefix_n65536 tuned k=512 threads=8: sse_bits:3f5a79a526bb8f1f!=3f5a79a526bb8f1a | box: centers_hash:3e55083f2956a1e9!=453c4ea1f026fb34; sse_bits:3f5a79a526bb8f1f!=3f5a79a526bb8f1d
- lognormal_n16384 sig5 k=64 threads=1: box: centers_hash:45770da624294671!=df8db657fc84b4d0; sse_bits:40433f9b1939aa1e!=40433f9b1939aa1b
- lognormal_n16384 sig5 k=64 threads=8: sse_bits:40433f9b1939aa20!=40433f9b1939aa1e | box: centers_hash:45770da624294671!=df8db657fc84b4d0; sse_bits:40433f9b1939aa20!=40433f9b1939aa1b
- lognormal_n16384 sig5 k=256 threads=1: box: centers_hash:0890423aff2b7afc!=a2f5882b33a4ff3d; sse_bits:3ff8df39eb54a37e!=3ff8df39eb54a37f
- lognormal_n16384 sig5 k=256 threads=8: box: centers_hash:0890423aff2b7afc!=a2f5882b33a4ff3d; sse_bits:3ff8df39eb54a37e!=3ff8df39eb54a37f
- lognormal_n16384 sig5 k=512 threads=1: box: centers_hash:34349abe3e07fc98!=d01727ed026d64b1
- lognormal_n16384 sig5 k=512 threads=8: sse_bits:3fd308032daaf15a!=3fd308032daaf15d | box: centers_hash:34349abe3e07fc98!=d01727ed026d64b1; sse_bits:3fd308032daaf15a!=3fd308032daaf15d
- lognormal_n16384 tuned k=64 threads=1: box: centers_hash:08340cfd20752ec7!=daba667f7e36b372; sse_bits:40433f9b35966bf0!=40433f9b35966bee
- lognormal_n16384 tuned k=64 threads=8: sse_bits:40433f9b35966bf2!=40433f9b35966bf0 | box: centers_hash:08340cfd20752ec7!=daba667f7e36b372; sse_bits:40433f9b35966bf2!=40433f9b35966bee
- lognormal_n16384 tuned k=256 threads=1: box: centers_hash:8e3f70883ba98e4b!=50f3089b6b48d706; sse_bits:3ff8df3b2b4e9fda!=3ff8df3b2b4e9fdb
- lognormal_n16384 tuned k=256 threads=8: box: centers_hash:8e3f70883ba98e4b!=50f3089b6b48d706; sse_bits:3ff8df3b2b4e9fda!=3ff8df3b2b4e9fdb
- lognormal_n16384 tuned k=512 threads=1: box: centers_hash:34349abe3e07fc98!=d01727ed026d64b1
- lognormal_n16384 tuned k=512 threads=8: sse_bits:3fd308032daaf15a!=3fd308032daaf15d | box: centers_hash:34349abe3e07fc98!=d01727ed026d64b1; sse_bits:3fd308032daaf15a!=3fd308032daaf15d
- lognormal_n65536 sig5 k=64 threads=1: box: centers_hash:bf076686f7280f26!=202d1ba8d9207bfc; sse_bits:406952aeb988b28e!=406952aeb988b28a
- lognormal_n65536 sig5 k=64 threads=8: sse_bits:406952aeb988b28c!=406952aeb988b28e | box: centers_hash:bf076686f7280f26!=202d1ba8d9207bfc; sse_bits:406952aeb988b28c!=406952aeb988b28a
- lognormal_n65536 sig5 k=256 threads=1: box: centers_hash:12b4620592b75f3e!=da76d090364f3fce; sse_bits:4024196a665eeffe!=4024196a665eefff
- lognormal_n65536 sig5 k=256 threads=8: sse_bits:4024196a665eeffc!=4024196a665eeffe | box: centers_hash:12b4620592b75f3e!=da76d090364f3fce; sse_bits:4024196a665eeffc!=4024196a665eefff
- lognormal_n65536 sig5 k=512 threads=1: box: centers_hash:66fc6bb21a5effc8!=dd829186d58d844c; sse_bits:4000dfd14966dd95!=4000dfd14966dd97
- lognormal_n65536 sig5 k=512 threads=8: sse_bits:4000dfd14966dd99!=4000dfd14966dd95 | box: centers_hash:66fc6bb21a5effc8!=dd829186d58d844c; sse_bits:4000dfd14966dd99!=4000dfd14966dd97
- lognormal_n65536 tuned k=64 threads=1: box: centers_hash:608fb011125d4e7b!=aa0a4fa7f19acb3a; sse_bits:406952aeb279085b!=406952aeb2790858
- lognormal_n65536 tuned k=64 threads=8: sse_bits:406952aeb2790858!=406952aeb279085b | box: centers_hash:608fb011125d4e7b!=aa0a4fa7f19acb3a
- lognormal_n65536 tuned k=256 threads=1: box: centers_hash:970ecd73a141bcb0!=b63d3b3d88cc4f9c; sse_bits:40241969cf392159!=40241969cf39215b
- lognormal_n65536 tuned k=256 threads=8: sse_bits:40241969cf392158!=40241969cf392159 | box: centers_hash:970ecd73a141bcb0!=b63d3b3d88cc4f9c; sse_bits:40241969cf392158!=40241969cf39215b
- lognormal_n65536 tuned k=512 threads=1: box: centers_hash:cae3dc2f7d502dad!=ac344086bbfdd451; sse_bits:4000dfd0c834aaa2!=4000dfd0c834aaa3
- lognormal_n65536 tuned k=512 threads=8: sse_bits:4000dfd0c834aaa4!=4000dfd0c834aaa2 | box: centers_hash:cae3dc2f7d502dad!=ac344086bbfdd451; sse_bits:4000dfd0c834aaa4!=4000dfd0c834aaa3
- normal_n16384 sig5 k=64 threads=1: box: centers_hash:c9d5effa6638c07f!=84737733e4667edf; sse_bits:4022a24c57f76bf4!=4022a24c57f76bf3
- normal_n16384 sig5 k=64 threads=8: sse_bits:4022a24c57f76bf5!=4022a24c57f76bf4 | box: centers_hash:c9d5effa6638c07f!=84737733e4667edf; sse_bits:4022a24c57f76bf5!=4022a24c57f76bf3
- normal_n16384 sig5 k=256 threads=1: box: centers_hash:cafba80080cb7754!=cbe3e1e7357b68d5
- normal_n16384 sig5 k=256 threads=8: box: centers_hash:cafba80080cb7754!=cbe3e1e7357b68d5
- normal_n16384 sig5 k=512 threads=1: box: centers_hash:b72dc063926d9f54!=39f7e823c8da7a17; sse_bits:3fbeb697d303a347!=3fbeb697d303a34a
- normal_n16384 sig5 k=512 threads=8: sse_bits:3fbeb697d303a351!=3fbeb697d303a347 | box: centers_hash:b72dc063926d9f54!=39f7e823c8da7a17; sse_bits:3fbeb697d303a351!=3fbeb697d303a34a
- normal_n16384 tuned k=64 threads=1: box: centers_hash:c9d5effa6638c07f!=84737733e4667edf; sse_bits:4022a24c57f76bf4!=4022a24c57f76bf3
- normal_n16384 tuned k=64 threads=8: sse_bits:4022a24c57f76bf5!=4022a24c57f76bf4 | box: centers_hash:c9d5effa6638c07f!=84737733e4667edf; sse_bits:4022a24c57f76bf5!=4022a24c57f76bf3
- normal_n16384 tuned k=256 threads=1: box: centers_hash:cafba80080cb7754!=cbe3e1e7357b68d5
- normal_n16384 tuned k=256 threads=8: box: centers_hash:cafba80080cb7754!=cbe3e1e7357b68d5
- normal_n16384 tuned k=512 threads=1: box: centers_hash:b72dc063926d9f54!=39f7e823c8da7a17; sse_bits:3fbeb697d303a347!=3fbeb697d303a34a
- normal_n16384 tuned k=512 threads=8: sse_bits:3fbeb697d303a351!=3fbeb697d303a347 | box: centers_hash:b72dc063926d9f54!=39f7e823c8da7a17; sse_bits:3fbeb697d303a351!=3fbeb697d303a34a
- normal_n65536 sig5 k=64 threads=1: box: centers_hash:0e0e738ee82d0d53!=bbaafc489ec944c9; sse_bits:4044a09a4e233d67!=4044a09a4e233d66
- normal_n65536 sig5 k=64 threads=8: box: centers_hash:0e0e738ee82d0d53!=bbaafc489ec944c9; sse_bits:4044a09a4e233d67!=4044a09a4e233d66
- normal_n65536 sig5 k=256 threads=1: box: centers_hash:920205a556c6189d!=9f2a5edcc2361b1d; sse_bits:4003a3df8e17300f!=4003a3df8e17300e
- normal_n65536 sig5 k=256 threads=8: sse_bits:4003a3df8e173012!=4003a3df8e17300f | box: centers_hash:920205a556c6189d!=9f2a5edcc2361b1d; sse_bits:4003a3df8e173012!=4003a3df8e17300e
- normal_n65536 sig5 k=512 threads=1: box: centers_hash:e78fa713b611a59d!=77958667b2a45338; sse_bits:3fe2a4b8a8b92f42!=3fe2a4b8a8b92f44
- normal_n65536 sig5 k=512 threads=8: sse_bits:3fe2a4b8a8b92f40!=3fe2a4b8a8b92f42 | box: centers_hash:e78fa713b611a59d!=77958667b2a45338; sse_bits:3fe2a4b8a8b92f40!=3fe2a4b8a8b92f44
- normal_n65536 tuned k=64 threads=1: box: centers_hash:4a75274de81fe0eb!=38fe845b31ba06c1
- normal_n65536 tuned k=64 threads=8: box: centers_hash:4a75274de81fe0eb!=38fe845b31ba06c1
- normal_n65536 tuned k=256 threads=1: box: centers_hash:0183633039602a7e!=d390d2fd19c3a5ea; sse_bits:4003a3f061dcc094!=4003a3f061dcc093
- normal_n65536 tuned k=256 threads=8: sse_bits:4003a3f061dcc098!=4003a3f061dcc094 | box: centers_hash:0183633039602a7e!=d390d2fd19c3a5ea; sse_bits:4003a3f061dcc098!=4003a3f061dcc093
- normal_n65536 tuned k=512 threads=1: box: centers_hash:c81aca1782279efb!=cb0b3feac94d301a; sse_bits:3fe2a4bd9a4b6305!=3fe2a4bd9a4b6307
- normal_n65536 tuned k=512 threads=8: sse_bits:3fe2a4bd9a4b6304!=3fe2a4bd9a4b6305 | box: centers_hash:c81aca1782279efb!=cb0b3feac94d301a; sse_bits:3fe2a4bd9a4b6304!=3fe2a4bd9a4b6307
- uniform_n16384 sig5 k=64 threads=1: box: centers_hash:1a95991c8f5c7ae0!=7c86fdf43794f42a; sse_bits:3fd48a8bb4501dbe!=3fd48a8bb4501dbd
- uniform_n16384 sig5 k=64 threads=8: sse_bits:3fd48a8bb4501dc0!=3fd48a8bb4501dbe | box: centers_hash:1a95991c8f5c7ae0!=7c86fdf43794f42a; sse_bits:3fd48a8bb4501dc0!=3fd48a8bb4501dbd
- uniform_n16384 sig5 k=256 threads=1: box: centers_hash:a6c930ff594db151!=5e11f08ef49a73d6; sse_bits:3f939f779bed25db!=3f939f779bed25dd
- uniform_n16384 sig5 k=256 threads=8: sse_bits:3f939f779bed25d6!=3f939f779bed25db | box: centers_hash:a6c930ff594db151!=5e11f08ef49a73d6; sse_bits:3f939f779bed25d6!=3f939f779bed25dd
- uniform_n16384 sig5 k=512 threads=1: box: centers_hash:566e3d28d3313d9d!=dbe6907230ac370a; sse_bits:3f726eae714cf12d!=3f726eae714cf12e
- uniform_n16384 sig5 k=512 threads=8: sse_bits:3f726eae714cf12a!=3f726eae714cf12d | box: centers_hash:566e3d28d3313d9d!=dbe6907230ac370a; sse_bits:3f726eae714cf12a!=3f726eae714cf12e
- uniform_n16384 tuned k=64 threads=1: box: centers_hash:bce431eb86b71bec!=834ff18245c314e2; sse_bits:3fd48a8f57f8d4ba!=3fd48a8f57f8d4b9
- uniform_n16384 tuned k=64 threads=8: sse_bits:3fd48a8f57f8d4bc!=3fd48a8f57f8d4ba | box: centers_hash:bce431eb86b71bec!=834ff18245c314e2; sse_bits:3fd48a8f57f8d4bc!=3fd48a8f57f8d4b9
- uniform_n16384 tuned k=256 threads=1: box: centers_hash:a6c930ff594db151!=5e11f08ef49a73d6; sse_bits:3f939f779bed25db!=3f939f779bed25dd
- uniform_n16384 tuned k=256 threads=8: sse_bits:3f939f779bed25d6!=3f939f779bed25db | box: centers_hash:a6c930ff594db151!=5e11f08ef49a73d6; sse_bits:3f939f779bed25d6!=3f939f779bed25dd
- uniform_n16384 tuned k=512 threads=1: box: centers_hash:566e3d28d3313d9d!=dbe6907230ac370a; sse_bits:3f726eae714cf12d!=3f726eae714cf12e
- uniform_n16384 tuned k=512 threads=8: sse_bits:3f726eae714cf12a!=3f726eae714cf12d | box: centers_hash:566e3d28d3313d9d!=dbe6907230ac370a; sse_bits:3f726eae714cf12a!=3f726eae714cf12e
- uniform_n65536 sig5 k=64 threads=1: box: centers_hash:e6d04de05d3afe0b!=ddb61cd8cb1fdae5; sse_bits:3ff510fe1df76c5c!=3ff510fe1df76c64
- uniform_n65536 sig5 k=64 threads=8: sse_bits:3ff510fe1df76c60!=3ff510fe1df76c5c | box: centers_hash:e6d04de05d3afe0b!=ddb61cd8cb1fdae5; sse_bits:3ff510fe1df76c60!=3ff510fe1df76c64
- uniform_n65536 sig5 k=256 threads=1: box: centers_hash:c7cc2dfd400b3960!=2dbf95c75b3f6f29; sse_bits:3fb494b2d10744c7!=3fb494b2d10744c6
- uniform_n65536 sig5 k=256 threads=8: sse_bits:3fb494b2d10744c0!=3fb494b2d10744c7 | box: centers_hash:c7cc2dfd400b3960!=2dbf95c75b3f6f29; sse_bits:3fb494b2d10744c0!=3fb494b2d10744c6
- uniform_n65536 sig5 k=512 threads=1: box: centers_hash:c8a45fa2de26eabf!=e4b802e8e03b6328; sse_bits:3f942c409a4495de!=3f942c409a4495df
- uniform_n65536 sig5 k=512 threads=8: sse_bits:3f942c409a4495df!=3f942c409a4495de | box: centers_hash:c8a45fa2de26eabf!=e4b802e8e03b6328
- uniform_n65536 tuned k=64 threads=1: box: centers_hash:4713515dc222237d!=72c9752446164bab; sse_bits:3ff511016034adc3!=3ff511016034adcb
- uniform_n65536 tuned k=64 threads=8: sse_bits:3ff511016034adc6!=3ff511016034adc3 | box: centers_hash:4713515dc222237d!=72c9752446164bab; sse_bits:3ff511016034adc6!=3ff511016034adcb
- uniform_n65536 tuned k=256 threads=1: box: centers_hash:30dfac97faf4cc20!=90c1434ec66be169; sse_bits:3fb494be53741585!=3fb494be53741582
- uniform_n65536 tuned k=256 threads=8: sse_bits:3fb494be5374157c!=3fb494be53741585 | box: centers_hash:30dfac97faf4cc20!=90c1434ec66be169; sse_bits:3fb494be5374157c!=3fb494be53741582
- uniform_n65536 tuned k=512 threads=1: box: centers_hash:e6719cd32b932259!=ada15c8f2bb9daab; sse_bits:3f942c3f3e91403c!=3f942c3f3e91403d
- uniform_n65536 tuned k=512 threads=8: sse_bits:3f942c3f3e91403d!=3f942c3f3e91403c | box: centers_hash:e6719cd32b932259!=ada15c8f2bb9daab
