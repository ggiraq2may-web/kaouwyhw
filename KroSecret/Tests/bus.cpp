#include "../Mobile/Sound.hpp"
#include <cassert>
#include <iostream>
int main() {
    auto bus = std::make_shared<kro::Sound>();
    int16_t pcm[960];
    for (auto &x : pcm)
        x = 11000;
    bus->interleaved(pcm, 480, 48000, 2);
    for (auto x : pcm)
        assert(x == 0);
    bus->mute = false;
    for (auto &x : pcm)
        x = 4000;
    bus->interleaved(pcm, 480, 48000, 2);
    assert(bus->peak.load() > 0);
    bus->lock();
    bus->mute = false;
    for (auto &x : pcm)
        x = 0;
    for (int j = 0; j < 200; j++) {
        bus->interleaved(pcm, 480, 48000, 2);
        for (auto x : pcm)
            assert(x == 0);
    }
    std::cout << "Mute on entry and removal of pre-mute tails passed.\n";
}
