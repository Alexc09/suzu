// The effects one by one: vocals, width, lo-fi, chorus, flanger, delay, and the reverb in three rooms. Built on DaisySP
// and CloudSeedCore (README.md). Every time is in seconds and every pitch in Hz, so each effect is tuned for the song's
// own sample rate. Objects are built and destroyed only where allocating is fine; Clear and Process never allocate.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstring>
#include <vector>
#include "Effects/chorus.h"
#include "Effects/flanger.h"
#include "Filters/onepole.h"
#include "Utility/delayline.h"
#include "DSP/ReverbController.h"
#include "Programs.h"
#include "effect_settings.h"

constexpr int kChannels = 2;
constexpr int kMaxBlock = BUFFER_SIZE;
constexpr int kLowestRate = 8000, kHighestRate = 384000;
constexpr float kHighestShareOfRate = 0.45f;  // a filter above half the sample rate would be unstable

constexpr float kUsualBeatSeconds = 0.5f;  // when the tempo is not known

using Block = float (*)[kMaxBlock];  // [channel][sample], changed in place

// A value that glides to its target in a few milliseconds: switching is instant to the ear but does not click.
class Glide {
    float step_ = 1;
    int waitSamples_ = 0;
  public:
    float now = 0, target = 0;
    explicit Glide(float rate) : step_(1.f / (0.008f * rate)) {}
    float Next() {
        constexpr float kClose = 1e-5f;
        if (waitSamples_ > 0) { waitSamples_--; return now; }
        const float gap = target - now, next = now + gap * step_;
        // Near the target a step can be too small to change the number: then it has arrived too.
        return now = fabsf(gap) < kClose || next == now ? target : next;
    }
    void Wait(int samples) { waitSamples_ = samples; }
    void JumpTo(float value) { now = target = value; waitSamples_ = 0; }
    void JumpToTarget() { JumpTo(target); }
    bool IsAt(float value) const { return now == value && target == value; }
    bool IsMoving() const { return now != target; }
};

inline daisysp::OnePole MakeFilter(daisysp::OnePole::FilterMode mode, float hz, float rate) {
    daisysp::OnePole filter;
    filter.Init();
    filter.SetFilterMode(mode);
    filter.SetFrequency(hz / rate);
    return filter;
}
constexpr auto kLowPass = daisysp::OnePole::FILTER_MODE_LOW_PASS;
constexpr auto kHighPass = daisysp::OnePole::FILTER_MODE_HIGH_PASS;

// A music-like spectrum, for working out from a response how much louder an effect makes music: equal power in every
// third of an octave from 31.5 Hz up to 250 Hz (pink noise), falling by 1.5 dB an octave above, as songs do on average,
// weighed 4 dB up above 2 kHz and down below 60 Hz as the loudness measure (ITU-R BS.1770) does.
constexpr int kMusicBands = 28;
inline float MusicBandHz(int band) { return 31.5f * exp2f(float(band) / 3); }
inline float MusicBandWeight(float hz) { return (hz > 250 ? sqrtf(250 / hz) : 1.f) * (hz > 2000 ? 2.5f : 1.f) * (hz < 60 ? 0.5f : 1.f); }

// A 2-pole filter (12 dB an octave; Zavalishin's state-variable filter, trapezoidal), whose frequency may change every
// sample. Its low-, band- and high-pass are taken from one Process(); q 0.7071 is a Butterworth.
class TwoPole {
    float k_ = 1.41421356f, a1_ = 0, a2_ = 0, a3_ = 0, s1_ = 0, s2_ = 0;
  public:
    float low = 0, band = 0, high = 0;
    // share: Hz / sample rate.
    void Set(float share, float q = 0.70710678f) {
        const float g = tanf(PI_F * std::min(share, kHighestShareOfRate));
        k_ = 1 / q;
        a1_ = 1 / (1 + g * (g + k_)); a2_ = g * a1_; a3_ = g * a2_;
    }
    void Reset() { s1_ = s2_ = 0; }
    void Process(float in) {
        const float v3 = in - s2_, v1 = a1_ * s1_ + a2_ * v3, v2 = s2_ + a2_ * s1_ + a3_ * v3;
        s1_ = 2 * v1 - s1_; s2_ = 2 * v2 - s2_;
        low = v2; band = v1; high = in - k_ * v1 - v2;
    }
    float AllPass() const { return low + high - k_ * band; }  // all frequencies at the same level, only their phase turns
};

// What every effect has: how much of it is in the sound, and a clean start in the middle of the music. An effect that
// is off does not run. Switched on, it first runs unheard for as long as its memory is still empty (its own delay or
// filters), then fades in; without that, the first sample of music leaving its delay would click.
class Stage {
    bool isRunning_ = false;
    int warmUpSamples_;
  protected:
    float rate_;
    Stage(float rate, float warmUpSeconds) : warmUpSamples_(int(warmUpSeconds * rate)), rate_(rate), amount(rate) {}
  public:
    Glide amount;
    bool IsOff() const { return amount.IsAt(0); }

