#include "tempokey.h"

#include <cstring>
#include <mutex>
#include <string>
#include <vector>

#include "essentia.h"
#include "algorithmfactory.h"
#include "scheduler/network.h"
#include "streaming/algorithms/vectorinput.h"
#include "streaming/algorithms/vectoroutput.h"

using essentia::Real;

namespace {

const double kTargetRate = 44100.0;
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

// MonoLoader's resampling: the streaming Resample (libsamplerate src_process, quality 1 = SINC_MEDIUM).
std::vector<Real> resampleLikeMonoLoader(const float* x, long n, int sr) {
  std::vector<Real> in(x, x + n);
  std::vector<Real> out;
  if (sr == (int)kTargetRate) return in;
  essentia::streaming::VectorInput<Real>* vin = new essentia::streaming::VectorInput<Real>(&in);
  essentia::streaming::Algorithm* rs = essentia::streaming::AlgorithmFactory::create(
      "Resample", "inputSampleRate", (Real)sr, "outputSampleRate", (Real)kTargetRate, "quality", 1);
  essentia::streaming::VectorOutput<Real>* vout = new essentia::streaming::VectorOutput<Real>(&out);
  *vin >> rs->input("signal");
  rs->output("signal") >> vout->input("data");
  essentia::scheduler::Network net(vin);   // owns and deletes the three algorithms
  net.run();
  return out;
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
    std::vector<Real> a44 = resampleLikeMonoLoader(samples, n_samples, sample_rate);

    // tag.py: dur = len(a16)/16000; if dur > 600, EasyLoader(startTime=dur/2-300, endTime=dur/2+300)
    // -> Trimmer at 44.1 kHz: index = (long long)(float(time) * 44100.f).
    double dur = (double)n_samples / sample_rate;
    if (max_seconds > 0 && dur > max_seconds) {
      long long s = (long long)((Real)(dur / 2 - max_seconds / 2) * (Real)kTargetRate);
      long long e = (long long)((Real)(dur / 2 + max_seconds / 2) * (Real)kTargetRate);
      if (e > (long long)a44.size()) e = a44.size();
      if (s < 0) s = 0;
      if (s > e) s = e;
      a44.resize(e);                          // in place: no second full-length copy
      a44.erase(a44.begin(), a44.begin() + s);
      a44.shrink_to_fit();
    }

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

    std::string key, scale;
    Real strength = 0;
    {
      essentia::standard::Algorithm* k = f.create("KeyExtractor", "profileType", "edma");
      k->input("audio").set(a44);
      k->output("key").set(key);
      k->output("scale").set(scale);
      k->output("strength").set(strength);
      try { k->compute(); } catch (...) { delete k; throw; }
      delete k;
    }

    out->bpm = bpm;
    out->bpm_confidence = conf;
    std::string ks = key + " " + scale;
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
