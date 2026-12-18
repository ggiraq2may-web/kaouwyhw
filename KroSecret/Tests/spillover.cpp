#include "../Core/Rack.hpp"
#include <cassert>
#include <cstdio>
#include <cmath>
#include <vector>
#include <algorithm>
using namespace kro;
static Rack test, reference;
int main() {
    // A brief shout, then a new quiet word while send is zero. The first
    // reflection in many presets arrives well after the fader has reached zero.
    for (int kind = 0; kind < 3; kind++)
        for (int preset = 0; preset < 15; preset++) {
            Patch p;
            p.v[Preset] = float(preset);
            p.v[Silver] = kind != 1;
            p.v[Echo] = kind == 1;
            p.v[Focus] = 0;
            p.v[Wet] = p.v[Delay] = 0;
            test.reset();
            reference.reset();
            float blank[480] = {};
            test.process(blank, 480, 48000, p);
            reference.process(blank, 480, 48000, p);
            p.v[Wet] = 100;
            p.v[Delay] = 80;
            float first[96] = {};
            first[0] = .19f;
            first[29] = -.10f;
            float copy[96];
            std::copy_n(first, 96, copy);
            test.process(first, 96, 48000, p);
            reference.process(copy, 96, 48000, p);
            Patch zero = p;
            zero.v[Wet] = zero.v[Delay] = 0;
            double tail = 0;
            for (int block = 0; block < 170; block++) {
                float a[480] = {}, b[480] = {};
                if (kind == 2 && block == 3)
                    a[67] = .03f;
                test.process(a, 480, 48000, block < 60 ? zero : p);
                reference.process(b, 480, 48000, p);
                for (int i = 0; i < 480; i++) {
                    double dry = (kind == 2 && block == 3 && i == 67) ? .03 : 0;
                    assert(fabs(a[i] - b[i] - dry) < 1e-6);
                    if (block < 60)
                        tail += fabs(b[i]);
                }
            }
            assert(tail > 1e-6);
            // Completely silent send while speaking, followed by 100%, cannot recall that speech.
            test.reset();
            float word[240] = {};
            word[0] = .63f;
            test.process(word, 240, 48000, zero);
            for (int i = 0; i < 100; i++) {
                float z[480] = {};
                test.process(z, 480, 48000, p);
                assert(test.peak == 0);
            }
        }
    std::puts("45 send transitions passed. Tails preserved, new words dry and no hidden recall.");
}
