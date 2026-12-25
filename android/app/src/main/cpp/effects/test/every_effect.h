// The amount of every effect in EffectTargets. It names every field, so a new one does not compile until it is here; an
// amount also goes into the list, and then the tests run on it.
#pragma once
#include <string>
#include <utility>
#include <vector>
#include "../effects_engine.h"

inline std::vector<std::pair<std::string, float*>> EveryAmountOf(EffectTargets& targets) {
    auto& [vocals, width, lofi, chorus, flanger, delay, reverb, room, beatSeconds, level, settings, compressor, eightD, filter, phaser] = targets;
    return {{"vocals", &vocals}, {"width", &width},           {"lo-fi", &lofi}, {"chorus", &chorus}, {"flanger", &flanger}, {"delay", &delay},
            {"reverb", &reverb}, {"compressor", &compressor}, {"8D", &eightD},  {"filter", &filter}, {"phaser", &phaser}};
}

struct NamedTargets { std::string name; EffectTargets targets; };

// Each effect by itself, and all of them together.
inline std::vector<NamedTargets> EachEffectAndAll(float amount) {
    std::vector<NamedTargets> cases;
    EffectTargets all;
    const auto amounts = EveryAmountOf(all);
    for (size_t i = 0; i < amounts.size(); i++) {
        *amounts[i].second = amount;
        EffectTargets alone;
        *EveryAmountOf(alone)[i].second = amount;
        cases.push_back({amounts[i].first, alone});
    }
    cases.push_back({"all", all});
    return cases;
}
