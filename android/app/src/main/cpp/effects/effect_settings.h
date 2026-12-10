// The user's own settings for each effect ("More controls"), in the units the screens show, and what they mean to the
// engine. A setting that is not a number (NaN) is the standard one; standard settings give the sound bit for bit as it
// was before the settings existed. Measured mappings are in README.md, "Settings".
#pragma once
#include <algorithm>
#include <array>
#include <cmath>
#include <utility>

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
    kCompressorThreshold,  // dB of full scale where it starts turning down
    kCompressorRatio,      // n:1, how much: 4 = 4 dB over the threshold come out as 1
    kCompressorAttack,     // ms to turn down
    kCompressorRelease,    // ms to come back
    kCompressorDetector,   // 0 peak, 1 RMS
    kEightDRate,        // circles a second; in time with the beat, rounded to whole bars
    kEightDSync,        // 0 or 1: in time with the song's beat
    kEightDBeats,       // not used: the screens do not show it (a circle in sync is the Rate rounded to whole bars)
    kEightDDepth,       // %: how far it swings; 100 reaches each ear
    kFilterType,        // 0 low-pass, 1 high-pass, 2 band-pass
    kFilterCutoff,      // Hz
    kFilterResonance,   // Q: the peak at the cutoff (band-pass: how narrow)
    kPhaserRate,        // Hz of its sweep
    kPhaserDepth,       // %: how far the notches sweep
    kPhaserFeedback,    // %
    kPhaserStages,      // 4, 6 or 8 all-pass filters
    kPhaserSpread,      // %: the right side's sweep ahead of the left, 100 = half a turn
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
    {0.05f, 0.5f, 0.14f}, {0.f, 100.f, 50.f}, {0.f, 95.f, 35.f},                      // flanger
    {0.f, 100.f, 50.f}, {0.f, 100.f, 50.f}, {0.f, 100.f, 50.f}, {0.f, 100.f, 0.f}, {0.f, 100.f, 0.f},  // lo-fi
    {0.f, 2.f, 1.f}, {3.f, 24.f, 18.f},                                               // vocals
    {0.f, 400.f, 150.f},                                                              // width
    {-60.f, 0.f, -24.f}, {1.f, 20.f, 4.f}, {0.1f, 100.f, 10.f}, {10.f, 1000.f, 150.f}, {0.f, 1.f, 1.f},  // compressor
    {0.02f, 2.f, 0.15f}, {0.f, 1.f, 0.f}, {1.f, 64.f, 16.f}, {0.f, 100.f, 100.f},    // 8D
    {0.f, 2.f, 0.f}, {20.f, 20000.f, 1000.f}, {0.01f, 10.f, 0.7f},                    // filter
    {0.05f, 4.f, 0.3f}, {0.f, 100.f, 60.f}, {0.f, 90.f, 30.f}, {4.f, 8.f, 6.f}, {0.f, 100.f, 50.f},  // phaser
};
constexpr float kMonoBassFromHz = 10.f;

// What makes the rooms differ. lengthSeconds is how long a click rings (RT60 from the fall between -5 and -35 dB, after
// the room's own high cut), rounded to the slider's steps: its standard decay. Line and diffuser times below CloudSeed's
// shortest (20 and 10 ms) play as those.
struct RoomSound {
    double lineDecaySeconds, lineMs, diffuseMs, diffuseFeedback, preDelayMs;
    float highCutHz, level, lengthSeconds, sizePercent;
};
constexpr RoomSound kRooms[] = {
    {0.07, 14, 8, 0.5, 0, 14000.f, 4.4f, 0.2f, 20.f},
    {0.42, 45, 20, 0.62, 18, 7000.f, 4.1f, 1.2f, 50.f},
    {1.2, 95, 38, 0.68, 45, 3800.f, 3.9f, 3.1f, 85.f}};
constexpr int kRoomCount = 3;

