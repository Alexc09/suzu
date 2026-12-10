// Measures how long each reverb size point rings (effect_settings.h, kSizePoints) and prints the tables to paste there:
// cmake --build build --target measure_decay && ./build/measure_decay
// A click through the reverb alone at 48 kHz, after the high cut of the room at that size; RT60 from the fall between
// -5 and -35 dB of the backward-integrated energy (Schroeder), times 2. With a pre-delay of 10 ms: without one, CloudSeed's
// first tap sends the click out at once, and that one sample alone would move the -5 dB point.
#include <cstdio>
#include <vector>
#include "../effect_stages.h"

static double RingSeconds(int room, const RoomBuild& build, double seconds) {
    constexpr int kRate = 48000;
    constexpr float kGapMs = 10;
    RoomReverb reverb(kRate, RoomShape{room, kRooms[room].lengthSeconds, kGapMs, kRooms[room].sizePercent}, build);
    reverb.amount.JumpTo(1);
    Stage::Restart(reverb);
    const int frames = int(seconds * kRate);
    std::vector<double> energy;
    float in[kChannels][kMaxBlock] = {}, out[kChannels][kMaxBlock];
    for (int at = 0; at < frames; at += kMaxBlock) {
        for (auto& side : in) std::fill(side, side + kMaxBlock, 0.f);
        for (auto& side : out) std::fill(side, side + kMaxBlock, 0.f);
        if (at == 0) in[0][0] = in[1][0] = 1;
        reverb.Process(out, in, kMaxBlock);
        for (int i = 0; i < kMaxBlock; i++) energy.push_back(double(out[0][i]) * out[0][i]);
    }
    for (size_t i = energy.size() - 1; i-- > 0;) energy[i] += energy[i + 1];
    auto when = [&](double db) {
        for (size_t i = 0; i < energy.size(); i++) if (10 * log10(energy[i] / energy[0]) <= db) return double(i) / kRate;
        return -1.0;
    };
    return 2 * (when(-35) - when(-5));
}

int main() {
    constexpr int kRoomOfPoint[] = {0, 0, 1, 2, 2};  // the room nearest each point: its brightness and start phases
    for (size_t p = 0; p < std::size(kSizePoints); p++) {
        const RoomShapePoint& point = kSizePoints[p];
        const int room = kRoomOfPoint[p];
        printf("size %3.0f ring:", point.sizePercent);
        for (double line : kLineDecays)
            printf(" %.3f", RingSeconds(room, {line, point.lineMs, point.diffuseMs, point.diffuseFeedback}, std::max(4.0, line * 6 + 2)));
        printf("\n         shortest:");
        for (double share : kDiffuseShares)
            printf(" %.3f", RingSeconds(room, {kLineDecays[0], point.lineMs, point.diffuseMs, point.diffuseFeedback * share}, 4));
        printf("\n");
    }
}
