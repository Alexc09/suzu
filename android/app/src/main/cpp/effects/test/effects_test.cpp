// Desktop test of the effects engine (README.md says how to run it). Prints what it measured; exits 1 if a check fails.
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <functional>
#include <new>
#include <random>
#include <string>
#include <thread>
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
        engine.Prepare(rate, targets.IsAnyOn(), targets.RoomInUse());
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

int main() {
    NonsenseSettingsAreHarmless();
    SoundsLikeTheOriginalChain();
    OtherRatesSoundTheSame();
    BufferSizesDoNotMatter();
    OffAndManyChannelsAreUntouched();
    ChangesDoNotClick();
    SwitchedOffEndsExactlyAsTheOriginal();
    ASeekDropsTheEchoesAndTheNextSongKeepsThem();
    MemoryIsSmallAndGivenBack();
    TwoThreadsWorkTogether();
    printf(failures == 0 ? "All checks passed\n" : "%d checks failed\n", failures);
    return failures == 0 ? 0 : 1;
}
