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

    // How much louder (dB) the filter makes music, from its response over the music-like spectrum (MusicBandWeight). A
    // song with more or less bass or highs differs (README.md, Settings). mufflingHz: lo-fi's muffling, which comes
    // before the filter and has already taken some of what the filter takes (0: lo-fi is off).
    static float LouderDb(float amount, float type, float cutoffHz, float q, float rate, float mufflingHz = 0) {
        const float cutoff = std::min(cutoffHz, rate * kHighestShareOfRate);
        const Type t = TypeOf(type);
        float before = 0, after = 0;
        for (int b = 0; b < kMusicBands; b++) {
            const float hz = MusicBandHz(b);
            const float weight = MusicBandWeight(hz) * (mufflingHz > 0 ? Lofi::PowerAt(hz, mufflingHz) : 1.f);
            const std::complex<float> s(0, hz / cutoff), poles = s * s + s / q + 1.f;
            const std::complex<float> filtered = t == kLow ? 1.f / poles : t == kHigh ? s * s / poles : s / q / poles;
            before += weight;
            after += weight * std::norm(1.f + amount * (filtered - 1.f));
        }
        return 10 * log10f(after / before);
    }
};
