# Native code of the song analysis (Gradle allows one CMake entry point, so all libraries are here):
# - language detection: whisper.cpp (MIT) plus our small LanguageDetector and its JNI glue. whisper.cpp
#   is fetched at build time from its tagged release (pinned by hash), not kept in git.
# - BPM and key: libtempokey, a minimal Essentia build (AGPL-3.0) kept as source in tempokey/ (README there).
# - MP3 decoding: libmp3decoder, dr_mp3 (public domain / MIT-0) kept as source in mp3decoder/ (README there).
# - MP3 writing: libmp3encoder, LAME (LGPL-2.0 or later) kept as source in mp3encoder/ (README there).
cmake_minimum_required(VERSION 3.22.1)
project(language_detector C CXX)
set(CMAKE_CXX_STANDARD 17)

# Error texts name their source file: from the repository on, not with the folders of whoever builds the app.
get_filename_component(REPOSITORY_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../../../.." ABSOLUTE)
add_compile_options("-ffile-prefix-map=${REPOSITORY_DIR}=.")

include(FetchContent)
# v1.9.6 is the newest whisper.cpp release (checked on GitHub, 2026-12-06).
FetchContent_Declare(
    whisper_cpp
    URL https://github.com/ggml-org/whisper.cpp/archive/refs/tags/v1.9.6.tar.gz
    URL_HASH SHA256=7ab15dc88022d2425ad94dcffd8abbf1b6d7018089b4e48d6b40780738e0b445
)

set(WHISPER_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(WHISPER_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(WHISPER_BUILD_SERVER OFF CACHE BOOL "" FORCE)
set(GGML_OPENMP OFF CACHE BOOL "" FORCE)
set(GGML_NATIVE OFF CACHE BOOL "" FORCE)
if (ANDROID_ABI STREQUAL "arm64-v8a")
    # One CPU backend per ARM generation (ggml's Android variants); the JNI glue loads the best one
    # this phone supports, so newer phones get dot-product and fp16 code and old ones still work.
    set(GGML_BACKEND_DL ON CACHE BOOL "" FORCE)
    set(GGML_CPU_ALL_VARIANTS ON CACHE BOOL "" FORCE)
    set(BUILD_SHARED_LIBS ON CACHE BOOL "" FORCE)
else ()
    # Other ABIs (the x86_64 emulator, old 32-bit phones): one plain build linked in.
    set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
endif ()
FetchContent_MakeAvailable(whisper_cpp)

add_library(language_detector SHARED language_detector.cpp language_detector_jni.cpp)
target_link_libraries(language_detector PRIVATE whisper android log)
if (ANDROID_ABI STREQUAL "arm64-v8a")
    target_compile_definitions(language_detector PRIVATE LOAD_CPU_VARIANTS=1)
    target_link_libraries(language_detector PRIVATE ggml)
endif ()
# 16 KB page alignment (required for apps targeting Android 15+ on 16 KB devices).
target_link_options(language_detector PRIVATE "-Wl,-z,max-page-size=16384")

# BPM and key (EssentiaTempoKeyDetector). The source is in the repo, not fetched, because the
# app ships Essentia (AGPL-3.0) and must carry its full source.
set(TEMPOKEY_JNI ON CACHE BOOL "" FORCE)
set(TEMPOKEY_CLI OFF CACHE BOOL "" FORCE)
add_subdirectory(tempokey)

# MP3 decoding for the analysis (AudioDecoder), in the app's own process instead of MediaCodec.
add_subdirectory(mp3decoder)

# MP3 writing for "Save as a song file" (Mp3Encoder); Android has no MP3 encoder.
add_subdirectory(mp3encoder)

# Sound effects of playback (NativeEffects): DaisySP and CloudSeedCore (MIT) kept as source in effects/ (README there).
add_subdirectory(effects)
