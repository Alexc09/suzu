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

// An effect's share of louder (dB), measured at the standard feedback, at another feedback. More feedback keeps the
// first repeat as loud and adds more, whose power grows as 1 / (1 - feedback²), to the power `growth`. `scale` is how
// much of the setting really comes back.
float WithFeedbackDb(float db, Setting which, float feedbackPercent, float scale = 1, float growth = 1) {
    const float standard = kSettingRanges[which].standard;
    if (feedbackPercent == standard) return db;  // exactly as measured, so standard settings play bit for bit as before
    const float feedback = feedbackPercent / 100 * scale, measured = standard / 100 * scale;
    const float repeats = powf((1 - measured * measured) / (1 - feedback * feedback), growth);
    return 10 * log10f(1 + (powf(10, db / 10) - 1) * repeats);
}
// The flanger's repeats come back in DaisySP's 0.97 of the setting. Its copy grows less than the delay's: measured on
// pink noise and the test song at 40 and 100 %, within 0.3 dB from 0 to 95 %.
constexpr float kFlangerFeedbackScale = 0.97f, kFlangerFeedbackGrowth = 0.75f;

// Lo-fi's share of louder (dB), measured at the standard drive and muffling, at another drive and muffling (cutoff).
float WithDriveDb(float db, float lofi, float drivePercent, float cutoffPercent) {
    if (drivePercent != kSettingRanges[kLofiDrive].standard) db += LofiDriveDb(lofi, drivePercent);
    const float standard = kSettingRanges[kLofiCutoff].standard;
    if (cutoffPercent != standard) db += Lofi::MuffledDb(lofi * cutoffPercent / standard) - Lofi::MuffledDb(lofi);
    return db;  // at the standard drive and muffling exactly as measured: bit for bit as before
}

// The seven first effects, added up exactly as before the others came, so their sound stays bit for bit the same.
float OldEffectsDb(const EffectTargets& t, float vocals, bool isRoomHere) {
    return VocalsWidthDb(vocals, t.width) + (t.lofi > 0 ? WithDriveDb(ValueAt(kLofiDb, t.lofi), t.lofi, SettingOf(t.settings, kLofiDrive), SettingOf(t.settings, kLofiCutoff)) : 0) + ValueAt(kChorusDb, t.chorus) +
           WithFeedbackDb(ValueAt(kFlangerDb, t.flanger), kFlangerFeedback, SettingOf(t.settings, kFlangerFeedback), kFlangerFeedbackScale, kFlangerFeedbackGrowth) +
           WithFeedbackDb(ValueAt(kDelayDb, t.delay), kDelayFeedback, SettingOf(t.settings, kDelayFeedback)) + (isRoomHere ? ValueAt(kRoomDb[t.room], t.reverb) : 0);
}

// The phaser's table is at the standard feedback; another feedback changes it as much as it changes broadband sound.
float WithPhaserFeedbackDb(float db, float phaser, float feedbackPercent) {
    const float standard = kSettingRanges[kPhaserFeedback].standard;
    if (feedbackPercent == standard) return db;
    return db + Phaser::PowerDb(phaser, feedbackPercent / 100) - Phaser::PowerDb(phaser, standard / 100);
}
// A filter that leaves little (a high-pass far up) is turned up by at most this much.
constexpr float kMostFilterMakeUpDb = 6.f;

// The four added effects; each one that is off adds nothing.
float NewEffectsDb(const EffectTargets& t, int rate) {
    const Settings& s = t.settings;
    float db = 0;
    if (t.compressor > 0) db += ValueAt(kCompressorDb, t.compressor);
    if (t.eightD > 0) db += ValueAt(kEightDDb, t.eightD);
    if (t.phaser > 0) db += WithPhaserFeedbackDb(ValueAt(kPhaserDb, t.phaser), t.phaser, SettingOf(s, kPhaserFeedback));
    if (t.filter > 0) {
        const float mufflingHz = t.lofi > 0 ? Lofi::MufflingHz(t.lofi * SettingOf(s, kLofiCutoff) / kSettingRanges[kLofiCutoff].standard) : 0;
        const float filterDb = Filter::LouderDb(t.filter, SettingOf(s, kFilterType), SettingOf(s, kFilterCutoff), SettingOf(s, kFilterResonance), float(rate), mufflingHz);
        db += std::max(filterDb, -kMostFilterMakeUpDb);
    }
    return db;
}

