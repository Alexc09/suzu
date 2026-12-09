#include "effects_engine.h"

namespace {
constexpr float kDelayAtFull = 0.7f, kReverbAtFull = 1.f;  // at 100 %, where 1 is about as loud as the song
constexpr float kLowestLevel = 0.01f, kHighestLevel = 100.f;

// Echoes fade into numbers so small that many processors get slow with them; this makes them zero.
class NoTinyNumbers {
#if defined(__aarch64__)
    uint64_t before_;
  public:
    NoTinyNumbers() {
        constexpr uint64_t kFlushToZero = 1 << 24;
        asm volatile("mrs %0, fpcr" : "=r"(before_));
        asm volatile("msr fpcr, %0" : : "r"(before_ | kFlushToZero));
    }
    ~NoTinyNumbers() { asm volatile("msr fpcr, %0" : : "r"(before_)); }
#elif defined(__SSE__)
    unsigned before_ = __builtin_ia32_stmxcsr();
  public:
    NoTinyNumbers() {
        constexpr unsigned kFlushToZeroAndReadAsZero = 0x8040;
        __builtin_ia32_ldmxcsr(before_ | kFlushToZeroAndReadAsZero);
    }
    ~NoTinyNumbers() { __builtin_ia32_ldmxcsr(before_); }
#else
  public:
    NoTinyNumbers() {}  // 32-bit ARM: its vector unit does this by itself
#endif
};

// A number outside its range goes to the nearest end; one that is no number becomes `usual`.
float Within(float value, float lowest, float highest, float usual) {
    return std::isnan(value) ? usual : std::clamp(value, lowest, highest);
}

bool IsSupported(int rate) { return rate >= kLowestRate && rate <= kHighestRate; }
}  // namespace

void EffectsEngine::Start(int rate, bool isFresh) {
    const bool isNewRate = rate != rate_;
    if (!isNewRate && !isFresh) return;
    rate_ = rate;
    if (isNewRate) {
        small_.Put(nullptr);
        for (auto& room : rooms_) room.Put(nullptr);
    }
    if (!IsSupported(rate)) return;
    small_.TakeArriving(rate);
    if (targets_.IsAnyOn() && !small_.Held()) small_.Put(std::make_unique<SmallEffects>(rate));
    for (int r = 0; r < kRoomCount; r++) {
        rooms_[r].TakeArriving(rate);
        if (targets_.RoomInUse() == r && !rooms_[r].Held()) rooms_[r].Put(std::make_unique<Room>(rate, r));
    }
    ApplyTargets();
    for (auto& room : rooms_) if (room.Held()) Stage::Restart(room.Held()->reverb);
    if (SmallEffects* small = small_.Held()) {
        Stage::Restart(small->vocals); Stage::Restart(small->width); Stage::Restart(small->lofi);
        Stage::Restart(small->chorus); Stage::Restart(small->flanger); Stage::Restart(small->delay);
        small->output.JumpToTarget();
    }
}

void EffectsEngine::SetTargets(const EffectTargets& targets) {
    EffectTargets& t = targets_ = targets;
    for (float* share : {&t.vocals, &t.lofi, &t.chorus, &t.flanger, &t.delay, &t.reverb}) *share = Within(*share, 0, 1, 0);
    t.width = Within(t.width, -1, 1, 0);
    t.room = std::clamp(t.room, 0, kRoomCount - 1);
    t.level = Within(t.level, kLowestLevel, kHighestLevel, 1);
    ApplyTargets();
}

void EffectsEngine::ApplyTargets() {
    const EffectTargets& t = targets_;
    for (int r = 0; r < kRoomCount; r++)
        if (Room* room = rooms_[r].Held()) room->reverb.amount.target = t.RoomInUse() == r ? t.reverb * kReverbAtFull : 0;
    SmallEffects* small = small_.Held();
    if (!small) return;
    small->vocals.amount.target = Vocals::AmountFor(t.vocals);
    small->width.amount.target = t.width;
    small->lofi.amount.target = t.lofi > 0 ? 1 : 0;
    if (t.lofi > 0) small->lofi.strength.target = t.lofi;
    small->lofi.level.target = t.level;
    small->chorus.amount.target = t.chorus;
    small->flanger.amount.target = t.flanger;
    small->delay.amount.target = t.delay * kDelayAtFull;
    small->delay.SetBeat(t.beatSeconds);
    // Without its room the sound is not louder yet: a room still on its way is left out until it is here.
    const bool isRoomHere = t.RoomInUse() >= 0 && rooms_[t.RoomInUse()].Held();
    const float louderDb = VocalsWidthDb(t.vocals, t.width) + (t.lofi > 0 ? ValueAt(kLofiDb, t.lofi) : 0) +
                           ValueAt(kChorusDb, t.chorus) + ValueAt(kFlangerDb, t.flanger) + ValueAt(kDelayDb, t.delay) +
                           (isRoomHere ? ValueAt(kRoomDb[t.room], t.reverb) : 0);
    small->output.target = louderDb == 0 ? 1 : powf(10, -louderDb / 20);
}

