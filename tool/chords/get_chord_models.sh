#!/bin/sh
# Fetches ChordMini at a fixed commit and exports its BTC checkpoint to the app's models folder. See README.md here.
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
ls -l "$MODELS/chordmini-btc.onnx"
echo "The checkout can be thrown away: $WORK"
