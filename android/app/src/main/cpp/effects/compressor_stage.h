// Compressor: evens the volume inside a song, loud parts down and, with its make-up gain, quiet parts up. Feed-forward,
// stereo-linked (both sides get the same gain, so the picture does not lean), with a peak or RMS detector, a soft knee,
// and attack and release on the gain reduction in dB (Giannoulis, Massberg and Reiss, "Digital Dynamic Range Compressor
// Design", 2012). The tile's amount mixes the compressed sound with the original (parallel compression): at 100 % only
// the compressed sound is heard; the make-up gain is on the compressed part alone.
#pragma once
#include "effect_stages.h"

class Compressor : public Stage {
    static constexpr float kKneeDb = 6.f;            // the soft knee's width around the threshold
    static constexpr float kRmsSeconds = 0.01f;      // what the RMS detector averages over
    // The first moment starts as if a sound at this level (RMS, dBFS) had been playing.
    static constexpr float kTypicalLevelDb = -15.f;
    // The make-up gain gives the compressed part the power the sound had over about this long (EBU's short-term
    // loudness), so the loudness stays whatever the song's level, its spectrum and the settings; inside it, loud
    // moments still go down and quiet ones up.
    static constexpr float kMakeUpSeconds = 3.f;
    static constexpr float kSilentPower = 1e-12f;    // -120 dBFS: no number is taken of 0
    static constexpr float kWarmUpSeconds = 0.1f;    // the detector fills before the gain is heard
    Glide thresholdDb_, ratio_, rmsShare_;  // the detector crossfades between peak (0) and RMS (1)
    float attack_ = 0, release_ = 0, rmsFollow_, makeUpFollow_;
    float meanSquare_ = 0, reductionDb_ = 0, powerIn_ = 0, powerOut_ = 0;  // powerIn_, powerOut_: before and after the reduction
    static float Follower(float seconds, float rate) { return expf(-1 / (seconds * rate)); }

  public:
    // Gain reduction in dB (0 or more) that the knobs give a sound at levelDb.
    static float ReductionDb(float levelDb, float thresholdDb, float ratio) {
        const float over = levelDb - thresholdDb, slope = 1 - 1 / ratio;
        if (2 * over <= -kKneeDb) return 0;
        if (2 * over >= kKneeDb) return slope * over;
        const float into = over + kKneeDb / 2;
        return slope * into * into / (2 * kKneeDb);
    }

    explicit Compressor(float rate)
        : Stage(rate, kWarmUpSeconds), thresholdDb_(rate), ratio_(rate), rmsShare_(rate), rmsFollow_(1 - Follower(kRmsSeconds, rate)),
          makeUpFollow_(1 - Follower(kMakeUpSeconds, rate)) {
        Set(kSettingRanges[kCompressorThreshold].standard, kSettingRanges[kCompressorRatio].standard, kSettingRanges[kCompressorAttack].standard,
            kSettingRanges[kCompressorRelease].standard, kSettingRanges[kCompressorDetector].standard);
        Clear(false);
    }
    void Set(float thresholdDb, float ratio, float attackMs, float releaseMs, float detector) {
        thresholdDb_.target = thresholdDb;
        ratio_.target = ratio;
        rmsShare_.target = detector >= 0.5f ? 1.f : 0.f;
        attack_ = Follower(attackMs / 1000, rate_);
        release_ = Follower(releaseMs / 1000, rate_);
    }
    // Starts as if a sound at the typical level had been playing, so the first moment is neither louder nor quieter.
    void Clear(bool) {
        thresholdDb_.JumpToTarget(); ratio_.JumpToTarget(); rmsShare_.JumpToTarget();
        meanSquare_ = powf(10, kTypicalLevelDb / 10);
        reductionDb_ = ReductionDb(kTypicalLevelDb, thresholdDb_.now, ratio_.now);
        powerIn_ = powerOut_ = 0;  // both weigh the same moments, so their ratio is right from the first sample
    }
    void Process(Block x, int count) {
        for (int i = 0; i < count; i++) {
            const float a = amount.Next(), thresholdDb = thresholdDb_.Next(), ratio = ratio_.Next(), rms = rmsShare_.Next();
            const float left = x[0][i], right = x[1][i];
            meanSquare_ += rmsFollow_ * ((left * left + right * right) * 0.5f - meanSquare_);
            const float peak = std::max(fabsf(left), fabsf(right));
            const float power = peak * peak + rms * (meanSquare_ - peak * peak);
            const float wanted = ReductionDb(10 * log10f(std::max(power, kSilentPower)), thresholdDb, ratio);
            const float follow = wanted > reductionDb_ ? attack_ : release_;
            reductionDb_ = wanted + follow * (reductionDb_ - wanted);
            const float reduced = powf(10, -reductionDb_ / 20), both = (left * left + right * right) * 0.5f;
            powerIn_ += makeUpFollow_ * (both - powerIn_);
            powerOut_ += makeUpFollow_ * (both * reduced * reduced - powerOut_);
            const float makeUp = sqrtf((powerIn_ + kSilentPower) / (powerOut_ + kSilentPower));
            const float gain = 1 + a * (reduced * makeUp - 1);
            x[0][i] = left * gain;
            x[1][i] = right * gain;
        }
    }
    float ReductionNowDb() const { return reductionDb_; }  // for the tests
};
