// How much louder (dB) each effect makes a song, so the mix can be turned back to the original's loudness: the user then
// compares the sound and not the volume. Measured (ITU-R BS.1770) on 60 s of four songs and averaged; one song differs
// from the average by up to about 2 dB (lo-fi at 100 %: 2.9). The changes of several effects are added up, except
// vocals and width, which both work on the middle and the sides and so were measured as a pair (on the stereo songs).
#pragma once
#include <algorithm>

constexpr int kMeasuredPoints = 5;  // at 0, 25, 50, 75 and 100 %
using LoudnessCurve = float[kMeasuredPoints];

constexpr LoudnessCurve kLofiDb = {-0.85f, 0.07f, 0.50f, 0.34f, -0.16f};
constexpr LoudnessCurve kChorusDb = {0.f, 0.32f, 1.06f, 2.04f, 3.11f};
constexpr LoudnessCurve kFlangerDb = {0.f, 0.25f, 0.94f, 1.90f, 2.97f};
constexpr LoudnessCurve kDelayDb = {0.f, 0.13f, 0.51f, 1.08f, 1.76f};
constexpr LoudnessCurve kRoomDb[] = {
    {0.f, 0.25f, 0.89f, 1.77f, 2.76f}, {0.f, 0.26f, 0.96f, 1.92f, 2.98f}, {0.f, 0.26f, 0.95f, 1.91f, 2.97f}};
// How much louder lo-fi plays at another drive than at the standard (50 %): one row per lo-fi point, along a row the drive
// from 0 to 100 %. Measured on the made-up test song and pink noise at -14, -18 and -24 LUFS and averaged; one of them
// differs from the average by up to about 1 dB (drive 0 at 100 %).
constexpr LoudnessCurve kLofiDriveDb[kMeasuredPoints] = {
    {0.00f, 0.00f, 0.00f, 0.00f, 0.00f},
    {-2.22f, -1.66f, 0.00f, 0.83f, 1.46f},
    {-3.68f, -1.46f, 0.00f, 0.88f, 1.44f},
    {-4.55f, -1.51f, 0.00f, 0.76f, 1.15f},
    {-5.09f, -1.43f, 0.00f, 0.58f, 0.78f}};
// The added effects at their standard settings, measured (RMS) on the made-up test song and pink noise at -18 dBFS, the
// same on both sides and not, and averaged (effects_test added, "without their correction"; the phaser: the song and the
// two noises' mean, as the song's few tones fall in or out of its notches). The compressor's own make-up gain does most of its correction; the filter's is worked out
// from its response (Filter::LouderDb).
constexpr LoudnessCurve kCompressorDb = {0.f, 0.34f, 0.68f, 1.04f, 1.42f};
constexpr LoudnessCurve kEightDDb = {0.f, 0.34f, 0.75f, 1.23f, 1.42f};
constexpr LoudnessCurve kPhaserDb = {0.f, 1.04f, 2.64f, 4.33f, 5.91f};
// One row per vocals point; along a row the width goes from mono over the original (middle) to double.
constexpr LoudnessCurve kVocalsWidthDb[kMeasuredPoints] = {
    {-0.68f, -0.50f, 0.f, 0.56f, 1.28f},
    {-4.43f, -4.01f, -2.98f, -1.95f, -0.78f},
    {-7.05f, -6.30f, -4.71f, -3.27f, -1.76f},
    {-8.34f, -7.36f, -5.43f, -3.78f, -2.12f},
    {-8.77f, -7.70f, -5.65f, -3.93f, -2.22f}};

// The value at a share of 0..1, on straight lines between the measured points.
inline float ValueAt(const LoudnessCurve& curve, float share) {
    const float place = share * (kMeasuredPoints - 1);
    const int left = std::clamp(int(place), 0, kMeasuredPoints - 2);
    return curve[left] + (curve[left + 1] - curve[left]) * (place - left);
}

inline float LofiDriveDb(float lofi, float drivePercent) {
    LoudnessCurve byLofi;
    for (int l = 0; l < kMeasuredPoints; l++) byLofi[l] = ValueAt(kLofiDriveDb[l], drivePercent / 100);
    return ValueAt(byLofi, lofi);
}

inline float VocalsWidthDb(float vocals, float width) {
    LoudnessCurve byVocals;
    for (int v = 0; v < kMeasuredPoints; v++) byVocals[v] = ValueAt(kVocalsWidthDb[v], (width + 1) / 2);
    return ValueAt(byVocals, vocals);
}
