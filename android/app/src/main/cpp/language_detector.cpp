#include "language_detector.h"

#include <stdexcept>
#include <vector>

#include "whisper.h"

LanguageDetector::LanguageDetector(whisper_context * context) : context_(context), state_(nullptr) {
    if (context_ == nullptr) throw std::runtime_error("The Whisper model could not be loaded");
    state_ = whisper_init_state(context_);
    if (state_ == nullptr) {
        whisper_free(context_);
        throw std::runtime_error("Whisper could not allocate its working memory");
    }
}

LanguageDetector::~LanguageDetector() {
    whisper_free_state(state_);
    whisper_free(context_);
}

bool LanguageDetector::detect(const float * samples, int sample_count, int thread_count, LanguageGuess & guess) {
    if (whisper_pcm_to_mel_with_state(context_, state_, samples, sample_count, thread_count) != 0) return false;
    std::vector<float> probabilities(whisper_lang_max_id() + 1, 0.0f);
    // Offset 0: the caller already cut the clip (tag.py: the middle 30 s of the song).
    const int best = whisper_lang_auto_detect_with_state(context_, state_, 0, thread_count, probabilities.data());
    if (best < 0) return false;
    guess.code = whisper_lang_str(best);
    guess.probability = probabilities[best];
    return true;
}
