# Inputs

## Shipped (small)

- `shipped/*.f64`: six synthetic inputs (uniform, normal, lognormal at N = 2^14 and 2^16), little-endian float64, generated on the Linux machine with NumPy 2.5.5 (PCG64, seed 2048). SHA-256 in `SHIPPED.sha256`. The identity step uses these bytes as they are. Do not regenerate them.
- `audio_prefix_n65536.f64`, `gpt2_h17_prefix_n65536.f64`: the first 2^16 values of the audio and GPT-2 h17 inputs, pinned in `EMPIRICAL.sha256`.
- `box_reference.csv`: output hashes of `lex1dx::cluster()` on the shipped inputs on the Linux machine (x86_64, GCC 14.2). The identity step compares against it. `box_reference.env.txt` records that machine.
- `box_pins.txt`: SHA-256 of the Linux machine's large synthetic inputs (2^22, 2^23). Uniform inputs are byte-identical across machines. Normal and lognormal inputs depend on the local NumPy and libm.

Large synthetic inputs (2^17 to 2^23) are generated on the machine that runs the package, under `work/synth/`. They are not shipped.

## Real inputs (not shipped; fetch them yourself)

The driver downloads nothing. Put the files in this folder, or point at a folder with `REAL_DIR=/path bash run/final.sh`. Each file's SHA-256 is checked, and an input with a wrong hash is skipped. Without them the `real` step and the real-input cells of `sweep` and `bigthr` are skipped, and these steps are not marked finished, so a later run with the files adds only the missing cells.

| File | Size | SHA-256 | Source and license |
|---|---|---|---|
| `dharini-abhogi.txt.gz` | about 37 MB | decompressed text: `b19a45a308ba4758d8769b0d71e43ccf7503c0a0182e8d05e3ac5583586b2c3e` | 8,168,256 samples of the varnam "Dharini" in raga Abhogi, Carnatic Varnam Dataset (doi:10.34810/DATA2311), CC BY 4.0. Same file as in [nsram/lex1d-paper](https://github.com/nsram/lex1d-paper), `data/audio/dharini-abhogi.txt.gz`. |
| `gpt2-large_h17_attn_c_attn_weight.f32le` | 19.7 MB | `04c28282e96a10b1375643345351f09dbf3874aaf22a63d87d968fa088b42a72` | GPT-2 Large tensor `h.17.attn.c_attn.weight` (4,915,200 float32), Hugging Face `openai-community/gpt2-large` at commit `32b71b12589c2f8d625668d2335a01cac3249519`, MIT license. |
| `gpt2-large_h35_mlp_c_proj_weight.f32le` | 26.2 MB | `283c5aefc44e1c36ec8862e47589dec3fda4465f7c43618aa6dedd614f503836` | GPT-2 Large tensor `h.35.mlp.c_proj.weight` (6,553,600 float32), same source. |

Fetch commands, from the `replication/` folder (the GPT-2 helper lives in the top-level `misc/` folder):

```
curl -L -o data/dharini-abhogi.txt.gz https://github.com/nsram/lex1d-paper/raw/main/data/audio/dharini-abhogi.txt.gz
python3 ../misc/gpt2_fetch.py    # HTTPS range reads of the two tensors only (about 46 MB); --full downloads the whole 3.2 GB file
```

The audio file on lex1d-paper is a different gzip encoding of the same text. The check is on the decompressed text, so either encoding works.
