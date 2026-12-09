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

// Turns down what is the same left and right, but only between the bass and the top of the voice.
class Vocals : public Stage {
    static constexpr float kCutDb = 18.f, kFullCutFromHz = 300.f, kNoCutFromHz = 14000.f;
    Cloudseed::Biquad cut_, restore_;
  public:
    explicit Vocals(float rate)
        : Stage(rate, 0.02f), cut_(Cloudseed::Biquad::FilterType::HighShelf, rate), restore_(Cloudseed::Biquad::FilterType::HighShelf, rate) {
        cut_.SetGainDb(-kCutDb); cut_.Frequency = kFullCutFromHz; cut_.Update();
        restore_.SetGainDb(kCutDb); restore_.Frequency = std::min(kNoCutFromHz, rate * kHighestShareOfRate); restore_.Update();
    }
    // 100 % = kCutDb quieter, 50 % = half as many dB.
    static float AmountFor(float share) { return (1 - powf(10, -kCutDb * share / 20)) / (1 - powf(10, -kCutDb / 20)); }
    void Clear(bool) { cut_.ClearBuffers(); restore_.ClearBuffers(); }
    void Process(Block x, int count) {
        for (int i = 0; i < count; i++) {
            const float middle = (x[0][i] + x[1][i]) * 0.5f;
            const float change = amount.Next() * (restore_.Process(cut_.Process(middle)) - middle);
            x[0][i] += change;
            x[1][i] += change;
        }
    }
};

// Scales the difference between left and right. amount: -1 = mono, 0 = original, 1 = double.
class Width : public Stage {
    static constexpr float kBassHz = 150.f;
    daisysp::OnePole bass_;
  public:
    explicit Width(float rate) : Stage(rate, 0.01f), bass_(MakeFilter(kLowPass, kBassHz, rate)) {}
    void Clear(bool) { bass_.Reset(); }
    void Process(Block x, int count) {
        for (int i = 0; i < count; i++) {
            const float side = (x[0][i] - x[1][i]) * 0.5f, bass = bass_.Process(side), a = amount.Next();
            const float change = a < 0 ? a * side : a * (side - 2 * bass);  // wider: the bass moves to the middle instead
            x[0][i] += change;
            x[1][i] -= change;
        }
    }
};

// Lo-fi, like a worn tape: detuned and wavering, warm distortion and muffled highs. All of them grow with "strength".
class Lofi : public Stage {
    static constexpr float kCentreSeconds = 0.009f;
    static constexpr float kWowHz = 0.55f, kWowSeconds = 0.0052f;          // about 31 cents of pitch at full strength
    static constexpr float kDriftHz = 0.17f, kDriftSeconds = 0.0025f;      // a slower turn, so the wobble never repeats exactly
    static constexpr float kFlutterHz = 6.3f, kFlutterSeconds = 0.00007f;
    static constexpr float kSideTurn = 0.06f;  // the right side wavers a little later: the two sides are detuned against each other
    static constexpr float kDrive = 5.f, kBias = 0.25f;  // the bias bends one half of the wave more, which sounds warm
    static constexpr float kHighestHz = 12000.f, kLowestHz = 2800.f, kLowCutHz = 90.f;
    static constexpr float kWarmUpSeconds = 0.03f;  // the longest the tape's delay gets, and the low cut's start
    static constexpr size_t kTapeSamples = 8192;    // 17 ms at kHighestRate
    daisysp::DelayLine<float, kTapeSamples> tape_[kChannels];
    daisysp::OnePole high1_[kChannels], high2_[kChannels], low_[kChannels];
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
    explicit Lofi(float rate) : Stage(rate, kWarmUpSeconds), strength(rate), level(rate) {
        level.JumpTo(1);
        for (int c = 0; c < kChannels; c++) {
            high1_[c] = high2_[c] = MakeFilter(kLowPass, kHighestHz, rate);
            low_[c] = MakeFilter(kHighPass, kLowCutHz, rate);
        }
    }
    void Clear(bool) {
        for (int c = 0; c < kChannels; c++) { tape_[c].Init(); high1_[c].Reset(); high2_[c].Reset(); low_[c].Reset(); }
        wow_ = drift_ = flutter_ = 0;
        strength.JumpToTarget();
        level.JumpToTarget();
    }
    void Process(Block x, int count) {
        const float cutoff = kHighestHz * powf(kLowestHz / kHighestHz, strength.now) / rate_;
        for (int c = 0; c < kChannels; c++) { high1_[c].SetFrequency(cutoff); high2_[c].SetFrequency(cutoff); }
        const float restBias = Bend(kBias);
        const float centre = kCentreSeconds * rate_, wow = kWowSeconds * rate_, drift = kDriftSeconds * rate_, flutter = kFlutterSeconds * rate_;
        for (int i = 0; i < count; i++) {
            const float a = amount.Next(), s = strength.Next(), arriving = level.Next();
            Turn(wow_, kWowHz); Turn(drift_, kDriftHz); Turn(flutter_, kFlutterHz);
            const float drive = 1 + s * (kDrive - 1);
            for (int c = 0; c < kChannels; c++) {
                const float delay = centre + s * (wow * Wave(wow_ - c * kSideTurn) + drift * Wave(drift_) + flutter * Wave(flutter_));
                tape_[c].Write(x[c][i]);
                const float wavering = tape_[c].ReadHermite(delay);
                const float bent = (Bend(drive * (wavering / arriving) + kBias) - restBias) / sqrtf(drive) * arriving;
                const float warm = wavering + (s < 0.25f ? 4 * s : 1) * (bent - wavering);  // 0 % leaves the sound clean
                const float muffled = low_[c].Process(high2_[c].Process(high1_[c].Process(warm)));
                x[c][i] += a * (muffled - x[c][i]);
            }
        }
    }
};

