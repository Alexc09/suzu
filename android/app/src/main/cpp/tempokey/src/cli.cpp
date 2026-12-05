// tempokey_cli: read raw mono float32 little-endian PCM from a file, print bpm/key as one TSV line.
// Usage: tempokey_cli <file.f32> <sampleRate> [repeat] [maxSeconds]   (maxSeconds 0 = whole input; default 600)
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include "tempokey.h"

int main(int argc, char** argv) {
  if (argc < 3) { std::fprintf(stderr, "usage: %s file.f32 sampleRate [repeat]\n", argv[0]); return 2; }
  FILE* fp = std::fopen(argv[1], "rb");
  if (!fp) { std::perror("open"); return 2; }
  std::vector<float> x;
  float buf[65536];
  size_t n;
  while ((n = std::fread(buf, sizeof(float), 65536, fp)) > 0) x.insert(x.end(), buf, buf + n);
  std::fclose(fp);
  int sr = std::atoi(argv[2]);
  int repeat = argc > 3 ? std::atoi(argv[3]) : 1;
  double maxSeconds = argc > 4 ? std::atof(argv[4]) : 600.0;
  tempokey_result r;
  for (int i = 0; i < repeat; i++) {
    auto t0 = std::chrono::steady_clock::now();
    int rc = tempokey_detect_window(x.data(), (long)x.size(), sr, maxSeconds, &r);
    double s = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
    if (rc != 0) { std::fprintf(stderr, "error %d: %s\n", rc, tempokey_error_message()); return 1; }
    std::printf("%.4f\t%.4f\t%s\t%.4f\t%.3f\t%.1f\n", r.bpm, r.bpm_confidence, r.key, r.key_strength, s,
                x.size() / (double)sr);
  }
  return 0;
}
