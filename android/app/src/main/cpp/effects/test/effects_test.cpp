// Desktop test of the effects engine (README.md says how to run it). Prints what it measured; exits 1 if a check fails.
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <functional>
#include <mutex>
#include <new>
#include <random>
#include <string>
#include <thread>
#include "every_effect.h"
#include "made_up_song.h"
#include "reference_cases.h"

// Counts what each thread allocates, and how much memory is held.
static thread_local int allocationsHere = 0;
static std::atomic<long> bytesHeld{0};
void* operator new(size_t size) {
    allocationsHere++;
    bytesHeld += long(size);
    auto* memory = static_cast<size_t*>(malloc(size + 16));
    if (!memory) throw std::bad_alloc();
    *memory = size;
    return memory + 2;
}
void operator delete(void* pointer) noexcept {
    if (!pointer) return;
    allocationsHere++;
    size_t* memory = static_cast<size_t*>(pointer) - 2;
    bytesHeld -= long(*memory);
    free(memory);
}
void operator delete(void* pointer, size_t) noexcept { operator delete(pointer); }

static int failures = 0;
static void Check(bool isTrue, const std::string& what) {
    if (isTrue) return;
    failures++;
    printf("FAILED: %s\n", what.c_str());
}

using Sound = std::vector<float>;

static Sound Render(const EffectTargets& targets, Sound sound, int rate, int channels = 2, int framesPerCall = 1024) {
    EffectsEngine engine;
    engine.SetTargets(targets);
    engine.Start(rate, true);
    const int frames = int(sound.size()) / channels;
    for (int at = 0; at < frames; at += framesPerCall)
        engine.Process(&sound[size_t(at) * channels], std::min(framesPerCall, frames - at), channels);
    return sound;
}

static double Rms(const Sound& sound, size_t from = 0, size_t to = SIZE_MAX) {
    double sum = 0;
    to = std::min(to, sound.size());
    for (size_t i = from; i < to; i++) sum += double(sound[i]) * sound[i];
    return sqrt(sum / double(to - from));
}
static double Db(double ratio) { return 20 * log10(ratio + 1e-12); }

static void SoundsLikeTheOriginalChain() {
    FILE* file = fopen(REFERENCE_FILE, "rb");
    if (!file) { Check(false, "reference.f32 is missing"); return; }
    printf("Difference from the original chain (dB below the sound), largest single sample\n");
    const Sound song = MadeUpSong(kReferenceRate);
    for (const auto& [name, targets] : ReferenceCases()) {
        const Sound out = Render(targets, song, kReferenceRate);
        // The correction is the engine's own step after the chain; the original was rendered without it.
        const float louderDb = VocalsWidthDb(targets.vocals, targets.width) + (targets.lofi > 0 ? ValueAt(kLofiDb, targets.lofi) : 0) +
                               ValueAt(kChorusDb, targets.chorus) + ValueAt(kFlangerDb, targets.flanger) +
                               ValueAt(kDelayDb, targets.delay) + ValueAt(kRoomDb[targets.room], targets.reverb);
        const float gain = powf(10, -louderDb / 20);
        Sound wanted, off;
        for (size_t frame = 0; frame < song.size() / 2; frame += kReferenceStep)
            for (int c = 0; c < 2; c++) {
                float original = 0;
                if (fread(&original, sizeof(float), 1, file) != 1) Check(false, "reference.f32 is too short");
                wanted.push_back(original * gain);
                off.push_back(out[frame * 2 + c] - original * gain);
            }
        float largest = 0;
        for (float difference : off) largest = std::max(largest, fabsf(difference));
        const double below = Db(Rms(off) / Rms(wanted));
        printf("  %-15s %7.1f dB  %.1e\n", name, below, largest);
        Check(below < -80, std::string(name) + " differs from the original chain");
    }
    fclose(file);
}

static void OtherRatesSoundTheSame() {
    printf("Level against 48 kHz, largest difference over 0.2 s windows (left side)\n");
    auto windows = [](const Sound& sound, int rate) {
        std::vector<double> levels;
        const size_t length = size_t(rate / 5) * 2;
        for (size_t at = 0; at + length <= sound.size(); at += length) levels.push_back(Rms(sound, at, at + length));
        return levels;
    };
    for (const auto& [name, targets] : ReferenceCases()) {
        const auto wanted = windows(Render(targets, MadeUpSong(48000), 48000), 48000);
        printf("  %-15s", name);
        for (int rate : {8000, 22050, 44100, 96000, 192000}) {
            const Sound out = Render(targets, MadeUpSong(rate), rate);
            const auto levels = windows(out, rate);
            double worst = 0, highest = 0;
            for (size_t w = 0; w < wanted.size(); w++) worst = std::max(worst, fabs(Db(levels[w] / wanted[w])));
            for (float sample : out) highest = std::max(highest, double(std::isfinite(sample) ? fabsf(sample) : 1e9f));
            printf("  %d: %.2f dB", rate, worst);
            Check(highest < 4, std::string(name) + " runs away at " + std::to_string(rate));
            // Below 44.1 kHz the song itself has no highs left.
            if (rate >= 44100) Check(worst < 1.5, std::string(name) + " has another level at " + std::to_string(rate));
        }
        printf("\n");
    }
}

