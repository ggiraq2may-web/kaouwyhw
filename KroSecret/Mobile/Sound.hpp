#pragma once
#include "../Core/Rack.hpp"
#include <atomic>
#include <cstdint>
#include <memory>
#include <algorithm>
#include <cstring>

namespace kro {
// Only the capture callback owns the delay lines. Each new call starts muted.
struct Sound {
    Rack rack{};
    std::atomic<float> settings[Count], peak{0};
    std::atomic<bool> mute{true}, discard{true};
    std::atomic<unsigned> cycles{0};
    Sound() { set(Patch{}); }
    void set(const Patch &p) {
        for (int i = 0; i < Count; i++)
            settings[i].store(p.v[i], std::memory_order_relaxed);
    }
    void lock() {
        mute = true;
        discard = true;
        peak = 0;
    }
    void run(float *x, int n, int hz) {
        ++cycles;
        if (discard.exchange(false))
            rack.reset();
        if (mute) {
            std::memset(x, 0, n * sizeof(float));
            return;
        }
        Patch p;
        for (int i = 0; i < Count; i++)
            p.v[i] = settings[i].load(std::memory_order_relaxed);
        rack.process(x, n, hz, p);
        if (mute) {
            std::memset(x, 0, n * sizeof(float));
            return;
        }
        if (peak.load() < rack.peak)
            peak = rack.peak;
    }
    // LiveKit AudioBuffer channels are planar floats in signed PCM16 units.
    void capture(float *mic, int n, int hz) {
        if (!mic || n <= 0)
            return;
        for (int i = 0; i < n; ++i)
            mic[i] *= 1.f / 32768.f;
        run(mic, n, hz);
        for (int i = 0; i < n; ++i)
            mic[i] *= 32768.f;
    }
    void interleaved(int16_t *data, uint64_t n, int hz, uint64_t ch) {
        if (!data || !ch)
            return;
        float block[512];
        while (n) {
            int frames = int(std::min<uint64_t>(512, n));
            for (int k = 0; k < frames; k++)
                block[k] = data[k * ch] / 32768.f;
            run(block, frames, hz);
            for (int k = 0; k < frames; k++)
                for (uint64_t j = 0; j < ch; j++)
                    data[k * ch + j] = (int16_t)(block[k] * 32767.f);
            data += ch * frames;
            n -= frames;
        }
    }
};
using Bus = std::shared_ptr<Sound>;
} // namespace kro
