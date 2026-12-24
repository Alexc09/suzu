# Licences of the code compiled into libtempokey

The music player app is GPL-3.0. Everything below may be combined with it. Because Essentia is AGPL-3.0, the
combined app must be distributed under terms compatible with AGPL-3.0: GPL-3.0 §13 allows linking GPL-3.0 code with
AGPL-3.0 code, and the AGPL part keeps its network-use clause (offer the source to users who interact with it over
a network; the app runs on the phone, so in practice: publish the full source, which a GPL app does anyway).

| Part | Version | Licence | Files compiled in |
|---|---|---|---|
| Essentia (MTG, Universitat Pompeu Fabra) | git 36ec3d9 (2025-07-24) = pip `essentia 2.1b6.dev1389` | AGPL-3.0-or-later (`third_party/essentia/COPYING.txt`) | core library `src/essentia/**` (no ffmpeg, yaml, json, extractor code) + 32 algorithms listed in `gen/algo_sources.cmake` |
| KissFFT (Mark Borgerding), shipped inside Essentia | 1.3.0 | BSD-3-Clause (`third_party/essentia/src/3rdparty/kiss_fft130/COPYING`) | `kiss_fft.c`, `tools/kiss_fftr.c` |
| Mersenne Twister (Matsumoto, Nishimura, Wagner), inside Essentia core | `MersenneTwister.h` | BSD-3-Clause (header comment) | used by Essentia's NoiseAdder |
| TNT (Template Numerical Toolkit, NIST), inside Essentia core | `src/essentia/utils/tnt` | public domain | headers |
| libsamplerate (Erik de Castro Lopo) | 0.2.2 | BSD-2-Clause (`third_party/libsamplerate/COPYING`) | `samplerate.c`, `src_sinc.c` (medium-quality converter only), `src_linear.c`, `src_zoh.c` |
| Eigen | 3.4.0 | MPL-2.0 (`third_party/eigen/COPYING.MPL2`); built with `EIGEN_MPL2_ONLY` so no LGPL parts are used | headers only |
| LLVM libc++ (NDK, linked statically) | NDK 28.2.13676358 | Apache-2.0 WITH LLVM-exception | |
| Our own files (`src/`, `android/`, `tools/`, `gen/`) | | AGPL-3.0-or-later (they link Essentia) | |

Notes
- Essentia is changed: `onsetdetectionglobal`, `beattrackermultifeature` and `rhythmextractor2013` (`.h` and `.cpp`,
  2026-12-24) can read the signal from the caller's vector instead of storing copies. Each file says so at its top; the
  changes are under the same licence (AGPL-3.0-or-later).
- The Essentia **models** (Discogs-EffNet etc., CC BY-NC-SA 4.0) are not used here; this library has no models.
- The Mac reference wheel was most likely built with libsamplerate 0.1.8 (GPL-2.0-or-later; Essentia's
  `packaging/build_config.sh`) and FFTW. We use libsamplerate 0.2.2 (BSD) and KissFFT; parity results in README.md
  show this does not change the tags.
- BSD/MPL notices must ship with the app (an "Open-source licences" screen or a NOTICE file in the APK is enough).
