# effects: the sound effects of playback

`libeffects.so` runs the effects between the equalizer and the limiter (`sound/EffectsStep.kt`, through
`NativeEffects`): reverb with three rooms, delay, chorus, flanger, lower the vocals, stereo width and
lo-fi. How it is used is in docs/architecture.md, Sound engine.

| Path | What |
|---|---|
| `effect_settings.h` | Each effect's own settings: list, ranges, rooms and size points |
| `effects_engine.h`, `.cpp` | The whole chain for one player: settings, the two threads, the loudness correction |
| `effect_stages.h` | Each effect, tuned in seconds and Hz for any sample rate from 8 to 384 kHz |
| `loudness_correction.h` | How much louder each effect makes a song |
| `effects_jni.cpp`, `exports.map` | JNI glue; only `Java_*` is exported |
| `third_party/DaisySP` | Chorus, flanger, one-pole filter and delay line of https://github.com/electro-smith/DaisySP (MIT), commit `2c72eaf9eac5` |
| `third_party/CloudSeedCore` | The reverb of https://github.com/GhostNoteAudio/CloudSeedCore (MIT), commit `deb21ded9eb7` |
| `test/` | Desktop test, with the original chain's sound in `reference.f32` (`make_reference.sh`) |

## Settings
Each effect has its own settings (`effect_settings.h`; the order is shared with `NativeEffects.kt`). NaN is the
standard, and standard settings play bit for bit as before the settings existed. Decay, pre-delay and size build a
new reverb that crossfades; the rest glide while playing. Measured at 48 kHz:
- Reverb decay: how long a click rings (RT60, before the high cut). Standards 0.3, 1.2 and 3.1 s (small room, stage,
  hall), range 0.2 to 8 s. CloudSeed's line decay is scaled from the size point. Within about 10% from 0.5 s up;
  below 0.6 s is not reachable above 80% size (the diffusers ring).
- Reverb size 0 to 100%: straight lines through the rooms (20, 50, 85%) and two ends (`kSizePoints`). CloudSeed's
  delay lines are never shorter than 20 ms. Pre-delay 0 to 120 ms as set. High cut 2 to 16 kHz, live.
- Delay time 1/8 to 2 beats (standard 3/4). Feedback is the real share that comes back (4 to 90%, standard 35); it
  only adds repeats: the first echo is as loud at any feedback (at 30% about -12 dB under the song; feedback 35 gives
  3 echoes above -40 dB, 75 gives 10, 90 gives 23). The loudness correction grows with the repeats' power,
  1 / (1 - feedback²). The filters in the loop never pass more than all, so 90% still dies out. Ping-pong crossfades. Tone moves the low and high cuts by up to 1 and
  1.5 octaves.
- Chorus rate in Hz is the middle of its four sweeps (standard 0.4); depth % of its 0.28 share. Flanger rate in Hz
  (standard 0.14); depth above 50 also makes the delay longer; feedback is the real share (standard 35, DaisySP's
  value × 0.97), with the power kept.
- Lo-fi cutoff, wow and flutter, and drive: shares of the strength (0 to 2 times the standard). Crackle: 4 to 44 a
  second, the loudest peak -26 to -10 dBFS. Hiss: -56 to -32 dBFS RMS. Both are added after the muffling and do not
  depend on the strength (only on the lo-fi tile being on).
- Lower the vocals band: narrow 500 Hz to 6 kHz, normal 300 Hz to 14 kHz, wide 150 Hz to 18 kHz; cut 3 to 24 dB
  (standard 18). Stereo width mono bass: 0 is off, else 10 to 400 Hz (standard 150).
- Loudness at either end of any setting stays within 1.3 dB of the standard (flanger depth 0 is the most).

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
