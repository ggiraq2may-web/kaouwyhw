// KroSecret | Dev @krofullpower
// Mono, floating-point, full scale +/-1. One Rack per capture stream.
// No heap work, locks, platform API calls or I/O on the audio thread.
#pragma once
#if defined(__wasm__)
extern "C" float powf(float, float), expf(float), sinf(float), log1pf(float), sinhf(float),
    log10f(float);
extern "C" double pow(double, double);
#else
#include <cmath>
#endif
namespace kro {
struct Room {
    float mix, room, roomHF, decay, ratio, early, pre, late, gap, size, diffusion, air, echoDepth,
        echoTime, modDepth, modTime, ref, flags;
};
static constexpr Room bank[] = {
#include "Bank.inc"
};
enum Param {
    Preset,
    Wet,
    Boost,
    Delay,
    Time,
    Repeat,
    Pitch,
    Clarity,
    Silver,
    Echo,
    Shift,
    Focus,
    Bypass,
    Power,
    Buzz,
    BuzzInput,
    BuzzCeiling,
    BuzzOutput,
    MaxClip,
    MaxPre,
    MaxCeiling,
    MaxPost,
    MaxMode,
    MaxAuto,
    Amp,
    VolumeOne,
    VolumeTwo,
    VolumeOut,
    Shifter,
    ShifterInput,
    Threshold,
    Shape,
    Symmetry,
    Cabinet,
    CabinetID,
    CabinetTrim,
    Tape,
    TapeID,
    TapeTrim,
    Count
};
struct Patch {
    float v[Count] = {6,  50, 0, 22, 220, 30, -3, 40, 1, 0, 0,   0,   0,   0, 0, 6,   .8f, -3, 0, 6,
                      -3, -3, 0, 0,  0,   0,  0,  0,  0, 2, .5f, 100, 100, 0, 0, -12, 0,   0,  -3};
};
inline float clip(float x, float lo, float hi) { return x >= lo ? (x <= hi ? x : hi) : lo; }
inline float mag(float x) { return x < 0 ? -x : x; }
inline float db(float x) { return powf(10.f, x * .05f); }
template <unsigned N> struct Ring {
    float buf[N];
    unsigned pos = 0, valid = 0;
    void clear() { valid = 0; }
    float at(unsigned d) const { return (d > 0 && d <= valid) ? buf[(pos - d) & (N - 1)] : 0; }
    float interp(float d) const {
        unsigned p = (unsigned)d;
        return at(p) + (d - p) * (at(p + 1) - at(p));
    }
    void put(float x) {
        buf[pos] = x;
        pos = (pos + 1) & (N - 1);
        if (valid < N)
            ++valid;
    }
};
inline double power64(double x, double y) { return pow(x, y); }
#include "Silver.hpp"
#include "Clippers.hpp"
#include "Amplifier.hpp"
#include "ResponseFilter.hpp"
struct Rack {
    SilverPath room;
    Amplifier amp;
    ResponseFilter cab, tape;
    Ring<65536> echo;
    Ring<8192> grain;
    int which = -1, rate = 0;
    float gain = 1, sensitivity = 1, env = 0, hp = 0, lp = 0, phase = 0;
    float slow = 0, fast = 0, highpass = 0, smooth = 0;
    bool wasEcho = false, wasPitch = false, wasSilver = false, wasBypass = false;
    float peak = 0;
    void reset() {
        room.clear();
        amp.clear();
        cab.reset();
        tape.reset();
        grain.clear();
        echo.clear();
        phase = env = lp = hp = peak = 0;
        gain = sensitivity = 1;
        which = -1;
    }
    void configure(int hz, int idx) {
        reset();
        which = idx;
        rate = hz;
        room.prepare(hz, bank[idx]);
        slow = 1 - expf(-1.f / (.085f * hz));
        fast = 1 - expf(-1.f / (.002f * hz));
        highpass = 1 - expf(-6.2831853f * 90.f / hz);
        smooth = 1 - expf(-1.f / (.009f * hz));
    }
    float shift(float x, float speed) {
        grain.put(x);
        const float window = .042f * rate;
        phase += (1 - speed) / window;
        if (phase < 0)
            phase += 1;
        if (phase >= 1)
            phase -= 1;
        float half = phase + .5f;
        if (half >= 1)
            half -= 1;
        float a = 1 - mag(2 * phase - 1);
        a = a * a * (3 - 2 * a);
        return grain.interp(4 + phase * window) * a + grain.interp(4 + half * window) * (1 - a);
    }
    void process(float *data, int n, int hz, const Patch &settings) {
        if (hz < 8000 || hz > 96000) {
            for (int i = 0; i < n; i++)
                data[i] = 0;
            peak = 0;
            return;
        }
        const float *v = settings.v;
        int idx = (int)clip(v[Preset], 0, 14);
        if (which < 0 || hz != rate) {
            configure(hz, idx);
        } else if (idx != which) {
            which = idx;
            room.prepare(hz, bank[idx]);
        }
        bool bypass = v[Bypass] > .5f, silverOn = v[Silver] > .5f, echoOn = v[Echo] > .5f;
        float pitch = clip(v[Pitch], -7, 7);
        bool pitchOn = v[Shift] > .5f && mag(pitch) > .01f;
        if (wasBypass != bypass) {
            configure(hz, idx);
            wasBypass = bypass;
        }
        if (wasSilver != silverOn) {
            room.clear();
            wasSilver = silverOn;
        }
        if (wasEcho != echoOn) {
            echo.clear();
            wasEcho = echoOn;
        }
        if (wasPitch != pitchOn) {
            grain.clear();
            phase = 0;
            wasPitch = pitchOn;
        }
        ClipperPair clippers{};
        clippers.prepare(v);
        amp.prepare(hz, v);
        cab.prepare(!bypass && v[Cabinet] > .5f, int(clip(v[CabinetID], 0, 60)), hz, v[CabinetTrim]);
        tape.prepare(!bypass && v[Tape] > .5f, 61 + int(clip(v[TapeID], 0, 7)), hz, v[TapeTrim]);
        float drive = 1.f + .01f * clip(v[Power], 0, 100);
        float f = v[Focus] > .5f ? clip(v[Clarity], 0, 100) * .01f : 0;
        float target = db(clip(v[Boost], -12, 18)), wet = clip(v[Wet], 0, 100) * .01f;
        float dw = clip(v[Delay], 0, 80) * .01f, fb = clip(v[Repeat], 0, 72) * .01f;
        int lag = int(clip(v[Time], 50, 500) * hz * .001f + .5f);
        float speed = powf(2.f, pitch / 12.f);
        peak = 0;
        for (int i = 0; i < n; i++) {
            float x = data[i];
            if (!(x >= -4 && x <= 4))
                x = 0;
            if (!bypass) {
                gain += smooth * (target - gain);
                sensitivity += smooth * (drive - sensitivity);
                x *= sensitivity;
                if (amp.on)
                    x = float(amp.sample(x));
                if (cab.active)
                    x = cab.tick(x);
                if (tape.active)
                    x = tape.tick(x);
                x = clippers.tick(x);
                hp += highpass * (x - hp);
                x -= hp * f;
                lp += .25f * (x - lp);
                x += .58f * f * (x - lp);
                if (pitchOn)
                    x = shift(x, speed);
                if (echoOn) {
                    float d = echo.at(lag);
                    // The fader controls new sends, never an existing feedback tail.
                    echo.put(dw * x + fb * d);
                    x += d;
                }
                if (silverOn)
                    x += room.wet(wet * x); // Keep advancing the tail at zero send.
                x *= gain;
                env += (mag(x) - env) * (mag(x) > env ? fast : slow);
                if (env > .35f)
                    x *= .24f + .76f * (.35f / env);
            }
            // Fixed output ceiling is independent of bypass.
            float a = mag(x);
            if (a > .74f) {
                float d = a - .74f;
                x = (x < 0 ? -1.f : 1.f) * (.74f + .15f * d / (.15f + d));
            }
            if (mag(x) > peak)
                peak = mag(x);
            data[i] = x;
        }
    }
};
} // namespace kro
