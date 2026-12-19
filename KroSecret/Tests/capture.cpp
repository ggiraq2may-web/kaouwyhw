#include "../Mobile/Preview.hpp"
#include <cassert>
#include <cmath>
#include <cstdio>

int main(int argc, char **) {
    using namespace kro;
    auto bus = std::make_shared<Sound>();
    Patch p;
    p.v[Silver] = 0;
    p.v[Boost] = 12;
    bus->set(p);
    float pcm[480], input[480], audition[480];
    for (int i = 0; i < 480; ++i) {
        input[i] = .04f * std::sin(i * 6.2831853f / 48);
        pcm[i] = input[i] * 32768;
    }
    bus->capture(pcm, 480, 48000);
    for (float x : pcm) assert(x == 0);
    bus->mute = false;
    auto player = std::make_shared<Preview>(input, 480, 48000, false, false);
    player->sound.set(p);
    player->render(audition, 480);
    for (int j = 0; j < 100; ++j) {
        for (int i = 0; i < 480; ++i) pcm[i] = input[i] * 32768;
        bus->capture(pcm, 480, 48000);
        for (int i = 0; i < 480; ++i) {
            assert(std::isfinite(pcm[i]) && std::abs(pcm[i]) < 32768);
            if (!j) assert(std::abs(pcm[i] * (.62f / 32768) - audition[i]) < 1e-6f);
            if (argc > 1) {
                int16_t sample = (int16_t)pcm[i];
                std::fwrite(&sample, sizeof(sample), 1, stdout);
            }
        }
    }
    assert(pcm[12] > 5000 && pcm[12] < 5300);
    bus->lock();
    bus->capture(pcm, 480, 48000);
    for (float x : pcm) assert(x == 0);
    for (int i = 0; i < 100; ++i) player->render(audition, 480);
    assert(player->done);
    if (argc == 1) puts("Capture gain, preview parity, decay and mute passed.");
}