static void BufferSizesDoNotMatter() {
    const Sound song = MadeUpSong(44100);
    for (const auto& [name, targets] : ReferenceCases()) {
        const Sound wanted = Render(targets, song, 44100);
        for (int framesPerCall : {1, 7, 129, 997, 4096}) {
            const Sound out = Render(targets, song, 44100, 2, framesPerCall);
            Check(memcmp(out.data(), wanted.data(), out.size() * sizeof(float)) == 0, std::string(name) + " changes with the buffer size");
        }
    }
}

static void OffAndManyChannelsAreUntouched() {
    const Sound song = MadeUpSong(48000);
    Check(Render({}, song, 48000) == song, "everything off changes the sound");
    EffectTargets all = ReferenceCases().back().targets;
    const Sound sixChannels(6 * 4800, 0.25f);
    Check(Render(all, sixChannels, 48000, 6) == sixChannels, "5.1 is changed");

    // One channel is the left side of the same sound on both channels.
    Sound one, both;
    for (size_t f = 0; f < song.size() / 2; f++) { one.push_back(song[f * 2]); both.push_back(song[f * 2]); both.push_back(song[f * 2]); }
    const Sound mono = Render(all, one, 48000, 1), stereo = Render(all, both, 48000);
    bool isLeft = true;
    for (size_t f = 0; f < mono.size(); f++) isLeft &= mono[f] == stereo[f * 2];
    Check(isLeft, "mono is not the left side");
}

// Plays a low tone (its own steps from sample to sample are small, so a click stands out) while `change` is called
// before every 10 ms, with the worker's part done right after each change. Returns the largest bend of the wave.
struct Played { Sound sound; double largestBend; bool isBusyAtEnd; };
static Played PlayWhile(double seconds, const std::function<void(int tick, EffectTargets&)>& change, EffectTargets targets = {}, int rate = 48000) {
    constexpr double kTau = 6.283185307179586;
    EffectsEngine engine;
    engine.SetTargets(targets);
    engine.Start(rate, true);
    const int frames = rate / 100;
    Played played{{}, 0, true};
    for (int tick = 0; tick < int(seconds * 100); tick++) {
        change(tick, targets);
        engine.SetTargets(targets);
        engine.Prepare(rate, targets.IsAnyOn(), targets.RoomInUse(), targets.settings);
        Sound part(size_t(frames) * 2);
        for (int i = 0; i < frames; i++) {
            const double t = double(tick * frames + i) / rate;
            const double fadeIn = std::min(1.0, t * 20);  // a hard start would itself be a click, and echo
            part[i * 2] = float(fadeIn * (0.4 * sin(kTau * 110 * t) + 0.1 * cos(kTau * 70 * t)));
            part[i * 2 + 1] = float(fadeIn * (0.4 * sin(kTau * 110 * t) - 0.1 * cos(kTau * 90 * t)));
        }
        const int before = allocationsHere;
        played.isBusyAtEnd = engine.Process(part.data(), frames, 2);
        Check(allocationsHere == before, "Process allocated");
        played.sound.insert(played.sound.end(), part.begin(), part.end());
    }
    for (size_t i = 4; i < played.sound.size(); i++) {
        const double bend = played.sound[i] - 2.0 * played.sound[i - 2] + played.sound[i - 4];
        played.largestBend = std::max(played.largestBend, fabs(bend));
    }
    return played;
}

static void ChangesDoNotClick() {
    // A jump of 1 % of full scale bends the wave by 0.01; that is what a quiet click is.
    constexpr double kQuietClick = 0.01;
    auto none = [](int, EffectTargets&) {};
    printf("Largest bend of the wave (a click of 1%% of full scale: 0.01). The tone alone: %.5f\n", PlayWhile(1, none).largestBend);
    auto report = [&](const std::string& name, const Played& played) {
        printf("  %-34s %.5f\n", name.c_str(), played.largestBend);
        Check(played.largestBend < kQuietClick, name + " clicks");
    };
    for (const auto& reference : ReferenceCases()) {
        const std::string name = reference.name;
        const EffectTargets on = reference.targets;
        if (name.find("100") == std::string::npos) continue;
        report(name + ", left on", PlayWhile(3, none, on));
        report(name + ", on and off", PlayWhile(4, [&](int tick, EffectTargets& t) { t = tick / 60 % 2 ? on : EffectTargets{}; }));
        std::mt19937 random(1);
        report(name + ", dragged", PlayWhile(4, [&](int, EffectTargets& t) {
            auto drag = [&](float full) { return full == 0 ? 0 : full * float(random() % 21) / 20; };
            t.vocals = drag(on.vocals); t.width = drag(on.width); t.lofi = drag(on.lofi); t.chorus = drag(on.chorus);
            t.flanger = drag(on.flanger); t.delay = drag(on.delay); t.reverb = drag(on.reverb); t.room = on.room;
        }));
    }
    EffectTargets reverb;
    reverb.reverb = 1;
    report("another room every 0.3 s", PlayWhile(5, [](int tick, EffectTargets& t) { t.room = tick / 30 % 3; }, reverb));
    report("another room every 10 ms", PlayWhile(5, [](int tick, EffectTargets& t) { t.room = tick % 3; }, reverb));
    EffectTargets delay;
    delay.delay = 1;
    report("another tempo every 0.2 s", PlayWhile(5, [](int tick, EffectTargets& t) { t.beatSeconds = 0.3f + 0.1f * float(tick / 20 % 7); }, delay));
}

