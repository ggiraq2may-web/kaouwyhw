// Channel 1. Three fixed tone sections obtained from unit-state response
// measurements at neutral controls. Gains remain controllable in decibels.
struct ToneBank {
    int hz;
    double taps[3][7];
};
static constexpr ToneBank tones[] = {
#include "Neutral.inc"
};
static constexpr double response[] = {
#include "Response.inc"
};
struct Tone {
    double a = 0, b = 0, c = 0;
    double filter(double x, const double *f) {
        double w = x + (f[0] * a + f[1] * b + f[2] * c);
        if (w < 1.e-23 && w > -1.e-23)
            w = 0;
        double result = w * f[3] + a * f[4] + b * f[5] + c * f[6];
        c = b;
        b = a;
        a = w;
        return result;
    }
    void clear() { a = b = c = 0; }
};
struct Amplifier {
    const ToneBank *bank = nullptr;
    Tone first, second, third;
    double lastX = 0, lastY = 0, scale = 0, feedback = 0, v1 = 1, v2 = 1, out = 1;
    bool on = false;
    void clear() {
        lastX = lastY = 0;
        first.clear();
        second.clear();
        third.clear();
    }
    void prepare(int hz, const float *p) {
        if (!bank || bank->hz != hz) {
            bank = nullptr;
            for (auto &t : tones)
                if (t.hz == hz) {
                    bank = &t;
                    break;
                }
            const double warp = hz * 2.08239893776058e-05, other = .00044850987492112;
            scale = (hz * .0355244270421396 - hz * .03545337818805532) / (warp + other);
            feedback = (warp - other) / (warp + other);
            clear();
        }
        bool next = bank && p[Amp] > .5f;
        if (next != on)
            clear();
        on = next;
        if (on) {
            v1 = power64(10, clip(p[VolumeOne], -18, 24) / 20.);
            v2 = power64(10, clip(p[VolumeTwo], -18, 24) / 20.);
            out = power64(10, clip(p[VolumeOut], -18, 12) / 20.);
        }
    }
    static double lookup(double k, int start, int n) {
        if (k >= n - 1)
            return response[start + n - 1];
        int j = int(k);
        return response[start + j] * (1. - (k - j)) + response[start + j + 1] * (k - j);
    }
    double sample(double x) {
        auto &f = bank->taps;
        x = first.filter(x, f[0]);
        double y = scale * (x - lastX) + feedback * lastY;
        lastX = x;
        lastY = y;
        double v = (y < 0 ? -y : y) * v1;
        double u = lookup(v / (v + 3.) * 101.97000122070312, 0, 100);
        double z = lookup(u * v2 * 142.14300537109375, y > 0 ? 100 : 300, 200);
        z = second.filter(y > 0 ? -z : z, f[1]);
        return third.filter(z, f[2]) * out;
    }
};
