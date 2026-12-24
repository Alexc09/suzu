// One song at 44.1 kHz, filled block by block: resampled like Essentia's MonoLoader does it (the streaming Resample,
// libsamplerate src_process, quality 1 = SINC_MEDIUM). Holds only the wanted part of the song, once.
#pragma once
#include <algorithm>
#include <cmath>
#include <limits>
#include <memory>
#include <vector>

#include "algorithmfactory.h"
#include "scheduler/network.h"
#include "streaming/streamingalgorithm.h"

namespace tempokey {

using essentia::Real;

const int kTargetRate = 44100;

// A sample beyond this (full scale is 1) or that is no number at all comes from a damaged file and counts as silence:
// it would become NaN in the spectrum, and Essentia's PeakDetection never ends with a NaN.
const Real kLoudestSample = 1e6f;

inline void append(std::vector<Real>* to, const Real* x, long long n) {
  const size_t before = to->size();
  to->insert(to->end(), x, x + n);
  std::replace_if(to->begin() + before, to->end(), [](Real v) { return !(std::fabs(v) <= kLoudestSample); }, Real(0));
}

// What to keep of the song, in samples at 44.1 kHz: [from, to).
struct Part {
  long long from = 0;
  long long to = std::numeric_limits<long long>::max();
};

// Gives Resample one block at a time.
class BlockSource : public essentia::streaming::Algorithm {
 public:
  // Resample asks for this many at once. The same blocks as from one vector with the whole song give the same bits.
  static const int kBlock = 4096;

  BlockSource() {
    setName("BlockSource");
    declareOutput(_output, kBlock, "data", "the samples of the block");
  }
  void declareParameters() {}

  // size is kBlock for all but the last block.
  void next(const Real* block, int size, bool last) {
    _block = block;
    _size = size;
    _last = last;
  }

  bool shouldStop() const { return _done; }

  essentia::streaming::AlgorithmStatus process() {
    if (_done) return essentia::streaming::PASS;
    _output.setAcquireSize(_size);
    _output.setReleaseSize(_size);
    if (acquireData() != essentia::streaming::OK) throw essentia::EssentiaException("BlockSource: output buffer full");
    std::copy(_block, _block + _size, (Real*)_output.getFirstToken());
    releaseData();
    _done = _last;
    return essentia::streaming::OK;
  }

 private:
  essentia::streaming::Source<Real> _output;
  const Real* _block = nullptr;
  int _size = 0;
  bool _last = false, _done = false;
};

// Appends the wanted part of what passes by to a vector.
class PartKeeper {
 public:
  PartKeeper(std::vector<Real>* kept, Part part) : _kept(kept), _part(part) {}
  void take(const Real* x, long long n) {
    const long long from = std::max(_part.from - _seen, 0LL), to = std::min(_part.to - _seen, n);
    if (from < to) append(_kept, x + from, to - from);
    _seen += n;
  }

 private:
  std::vector<Real>* _kept;
  Part _part;
  long long _seen = 0;
};

class PartSink : public essentia::streaming::Algorithm {
 public:
  explicit PartSink(PartKeeper* keeper) : _keeper(keeper) {
    setName("PartSink");
    declareInput(_data, 1, "data", "the resampled samples");
  }
  void declareParameters() {}

  essentia::streaming::AlgorithmStatus process() {
    const int n = std::max(1, std::min(_data.available(), _data.buffer().bufferInfo().maxContiguousElements));
    if (!_data.acquire(n)) return essentia::streaming::NO_INPUT;
    _keeper->take(&_data.firstToken(), n);
    _data.release(n);
    return essentia::streaming::OK;
  }

 private:
  essentia::streaming::Sink<Real> _data;
  PartKeeper* _keeper;
};

class Song44100 {
 public:
  // expected: how many samples at `rate` will come; the memory for them is taken here, at once.
  Song44100(int rate, long long expected, Part part = Part()) : _keeper(&_samples, part) {
    const long long whole = rate == kTargetRate ? expected : (long long)((double)expected * kTargetRate / rate) + BlockSource::kBlock;
    _samples.reserve((size_t)std::max(0LL, std::min(whole, part.to) - part.from));
    if (rate == kTargetRate) return;
    _held.reserve(BlockSource::kBlock);
    _source = new BlockSource();
    essentia::streaming::Algorithm* resample = essentia::streaming::AlgorithmFactory::create(
        "Resample", "inputSampleRate", (Real)rate, "outputSampleRate", (Real)kTargetRate, "quality", 1);
    PartSink* sink = new PartSink(&_keeper);
    _source->output("data") >> resample->input("signal");
    resample->output("signal") >> sink->input("data");
    _network.reset(new essentia::scheduler::Network(_source));  // owns and deletes the three algorithms
    _network->runPrepare();
  }
  Song44100(const Song44100&) = delete;
  Song44100& operator=(const Song44100&) = delete;

  void push(const float* x, long long n) {
    if (!_network) {
      _keeper.take(x, n);
      return;
    }
    // The newest block waits here until more comes: Resample must be told with the last block that it is the last.
    while (n > 0) {
      if (_held.size() == BlockSource::kBlock) send(false);
      const long long some = std::min(n, (long long)(BlockSource::kBlock - _held.size()));
      append(&_held, x, some);
      x += some;
      n -= some;
    }
  }

  // The end of the song; nothing can be pushed after it.
  void finish() {
    if (_network && !_held.empty()) send(true);
    _network.reset();
  }

  const std::vector<Real>& samples() const { return _samples; }

 private:
  void send(bool last) {
    _source->next(_held.data(), (int)_held.size(), last);
    _network->runStep();
    _held.clear();
  }

  std::vector<Real> _samples;
  PartKeeper _keeper;
  std::vector<Real> _held;
  BlockSource* _source = nullptr;  // belongs to _network
  std::unique_ptr<essentia::scheduler::Network> _network;
};

}  // namespace tempokey