static void SwitchedOffEndsExactlyAsTheOriginal() {
    const EffectTargets on = ReferenceCases().back().targets;
    const Played plain = PlayWhile(2, [](int, EffectTargets&) {});
    const Played played = PlayWhile(2, [&](int tick, EffectTargets& t) { if (tick == 100) t = {}; }, on);
    size_t last = 0;
    for (size_t i = 0; i < plain.sound.size(); i++) if (plain.sound[i] != played.sound[i]) last = i;
    const double fadeMs = (double(last / 2) / 48000 - 1) * 1000;
    printf("Switched off: unchanged sound after %.0f ms\n", fadeMs);
    Check(fadeMs > 0 && fadeMs < 200, "the fade out is not done in time");
    Check(!played.isBusyAtEnd, "still busy after switching off");
}

static void ASeekDropsTheEchoesAndTheNextSongKeepsThem() {
    EffectTargets on;
    on.reverb = on.delay = 1;
    on.room = 2;
    auto tailAfter = [&](bool isFresh) {
        EffectsEngine engine;
        engine.SetTargets(on);
        engine.Start(48000, true);
        Sound song = MadeUpSong(48000);
        engine.Process(song.data(), int(song.size()) / 2, 2);
        engine.Start(48000, isFresh);
        Sound silence(48000 * 2, 0.f);
        engine.Process(silence.data(), 48000, 2);
        return Rms(silence);
    };
    Check(tailAfter(true) == 0, "echoes of the old place are heard after a seek");
    Check(tailAfter(false) > 0.01, "the next song cuts the echoes");
}

static void MemoryIsSmallAndGivenBack() {
    for (int rate : {48000, 96000}) {
        const long before = bytesHeld;
        auto kilobytes = [&](const std::function<void(EffectsEngine&)>& use) {
            EffectsEngine engine;
            engine.Start(rate, true);
            use(engine);
            return double(bytesHeld - before) / 1024;
        };
        printf("Memory at %d Hz:", rate);
        printf(" effects without reverb %.0f KB;", kilobytes([&](auto& e) { e.Prepare(rate, true, -1); }));
        const double all[] = {kilobytes([&](auto& e) { e.Prepare(rate, false, 0); }), kilobytes([&](auto& e) { e.Prepare(rate, false, 1); }), kilobytes([&](auto& e) { e.Prepare(rate, false, 2); })};
        printf(" small room %.0f KB, stage %.0f KB, hall %.0f KB\n", all[0], all[1], all[2]);
        Check(bytesHeld == before, "an engine leaks");

        EffectsEngine engine;
        EffectTargets on;
        on.reverb = 1;
        on.room = 2;
        engine.SetTargets(on);
        engine.Start(rate, true);
        engine.SetTargets({});
        Sound sound(size_t(rate) * 2, 0.1f);
        Check(!engine.Process(sound.data(), rate, 2), "still busy a second after switching off");
        Check(engine.Prepare(rate, false, -1), "not settled after switching off");
        Check(bytesHeld - before == long(sound.size() * sizeof(float)), "memory is kept after switching off");
    }
}

// Settings change on one thread while another plays: for the thread sanitizer, and to see that the effect always arrives.
static void TwoThreadsWorkTogether() {
    EffectsEngine engine;
    engine.Start(48000, true);
    std::atomic<int> wish{0};  // 0 = off, 1 to 3 = a room
    std::atomic<bool> isDone{false};
    std::thread audio([&] {
        Sound sound(512 * 2);
        while (!isDone) {
            const int now = wish;
            EffectTargets t;
            if (now > 0) { t.reverb = 1; t.room = now - 1; t.chorus = 0.5f; }
            for (size_t i = 0; i < sound.size(); i++) sound[i] = float(i % 100) / 200;
            engine.SetTargets(t);
            engine.Process(sound.data(), 512, 2);
        }
    });
    std::mt19937 random(2);
    for (int change = 0; change < 300; change++) {
        wish = int(random() % 4);
        engine.Prepare(48000, wish > 0, wish - 1);
        std::this_thread::sleep_for(std::chrono::microseconds(random() % 3000));
    }
    wish = 0;
    bool isSettled = false;
    for (int tries = 0; tries < 500 && !isSettled; tries++) {
        isSettled = engine.Prepare(48000, false, -1);
        std::this_thread::sleep_for(std::chrono::milliseconds(10));
    }
    Check(isSettled, "the memory never came back");
    isDone = true;
    audio.join();
}

