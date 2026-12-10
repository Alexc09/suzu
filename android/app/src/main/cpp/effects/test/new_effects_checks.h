// Checks and measurements of the four added effects: compressor, 8D, filter and phaser. Included by effects_test.cpp
// after its helpers (Render, Rms, Db, PlayWhile, Check, allocationsHere).
#pragma once

// Each added effect at its start amount (tuning.json "ranges"), at 100 %, and all of them with the seven first ones.
// The filter's tile amount is its cutoff (Kotlin's FilterMeaning): the engine gets the filter alone (1) and the cutoff
// and Q the start amount (50 %) gives at the standard resonance (20 %): low-pass 2 kHz, Q 1.2; band-pass 120 Hz-5.3 kHz.
constexpr float kCompressorStart = 0.5f, kEightDStart = 0.7f, kFilterStart = 1.f, kPhaserStart = 0.4f;
constexpr float kFilterStartCutoffHz = 2000.f, kFilterStartQ = 1.2f, kBandStartCentreHz = 791.f, kBandStartQ = 0.153f;
static std::vector<ReferenceCase> NewCases() {
    std::vector<ReferenceCase> cases;
    auto add = [&](const char* name, auto change) {
        EffectTargets t;
        t.beatSeconds = kReferenceBeatSeconds;
        change(t);
        cases.push_back({name, t});
    };
    add("compressor start", [](auto& t) { t.compressor = kCompressorStart; });
    add("compressor 100", [](auto& t) { t.compressor = 1; });
    add("8D start", [](auto& t) { t.eightD = kEightDStart; });
    add("8D 50", [](auto& t) { t.eightD = 0.5f; });
    add("filter start", [](auto& t) {
        t.filter = kFilterStart; t.settings[kFilterCutoff] = kFilterStartCutoffHz; t.settings[kFilterResonance] = kFilterStartQ;
    });
    add("filter band 50", [](auto& t) {
        t.filter = 1; t.settings[kFilterType] = 2; t.settings[kFilterCutoff] = kBandStartCentreHz; t.settings[kFilterResonance] = kBandStartQ;
    });
    add("phaser start", [](auto& t) { t.phaser = kPhaserStart; });
    add("phaser 100", [](auto& t) { t.phaser = 1; });
    add("all four 100", [](auto& t) { t.compressor = t.eightD = t.filter = t.phaser = 1; });
    add("all eleven 100", [](auto& t) {
        t.vocals = t.width = t.lofi = t.chorus = t.flanger = t.delay = t.reverb = 1;
        t.compressor = t.eightD = t.filter = t.phaser = 1;
        t.room = 2;
    });
    return cases;
}

// Pink noise (Paul Kellet's filter), the same on both sides or not, at an RMS level in dB of full scale.
static Sound PinkNoise(int rate, double seconds, double rmsDb, bool isSame) {
    Sound sound(size_t(seconds * rate) * 2);
    for (int c = 0; c < 2; c++) {
        uint32_t random = c == 0 || isSame ? 11u : 977u;
        double b[7] = {};
        for (size_t i = 0; i < sound.size() / 2; i++) {
            random = random * 1664525u + 1013904223u;
            const double white = random / 2147483648.0 - 1;
            b[0] = 0.99886 * b[0] + white * 0.0555179; b[1] = 0.99332 * b[1] + white * 0.0750759;
            b[2] = 0.96900 * b[2] + white * 0.1538520; b[3] = 0.86650 * b[3] + white * 0.3104856;
            b[4] = 0.55000 * b[4] + white * 0.5329522; b[5] = -0.7616 * b[5] - white * 0.0168980;
            sound[i * 2 + c] = float(b[0] + b[1] + b[2] + b[3] + b[4] + b[5] + b[6] + white * 0.5362);
            b[6] = white * 0.115926;
        }
    }
    const double gain = pow(10, rmsDb / 20) / Rms(sound);
    for (float& sample : sound) sample = float(sample * gain);
    return sound;
}
static Sound Scaled(Sound sound, double db) {
    for (float& sample : sound) sample = float(sample * pow(10, db / 20));
    return sound;
}

