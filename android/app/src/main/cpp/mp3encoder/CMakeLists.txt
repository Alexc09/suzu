# mp3encoder: MP3 writing with LAME (LGPL-2.0 or later; README.md).
#   mp3encoder        shared library with the JNI glue (Android)
#   mp3_encoder_test  desktop test that reads the MP3s back with ../mp3decoder (MP3ENCODER_TESTS=ON)
cmake_minimum_required(VERSION 3.18)
project(mp3encoder C CXX)

option(MP3ENCODER_TESTS "Build mp3_encoder_test (desktop)" OFF)

set(LAME ${CMAKE_CURRENT_LIST_DIR}/lame/libmp3lame)
add_library(lame_obj OBJECT
    ${LAME}/VbrTag.c
    ${LAME}/bitstream.c
    ${LAME}/encoder.c
    ${LAME}/fft.c
    ${LAME}/gain_analysis.c
    ${LAME}/id3tag.c
    ${LAME}/lame.c
    ${LAME}/newmdct.c
    ${LAME}/presets.c
    ${LAME}/psymodel.c
    ${LAME}/quantize.c
    ${LAME}/quantize_pvt.c
    ${LAME}/reservoir.c
    ${LAME}/set_get.c
    ${LAME}/tables.c
    ${LAME}/takehiro.c
    ${LAME}/util.c
    ${LAME}/vbrquantize.c
    ${LAME}/version.c
    ${LAME}/vector/neon_choose_table.c)   # empty where HAVE_NEON_INTRINSICS is not set
target_include_directories(lame_obj PRIVATE
    ${CMAKE_CURRENT_LIST_DIR} ${CMAKE_CURRENT_LIST_DIR}/lame/include ${LAME})
target_compile_definitions(lame_obj PRIVATE HAVE_CONFIG_H)
set_target_properties(lame_obj PROPERTIES POSITION_INDEPENDENT_CODE ON)
# Always optimised, also in debug builds of the app, and with the options LAME's own build uses.
target_compile_options(lame_obj PRIVATE -O3 -ffast-math -ffunction-sections -fdata-sections)

# Without -ffast-math: with it the compiler may remove the check for samples that are not a number.
add_library(mp3_encoder_obj OBJECT mp3_encoder.c)
target_include_directories(mp3_encoder_obj PRIVATE ${CMAKE_CURRENT_LIST_DIR}/lame/include)
set_target_properties(mp3_encoder_obj PROPERTIES POSITION_INDEPENDENT_CODE ON C_STANDARD 99)
target_compile_options(mp3_encoder_obj PRIVATE -O2 -Wall -Wextra -ffunction-sections -fdata-sections)

if (ANDROID)
    # A failed assert would end the whole app. The desktop test keeps them on.
    target_compile_definitions(lame_obj PRIVATE NDEBUG)
    add_library(mp3encoder SHARED mp3_encoder_jni.cpp
        $<TARGET_OBJECTS:mp3_encoder_obj> $<TARGET_OBJECTS:lame_obj>)
    target_link_libraries(mp3encoder PRIVATE m)
    target_link_options(mp3encoder PRIVATE
        -Wl,--gc-sections
        -Wl,--version-script=${CMAKE_CURRENT_LIST_DIR}/exports.map   # export only the JNI functions
        "-Wl,-z,max-page-size=16384")                                  # 16 KB pages (Android 15+)
endif ()

if (MP3ENCODER_TESTS)
    set(DECODER ${CMAKE_CURRENT_LIST_DIR}/../mp3decoder)
    add_executable(mp3_encoder_test test/mp3_encoder_test.c
        ${DECODER}/mp3_stream.c ${DECODER}/mp3_stream_drmp3.c
        $<TARGET_OBJECTS:mp3_encoder_obj> $<TARGET_OBJECTS:lame_obj>)
    target_include_directories(mp3_encoder_test PRIVATE ${CMAKE_CURRENT_LIST_DIR} ${DECODER})
    target_compile_options(mp3_encoder_test PRIVATE -O2)
    target_link_libraries(mp3_encoder_test PRIVATE m)
endif ()
