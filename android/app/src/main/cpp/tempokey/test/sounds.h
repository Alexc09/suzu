// Made-up sounds for the comparison. Same numbers on every run (own random numbers, no clock).
#pragma once
#include <cmath>
#include <functional>
#include <string>
#include <vector>

struct Sound { std::string name; int rate; double seconds; std::function<double(double, unsigned&)> at; long extra; };

inline double noiseOf(unsigned& s) { s = s * 1103515245u + 12345u; return ((s >> 16) & 0x7fff) / 16384.0 - 1; }
const double kTau = 6.283185307179586;
inline double drum(double t, double period, unsigned& s) { return std::exp(-std::fmod(t, period) * 30) * noiseOf(s); }
inline double chord(double t, double root, bool minor) {
  return (std::sin(kTau * root * t) + std::sin(kTau * root * (minor ? 1.189207 : 1.259921) * t) + std::sin(kTau * root * 1.498307 * t)) / 3;
}
inline double song(double t, double period, unsigned& s) {
  static const double roots[] = {220, 174.614, 261.626, 195.998};
  int c = (int)(t / 2) % 4;
  return (0.4 * drum(t, period, s) + 0.25 * chord(t, roots[c], c == 0)) * (0.6 + 0.4 * std::sin(t / 7));
}
inline double clip(double v) { return v > 1 ? 1 : v < -1 ? -1 : v; }

inline std::vector<Sound> sounds(bool withLong) {
  auto steady = [](double period) { return [period](double t, unsigned& s) { return 0.7 * drum(t, period, s); }; };
  auto songAt = [](double period, double gain) { return [=](double t, unsigned& s) { return gain * song(t, period, s); }; };
  std::vector<Sound> v = {
      {"drums-120", 44100, 60, steady(0.5), 0},
      {"drums-87.3", 48000, 75, steady(60 / 87.3), 17},
      {"drums-174", 22050, 40, steady(60 / 174.0), 1},
      {"drums-drift", 44100, 150, [](double t, unsigned& s) { return 0.7 * std::exp(-std::fmod(t + 8 * std::sin(t / 40), 0.5) * 30) * noiseOf(s); }, 0},
      {"song-4min", 44100, 240, songAt(0.5, 1), 333},
      {"song-4min", 48000, 240, songAt(0.47, 1), 0},
      {"song-4min", 96000, 240, songAt(0.53, 1), 4095},
      {"song-90s", 88200, 90, songAt(0.61, 1), 0},
      {"song-90s", 192000, 90, songAt(0.42, 1), 5},
      {"song-90s", 32000, 90, songAt(0.55, 1), 2},
      {"song-90s", 22050, 90, songAt(0.37, 1), 0},
      {"song-90s", 176400, 90, songAt(0.5, 1), 0},
      {"song-90s", 8000, 90, songAt(0.5, 1), 0},
      {"song-soft", 44100, 60, songAt(0.5, 0.0008), 0},
      {"song-soft", 96000, 60, songAt(0.5, 0.0008), 0},
      {"song-loud", 44100, 60, songAt(0.45, 9), 0},                                               // far over full scale
      {"song-clipped", 48000, 60, [](double t, unsigned& s) { return clip(9 * song(t, 0.45, s)); }, 0},
      {"silent-start", 44100, 80, [](double t, unsigned& s) { return t < 25 ? 0 : song(t, 0.5, s); }, 0},
      {"silent-start", 48000, 80, [](double t, unsigned& s) { return t < 25 ? 0 : song(t, 0.5, s); }, 0},
      {"silence", 44100, 30, [](double, unsigned&) { return 0.0; }, 0},
      {"silence", 192000, 30, [](double, unsigned&) { return 0.0; }, 0},
      {"noise", 44100, 45, [](double, unsigned& s) { return 0.3 * noiseOf(s); }, 0},
      {"noise", 96000, 45, [](double, unsigned& s) { return 0.3 * noiseOf(s); }, 0},
      {"chords-only", 44100, 100, [](double t, unsigned&) { return 0.5 * chord(t, (int)(t / 3) % 2 ? 233.082 : 311.127, false); }, 0},
      {"chords-minor", 48000, 100, [](double t, unsigned&) { return 0.5 * chord(t, (int)(t / 3) % 2 ? 184.997 : 246.942, true); }, 0},
      {"20-s", 44100, 20, songAt(0.5, 1), 0},
      {"20-s", 48000, 20, songAt(0.5, 1), 0},
      // Lengths at the edges of the resampler's blocks of 4096.
      {"blocks-exact", 48000, 0, songAt(0.1, 1), 4096L * 300},
      {"blocks-plus-1", 48000, 0, songAt(0.1, 1), 4096L * 300 + 1},
      {"blocks-minus-1", 96000, 0, songAt(0.1, 1), 4096L * 300 - 1},
      {"one-block", 48000, 0, songAt(0.1, 1), 4096},
      {"tiny-1", 44100, 0, songAt(0.1, 1), 1},
      {"tiny-1", 48000, 0, songAt(0.1, 1), 1},
      {"tiny-1", 192000, 0, songAt(0.1, 1), 1},
      {"tiny-700", 48000, 0, songAt(0.1, 1), 700},
      {"tiny-1024", 44100, 0, songAt(0.1, 1), 1024},
      {"tiny-5000", 44100, 0, songAt(0.1, 1), 5000},
      {"one-s", 44100, 1, songAt(0.5, 1), 0},
      {"three-s", 96000, 3, songAt(0.5, 1), 0},
  };
  if (withLong) {
    v.push_back({"10-min", 44100, 600, songAt(0.5, 1), 0});
    v.push_back({"10-min", 48000, 600, songAt(0.52, 1), 0});
    v.push_back({"10-min", 96000, 600, songAt(0.48, 1), 0});
    v.push_back({"10-min", 192000, 600, songAt(0.5, 1), 0});
    v.push_back({"19-30-min", 44100, 1170, songAt(0.5, 1), 0});
    v.push_back({"19-30-min", 48000, 1170, songAt(0.5, 1), 0});
    v.push_back({"25-min", 44100, 1500, songAt(0.63, 1), 77});
    v.push_back({"25-min", 32000, 1500, songAt(0.44, 1), 0});
  }
  return v;
}

inline std::vector<float> make(const Sound& s) {
  std::vector<float> x((size_t)(s.rate * s.seconds) + s.extra);
  unsigned seed = 1;
  for (size_t i = 0; i < x.size(); i++) x[i] = (float)s.at((double)i / s.rate, seed);
  return x;
}