    // Runs `stage` if it is on. Self is the concrete effect, with Clear(isMidMusic) and Process.
    template <typename Self, typename... Sound>
    static void Run(Self& stage, int count, Sound... sound) {
        if (stage.IsOff()) { stage.isRunning_ = false; return; }
        if (!stage.isRunning_) {
            stage.isRunning_ = true;
            stage.Clear(true);
            stage.amount.Wait(stage.warmUpSamples_);
        }
        stage.Process(sound..., count);
    }
    // A fresh start (a seek, the first song): no old sound, and the amount is there from the first sample.
    template <typename Self>
    static void Restart(Self& stage) {
        stage.amount.JumpToTarget();
        stage.isRunning_ = !stage.IsOff();
        if (stage.isRunning_) stage.Clear(false);
    }
};

// Settings that change while music plays glide like the amounts; filters follow them every kFollowSamples samples.
constexpr int kFollowSamples = 32;

// Turns down what is the same left and right, but only in a band between the bass and the top of the voice.
class Vocals : public Stage {
    static constexpr float kBandHz[3][2] = {{500.f, 6000.f}, {300.f, 14000.f}, {150.f, 18000.f}};  // narrow, normal, wide
    Cloudseed::Biquad cut_, restore_;
    Glide cutDb_, fromHz_, toHz_;
    int sinceFollow_ = 0;
    void Follow() {
        cut_.SetGainDb(-cutDb_.now); cut_.Frequency = fromHz_.now; cut_.Update();
        restore_.SetGainDb(cutDb_.now); restore_.Frequency = std::min(toHz_.now, rate_ * kHighestShareOfRate); restore_.Update();
    }
  public:
    explicit Vocals(float rate)
        : Stage(rate, 0.02f), cut_(Cloudseed::Biquad::FilterType::HighShelf, rate), restore_(Cloudseed::Biquad::FilterType::HighShelf, rate),
          cutDb_(rate), fromHz_(rate), toHz_(rate) {
        Set(kSettingRanges[kVocalsBand].standard, kSettingRanges[kVocalsCut].standard);
        cutDb_.JumpToTarget(); fromHz_.JumpToTarget(); toHz_.JumpToTarget();
        Follow();
    }
    void Set(float band, float cutDb) {
        const int b = std::clamp(int(lroundf(band)), 0, 2);
        fromHz_.target = kBandHz[b][0];
        toHz_.target = kBandHz[b][1];
        cutDb_.target = cutDb;
    }
    // 100 % = the whole cut quieter, 50 % = half as many dB.
    float AmountFor(float share) const {
        const float cutDb = cutDb_.target;
        return (1 - powf(10, -cutDb * share / 20)) / (1 - powf(10, -cutDb / 20));
    }
    bool IsMoving() const { return cutDb_.IsMoving() || fromHz_.IsMoving() || toHz_.IsMoving(); }
    void Clear(bool) {
        if (IsMoving()) { cutDb_.JumpToTarget(); fromHz_.JumpToTarget(); toHz_.JumpToTarget(); Follow(); }
        cut_.ClearBuffers(); restore_.ClearBuffers();
    }
    void Process(Block x, int count) {
        for (int i = 0; i < count; i++) {
            if (IsMoving()) {
                cutDb_.Next(); fromHz_.Next(); toHz_.Next();
                if (++sinceFollow_ >= kFollowSamples || !IsMoving()) { sinceFollow_ = 0; Follow(); }
            }
            const float middle = (x[0][i] + x[1][i]) * 0.5f;
            const float change = amount.Next() * (restore_.Process(cut_.Process(middle)) - middle);
            x[0][i] += change;
            x[1][i] += change;
        }
    }
};

