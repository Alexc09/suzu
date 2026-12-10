// The user's own settings for each effect ("More controls"), in the units the screens show, and what they mean to the
// engine. A setting that is not a number (NaN) is the standard one; standard settings give the sound bit for bit as it
// was before the settings existed. Measured mappings are in README.md, "Settings".
#pragma once
#include <algorithm>
#include <array>
#include <cmath>

// The order is shared with NativeEffects.kt (EngineSetting): add new ones at the end.
enum Setting {
    kReverbDecay,       // s: how long a click rings (falls by 60 dB)
    kReverbPreDelay,    // ms before the reverb starts
    kReverbHighCut,     // Hz where its highs fall away (damping)
    kReverbSize,        // %: 20 small room, 50 stage, 85 hall
    kDelayTime,         // echo time in beats of the song (sync)
    kDelayFeedback,     // %: how much of each echo comes back
    kDelayPingPong,     // 0 or 1: the echoes jump from ear to ear
    kDelayTone,         // %: 0 dark, 100 bright
    kChorusRate,        // Hz, the middle of its four sweeps
    kChorusDepth,       // %
    kFlangerRate,       // Hz of its sweep
    kFlangerDepth,      // %
    kFlangerFeedback,   // %: the metallic ring
    kLofiCutoff,        // %, 50 standard: how much of the muffling (low-pass), wow and flutter, and drive How much brings
    kLofiWowFlutter,    // %
    kLofiDrive,         // %
    kLofiCrackle,       // %, 0 standard
    kLofiHiss,          // %, 0 standard
    kVocalsBand,        // 0 narrow, 1 normal, 2 wide
    kVocalsCut,         // dB at 100 %
    kWidthMonoBass,     // Hz below which the bass stays in the middle (crossover); under kMonoBassFromHz: off
    kSettingCount
};
using Settings = std::array<float, kSettingCount>;

inline Settings StandardSettings() {
    Settings settings;
    settings.fill(NAN);
    return settings;
}

// What the engine takes; anything else goes to the nearest end. The reverb's standards depend on the room (kRooms).
struct SettingRange { float lowest, highest, standard; };
constexpr SettingRange kSettingRanges[kSettingCount] = {
    {0.2f, 8.f, NAN}, {0.f, 120.f, NAN}, {2000.f, 16000.f, NAN}, {0.f, 100.f, NAN},  // reverb
    {0.125f, 2.f, 0.75f}, {4.f, 90.f, 35.f}, {0.f, 1.f, 0.f}, {0.f, 100.f, 50.f},    // delay
    {0.1f, 2.f, 0.4f}, {0.f, 100.f, 50.f},                                            // chorus
    {0.05f, 0.5f, 0.14f}, {0.f, 100.f, 50.f}, {0.f, 80.f, 35.f},                      // flanger
    {0.f, 100.f, 50.f}, {0.f, 100.f, 50.f}, {0.f, 100.f, 50.f}, {0.f, 100.f, 0.f}, {0.f, 100.f, 0.f},  // lo-fi
    {0.f, 2.f, 1.f}, {3.f, 24.f, 18.f},                                               // vocals
    {0.f, 400.f, 150.f},                                                              // width
};
constexpr float kMonoBassFromHz = 10.f;

// What makes the rooms differ. CloudSeed's decay setting (lineDecaySeconds) counts only its delay lines; the diffusers
// inside the loop make the real reverb longer, so lengthSeconds is what was measured: how long a click rings before the
// brightness filter (RT60 from the fall between -5 and -35 dB), rounded to the slider's steps. Line and diffuser times below
// CloudSeed's shortest (20 and 10 ms) play as those.
struct RoomSound {
    double lineDecaySeconds, lineMs, diffuseMs, diffuseFeedback, preDelayMs;
    float highCutHz, level, lengthSeconds, sizePercent;
};
constexpr RoomSound kRooms[] = {
    {0.07, 14, 8, 0.5, 0, 14000.f, 4.4f, 0.3f, 20.f},
    {0.42, 45, 20, 0.62, 18, 7000.f, 4.1f, 1.2f, 50.f},
    {1.2, 95, 38, 0.68, 45, 3800.f, 3.9f, 3.1f, 85.f}};
