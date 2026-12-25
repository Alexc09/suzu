// Writes the engine's sound, every sample of it, to compare two versions of the code bit by bit (cmp), and prints how
// long a call takes with every effect on. Usage: engine_sound <file to write>
#include <algorithm>
#include <chrono>
#include <cstdio>
#include "every_effect.h"
#include "made_up_song.h"

namespace {
constexpr int kFramesPerCall = 1024;
using Sound = std::vector<float>;

// Plays the song. beforeCall(call, calls, engine) may change the engine, as the app does while music plays.
template <typename Change>
Sound Play(int rate, int channels, const EffectTargets& targets, Change beforeCall) {
    Sound sound = MadeUpSong(rate);
    if (channels == 1) {
        for (size_t f = 0; f < sound.size() / 2; f++) sound[f] = sound[f * 2];
        sound.resize(sound.size() / 2);
    }
    EffectsEngine engine;
    engine.SetTargets(targets);
    engine.Start(rate, true);
    const int frames = int(sound.size()) / channels, calls = (frames + kFramesPerCall - 1) / kFramesPerCall;
    for (int call = 0; call < calls; call++) {
        beforeCall(call, calls, engine);
        const int at = call * kFramesPerCall;
        engine.Process(&sound[size_t(at) * channels], std::min(kFramesPerCall, frames - at), channels);
    }
    return sound;
}

void PrintTimePerCall() {
    constexpr int kRate = 48000, kRounds = 40;
    const EffectTargets all = EachEffectAndAll(1).back().targets;
    std::vector<double> microseconds;
    for (int round = 0; round < kRounds; round++) {
        Sound sound = MadeUpSong(kRate);
        EffectsEngine engine;
        engine.SetTargets(all);
        engine.Start(kRate, true);
        for (size_t at = 0; at + kFramesPerCall * 2 <= sound.size(); at += kFramesPerCall * 2) {
            const auto start = std::chrono::steady_clock::now();
            engine.Process(&sound[at], kFramesPerCall, 2);
            microseconds.push_back(std::chrono::duration<double, std::micro>(std::chrono::steady_clock::now() - start).count());
        }
    }
    std::sort(microseconds.begin(), microseconds.end());
    printf("all effects, %d frames: fastest %.2f, middle %.2f microseconds\n", kFramesPerCall, microseconds.front(), microseconds[microseconds.size() / 2]);
}
}  // namespace

int main(int argc, char** argv) {
    FILE* file = argc == 2 ? fopen(argv[1], "wb") : nullptr;
    if (!file) { fprintf(stderr, "usage: engine_sound <file to write>\n"); return 2; }
    int written = 0;
    auto keep = [&](const Sound& sound) { fwrite(sound.data(), sizeof(float), sound.size(), file); written++; };
    for (int rate : {44100, 48000}) for (int channels : {1, 2}) for (float amount : {0.5f, 1.f}) for (int room = 0; room < kRoomCount; room++)
        for (auto& [name, targets] : EachEffectAndAll(amount)) {
            if (room > 0 && targets.reverb == 0) continue;
            EffectTargets on = targets;
            on.room = room;
            keep(Play(rate, channels, on, [](int, int, EffectsEngine&) {}));
            keep(Play(rate, channels, on, [&](int call, int calls, EffectsEngine& engine) { if (call == calls / 2) engine.Start(rate, true); }));
            // Switched off, on again, and to other settings, with the worker's part done between two calls.
            keep(Play(rate, channels, {}, [&](int call, int calls, EffectsEngine& engine) {
                EffectTargets now;
                const int part = call * 6 / calls;
                if (part % 2 == 1) now = on;
                if (part == 5) for (int s = 0; s < kSettingCount; s++) now.settings[size_t(s)] = kSettingRanges[s].highest;
                if (call % 8 == 0) engine.SetTargets(now);
                engine.Prepare(rate, now.IsAnyOn(), now.RoomInUse(), now.settings);
            }));
        }
    fclose(file);
    printf("%d sounds written\n", written);
    PrintTimePerCall();
}
