// 8D: the sound circles around the head, for headphones. The left and the right channel are two sources. With the amount
// they move from their own sides onto one path that swings from ear to ear (Depth: how far; 100 % reaches each ear), so a
// mono song circles too. Each source is panned at equal power, and the far ear hears it a little later (up to 0.6 ms,
// the time sound takes round a head) and a little duller (the head's shadow), which makes it seem to be outside the head.
// The rate is in Hz; in time with the beat it is rounded to a whole number of bars (4 beats) of the song a circle.
#pragma once
#include "effect_stages.h"

class EightD : public Stage {
    static constexpr float kMostEarGapSeconds = 0.0006f;
    static constexpr float kShadowHz = 1500.f, kMostShadow = 0.6f;  // at the far ear: highs up to 8 dB lower
    static constexpr int kGapSamples = 256;                          // more than 0.6 ms at kHighestRate (231)
    static constexpr float kLowestBeatSeconds = 0.075f;              // 400 BPM at twice the speed
    static constexpr float kHighestBeatSeconds = 6.f;                // 20 BPM at half the speed
    float line_[kChannels][kGapSamples] = {};
    int write_ = 0;
    daisysp::OnePole shadow_[kChannels];
    Glide depth_;
    static constexpr float kBeatsABar = 4;
    float phase_ = 0, rateHz_ = 0, beatSeconds_ = kUsualBeatSeconds;
    bool isSynced_ = false;

    float Late(int source, float samples) const {
        const int whole = int(samples);
        const float part = samples - float(whole);
        const float a = line_[source][(write_ - whole) & (kGapSamples - 1)], b = line_[source][(write_ - whole - 1) & (kGapSamples - 1)];
        return a + part * (b - a);
    }

  public:
    explicit EightD(float rate) : Stage(rate, kMostEarGapSeconds), depth_(rate) {
        static_assert((kGapSamples & (kGapSamples - 1)) == 0, "the gap line wraps by a mask");
        for (auto& filter : shadow_) filter = MakeFilter(kLowPass, kShadowHz, rate);
        depth_.JumpTo(kSettingRanges[kEightDDepth].standard / 100);
        Set(kSettingRanges[kEightDRate].standard, kSettingRanges[kEightDSync].standard, kSettingRanges[kEightDDepth].standard);
        depth_.JumpToTarget();
    }
    void Set(float rateHz, float sync, float depthPercent) {
        rateHz_ = rateHz;
        isSynced_ = sync >= 0.5f;
        depth_.target = depthPercent / 100;
    }
    // A tempo that is no number or not music (20 to 400 BPM, at half to twice the speed) plays as 120 BPM.
    void SetBeat(float seconds) {
        beatSeconds_ = std::isfinite(seconds) && seconds >= kLowestBeatSeconds && seconds <= kHighestBeatSeconds ? seconds : kUsualBeatSeconds;
    }
    // Circles a second, kept inside the Rate knob's range. In sync: the Rate rounded to the nearest whole number of bars
    // a circle (at least one).
    float CirclesPerSecond() const {
        const float bar = kBeatsABar * beatSeconds_;
        const float hz = isSynced_ ? 1 / (bar * std::max(1.f, roundf(1 / (rateHz_ * bar)))) : rateHz_;
        return std::clamp(hz, kSettingRanges[kEightDRate].lowest, kSettingRanges[kEightDRate].highest);
    }
    void Clear(bool) {
        memset(line_, 0, sizeof(line_));
        for (auto& filter : shadow_) filter.Reset();
        depth_.JumpToTarget();
        phase_ = 0;
    }
    void Process(Block x, int count) {
        const float turn = CirclesPerSecond() / rate_, mostGap = kMostEarGapSeconds * rate_;
        for (int i = 0; i < count; i++) {
            const float a = amount.Next(), swing = a * depth_.Next() * sinf(TWOPI_F * phase_);
            phase_ += turn;
            if (phase_ >= 1) phase_ -= 1;
            write_ = (write_ + 1) & (kGapSamples - 1);
            float ears[kChannels] = {0, 0};
            for (int source = 0; source < kChannels; source++) {
                line_[source][write_] = x[source][i];
                // -1 is the left ear, 1 the right.
                const float own = source == 0 ? -1.f : 1.f, place = (1 - a) * own + swing;
                const float angle = 0.25f * PI_F * (1 + place), side = fabsf(place);
                const float late = Late(source, side * mostGap);
                const float far = late + kMostShadow * side * (shadow_[source].Process(late) - late);
                const float nearGain = place < 0 ? cosf(angle) : sinf(angle), farGain = place < 0 ? sinf(angle) : cosf(angle);
                const int nearEar = place < 0 ? 0 : 1;
                ears[nearEar] += nearGain * x[source][i];
                ears[1 - nearEar] += farGain * far;
            }
            x[0][i] = ears[0];
            x[1][i] = ears[1];
        }
    }
};
