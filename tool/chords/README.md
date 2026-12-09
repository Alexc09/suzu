# Chord models

The app finds chords with a model file that is not in git. Make it once per checkout:

```sh
tool/chords/get_chord_models.sh
```

It puts `chordmini-btc.onnx` (13 MB, the "Fast" chords) into `android/app/src/main/assets/models/`. It needs `git` and `uv`.
Without the file the app builds and works, and answers "model missing" when asked for chords.

The file is ChordMini's checkpoint `btc_model_best.pth` (https://github.com/ptnghia-j/ChordMini, MIT), exported to ONNX without changes.