// Scales the difference between left and right. amount: -1 = mono, 0 = original, 1 = double.
// Wider, with mono bass on, a Linkwitz-Riley crossover (24 dB an octave, two Butterworths in a row) splits the sides:
// the bass stays as it was and only the rest widens. The two parts add up to an all-pass, so the middle goes through
// the same all-pass and the sound keeps its level at every frequency. Narrower, or mono bass off, needs no crossover;
// between the two the sound crossfades (`crossed_`), as the all-pass turns the bass's phase.
class Width : public Stage {
    TwoPole low1_, low2_, high1_, high2_, middle_;
    Glide bassHz_, crossed_;
    bool isBassOn_ = true;
    void Follow() { for (TwoPole* filter : {&low1_, &low2_, &high1_, &high2_, &middle_}) filter->Set(bassHz_.now / rate_); }
  public:
    explicit Width(float rate) : Stage(rate, 0.01f), bassHz_(rate), crossed_(rate) {
        bassHz_.JumpTo(kSettingRanges[kWidthMonoBass].standard);
        Follow();
    }
    void Set(float bassHz) {
        isBassOn_ = bassHz >= kMonoBassFromHz;
        if (isBassOn_) bassHz_.target = bassHz;
    }
    void Clear(bool isMidMusic) {
        for (TwoPole* filter : {&low1_, &low2_, &high1_, &high2_, &middle_}) filter->Reset();
        if (bassHz_.IsMoving()) { bassHz_.JumpToTarget(); Follow(); }
        crossed_.JumpTo(!isMidMusic && isBassOn_ && amount.target > 0 ? 1.f : 0.f);
    }
    void Process(Block x, int count) {
        crossed_.target = isBassOn_ && amount.target > 0 ? 1.f : 0.f;
        for (int i = 0; i < count; i++) {
            if (bassHz_.IsMoving()) { bassHz_.Next(); Follow(); }
            const float a = amount.Next();
            // It waits with the amount (an effect switched on fills its filters unheard first).
            const float c = a != 0 || crossed_.target == 0 ? crossed_.Next() : crossed_.now;
            const float middle = (x[0][i] + x[1][i]) * 0.5f, side = (x[0][i] - x[1][i]) * 0.5f;
            low1_.Process(side); low2_.Process(low1_.low);
            high1_.Process(side); high2_.Process(high1_.high);
            middle_.Process(middle);
            const float change = a * side;  // a below 0 narrows, all of it
            if (crossed_.IsAt(0)) {
                x[0][i] += change;
                x[1][i] -= change;
                continue;
            }
            const float crossedMiddle = middle_.AllPass(), crossedSide = low2_.low + (1 + std::max(a, 0.f)) * high2_.high;
            const float m = middle + c * (crossedMiddle - middle), s = side + change + c * (crossedSide - side - change);
            x[0][i] = m + s;
            x[1][i] = m - s;
        }
    }
};

// Soft crackle, as on an old record, and tape hiss, for lo-fi. Its own random numbers, so the sound never depends on
// the buffer size. Levels are of full scale, before lo-fi's muffling.
class OldNoise {
    static constexpr float kHissLowestDb = -56.f, kHissHighestDb = -32.f;  // RMS at 1 % and 100 %
    static constexpr float kPopsLeast = 4.f, kPopsMost = 44.f;              // crackles a second
    static constexpr float kPopLowestDb = -18.f, kPopHighestDb = -2.f;      // the loudest crackle's peak, before the tick's filter
    static constexpr float kPopSeconds = 0.0006f, kPopToneHz = 3500.f;     // a short, soft tick
    static constexpr float kUniformRms = 0.57735f;
    uint32_t random_ = 0x2545F491u;
    float pop_[kChannels] = {}, popFade_;
    daisysp::OnePole tone_[kChannels];
    float hissGain_ = 0, popChance_ = 0, popPeak_ = 0;
    float Uniform() {  // -1 to 1
        random_ ^= random_ << 13; random_ ^= random_ >> 17; random_ ^= random_ << 5;
        return float(int32_t(random_)) * (1.f / 2147483648.f);
    }
  public:
    explicit OldNoise(float rate) : popFade_(expf(-1 / (kPopSeconds * rate))) {
        for (auto& tone : tone_) tone = MakeFilter(kLowPass, kPopToneHz, rate);
    }
    // crackle and hiss: 0 to 1.
    void Set(float crackle, float hiss, float rate) {
        hissGain_ = hiss > 0 ? powf(10, (kHissLowestDb + (kHissHighestDb - kHissLowestDb) * hiss) / 20) / kUniformRms : 0;
        popChance_ = crackle > 0 ? (kPopsLeast + (kPopsMost - kPopsLeast) * crackle) / rate : 0;
        popPeak_ = crackle > 0 ? powf(10, (kPopLowestDb + (kPopHighestDb - kPopLowestDb) * crackle) / 20) : 0;
    }
    void Clear() { for (int c = 0; c < kChannels; c++) { pop_[c] = 0; tone_[c].Reset(); } }
    void Next(float* out) {
        if (popChance_ > 0 && Uniform() * 0.5f + 0.5f < popChance_) {
            const float size = Uniform() * 0.5f + 0.5f, place = Uniform() * 0.5f + 0.5f, peak = popPeak_ * size * size;
            pop_[0] = peak * (1 - 0.4f * place);
            pop_[1] = peak * (0.6f + 0.4f * place);
        }
        for (int c = 0; c < kChannels; c++) {
            const float crackle = pop_[c] != 0 ? tone_[c].Process(pop_[c] * Uniform()) : 0.f;
            pop_[c] = pop_[c] < 1e-6f ? 0.f : pop_[c] * popFade_;
            out[c] = crackle + (hissGain_ > 0 ? hissGain_ * Uniform() : 0.f);
        }
    }
};

