# tempokey: BPM + key with a minimal Essentia build (AGPL-3.0). Builds:
#   tempokey      shared library (C API in src/tempokey.h; with -DTEMPOKEY_JNI=ON also the JNI glue)
#   tempokey_cli  small command-line tool for parity tests and phone timing
# Sources: third_party/essentia (commit 36ec3d9 = pip 2.1b6.dev1389), third_party/libsamplerate (0.2.2),
#          third_party/eigen (3.4.0, headers only), KissFFT 1.3.0 (inside Essentia's 3rdparty).
cmake_minimum_required(VERSION 3.18)
project(tempokey C CXX)

set(CMAKE_CXX_STANDARD 14)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()

option(TEMPOKEY_JNI "Compile the JNI glue (android/tempokey_jni.cpp) into libtempokey" OFF)
option(TEMPOKEY_CLI "Build tempokey_cli" ON)

set(TK_ROOT ${CMAKE_CURRENT_LIST_DIR})
set(ESSENTIA_SRC ${TK_ROOT}/third_party/essentia/src)
set(SRC_DIR ${TK_ROOT}/third_party/libsamplerate)
set(EIGEN_DIR ${TK_ROOT}/third_party/eigen)

# ---- Essentia core (same file filter as Essentia's src/wscript for a build without ffmpeg/yaml) ----
file(GLOB_RECURSE ESSENTIA_CORE_SOURCES ${ESSENTIA_SRC}/essentia/*.cpp)
list(FILTER ESSENTIA_CORE_SOURCES EXCLUDE REGEX "audiocontext|yaml|jsonconvert|extractor_music|extractor_freesound")
include(${TK_ROOT}/gen/algo_sources.cmake)   # ESSENTIA_ALGO_SOURCES (written by tools/gen.py)

set(KISS_SOURCES
  ${ESSENTIA_SRC}/3rdparty/kiss_fft130/kiss_fft.c
  ${ESSENTIA_SRC}/3rdparty/kiss_fft130/tools/kiss_fftr.c)

set(SAMPLERATE_SOURCES
  ${SRC_DIR}/src/samplerate.c
  ${SRC_DIR}/src/src_sinc.c
  ${SRC_DIR}/src/src_linear.c
  ${SRC_DIR}/src/src_zoh.c)

set(TK_SOURCES
  ${ESSENTIA_CORE_SOURCES}
  ${ESSENTIA_ALGO_SOURCES}
  ${TK_ROOT}/gen/essentia_algorithms_reg.cpp
  ${KISS_SOURCES}
  ${SAMPLERATE_SOURCES}
  ${TK_ROOT}/src/tempokey.cpp)
if(TEMPOKEY_JNI)
  list(APPEND TK_SOURCES ${TK_ROOT}/android/tempokey_jni.cpp)
  if(NOT ANDROID)                     # desktop JVM test (tools/jvm_test): jni.h from the JDK
    find_package(JNI REQUIRED)
    include_directories(${JNI_INCLUDE_DIRS})
  endif()
endif()

add_library(tempokey_obj OBJECT ${TK_SOURCES})
target_include_directories(tempokey_obj PUBLIC
  ${TK_ROOT}/src
  ${TK_ROOT}/gen                       # version.h
  ${ESSENTIA_SRC}
  ${ESSENTIA_SRC}/essentia
  ${ESSENTIA_SRC}/essentia/scheduler
  ${ESSENTIA_SRC}/essentia/streaming
  ${ESSENTIA_SRC}/essentia/streaming/algorithms
  ${ESSENTIA_SRC}/essentia/utils
  ${ESSENTIA_SRC}/3rdparty
  ${ESSENTIA_SRC}/3rdparty/kiss_fft130
  ${SRC_DIR}/include
  ${EIGEN_DIR})
target_compile_definitions(tempokey_obj PRIVATE
  EIGEN_MPL2_ONLY EIGEN_PERMANENTLY_DISABLE_STUPID_WARNINGS __STDC_CONSTANT_MACROS
  ESSENTIA_EXPORTS)
# libsamplerate: only the converter MonoLoader uses (quality 1 = SRC_SINC_MEDIUM_QUALITY). The best and
# fastest converters' coefficient tables are not vendored, so don't enable those converters.
set_source_files_properties(${SAMPLERATE_SOURCES} PROPERTIES COMPILE_DEFINITIONS
  "ENABLE_SINC_MEDIUM_CONVERTER;HAVE_STDBOOL_H;PACKAGE=\"libsamplerate\";VERSION=\"0.2.2\"")
target_compile_options(tempokey_obj PRIVATE -w -ffunction-sections -fdata-sections
  -fvisibility=hidden -fvisibility-inlines-hidden)   # only tempokey_* and the JNI entry are exported

add_library(tempokey SHARED $<TARGET_OBJECTS:tempokey_obj>)
if(ANDROID)
  target_link_libraries(tempokey PRIVATE log)
  target_link_options(tempokey PRIVATE -Wl,--gc-sections -Wl,--exclude-libs,ALL -Wl,-z,max-page-size=16384 -s
    -Wl,--version-script=${TK_ROOT}/android/exports.map)   # export only tempokey_* and Java_*
elseif(APPLE)
  target_link_options(tempokey PRIVATE -Wl,-dead_strip)
endif()

if(TEMPOKEY_CLI)
  add_executable(tempokey_cli ${TK_ROOT}/src/cli.cpp $<TARGET_OBJECTS:tempokey_obj>)
  target_include_directories(tempokey_cli PRIVATE ${TK_ROOT}/src)
  if(ANDROID)
    target_link_options(tempokey_cli PRIVATE -Wl,--gc-sections -s -static-libstdc++)
  endif()
endif()