// Chorus and flanger: the DaisySP classes take one channel and return (original + copy) / 2. Each side gets its own,
// with a slightly different sweep, and only the copy is added. copyLevel makes the copy as loud as a typical song.
template <typename Device>
class Sweep : public Stage {
  protected:
    Device device_[kChannels];
    float copyLevel_;
    Sweep(float rate, float warmUpSeconds, float copyLevel) : Stage(rate, warmUpSeconds), copyLevel_(copyLevel) {}
  public:
    void Process(Block x, int count) {
        for (int i = 0; i < count; i++) {
            const float a = amount.Next() * copyLevel_;
            for (int c = 0; c < kChannels; c++) x[c][i] += a * (2.f * device_[c].Process(x[c][i]) - x[c][i]);
        }
    }
};

class Chorus : public Sweep<daisysp::Chorus> {
  public:
    explicit Chorus(float rate) : Sweep(rate, 0.02f, 1.4f) { Clear(false); }
    void Clear(bool) {
        const float sweepHz[kChannels][2] = {{0.31f, 0.47f}, {0.37f, 0.41f}};
        const float delayMs[kChannels][2] = {{11.f, 15.f}, {12.5f, 14.f}};
        for (int c = 0; c < kChannels; c++) {
            device_[c].Init(rate_);
            device_[c].SetPan(0.f);  // both voices into the value Process() returns
            device_[c].SetDelayMs(delayMs[c][0], delayMs[c][1]);
            device_[c].SetLfoDepth(0.28f);  // a share of the delay, so it is set after the delay
            device_[c].SetLfoFreq(sweepHz[c][0], sweepHz[c][1]);
            device_[c].SetFeedback(0.f);
        }
    }
};

class Flanger : public Sweep<daisysp::Flanger> {
  public:
    explicit Flanger(float rate) : Sweep(rate, 0.02f, 0.95f) { Clear(false); }
    void Clear(bool) {
        const float sweepHz[kChannels] = {0.13f, 0.15f};
        for (int c = 0; c < kChannels; c++) {
            device_[c].Init(rate_);
            device_[c].SetDelayMs(2.2f);
            device_[c].SetLfoDepth(0.9f);
            device_[c].SetLfoFreq(sweepHz[c]);
            device_[c].SetFeedback(0.35f);
        }
    }
};

// Echoes in time with the beat. A new echo time (another song, another speed) fades from the old one.
class Delay : public Stage {
    static constexpr float kLongestSeconds = 1.f, kEchoBeats = 0.75f, kFeedback = 0.35f, kEchoLevel = 1.2f;
    static constexpr float kLowCutHz = 180.f, kHighCutHz = 4500.f;  // each repeat gets thinner, so bass and cymbals do not pile up
    static constexpr float kTimeFadeSeconds = 0.03f;
    static constexpr float kShortestSeconds = 0.01f;
    std::vector<float> line_[kChannels];
    int write_ = 0;
    daisysp::OnePole low_[kChannels], high_[kChannels];
    float echoSamples_, oldEchoSamples_, wantedEchoSamples_;
    int timeFadeSamples_, timeFadeLeft_ = 0;
    Glide feed_;  // the music fades into an empty line, or its first echo would start with a click
    float ReadAt(int c, float delaySamples) const {
        const int whole = int(delaySamples), size = int(line_[c].size());
        int at = write_ - whole;
        if (at < 0) at += size;
        const float a = line_[c][at], b = line_[c][at > 0 ? at - 1 : size - 1];
        return a + (b - a) * (delaySamples - whole);
    }
  public:
    explicit Delay(float rate) : Stage(rate, 0), timeFadeSamples_(int(kTimeFadeSeconds * rate)), feed_(rate) {
        for (int c = 0; c < kChannels; c++) {
            line_[c].assign(size_t(kLongestSeconds * rate) + 2, 0.f);
            low_[c] = MakeFilter(kHighPass, kLowCutHz, rate);
            high_[c] = MakeFilter(kLowPass, kHighCutHz, rate);
        }
        SetBeat(kUsualBeatSeconds);
        echoSamples_ = oldEchoSamples_ = wantedEchoSamples_;
    }
    void SetBeat(float seconds) {
        if (!std::isfinite(seconds) || seconds <= 0) seconds = kUsualBeatSeconds;  // infinity would never leave the loop below
        float echoSeconds = std::max(seconds * kEchoBeats, kShortestSeconds);
        while (echoSeconds > kLongestSeconds) echoSeconds /= 2;  // longer than the line: half of it is still on the beat
        wantedEchoSamples_ = echoSeconds * rate_;
    }
    void Clear(bool isMidMusic) {
        for (int c = 0; c < kChannels; c++) { std::fill(line_[c].begin(), line_[c].end(), 0.f); low_[c].Reset(); high_[c].Reset(); }
        echoSamples_ = wantedEchoSamples_;
        timeFadeLeft_ = 0;
        feed_.now = isMidMusic ? 0.f : 1.f;
        feed_.target = 1;
    }
    void Process(Block x, int count) {
        for (int i = 0; i < count; i++) {
            if (timeFadeLeft_ == 0 && echoSamples_ != wantedEchoSamples_) {
                oldEchoSamples_ = echoSamples_;
                echoSamples_ = wantedEchoSamples_;
                timeFadeLeft_ = timeFadeSamples_;
            }
            const float oldShare = float(timeFadeLeft_) / timeFadeSamples_;
            const float a = amount.Next() * kEchoLevel, feed = feed_.Next();
            for (int c = 0; c < kChannels; c++) {
                float heard = ReadAt(c, echoSamples_);
                if (timeFadeLeft_ > 0) heard += oldShare * (ReadAt(c, oldEchoSamples_) - heard);
                const float echo = high_[c].Process(low_[c].Process(heard));
                line_[c][write_] = x[c][i] * feed + echo * kFeedback;
                x[c][i] += a * echo;
            }
            if (timeFadeLeft_ > 0) timeFadeLeft_--;
            if (++write_ == int(line_[0].size())) write_ = 0;
        }
    }
};

