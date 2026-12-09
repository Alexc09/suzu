// Writes the made-up song as raw stereo 32-bit float at the reference rate: write_song <file>
#include <cstdio>
#include "made_up_song.h"
#include "reference_cases.h"

int main(int argc, char** argv) {
    FILE* file = argc == 2 ? fopen(argv[1], "wb") : nullptr;
    if (!file) return 1;
    const auto song = MadeUpSong(kReferenceRate);
    const bool isWritten = fwrite(song.data(), sizeof(float), song.size(), file) == song.size();
    return fclose(file) == 0 && isWritten ? 0 : 1;
}