constexpr int kRoomCount = 3;

// Room size: the three rooms' delay lines, diffusers and decay, with a smaller and a bigger end. Between two points
// on straight lines, so a room's own size gives exactly its own numbers. 
struct RoomShapePoint { double sizePercent, lineMs, diffuseMs, diffuseFeedback, lineDecaySeconds; float lengthSeconds; };
constexpr RoomShapePoint kSizePoints[] = {
    {0, 14, 8, 0.35, 0.07, 0.2f},
    {kRooms[0].sizePercent, kRooms[0].lineMs, kRooms[0].diffuseMs, kRooms[0].diffuseFeedback, kRooms[0].lineDecaySeconds, kRooms[0].lengthSeconds},
    {kRooms[1].sizePercent, kRooms[1].lineMs, kRooms[1].diffuseMs, kRooms[1].diffuseFeedback, kRooms[1].lineDecaySeconds, kRooms[1].lengthSeconds},
    {kRooms[2].sizePercent, kRooms[2].lineMs, kRooms[2].diffuseMs, kRooms[2].diffuseFeedback, kRooms[2].lineDecaySeconds, kRooms[2].lengthSeconds},
    {100, 130, 48, 0.72, 1.2, 3.1f}};

// The shape of a room at `size` %. At a point it is exactly that point.
inline RoomShapePoint RoomShapeAt(double size) {
    constexpr int last = int(std::size(kSizePoints)) - 1;
    int left = 0;
    while (left < last - 1 && size > kSizePoints[left + 1].sizePercent) left++;
    const RoomShapePoint &a = kSizePoints[left], &b = kSizePoints[left + 1];
    const double t = std::clamp((size - a.sizePercent) / (b.sizePercent - a.sizePercent), 0.0, 1.0);
    auto mix = [&](double x, double y) { return x * (1 - t) + y * t; };
    return {size, mix(a.lineMs, b.lineMs), mix(a.diffuseMs, b.diffuseMs), mix(a.diffuseFeedback, b.diffuseFeedback),
            mix(a.lineDecaySeconds, b.lineDecaySeconds), float(mix(a.lengthSeconds, b.lengthSeconds))};
}

// What the reverb is built from; another one means building it anew.
struct RoomShape {
    int room = 1;
    float lengthSeconds = 1.2f, gapMs = 18, sizePercent = 50;  // decay, pre-delay, size
    // Two shapes that sound the same have the same key: steps of 10 ms in length, 0.1 ms in gap, 0.1 % in size.
    uint64_t Key() const {
        auto step = [](float value, float size, uint64_t bits) { return std::min(uint64_t(lroundf(value / size)), (uint64_t(1) << bits) - 1); };
        return uint64_t(room) | step(lengthSeconds, 0.01f, 12) << 2 | step(gapMs, 0.1f, 11) << 14 | step(sizePercent, 0.1f, 10) << 25;
    }
};

// A setting as the engine plays it: NaN is `standard`, the rest is kept inside its range.
inline float SettingOr(const Settings& settings, Setting which, float standard) {
    const float value = settings[which];
    return std::isnan(value) ? standard : std::clamp(value, kSettingRanges[which].lowest, kSettingRanges[which].highest);
}
inline float SettingOf(const Settings& settings, Setting which) { return SettingOr(settings, which, kSettingRanges[which].standard); }

inline RoomShape RoomShapeOf(const Settings& settings, int room) {
    const RoomSound& sound = kRooms[room];
    return {room, SettingOr(settings, kReverbDecay, sound.lengthSeconds), SettingOr(settings, kReverbPreDelay, float(sound.preDelayMs)),
            SettingOr(settings, kReverbSize, sound.sizePercent)};
}
