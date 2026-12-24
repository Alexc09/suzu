#!/bin/bash
# Compares BPM, key and beats of two versions of this library bit for bit, on made-up sounds (macOS):
#   export WORK=<a folder for the build files>
#   ./build.sh old <git revision>   the probe with the code of that revision
#   ./build.sh new                  the probe with the code of the working copy
#   $WORK/probe-old values long > old.txt; $WORK/probe-new values long > new.txt; cmp old.txt new.txt
#   SANITIZE=1 ./build.sh asan      the working copy with address sanitizer, in $WORK/probe-asan and $WORK/checks-asan
#                                   (run with ASAN_OPTIONS=detect_container_overflow=0: Essentia fills reserved vectors itself)
#   $WORK/checks-new                two calls at once, and normal calls after a stopped and a failed one
# More: the top of probe.cpp.
set -e
here=$(cd "$(dirname "$0")" && pwd)
repo=$(git -C "$here" rev-parse --show-toplevel)
work=${WORK:?a folder for the build files}
name=$1
src=$repo/android/app/src/main/cpp/tempokey
flags=()
if [ "$name" = old ]; then
  src=$work/old-src/android/app/src/main/cpp/tempokey
  if [ ! -d "$src" ]; then mkdir -p "$work/old-src"; git -C "$repo" archive "$2" android/app/src/main/cpp/tempokey | tar -x -C "$work/old-src"; fi
fi
if grep -q tempokey_sound_new "$src/src/tempokey.h"; then flags=(-DSTREAM); fi
options=(-O2)
if [ -n "$SANITIZE" ]; then options=(-O1 -g -fsanitize=address -fno-omit-frame-pointer); fi
cmake -S "$src" -B "$work/$name" -DCMAKE_BUILD_TYPE=Release -DTEMPOKEY_CLI=OFF ${SANITIZE:+"-DCMAKE_CXX_FLAGS=${options[*]}" "-DCMAKE_C_FLAGS=${options[*]}"} > "$work/$name.log"
cmake --build "$work/$name" -j "${JOBS:-3}" >> "$work/$name.log" 2>&1 || { tail -40 "$work/$name.log"; exit 1; }
# The object files themselves, so that the probe counts the library's memory too.
for program in probe checks; do
  clang++ -std=c++14 "${options[@]}" "${flags[@]}" -I "$src/src" "$here/$program.cpp" $(find "$work/$name/CMakeFiles/tempokey_obj.dir" -name '*.o') -o "$work/$program-$name"
done
echo "built $work/probe-$name and checks-$name ${flags[*]}"
