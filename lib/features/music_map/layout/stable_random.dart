/// Chance that gives the same answer in every run and on every phone: Dart's own `hashCode` and
/// `Random` make no such promise, and the map must look the same each time it opens.
library;

const _mask32 = 0xFFFFFFFF;
const _range32 = 4294967296;

/// FNV-1a over UTF-16 code units, 32 bits.
int stableHash(String text) {
  const offset = 2166136261;
  const prime = 16777619;
  var hash = offset;
  for (final unit in text.codeUnits) {
    hash = ((hash ^ unit) * prime) & _mask32;
  }
  return hash;
}

/// The Mulberry32 generator: the same [seed] always gives the same row of numbers.
class SeededRandom {
  SeededRandom(int seed) : _state = seed & _mask32;

  int _state;

  /// The next number, from 0 up to but not including 1.
  double next() {
    _state = (_state + 0x6D2B79F5) & _mask32;
    var t = ((_state ^ (_state >> 15)) * (_state | 1)) & _mask32;
    t = ((t + (((t ^ (t >> 7)) * (t | 61)) & _mask32)) & _mask32) ^ t;
    return (t ^ (t >> 14)) / _range32;
  }

  /// The next number between −0.5 and 0.5.
  double nextCentred() => next() - 0.5;
}
