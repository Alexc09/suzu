// The effects of one player, in the order vocals, width, lo-fi, chorus, flanger, delay, reverb, and the loudness
// correction. Two threads use it:
//   audio  Start, SetTargets, Process: never wait. Only Start may allocate (a new sample rate, or a fresh start after a
//          change while paused); no sound passes then.
//   worker Prepare: builds what is needed while music plays, and frees what is not needed any more.
// Memory is held only for what is in use, in parts: the six small effects, and each room of the reverb. The worker
// hands a new part over in `arriving`; the audio thread gives back a part that has faded out in `leaving`.
#pragma once
#include <array>
#include <atomic>
#include <memory>
#include "effect_stages.h"
#include "loudness_correction.h"

// Shares from 0 (off) to 1; width from -1 (mono) over 0 (original) to 1.
struct EffectTargets {
    float vocals = 0, width = 0, lofi = 0, chorus = 0, flanger = 0, delay = 0, reverb = 0;
    int room = 0;
    float beatSeconds = kUsualBeatSeconds;  // of the sound as it arrives here, so after a change of speed
    float level = 1;           // the gain the sound already got (levelling, preamp)

    bool IsAnyOn() const { return vocals > 0 || width != 0 || lofi > 0 || chorus > 0 || flanger > 0 || delay > 0 || reverb > 0; }
    int RoomInUse() const { return reverb > 0 ? room : -1; }
};

// A part is built for one sample rate.
struct SmallEffects {
    const int rate;
    Vocals vocals; Width width; Lofi lofi; Chorus chorus; Flanger flanger; Delay delay;
    Glide output;  // the loudness correction
    explicit SmallEffects(int hz)
        : rate(hz), vocals(hz), width(hz), lofi(hz), chorus(hz), flanger(hz), delay(hz), output(hz) { output.JumpTo(1); }
};
struct Room {
    const int rate;
    RoomReverb reverb;
    Room(int hz, int room) : rate(hz), reverb(hz, room) {}
};

// One part's way between the threads.
template <typename Part>
class Handover {
    std::atomic<Part*> arriving_{nullptr}, leaving_{nullptr};
    std::atomic<int> heldRate_{0};
    std::unique_ptr<Part> held_;  // the audio thread's
  public:
    ~Handover() { delete arriving_.load(); delete leaving_.load(); }

    // Audio thread.
    Part* Held() const { return held_.get(); }
    void TakeArriving(int rate) {
        if (held_ || arriving_.load(std::memory_order_relaxed) == nullptr) return;
        held_.reset(arriving_.exchange(nullptr, std::memory_order_acquire));
        if (held_) heldRate_.store(held_->rate, std::memory_order_release);
        if (held_ && held_->rate != rate) GiveBack();
    }
    // False when the worker has not collected the last one yet: try again later.
    bool GiveBack() {
        if (!held_) return true;
        if (leaving_.load(std::memory_order_acquire) != nullptr) return false;
        heldRate_.store(0, std::memory_order_release);
        leaving_.store(held_.release(), std::memory_order_release);
        return true;
    }
    // Audio thread, only where allocating is fine.
    void Put(std::unique_ptr<Part> part) {
        held_ = std::move(part);
        heldRate_.store(held_ ? held_->rate : 0, std::memory_order_release);
    }

    // Worker. True when there is nothing left to do for this part.
    template <typename Build>
    bool Prepare(int rate, bool isNeeded, Build build) {
        delete leaving_.exchange(nullptr, std::memory_order_acquire);
        const bool isHeld = heldRate_.load(std::memory_order_acquire) != 0;
        const bool isHeldRight = isHeld && heldRate_.load(std::memory_order_acquire) == rate;
        std::unique_ptr<Part> waiting(arriving_.exchange(nullptr, std::memory_order_acquire));
        if (!isNeeded) return !isHeld;
        if (isHeldRight) return true;
        if (!waiting || waiting->rate != rate) waiting = build();
        arriving_.store(waiting.release(), std::memory_order_release);
        return true;
    }
};

class EffectsEngine {
    EffectTargets targets_;
    Handover<SmallEffects> small_;
    std::array<Handover<Room>, kRoomCount> rooms_;
    int rate_ = 0;  // the audio thread's

  public:
    // Audio thread. isFresh: the sound before this is gone (a seek, another song picked), so its echoes go too and
    // everything starts at its target. Otherwise the music goes on (the next song, another speed) and so do the echoes.
    void Start(int rate, bool isFresh);
    void SetTargets(const EffectTargets& targets);
    // Changes interleaved sound in place. One channel hears the left side. False when nothing is on and the last fade is
    // done: then the sound was not touched, and the next calls can be left out.
    bool Process(float* sound, int frames, int channels);

    // Worker. rate is the playing song's, 0 before the first one (Start builds what that one needs). Call it after each
    // change and once more a moment later (the audio thread may just have given back a part that is needed again), then
    // until it says true: nothing is left to build or free.
    bool Prepare(int rate, bool isAnyOn, int roomInUse);

  private:
    void ApplyTargets();
    bool ProcessBlock(Block x, int count);
};
