# mp3encoder: MP3 writing for "Save as a song file"

`libmp3encoder.so` turns samples into an MP3 of 320 kbps (constant) with LAME, through
`songfile/Mp3Encoder.kt`. Android has no MP3 encoder of its own.

## Files
| Path | What |
|---|---|
| `lame/` | LAME 4.1 (`lame-4.1.tar.gz` from https://sourceforge.net/projects/lame/files/lame/, SHA-256 `9e429838b6f7d222c1c8b13aba22adf51a3dbb5e85ef835a1a9dc3d17967bb11`), only the encoder's files, unchanged. LGPL-2.0 or later (`lame/COPYING`); website https://lame.sourceforge.io. The licence text the app shows is `assets/licences/lame-lgpl-2.0.txt`. |
| `config.h` | Our settings for LAME, in place of the file its `configure` writes |
| `mp3_encoder.h`, `mp3_encoder.c` | The C API: open, write interleaved float, finish, info frame |
| `mp3_encoder_jni.cpp`, `exports.map` | JNI glue for `NativeMp3Encoder`; only `Java_*` is exported |
| `test/` | Desktop test: made-up sound, read back with `../mp3decoder` |

Left out of LAME: the programs (`frontend/`), all decoding (`mpglib/`, `libmp3lame/mpglib_interface.c`),
the vector code for Intel processors (`libmp3lame/vector/xmm_*`, `avx*`; only emulators would use it),
the plug-ins, the build system, documents and tests. `lame/include/lame.h` still declares the decoding
functions; they do not exist here.

The one vector routine for ARM (`neon_choose_table.c`) is in: 64-bit ARM needs no extra compiler option
for it, so `config.h` only switches it on. `fft.c` has no LGPL header but its author's own note, which
asks for credit: Ron Mayer.

## What comes out
- 32000, 44100 or 48000 Hz, mono or joint stereo. MP3 has 320 kbps only at these three rates, so
  `open` refuses every other one. LAME's own resampling and ID3 tags are off, its quality setting is the
  default (3).
- The first frame is empty while encoding. After the end the info frame ("LAME tag") goes over it. It
  holds the length and the silence the encoder added, so that players start and stop exactly.
- Samples that are not a number or infinite become 0. Samples over full scale stay, up to 8 times.
- Every wrong use gives an error code (`mp3_encoder.h`). LAME's asserts are off in the app.
- An encoder keeps no shared state, so several can run at once, each on one thread at a time.

## Checks (2026-12-24, macOS on Apple silicon)
```sh
cmake -S . -B build -DMP3ENCODER_TESTS=ON && cmake --build build && ./build/mp3_encoder_test
```
- 1 minute at each rate, mono and stereo: the same number of frames back, level within 0.001 dB, the
  difference from the original at least 73 dB below it, a click at the same frame. The sound is a tone
  that moves up and down; stereo takes 0.3 s to encode.
- `mp3_encoder_test 6`: 6 hours in pieces, memory the same as after the first minute.
- The same without the 6 hours under `-DCMAKE_C_FLAGS=-fsanitize=address,undefined`: no message.

## Updating LAME
Copy the same files from the new release, update the version and hash above and in
`assets/licences/lame-lgpl-2.0.txt`, compare `config.h` with what its `configure` writes, and run the test
with 6 hours.
