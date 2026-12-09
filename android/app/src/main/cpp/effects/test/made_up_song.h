// Four seconds of made-up music for the tests: a held chord with notes left, right and in the middle, a voice-like tone
// in the middle, a drum every half second and a little hiss. Any sample rate gives the same music.
#pragma once
#include <cmath>
#include <cstdint>
#include <vector>

constexpr double kSongSeconds = 4;

inline std::vector<float> MadeUpSong(int rate) {
    constexpr double kTau = 6.283185307179586;
    const int frames = int(kSongSeconds * rate);
    std::vector<float> sound(size_t(frames) * 2);
    uint32_t noise = 1;
    for (int i = 0; i < frames; i++) {
        const double t = double(i) / rate, sinceDrum = fmod(t, 0.5);
        auto tone = [&](double hz) { return sin(kTau * hz * t); };
        const double left = 0.12 * tone(220) + 0.07 * tone(1760), right = 0.12 * tone(329.63) + 0.07 * tone(2637);
        const double voice = (0.5 + 0.5 * sin(kTau * 1.5 * t)) * (0.12 * tone(440) + 0.06 * tone(880) + 0.04 * tone(3520));
        const double drum = 0.35 * exp(-sinceDrum * 18) * sin(kTau * 62 * sinceDrum);
        noise = noise * 1664525u + 1013904223u;
        const double hiss = 0.05 * exp(-sinceDrum * 40) * (noise / 2147483648.0 - 1);
        sound[i * 2] = float(left + voice + drum + hiss);
        sound[i * 2 + 1] = float(right + voice + drum - hiss);
    }
    return sound;
}