// What makes the rooms differ: how long the sound stays, how long it takes to come back, and how dull it has become.
// CloudSeed's decay setting counts only its delay lines. The diffusers inside the loop make the real reverb longer, so
// decaySeconds was chosen by measuring how long a click rings (time to fall by 60 dB): about 0.3, 1.5 and 4 seconds.
struct RoomSound { double decaySeconds, lineMs, diffuseMs, diffuseFeedback, preDelayMs; float highCutHz, level; };
constexpr RoomSound kRooms[] = {{0.07, 14, 8, 0.5, 0, 14000.f, 4.4f}, {0.42, 45, 20, 0.62, 18, 7000.f, 4.1f}, {1.2, 95, 38, 0.68, 45, 3800.f, 3.9f}};
constexpr int kRoomCount = 3;

class RoomReverb : public Stage {
    static constexpr int kPhasesPerReverb = 338;       // how many random numbers one CloudSeed reverb takes
    static constexpr float kFeedbackWaitSeconds = 128 / 48000.f;  // the rooms were tuned with CloudSeed's feedback waiting this long
    Cloudseed::ReverbController reverb_;
    daisysp::OnePole highCut_[kChannels];
    float level_;
    Glide feed_;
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
  public:
    RoomReverb(float rate, int room) : Stage(rate, 0), reverb_(int(rate)), level_(kRooms[room].level), feed_(rate) {
        namespace P = Cloudseed::Parameter;
        const RoomSound& sound = kRooms[room];
        for (auto& filter : highCut_) filter = MakeFilter(kLowPass, sound.highCutHz, rate);
        float plate[P::COUNT];
        Cloudseed::LoadDarkPlate(plate);  // the only preset in the library is the base of all three rooms
        for (int p = 0; p < P::COUNT; p++) reverb_.SetParameter(p, plate[p]);
        reverb_.SetParameter(P::DryOut, 0);  // 0 = muted: only the reverb itself
        reverb_.SetParameter(P::LateLineDecay, SettingFor(P::LateLineDecay, sound.decaySeconds));
        reverb_.SetParameter(P::LateLineSize, SettingFor(P::LateLineSize, sound.lineMs));
        reverb_.SetParameter(P::LateDiffuseDelay, SettingFor(P::LateDiffuseDelay, sound.diffuseMs));
        reverb_.SetParameter(P::LateDiffuseFeedback, sound.diffuseFeedback);
        reverb_.SetParameter(P::TapPredelay, SettingFor(P::TapPredelay, sound.preDelayMs));
        const double highestHz = rate * kHighestShareOfRate;
        if (Cloudseed::ScaleParam(plate[P::EqHighFreq], P::EqHighFreq) > highestHz)
            reverb_.SetParameter(P::EqHighFreq, SettingFor(P::EqHighFreq, highestHz));
        reverb_.SetSamplerate(int(rate));
        Cloudseed::PhaseSource phases;
        phases.Skip(room * kPhasesPerReverb);
        const int feedbackWait = int(lroundf(kFeedbackWaitSeconds * rate));
        reverb_.FitBuffers(phases, feedbackWait);
        mostSamples_ = std::min(kMaxBlock, feedbackWait);
    }
    void Clear(bool isMidMusic) {
        reverb_.ClearBuffers();
        for (auto& filter : highCut_) filter.Reset();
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
            const float a = amount.Next() * level_;
            for (int c = 0; c < kChannels; c++) out[c][from + i] += a * highCut_[c].Process(wet[c][i]);
        }
    }
};
