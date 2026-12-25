# effects: the sound effects of playback (README.md).
#   effects       shared library with the JNI glue (Android)
#   effects_test  desktop test against the original chain's sound (EFFECTS_TESTS=ON)
cmake_minimum_required(VERSION 3.18)
project(effects CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

option(EFFECTS_TESTS "Build effects_test (desktop)" OFF)

set(DAISY ${CMAKE_CURRENT_LIST_DIR}/third_party/DaisySP)
set(CLOUDSEED ${CMAKE_CURRENT_LIST_DIR}/third_party/CloudSeedCore)
add_library(effects_obj OBJECT
    effects_engine.cpp
    ${DAISY}/Effects/chorus.cpp
    ${DAISY}/Effects/flanger.cpp
    ${CLOUDSEED}/DSP/Biquad.cpp
    ${CLOUDSEED}/DSP/RandomBuffer.cpp)
target_include_directories(effects_obj PUBLIC ${CMAKE_CURRENT_LIST_DIR})
target_include_directories(effects_obj SYSTEM PUBLIC ${DAISY} ${DAISY}/Utility ${CLOUDSEED})
set_target_properties(effects_obj PROPERTIES POSITION_INDEPENDENT_CODE ON)
# Always optimised, also in debug builds of the app: unoptimised, the reverb could not keep up with the music.
target_compile_options(effects_obj PUBLIC -include ${CMAKE_CURRENT_LIST_DIR}/cloudseed_compat.h)
target_compile_options(effects_obj PRIVATE -O3 -ffunction-sections -fdata-sections)

if (ANDROID)
    add_library(effects SHARED effects_jni.cpp)
    target_link_libraries(effects PRIVATE effects_obj)
    target_link_options(effects PRIVATE
        -Wl,--gc-sections
        -Wl,--version-script=${CMAKE_CURRENT_LIST_DIR}/exports.map   # export only the JNI functions
        "-Wl,-z,max-page-size=16384")                                  # 16 KB pages (Android 15+)
endif ()

if (EFFECTS_TESTS)
    add_executable(effects_test test/effects_test.cpp)
    target_link_libraries(effects_test PRIVATE effects_obj)
    target_compile_definitions(effects_test PRIVATE REFERENCE_FILE="${CMAKE_CURRENT_LIST_DIR}/test/reference.f32")
    add_executable(measure_decay test/measure_decay.cpp)  # the reverb's decay tables in effect_settings.h
    target_link_libraries(measure_decay PRIVATE effects_obj)
    add_executable(engine_sound test/engine_sound.cpp)  # every sample, to compare two versions of the code
    target_link_libraries(engine_sound PRIVATE effects_obj)
endif ()
