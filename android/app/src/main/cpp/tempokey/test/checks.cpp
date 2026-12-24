// Two calls at once on two threads, a stopped call and a failed call each followed by a normal one.
// Samples that are not numbers. Every normal answer must be bit for bit the one of a call on its own. Prints "all checks passed" and returns 0.
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <limits>
#include <new>
#include <string>
#include <sys/time.h>
#include <thread>
#include <unistd.h>
#include "sounds.h"
#include "tempokey.h"

// Lets the n-th big block that this thread asks for fail; -1: none.
static const size_t kBig = 1 << 18;
static thread_local int bigUntilFailure = -1;
void* operator new(size_t n) {
  if (n >= kBig && bigUntilFailure > 0 && --bigUntilFailure == 0) throw std::bad_alloc();
  if (void* p = malloc(n)) return p;
  throw std::bad_alloc();
}
void operator delete(void* p) noexcept { free(p); }
void operator delete(void* p, size_t) noexcept { free(p); }

static const int kTimeLimitS = 60;  // the checks inside take about 3 s

static int failures = 0;
static void check(bool ok, const char* what) {
  printf("%s  %s\n", ok ? "ok    " : "FAILED", what);
  if (!ok) failures++;
}

// Every number of a call as raw bytes.
template <typename T>
static void add(std::string& s, const T& v) { s.append((const char*)&v, sizeof v); }
static std::string detect(const std::vector<float>& x, int rate) {
  tempokey_result r;
  memset(&r, 0, sizeof r);
  std::string s;
  add(s, tempokey_detect(x.data(), (long)x.size(), rate, &r));
  add(s, r.bpm); add(s, r.bpm_confidence); add(s, r.key_strength);
  return s + r.key;
}
static std::string beats(const std::vector<float>& x, int rate) {
  float* b = nullptr;
  long n = 0;
  char key[16] = "";
  std::string s;
  add(s, tempokey_beats(x.data(), (long)x.size(), rate, nullptr, nullptr, &b, &n, key));
  s.append((const char*)b, n * sizeof(float));
  tempokey_free_beats(b);
  return s + key;
}

#ifdef STREAM
static tempokey_sound* fill(const std::vector<float>& x, int rate, size_t block) {
  tempokey_sound* s = tempokey_sound_new(rate, (long)x.size());
  for (size_t at = 0; s && at < x.size(); at += block) {
    if (tempokey_sound_push(s, x.data() + at, (long)std::min(block, x.size() - at)) != 0) { tempokey_sound_free(s); return nullptr; }
  }
  return s;
}
static std::string detect(tempokey_sound* sound) {
  tempokey_result r;
  memset(&r, 0, sizeof r);
  std::string s;
  add(s, tempokey_sound_detect(sound, &r));
  add(s, r.bpm); add(s, r.bpm_confidence); add(s, r.key_strength);
  return s + r.key;
}
static std::string beats(tempokey_sound* sound, tempokey_progress progress = nullptr) {
  float* b = nullptr;
  long n = 0;
  char key[16] = "";
  std::string s;
  add(s, tempokey_sound_beats(sound, progress, nullptr, &b, &n, key));
  s.append((const char*)b, n * sizeof(float));
  tempokey_free_beats(b);
  return s + key;
}
#endif

// Ends the program when the work until the next call takes more than this many seconds of processor time; 0: no limit.
static void limitTime(int seconds) {
  signal(SIGPROF, [](int) {
    static const char text[] = "FAILED  the time is up: a call does not come back\n";
    (void)!write(1, text, sizeof text - 1);
    _exit(1);
  });
  itimerval t{};
  t.it_value.tv_sec = seconds;
  setitimer(ITIMER_PROF, &t, nullptr);
}

// The sound with a few single samples, a stretch and the last sample replaced.
static std::vector<float> with(std::vector<float> x, float value) {
  for (size_t i = 1000; i < x.size(); i += 300007) x[i] = value;
  std::fill(x.begin() + x.size() / 2, x.begin() + x.size() / 2 + 9000, value);
  x.back() = value;
  return x;
}

static int stopHalfway(void*, float done) { return done < 0.5f; }
static int stopAtEnd(void*, float done) { return done < 1; }

