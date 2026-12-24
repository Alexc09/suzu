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

}  // namespace

extern "C" const char* tempokey_error_message(void) { return g_error.c_str(); }

extern "C" int tempokey_detect(const float* samples, long n_samples, int sample_rate, tempokey_result* out) {
  return tempokey_detect_window(samples, n_samples, sample_rate, kLongS, out);
}

extern "C" int tempokey_detect_window(const float* samples, long n_samples, int sample_rate, double max_seconds,
                                      tempokey_result* out) {
  g_error.clear();
  if (!samples || !out || n_samples <= 0 || sample_rate <= 0) { g_error = "bad arguments"; return -1; }
  try {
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
    const std::vector<Real>& a44 = song.samples();

    essentia::standard::AlgorithmFactory& f = essentia::standard::AlgorithmFactory::instance();

    Real bpm = 0, conf = 0;
    std::vector<Real> ticks, estimates, intervals;
    {
      essentia::standard::Algorithm* r = f.create("RhythmExtractor2013", "method", "multifeature");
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
  } catch (const std::exception& e) {
    g_error = e.what();
    return -2;
  } catch (...) {
    g_error = "unknown error";
    return -3;
  }
}

// The network that the standard RhythmExtractor2013 builds inside, run step by step so it can be stopped.
extern "C" int tempokey_beats(const float* samples, long n_samples, int sample_rate, tempokey_progress on_progress,
                              void* context, float** beats, long* n_beats, char key[16]) {
  g_error.clear();
  if (!samples || !beats || !n_beats || !key || n_samples <= 0 || sample_rate <= 0) { g_error = "bad arguments"; return -1; }
  *beats = nullptr;
  *n_beats = 0;
  try {
    ensureInit();
    Song44100 song(sample_rate, n_samples);
    song.push(samples, n_samples);
    song.finish();
    const std::vector<Real>& a44 = song.samples();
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
  } catch (const std::exception& e) {
    g_error = e.what();
    return -2;
  } catch (...) {
    g_error = "unknown error";
    return -3;
  }
}

extern "C" void tempokey_free_beats(float* beats) { delete[] beats; }