// Lo-fi, like a worn tape: detuned and wavering, warm distortion and muffled highs. All of them grow with "strength";
// muffled, wobble and distortion are shares of it (1 = standard, up to 2), crackle and hiss are added to it.
class Lofi : public Stage {
    static constexpr float kCentreSeconds = 0.009f;
    static constexpr float kWowHz = 0.55f, kWowSeconds = 0.0052f;          // about 31 cents of pitch at full strength
    static constexpr float kDriftHz = 0.17f, kDriftSeconds = 0.0025f;      // a slower turn, so the wobble never repeats exactly
    static constexpr float kFlutterHz = 6.3f, kFlutterSeconds = 0.00007f;
    static constexpr float kSideTurn = 0.06f;  // the right side wavers a little later: the two sides are detuned against each other
    static constexpr float kDrive = 5.f, kBias = 0.25f;  // the bias bends one half of the wave more, which sounds warm
    static constexpr float kHighestHz = 12000.f, kLowestHz = 2800.f, kLowCutHz = 90.f;
    static constexpr float kWarmUpSeconds = 0.033f;  // the longest the tape's delay gets (32 ms), and the low cut's start
    static constexpr size_t kTapeSamples = 16384;    // 43 ms at kHighestRate
    daisysp::DelayLine<float, kTapeSamples> tape_[kChannels];
    daisysp::OnePole high1_[kChannels], high2_[kChannels], low_[kChannels];
    OldNoise noise_;
    float wow_ = 0, drift_ = 0, flutter_ = 0;
    void Turn(float& phase, float hz) const {
        phase += hz / rate_;
        if (phase >= 1) phase -= 1;
    }
    static float Bend(float v) { return 1 - 2 / (expf(2 * v) + 1); }  // tanh
    static float Wave(float phase) { return sinf(phase * TWOPI_F); }
  public:
    Glide strength;  // amount is the on/off fade; a half-mixed wobble would be a chorus
    // How much louder or quieter than the song's own level the sound arrives (levelling, preamp). The distortion depends
    // on the level, so it works at the song's own.
    Glide level;
    Glide muffled, wobble, distortion, crackle, hiss;
    // The muffling's cutoff at strength x muffled.
    static float MufflingHz(float strengthMuffled) { return kHighestHz * powf(kLowestHz / kHighestHz, strengthMuffled); }
    // The share of the power at hz that the muffling (two one-pole low-passes) and the low cut leave.
    static float PowerAt(float hz, float mufflingHz) {
        const float high = hz / mufflingHz, low = kLowCutHz / hz;
        return 1 / ((1 + high * high) * (1 + high * high) * (1 + low * low));
    }
    // How much louder (dB) the muffling and the low cut make music (the music-like spectrum).
    static float MuffledDb(float strengthMuffled) {
        const float mufflingHz = MufflingHz(strengthMuffled);
        float before = 0, after = 0;
        for (int b = 0; b < kMusicBands; b++) {
            const float hz = MusicBandHz(b), weight = MusicBandWeight(hz);
            before += weight;
            after += weight * PowerAt(hz, mufflingHz);
        }
        return 10 * log10f(after / before);
    }
    explicit Lofi(float rate)
        : Stage(rate, kWarmUpSeconds), noise_(rate), strength(rate), level(rate), muffled(rate), wobble(rate), distortion(rate), crackle(rate), hiss(rate) {
        level.JumpTo(1);
        muffled.JumpTo(1); wobble.JumpTo(1); distortion.JumpTo(1);
        for (int c = 0; c < kChannels; c++) {
            high1_[c] = high2_[c] = MakeFilter(kLowPass, kHighestHz, rate);
            low_[c] = MakeFilter(kHighPass, kLowCutHz, rate);
        }
    }
    void Clear(bool) {
        for (int c = 0; c < kChannels; c++) { tape_[c].Init(); high1_[c].Reset(); high2_[c].Reset(); low_[c].Reset(); }
        noise_.Clear();
        wow_ = drift_ = flutter_ = 0;
        for (Glide* glide : {&strength, &level, &muffled, &wobble, &distortion, &crackle, &hiss}) glide->JumpToTarget();
    }
    void Process(Block x, int count) {
        const float cutoff = MufflingHz(strength.now * muffled.now) / rate_;
        for (int c = 0; c < kChannels; c++) { high1_[c].SetFrequency(cutoff); high2_[c].SetFrequency(cutoff); }
        const bool isNoisy = !crackle.IsAt(0) || !hiss.IsAt(0);
        if (isNoisy) noise_.Set(crackle.now, hiss.now, rate_);
        const float restBias = Bend(kBias);
        const float centre = kCentreSeconds * rate_, wow = kWowSeconds * rate_, drift = kDriftSeconds * rate_, flutter = kFlutterSeconds * rate_;
        const float reach = wow + drift + flutter;  // the farthest the wobble moves the delay at share 1
        for (int i = 0; i < count; i++) {
            const float a = amount.Next(), s = strength.Next(), arriving = level.Next();
            muffled.Next();
            const float sw = s * wobble.Next(), sd = s * distortion.Next();
            float added[kChannels] = {0, 0};
            if (isNoisy) { crackle.Next(); hiss.Next(); noise_.Next(added); }
            Turn(wow_, kWowHz); Turn(drift_, kDriftHz); Turn(flutter_, kFlutterHz);
            const float drive = 1 + sd * (kDrive - 1);
            // Above share 1 the tape's middle moves later as much as the wobble grows, so the delay never reaches zero
            // (that would read the far end of the tape: a click).
            const float middle = centre + std::max(0.f, sw - 1) * reach;
            for (int c = 0; c < kChannels; c++) {
                const float delay = middle + sw * (wow * Wave(wow_ - c * kSideTurn) + drift * Wave(drift_) + flutter * Wave(flutter_));
                tape_[c].Write(x[c][i]);
                const float wavering = tape_[c].ReadHermite(delay);
                const float bent = (Bend(drive * (wavering / arriving) + kBias) - restBias) / sqrtf(drive) * arriving;
                float warm = wavering + (sd < 0.25f ? 4 * sd : 1) * (bent - wavering);  // 0 % leaves the sound clean
                // The record's crackle and the tape's hiss come after the muffling, or the low-pass would take them away.
                const float muffledSound = low_[c].Process(high2_[c].Process(high1_[c].Process(warm))) + (isNoisy ? arriving * added[c] : 0.f);
                x[c][i] += a * (muffledSound - x[c][i]);
            }
        }
    }
};

