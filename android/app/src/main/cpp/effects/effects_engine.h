// The effects of one player, in the order compressor, vocals, width, lo-fi, chorus, flanger, phaser, 8D, delay, reverb,
// filter, and the loudness correction (README.md, Chain). Two threads use it:
//   audio  Start, SetTargets, Process: never wait. Only Start may allocate (a new sample rate, or a fresh start after a
//          change while paused); no sound passes then.
//   worker Prepare: builds what is needed while music plays, and frees what is not needed any more.
// Memory is held only for what is in use, in parts: the small effects, and each reverb (a room with its length, gap
// and size; another one is built and crossfaded). The worker hands a new part over in `arriving`; the audio thread gives
// back a part that has faded out in `leaving`.
#pragma once
#include <array>
#include <atomic>
#include <memory>
#include "compressor_stage.h"
#include "effect_stages.h"
#include "eight_d_stage.h"
#include "filter_stage.h"
#include "phaser_stage.h"
#include "loudness_correction.h"

// Shares from 0 (off) to 1; width from -1 (mono) over 0 (original) to 1.
struct EffectTargets {
    float vocals = 0, width = 0, lofi = 0, chorus = 0, flanger = 0, delay = 0, reverb = 0;
    int room = 0;
    float beatSeconds = kUsualBeatSeconds;  // of the sound as it arrives here, so after a change of speed
    float level = 1;           // the gain the sound already got (levelling, preamp)
    Settings settings = StandardSettings();  // each effect's own; NaN = standard
    float compressor = 0, eightD = 0, filter = 0, phaser = 0;  // added after the others, so older lists keep their places

    bool IsAnyOn() const {
        return vocals > 0 || width != 0 || lofi > 0 || chorus > 0 || flanger > 0 || delay > 0 || reverb > 0 || compressor > 0 || eightD > 0 ||
               filter > 0 || phaser > 0;
    }
    int RoomInUse() const { return reverb > 0 ? room : -1; }
};

// A part is built for one sample rate.
struct SmallEffects {
    const int rate;
    Vocals vocals; Width width; Lofi lofi; Chorus chorus; Flanger flanger; Delay delay;
    Compressor compressor; EightD eightD; Filter filter; Phaser phaser;
    Glide output;  // the loudness correction
    explicit SmallEffects(int hz)
        : rate(hz), vocals(hz), width(hz), lofi(hz), chorus(hz), flanger(hz), delay(hz), compressor(hz), eightD(hz), filter(hz), phaser(hz),
          output(hz) { output.JumpTo(1); }
    uint64_t Key() const { return 0; }

    // Calls visit(effect) for every effect, in no special order: the order of the sound is in ProcessBlock. It names every
    // member, so a new one does not compile until it is here.
    template <typename Visit>
    void ForEach(Visit visit) {
        auto& [rate_, vocals_, width_, lofi_, chorus_, flanger_, delay_, compressor_, eightD_, filter_, phaser_, output_] = *this;
        auto visitAll = [&](auto&... effects) { (visit(effects), ...); };
        visitAll(vocals_, width_, lofi_, chorus_, flanger_, delay_, compressor_, eightD_, filter_, phaser_);
    }
};
// One reverb, built for one room and its length, gap and size.
struct Room {
    const int rate;
    RoomReverb reverb;
    Room(int hz, const RoomShape& shape) : rate(hz), reverb(hz, shape) {}
    uint64_t Key() const { return reverb.shape.Key(); }
};
constexpr int kRoomSlots = 4;  // the reverb in use and up to three fading out

// One part's way between the threads. A part is known by its rate and Key() (what it was built for).
template <typename Part>
class Handover {
    std::atomic<Part*> arriving_{nullptr}, leaving_{nullptr};
    std::atomic<uint64_t> heldKey_{0};  // 0 = nothing held
    std::unique_ptr<Part> held_;  // the audio thread's
    void Hold(std::unique_ptr<Part> part) {
        held_ = std::move(part);
        heldKey_.store(held_ ? KeyOf(*held_) : 0, std::memory_order_release);
    }
  public:
    static uint64_t KeyOf(int rate, uint64_t key) { return uint64_t(rate) | key << 20; }  // rates fit in 20 bits
    static uint64_t KeyOf(const Part& part) { return KeyOf(part.rate, part.Key()); }
    ~Handover() { delete arriving_.load(); delete leaving_.load(); }

    // Audio thread.
    Part* Held() const { return held_.get(); }
    void TakeArriving(int rate) {
        if (held_ || arriving_.load(std::memory_order_relaxed) == nullptr) return;
        Hold(std::unique_ptr<Part>(arriving_.exchange(nullptr, std::memory_order_acquire)));
        if (held_ && held_->rate != rate) GiveBack();
    }
    // False when the worker has not collected the last one yet: try again later.
    bool GiveBack() {
        if (!held_) return true;
        if (leaving_.load(std::memory_order_acquire) != nullptr) return false;
        heldKey_.store(0, std::memory_order_release);
        leaving_.store(held_.release(), std::memory_order_release);
        return true;
    }
    // Audio thread, only where allocating is fine.
    void Put(std::unique_ptr<Part> part) { Hold(std::move(part)); }

    // Worker.
    uint64_t HeldKey() const { return heldKey_.load(std::memory_order_acquire); }
    void FreeLeaving() { delete leaving_.exchange(nullptr, std::memory_order_acquire); }
    std::unique_ptr<Part> TakeWaiting() { return std::unique_ptr<Part>(arriving_.exchange(nullptr, std::memory_order_acquire)); }
    void Offer(std::unique_ptr<Part> part) { arriving_.store(part.release(), std::memory_order_release); }
    // True when there is nothing left to do for this part.
    template <typename Build>
    bool Prepare(int rate, bool isNeeded, Build build) {
        FreeLeaving();
        const uint64_t heldKey = HeldKey();
        std::unique_ptr<Part> waiting = TakeWaiting();
        if (!isNeeded) return heldKey == 0;
        if (heldKey == KeyOf(rate, 0)) return true;
        if (!waiting || waiting->rate != rate) waiting = build();
        Offer(std::move(waiting));
        return true;
    }
};

class EffectsEngine {
    EffectTargets targets_;
    uint64_t wantedRoomKey_ = 0;  // of targets_; 0 = no reverb
    Handover<SmallEffects> small_;
    std::array<Handover<Room>, kRoomSlots> rooms_;
    int rate_ = 0;  // the audio thread's

  public:
    // Audio thread. isFresh: the sound before this is gone (a seek, another song picked), so its echoes go too and
    // everything starts at its target. Otherwise the music goes on (the next song, another speed) and so do the echoes.
    void Start(int rate, bool isFresh);
    void SetTargets(const EffectTargets& targets);
    // Changes interleaved sound in place. One channel hears the left side. False when nothing is on and the last fade is
    // done: then the sound was not touched, and the next calls can be left out.
    bool Process(float* sound, int frames, int channels);

    // Worker. rate is the playing song's, 0 before the first one (Start builds what that one needs). roomInUse: -1 for
    // no reverb; settings give its length, gap and size. Call it after each change and once more a moment later (the
    // audio thread may just have given back a part that is needed again), then until it says true: nothing is left to
    // build or free.
    bool Prepare(int rate, bool isAnyOn, int roomInUse, const Settings& settings = StandardSettings());

  private:
    void ApplyTargets();
    bool ProcessBlock(Block x, int count);
    Room* WantedRoom() const;
};