// CloudSeed's decay setting (lineDecaySeconds) counts only its delay lines; the diffusers inside the loop make the real
// reverb longer, and by themselves ring a while even at its shortest line decay. So each size point has what was
// measured (test/measure_decay.cpp): how long it rings at these line decays, each room's own among them, and, below that,
// with only these shares of its diffusers' feedback at the shortest line decay.
constexpr int kDecaySteps = 16, kDiffuseSteps = 6;
constexpr double kLineDecays[kDecaySteps] = {0.05, 0.07, 0.1, 0.15, 0.2, 0.3, 0.42, 0.6, 0.8, 1.2, 1.7, 2.4, 3.4, 4.8, 6.8, 9.6};
constexpr double kDiffuseShares[kDiffuseSteps] = {1, 0.8, 0.6, 0.4, 0.2, 0.05};

// Room size: the three rooms' delay lines and diffusers, with a smaller and a bigger end. Between two points on straight
// lines, so a room's own size gives exactly its own numbers.
struct RoomShapePoint {
    double sizePercent, lineMs, diffuseMs, diffuseFeedback;
    float ringSeconds[kDecaySteps];      // at kLineDecays
    float shortestSeconds[kDiffuseSteps];  // at the shortest line decay and kDiffuseShares of the feedback
};
constexpr RoomShapePoint kSizePoints[] = {
    {0, 14, 8, 0.35,
     {0.111f, 0.159f, 0.236f, 0.357f, 0.481f, 0.721f, 0.983f, 1.406f, 1.84f, 2.75f, 3.897f, 5.414f, 7.517f, 10.358f, 14.195f, 19.733f},
     {0.111f, 0.105f, 0.101f, 0.097f, 0.096f, 0.096f}},
    {kRooms[0].sizePercent, kRooms[0].lineMs, kRooms[0].diffuseMs, kRooms[0].diffuseFeedback,
     {0.132f, 0.2f, 0.261f, 0.391f, 0.524f, 0.793f, 1.075f, 1.508f, 1.956f, 2.877f, 4.023f, 5.62f, 7.798f, 10.677f, 14.787f, 20.345f},
     {0.132f, 0.117f, 0.106f, 0.101f, 0.096f, 0.096f}},
    {kRooms[1].sizePercent, kRooms[1].lineMs, kRooms[1].diffuseMs, kRooms[1].diffuseFeedback,
     {0.231f, 0.246f, 0.322f, 0.437f, 0.567f, 0.839f, 1.2f, 1.61f, 2.091f, 3.122f, 4.312f, 5.934f, 8.055f, 11.047f, 15.152f, 20.727f},
     {0.231f, 0.158f, 0.116f, 0.086f, 0.06f, 0.041f}},
    {kRooms[2].sizePercent, kRooms[2].lineMs, kRooms[2].diffuseMs, kRooms[2].diffuseFeedback,
     {0.517f, 0.517f, 0.519f, 0.555f, 0.636f, 0.878f, 1.172f, 1.64f, 2.129f, 3.1f, 4.224f, 5.832f, 8.105f, 11.472f, 15.708f, 20.875f},
     {0.517f, 0.324f, 0.214f, 0.146f, 0.091f, 0.068f}},
    {100, 130, 48, 0.72,
     {0.754f, 0.754f, 0.755f, 0.76f, 0.784f, 0.959f, 1.243f, 1.671f, 2.157f, 3.139f, 4.295f, 5.831f, 8.124f, 11.381f, 15.563f, 20.683f},
     {0.754f, 0.462f, 0.298f, 0.194f, 0.126f, 0.084f}}};
constexpr int kOwnDecayStep[kRoomCount] = {1, 6, 9};  // each room's own line decay in kLineDecays
static_assert(kLineDecays[kOwnDecayStep[0]] == kRooms[0].lineDecaySeconds && kLineDecays[kOwnDecayStep[1]] == kRooms[1].lineDecaySeconds &&
              kLineDecays[kOwnDecayStep[2]] == kRooms[2].lineDecaySeconds, "a room's own line decay is not measured");