static void NewEffectsKeepTheRules() {
    const Sound song = MadeUpSong(48000), song44 = MadeUpSong(44100);
    for (const auto& [name, t] : NewCases()) {
        // Standard settings sent as numbers sound bit for bit like none sent (the settings a case sets stay).
        EffectTargets standard = t;
        for (int s = kCompressorThreshold; s < kSettingCount; s++)
            if (std::isnan(standard.settings[s])) standard.settings[s] = kSettingRanges[s].standard;
        Check(Render(standard, song44, 44100) == Render(t, song44, 44100), std::string(name) + " with standard settings sounds different");
        const Sound wanted = Render(t, song44, 44100);
        for (int framesPerCall : {1, 7, 129, 997, 4096})
            Check(Render(t, song44, 44100, 2, framesPerCall) == wanted, std::string(name) + " changes with the buffer size");
        // Other rates: the same level from 44.1 kHz on, and never running away, up to the highest.
        const Sound at48 = Render(t, song, 48000);
        for (int rate : {8000, 22050, 44100, 96000, 192000, 384000}) {
            const Sound out = Render(t, MadeUpSong(rate), rate);
            double highest = 0;
            for (float sample : out) highest = std::max(highest, double(std::isfinite(sample) ? fabsf(sample) : 1e9f));
            Check(highest < 4, std::string(name) + " runs away at " + std::to_string(rate));
            if (rate >= 44100) Check(fabs(Db(Rms(out) / Rms(at48))) < 1.5, std::string(name) + " has another level at " + std::to_string(rate));
        }
    }
    // One channel keeps the left side, as with the others.
    EffectTargets all = NewCases().back().targets;
    Sound one, both;
    for (size_t f = 0; f < song.size() / 2; f++) { one.push_back(song[f * 2]); both.push_back(song[f * 2]); both.push_back(song[f * 2]); }
    const Sound mono = Render(all, one, 48000, 1), stereo = Render(all, both, 48000);
    bool isLeft = true;
    for (size_t f = 0; f < mono.size(); f++) isLeft &= mono[f] == stereo[f * 2];
    Check(isLeft, "added effects: mono is not the left side");
}

static void NewEffectsKeepTheLoudness() {
    printf("Added effects, level against the dry sound after the loudness correction (dB): test song, pink noise at -14, -18 and\n"
           "-24 dBFS RMS (same on both sides / not)\n");
    const Sound song = MadeUpSong(48000);
    std::vector<std::pair<const char*, Sound>> sounds = {{"song", song}};
    for (double db : {-14.0, -18.0, -24.0}) {
        sounds.push_back({"pink same", PinkNoise(48000, 6, db, true)});
        sounds.push_back({"pink apart", PinkNoise(48000, 6, db, false)});
    }
    for (const auto& [name, t] : NewCases()) {
        if (std::string(name).find("start") == std::string::npos) continue;
        printf("  %-18s", name);
        for (const auto& [kind, sound] : sounds) {
            const Sound out = Render(t, sound, 48000);
            const size_t settled = 48000 * 2;  // after the first second: the compressor's detector has settled
            const double db = Db(Rms(out, settled) / Rms(sound, settled));
            printf(" %6.2f", db);
            if (std::string(kind) == "song") Check(fabs(db) < 1.5, std::string(name) + " changes the loudness of the test song");
        }
        printf("\n");
    }
}

static void NewEffectsLoudnessPoints() {
    // What the loudness tables are made of: each effect at 0, 25, 50, 75 and 100 % with no correction of its own.
    printf("Added effects without their correction (dB at 0, 25, 50, 75, 100 %%): test song / pink same / pink apart at -18\n");
    const Sound song = MadeUpSong(48000), same = PinkNoise(48000, 6, -18, true), apart = PinkNoise(48000, 6, -18, false);
    const char* names[] = {"compressor", "8D", "phaser"};
    const LoudnessCurve* curves[] = {&kCompressorDb, &kEightDDb, &kPhaserDb};
    for (int e = 0; e < 3; e++) {
        printf("  %-11s", names[e]);
        for (const Sound* sound : {&song, &same, &apart}) {
            for (float share : {0.f, 0.25f, 0.5f, 0.75f, 1.f}) {
                EffectTargets t;
                (e == 0 ? t.compressor : e == 1 ? t.eightD : t.phaser) = share;
                const Sound out = Render(t, *sound, 48000);
                const double db = Db(Rms(out, 96000) / Rms(*sound, 96000)) + ValueAt(*curves[e], share);
                printf(" %5.2f", share == 0 ? 0 : db);
            }
            printf(" |");
        }
        printf("\n");
    }
}

