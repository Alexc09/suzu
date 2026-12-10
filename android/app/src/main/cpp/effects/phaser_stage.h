// Phaser: a soft, swirling sweep. 4, 6 or 8 first-order all-pass filters in a row turn the phase of the sound; added to
// the sound, it cancels where the phase is half a turn, so 2, 3 or 4 notches move up and down with a slow sweep (an LFO
// on their frequency, in octaves round 800 Hz). Feedback sends the last stage's sound back to the first: the notches stay
// whole and peaks grow between them. The all-pass filters never make the sound louder, so the loop always dies out below
// 100 % (the most is 90 %); what comes back is also capped. The right side's sweep runs ahead by the spread (100 % = half
// a turn). The amount mixes the phased sound in: 100 % is all of it, whole notches.
#pragma once
#include <complex>
#include "effect_stages.h"

class Phaser : public Stage {
    static constexpr int kMostStages = 8;
    static constexpr float kMiddleHz = 800.f, kMostOctaves = 2.5f;  // depth 100 %: 141 Hz to 4.5 kHz
    static constexpr float kMostBack = 4.f;                         // the most that comes back, of full scale
    float state_[kChannels][kMostStages] = {}, back_[kChannels] = {};
    float phase_ = 0, rateHz_ = 0;
    Glide depth_, feedback_, spread_;
    Glide four_, six_, eight_;  // the share of the sound after 4, 6 and 8 stages; another count crossfades

  public:
    // How much louder (dB) it makes broadband sound (every phase equally often), at an amount and a feedback (0 to 1).
    static float PowerDb(float amount, float feedback) {
        constexpr int kTurns = 64;
        double sum = 0;
        for (int k = 0; k < kTurns; k++) {
            const std::complex<double> turned = std::polar(1.0, TWOPI_F * (k + 0.5) / kTurns);
            sum += std::norm(1.0 + double(amount) * ((1.0 + turned) / (1.0 - double(feedback) * turned) - 1.0));
        }
        return float(10 * log10(sum / kTurns));
    }
    static int StagesOf(float setting) { return std::clamp(int(lroundf(setting / 2)) * 2, 4, kMostStages); }

    explicit Phaser(float rate) : Stage(rate, 0.005f), depth_(rate), feedback_(rate), spread_(rate), four_(rate), six_(rate), eight_(rate) {
        Set(kSettingRanges[kPhaserRate].standard, kSettingRanges[kPhaserDepth].standard, kSettingRanges[kPhaserFeedback].standard,
            kSettingRanges[kPhaserStages].standard, kSettingRanges[kPhaserSpread].standard);
        Clear(false);
    }
    void Set(float rateHz, float depthPercent, float feedbackPercent, float stages, float spreadPercent) {
        rateHz_ = rateHz;
        depth_.target = depthPercent / 100;
        feedback_.target = feedbackPercent / 100;
        spread_.target = spreadPercent / 100 * 0.5f;
        const int n = StagesOf(stages);
        four_.target = n == 4; six_.target = n == 6; eight_.target = n == 8;
    }
    void Clear(bool) {
        memset(state_, 0, sizeof(state_));
        memset(back_, 0, sizeof(back_));
        phase_ = 0;
        for (Glide* glide : {&depth_, &feedback_, &spread_, &four_, &six_, &eight_}) glide->JumpToTarget();
    }
    void Process(Block x, int count) {
        const float turn = rateHz_ / rate_, highestHz = rate_ * kHighestShareOfRate;
        for (int i = 0; i < count; i++) {
            const float a = amount.Next(), depth = depth_.Next(), feedback = feedback_.Next(), spread = spread_.Next();
            const float four = four_.Next(), six = six_.Next(), eight = eight_.Next();
            for (int c = 0; c < kChannels; c++) {
                const float sweep = sinf(TWOPI_F * (phase_ + float(c) * spread));
                const float hz = std::min(kMiddleHz * exp2f(kMostOctaves * depth * sweep), highestHz);
                const float t = tanf(PI_F * hz / rate_), turnBy = (t - 1) / (t + 1);
                const float in = x[c][i] + feedback * back_[c];
                float v = in, taps[kMostStages / 2] = {};
                for (int k = 0; k < kMostStages; k++) {
                    const float y = turnBy * v + state_[c][k];
                    state_[c][k] = v - turnBy * y;
                    v = y;
                    if (k % 2 == 1) taps[k / 2] = v;
                }
                const float copy = four * taps[1] + six * taps[2] + eight * taps[3];
                back_[c] = std::clamp(copy, -kMostBack, kMostBack);
                x[c][i] += a * (in + copy - x[c][i]);
            }
            phase_ += turn;
            if (phase_ >= 1) phase_ -= 1;
        }
    }
};
