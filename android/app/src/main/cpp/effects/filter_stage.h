// Filter: a low-pass, high-pass or band-pass on the whole sound (2-pole state-variable filter, `TwoPole`, 12 dB an
// octave), with a resonance peak at the cutoff. The cutoff glides in octaves and the filter follows it every sample, so a
// sweep has no steps; another type crossfades. The amount mixes the filtered sound in (100 % is the filter alone).
#pragma once
#include <complex>
#include "effect_stages.h"

class Filter : public Stage {
    TwoPole filter_[kChannels];
    Glide octaves_, q_;            // log2 of the cutoff in Hz, and the resonance
    Glide low_, high_, band_;      // the share of each type
    bool IsMoving() const { return octaves_.IsMoving() || q_.IsMoving(); }
    void Follow() { for (auto& f : filter_) f.Set(exp2f(octaves_.now) / rate_, q_.now); }

  public:
    enum Type { kLow, kHigh, kBand };
    static Type TypeOf(float setting) { return Type(std::clamp(int(lroundf(setting)), int(kLow), int(kBand))); }

    explicit Filter(float rate) : Stage(rate, 0.005f), octaves_(rate), q_(rate), low_(rate), high_(rate), band_(rate) {
        Set(kSettingRanges[kFilterType].standard, kSettingRanges[kFilterCutoff].standard, kSettingRanges[kFilterResonance].standard);
        Clear(false);
    }
    void Set(float type, float cutoffHz, float q) {
        const Type t = TypeOf(type);
        low_.target = t == kLow; high_.target = t == kHigh; band_.target = t == kBand;
        octaves_.target = log2f(cutoffHz);
        q_.target = q;
    }
    void Clear(bool) {
        for (Glide* glide : {&octaves_, &q_, &low_, &high_, &band_}) glide->JumpToTarget();
        for (auto& f : filter_) f.Reset();
        Follow();
    }
    void Process(Block x, int count) {
        for (int i = 0; i < count; i++) {
            if (IsMoving()) { octaves_.Next(); q_.Next(); Follow(); }
            const float a = amount.Next(), low = low_.Next(), high = high_.Next(), band = band_.Next() / q_.now;  // band: 0 dB at the cutoff
            for (int c = 0; c < kChannels; c++) {
                TwoPole& f = filter_[c];
                f.Process(x[c][i]);
                x[c][i] += a * (low * f.low + high * f.high + band * f.band - x[c][i]);
            }
        }
    }

    // How much louder (dB) the filter makes music, from its response over a music-like spectrum: equal power in every
    // third of an octave from 31.5 Hz up to 250 Hz (pink noise), falling by 1.5 dB an octave above, as songs do on
    // average, weighed 4 dB up above 2 kHz and down below 60 Hz as the loudness measure (ITU-R BS.1770) does. A song with
    // more or less bass or highs differs (README.md, Settings).
    static float LouderDb(float amount, float type, float cutoffHz, float q, float rate) {
        constexpr int kBands = 28;  // thirds of an octave from 31.5 Hz
        const float cutoff = std::min(cutoffHz, rate * kHighestShareOfRate);
        const Type t = TypeOf(type);
        float before = 0, after = 0;
        for (int b = 0; b < kBands; b++) {
            const float hz = 31.5f * exp2f(float(b) / 3);
            const float weight = (hz > 250 ? sqrtf(250 / hz) : 1.f) * (hz > 2000 ? 2.5f : 1.f) * (hz < 60 ? 0.5f : 1.f);
            const std::complex<float> s(0, hz / cutoff), poles = s * s + s / q + 1.f;
            const std::complex<float> filtered = t == kLow ? 1.f / poles : t == kHigh ? s * s / poles : s / q / poles;
            before += weight;
            after += weight * std::norm(1.f + amount * (filtered - 1.f));
        }
        return 10 * log10f(after / before);
    }
};