static void NonsenseSettingsAreHarmless() {
    const Sound song = MadeUpSong(48000);
    for (float bad : {NAN, INFINITY, -INFINITY, 0.f, -0.5f, 1e-30f, 1e30f}) {
        EffectTargets beat;
        beat.delay = 1;
        beat.beatSeconds = bad;
        EffectTargets every = {bad, bad, bad, bad, bad, bad, bad, 99, bad, bad};
        EffectTargets lowRoom = every;
        lowRoom.room = -7;
        for (const EffectTargets& targets : {beat, every, lowRoom}) {
            bool isFine = true;
            for (float sample : Render(targets, song, 48000)) isFine &= std::isfinite(sample) && fabsf(sample) < 4;
            Check(isFine, "a setting of " + std::to_string(bad) + " breaks the sound");
        }
    }
    EffectTargets usual, infinite;
    usual.delay = infinite.delay = 1;
    infinite.beatSeconds = INFINITY;
    Check(Render(infinite, song, 48000) == Render(usual, song, 48000), "an infinite beat is not the usual one");
}


// The settings ("More controls"). Each list entry: a setting, the effect it belongs to, switched on.
struct SettingCase { const char* name; Setting setting; std::function<void(EffectTargets&)> on; };
static std::vector<SettingCase> SettingCases() {
    auto room = [](int r) { return [r](EffectTargets& t) { t.reverb = 1; t.room = r; }; };
    auto lofi = [](EffectTargets& t) { t.lofi = 1; };
    return {
        {"reverb decay", kReverbDecay, room(1)}, {"reverb pre-delay", kReverbPreDelay, room(1)}, {"reverb high cut", kReverbHighCut, room(1)},
        {"reverb size", kReverbSize, room(1)}, {"hall decay", kReverbDecay, room(2)}, {"small room decay", kReverbDecay, room(0)},
        {"delay time", kDelayTime, [](auto& t) { t.delay = 1; }}, {"delay feedback", kDelayFeedback, [](auto& t) { t.delay = 1; }},
        {"delay ping-pong", kDelayPingPong, [](auto& t) { t.delay = 1; }}, {"delay tone", kDelayTone, [](auto& t) { t.delay = 1; }},
        {"chorus rate", kChorusRate, [](auto& t) { t.chorus = 1; }}, {"chorus depth", kChorusDepth, [](auto& t) { t.chorus = 1; }},
        {"flanger rate", kFlangerRate, [](auto& t) { t.flanger = 1; }}, {"flanger depth", kFlangerDepth, [](auto& t) { t.flanger = 1; }},
        {"flanger feedback", kFlangerFeedback, [](auto& t) { t.flanger = 1; }},
        {"lo-fi cutoff", kLofiCutoff, lofi}, {"lo-fi wow and flutter", kLofiWowFlutter, lofi}, {"lo-fi drive", kLofiDrive, lofi},
        {"lo-fi crackle", kLofiCrackle, lofi}, {"lo-fi hiss", kLofiHiss, lofi},
        {"vocals band", kVocalsBand, [](auto& t) { t.vocals = 1; }}, {"vocals cut", kVocalsCut, [](auto& t) { t.vocals = 1; }},
        {"width mono bass", kWidthMonoBass, [](auto& t) { t.width = 1; }},
    };
}

// The standard of a setting as the engine plays it (the reverb's from the room).
static float StandardOf(Setting setting, int room) {
    const RoomShape shape = RoomShapeOf(StandardSettings(), room);
    switch (setting) {
        case kReverbDecay: return shape.lengthSeconds;
        case kReverbPreDelay: return shape.gapMs;
        case kReverbSize: return shape.sizePercent;
        case kReverbHighCut: return kRooms[room].highCutHz;
        default: return kSettingRanges[setting].standard;
    }
}

static void StandardSettingsAreTheSoundOfBefore() {
    // Every setting sent with its standard value sounds bit for bit like sending none (NaN): the sound of before.
    const Sound song = MadeUpSong(44100);
    for (const auto& [name, targets] : ReferenceCases()) {
        EffectTargets standard = targets;
        for (int s = 0; s < kSettingCount; s++) standard.settings[s] = StandardOf(Setting(s), targets.room);
        Check(Render(standard, song, 44100) == Render(targets, song, 44100), std::string(name) + " with standard settings sounds different");
    }
}

static void EachSettingChangesTheSoundAndStaysInBounds() {
    printf("Level against the dry song after the loudness correction (dB), each setting at its ends, its effect at 100%%\n");
    const Sound song = MadeUpSong(48000);
    for (const auto& [name, setting, on] : SettingCases()) {
        EffectTargets t;
        on(t);
        const Sound standard = Render(t, song, 48000);
        const double standardDb = Db(Rms(standard) / Rms(song));
        printf("  %-22s %6.2f", name, standardDb);
        for (float end : {kSettingRanges[setting].lowest, kSettingRanges[setting].highest}) {
            EffectTargets changed = t;
            changed.settings[setting] = end;
            const Sound out = Render(changed, song, 48000);
            bool isFinite = true;
            for (float sample : out) isFinite &= std::isfinite(sample) && fabsf(sample) < 4;
            const double db = Db(Rms(out) / Rms(song));
            printf("  %g: %6.2f", end, db);
            Check(isFinite, std::string(name) + " at " + std::to_string(end) + " runs away");
            // Not louder than the loudness correction allows: at most 1.5 dB more than with the standard settings.
            Check(db < standardDb + 1.5, std::string(name) + " at " + std::to_string(end) + " is too loud");
            if (end != StandardOf(setting, t.room)) Check(out != standard, std::string(name) + " at " + std::to_string(end) + " changes nothing");
        }
        printf("\n");
    }
}