// Chorus and flanger: the DaisySP classes take one channel and return (original + copy) / 2. Each side gets its own,
// with a slightly different sweep, and only the copy is added. copyLevel makes the copy as loud as a typical song.
// Self has Follow(), which sets its moving settings on the devices, and IsMoving().
template <typename Device, typename Self>
class Sweep : public Stage {
  protected:
    Device device_[kChannels];
    float copyLevel_;
    Sweep(float rate, float warmUpSeconds, float copyLevel) : Stage(rate, warmUpSeconds), copyLevel_(copyLevel) {}
  public:
    void Process(Block x, int count) {
        Self& self = static_cast<Self&>(*this);
        for (int i = 0; i < count; i++) {
            if (self.IsMoving()) self.Follow();
            const float a = amount.Next() * copyLevel_;
            for (int c = 0; c < kChannels; c++) x[c][i] += a * (2.f * device_[c].Process(x[c][i]) - x[c][i]);
        }
    }
};

class Chorus : public Sweep<daisysp::Chorus, Chorus> {
    static constexpr float kSweepHz[kChannels][2] = {{0.31f, 0.47f}, {0.37f, 0.41f}};
    static constexpr float kDepth = 0.28f;  // a share of the delay
    Glide speed_, depth_;  // shares of the standard
  public:
    explicit Chorus(float rate) : Sweep(rate, 0.02f, 1.4f), speed_(rate), depth_(rate) {
        speed_.JumpTo(1); depth_.JumpTo(1);
        Clear(false);
    }
    void Set(float speedHz, float depthPercent) {
        speed_.target = speedHz / kSettingRanges[kChorusRate].standard;
        depth_.target = depthPercent / kSettingRanges[kChorusDepth].standard;
    }
    bool IsMoving() const { return speed_.IsMoving() || depth_.IsMoving(); }
    void Follow() {
        const float speed = speed_.Next(), depth = depth_.Next();
        for (int c = 0; c < kChannels; c++) {
            device_[c].SetLfoDepth(kDepth * depth);
            device_[c].SetLfoFreq(kSweepHz[c][0] * speed, kSweepHz[c][1] * speed);
        }
    }
    void Clear(bool) {
        const float delayMs[kChannels][2] = {{11.f, 15.f}, {12.5f, 14.f}};
        speed_.JumpToTarget(); depth_.JumpToTarget();
        for (int c = 0; c < kChannels; c++) {
            device_[c].Init(rate_);
            device_[c].SetPan(0.f);  // both voices into the value Process() returns
            device_[c].SetDelayMs(delayMs[c][0], delayMs[c][1]);
            device_[c].SetLfoDepth(kDepth * depth_.now);  // a share of the delay, so it is set after the delay
            device_[c].SetLfoFreq(kSweepHz[c][0] * speed_.now, kSweepHz[c][1] * speed_.now);
            device_[c].SetFeedback(0.f);
        }
    }
};