static_assert(kSizePoints[1].ringSeconds[kOwnDecayStep[0]] == kRooms[0].lengthSeconds && kSizePoints[2].ringSeconds[kOwnDecayStep[1]] == kRooms[1].lengthSeconds &&
              kSizePoints[3].ringSeconds[kOwnDecayStep[2]] == kRooms[2].lengthSeconds, "a room's standard decay is not what its point rings");

// At the same decay a smaller room is louder (more echoes a second), from a decay of about 1.2 s on; a short one is the
// diffusers' ring, which hardly depends on the size. dB at each size point against 50 %, measured on pink noise with the
// stage at 1.2 and 2 s and the hall at 3.1 s (they agree within 0.6 dB). The reverb's level takes it back, so the size
// changes the space and not the level.
constexpr float kSizeLouderDb[] = {2.5f, 2.35f, 0.f, -1.65f, -2.f};
constexpr float kSizeLouderFromSeconds = 0.3f, kSizeLouderFullSeconds = 1.2f;
inline float SizeLouderDb(double size, float seconds) {
    constexpr int last = int(std::size(kSizePoints)) - 1;
    int left = 0;
    while (left < last - 1 && size > kSizePoints[left + 1].sizePercent) left++;
    const double t = std::clamp((size - kSizePoints[left].sizePercent) / (kSizePoints[left + 1].sizePercent - kSizePoints[left].sizePercent), 0.0, 1.0);
    const float share = std::clamp((seconds - kSizeLouderFromSeconds) / (kSizeLouderFullSeconds - kSizeLouderFromSeconds), 0.f, 1.f);
    return share * float(kSizeLouderDb[left] * (1 - t) + kSizeLouderDb[left + 1] * t);
}

// What one CloudSeed reverb is built with.
struct RoomBuild { double lineDecaySeconds, lineMs, diffuseMs, diffuseFeedback; };

// The line decay and diffuser feedback that make a point ring `seconds`, or as near as it can. On straight lines between
// the measured ones in logarithms; a measured length gives exactly its line decay.
inline std::pair<double, double> DecayAt(const RoomShapePoint& point, double seconds) {
    const float* ring = point.ringSeconds;
    if (seconds >= ring[0]) {
        int i = 0;
        while (i < kDecaySteps - 2 && seconds >= ring[i + 1]) i++;
        const double t = log(seconds / ring[i]) / log(double(ring[i + 1]) / ring[i]);
        return {kLineDecays[i] * pow(kLineDecays[i + 1] / kLineDecays[i], t), point.diffuseFeedback};
    }
    const float* shortest = point.shortestSeconds;
    int j = 0;
    while (j < kDiffuseSteps - 2 && seconds < shortest[j + 1]) j++;
    const double span = log(double(shortest[j + 1]) / shortest[j]);  // 0 where the diffusers are not what rings
    const double t = span < 0 ? std::min(1.0, log(seconds / shortest[j]) / span) : 1;
    return {kLineDecays[0], point.diffuseFeedback * kDiffuseShares[j] * pow(kDiffuseShares[j + 1] / kDiffuseShares[j], t)};
}

// The reverb at `size` % that rings `seconds`. At a point it is exactly that point.
inline RoomBuild RoomBuildAt(double size, double seconds) {
    constexpr int last = int(std::size(kSizePoints)) - 1;
    int left = 0;
    while (left < last - 1 && size > kSizePoints[left + 1].sizePercent) left++;
    const RoomShapePoint &a = kSizePoints[left], &b = kSizePoints[left + 1];
    const double t = std::clamp((size - a.sizePercent) / (b.sizePercent - a.sizePercent), 0.0, 1.0);
    auto mix = [&](double x, double y) { return x * (1 - t) + y * t; };
    const auto [lineA, feedbackA] = DecayAt(a, seconds);
    const auto [lineB, feedbackB] = DecayAt(b, seconds);
    return {mix(lineA, lineB), mix(a.lineMs, b.lineMs), mix(a.diffuseMs, b.diffuseMs), mix(feedbackA, feedbackB)};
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
