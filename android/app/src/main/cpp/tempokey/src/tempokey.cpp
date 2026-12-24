#include "tempokey.h"

#include <algorithm>
#include <cstring>
#include <mutex>
#include <string>
#include <vector>

#include "essentia.h"
#include "algorithmfactory.h"
#include "algorithms/rhythm/rhythmextractor2013.h"
#include "scheduler/network.h"
#include "song_44100.h"
#include "streaming/algorithms/vectorinput.h"
#include "streaming/algorithms/poolstorage.h"

using essentia::Real;
using tempokey::kTargetRate;
using tempokey::Part;
using tempokey::Song44100;

namespace {

const double kLongS = 600.0;  // tag.py LONG_S: longer audio uses only the middle 600 s

thread_local std::string g_error;  // per-thread, so calls never share state

void ensureInit() {
  static std::once_flag once;
  std::call_once(once, [] {
    essentia::init();                         // fills the (read-only afterwards) algorithm registry
    essentia::infoLevelActive = false;
    essentia::warningLevelActive = false;
  });
}

// KeyExtractor with the tagger's profile: "Eb major".
std::string keyOf(const std::vector<Real>& a44, Real* strength) {
  std::string key, scale;
  essentia::standard::Algorithm* k =
      essentia::standard::AlgorithmFactory::instance().create("KeyExtractor", "profileType", "edma");
  k->input("audio").set(a44);
  k->output("key").set(key);
  k->output("scale").set(scale);
  k->output("strength").set(*strength);
  try { k->compute(); } catch (...) { delete k; throw; }
  delete k;
  return key + " " + scale;
}

int badArguments() {
  g_error = "bad arguments";
  return -1;
}

// The work's own code, or a negative one with a message when it throws.
template <typename Work>
int guarded(Work work) {
  try {
    return work();
  } catch (const std::exception& e) {
    g_error = e.what();
    return -2;
  } catch (...) {
    g_error = "unknown error";
    return -3;
  }
}

int bpmAndKeyOf(const std::vector<Real>& a44, tempokey_result* out) {
  Real bpm = 0, conf = 0;
  std::vector<Real> ticks, estimates, intervals;
  {
    essentia::standard::Algorithm* r =
        essentia::standard::AlgorithmFactory::instance().create("RhythmExtractor2013", "method", "multifeature");
    r->input("signal").set(a44);
    r->output("bpm").set(bpm);
    r->output("ticks").set(ticks);
    r->output("confidence").set(conf);
    r->output("estimates").set(estimates);
    r->output("bpmIntervals").set(intervals);
    try { r->compute(); } catch (...) { delete r; throw; }
    delete r;
  }

  Real strength = 0;
  std::string ks = keyOf(a44, &strength);

  out->bpm = bpm;
  out->bpm_confidence = conf;
  std::strncpy(out->key, ks.c_str(), sizeof(out->key) - 1);
  out->key[sizeof(out->key) - 1] = '\0';
  out->key_strength = strength;
  return 0;
}

// The network that the standard RhythmExtractor2013 builds inside, run step by step so it can be stopped.
int beatsAndKeyOf(const std::vector<Real>& a44, tempokey_progress on_progress, void* context, float** beats, long* n_beats,
                  char key[16]) {
  std::vector<Real> ticks;
  {
    essentia::Pool pool;
    auto* in = new essentia::streaming::VectorInput<Real>(&a44);
    essentia::streaming::Algorithm* r =
        essentia::streaming::AlgorithmFactory::create("RhythmExtractor2013", "method", "multifeature");
    static_cast<essentia::streaming::RhythmExtractor2013*>(r)->shareSignal(&a44);
    *in >> r->input("signal");
    r->output("ticks") >> essentia::streaming::PoolConnector(pool, "ticks");
    for (const char* name : {"confidence", "bpm", "estimates", "bpmIntervals"}) r->output(name) >> essentia::streaming::PoolConnector(pool, name);
    essentia::scheduler::Network net(in);  // owns and deletes the algorithms
    // One step of the network reads one block of the input.
    const long steps = (long)(a44.size() / in->output("data").acquireSize()) + 1;
    const long every = steps / 200 + 1;
    net.runPrepare();
    for (long step = 0; net.runStep(); step++) {
      if (on_progress && step % every == 0 && !on_progress(context, std::min(1.f, (float)step / steps))) return 1;
    }
    if (pool.contains<std::vector<Real> >("ticks")) ticks = pool.value<std::vector<Real> >("ticks");
  }
  if (on_progress && !on_progress(context, 1.f)) return 1;
  Real strength = 0;
  std::string ks = keyOf(a44, &strength);
  std::strncpy(key, ks.c_str(), 15);
  key[15] = '\0';
  if (!ticks.empty()) {
    *beats = new float[ticks.size()];
    std::copy(ticks.begin(), ticks.end(), *beats);
    *n_beats = (long)ticks.size();
  }
  return 0;
}

}  // namespace