class Flanger : public Sweep<daisysp::Flanger, Flanger> {
    static constexpr float kSweepHz[kChannels] = {0.13f, 0.15f};
    static constexpr float kDelayMs = 2.2f, kDepth = 0.9f, kFeedback = 0.35f;
    static constexpr float kMostDepth = 0.98f, kMostLonger = 0.25f;  // at depth 100 %
    Glide speed_, depth_, ring_;  // shares of the standard
    // Up to the standard depth the sweep grows from nothing. Above it the sweep widens at both ends: the shortest delay
    // gets shorter (the notches go higher) and the delay a quarter longer (they go lower).
    void Configure(daisysp::Flanger& device, int c) {
        const float depth = depth_.now, above = std::max(depth - 1, 0.f);
        device.SetDelayMs(kDelayMs * (1 + kMostLonger * above));
        device.SetLfoDepth(depth <= 1 ? kDepth * depth : kDepth + (kMostDepth - kDepth) * above);
        device.SetLfoFreq(kSweepHz[c] * speed_.now);
        device.SetFeedback(kFeedback * ring_.now);
    }
  public:
    explicit Flanger(float rate) : Sweep(rate, 0.02f, 0.95f), speed_(rate), depth_(rate), ring_(rate) {
        speed_.JumpTo(1); depth_.JumpTo(1); ring_.JumpTo(1);
        Clear(false);
    }
    void Set(float rateHz, float depthPercent, float feedbackPercent) {
        speed_.target = rateHz / kSettingRanges[kFlangerRate].standard;  // the two sides sweep a little apart
        depth_.target = depthPercent / kSettingRanges[kFlangerDepth].standard;
        ring_.target = feedbackPercent / 100 / kFeedback;  // the loudness correction follows it (effects_engine.cpp)
    }
    bool IsMoving() const { return speed_.IsMoving() || depth_.IsMoving() || ring_.IsMoving(); }
    void Follow() {
        speed_.Next(); depth_.Next(); ring_.Next();
        for (int c = 0; c < kChannels; c++) Configure(device_[c], c);
    }
    void Clear(bool) {
        speed_.JumpToTarget(); depth_.JumpToTarget(); ring_.JumpToTarget();
        for (int c = 0; c < kChannels; c++) {
            device_[c].Init(rate_);
            Configure(device_[c], c);
        }
    }
};

