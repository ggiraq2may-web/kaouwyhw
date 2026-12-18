// Frozen numeric observations only. There is no x86 code or plugin loader in the project.
#include "../Core/Rack.hpp"
#include <cassert>
#include <cstdio>
#include <cmath>
#include <algorithm>
#include <initializer_list>
using namespace kro;
static SilverPath path;
struct Comparison {
    double peak = 0;
    unsigned frames = 0;
    FILE *f = nullptr;
    void begin(const char *name, int k = 0) {
        char file[160];
        snprintf(file, sizeof(file), name, k);
        f = fopen(file, "rb");
        assert(f);
    }
    template <class T> void check(double sample) {
        T expected;
        assert(fread(&expected, sizeof(T), 1, f) == 1);
        assert(std::isfinite(sample));
        peak = std::max(peak, fabs(double(expected) - sample));
        ++frames;
    }
    void finish() {
        assert(fgetc(f) == EOF);
        fclose(f);
    }
    void result(const char *name, double bound) {
        printf("%s %u samples, maximum absolute difference %.9g\n", name, frames, peak);
        assert(peak < bound);
        frames = 0;
        peak = 0;
    }
};
int main() {
    Comparison obs;
    Patch p;
    ClipperPair pair{};
    obs.begin("Tests/Reference/max.bin");
    for (int mode : {0, 1, 2})
        for (int autoOn : {0, 1})
            for (int pre : {-6, 0, 6, 12})
                for (int ceiling : {0, -3, -12}) {
                    p.v[MaxClip] = 1;
                    p.v[MaxMode] = mode;
                    p.v[MaxAuto] = autoOn;
                    p.v[MaxPre] = pre;
                    p.v[MaxCeiling] = ceiling;
                    pair.prepare(p.v);
                    for (int j = -32; j <= 32; j++)
                        obs.check<float>(pair.clipmax(j / 32.f));
                }
    obs.finish();
    obs.result("Clipmax", 1e-5);
    obs.begin("Tests/Reference/buzz.bin");
    p.v[Buzz] = 1;
    p.v[BuzzInput] = p.v[BuzzOutput] = 0;
    p.v[BuzzCeiling] = .75;
    pair.prepare(p.v);
    for (int j = -512; j <= 512; j++)
        obs.check<float>(pair.buzzCut(j / 256.f));
    obs.finish();
    obs.result("BuzzCut", 1e-6);
    p.v[Shifter] = 1;
    obs.begin("Tests/Reference/shifter.bin");
    for (int pre : {1, 2, 4})
        for (float th : {.25f, .5f, 1.f})
            for (int a : {50, 100})
                for (int b : {0, 50, 100}) {
                    p.v[ShifterInput] = pre;
                    p.v[Threshold] = th;
                    p.v[Shape] = a;
                    p.v[Symmetry] = b;
                    pair.prepare(p.v);
                    for (int j = -32; j <= 32; j++)
                        obs.check<double>(pair.transfer(j / 32.));
                }
    obs.finish();
    obs.result("ClipShifter (fixed)", 1e-10);
    for (int i = 0; i < 15; i++) {
        obs.begin("Tests/Reference/silver%d.bin", i);
        path.prepare(48000, bank[i]);
        for (int j = 0; j < 14400; j++)
            obs.check<float>(path.wet(j ? 0 : .25f));
        obs.finish();
    }
    obs.result("Silver (wet channel)", 2e-6);
    p.v[Amp] = 1;
    for (auto &t : tones) {
        Amplifier a;
        a.prepare(t.hz, p.v);
        obs.begin("Tests/Reference/amp%d.bin", t.hz);
        for (int i = 0; i < 1200; i++) {
            double x = (i % 400 == 0 ? .25 : 0) + sin(i * .077) * .083;
            obs.check<double>(a.sample(x));
        }
        obs.finish();
    }
    obs.result("AMPER (neutral)", 1e-6);
}
