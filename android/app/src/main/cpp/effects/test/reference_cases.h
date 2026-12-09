// The settings that were run through the original chain (make_reference.cpp) and are compared with the app's.
#pragma once
#include "../effects_engine.h"

constexpr int kReferenceRate = 48000;
constexpr int kReferenceStep = 97;  // one frame in so many is kept, to keep the file small
constexpr float kReferenceBeatSeconds = 0.441f;

struct ReferenceCase { const char* name; EffectTargets targets; };

inline std::vector<ReferenceCase> ReferenceCases() {
    std::vector<ReferenceCase> cases;
    auto add = [&](const char* name, auto change) {
        EffectTargets targets;
        targets.beatSeconds = kReferenceBeatSeconds;
        change(targets);
        cases.push_back({name, targets});
    };
    for (float share : {0.5f, 1.f}) {
        const bool isHalf = share < 1;
        add(isHalf ? "vocals 50" : "vocals 100", [&](auto& t) { t.vocals = share; });
        add(isHalf ? "width +50" : "width +100", [&](auto& t) { t.width = share; });
        add(isHalf ? "width -50" : "width -100", [&](auto& t) { t.width = -share; });
        add(isHalf ? "lo-fi 50" : "lo-fi 100", [&](auto& t) { t.lofi = share; });
        add(isHalf ? "chorus 50" : "chorus 100", [&](auto& t) { t.chorus = share; });
        add(isHalf ? "flanger 50" : "flanger 100", [&](auto& t) { t.flanger = share; });
        add(isHalf ? "delay 50" : "delay 100", [&](auto& t) { t.delay = share; });
        add(isHalf ? "small room 50" : "small room 100", [&](auto& t) { t.reverb = share; t.room = 0; });
        add(isHalf ? "stage 50" : "stage 100", [&](auto& t) { t.reverb = share; t.room = 1; });
        add(isHalf ? "hall 50" : "hall 100", [&](auto& t) { t.reverb = share; t.room = 2; });
        add(isHalf ? "all 50" : "all 100", [&](auto& t) { t.vocals = t.width = t.lofi = t.chorus = t.flanger = t.delay = t.reverb = share; t.room = 2; });
    }
    return cases;
}