// Echoes in time with the beat. A new echo time (another song, another speed, other beats) fades from the old one.
class Delay : public Stage {
    static constexpr float kLongestSeconds = 1.f, kFeedback = 0.35f, kEchoLevel = 1.2f;
    static constexpr float kLowCutHz = 180.f, kHighCutHz = 4500.f;  // each repeat gets thinner, so bass and cymbals do not pile up
    static constexpr float kHighCutOctaves = 1.5f;                  // how far Tone moves the high cut; the low cut moves 1
    static constexpr float kTimeFadeSeconds = 0.03f;
    static constexpr float kShortestSeconds = 0.01f;
    static constexpr float kPowerSeconds = 0.2f;  // how long ping-pong's level follower remembers
    std::vector<float> line_[kChannels];
    int write_ = 0;
    daisysp::OnePole low_[kChannels], high_[kChannels];
    float echoSamples_, oldEchoSamples_, wantedEchoSamples_;
    float beatSeconds_ = kUsualBeatSeconds, echoBeats_ = kSettingRanges[kDelayTime].standard;
    int timeFadeSamples_, timeFadeLeft_ = 0;
    Glide feed_;  // the music fades into an empty line, or its first echo would start with a click
    Glide feedback_, tone_, pingPong_;
    float follow_, bothPower_ = 0, middlePower_ = 0;  // ping-pong: the power of both sides and of their middle, followed
    float ReadAt(int c, float delaySamples) const {
        const int whole = int(delaySamples), size = int(line_[c].size());
        int at = write_ - whole;
        if (at < 0) at += size;
        const float a = line_[c][at], b = line_[c][at > 0 ? at - 1 : size - 1];
        return a + (b - a) * (delaySamples - whole);
    }
    void FollowTone() {
        for (int c = 0; c < kChannels; c++) {
            low_[c].SetFrequency(kLowCutHz * exp2f(tone_.now) / rate_);
            high_[c].SetFrequency(kHighCutHz * exp2f(kHighCutOctaves * tone_.now) / rate_);
        }
    }
    void SetEchoTime() {
        float echoSeconds = std::max(beatSeconds_ * echoBeats_, kShortestSeconds);
        while (echoSeconds > kLongestSeconds) echoSeconds /= 2;  // longer than the line: half of it is still on the beat
        wantedEchoSamples_ = echoSeconds * rate_;
    }
  public:
    explicit Delay(float rate)
        : Stage(rate, 0), timeFadeSamples_(int(kTimeFadeSeconds * rate)), feed_(rate), feedback_(rate), tone_(rate), pingPong_(rate),
          follow_(1 - expf(-1 / (kPowerSeconds * rate))) {
        for (int c = 0; c < kChannels; c++) {
            line_[c].assign(size_t(kLongestSeconds * rate) + 2, 0.f);
            low_[c] = MakeFilter(kHighPass, kLowCutHz, rate);
            high_[c] = MakeFilter(kLowPass, kHighCutHz, rate);
        }
        feedback_.JumpTo(kFeedback);
        SetBeat(kUsualBeatSeconds);
        echoSamples_ = oldEchoSamples_ = wantedEchoSamples_;
    }
    void SetBeat(float seconds) {
        if (!std::isfinite(seconds) || seconds <= 0) seconds = kUsualBeatSeconds;  // infinity would never leave the loop below
        beatSeconds_ = seconds;
        SetEchoTime();
    }
    void Set(float beats, float feedbackPercent, float pingPong, float tonePercent) {
        echoBeats_ = beats;
        SetEchoTime();
        feedback_.target = feedbackPercent / 100;  // only adds repeats: the first echo is as loud at any feedback
        tone_.target = (tonePercent - kSettingRanges[kDelayTone].standard) / kSettingRanges[kDelayTone].standard;
        pingPong_.target = pingPong >= 0.5f ? 1.f : 0.f;
    }
    void Clear(bool isMidMusic) {
        for (int c = 0; c < kChannels; c++) { std::fill(line_[c].begin(), line_[c].end(), 0.f); low_[c].Reset(); high_[c].Reset(); }
        echoSamples_ = wantedEchoSamples_;
        timeFadeLeft_ = 0;
        bothPower_ = middlePower_ = 0;
        feed_.now = isMidMusic ? 0.f : 1.f;
        feed_.target = 1;
        feedback_.JumpToTarget(); pingPong_.JumpToTarget();
        if (tone_.IsMoving()) { tone_.JumpToTarget(); FollowTone(); }
    }
    void Process(Block x, int count) {
        for (int i = 0; i < count; i++) {
            if (timeFadeLeft_ == 0 && echoSamples_ != wantedEchoSamples_) {
                oldEchoSamples_ = echoSamples_;
                echoSamples_ = wantedEchoSamples_;
                timeFadeLeft_ = timeFadeSamples_;
            }
            if (tone_.IsMoving()) { tone_.Next(); FollowTone(); }
            const float oldShare = float(timeFadeLeft_) / timeFadeSamples_;
            const float a = amount.Next() * kEchoLevel, feed = feed_.Next(), feedback = feedback_.Next();
            float echo[kChannels];
            for (int c = 0; c < kChannels; c++) {
                float heard = ReadAt(c, echoSamples_);
                if (timeFadeLeft_ > 0) heard += oldShare * (ReadAt(c, oldEchoSamples_) - heard);
                echo[c] = high_[c].Process(low_[c].Process(heard));
            }
            if (pingPong_.IsAt(0)) {
                for (int c = 0; c < kChannels; c++) line_[c][write_] = x[c][i] * feed + echo[c] * feedback;
            } else {
                // From ear to ear: the music goes in on the left, and each echo comes back on the other side.
                // Only the middle goes in, so it is turned up to the power both sides would bring: by sqrt 2 for a sound in
                // the middle, 2 for one on one side or two unrelated sides (at most 2: opposite sides cancel in the middle).
                const float p = pingPong_.Next(), middle = (x[0][i] + x[1][i]) * 0.5f;
                bothPower_ += follow_ * (x[0][i] * x[0][i] + x[1][i] * x[1][i] - bothPower_);
                middlePower_ += follow_ * (middle * middle - middlePower_);
                const float up = middlePower_ > 1e-12f ? std::clamp(sqrtf(bothPower_ / middlePower_), float(M_SQRT2), 2.f) : float(M_SQRT2);
                const float crossed[kChannels] = {up * middle * feed + echo[1] * feedback, echo[0] * feedback};
                for (int c = 0; c < kChannels; c++) {
                    const float straight = x[c][i] * feed + echo[c] * feedback;
                    line_[c][write_] = straight + p * (crossed[c] - straight);
                }
            }
            for (int c = 0; c < kChannels; c++) x[c][i] += a * echo[c];
            if (timeFadeLeft_ > 0) timeFadeLeft_--;
            if (++write_ == int(line_[0].size())) write_ = 0;
        }
    }
};