static void SettingsChangeWithoutClicks() {
    constexpr double kQuietClick = 0.01;
    printf("Largest bend of the wave while a setting is dragged between its ends every 10 ms\n");
    for (const auto& [name, setting, on] : SettingCases()) {
        if (setting == kReverbDecay || setting == kReverbPreDelay || setting == kReverbSize) continue;  // rebuilt, below
        EffectTargets t;
        on(t);
        t.reverb = std::min(t.reverb, 0.5f);
        const Setting dragged = setting;
        std::mt19937 random(4);
        const SettingRange range = kSettingRanges[setting];
        const Played played = PlayWhile(3, [&](int, EffectTargets& now) {
            now.settings[dragged] = range.lowest + (range.highest - range.lowest) * float(random() % 11) / 10;
        }, t);
        // Crackle and hiss are noise: they bend the wave by themselves. A drag clicks only if it bends it more than
        // the noise held at its loudest does.
        double allowed = kQuietClick;
        if (setting == kLofiCrackle || setting == kLofiHiss) {
            allowed += PlayWhile(3, [&](int, EffectTargets& now) { now.settings[dragged] = range.highest; }, t).largestBend;
        }
        printf("  %-22s %.5f (allowed %.5f)\n", name, played.largestBend, allowed);
        Check(played.largestBend < allowed, std::string(name) + " clicks");
    }
}

static void AnotherDecayBuildsTheReverbAnew() {
    // A new decay, pre-delay or size is a new reverb, built by the worker and crossfaded, without a click; the old one
    // is given back. After a seek the long one rings longer.
    EffectTargets on;
    on.reverb = 0.5f;
    on.room = 1;
    const Played played = PlayWhile(5, [](int tick, EffectTargets& t) {
        t.settings[kReverbDecay] = tick / 50 % 2 ? 6.f : 0.5f;
        t.settings[kReverbSize] = tick / 100 % 2 ? 90.f : 30.f;
        t.settings[kReverbPreDelay] = float(tick / 70 % 3) * 40;
    }, on);
    printf("Decay, size and pre-delay changed: largest bend %.5f\n", played.largestBend);
    Check(played.largestBend < 0.01, "a new reverb clicks");

    auto tail = [](float decay) {
        EffectTargets t;
        t.reverb = 1;
        t.settings[kReverbDecay] = decay;
        EffectsEngine engine;
        engine.SetTargets(t);
        engine.Start(48000, true);
        Sound song = MadeUpSong(48000);
        engine.Process(song.data(), int(song.size()) / 2, 2);
        t.reverb = 0;  // the music stops; what is left is the tail
        Sound silence(48000 * 2, 0.f);
        engine.Process(silence.data(), 48000, 2);
        return Rms(silence, 48000, 96000);  // the second half of that second
    };
    Check(tail(6) > 4 * tail(1.2f), "a longer decay does not ring longer");

    const long before = bytesHeld;
    {
        EffectsEngine engine;
        EffectTargets t;
        t.reverb = 1;
        engine.SetTargets(t);
        engine.Start(48000, true);
        Sound sound(48000 * 2, 0.1f);
        for (float decay : {0.5f, 2.f, 4.f, 8.f, 1.f}) {
            t.settings[kReverbDecay] = decay;
            engine.SetTargets(t);
            for (int i = 0; i < 20; i++) {
                engine.Prepare(48000, true, t.RoomInUse(), t.settings);
                engine.Process(sound.data(), 4800, 2);
            }
        }
        t.reverb = 0;
        engine.SetTargets(t);
        bool isSettled = false;
        for (int i = 0; i < 20 && !isSettled; i++) {
            engine.Process(sound.data(), 4800, 2);
            isSettled = engine.Prepare(48000, true, -1, t.settings);
        }
        Check(isSettled, "the old reverbs are not given back");
    }
    Check(bytesHeld == before, "reverbs leak");
}