// How much louder the effects make the sound (dB), with their settings. isRoomHere: the reverb is playing.
float LouderDb(const EffectTargets& t, bool isRoomHere, int rate) {
    // A deeper cut works like more of the standard one.
    const float vocals = std::min(1.f, t.vocals * (SettingOf(t.settings, kVocalsCut) / kSettingRanges[kVocalsCut].standard));
    return OldEffectsDb(t, vocals, isRoomHere) + NewEffectsDb(t, rate);
}
}  // namespace

Room* EffectsEngine::WantedRoom() const {
    if (wantedRoomKey_ == 0) return nullptr;
    for (auto& slot : rooms_)
        if (slot.Held() && slot.Held()->Key() == wantedRoomKey_) return slot.Held();
    return nullptr;
}

void EffectsEngine::Start(int rate, bool isFresh) {
    const bool isNewRate = rate != rate_;
    if (!isNewRate && !isFresh) return;
    rate_ = rate;
    if (isNewRate) {
        small_.Put(nullptr);
        for (auto& slot : rooms_) slot.Put(nullptr);
    }
    if (!IsSupported(rate)) return;
    small_.TakeArriving(rate);
    if (targets_.IsAnyOn() && !small_.Held()) small_.Put(std::make_unique<SmallEffects>(rate));
    for (auto& slot : rooms_) slot.TakeArriving(rate);
    if (targets_.RoomInUse() >= 0 && !WantedRoom()) {
        // In a free slot; with none, the first one's reverb is dropped (the sound before is gone or ends here anyway).
        auto* slot = &rooms_[0];
        for (auto& free : rooms_) if (!free.Held()) { slot = &free; break; }
        slot->Put(std::make_unique<Room>(rate, RoomShapeOf(targets_.settings, targets_.room)));
    }
    ApplyTargets();
    for (auto& slot : rooms_) if (slot.Held()) Stage::Restart(slot.Held()->reverb);
    if (SmallEffects* small = small_.Held()) {
        Stage::Restart(small->vocals); Stage::Restart(small->width); Stage::Restart(small->lofi);
        Stage::Restart(small->chorus); Stage::Restart(small->flanger); Stage::Restart(small->delay);
        Stage::Restart(small->compressor); Stage::Restart(small->eightD); Stage::Restart(small->filter); Stage::Restart(small->phaser);
        small->output.JumpToTarget();
    }
}

void EffectsEngine::SetTargets(const EffectTargets& targets) {
    EffectTargets& t = targets_ = targets;
    for (float* share : {&t.vocals, &t.lofi, &t.chorus, &t.flanger, &t.delay, &t.reverb, &t.compressor, &t.eightD, &t.filter, &t.phaser})
        *share = Within(*share, 0, 1, 0);
    t.width = Within(t.width, -1, 1, 0);
    t.room = std::clamp(t.room, 0, kRoomCount - 1);
    t.level = Within(t.level, kLowestLevel, kHighestLevel, 1);
    wantedRoomKey_ = t.RoomInUse() >= 0 ? RoomShapeOf(t.settings, t.room).Key() : 0;
    ApplyTargets();
}

