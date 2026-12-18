// Mono causal FIR. The first 256 taps run directly. Uniform FFT partitions
// supply the rest with no extra buffering latency. Build only the next kernel
// partition at each boundary to avoid a large spike when switching a profile.
struct Profile {
    int offset, frames, hz;
};
#include "Impulses.inc"
struct ResponseFilter {
    static constexpr unsigned B = 256, N = B * 2, M = 260;
    struct Complex {
        float r, i;
    };
    struct Frame {
        Complex v[N];
    };
    Frame spectra[M], past[M], scratch;
    Complex roots[B];
    unsigned reverse[N];
    float tail[B], overlap[B], direct[B], in[B];
    unsigned ready = 0, position = 0, parts = 0, cursor = 0, valid = 0;
    int index = -1, hz = 0;
    bool active = false;
    float level = 1;
    void reset() {
        position = cursor = valid = 0;
        for (unsigned i = 0; i < B; i++) {
            in[i] = 0;
            tail[i] = 0;
            overlap[i] = 0;
        }
    }
    void fft(Frame &a, bool backward) {
        for (unsigned j = 0; j < N; j++) {
            unsigned k = reverse[j];
            if (k > j) {
                auto u = a.v[k];
                a.v[k] = a.v[j];
                a.v[j] = u;
            }
        }
        for (unsigned size = 2; size <= N; size <<= 1) {
            unsigned half = size / 2;
            for (unsigned j = 0; j < N; j += size) {
                for (unsigned k = 0; k < half; k++) {
                    auto a0 = a.v[j + k], a1 = a.v[j + k + half], w = roots[k * (N / size)];
                    if (backward)
                        w.i = -w.i;
                    float re = a1.r * w.r - a1.i * w.i, im = a1.r * w.i + a1.i * w.r;
                    a.v[j + k] = {a0.r + re, a0.i + im};
                    a.v[j + k + half] = {a0.r - re, a0.i - im};
                }
            }
        }
    }
    static float raw(const Profile &p, int i) {
        if (i < 0 || i >= p.frames)
            return 0;
        float y;
        __builtin_memcpy(&y, samples + p.offset + 4 * i, 4);
        return y;
    }
    float tap(unsigned j) const {
        const Profile &p = profiles[index];
        if (p.hz == hz)
            return raw(p, j);
        // Resample the response only, never the live microphone block.
        const double u = double(j) * p.hz / hz;
        const int center = int(u);
        const float bw = hz < p.hz ? float(hz) / p.hz : 1.f;
        const int radius = hz < p.hz ? int(9.f / bw) : 9;
        float sum = 0.f;
        for (int k = center - radius + 1; k <= center + radius; k++) {
            float x = float(u - k);
            if (mag(x) >= radius)
                continue;
            float v = 3.14159265f * x, t = v * bw;
            float sinc = mag(t) < .00001f ? 1.f : sinf(t) / t;
            float w = .5f + .5f * sinf(1.57079633f + v / radius);
            sum += raw(p, k) * sinc * bw * w;
        }
        return sum * float(p.hz) / hz;
    }
    void prepare(bool enabled, int profile, int rate, float trim) {
        if (!enabled) {
            if (active)
                reset();
            active = false;
            return;
        }
        if (!active)
            reset();
        active = true;
        level = db(clip(trim, -30, 6));
        if (profile == index && rate == hz)
            return;
        if (index < 0) {
            for (unsigned k = 0; k < B; k++) {
                float theta = -6.28318530718f * float(k) / N;
                roots[k] = {sinf(theta + 1.570796327f), sinf(theta)};
            }
            for (unsigned k = 0; k < N; k++) {
                unsigned r = 0;
                for (unsigned i = 1; i < N; i <<= 1)
                    r = 2 * r + !!(k & i);
                reverse[k] = r;
            }
        }
        index = profile;
        hz = rate;
        const auto &p = profiles[index];
        parts = unsigned((double(p.frames) * hz / p.hz + 10) / B);
        if (parts > M)
            parts = M;
        ready = 0;
        reset();
        for (unsigned i = 0; i < B; i++)
            direct[i] = tap(i);
    }
    void next() {
        if (ready < parts) {
            Frame &f = spectra[ready];
            for (unsigned j = 0; j < N; j++)
                f.v[j] = {j < B ? tap((ready + 1) * B + j) : 0.f, 0.f};
            fft(f, false);
            ++ready;
        }
        Frame &x = past[position];
        for (unsigned j = 0; j < N; j++) {
            x.v[j] = {j < B ? in[j] : 0.f, 0.f};
            scratch.v[j] = {0, 0};
        }
        fft(x, false);
        if (valid < parts)
            ++valid;
        for (unsigned k = 0; k < valid; k++) {
            Frame &h = spectra[k], &y = past[(position + M - k) % M];
            for (unsigned j = 0; j < N; j++) {
                const auto a = h.v[j], b = y.v[j];
                scratch.v[j].r += a.r * b.r - a.i * b.i;
                scratch.v[j].i += a.r * b.i + a.i * b.r;
            }
        }
        fft(scratch, true);
        for (unsigned j = 0; j < B; j++) {
            tail[j] = overlap[j] + scratch.v[j].r / N;
            overlap[j] = scratch.v[j + B].r / N;
        }
        position = (position + 1) % M;
    }
    float tick(float x) {
        in[cursor] = x;
        float sum = tail[cursor];
        for (unsigned j = 0; j < B; j++)
            sum += direct[j] * in[(cursor - j) & (B - 1)];
        if (++cursor == B) {
            cursor = 0;
            next();
        }
        return sum * level;
    }
};