// The settings of the added effects, each with its effect switched on.
static std::vector<SettingCase> NewSettingCases() {
    auto compressor = [](EffectTargets& t) { t.compressor = 1; };
    auto eightD = [](EffectTargets& t) { t.eightD = 1; };
    auto filter = [](EffectTargets& t) { t.filter = 1; };
    auto phaser = [](EffectTargets& t) { t.phaser = 1; };
    return {
        {"compressor threshold", kCompressorThreshold, compressor}, {"compressor ratio", kCompressorRatio, compressor},
        {"compressor attack", kCompressorAttack, compressor}, {"compressor release", kCompressorRelease, compressor},
        {"compressor detector", kCompressorDetector, compressor},
        {"8D rate", kEightDRate, eightD}, {"8D sync", kEightDSync, [](EffectTargets& t) { t.eightD = 1; t.beatSeconds = kReferenceBeatSeconds; }}, {"8D depth", kEightDDepth, eightD},
        {"8D rate (in sync)", kEightDRate, [](EffectTargets& t) { t.eightD = 1; t.settings[kEightDSync] = 1; t.beatSeconds = kReferenceBeatSeconds; }},
        {"filter type", kFilterType, filter}, {"filter cutoff", kFilterCutoff, filter}, {"filter resonance", kFilterResonance, filter},
        {"band-pass cutoff", kFilterCutoff, [](EffectTargets& t) { t.filter = 1; t.settings[kFilterType] = 2; }},
        {"high-pass resonance", kFilterResonance, [](EffectTargets& t) { t.filter = 1; t.settings[kFilterType] = 1; }},
        {"phaser rate", kPhaserRate, phaser}, {"phaser depth", kPhaserDepth, phaser}, {"phaser feedback", kPhaserFeedback, phaser},
        {"phaser stages", kPhaserStages, phaser}, {"phaser spread", kPhaserSpread, phaser},
    };
}

static void NewSettingsStayInBoundsAndDoNotClick() {
    printf("Added settings at their ends, effect at 100%%: level against the dry song (dB); largest bend while dragged every 10 ms\n");
    const Sound song = MadeUpSong(48000);
    for (const auto& [name, setting, on] : NewSettingCases()) {
        EffectTargets t;
        on(t);
        const Sound standard = Render(t, song, 48000);
        const double standardDb = Db(Rms(standard) / Rms(song));
        printf("  %-22s %6.2f", name, standardDb);
        const SettingRange range = kSettingRanges[setting];
        for (float end : {range.lowest, range.highest}) {
            EffectTargets changed = t;
            changed.settings[setting] = end;
            const Sound out = Render(changed, song, 48000);
            bool isFinite = true;
            for (float sample : out) isFinite &= std::isfinite(sample) && fabsf(sample) < 4;
            const double db = Db(Rms(out) / Rms(song));
            printf("  %g: %6.2f", end, db);
            Check(isFinite, std::string(name) + " at " + std::to_string(end) + " runs away");
            Check(db < standardDb + 1.5, std::string(name) + " at " + std::to_string(end) + " is too loud");
            if (end != range.standard) Check(out != standard, std::string(name) + " at " + std::to_string(end) + " changes nothing");
        }
        std::mt19937 random(4);
        const Played played = PlayWhile(3, [&](int, EffectTargets& now) {
            now.settings[setting] = range.lowest + (range.highest - range.lowest) * float(random() % 11) / 10;
        }, t);
        printf("  bend %.5f\n", played.largestBend);
        Check(played.largestBend < 0.01, std::string(name) + " clicks");
    }
    printf("Added effects, largest bend of the wave\n");
    auto none = [](int, EffectTargets&) {};
    for (const auto& [name, on] : NewCases()) {
        std::mt19937 random(1);
        const Played left = PlayWhile(3, none, on);
        const Played toggled = PlayWhile(4, [&](int tick, EffectTargets& t) { t = tick / 60 % 2 ? on : EffectTargets{}; });
        const Played dragged = PlayWhile(4, [&](int, EffectTargets& t) {
            auto drag = [&](float full) { return full == 0 ? 0 : full * float(random() % 21) / 20; };
            t = on;
            t.compressor = drag(on.compressor); t.eightD = drag(on.eightD); t.filter = drag(on.filter); t.phaser = drag(on.phaser);
        });
        printf("  %-18s left on %.5f, on and off %.5f, dragged %.5f\n", name, left.largestBend, toggled.largestBend, dragged.largestBend);
        Check(left.largestBend < 0.01 && toggled.largestBend < 0.01 && dragged.largestBend < 0.01, std::string(name) + " clicks");
    }
    // Switched off, the sound is the original again, bit for bit, within 0.2 s.
    const Played plain = PlayWhile(2, none);
    EffectTargets four = NewCases()[8].targets;
    const Played played = PlayWhile(2, [&](int tick, EffectTargets& t) { if (tick == 100) t = {}; }, four);
    size_t last = 0;
    for (size_t i = 0; i < plain.sound.size(); i++) if (plain.sound[i] != played.sound[i]) last = i;
    const double fadeMs = (double(last / 2) / 48000 - 1) * 1000;
    printf("Added effects switched off: unchanged sound after %.0f ms\n", fadeMs);
    Check(fadeMs > 0 && fadeMs < 200 && !played.isBusyAtEnd, "the added effects do not end as the original");
}