int main() {
  setvbuf(stdout, nullptr, _IOLBF, 0);
  Sound one{"one", 44100, 40, [](double t, unsigned& s) { return song(t, 0.5, s); }, 0};
  Sound two{"two", 48000, 50, [](double t, unsigned& s) { return song(t, 0.41, s); }, 7};
  const std::vector<float> a = make(one), b = make(two);
  const std::string detectA = detect(a, one.rate), detectB = detect(b, two.rate);
  const std::string beatsA = beats(a, one.rate), beatsB = beats(b, two.rate);
  check(detectA != detectB && beatsA != beatsB, "the two sounds have different answers");

  for (int round = 0; round < 3; round++) {
    std::string r[4];
    std::thread t1([&] { r[0] = detect(a, one.rate); r[1] = beats(a, one.rate); });
    std::thread t2([&] { r[2] = beats(b, two.rate); r[3] = detect(b, two.rate); });
    t1.join();
    t2.join();
    check(r[0] == detectA && r[1] == beatsA && r[2] == beatsB && r[3] == detectB, "two calls at once");
  }

  for (tempokey_progress stop : {stopHalfway, stopAtEnd}) {
    float* found = nullptr;
    long n = 0;
    char key[16] = "";
    int rc = tempokey_beats(b.data(), (long)b.size(), two.rate, stop, nullptr, &found, &n, key);
    check(rc == 1 && !found && n == 0, "a stopped call gives no beats");
    check(beats(a, one.rate) == beatsA && detect(b, two.rate) == detectB, "normal calls after it");
  }

  // One sample at 192 kHz leaves nothing at 44.1 kHz: Essentia throws, before the beat tracker has any signal.
  tempokey_result r;
  check(tempokey_detect(a.data(), 1, 192000, &r) == -2 && *tempokey_error_message(), "too short a sound fails with a message");
  check(detect(a, one.rate) == detectA && beats(b, two.rate) == beatsB, "normal calls after it");

  // No memory at each of the big blocks in turn: in the resampler, in the beat tracker, in the key.
  int failed = 0;
  bool clean = true;
  for (int at = 1; at < 100; at++) {
    bigUntilFailure = at;
    const std::string answer = at % 2 ? detect(b, two.rate) : beats(b, two.rate);
    const bool ranOut = bigUntilFailure <= 0;
    bigUntilFailure = -1;
    if (!ranOut) break;  // fewer big blocks than this
    int rc;
    memcpy(&rc, answer.data(), sizeof rc);
    clean = clean && rc == -2;
    failed++;
    if (at % 5 == 1) clean = clean && detect(a, one.rate) == detectA && beats(b, two.rate) == beatsB;
  }
  printf("        %d big blocks\n", failed);
  check(failed > 2 && clean, "no memory: the call fails with a code, and normal calls after it");
  check(detect(a, one.rate) == detectA && beats(b, two.rate) == beatsB, "normal calls after all of them");

  // Such samples count as silence. (They once made the key detection loop for ever.)
  const float inf = std::numeric_limits<float>::infinity(), nan = std::numeric_limits<float>::quiet_NaN();
  const float most = std::numeric_limits<float>::max();
  const std::vector<float> quietA = with(a, 0), quietB = with(b, 0);
  const std::string detectQuietA = detect(quietA, one.rate), beatsQuietA = beats(quietA, one.rate);
  const std::string detectQuietB = detect(quietB, two.rate), beatsQuietB = beats(quietB, two.rate);
  for (float bad : {nan, inf, -inf, most, -most}) {
    limitTime(kTimeLimitS);
    const std::vector<float> badA = with(a, bad), badB = with(b, bad);
    printf("        %g:\n", bad);
    check(detect(badA, one.rate) == detectQuietA && beats(badA, one.rate) == beatsQuietA, "broken samples at 44.1 kHz are silence");
    check(detect(badB, two.rate) == detectQuietB && beats(badB, two.rate) == beatsQuietB, "broken samples at 48 kHz are silence");
#ifdef STREAM
    tempokey_sound* s = fill(badB, two.rate, 1152);
    check(detect(s) == detectQuietB && beats(s) == beatsQuietB, "in blocks: broken samples are silence");
    tempokey_sound_free(s);
#endif
  }
  limitTime(kTimeLimitS);
  const std::vector<float> loud = with(b, 9e5f);  // just not broken yet
  int loudRc;
  memcpy(&loudRc, detect(loud, two.rate).data(), sizeof loudRc);
  check(loudRc == 0 && !beats(loud, two.rate).empty(), "the loudest samples that are kept: the calls come back");
  limitTime(0);

#ifdef STREAM
  for (int round = 0; round < 2; round++) {
    std::string r[4];
    std::thread t1([&] { tempokey_sound* s = fill(a, one.rate, 1152); r[0] = detect(s); r[1] = beats(s); tempokey_sound_free(s); });
    std::thread t2([&] { tempokey_sound* s = fill(b, two.rate, 5000); r[2] = beats(s); r[3] = detect(s); tempokey_sound_free(s); });
    t1.join();
    t2.join();
    check(r[0] == detectA && r[1] == beatsA && r[2] == beatsB && r[3] == detectB, "in blocks: two sounds at once, detect and beats of the same sound");
  }
  tempokey_sound* sound = fill(b, two.rate, 4096);
  int stopped;
  memcpy(&stopped, beats(sound, stopHalfway).data(), sizeof stopped);
  check(stopped == 1 && beats(sound) == beatsB, "in blocks: stopped, then asked again");
  check(tempokey_sound_push(sound, b.data(), 10) == -1 && detect(sound) == detectB, "in blocks: no more samples after an answer");
  tempokey_sound_free(sound);
  sound = tempokey_sound_new(two.rate, 1000000);
  tempokey_sound_push(sound, b.data(), 30000);
  tempokey_sound_free(sound);
  tempokey_sound_free(nullptr);
  check(!tempokey_sound_new(0, 10) && *tempokey_error_message(), "in blocks: a rate of 0 fails");
  sound = tempokey_sound_new(two.rate, 0);
  check(sound && tempokey_sound_push(sound, nullptr, 0) == 0 && tempokey_sound_detect(sound, &r) == -2, "in blocks: a sound with nothing in it fails");
  tempokey_sound_free(sound);
  bigUntilFailure = 1;
  sound = tempokey_sound_new(two.rate, (long)b.size());
  check(!sound && *tempokey_error_message(), "in blocks: no memory for the sound");
  bigUntilFailure = -1;
  sound = tempokey_sound_new(two.rate, 0);
  bigUntilFailure = 1;
  const int rc = tempokey_sound_push(sound, b.data(), (long)b.size());
  bigUntilFailure = -1;
  check(rc == -2 && tempokey_sound_push(sound, b.data(), 10) == -2 && tempokey_sound_detect(sound, &r) == -2, "in blocks: no memory for a block, then no answers");
  tempokey_sound_free(sound);
  sound = fill(a, one.rate, 100000);
  check(detect(sound) == detectA, "in blocks: a normal sound after it");
  tempokey_sound_free(sound);
#endif

  printf(failures ? "%d checks FAILED\n" : "all checks passed\n", failures);
  return failures ? 1 : 0;
}