static void MoreFeedbackGivesMoreEchoesAsLoud() {
    // A 20 ms tone burst at 1 kHz through the delay at 30 %: each echo's peak against the burst's own.
    constexpr int kRate = 48000;
    constexpr float kBeatSeconds = 0.5f;
    const double echoSeconds = kBeatSeconds * kSettingRanges[kDelayTime].standard;
    const int frames = 12 * kRate, burstFrames = kRate / 50;
    Sound burst(size_t(frames) * 2, 0.f);
    for (int i = 0; i < burstFrames; i++) {
        const float window = 0.5f - 0.5f * cosf(6.2831853f * float(i) / float(burstFrames));
        burst[i * 2] = burst[i * 2 + 1] = 0.5f * window * sinf(6.2831853f * 1000 * float(i) / kRate);
    }
    struct Echoes { double firstDb; int aboveMinus40; };
    auto echoesAt = [&](float feedback) {
        EffectTargets t;
        t.delay = 0.3f;
        t.beatSeconds = kBeatSeconds;
        t.settings[kDelayFeedback] = feedback;
        const Sound out = Render(t, burst, kRate);
        auto peak = [&](double from) {
            float highest = 0;
            for (int i = int(from * kRate); i < std::min(frames, int((from + 0.15) * kRate)); i++) highest = std::max(highest, fabsf(out[i * 2]));
            return highest;
        };
        const float dry = peak(0);
        Echoes echoes{Db(peak(echoSeconds - 0.05) / dry), 0};
        for (int k = 1; (k + 0.5) * echoSeconds < 12; k++) echoes.aboveMinus40 += Db(peak(k * echoSeconds - 0.05) / dry) > -40;
        printf("  feedback %2.0f%%: first echo %6.2f dB, %2d echoes above -40 dB\n", feedback, echoes.firstDb, echoes.aboveMinus40);
        return echoes;
    };
    printf("Delay at 30%%, a tone burst:\n");
    const Echoes standard = echoesAt(35), more = echoesAt(75), most = echoesAt(90);
    echoesAt(5);
    Check(fabs(more.firstDb - standard.firstDb) < 1, "more feedback changes the first echo");
    Check(more.aboveMinus40 >= 2 * standard.aboveMinus40, "feedback 75 does not give clearly more echoes than 35");
    Check(most.aboveMinus40 > more.aboveMinus40 && most.aboveMinus40 < 30, "feedback 90 gives no more echoes, or they do not die out");
}

static void TheDecayIsHowLongItRingsAndTheSizeKeepsTheLevel() {
    // A click at 0.1 s; after it only the reverb is heard. RT60 from the fall of the backward-integrated energy between
    // -5 and -35 dB, times 2 (as test/measure_decay.cpp measures the tables).
    constexpr int kRate = 48000;
    const int clickAt = kRate / 10;
    auto ring = [&](int room, float decay, float size) {
        Sound click(size_t(14 * kRate) * 2, 0.f);
        click[size_t(clickAt) * 2] = click[size_t(clickAt) * 2 + 1] = 1;
        EffectTargets t;
        t.reverb = 1;
        t.room = room;
        t.settings[kReverbDecay] = decay;
        t.settings[kReverbSize] = size;
        const Sound out = Render(t, click, kRate);
        std::vector<double> energy;
        for (size_t i = size_t(clickAt) + 1; i < out.size() / 2; i++) energy.push_back(double(out[i * 2]) * out[i * 2]);
        for (size_t i = energy.size() - 1; i-- > 0;) energy[i] += energy[i + 1];
        auto when = [&](double db) {
            for (size_t i = 0; i < energy.size(); i++) if (10 * log10(energy[i] / energy[0]) <= db) return double(i) / kRate;
            return 0.0;
        };
        return 2 * (when(-35) - when(-5));
    };
    printf("Reverb decay as set against how long a click rings (s)\n");
    for (int room = 0; room < kRoomCount; room++)
        for (float size : {kRooms[room].sizePercent, 0.f, 100.f})
            for (float decay : {0.3f, 1.f, 3.f, 8.f}) {
                const double seconds = ring(room, decay, size);
                printf("  room %d, size %3.0f%%: %.1f s rings %.2f s\n", room, size, decay, seconds);
                // The tables were measured with the nearest room's brightness and start phases: another room is a little off.
                Check(fabs(seconds / decay - 1) < 0.15, "a reverb decay of " + std::to_string(decay) + " s rings " + std::to_string(seconds) + " s");
            }
    // The reverb alone under a steady song, at the stage's size against the smallest and largest.
    const Sound song = MadeUpSong(kRate);
    auto reverbDb = [&](float size) {
        EffectTargets t;
        t.reverb = 1;
        t.room = 1;
        t.settings[kReverbSize] = size;
        EffectTargets dry = t;
        dry.reverb = 0;
        const Sound with = Render(t, song, kRate), without = Render(dry, song, kRate);
        Sound wet(with.size());
        for (size_t i = 0; i < wet.size(); i++) wet[i] = with[i] - without[i];
        return Db(Rms(wet) / Rms(song));
    };
    const double standardDb = reverbDb(50), smallestDb = reverbDb(0), largestDb = reverbDb(100);
    printf("Stage reverb level at size 0, 50 and 100%%: %.1f, %.1f, %.1f dB\n", smallestDb, standardDb, largestDb);
    Check(fabs(smallestDb - standardDb) < 1.5 && fabs(largestDb - standardDb) < 1.5, "the size changes the reverb's level");
}