static void NewEffectsTakeNonsense() {
    const Sound song = MadeUpSong(48000);
    for (float bad : {NAN, INFINITY, -INFINITY, 0.f, -0.5f, 1e-30f, 1e30f}) {
        EffectTargets t;
        t.compressor = t.eightD = t.filter = t.phaser = bad;
        t.beatSeconds = bad;
        t.settings.fill(bad);
        EffectTargets on = NewCases()[8].targets;
        on.settings.fill(bad);
        on.settings[kEightDSync] = 1;
        on.beatSeconds = bad;
        for (const EffectTargets& targets : {t, on}) {
            bool isFine = true;
            for (float sample : Render(targets, song, 48000)) isFine &= std::isfinite(sample) && fabsf(sample) < 4;
            Check(isFine, "added effects: a setting of " + std::to_string(bad) + " breaks the sound");
        }
    }
    // 8D in time with the beat: a tempo that is no number or not music plays as 120 BPM.
    EffectTargets usual;
    usual.eightD = 1;
    usual.settings[kEightDSync] = 1;
    usual.beatSeconds = 0.5f;
    const Sound wanted = Render(usual, song, 48000);
    for (float bad : {NAN, INFINITY, 0.f, -1.f, 0.01f, 100.f}) {
        EffectTargets t = usual;
        t.beatSeconds = bad;
        Check(Render(t, song, 48000) == wanted, "8D's beat of " + std::to_string(bad) + " s is not 120 BPM");
    }
    EffectTargets fast = usual;
    fast.beatSeconds = 0.3f;
    Check(Render(fast, song, 48000) != wanted, "8D in sync does not follow the beat");
    // The phaser's loop never runs away: the most feedback on loud noise for 20 s.
    EffectTargets loop;
    loop.phaser = 1;
    loop.settings[kPhaserFeedback] = 90;
    loop.settings[kPhaserStages] = 4;
    loop.settings[kPhaserRate] = 4;
    Sound noise = PinkNoise(48000, 20, -3, false);
    const Sound out = Render(loop, noise, 48000);
    double first = Rms(out, 0, 48000 * 4), lastPart = Rms(out, out.size() - 48000 * 4);
    float highest = 0;
    for (float sample : out) highest = std::isfinite(sample) ? std::max(highest, fabsf(sample)) : 1e9f;
    printf("Phaser at 90%% feedback on loud noise: first 2 s %.1f dB, last 2 s %.1f dB, peak %.2f\n", Db(first), Db(lastPart), highest);
    Check(highest < 8 && fabs(Db(lastPart / first)) < 1, "the phaser's feedback runs away");
}

