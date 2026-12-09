# effects: the sound effects of playback

`libeffects.so` runs the effects between the equalizer and the limiter (`sound/EffectsStep.kt`, through
`NativeEffects`): reverb with three rooms, delay, chorus, flanger, lower the vocals, stereo width and
lo-fi. How it is used is in docs/architecture.md, Sound engine.

| Path | What |
|---|---|
| `effects_engine.h`, `.cpp` | The whole chain for one player: settings, the two threads, the loudness correction |
| `effect_stages.h` | Each effect, tuned in seconds and Hz for any sample rate from 8 to 384 kHz |
| `loudness_correction.h` | How much louder each effect makes a song |
| `effects_jni.cpp`, `exports.map` | JNI glue; only `Java_*` is exported |
| `third_party/DaisySP` | Chorus, flanger, one-pole filter and delay line of https://github.com/electro-smith/DaisySP (MIT), commit `2c72eaf9eac5` |
| `third_party/CloudSeedCore` | The reverb of https://github.com/GhostNoteAudio/CloudSeedCore (MIT), commit `deb21ded9eb7` |
| `test/` | Desktop test, with the original chain's sound in `reference.f32` (`make_reference.sh`) |

## Changes to the libraries
- CloudSeedCore: delay buffers are as long as the settings need (`FitBuffer`) instead of 2 s at 192 kHz;
  unused parts have none. The feedback waits a fixed time (128 samples at 48 kHz) instead of one call,
  so the sound does not depend on the buffer size. Start phases come from `PhaseSource` (added), not
  from `rand()`. Members that were read before they were set start at 0. The preset fills an array
  it is given.
- DaisySP: the chorus and flanger lines are long enough for 384 kHz; `lfo_freq_` starts at 0;
  `dsp.h` uses its ARMv8 assembly only on ARMv8 (32-bit phones build for ARMv7).

## Test
```sh
cmake -S . -B build -DEFFECTS_TESTS=ON && cmake --build build && ./build/effects_test
```
It prints how far each effect is from the original chain, the level at other sample rates, the largest
bend of the wave while settings change (a click), and the memory.
