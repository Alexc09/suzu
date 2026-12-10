// How much louder (dB) each effect makes a song, so the mix can be turned back to the original's loudness: the user then
// compares the sound and not the volume. Measured (ITU-R BS.1770) on 60 s of four songs and averaged; one song differs
// from the average by up to about 2 dB. Lo-fi and the added effects were measured on the test song and pink noise
// (below). The changes of several effects are added up, except vocals and width, which both work on the middle and the
// sides and so were measured as a pair (on the stereo songs).
#pragma once
#include <algorithm>

constexpr int kMeasuredPoints = 5;  // at 0, 25, 50, 75 and 100 %
using LoudnessCurve = float[kMeasuredPoints];

constexpr LoudnessCurve kChorusDb = {0.f, 0.32f, 1.06f, 2.04f, 3.11f};
constexpr LoudnessCurve kFlangerDb = {0.f, 0.25f, 0.94f, 1.90f, 2.97f};
constexpr LoudnessCurve kDelayDb = {0.f, 0.13f, 0.51f, 1.08f, 1.76f};
constexpr LoudnessCurve kRoomDb[] = {
    {0.f, 0.25f, 0.89f, 1.77f, 2.76f}, {0.f, 0.26f, 0.96f, 1.92f, 2.98f}, {0.f, 0.26f, 0.95f, 1.91f, 2.97f}};
// Lo-fi at the standard settings, and how much louder it plays at another drive than at the standard (50 %): one row per
// lo-fi point, along a row the drive from 0 to 100 %. Measured (RMS) on the made-up test song and on pink noise at -14,
// -18 and -24 dBFS, the same on both sides, and centred between them: 45 % the song, 55 % the noises' mean (an even
// split leaves Vaporwave's noise 1.6 dB quiet). The song plays 1.4 (lo-fi at 25 %) to 1.9 dB (100 %) louder than the
// centre, the noise 1.1 to 1.5 dB quieter on average (loud noise distorts more, so it plays louder). Another muffling
// (cutoff) is worked out from its response (Lofi::MuffledDb).
constexpr LoudnessCurve kLofiDb = {-2.18f, -0.37f, 0.68f, 1.09f, 1.11f};
constexpr LoudnessCurve kLofiDriveDb[kMeasuredPoints] = {
    {0.00f, 0.00f, 0.00f, 0.00f, 0.00f},
    {-2.08f, -1.57f, 0.00f, 0.77f, 1.34f},
    {-3.42f, -1.34f, 0.00f, 0.75f, 1.19f},
    {-4.16f, -1.32f, 0.00f, 0.58f, 0.80f},
    {-4.59f, -1.18f, 0.00f, 0.36f, 0.37f}};
// The added effects at their standard settings, measured (RMS) on the made-up test song and pink noise at -18 dBFS, the
// same on both sides and not, and averaged (effects_test added, "without their correction"; the phaser: the song and the
// two noises' mean, as the song's few tones fall in or out of its notches). The compressor's own make-up gain does
// nearly all of its correction; the filter's is worked out from its response (Filter::LouderDb), after lo-fi's muffling
// when lo-fi is on.
constexpr LoudnessCurve kCompressorDb = {0.f, 0.01f, 0.02f, 0.04f, 0.07f};
constexpr LoudnessCurve kEightDDb = {0.f, 0.34f, 0.86f, 1.27f, 1.45f};
constexpr LoudnessCurve kPhaserDb = {0.f, 0.81f, 2.12f, 3.60f, 5.05f};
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