static void MeasureTheNewEffects() {
    constexpr int kRate = 48000;
    constexpr double kTau = 6.283185307179586;
    auto sine = [&](double hz, double rmsDb, double seconds) {
        Sound s(size_t(seconds * kRate) * 2);
        const double peak = pow(10, rmsDb / 20) * sqrt(2.0);
        for (size_t i = 0; i < s.size() / 2; i++) s[i * 2] = s[i * 2 + 1] = float(peak * sin(kTau * hz * double(i) / kRate));
        return s;
    };
    // Compressor: a steady 1 kHz tone, quiet and loud, at the start amount and standard settings.
    printf("Compressor at %.0f%%, standard settings (threshold -24 dB, 4:1, 10 ms, 150 ms, RMS): change of a 1 kHz tone\n", kCompressorStart * 100);
    for (double db : {-40.0, -30.0, -20.0, -15.0, -10.0, -6.0}) {
        EffectTargets t;
        t.compressor = kCompressorStart;
        const Sound in = sine(1000, db, 2), out = Render(t, in, kRate);
        const double change = Db(Rms(out, kRate) / Rms(in, kRate));
        printf("  %5.0f dBFS: %+.2f dB (the compressed part alone: make-up %+.2f, reduction %.2f)\n", db, change,
               Compressor::MakeUpDb(-24, 4), Compressor::ReductionDb(db, -24, 4));
    }
    // 8D: a mono noise, its left and right level and the far ear's delay in each eighth of one circle.
    {
        EffectTargets t;
        t.eightD = kEightDStart;
        t.settings[kEightDRate] = 0.5f;  // a circle in 2 s
        const Sound in = PinkNoise(kRate, 2, -18, true), out = Render(t, in, kRate);
        printf("8D at %.0f%%, depth 100%%, one circle (2 s) of mono noise: left / right level against the dry (dB), far ear later by (ms)\n", kEightDStart * 100);
        for (int part = 0; part < 8; part++) {
            const size_t from = size_t(part) * kRate / 4, to = from + kRate / 4;
            double l = 0, r = 0, dry = 0;
            for (size_t i = from; i < to; i++) { l += double(out[i * 2]) * out[i * 2]; r += double(out[i * 2 + 1]) * out[i * 2 + 1]; dry += double(in[i * 2]) * in[i * 2]; }
            int bestLag = 0;
            double best = -1e30;
            for (int lag = -40; lag <= 40; lag++) {
                double sum = 0;
                for (size_t i = from + 50; i < to - 50; i++) sum += double(out[i * 2]) * out[(i + lag) * 2 + 1];
                if (sum > best) { best = sum; bestLag = lag; }
            }
            printf("  %3d-%3d deg: left %6.1f, right %6.1f, right later by %+.2f ms\n", part * 45, part * 45 + 45, 10 * log10(l / dry), 10 * log10(r / dry),
                   1000.0 * bestLag / kRate);
        }
    }
    // Filter: the level of a tone at the cutoff (1 kHz) and an octave either side, per type and resonance.
    printf("Filter at 100%%, cutoff 1 kHz: level of a tone at 0.5, 1 and 2 kHz (dB)\n");
    for (int type = 0; type < 3; type++)
        for (float q : {0.7f, 2.f, 5.f, 10.f}) {
            printf("  %s Q %4.1f:", type == 0 ? "low-pass " : type == 1 ? "high-pass" : "band-pass", q);
            for (double hz : {500.0, 1000.0, 2000.0}) {
                EffectsEngine engine;
                EffectTargets t;
                t.filter = 1;
                t.settings[kFilterType] = float(type);
                t.settings[kFilterResonance] = q;
                const Sound in = sine(hz, -20, 1);
                Sound out = in;
                engine.SetTargets(t);
                engine.Start(kRate, true);
                // Without the loudness correction: the filter alone.
                const float correction = powf(10, -Filter::LouderDb(1, float(type), 1000, q, kRate) / 20);
                engine.Process(out.data(), int(out.size()) / 2, 2);
                printf(" %+6.1f", Db(Rms(out, kRate / 2) / Rms(in, kRate / 2) / std::max(correction, powf(10, -6.f / 20))));
            }
            printf("  (correction %+.1f dB)\n", -std::max(Filter::LouderDb(1, float(type), 1000, q, kRate), -6.f));
        }
    // Phaser: the notches. A steady tone's lowest and highest level over one sweep shows how deep a notch goes there.
    printf("Phaser, standard settings (6 stages, depth 60%%, feedback 30%%, 0.3 Hz): lowest / highest level of a tone over a sweep (dB)\n");
    for (float share : {kPhaserStart, 1.f}) {
        printf("  amount %3.0f%%:", share * 100);
        for (double hz : {200.0, 400.0, 800.0, 1600.0, 3200.0}) {
            EffectTargets t;
            t.phaser = share;
            const Sound in = sine(hz, -20, 4), out = Render(t, in, kRate);
            double lowest = 1e9, highest = 0;
            const size_t window = size_t(kRate / 100);
            for (size_t at = kRate / 2; at + window <= out.size() / 2; at += window / 2) {
                double sum = 0;
                for (size_t i = at; i < at + window; i++) sum += double(out[i * 2]) * out[i * 2];
                lowest = std::min(lowest, sum);
                highest = std::max(highest, sum);
            }
            const double dry = Rms(in) * Rms(in) * double(window);
            printf("  %4.0f Hz %.1f/%.1f", hz, 10 * log10(lowest / dry), 10 * log10(highest / dry));
        }
        printf("\n");
    }
    for (int stages : {4, 6, 8}) {
        // A first-order all-pass turns a tone at f by 2 atan(f / break); n of them cancel the sound at half turns.
        printf("  %d stages, notches at depth 60%% sweep between:", stages);
        for (int k = 0; k < stages / 2; k++) {
            const double factor = tan(3.14159265 * (2 * k + 1) / (2.0 * stages));
            printf(" %.0f-%.0f Hz", 800 * pow(2, -2.5 * 0.6) * factor, std::min(800 * pow(2, 2.5 * 0.6) * factor, 0.45 * kRate));
        }
        printf("\n");
    }
}

