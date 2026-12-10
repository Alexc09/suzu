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
- Reverb decay: how long a click rings (RT60, before the high cut). Standards 0.2, 1.2 and 3.1 s (small room, stage,
  hall), range 0.2 to 8 s. Each size point has measured tables of how long it rings at a list of line decays
  (`kSizePoints`, from `test/measure_decay.cpp`); the decay set is looked up there, and below a size's shortest the
  diffusers' feedback is lowered. Measured in every room at its own size, 0.2 to 8 s: within about 5%.
- Reverb size 0 to 100%: straight lines through the rooms (20, 50, 85%) and two ends (`kSizePoints`). It changes the
  space (onset, early sound), not the decay or the level: at the standard decay, stage size 0 to 100% rings 1.13 to
  1.24 s and its steady reverb level stays within about 1 dB (also small room and hall). CloudSeed's delay lines are
  never shorter than 20 ms. Pre-delay 0 to 120 ms as set. High cut 2 to 16 kHz, live: a 2-pole Butterworth
  low-pass (12 dB an octave; `TwoPole`), its slider by octaves. The reverb's 6-12 kHz against its 0.5-1 kHz
  (stage): 2 kHz -34.9 dB, 3.8 kHz -23.9, 7 kHz -14.9, 16 kHz -10.3.
- Delay time 1/8 to 2 beats (standard 3/4). Feedback is the real share that comes back (4 to 90%, standard 35); it
  only adds repeats: the first echo is as loud at any feedback (at 30% about -12 dB under the song; feedback 35 gives
  3 echoes above -40 dB, 75 gives 10, 90 gives 23). The loudness correction grows with the repeats' power,
  1 / (1 - feedback²). The filters in the loop never pass more than all, so 90% still dies out. Ping-pong crossfades;
  only the middle goes in, turned up to the power both sides would bring (followed over 0.2 s, by sqrt 2 to 2), so its
  echoes are as loud as plain ones (within 0.1 dB on the test song and on pink noise, centred, one-sided or
  unrelated). Tone moves the low and high cuts by up to 1 and 1.5 octaves.
- Chorus rate in Hz is the middle of its four sweeps (standard 0.4); depth % of its 0.28 share. Flanger rate in Hz
  (standard 0.14). Flanger depth: up to 50 the sweep grows from nothing to 4.1 octaves of the first notch (119 Hz to
  2 kHz); above 50 it widens at both ends (DaisySP's depth 0.9 to 0.98, the delay up to a quarter longer), to 6.0
  octaves at 100 (92 Hz to 6 kHz). Flanger feedback 0 to 95% is the real share (standard 35, DaisySP's value × 0.97):
  it deepens the comb (peak to notch at the tile's 40%: 6.8 dB at 35, 10.7 at 80, 17.2 at 95), and the loudness
  correction follows it (within 0.3 dB from 0 to 95%).
- Lo-fi cutoff, wow and flutter, and drive: shares of the strength (0 to 2 times the standard). Above the standard,
  wow and flutter moves the tape's middle later, so its delay never reaches zero (no click). Drive is in the loudness
  correction (`kLofiDriveDb`): across drive 0 to 100% the loudness stays within about 1 dB of the standard drive (test
  song and pink noise at -14 to -24 LUFS; it was up to 6 dB). Crackle: 4 to 44 a second, each tick 0.6 ms and set to
  -18 to -2 dBFS before its filter (measured peaks about -27 dBFS at 1% and -9 dBFS at 100%). Hiss: -56 to -32 dBFS
  RMS. Both are added after the muffling and do not depend on the strength (only on the lo-fi tile being on).
- Lower the vocals band: narrow 500 Hz to 6 kHz, normal 300 Hz to 14 kHz, wide 150 Hz to 18 kHz; cut 3 to 24 dB
  (standard 18). Stereo width mono bass: 0 is off, else 10 to 400 Hz (standard 150). Wider, a Linkwitz-Riley
  crossover there (24 dB an octave) keeps the bass sides as they were and widens the rest; the middle goes through the
  same all-pass, so the level stays even across the crossover. Sides at width 100%, 150 Hz: 40 Hz 0.0 dB,
  100 Hz +1.3, 150 Hz +3.5, from 300 Hz +6.0 (off: +6.0 everywhere). Narrower needs no crossover; between the two
  the sound crossfades.
- Level on the test song, effect at 100%, after the loudness correction: either end of any setting stays within 1.5 dB
  of the standard settings, except lo-fi cutoff 100% (2.2 dB quieter: its highs are gone).

## Changes to the libraries
- CloudSeedCore: delay buffers are as long as the settings need (`FitBuffer`) instead of 2 s at 192 kHz;
  unused parts have none. The feedback waits a fixed time (128 samples at 48 kHz) instead of one call,
  so the sound does not depend on the buffer size. Start phases come from `PhaseSource` (added), not
  from `rand()`. Members that were read before they were set start at 0. The preset fills an array
  it is given.
- DaisySP: the chorus and flanger lines are long enough for 384 kHz; `lfo_freq_` starts at 0;
  `dsp.h` uses its ARMv8 assembly only on ARMv8 (32-bit phones build for ARMv7); the flanger's LFO depth goes up to
  0.98 (was 0.93).

## Test
```sh
cmake -S . -B build -DEFFECTS_TESTS=ON && cmake --build build && ./build/effects_test
```
It prints how far each effect is from the original chain, the level at other sample rates, the largest
bend of the wave while settings change (a click), and the memory. The same build makes `measure_decay`, which
measures how long each size point rings and prints the tables of `kSizePoints` (`./build/measure_decay`).
