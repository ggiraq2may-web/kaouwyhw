#include "../Mobile/Sound.hpp"
#include <cstdio>
#include <cassert>
#include <cmath>
#include <vector>
using namespace kro;
static Rack a, b;
int main() {
    Patch p;
    assert(Count == 39);
    // Compare every sample of all embedded mono responses with the filter at source rate.
    double maxDiff = 0;
    for (int k = 0; k < 69; k++) {
        auto &profile = profiles[k];
        a.cab.prepare(true, k, profile.hz, 0);
        for (int i = 0; i < profile.frames + 260; i++) {
            float actual = a.cab.tick(i ? 0.f : 1.f);
            double delta = fabs(actual - ResponseFilter::raw(profile, i));
            maxDiff = fmax(maxDiff, delta);
        }
        a.cab.prepare(false, k, profile.hz, 0);
    }
    printf("69 responses including complete tails. Maximum absolute error %.9g\n", maxDiff);
    assert(maxDiff < 2e-5);
    // Independent switches must change output. Test an amplifier + reverb together.
    const Param switches[] = {Amp, Cabinet, Tape, Buzz, Shifter, MaxClip, Silver, Echo, Focus, Shift};
    p.v[Silver] = 0;
    std::vector<float> x(32000), clean, amplified;
    for (int i = 0; i < 12500; i++)
        x[i] = .57f * sinf(.077f * i) + .23f * sinf(i * .043f);
    clean = x;
    a.reset();
    a.process(clean.data(), clean.size(), 48000, p);
    for (auto t : switches) {
        a.reset();
        p.v[t] = 1;
        auto y = x;
        a.process(y.data(), y.size(), 48000, p);
        double d = 0;
        for (int i = 0; i < (int)y.size(); i++)
            d += fabs(y[i] - clean[i]);
        assert(d > .1);
        if (t == Amp)
            amplified = y;
        p.v[t] = 0;
    }
    p.v[Amp] = p.v[Silver] = 1;
    auto both = x;
    a.reset();
    a.process(both.data(), both.size(), 48000, p);
    double wet = 0;
    for (int i = 14000; i < 32000; i++)
        wet += fabs(both[i] - amplified[i]);
    assert(wet > .1);
    for (auto t : switches)
        p.v[t] = 1;
    p.v[Power] = 100;
    p.v[Boost] = 18;
    for (int rate : {8000, 12000, 16000, 22050, 24000, 32000, 44100, 48000, 88200, 96000}) {
        p.v[CabinetID] = 60;
        p.v[TapeID] = 7;
        auto y = x, z = x;
        a.reset();
        b.reset();
        a.process(y.data(), y.size(), rate, p);
        for (int i = 0; i < (int)z.size(); i += 173)
            b.process(z.data() + i, std::min(173, (int)z.size() - i), rate, p);
        for (unsigned j = 0; j < z.size(); j++) {
            assert(std::isfinite(y[j]) && fabs(y[j]) <= .891f);
            assert(fabs(y[j] - z[j]) < 1e-5);
        }
        // Returning from bypass must never revive an old tail.
        p.v[Bypass] = 1;
        float silence[600] = {};
        a.process(silence, 600, rate, p);
        p.v[Bypass] = 0;
        for (int i = 0; i < 6; i++) {
            a.process(silence, 600, rate, p);
            assert(a.peak == 0);
        }
    }
    auto bus = std::make_shared<Sound>();
    bus->set(p);
    bus->mute = false;
    bus->run(x.data(), 12000, 48000);
    bus->lock();
    bus->mute = false;
    for (int i = 0; i < 80; i++) {
        float silence[480] = {};
        bus->run(silence, 480, 48000);
        for (float y : silence)
            assert(y == 0);
    }
    printf("10 switches, simultaneous gain + echo, all effects at 10 rates, finite output, arbitrary "
           "blocks and mute passed.\n");
}
