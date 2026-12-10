// The ready-made sounds (tuning.json effects.readyMade) as the engine gets them, and their level after the loudness
// correction. Included by effects_test.cpp after new_effects_checks.h (PinkNoise).
#pragma once

// Kotlin's TileMeanings: the Filter tile's amount is its cutoff, the engine gets the filter alone with this cutoff and Q.
static void SetFilterTile(EffectTargets& t, int type, float tile, float resonancePercent = 20) {
    auto qOf = [](double percent) { return 0.70710678 * pow(10 / 0.70710678, percent / 100); };
    double cutoff, q = qOf(resonancePercent);
    if (type == 1) cutoff = 20 * pow(100.0, tile);
    else if (type == 2) {
        const double low = 20 * pow(35.0, tile), high = 20000 * pow(0.07, tile);
        cutoff = sqrt(low * high);
        q = cutoff / (high - low) * q / qOf(20);
    } else cutoff = 20000 * pow(0.01, tile);
    t.filter = 1;
    t.settings[kFilterType] = float(type);
    t.settings[kFilterCutoff] = float(cutoff);
    t.settings[kFilterResonance] = float(q);
}

// The eight sounds; speed and pitch are not the engine's (the sound step does them before).
static std::vector<ReferenceCase> ReadyMadeCases() {
    std::vector<ReferenceCase> cases;
    auto add = [&](const char* name, auto change) {
        EffectTargets t;
        t.beatSeconds = kReferenceBeatSeconds;
        change(t);
        cases.push_back({name, t});
    };
    add("Slowed + reverb", [](EffectTargets& t) {
        t.reverb = 0.4f; t.room = 2;
        t.settings[kReverbDecay] = 3; t.settings[kReverbHighCut] = 3000;
        SetFilterTile(t, 0, 0.2f, 0);
    });
    add("Nightcore", [](EffectTargets& t) { t.reverb = 0.15f; t.room = 1; t.settings[kReverbHighCut] = 12000; });
    add("Vaporwave", [](EffectTargets& t) {
        t.reverb = 0.4f; t.room = 2; t.chorus = 0.4f; t.lofi = 0.3f; t.delay = 0.25f;
        t.settings[kReverbDecay] = 5; t.settings[kChorusRate] = 0.2f; t.settings[kLofiWowFlutter] = 70; t.settings[kLofiDrive] = 0;
        t.settings[kDelayFeedback] = 45; t.settings[kDelayPingPong] = 1;
    });
    add("Lo-fi", [](EffectTargets& t) {
        t.lofi = 0.6f; t.compressor = 1;
        t.settings[kLofiCutoff] = 20; t.settings[kLofiWowFlutter] = 35; t.settings[kLofiCrackle] = 25; t.settings[kLofiHiss] = 10;
        t.settings[kLofiDrive] = 0; t.settings[kCompressorThreshold] = -21; t.settings[kCompressorRatio] = 2;
        t.settings[kCompressorAttack] = 30; t.settings[kCompressorRelease] = 300;
    });
    add("Old radio", [](EffectTargets& t) {
        t.lofi = 0.7f; t.width = -1; t.compressor = 1;
        t.settings[kLofiCutoff] = 60; t.settings[kLofiWowFlutter] = 10; t.settings[kLofiDrive] = 8; t.settings[kLofiHiss] = 30;
        t.settings[kCompressorThreshold] = -27; t.settings[kCompressorRatio] = 8; t.settings[kCompressorAttack] = 2;
        t.settings[kCompressorRelease] = 100;
        SetFilterTile(t, 2, 0.65f);
    });
    add("Dreamy", [](EffectTargets& t) {
        t.reverb = 0.45f; t.room = 2; t.chorus = 0.4f; t.delay = 0.3f; t.phaser = 0.3f;
        t.settings[kReverbDecay] = 5; t.settings[kChorusDepth] = 70; t.settings[kDelayFeedback] = 50; t.settings[kDelayPingPong] = 1;
        t.settings[kPhaserRate] = 0.1f; t.settings[kPhaserFeedback] = 20; t.settings[kPhaserStages] = 4;
    });
    add("Cathedral", [](EffectTargets& t) {
        t.reverb = 0.65f; t.room = 2;
        t.settings[kReverbDecay] = 7; t.settings[kReverbPreDelay] = 35; t.settings[kReverbHighCut] = 3000; t.settings[kReverbSize] = 100;
    });
    add("Sing along", [](EffectTargets& t) { t.vocals = 0.8f; t.settings[kVocalsBand] = 2; });
    return cases;
}

// Each one plays about as loud as the dry sound (README: within 1.5 dB) on the test song and on pink noise at three
// levels, the same on both sides (most of a song is in the middle).
static void ReadyMadeSoundsKeepTheLoudness() {
    printf("Ready-made sounds, level against the dry sound after the loudness correction (dB): test song, pink noise at -14,\n"
           "-18 and -24 dBFS RMS\n");
    std::vector<std::pair<std::string, Sound>> sounds = {{"song", MadeUpSong(48000)}};
    for (double db : {-14.0, -18.0, -24.0}) sounds.push_back({"pink " + std::to_string(int(db)), PinkNoise(48000, 6, db, true)});
    for (const auto& [name, t] : ReadyMadeCases()) {
        printf("  %-16s", name);
        std::vector<std::string> tooFar;
        for (const auto& [kind, sound] : sounds) {
            const size_t settled = 48000 * 2;  // after the first second: the compressor's detector has settled
            const double db = Db(Rms(Render(t, sound, 48000), settled) / Rms(sound, settled));
            printf(" %6.2f", db);
            if (fabs(db) >= 1.5) tooFar.push_back(std::string(name) + " changes the loudness of " + kind + " by " + std::to_string(db) + " dB");
        }
        printf("\n");
        for (const std::string& what : tooFar) Check(false, what);
    }
}