void EffectsEngine::ApplyTargets() {
    const EffectTargets& t = targets_;
    const Settings& s = t.settings;
    Room* wanted = WantedRoom();
    for (auto& slot : rooms_) {
        Room* room = slot.Held();
        if (!room) continue;
        room->reverb.amount.target = room == wanted ? t.reverb * kReverbAtFull : 0;
        if (room == wanted) room->reverb.SetBrightness(SettingOr(s, kReverbHighCut, kRooms[t.room].highCutHz));
    }
    SmallEffects* small = small_.Held();
    if (!small) return;
    small->vocals.Set(SettingOf(s, kVocalsBand), SettingOf(s, kVocalsCut));
    small->vocals.amount.target = small->vocals.AmountFor(t.vocals);
    small->width.Set(SettingOf(s, kWidthMonoBass));
    small->width.amount.target = t.width;
    small->lofi.amount.target = t.lofi > 0 ? 1 : 0;
    if (t.lofi > 0) small->lofi.strength.target = t.lofi;
    small->lofi.level.target = t.level;
    auto share = [&](Setting which) { return SettingOf(s, which) / kSettingRanges[which].standard; };
    small->lofi.muffled.target = share(kLofiCutoff);
    small->lofi.wobble.target = share(kLofiWowFlutter);
    small->lofi.distortion.target = share(kLofiDrive);
    small->lofi.crackle.target = SettingOf(s, kLofiCrackle) / kSettingRanges[kLofiCrackle].highest;
    small->lofi.hiss.target = SettingOf(s, kLofiHiss) / kSettingRanges[kLofiHiss].highest;
    small->chorus.Set(SettingOf(s, kChorusRate), SettingOf(s, kChorusDepth));
    small->chorus.amount.target = t.chorus;
    small->flanger.Set(SettingOf(s, kFlangerRate), SettingOf(s, kFlangerDepth), SettingOf(s, kFlangerFeedback));
    small->flanger.amount.target = t.flanger;
    small->delay.amount.target = t.delay * kDelayAtFull;
    small->delay.Set(SettingOf(s, kDelayTime), SettingOf(s, kDelayFeedback), SettingOf(s, kDelayPingPong), SettingOf(s, kDelayTone));
    small->delay.SetBeat(t.beatSeconds);
    small->compressor.Set(SettingOf(s, kCompressorThreshold), SettingOf(s, kCompressorRatio), SettingOf(s, kCompressorAttack),
                          SettingOf(s, kCompressorRelease), SettingOf(s, kCompressorDetector));
    small->compressor.amount.target = t.compressor;
    small->eightD.Set(SettingOf(s, kEightDRate), SettingOf(s, kEightDSync), SettingOf(s, kEightDDepth));
    small->eightD.SetBeat(t.beatSeconds);
    small->eightD.amount.target = t.eightD;
    small->filter.Set(SettingOf(s, kFilterType), SettingOf(s, kFilterCutoff), SettingOf(s, kFilterResonance));
    small->filter.amount.target = t.filter;
    small->phaser.Set(SettingOf(s, kPhaserRate), SettingOf(s, kPhaserDepth), SettingOf(s, kPhaserFeedback), SettingOf(s, kPhaserStages),
                      SettingOf(s, kPhaserSpread));
    small->phaser.amount.target = t.phaser;
    // Without its room the sound is not louder yet: a room still on its way is left out until it is here.
    const float louderDb = LouderDb(t, wanted != nullptr, small->rate);
    small->output.target = louderDb == 0 ? 1 : powf(10, -louderDb / 20);
}

bool EffectsEngine::Process(float* sound, int frames, int channels) {
    const int rate = rate_;
    if (!IsSupported(rate) || channels < 1 || channels > kChannels) return false;
    const NoTinyNumbers noTinyNumbers;
    const bool hadSmall = small_.Held(), hadRoom = WantedRoom();
    small_.TakeArriving(rate);
    for (auto& slot : rooms_) slot.TakeArriving(rate);
    if (hadSmall != (small_.Held() != nullptr) || hadRoom != (WantedRoom() != nullptr)) ApplyTargets();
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
    for (auto& slot : rooms_) isAllBack &= slot.GiveBack();
    return !isAllBack;
}

