// Mono transfer curves. Gain controls here use the same units as the source
// controls. The common output compressor and the final limiter are separate.
struct ClipperPair {
    bool buzz, maximum, shifter;
    double shiftInput, threshold, shape, symmetry;
    double transfer(double x) const {
        bool negative = x < 0;
        double driven = (negative ? -x : x) * shiftInput;
        if (driven >= threshold) {
            double d = (driven - threshold) * shape;
            driven -= negative ? (symmetry * symmetry) * d : d;
        }
        return negative ? -driven : driven;
    }
    int mode;
    float input, ceiling, output, pre, limit, post, compensate, knee;
    static float level(float d) { return d > -100.f ? db(d) : 0.f; }
    void prepare(const float *v) {
        buzz = v[Buzz] > .5f;
        maximum = v[MaxClip] > .5f;
        shifter = v[Shifter] > .5f;
        if (shifter) {
            shiftInput = clip(v[ShifterInput], 1.f, 4.f);
            threshold = clip(v[Threshold], .05f, 1.f);
            shape = clip(v[Shape], 0, 100) / 100.;
            symmetry = .6 + .4 * (clip(v[Symmetry], 0, 100) / 100.);
        }
        if (buzz) {
            input = db(clip(v[BuzzInput], -12, 24));
            ceiling = clip(v[BuzzCeiling], .01f, 1.f);
            output = db(clip(v[BuzzOutput], -24, 12));
        }
        if (maximum) {
            const float in = clip(v[MaxPre], -18, 24), cap = clip(v[MaxCeiling], -24, 0);
            pre = level(in);
            limit = level(cap);
            post = level(clip(v[MaxPost], -24, 12));
            mode = int(clip(v[MaxMode], 0, 2));
            knee = cap * 2.f;
            compensate = 1.f;
            if (v[MaxAuto] > .5f) {
                if (mode == 1) {
                    if (in > 0)
                        compensate = level(-log1pf(in) - .5f * in);
                } else {
                    if (mode == 2)
                        compensate = 1.2f;
                    compensate *= level(5.f * sinhf(cap / -17.f));
                }
            }
        }
    }
    float buzzCut(float x) const { return clip(x * input, -ceiling, ceiling) * output; }
    float clipmax(float x) const {
        x *= pre;
        if (mode == 1) {
            x = ((x * x + 27.f) * x) / ((9.f * x) * x + 27.f);
            x *= compensate;
        } else if (mode == 2 && mag(x) > 0) {
            float a = 20.f * log10f(mag(x));
            if (a > knee)
                x *= level((a - knee) * -.25f);
        }
        x = clip(x, -limit, limit);
        if (mode != 1)
            x *= compensate;
        return x * post;
    }
    float tick(float x) const {
        if (buzz)
            x = buzzCut(x);
        if (shifter)
            x = float(transfer(x));
        if (maximum)
            x = clipmax(x);
        return x;
    }
};
