# tempokey: BPM and key with Essentia

A small native library, `libtempokey.so`, that works out a song's BPM and musical key on the phone, the same way
the computer tagger does with Essentia 2.1b6.dev1389 (Python wheel):

1. resample the mono input to 44.1 kHz with Essentia's streaming `Resample` (libsamplerate, quality 1 =
   `SRC_SINC_MEDIUM_QUALITY`, the `MonoLoader` default);
2. if the song is longer than 600 s, keep only the middle 600 s (same index maths as `EasyLoader`/`Trimmer`);
3. `RhythmExtractor2013(method="multifeature")` -> bpm, confidence;
4. `KeyExtractor(profileType="edma")` -> "key scale" (e.g. `Eb major`), strength.

It is a minimal build of the Essentia C++ source at the same commit as that wheel (`36ec3d9`), with KissFFT instead
of FFTW and no ffmpeg, taglib or yaml. Only the 32 algorithms these extractors need are here and compiled.
Licences: `LICENCES.md` (Essentia is AGPL-3.0; the upstream licence files are kept under `third_party/`).

## Files
| Path | What |
|---|---|
| `src/tempokey.h`, `src/tempokey.cpp` | C API: `tempokey_detect(samples, n, sampleRate, &result)`; `tempokey_detect_window(..., maxSeconds, ...)` (0 = whole input); `tempokey_beats` (beats and key); `tempokey_sound_*`: the same for a sound that comes in blocks |
| `src/song_44100.h` | the one copy of the song at 44.1 kHz that all of them work on, resampled block by block |
| `src/cli.cpp` | `tempokey_cli file.f32 sampleRate [repeat] [maxSeconds]`: raw mono float32 LE in, one TSV line out (not built in the app) |
| `test/` | compares BPM, key and beats of two versions bit for bit on made-up sounds, and measures their memory; also checks two calls at once, calls after a stopped or failed one, and samples that are not numbers (`test/build.sh`) |
| `android/tempokey_jni.cpp`, `android/exports.map` | JNI glue for the app's `TempoKeyNative` (the `tempokey_sound_*` functions); export list for the .so |
| `android/proguard-rules.pro` | keep rule for the JNI class (copied into `android/app/proguard-rules.pro`) |
| `gen/` | Essentia's algorithm registration file, `version.h` and the list of algorithm sources |
| `third_party/essentia` | Essentia core and the needed algorithms, commit `36ec3d929402d491cbbb1120c54631e8c205b0ff` (KissFFT 1.3.0 is inside `src/3rdparty/`) |
| `third_party/libsamplerate` | libsamplerate 0.2.2 (only the medium-quality sinc converter is compiled; the best- and fastest-quality coefficient tables, `high_qual_coeffs.h` (9 MB) and `fastest_coeffs.h`, are left out, so `ENABLE_SINC_BEST_CONVERTER` and `ENABLE_SINC_FAST_CONVERTER` must stay off) |
| `third_party/eigen` | Eigen 3.4.0 headers, used with `EIGEN_MPL2_ONLY` |

## How the app builds it
`android/app/src/main/cpp/CMakeLists.txt` adds this folder with `add_subdirectory(tempokey)` and
`TEMPOKEY_JNI=ON`, `TEMPOKEY_CLI=OFF`, so Gradle builds `libtempokey.so` for every ABI Flutter asks for. The Kotlin
side is `analysis/TempoKeyNative.kt` (the native functions) and `analysis/EssentiaSound.kt` (one sound: opened, filled block
by block, freed), used by `analysis/EssentiaTempoKeyDetector.kt` (BPM and key, detector version 1) and
`analysis/chords/EssentiaBeatFinder.kt` (beats). On a phone where the library can't load, the detector returns null and the
song keeps no BPM or key.

Built on its own (macOS, for tests):
```sh
cmake -S . -B build/mac -DCMAKE_BUILD_TYPE=Release && cmake --build build/mac -j 8
# -> build/mac/libtempokey.dylib, build/mac/tempokey_cli
```

The app's Kotlin code with this library on the computer (`TempoKeyNativeTest`, skipped without it), from `android/`:
```sh
T=$PWD/app/src/main/cpp/tempokey
cmake -S $T -B $T/build/jni -DCMAKE_BUILD_TYPE=Release -DTEMPOKEY_JNI=ON -DTEMPOKEY_CLI=OFF && cmake --build $T/build/jni -j 8
JAVA_LIBRARY_PATH=$T/build/jni ./gradlew :app:testDebugUnitTest --tests '*TempoKeyNativeTest'
```

## Changes to Essentia
Six files in `third_party/essentia/src/algorithms/rhythm` differ from upstream (each says so at its top):
`onsetdetectionglobal`, `beattrackermultifeature` and `rhythmextractor2013`, `.h` and `.cpp`. Upstream, each of the two
`OnsetDetectionGlobal` in the beat tracker stores its own copy of the whole signal before it starts. With the added
`shareSignal()` both read the caller's vector instead. The results are bit for bit the same.

## Updating the sources
The upstream projects are `https://github.com/MTG/essentia`, `https://github.com/libsndfile/libsamplerate` and
`https://gitlab.com/libeigen/eigen`. To move to a newer Essentia, check out the new commit, list again which
algorithm sources `RhythmExtractor2013` and `KeyExtractor` need, regenerate `gen/`, copy only those files here, and
make the changes above again, and
raise `EssentiaTempoKeyDetector.version` if the results change (the app then works BPM and key out again for every
song).

## Checks done (2026-12-06)
- Given the same input samples, the library gives the same key and BPM as the Essentia Python wheel (BPM within
  0.7 where KissFFT and FFTW round differently).
- The Android arm64 build gives the same numbers as the macOS build to 4 decimals.
- Speed on a Galaxy S23, one thread: about 3.3–4.5 s of CPU per 4-minute song; peak memory about 300 MB for a
  6-minute 48 kHz song. Since 2026-12-24 much less: 142 MB for 10 minutes, measured on a Mac.