bool EffectsEngine::ProcessBlock(Block x, int count) {
    SmallEffects& small = *small_.Held();
    bool isBusy = !small.output.IsAt(1) || !small.vocals.IsOff() || !small.width.IsOff() || !small.lofi.IsOff() ||
                  !small.chorus.IsOff() || !small.flanger.IsOff() || !small.delay.IsOff() || !small.compressor.IsOff() ||
                  !small.eightD.IsOff() || !small.filter.IsOff() || !small.phaser.IsOff();
    for (auto& slot : rooms_) isBusy |= slot.Held() && !slot.Held()->reverb.IsOff();
    if (!isBusy) return false;

    Stage::Run(small.compressor, count, x);  // first: it evens the song itself, not the echoes the others add
    Stage::Run(small.vocals, count, x);
    Stage::Run(small.width, count, x);
    Stage::Run(small.lofi, count, x);
    Stage::Run(small.chorus, count, x);
    Stage::Run(small.flanger, count, x);
    Stage::Run(small.phaser, count, x);
    Stage::Run(small.eightD, count, x);  // before the echoes and the reverb: the sound moves inside the room
    Stage::Run(small.delay, count, x);
    float beforeReverb[kChannels][kMaxBlock];
    memcpy(beforeReverb, x, sizeof(beforeReverb));
    // Room by room, so the sum is the same whichever slot a reverb is in.
    for (int room = 0; room < kRoomCount; room++)
        for (auto& slot : rooms_) {
            if (!slot.Held() || slot.Held()->reverb.shape.room != room) continue;
            Stage::Run(slot.Held()->reverb, count, x, Block(beforeReverb));
            if (slot.Held()->reverb.IsOff()) slot.GiveBack();
        }
    Stage::Run(small.filter, count, x);  // last: on the whole sound, its echoes and reverb too
    for (int i = 0; i < count; i++) {
        const float gain = small.output.Next();
        for (int c = 0; c < kChannels; c++) x[c][i] *= gain;
    }
    return true;
}

bool EffectsEngine::Prepare(int rate, bool isAnyOn, int roomInUse, const Settings& settings) {
    const bool isPossible = IsSupported(rate);
    bool isSettled = small_.Prepare(rate, isAnyOn && isPossible, [&] { return std::make_unique<SmallEffects>(rate); });
    // The reverb: the slot that holds or gets the wanted one, and every other slot empties.
    const bool isWanted = isPossible && roomInUse >= 0 && roomInUse < kRoomCount;
    const RoomShape shape = isWanted ? RoomShapeOf(settings, roomInUse) : RoomShape{};
    const uint64_t want = isWanted ? Handover<Room>::KeyOf(rate, shape.Key()) : 0;
    uint64_t held[kRoomSlots];
    std::unique_ptr<Room> waiting[kRoomSlots];
    int home = -1;
    for (int r = 0; r < kRoomSlots; r++) {
        rooms_[r].FreeLeaving();
        held[r] = rooms_[r].HeldKey();
        waiting[r] = rooms_[r].TakeWaiting();
        if (want != 0 && held[r] == want) home = r;
    }
    for (int r = 0; r < kRoomSlots && want != 0 && home < 0; r++)
        if (waiting[r] && Handover<Room>::KeyOf(*waiting[r]) == want && held[r] == 0) home = r;
    for (int r = 0; r < kRoomSlots && want != 0 && home < 0; r++)
        if (held[r] == 0) home = r;
    for (int r = 0; r < kRoomSlots; r++) {
        if (r != home) { isSettled &= held[r] == 0; continue; }
        if (held[r] == want) continue;
        const bool isReady = waiting[r] && Handover<Room>::KeyOf(*waiting[r]) == want;
        rooms_[r].Offer(isReady ? std::move(waiting[r]) : std::make_unique<Room>(rate, shape));
    }
    // Every slot still holds a reverb that fades out: build the wanted one when one is free.
    return isSettled && (want == 0 || home >= 0);
}
