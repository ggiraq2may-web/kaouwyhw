// Run from the project root, redirect stdout to mono float PCM at 48 kHz.
#include "../Core/Rack.hpp"
#include <cmath>
#include <algorithm>
#include <cstdio>
#include <vector>
using namespace kro;
static Rack a;
int main() {
    const int rate = 48000;
    std::vector<float> sound(rate * 7);
    Patch p;
    p.v[Preset] = 9;
    p.v[Focus] = 0;
    p.v[Wet] = 0;
    p.v[Boost] = -1;
    auto note = [&](int begin, int frames, float f) {
        for (int i = 0; i < frames; i++) {
            double t = double(i) / rate, phase = 6.28318530718 * f * t;
            double fall = std::min(1., (frames - i) / 320.);
            double env = (1. - exp(-640. * t)) * exp(-7 * t) * fall;
            sound[begin + i] =
                .44 * env *
                (sin(phase) + .35 * sin(2 * phase) + .18 * sin(3 * phase) + .06 * sin(5 * phase));
        }
    };
    int length = rate / 5;
    note(rate / 4, length, 440);     // dry
    note(rate * 3 / 2, length, 440); // 100% send
    note(rate * 3, length, 660);     // dry while the tail is still ringing
    int hot = rate * 3 / 2;
    a.process(sound.data(), hot, rate, p);
    p.v[Wet] = 100;
    a.process(sound.data() + hot, length, rate, p);
    p.v[Wet] = 0;
    a.process(sound.data() + hot + length, int(sound.size()) - hot - length, rate, p);
    return fwrite(sound.data(), sizeof(float), sound.size(), stdout) == sound.size() ? 0 : 1;
}
