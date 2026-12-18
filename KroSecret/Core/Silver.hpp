// Kro · Dev @krofullpower. Mono LINE path, derived from the supplied console.
// Use delay offsets, not a walk over buffers, so a mute can clear state in O(1).
struct SilverPath {
    struct Comb {
        Ring<8192> line;
        int read;
        float memory, feedback, loss;
    };
    Comb combs[8];
    Ring<2048> diffuser[4];
    Ring<65536> history;
    int allRead[4], taps[6], feed;
    float levels[6], inputGain, brightLoss, earlyGain, lateGain, diffusion;
    float previous, angle, increment, swing;
    void clear() {
        history.clear();
        for (auto &c : combs) {
            c.line.clear();
            c.memory = 0;
        }
        for (auto &d : diffuser)
            d.clear();
        previous = angle = 0;
    }
    void prepare(int rate, const Room &r) {
        clear();
        const int lengths[] = {1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617};
        const int ap[] = {556, 441, 341, 225};
        const float scale = rate / 44100.f;
        const float size = r.size / 25.f + .6f;
        for (int k = 0; k < 8; k++) {
            Comb &c = combs[k];
            int n = int(lengths[k] * scale * size);
            if (n < 8)
                n = 8;
            c.read = n - 1;
            float rt = r.decay < .05f ? .05f : r.decay;
            c.feedback = clip(powf(10.f, ((float(n) / rate) * -2.69999981f) / rt), 0, .9995f);
            float hf = r.ratio >= 1 ? 1.f : powf(c.feedback, 1.f / r.ratio - 1.f);
            c.loss = hf < .02f ? .96f : clip((1.f - hf) / (1.f + hf), 0, .96f);
        }
        for (int i = 0; i < 4; i++)
            allRead[i] = int(ap[i] * scale) - 1;
        diffusion = .5f + .1f * r.diffusion;
        feed = int(r.gap * rate);
        if (feed < 1)
            feed = 1;
        float spacing = r.size * .006f / 12.f + .0085f;
        for (int i = 0; i < 6; i++) {
            taps[i] = int((r.pre + (.41f * i + .12f) * spacing) * rate);
            if (taps[i] < 1)
                taps[i] = 1;
            levels[i] = float(power64(.76, i)) * (i % 2 ? -1.f : 1.f) * (.45f * r.diffusion + .55f);
        }
        inputGain = powf(10.f, r.room / 2000.f);
        brightLoss = clip(1.f - powf(10.f, r.roomHF / 2000.f), 0, .95f);
        earlyGain = powf(10.f, r.early / 2000.f);
        lateGain = powf(10.f, r.late / 2000.f);
        increment = .15f * 6.28318548f / rate;
        swing = 2.f + .06f * r.size;
    }
    float wet(float x) {
        previous = inputGain * x * (1.f - brightLoss) + brightLoss * previous;
        history.put(previous);
        float reflections = 0;
        for (int i = 0; i < 6; i++)
            reflections += levels[i] * history.at(taps[i]);
        float seed = history.at(feed), sum = 0;
        angle += increment;
        if (angle > 6.283185307179586)
            angle = float(angle - 6.283185307179586);
        int step = int((sinf(angle) * .5f + .5f) * swing);
        for (int i = 0; i < 8; i++) {
            auto &c = combs[i];
            float delayed = c.line.at(c.read - (i == 5 ? step : 0));
            c.memory = (1.f - c.loss) * delayed + c.loss * c.memory;
            if (mag(c.memory) < 1.e-24f)
                c.memory = 0.f;
            c.line.put(clip(seed + c.memory * c.feedback, -8.f, 8.f));
            sum += delayed;
        }
        sum *= .125f;
        for (int i = 0; i < 4; i++) {
            float y = diffuser[i].at(allRead[i]);
            float u = sum + diffusion * y;
            diffuser[i].put(mag(u) < 1.e-24f ? 0.f : u);
            sum = y - u * diffusion;
        }
        return sum * lateGain + reflections * earlyGain;
    }
};