static void TheMostWowAndFlutterDoesNotClick() {
    // A 100 Hz sine through lo-fi at 100 % with wow and flutter at 100 % (no drive): in each 1 ms, the largest bend of
    // the wave against the clean sine's own. The tape's delay reaching zero would read old sound: a click.
    constexpr int kRate = 48000;
    constexpr double kTau = 6.283185307179586, kHz = 100, kLevel = 0.5;
    Sound sine(size_t(20 * kRate) * 2);
    for (size_t i = 0; i < sine.size() / 2; i++) sine[i * 2] = sine[i * 2 + 1] = float(kLevel * sin(kTau * kHz * double(i) / kRate));
    EffectTargets t;
    t.lofi = 1;
    t.settings[kLofiWowFlutter] = 100;
    t.settings[kLofiDrive] = 0;
    const Sound out = Render(t, sine, kRate);
    const double cleanBend = kLevel * pow(kTau * kHz / kRate, 2);
    int clicks = 0;
    for (int c = 0; c < 2; c++)
        for (size_t at = kRate; at + 48 <= out.size() / 2; at += 48) {
            double bend = 0;
            for (size_t i = at; i < at + 48; i++) bend = std::max(bend, fabs(double(out[i * 2 + c]) - 2.0 * out[(i - 1) * 2 + c] + out[(i - 2) * 2 + c]));
            clicks += bend > 20 * cleanBend;
        }
    printf("Lo-fi 100%%, wow and flutter 100%%: %d clicks in 2 x 19 s of a 100 Hz sine\n", clicks);
    Check(clicks == 0, "the most wow and flutter clicks");
}

static void CrackleAndHissAreSoftAndOnlyWhenAsked() {
    const Sound silence(48000 * 2 * 2, 0.f);
    EffectTargets t;
    t.lofi = 1;
    Check(Rms(Render(t, silence, 48000)) == 0, "lo-fi alone makes a noise");
    for (Setting noise : {kLofiCrackle, kLofiHiss}) {
        EffectTargets noisy = t;
        noisy.settings[noise] = 100;
        const Sound out = Render(noisy, silence, 48000);
        float peak = 0;
        for (float sample : out) peak = std::max(peak, fabsf(sample));
        printf("%s at 100%% on silence: %.1f dB RMS, peak %.1f dB of full scale\n", noise == kLofiCrackle ? "Crackle" : "Hiss", Db(Rms(out)), Db(peak));
        Check(Rms(out) > 0, "no noise");
        Check(peak < 0.5f, "the noise is sharp");  // the loudest crackle's peak is about -10 dB of full scale
    }
}

static void NonsenseSettingsAreHarmlessToo() {
    const Sound song = MadeUpSong(48000);
    for (float bad : {NAN, INFINITY, -INFINITY, -1e30f, 1e30f, 0.f}) {
        EffectTargets t = ReferenceCases().back().targets;
        t.settings.fill(bad);
        bool isFine = true;
        for (float sample : Render(t, song, 48000)) isFine &= std::isfinite(sample) && fabsf(sample) < 4;
        Check(isFine, "settings of " + std::to_string(bad) + " break the sound");
    }
}

// Random settings, song changes, seeks and rates on the audio thread while the worker builds and frees, like a user
// dragging every slider during a queue. No call may take long: the audio thread is ExoPlayer's playback thread.
static void NoCallHangsWithRandomChanges() {
    EffectsEngine engine;
    std::mt19937 random(7);
    auto share = [&] { return random() % 3 == 0 ? 0.f : float(random() % 101) / 100; };
    auto any = [&](const SettingRange& range) {
        constexpr float kOdd[] = {NAN, INFINITY, -INFINITY, 0.f, -1.f, 1e-30f, 1e30f};
        if (random() % 8 == 0) return kOdd[random() % 7];
        return range.lowest + (range.highest - range.lowest) * float(random() % 1001) / 1000 * 1.2f;
    };
    constexpr int kRates[] = {44100, 48000, 22050, 96000};
    std::atomic<int> rate{48000};
    std::mutex wishLock;
    EffectTargets wish;
    std::atomic<bool> isDone{false};
    std::thread worker([&] {
        while (!isDone) {
            EffectTargets t;
            { std::lock_guard<std::mutex> lock(wishLock); t = wish; }
            engine.Prepare(rate, t.IsAnyOn(), t.RoomInUse(), t.settings);
            std::this_thread::sleep_for(std::chrono::microseconds(500));
        }
    });
    Sound sound(1024 * 2);
    double slowestMs = 0;
    for (int call = 0; call < 40000; call++) {
        if (random() % 50 == 0) {
            EffectTargets t;
            t.vocals = share(); t.width = share() * 2 - 1; t.lofi = share(); t.chorus = share(); t.flanger = share();
            t.delay = share(); t.reverb = share(); t.room = int(random() % 3);
            t.beatSeconds = random() % 10 == 0 ? any({0, 10, 0}) : 60.f / float(60 + random() % 120) / (0.25f + float(random() % 16) / 4);
            t.level = random() % 10 == 0 ? any({0, 100, 0}) : 0.3f + float(random() % 100) / 100;
            for (int s = 0; s < kSettingCount; s++) if (random() % 2) t.settings[s] = any(kSettingRanges[s]);
            { std::lock_guard<std::mutex> lock(wishLock); wish = t; }
            engine.SetTargets(t);
        }
        if (random() % 400 == 0) {
            if (random() % 4 == 0) rate = kRates[random() % 4];
            engine.Start(rate, random() % 2 == 0);
        }
        const int frames = 1 + int(random() % 1024), channels = 1 + int(random() % 2);
        for (int i = 0; i < frames * channels; i++) sound[size_t(i)] = random() % 5000 == 0 ? NAN : float(int(random() % 2001) - 1000) / 1000;
        const auto start = std::chrono::steady_clock::now();
        engine.Process(sound.data(), frames, channels);
        slowestMs = std::max(slowestMs, std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - start).count());
        if (slowestMs > 200) break;
    }
    isDone = true;
    worker.join();
    printf("random changes: slowest call %.2f ms\n", slowestMs);
    Check(slowestMs < 200, "a call took more than 200 ms with random changes");
}

