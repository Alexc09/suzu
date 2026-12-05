#!/bin/sh
# Downloads the Whisper base model (q5_1, about 60 MB, MIT) that the app uses to detect the sung
# language, into the app's models folder (not in git). Without it the app works, but songs
# analysed on the phone get no language.
set -e
DIR="$(cd "$(dirname "$0")/.." && pwd)/android/app/src/main/assets/models"
FILE=ggml-base-q5_1.bin
SHA256=422f1ae452ade6f30a004d7e5c6a43195e4433bc370bf23fac9cc591f01a8898
mkdir -p "$DIR"
curl -sfL -o "$DIR/$FILE.part" "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/$FILE"
echo "$SHA256  $DIR/$FILE.part" | shasum -a 256 -c -
mv "$DIR/$FILE.part" "$DIR/$FILE"
ls -l "$DIR/$FILE"
