#pragma once
#include "Sound.hpp"
#include <vector>

namespace kro {
// A private rack per audition. No WebKit, allocations or UI calls in render().
struct Preview {
    Sound sound;
    std::vector<float> samples;
    const int rate;
    const bool dry, loop;
    size_t pos = 0, quiet = 0;
    std::atomic<bool> done{false};

    Preview(const void *bytes, size_t count, int hz, bool original, bool repeat)
        : samples(count), rate(hz), dry(original), loop(repeat) {
        std::memcpy(samples.data(), bytes, count * sizeof(float));
        sound.mute = false;
    }
    void render(float *out, int n) {
        if (done || samples.empty()) {
            std::fill_n(out, n, 0.f);
            return;
        }
        for (int i = 0; i < n; ++i) {
            float x = pos < samples.size() ? samples[pos] : 0;
            if (loop && pos < samples.size())
                x *= std::min<size_t>({128, pos, samples.size()-1-pos}) / 128.f;
            out[i] = x;
            if (++pos >= samples.size() + rate * 65 / 100 && loop)
                pos = 0;
        }
        if (dry)
            sound.settings[Bypass] = 1;
        sound.run(out, n, rate);
        for (int i = 0; i < n; ++i)
            out[i] *= .62f;
        if (!loop && pos >= samples.size()) {
            quiet = sound.rack.peak < .000015f ? quiet + n : 0;
            if (dry || quiet > rate * .85 || pos > samples.size() + rate * 36)
                done = true;
        }
    }
};
}
