#!/bin/zsh
# Makes reference.f32: the made-up song through the original effect chain, which was judged by ear. Only needed when the
# test cases change. Usage: make_reference.sh <folder of the original chain, with build/render>
set -e
original=${1:a} here=${0:A:h}
work=$(mktemp -d)
flags=(-std=c++17 -O2 -w -include $here/../cloudseed_compat.h -I $here/../third_party/DaisySP -I $here/../third_party/DaisySP/Utility -I $here/../third_party/CloudSeedCore)
clang++ $flags $here/settings_list.cpp -o $work/settings_list
clang++ $flags $here/write_song.cpp -o $work/write_song
$work/write_song $work/song.f32
: > $here/reference.f32
$work/settings_list | while read -r settings; do
  $original/build/render 0.441 $work/song.f32 $work/out.f32 ${=settings} > /dev/null
  python3 -c '
import array, sys
sound = array.array("f", open(sys.argv[1], "rb").read())
frames = range(0, len(sound) // 2, 97)
sys.stdout.buffer.write(array.array("f", [sound[f * 2 + c] for f in frames for c in (0, 1)]).tobytes())' $work/out.f32 >> $here/reference.f32
done
ls -l $here/reference.f32
