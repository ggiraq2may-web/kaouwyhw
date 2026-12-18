#include "../Core/Rack.hpp"
#include <cassert>
#include <cstdio>
#include <algorithm>
#include <vector>
#include <limits>
using namespace kro;
static Rack a, b;
int main() {
    Patch p;
    float seen = 0;
    for (int rate : {8000, 16000, 32000, 44100, 48000, 96000})
        for (int i = 0; i < 15; i++) {
            a.reset();
            p.v[Preset] = float(i);
            p.v[Wet] = bank[i].mix;
            // Prime smoothing, then send a single impulse.
            std::vector<float> x(rate * 2, 0);
            x[rate / 4] = .35f;
            a.process(x.data(), x.size(), rate, p);
            double energy = 0;
            for (size_t j = 0; j < x.size(); j++) {
                assert(std::isfinite(x[j]) && std::abs(x[j]) <= .891f);
                if (j > size_t(rate / 4 + rate * bank[i].pre - 2))
                    energy += x[j] * x[j];
                seen = std::max(seen, mag(x[j]));
            }
            assert(energy > .0000001);
            a.reset();
            x.assign(rate, 0);
            a.process(x.data(), rate, rate, p);
            assert(a.peak == 0);
        }
    p.v[Bypass] = 1;
    float check[] = {.1f, -.12f, 0, .7f, std::numeric_limits<float>::infinity(), NAN};
    a.process(check, 6, 48000, p);
    assert(check[0] == .1f && check[1] == -.12f && check[2] == 0 && check[3] == .7f && check[4] == 0 &&
           check[5] == 0);
    p.v[Bypass] = 0;
    p.v[Echo] = p.v[Shift] = 1;
    p.v[Time] = 500;
    p.v[Pitch] = 7;
    p.v[Boost] = 18;
    p.v[Repeat] = 72;
    p.v[Wet] = 100;
    p.v[Preset] = 8;
    std::vector<float> x(48000 * 3);
    for (size_t i = 0; i < x.size(); i++)
        x[i] = sinf(.13f * i);
    auto y = x;
    a.reset();
    b.reset();
    a.process(x.data(), x.size(), 48000, p);
    for (size_t i = 0; i < x.size(); i += 173)
        b.process(y.data() + i, std::min(size_t(173), x.size() - i), 48000, p);
    for (size_t i = 0; i < x.size(); i++)
        assert(std::abs(x[i]) <= .891f && std::abs(x[i] - y[i]) < 1e-5);
    printf("90 room / rate pairs, bypass, reset, full-chain overload, block invariance passed.\n");
}
