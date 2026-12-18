#include "Rack.hpp"
static kro::Rack rack;
static kro::Patch patch;
static float scratch[4096];
extern "C" {
void clear() { rack.reset(); }
float *block() { return scratch; }
float *params() { return patch.v; }
float render(int n, int rate) {
    if (n < 1 || n > 4096)
        return 0;
    rack.process(scratch, n, rate, patch);
    return rack.peak;
}
}