static void NewEffectsCost() {
    // The most work each one can take, on one minute of music at 48 kHz, on this computer.
    printf("CPU for one minute of music at 48 kHz, most expensive settings (ms on this computer)\n");
    Sound minute;
    const Sound song = MadeUpSong(48000);
    for (int i = 0; i < 15; i++) minute.insert(minute.end(), song.begin(), song.end());
    std::vector<std::pair<const char*, EffectTargets>> cases;
    EffectTargets t;
    t.compressor = 1; t.settings[kCompressorDetector] = 1; t.settings[kCompressorThreshold] = -60; cases.push_back({"compressor", t});
    t = {}; t.eightD = 1; t.settings[kEightDRate] = 2; cases.push_back({"8D", t});
    t = {}; t.filter = 1; t.settings[kFilterType] = 2; t.settings[kFilterResonance] = 10; cases.push_back({"filter", t});
    t = {}; t.phaser = 1; t.settings[kPhaserStages] = 8; t.settings[kPhaserFeedback] = 90; t.settings[kPhaserRate] = 4; cases.push_back({"phaser", t});
    t = {}; t.chorus = 1; cases.push_back({"chorus (for comparison)", t});
    t = {}; t.reverb = 1; t.room = 2; cases.push_back({"hall (for comparison)", t});
    for (const auto& [name, targets] : cases) {
        double best = 1e9;
        for (int run = 0; run < 3; run++) {
            const auto start = std::chrono::steady_clock::now();
            const Sound out = Render(targets, minute, 48000);
            best = std::min(best, std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - start).count());
            Check(out.size() == minute.size(), "");
        }
        printf("  %-24s %6.1f ms\n", name, best);
    }
}

static void NoCallHangsWithTheNewEffects() {
    EffectsEngine engine;
    std::mt19937 random(9);
    auto share = [&] { return random() % 3 == 0 ? 0.f : float(random() % 101) / 100; };
    Sound sound(1024 * 2);
    double slowestMs = 0;
    bool isFine = true;
    for (int call = 0; call < 20000; call++) {
        if (random() % 30 == 0) {
            EffectTargets t;
            t.compressor = share(); t.eightD = share(); t.filter = share(); t.phaser = share(); t.chorus = share();
            t.beatSeconds = 60.f / float(20 + random() % 380);
            for (int s = kCompressorThreshold; s < kSettingCount; s++)
                if (random() % 2) t.settings[s] = kSettingRanges[s].lowest + (kSettingRanges[s].highest - kSettingRanges[s].lowest) * float(random() % 1001) / 1000;
            engine.SetTargets(t);
            engine.Prepare(48000, t.IsAnyOn(), -1, t.settings);
        }
        if (random() % 500 == 0) engine.Start(48000, random() % 2 == 0);
        const int frames = 1 + int(random() % 1024);
        for (int i = 0; i < frames * 2; i++) sound[size_t(i)] = float(int(random() % 2001) - 1000) / 1000;
        const auto start = std::chrono::steady_clock::now();
        engine.Process(sound.data(), frames, 2);
        slowestMs = std::max(slowestMs, std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - start).count());
        for (int i = 0; i < frames * 2; i++) isFine &= std::isfinite(sound[size_t(i)]) && fabsf(sound[size_t(i)]) < 16;
    }
    printf("added effects, random changes: slowest call %.2f ms\n", slowestMs);
    Check(isFine, "the added effects break with random changes");
    Check(slowestMs < 200, "a call took more than 200 ms with the added effects");
}

static void TheAddedEffectsWork() {
    NewEffectsKeepTheRules();
    NewEffectsLoudnessPoints();
    NewEffectsKeepTheLoudness();
    NewSettingsStayInBoundsAndDoNotClick();
    NewEffectsTakeNonsense();
    MeasureTheNewEffects();
    NewEffectsCost();
    NoCallHangsWithTheNewEffects();
}