extern "C" const char* tempokey_error_message(void) { return g_error.c_str(); }

extern "C" int tempokey_detect(const float* samples, long n_samples, int sample_rate, tempokey_result* out) {
  return tempokey_detect_window(samples, n_samples, sample_rate, kLongS, out);
}

extern "C" int tempokey_detect_window(const float* samples, long n_samples, int sample_rate, double max_seconds,
                                      tempokey_result* out) {
  g_error.clear();
  if (!samples || !out || n_samples <= 0 || sample_rate <= 0) return badArguments();
  return guarded([&] {
    ensureInit();
    // tag.py: dur = len(a16)/16000; if dur > 600, EasyLoader(startTime=dur/2-300, endTime=dur/2+300)
    // -> Trimmer at 44.1 kHz: index = (long long)(float(time) * 44100.f).
    Part part;
    double dur = (double)n_samples / sample_rate;
    if (max_seconds > 0 && dur > max_seconds) {
      part.from = std::max(0LL, (long long)((Real)(dur / 2 - max_seconds / 2) * (Real)kTargetRate));
      part.to = (long long)((Real)(dur / 2 + max_seconds / 2) * (Real)kTargetRate);
    }
    Song44100 song(sample_rate, n_samples, part);
    song.push(samples, n_samples);
    song.finish();
    return bpmAndKeyOf(song.samples(), out);
  });
}

extern "C" int tempokey_beats(const float* samples, long n_samples, int sample_rate, tempokey_progress on_progress,
                              void* context, float** beats, long* n_beats, char key[16]) {
  g_error.clear();
  if (!samples || !beats || !n_beats || !key || n_samples <= 0 || sample_rate <= 0) return badArguments();
  *beats = nullptr;
  *n_beats = 0;
  return guarded([&] {
    ensureInit();
    Song44100 song(sample_rate, n_samples);
    song.push(samples, n_samples);
    song.finish();
    return beatsAndKeyOf(song.samples(), on_progress, context, beats, n_beats, key);
  });
}

struct tempokey_sound {
  tempokey_sound(int rate, long expected) : song(rate, expected) {}
  Song44100 song;
  bool ended = false;
  bool broken = false;  // a block could not be added: the song has a hole, so it gives no answers
};

namespace {

// Runs the work on the whole sound; from here on it takes no more blocks.
template <typename Work>
int onWhole(tempokey_sound* sound, Work work) {
  if (sound->broken) { g_error = "a block of the sound is missing"; return -2; }
  return guarded([&] {
    if (!sound->ended) {
      sound->ended = true;
      sound->broken = true;  // stays so when the rest does not fit
      sound->song.finish();
      sound->broken = false;
    }
    return work(sound->song.samples());
  });
}

}  // namespace

extern "C" tempokey_sound* tempokey_sound_new(int sample_rate, long expected_samples) {
  g_error.clear();
  if (sample_rate <= 0) { badArguments(); return nullptr; }
  tempokey_sound* sound = nullptr;
  guarded([&] {
    ensureInit();
    sound = new tempokey_sound(sample_rate, std::max(0L, expected_samples));
    return 0;
  });
  return sound;
}

extern "C" int tempokey_sound_push(tempokey_sound* sound, const float* samples, long n_samples) {
  g_error.clear();
  if (!sound || n_samples < 0 || (!samples && n_samples > 0) || sound->ended) return badArguments();
  if (sound->broken) { g_error = "a block of the sound is missing"; return -2; }
  const int rc = guarded([&] {
    sound->song.push(samples, n_samples);
    return 0;
  });
  sound->broken = rc != 0;
  return rc;
}

extern "C" int tempokey_sound_detect(tempokey_sound* sound, tempokey_result* out) {
  g_error.clear();
  if (!sound || !out) return badArguments();
  return onWhole(sound, [&](const std::vector<Real>& a44) { return bpmAndKeyOf(a44, out); });
}

extern "C" int tempokey_sound_beats(tempokey_sound* sound, tempokey_progress on_progress, void* context, float** beats,
                                    long* n_beats, char key[16]) {
  g_error.clear();
  if (!sound || !beats || !n_beats || !key) return badArguments();
  *beats = nullptr;
  *n_beats = 0;
  return onWhole(sound, [&](const std::vector<Real>& a44) { return beatsAndKeyOf(a44, on_progress, context, beats, n_beats, key); });
}

extern "C" void tempokey_sound_free(tempokey_sound* sound) { delete sound; }

extern "C" void tempokey_free_beats(float* beats) { delete[] beats; }