bool EffectsEngine::Process(float* sound, int frames, int channels) {
    const int rate = rate_;
    if (!IsSupported(rate) || channels < 1 || channels > kChannels) return false;
    const NoTinyNumbers noTinyNumbers;
    const bool hadSmall = small_.Held(), hadRoom = targets_.RoomInUse() >= 0 && rooms_[targets_.RoomInUse()].Held();
    small_.TakeArriving(rate);
    for (auto& room : rooms_) room.TakeArriving(rate);
    const bool hasRoom = targets_.RoomInUse() >= 0 && rooms_[targets_.RoomInUse()].Held();
    if (hadSmall != (small_.Held() != nullptr) || hadRoom != hasRoom) ApplyTargets();
    if (!small_.Held()) return targets_.IsAnyOn();  // still on its way, or all off

    const int right = channels - 1;
    bool isBusy = true;
    for (int at = 0; at < frames && isBusy; at += kMaxBlock) {
        const int count = std::min(kMaxBlock, frames - at);
        float* part = sound + at * channels;
        float x[kChannels][kMaxBlock];
        for (int i = 0; i < count; i++) { x[0][i] = part[i * channels]; x[1][i] = part[i * channels + right]; }
        isBusy = ProcessBlock(x, count);
        if (!isBusy) break;
        for (int i = 0; i < count; i++) { part[i * channels + right] = x[1][i]; part[i * channels] = x[0][i]; }
    }
    if (isBusy) return true;
    // Everything has faded out: hand the memory back. If the worker has not collected the last parts yet, come again.
    bool isAllBack = small_.GiveBack();
    for (auto& room : rooms_) isAllBack &= room.GiveBack();
    return !isAllBack;
}

bool EffectsEngine::ProcessBlock(Block x, int count) {
    SmallEffects& small = *small_.Held();
    bool isBusy = !small.output.IsAt(1) || !small.vocals.IsOff() || !small.width.IsOff() || !small.lofi.IsOff() ||
                  !small.chorus.IsOff() || !small.flanger.IsOff() || !small.delay.IsOff();
    for (auto& room : rooms_) isBusy |= room.Held() && !room.Held()->reverb.IsOff();
    if (!isBusy) return false;

    Stage::Run(small.vocals, count, x);
    Stage::Run(small.width, count, x);
    Stage::Run(small.lofi, count, x);
    Stage::Run(small.chorus, count, x);
    Stage::Run(small.flanger, count, x);
    Stage::Run(small.delay, count, x);
    float beforeReverb[kChannels][kMaxBlock];
    memcpy(beforeReverb, x, sizeof(beforeReverb));
    for (auto& room : rooms_) {
        if (!room.Held()) continue;
        Stage::Run(room.Held()->reverb, count, x, Block(beforeReverb));
        if (room.Held()->reverb.IsOff()) room.GiveBack();
    }
    for (int i = 0; i < count; i++) {
        const float gain = small.output.Next();
        for (int c = 0; c < kChannels; c++) x[c][i] *= gain;
    }
    return true;
}

bool EffectsEngine::Prepare(int rate, bool isAnyOn, int roomInUse) {
    const bool isPossible = IsSupported(rate);
    bool isSettled = small_.Prepare(rate, isAnyOn && isPossible, [&] { return std::make_unique<SmallEffects>(rate); });
    for (int r = 0; r < kRoomCount; r++)
        isSettled &= rooms_[r].Prepare(rate, roomInUse == r && isPossible, [&] { return std::make_unique<Room>(rate, r); });
    return isSettled;
}
