// probe values [long]        : every number of every made-up sound as raw bits, for a diff between two builds
// probe values-stream [long] : the same through the block-by-block interface (new code only)
// probe file <samples.f32> <rate>, probe file-stream ... : the same for one file of raw mono 32-bit floats
// ONLY=<number> does one of the made-up sounds, so that several can run side by side
// MIDDLE=1 cuts a longer song to its middle 10 minutes first, as the app does (the block-by-block modes always do)
// probe peak detect|beats|detect-stream|beats-stream <rate> <seconds> : highest number of bytes in use (operator new; the network's big buffers, not plain malloc)
//   and the time; the samples that the caller holds are counted apart
#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <malloc/malloc.h>
#include <new>
#include "sounds.h"
#include "tempokey.h"

static std::atomic<long> live{0}, peak{0};
static bool counting = false;
static void* get(size_t n) {
  void* p = malloc(n);
  if (!p) throw std::bad_alloc();
  if (counting) {
    long l = live += (long)malloc_size(p), o = peak;
    while (l > o && !peak.compare_exchange_weak(o, l)) {}
  }
  return p;
}
static void put(void* p) { if (p && counting) live -= (long)malloc_size(p); free(p); }
void* operator new(size_t n) { return get(n); }
void* operator new[](size_t n) { return get(n); }
void operator delete(void* p) noexcept { put(p); }
void operator delete[](void* p) noexcept { put(p); }
void operator delete(void* p, size_t) noexcept { put(p); }
void operator delete[](void* p, size_t) noexcept { put(p); }

static unsigned long long bits(double d) { unsigned long long u; memcpy(&u, &d, 8); return u; }
static unsigned fbits(float f) { unsigned u; memcpy(&u, &f, 4); return u; }

#ifdef STREAM
// Blocks of changing sizes, as decoders send them.
static tempokey_sound* fill(const float* x, long n, int rate, long expected) {
  tempokey_sound* s = tempokey_sound_new(rate, expected);
  static const long sizes[] = {1152, 1024, 4096, 1, 8192, 777, 2112, 20000};
  for (long at = 0, i = 0; s && at < n; i++) {
    long c = std::min(sizes[i % 8], n - at);
    if (tempokey_sound_push(s, x + at, c) != 0) { tempokey_sound_free(s); return nullptr; }
    at += c;
  }
  return s;
}
#endif

static int detect(bool stream, const std::vector<float>& x, int rate, tempokey_result* r) {
#ifdef STREAM
  if (stream) {
    // The app sends the middle 10 minutes only.
    long keep = 600L * rate, n = (long)x.size(), from = n > keep ? n / 2 - keep / 2 : 0;
    tempokey_sound* s = fill(x.data() + from, std::min(n, keep), rate, std::min(n, keep));
    int rc = s ? tempokey_sound_detect(s, r) : -9;
    tempokey_sound_free(s);
    return rc;
  }
#endif
  if (getenv("MIDDLE")) {
    long keep = 600L * rate, n = (long)x.size(), from = n > keep ? n / 2 - keep / 2 : 0;
    return tempokey_detect(x.data() + from, std::min(n, keep), rate, r);
  }
  return tempokey_detect(x.data(), (long)x.size(), rate, r);
}
static int beatsOf(bool stream, const std::vector<float>& x, int rate, float** b, long* n, char* key) {
#ifdef STREAM
  if (stream) {
    tempokey_sound* s = fill(x.data(), (long)x.size(), rate, (long)x.size() / 2);  // a wrong expected length
    int rc = s ? tempokey_sound_beats(s, nullptr, nullptr, b, n, key) : -9;
    tempokey_sound_free(s);
    return rc;
  }
#endif
  return tempokey_beats(x.data(), (long)x.size(), rate, nullptr, nullptr, b, n, key);
}

// Every number as raw bits, and the main ones readable.
static void printValues(bool stream, const std::string& name, std::vector<float> x, int rate) {
  tempokey_result r;
  memset(&r, 0, sizeof r);
  int rc = detect(stream, x, rate, &r);
  printf("%s %d Hz %ld samples\n  detect rc %d bpm %016llx conf %016llx key %s strength %016llx   (%.6f %.6f %.6f)\n", name.c_str(), rate,
         (long)x.size(), rc, bits(r.bpm), bits(r.bpm_confidence), r.key, bits(r.key_strength), r.bpm, r.bpm_confidence, r.key_strength);
  if (x.size() > 600L * rate) x.resize(600L * rate);  // the app never asks for the beats of more at once
  float* b = nullptr;
  long n = 0;
  char key[16] = "";
  rc = beatsOf(stream, x, rate, &b, &n, key);
  printf("  beats rc %d key %s n %ld:", rc, key, n);
  for (long i = 0; i < n; i++) printf(" %08x", fbits(b[i]));
  printf("\n");
  tempokey_free_beats(b);
  fflush(stdout);
}

static std::vector<float> readRaw(const char* path) {
  std::vector<float> x;
  FILE* f = fopen(path, "rb");
  if (!f) { perror(path); exit(2); }
  float block[65536];
  for (size_t n; (n = fread(block, sizeof(float), 65536, f)) > 0;) x.insert(x.end(), block, block + n);
  fclose(f);
  return x;
}

int main(int argc, char** argv) {
  std::string mode = argc > 1 ? argv[1] : "";
  bool isStream = mode.find("-stream") != std::string::npos;
#ifndef STREAM
  if (isStream) { fprintf(stderr, "this build has no block-by-block interface\n"); return 2; }
#endif
  if (mode.rfind("values", 0) == 0) {
    const int only = getenv("ONLY") ? atoi(getenv("ONLY")) : 0;
    int number = 0;
    for (const Sound& s : sounds(argc > 2)) {
      number++;
      if (!only || only == number) printValues(isStream, std::to_string(number) + " " + s.name, make(s), s.rate);
    }
    return 0;
  }
  if (mode.rfind("file", 0) == 0 && argc > 3) {
    printValues(isStream, "file", readRaw(argv[2]), atoi(argv[3]));
    return 0;
  }
  if (mode != "peak" || argc < 5) { fprintf(stderr, "see the top of probe.cpp\n"); return 2; }
  std::string what = argv[2];
  int rate = atoi(argv[3]);
  double seconds = atof(argv[4]);
  bool stream = what.find("-stream") != std::string::npos;
#ifndef STREAM
  if (stream) { fprintf(stderr, "this build has no block-by-block interface\n"); return 2; }
#endif
  Sound s{"song", rate, seconds, [](double t, unsigned& u) { return song(t, 0.5, u); }, 0};
  std::vector<float> x = make(s);
  tempokey_result r;
  std::vector<float> warm(x.begin(), x.begin() + rate);
  tempokey_detect(warm.data(), rate, rate, &r);
  counting = true;
  auto t0 = std::chrono::steady_clock::now();
  clock_t c0 = clock();
  int rc;
  if (what.rfind("detect", 0) == 0) {
    rc = detect(stream, x, rate, &r);
  } else {
    float* b = nullptr;
    long n = 0;
    char key[16] = "";
    rc = beatsOf(stream, x, rate, &b, &n, key);
    tempokey_free_beats(b);
  }
  double cpu = (clock() - c0) / (double)CLOCKS_PER_SEC;
  counting = false;
  printf("%s %d Hz %.0f s: peak %.0f MB, left %.2f MB, rc %d, cpu %.2f s\n", what.c_str(), rate, seconds, peak / 1048576., live / 1048576., rc, cpu);
}
