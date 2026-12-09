# Chord models

The app finds chords with model files that are not in git. Make them once per checkout:

```sh
tool/chords/get_chord_models.sh
```

It needs `git`, `curl` and `uv`, and puts these into `android/app/src/main/assets/models/`:

- `chordmini-btc.onnx` (13 MB, the "Fast" chords): ChordMini's checkpoint `btc_model_best.pth` (https://github.com/ptnghia-j/ChordMini, MIT), exported to ONNX without changes.
- `tsumugi-chords.onnx` (68 MB) and `tsumugi-tables.bin` (0.2 MB, the "Detailed" chords): Tsumugi-Chords 0.2.0 (https://github.com/anime-song/Tsumugi-Chords). The code is MIT; the weights and the tables are CC BY-NC 4.0 (https://creativecommons.org/licenses/by-nc/4.0/, non-commercial use only, by anime-song). Changed: exported to ONNX for windows of 10 s, with the step from sound to spectrum written without complex numbers, and the tables' counts turned into scores. The script compares the result with the original and stops when they differ.

Without a model's files the app builds and works, and answers "model missing" when asked for its chords.
