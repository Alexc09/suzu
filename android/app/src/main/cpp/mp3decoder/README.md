# mp3decoder: MP3 decoding for the song analysis

`libmp3decoder.so` decodes MP3 files for the on-phone analysis (`analysis/AudioDecoder.kt`, through
`analysis/NativeMp3.kt`) in the app's own process. Android's MediaCodec runs its software MP3 decoder
in another process (`media.swcodec`) and hands every buffer across; on a Galaxy S23 that took about 8 s
for a 4-minute song, this library about 0.23 s, with the same samples. Other formats, and any MP3 this
library can't open or decode from its start, still go to MediaCodec.

## Files
| Path | What |
|---|---|
| `dr_mp3.h` | dr_mp3 v0.7.4 (tag `mp3-0.7.4` of https://github.com/mackron/dr_libs, SHA-256 `f5c8020eeebb79877184432efdd2651f24869f5bb8f379d45450fd0aed1ee915`), unchanged. Public domain or MIT No Attribution; it contains minimp3 (CC0). The licence text the app shows is `assets/licences/dr-mp3.txt`. |
| `mp3_stream.h`, `mp3_stream.c` | The C API: open a file descriptor, read interleaved float chunks, declared length |
| `mp3_stream_drmp3.c` | dr_mp3 with `pread` callbacks, float output, length estimate for files without a Xing frame count |
| `mp3_decoder_jni.cpp`, `exports.map` | JNI glue for `NativeMp3`; only `Java_*` is exported |
| `test/` | Desktop test (`mp3_stream_test.c`) and its generated MP3s (`make_fixtures.sh`, a synthetic sweep) |

## What comes out
- Float samples at the file's own rate, interleaved, as MediaCodec's float output.
- ID3v2, ID3v1 and APE tags are skipped. With a LAME/Xing header the encoder delay and padding are
  trimmed (gapless), as MediaCodec does on Android 16. Without one, the decoder's own 529 samples are
  dropped at the start and 529 silent ones added at the end, as MediaCodec does.
- The length is exact with a Xing/Info frame count, else estimated from the first frame's bitrate and
  the file size (MediaExtractor's rule for constant-bitrate files).
- A change of channel count mid-stream (a broken or joined file) is an error; at the very start the
  app then uses MediaCodec, later the song fails like any decode error.
- A change of sample rate mid-stream (joined songs) is only told (`mp3_stream_other_rate`): the analysis
  goes on with the first rate, and saving the song as a new file refuses it.

## Checks (2026-12-06, Galaxy S23, Android 16)
- Same samples as MediaCodec on 3 real songs (2, 4 and 7 min; 32-bit float): same length, no offset,
  largest difference 1.7e-5 (0.25 at single samples of the one file without a LAME header, mean
  difference 1.7e-3). EffNet embeddings: cosine 0.999998-1.000000 on 5 songs (2-29 min), same top-3
  styles; same key on all, BPM equal or within 2.
- Desktop test (macOS):
  ```sh
  cmake -S . -B build -DMP3DECODER_TESTS=ON && cmake --build build && ./build/mp3_stream_test
  ```

## Updating dr_mp3
Download `dr_mp3.h` from a newer `mp3-*` tag, update the version and hash above and in
`assets/licences/dr-mp3.txt`, and run the desktop test and the parity check again.
