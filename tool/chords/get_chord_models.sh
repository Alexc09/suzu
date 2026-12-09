#!/bin/sh
# Fetches ChordMini and Tsumugi-Chords at fixed commits and exports them to the app's models folder. See README.md here.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
MODELS="$HERE/../../android/app/src/main/assets/models"
COMMIT=aa6e3a8d7b017f082fd2aaff9329d5c26af49c03
SHA256=e0a12ca6d881f81e01dfb459b4836ec7dac8d8f87b0170a412b5807256b3a1fc
WORK="$(mktemp -d)"
git clone --quiet --filter=blob:none --no-checkout https://github.com/ptnghia-j/ChordMini "$WORK/chordmini"
git -C "$WORK/chordmini" checkout --quiet "$COMMIT"
echo "$SHA256  $WORK/chordmini/checkpoints/btc_model_best.pth" | shasum -a 256 -c -
mkdir -p "$MODELS"
uv run --python 3.12 "$HERE/export_chordmini.py" "$WORK/chordmini" "$MODELS/chordmini-btc.onnx"

git clone --quiet --no-checkout https://github.com/anime-song/Tsumugi-Chords "$WORK/tsumugi"
git -C "$WORK/tsumugi" checkout --quiet 755b1e2a3838853c66321dfe29a5fc2c7bf0c325
WEIGHTS=https://huggingface.co/anime-song/Tsumugi-Chords/resolve/a6731e1eea7353773188421702ff67049a84ce7a
mkdir "$WORK/weights"
fetch() {
  curl -sSfL -o "$WORK/weights/$1" "$WEIGHTS/$1"
  echo "$2  $WORK/weights/$1" | shasum -a 256 -c -
}
fetch chord-model.safetensors 6b62daef6d164ca433486abdda1b74a5e513c48297a4f57e0e19fdf536c0ee0a
fetch chord_lm.npz a801c54a78401a464d8546ae5ffade6d59fcf9f51f3e2c83d939e9ebdf34ab0f
fetch semi_tables.npz c3d3fc2f38d79b617d27cc77f876792900b33f00d5e1741dd67f895450d3c1b9
fetch config.json 6f880e8ab651a456530b9432cee0dd8d894f5a6b6c0a099e929adf586f306880
uv run --python 3.12 "$HERE/export_tsumugi.py" "$WORK/tsumugi" "$WORK/weights" "$MODELS"
ls -l "$MODELS/chordmini-btc.onnx" "$MODELS/tsumugi-chords.onnx" "$MODELS/tsumugi-tables.bin"
echo "The downloads can be thrown away: $WORK"