#include "new_effects_checks.h"
#include "ready_made_checks.h"

// An effect left out of one of the engine's lists would not switch on, not be heard, or keep the sound of the old place.
static void EveryEffectIsInEveryList() {
    const Sound song = MadeUpSong(48000);
    for (const auto& [name, on] : EachEffectAndAll(1)) {
        Check(on.IsAnyOn(), name + " alone does not count as on");
        const Sound played = Render(on, song, 48000);
        // The loudness correction alone would only turn the song up or down.
        double together = 0, songPower = 0;
        for (size_t i = 0; i < song.size(); i++) { together += double(played[i]) * song[i]; songPower += double(song[i]) * song[i]; }
        Sound rest = played;
        for (size_t i = 0; i < song.size(); i++) rest[i] -= float(together / songPower) * song[i];
        Check(Db(Rms(rest) / Rms(song)) > -40, name + " is not heard");

        EffectsEngine engine;
        engine.SetTargets(on);
        engine.Start(48000, true);
        Sound before = PinkNoise(48000, 1, -14, false), after = song, silence(48000 * 2, 0.f);
        engine.Process(before.data(), int(before.size()) / 2, 2);
        engine.Start(48000, true);
        engine.Process(silence.data(), int(silence.size()) / 2, 2);
        Check(Rms(silence) == 0, name + " keeps sound of the old place after a seek");
        engine.Process(before.data(), int(before.size()) / 2, 2);
        engine.Start(48000, true);
        engine.Process(after.data(), int(after.size()) / 2, 2);
        // The slow sweeps of the chorus and the flanger keep their direction, those in the reverb their place.
        const bool isSweepKept = on.chorus > 0 || on.flanger > 0 || on.reverb > 0;
        Check(isSweepKept || after == played, name + " does not start anew after a seek");
    }
    EffectTargets none;
    for (size_t i = 0; i < EveryAmountOf(none).size(); i++) {
        const auto with = [&](float amount) { EffectTargets t; *EveryAmountOf(t)[i].second = amount; return Render(t, song, 48000); };
        const std::string name = EveryAmountOf(none)[i].first;
        Check(with(NAN) == song, name + ": an amount that is no number changes the sound");
        Check(with(5) == with(1), name + ": an amount over 1 is not taken as 1");
    }
}

// `effects_test added` runs only the checks of the four added effects.
int main(int argc, char** argv) {
    if (argc > 1 && std::string(argv[1]) == "added") {
        TheAddedEffectsWork();
        printf(failures == 0 ? "All checks passed\n" : "%d checks failed\n", failures);
        return failures == 0 ? 0 : 1;
    }
    if (argc > 1 && std::string(argv[1]) == "lists") {
        EveryEffectIsInEveryList();
        printf(failures == 0 ? "All checks passed\n" : "%d checks failed\n", failures);
        return failures == 0 ? 0 : 1;
    }
    if (argc > 1 && std::string(argv[1]) == "ready") {
        ReadyMadeSoundsKeepTheLoudness();
        printf(failures == 0 ? "All checks passed\n" : "%d checks failed\n", failures);
        return failures == 0 ? 0 : 1;
    }
    NonsenseSettingsAreHarmless();
    SoundsLikeTheOriginalChain();
    OtherRatesSoundTheSame();
    BufferSizesDoNotMatter();
    OffAndManyChannelsAreUntouched();
    EveryEffectIsInEveryList();
    ChangesDoNotClick();
    SwitchedOffEndsExactlyAsTheOriginal();
    ASeekDropsTheEchoesAndTheNextSongKeepsThem();
    MemoryIsSmallAndGivenBack();
    TwoThreadsWorkTogether();
    StandardSettingsAreTheSoundOfBefore();
    EachSettingChangesTheSoundAndStaysInBounds();
    SettingsChangeWithoutClicks();
    AnotherDecayBuildsTheReverbAnew();
    MoreFeedbackGivesMoreEchoesAsLoud();
    TheMostWowAndFlutterDoesNotClick();
    TheDecayIsHowLongItRingsAndTheSizeKeepsTheLevel();
    CrackleAndHissAreSoftAndOnlyWhenAsked();
    NonsenseSettingsAreHarmlessToo();
    NoCallHangsWithRandomChanges();
    TheAddedEffectsWork();
    ReadyMadeSoundsKeepTheLoudness();
    printf(failures == 0 ? "All checks passed\n" : "%d checks failed\n", failures);
    return failures == 0 ? 0 : 1;
}