class RoomReverb : public Stage {
    static constexpr int kPhasesPerReverb = 338;       // how many random numbers one CloudSeed reverb takes
    static constexpr float kFeedbackWaitSeconds = 128 / 48000.f;  // the rooms were tuned with CloudSeed's feedback waiting this long
    Cloudseed::ReverbController reverb_;
    TwoPole highCut_[kChannels];
    float level_;
    Glide feed_, highCutHz_;
    int mostSamples_;
    // CloudSeed settings are 0..1; this finds the one that gives a real value such as 2 seconds.
    static double SettingFor(int parameter, double wanted) {
        double low = 0, high = 1;
        for (int i = 0; i < 40; i++) {
            const double middle = (low + high) / 2;
            (Cloudseed::ScaleParam(middle, parameter) < wanted ? low : high) = middle;
        }
        return high;
    }
    void FollowHighCut() { for (auto& filter : highCut_) filter.Set(highCutHz_.now / rate_); }
  public:
    const RoomShape shape;
    RoomReverb(float rate, const RoomShape& roomShape) : RoomReverb(rate, roomShape, RoomBuildAt(roomShape.sizePercent, roomShape.lengthSeconds)) {}
    // Built as `build` says (measure_decay.cpp measures with it); the level and brightness are the room's.
    RoomReverb(float rate, const RoomShape& roomShape, const RoomBuild& build)
        : Stage(rate, 0), reverb_(int(rate)), feed_(rate), highCutHz_(rate), shape(roomShape) {
        namespace P = Cloudseed::Parameter;
        const RoomSound& sound = kRooms[shape.room];
        // Longer sounds louder: the level keeps the reverb's power, so the loudness correction still holds. Shorter is
        // not made up for: the diffusers ring on, so its power falls less than the decay, and turning it up would make
        // it louder than before. Another size keeps the level (kSizeLouderDb).
        const double lengthShare = double(shape.lengthSeconds) / double(sound.lengthSeconds);
        const float sizeDb = SizeLouderDb(shape.sizePercent, shape.lengthSeconds) - SizeLouderDb(sound.sizePercent, shape.lengthSeconds);
        level_ = sound.level * float(1 / sqrt(std::max(lengthShare, 1.0))) * (sizeDb == 0 ? 1.f : powf(10, -sizeDb / 20));
        highCutHz_.JumpTo(sound.highCutHz);
        FollowHighCut();
        float plate[P::COUNT];
        Cloudseed::LoadDarkPlate(plate);  // the only preset in the library is the base of all three rooms
        for (int p = 0; p < P::COUNT; p++) reverb_.SetParameter(p, plate[p]);
        reverb_.SetParameter(P::DryOut, 0);  // 0 = muted: only the reverb itself
        reverb_.SetParameter(P::LateLineDecay, SettingFor(P::LateLineDecay, build.lineDecaySeconds));
        reverb_.SetParameter(P::LateLineSize, SettingFor(P::LateLineSize, build.lineMs));
        reverb_.SetParameter(P::LateDiffuseDelay, SettingFor(P::LateDiffuseDelay, build.diffuseMs));
        reverb_.SetParameter(P::LateDiffuseFeedback, build.diffuseFeedback);
        reverb_.SetParameter(P::TapPredelay, SettingFor(P::TapPredelay, shape.gapMs));
        const double highestHz = rate * kHighestShareOfRate;
        if (Cloudseed::ScaleParam(plate[P::EqHighFreq], P::EqHighFreq) > highestHz)
            reverb_.SetParameter(P::EqHighFreq, SettingFor(P::EqHighFreq, highestHz));
        reverb_.SetSamplerate(int(rate));
        Cloudseed::PhaseSource phases;
        phases.Skip(shape.room * kPhasesPerReverb);
        const int feedbackWait = int(lroundf(kFeedbackWaitSeconds * rate));
        reverb_.FitBuffers(phases, feedbackWait);
        mostSamples_ = std::min(kMaxBlock, feedbackWait);
    }
    void SetBrightness(float hz) { highCutHz_.target = hz; }
    void Clear(bool isMidMusic) {
        reverb_.ClearBuffers();
        for (auto& filter : highCut_) filter.Reset();
        if (highCutHz_.IsMoving()) { highCutHz_.JumpToTarget(); FollowHighCut(); }
        feed_.now = isMidMusic ? 0.f : 1.f;
        feed_.target = 1;
    }
    void Process(Block out, Block in, int count) {
        for (int done = 0; done < count; done += mostSamples_) ProcessPart(out, in, done, std::min(mostSamples_, count - done));
    }
  private:
    void ProcessPart(Block out, Block in, int from, int count) {
        float fed[kChannels][kMaxBlock], wet[kChannels][kMaxBlock];
        for (int i = 0; i < count; i++) {
            const float feed = feed_.Next();
            for (int c = 0; c < kChannels; c++) fed[c][i] = in[c][from + i] * feed;
        }
        reverb_.Process(fed[0], fed[1], wet[0], wet[1], count);
        for (int i = 0; i < count; i++) {
            if (highCutHz_.IsMoving()) { highCutHz_.Next(); FollowHighCut(); }
            const float a = amount.Next() * level_;
            for (int c = 0; c < kChannels; c++) {
                highCut_[c].Process(wet[c][i]);
                out[c][from + i] += a * highCut_[c].low;
            }
        }
    }
};
