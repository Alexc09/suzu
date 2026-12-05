// Spoken-language guess for a sung clip with whisper.cpp (MIT): language detection only, no
// transcription. Shared by the Android JNI library and the Mac parity tool (music-lora research).
#pragma once

#include <string>

struct whisper_context;
struct whisper_state;

/** The most likely language and its probability (softmax over Whisper's language tokens). */
struct LanguageGuess {
    std::string code;  // Whisper's ISO 639-1 code, e.g. "ja"
    float probability;
};

class LanguageDetector {
public:
    /** Takes ownership of [context] (a model loaded without state). Throws on failure. */
    explicit LanguageDetector(whisper_context * context);
    ~LanguageDetector();
    LanguageDetector(const LanguageDetector &) = delete;
    LanguageDetector & operator=(const LanguageDetector &) = delete;

    /**
     * [samples] is mono float PCM at 16 kHz (Whisper's rate); only its first 30 s are used.
     * Returns false (and leaves [guess] unchanged) when Whisper fails.
     */
    bool detect(const float * samples, int sample_count, int thread_count, LanguageGuess & guess);

private:
    whisper_context * context_;
    whisper_state * state_;
};
