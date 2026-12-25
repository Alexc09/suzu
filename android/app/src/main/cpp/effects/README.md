# effects: the sound effects of playback

`libeffects.so` runs the effects between the equalizer and the limiter (`sound/EffectsStep.kt`, through
`NativeEffects`): reverb with three rooms, delay, chorus, flanger, lower the vocals, stereo width,
lo-fi, compressor, 8D, filter and phaser. How it is used is in docs/architecture.md, Sound engine.

## Chain
Compressor, vocals, width, lo-fi, chorus, flanger, phaser, 8D, delay, reverb, filter, then the loudness correction. The
compressor comes first, so it evens the song itself and not the echoes the others add; the phaser sits with the other
sweeps; 8D comes before the echoes and the reverb, so the sound moves inside the room instead of the room moving; the
filter comes last, on the whole sound with its echoes and reverb, like a DJ's filter. An effect that is off does not run,
so the chain plays bit for bit as before with the four added ones off.

| Path | What |
|---|---|
| `effect_settings.h` | Each effect's own settings: list, ranges, rooms and size points |
| `effects_engine.h`, `.cpp` | The whole chain for one player: settings, the two threads, the loudness correction |
| `effect_stages.h` | Each effect, tuned in seconds and Hz for any sample rate from 8 to 384 kHz |
| `compressor_stage.h`, `eight_d_stage.h`, `filter_stage.h`, `phaser_stage.h` | The four added effects, the same way |
| `loudness_correction.h` | How much louder each effect makes a song |
| `effects_jni.cpp`, `exports.map` | JNI glue; only `Java_*` is exported |
| `third_party/DaisySP` | Chorus, flanger, one-pole filter and delay line of https://github.com/electro-smith/DaisySP (MIT), commit `2c72eaf9eac5` |
| `third_party/CloudSeedCore` | The reverb of https://github.com/GhostNoteAudio/CloudSeedCore (MIT), commit `deb21ded9eb7` |
| `test/` | Desktop test, with the original chain's sound in `reference.f32` (`make_reference.sh`); the added effects' checks in `new_effects_checks.h` |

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
  song and pink noise at -14 to -24 LUFS; it was up to 6 dB). Another cutoff is worked out from the muffling's
  response (`Lofi::MuffledDb`, the filter's music-like spectrum): within 0.1 dB of the measured change. Crackle: 4 to 44 a second, each tick 0.6 ms and set to
  -18 to -2 dBFS before its filter (measured peaks about -27 dBFS at 1% and -9 dBFS at 100%). Hiss: -56 to -32 dBFS
  RMS. Both are added after the muffling and do not depend on the strength (only on the lo-fi tile being on).
- Lower the vocals band: narrow 500 Hz to 6 kHz, normal 300 Hz to 14 kHz, wide 150 Hz to 18 kHz; cut 3 to 24 dB
  (standard 18). Stereo width mono bass: 0 is off, else 10 to 400 Hz (standard 150). Wider, a Linkwitz-Riley
  crossover there (24 dB an octave) keeps the bass sides as they were and widens the rest; the middle goes through the
  same all-pass, so the level stays even across the crossover. Sides at width 100%, 150 Hz: 40 Hz 0.0 dB,
  100 Hz +1.3, 150 Hz +3.5, from 300 Hz +6.0 (off: +6.0 everywhere). Narrower needs no crossover; between the two
  the sound crossfades.
- Compressor: threshold -60 to 0 dB (standard -24), ratio 1 to 20 (4), attack 0.1 to 100 ms (10), release 10 to
  1000 ms (150), detector peak or RMS (RMS over 10 ms; the screens show no knob for it); soft knee 6 dB, both sides the
  same gain. The tile's amount mixes the compressed sound with the original (parallel compression): 100% is the
  compressed sound alone, and the make-up is on the compressed part only. The make-up gives the compressed part the
  power the sound had over about the last 3 s (`kMakeUpSeconds`, as EBU's short-term loudness), so the loudness stays
  whatever the song's level, its spectrum and the knobs; inside those 3 s loud moments still go down and quiet ones
  up. What is left is in the table `kCompressorDb` (under 0.1 dB). A steady 1 kHz tone at the start amount (50%),
  standard knobs, after the correction: -40 to -20 dBFS +0.2 to +0.3 dB, -15 to -6 dBFS within 0.1 dB. Level after the
  correction: test song and pink noise at -14, -18 and -24 dBFS within 0.05 dB.
- 8D: rate 0.02 to 2 circles a second (standard 0.15, about 7 s a circle; the screens go from 0.05 to 1). In time with
  the beat (sync) the rate is rounded to the nearest whole number of bars (4 beats) a circle, at least one; a tempo that
  is no number or outside 20 to 400 BPM at half to twice the speed plays as 120 BPM. Beats per circle (`kEightDBeats`)
  is not used. Depth 0 to 100% (100; the screens show no knob for it): how far it swings. The amount moves the two sides
  from where they are onto the one path, so 0 is the original, the tile's amount is how far round the head the sound
  goes, and a mono song circles too (a file with one channel keeps only the left side, as every effect does, so it is
  heard as a slow swell). Equal-power pan, the far ear later by up to 0.6 ms and duller (a 1.5 kHz low-pass mixed in up
  to 60%). Mono noise at the start amount (70%), one circle: near ear +4.3 dB, far ear -7.3 dB, far ear later by
  0.23 ms at the sides. Level after the correction (`kEightDDb`): test song +0.1 dB, mono noise +1.3, wide (unrelated)
  noise -1.3, whatever rate.
- Filter: low-pass, high-pass or band-pass (standard low-pass), cutoff 20 Hz to 20 kHz (1 kHz; never above 0.45 × the
  rate), resonance Q 0.01 to 10 (0.7, no peak). The cutoff glides in octaves and the filter follows it every sample; a
  new type crossfades in 8 ms. Band-pass is 0 dB at the cutoff, so its resonance narrows it. At 1 kHz: low-pass Q 0.7
  -3.1 dB at 1 kHz, -12.4 at 2 kHz; Q 10 +20 dB at the cutoff; band-pass Q 10 -33 dB an octave away. The amount mixes it
  in (100% is the filter alone). The screens' tile is the cutoff instead: Kotlin (`TileMeanings`) sends 100% while the
  tile is on and works out the cutoff from the tile (low-pass 20 kHz × 0.01^x, high-pass 20 Hz × 100^x, band-pass the
  centre of 20 Hz × 35^x to 20 kHz × 0.07^x with the Q that puts its -3 dB points there) and the Q from the Resonance
  knob (0 to 100%: Q 0.71 to 10 by log; band-pass: its edges' Q times the knob's Q over the standard's). Its loudness
  correction is worked out from the settings (`Filter::LouderDb`, a music-like spectrum), turning it up by at most 6 dB:
  at the start amount (low-pass 2 kHz, Q 1.2) test song +0.7 dB, pink noise -0.2. When lo-fi is on, its muffling has
  already taken some of the highs, so the spectrum is muffled first (Old radio's band-pass after lo-fi: 1.8 dB too loud
  without this).
- Phaser: rate 0.05 to 4 Hz (standard 0.3), depth 0 to 100% (60; 100 sweeps 2.5 octaves either side of 800 Hz),
  feedback 0 to 90% (30), stages 4, 6 or 8 (6; another count crossfades), spread 0 to 100% (50; the right sweep ahead
  by up to half a turn; the screens show no knob for it). Notches at depth 60, 6 stages: 76-606 Hz, 283-2263 Hz and
  1056 Hz-8.4 kHz. A tone over one sweep at the start amount (40%): -6.4 to +2.8 dB; at 100%: down to -37 to -45 dB
  (whole notches). What comes back is capped at 4 × full scale: at 90% feedback on loud noise it stays the same over
  20 s. Level after the correction (`kPhaserDb`, another feedback moved by `Phaser::PowerDb`): test song -1.1 dB, pink
  noise +1.0.
- CPU for one minute of music at 48 kHz on the desktop (Apple M4 Pro, -O3), each at its most expensive: compressor
  34 ms, 8D 38 ms, filter 29 ms, phaser (8 stages) 71 ms; chorus 34 ms and the hall 784 ms for comparison.
- Level on the test song, effect at 100%, after the loudness correction: either end of any setting stays within 1.5 dB
  of the standard settings.
- The ready-made sounds (`test/ready_made_checks.h`, as `tuning.json` sends them) play within 1.5 dB of the plain sound
  on the test song and on pink noise at -14, -18 and -24 dBFS. Closest to the edge: Vaporwave's noise -1.47 dB, Lo-fi's
  song +1.37.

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
`./build/effects_test added` runs only the added effects' checks, `./build/effects_test ready` only the ready-made
sounds', `./build/effects_test lists` only that no effect is missing in one of the engine's lists. It prints how far
each effect is from the original chain, the level at other sample rates, the largest bend of the wave while settings
change (a click), and the memory. The same build makes `measure_decay`, which measures how long each size point rings
and prints the tables of `kSizePoints` (`./build/measure_decay`), and `engine_sound`, which writes every sample of
each effect alone and of all together (played through, with a seek, switched on and off) to a file and prints the time
per call: run it before and after a change that must not change the sound, and compare the two files with `cmp`.
