/* tempokey: BPM and musical key with Essentia 2.1b6 (same settings as the computer tagger).
 *
 * Input: mono float samples (channel average) at the file's own sample rate.
 * The library resamples to 44.1 kHz with Essentia's Resample (libsamplerate, quality 1 like MonoLoader),
 * keeps only the middle 600 s of audio longer than 600 s, then runs
 * RhythmExtractor2013(method="multifeature") and KeyExtractor(profileType="edma").
 *
 * Samples that are not numbers, or beyond 1,000,000 times full scale (damaged files), count as silence.
 *
 * Thread-safe: every call builds its own algorithm instances. No file I/O.
 * One thing is shared by the whole process: Essentia's beat tracker (TempoTapDegara) adds a tiny noise from rand(). For
 * a sound with an unclear beat, BPM and beats can therefore differ a little with what was analysed before or meanwhile.
 * Licence: AGPL-3.0 (it links Essentia).
 */
#ifndef TEMPOKEY_H
#define TEMPOKEY_H

#ifdef __cplusplus
extern "C" {
#endif

#define TEMPOKEY_API __attribute__((visibility("default")))

typedef struct {
  double bpm;             /* beats per minute, e.g. 133.0 */
  double bpm_confidence;  /* RhythmExtractor2013 confidence, 0..5.32 */
  char key[16];           /* e.g. "Eb major", "F# minor" (NUL-terminated) */
  double key_strength;    /* KeyExtractor strength, 0..1 */
} tempokey_result;

/* Returns 0 on success; a negative code on failure (see tempokey_error_message for the last
 * error of the calling thread). samples must hold n_samples mono floats at sample_rate Hz. */
TEMPOKEY_API int tempokey_detect(const float* samples, long n_samples, int sample_rate, tempokey_result* out);

/* Same, but keeps only the middle max_seconds of longer audio (tempokey_detect uses 600);
 * max_seconds <= 0 analyses the whole input. */
TEMPOKEY_API int tempokey_detect_window(const float* samples, long n_samples, int sample_rate, double max_seconds,
                                        tempokey_result* out);

/* Told how much of the beat tracking is done (0..1); returns 0 to stop it. */
typedef int (*tempokey_progress)(void* context, float done);

/* The beats (seconds from the first sample) and the key of the whole input, with the same algorithms and
 * settings as tempokey_detect. On success *beats is an array of *n_beats values to free with tempokey_free_beats
 * (NULL when there are none) and key is filled in ("Eb major"). Returns 1 when on_progress stopped it. */
TEMPOKEY_API int tempokey_beats(const float* samples, long n_samples, int sample_rate, tempokey_progress on_progress,
                                void* context, float** beats, long* n_beats, char key[16]);
TEMPOKEY_API void tempokey_free_beats(float* beats);

/* The same two answers for a sound that comes in blocks, so that the caller never holds the whole song: only one copy
 * at 44.1 kHz is kept, here. After the same calls of rand(), the answers are bit for bit those
 * of the functions above for the same samples in one piece.
 *   new -> push, push, ... -> detect and/or beats (any number of times) -> free
 * The sound starts at the first pushed sample and keeps everything: cut a long song to its middle before pushing.
 * One thread at a time may use a sound, not always the same one; two sounds may run at once. */
typedef struct tempokey_sound tempokey_sound;

/* expected_samples: how many samples at sample_rate will come (the memory for them is asked for here, at once). More or
 * fewer may come; more costs a copy to a bigger place. NULL when there is no memory or the rate is not above 0. */
TEMPOKEY_API tempokey_sound* tempokey_sound_new(int sample_rate, long expected_samples);

/* Adds the next block, of any size; the samples may be reused after the call. 0 on success; a negative code on failure,
 * and then the sound gives no answers any more. Not allowed after detect or beats. */
TEMPOKEY_API int tempokey_sound_push(tempokey_sound* sound, const float* samples, long n_samples);

/* Like tempokey_detect and tempokey_beats, for all samples pushed so far; they end the sound. */
TEMPOKEY_API int tempokey_sound_detect(tempokey_sound* sound, tempokey_result* out);
TEMPOKEY_API int tempokey_sound_beats(tempokey_sound* sound, tempokey_progress on_progress, void* context, float** beats,
                                      long* n_beats, char key[16]);

/* At any time, also halfway, but not while another call uses the sound. NULL is allowed. */
TEMPOKEY_API void tempokey_sound_free(tempokey_sound* sound);

/* Text of the last error on the calling thread ("" if none). */
TEMPOKEY_API const char* tempokey_error_message(void);

#ifdef __cplusplus
}
#endif
#endif
