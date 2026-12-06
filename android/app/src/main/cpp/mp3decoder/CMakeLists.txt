# mp3decoder: MP3 decoding for the song analysis with dr_mp3 (public domain / MIT-0) or minimp3 (CC0).
#   mp3decoder       shared library with the JNI glue (Android), or without it (desktop tests)
#   mp3_stream_test  desktop test against the generated MP3s in test/fixtures (MP3DECODER_TESTS=ON)
cmake_minimum_required(VERSION 3.18)
project(mp3decoder C CXX)

option(MP3DECODER_TESTS "Build mp3_stream_test (desktop)" OFF)

add_library(mp3_stream_obj OBJECT mp3_stream.c mp3_stream_drmp3.c mp3_stream_minimp3.c)
set_target_properties(mp3_stream_obj PROPERTIES POSITION_INDEPENDENT_CODE ON C_STANDARD 99)
# Always optimised, also in debug builds of the app: an unoptimised decoder is several times slower.
target_compile_options(mp3_stream_obj PRIVATE -O2 -ffunction-sections -fdata-sections)

if (ANDROID)
    add_library(mp3decoder SHARED mp3_decoder_jni.cpp $<TARGET_OBJECTS:mp3_stream_obj>)
    target_link_options(mp3decoder PRIVATE
        -Wl,--gc-sections
        -Wl,--version-script=${CMAKE_CURRENT_LIST_DIR}/exports.map   # export only the JNI functions
        "-Wl,-z,max-page-size=16384")                                  # 16 KB pages (Android 15+)
endif ()

if (MP3DECODER_TESTS)
    add_executable(mp3_stream_test test/mp3_stream_test.c $<TARGET_OBJECTS:mp3_stream_obj>)
    target_include_directories(mp3_stream_test PRIVATE ${CMAKE_CURRENT_LIST_DIR})
    target_link_libraries(mp3_stream_test PRIVATE m)
    target_compile_definitions(mp3_stream_test PRIVATE FIXTURES="${CMAKE_CURRENT_LIST_DIR}/test/fixtures")
endif ()
