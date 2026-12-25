// Turns raw sound into the handful of numbers the scenes use. No Windows code here, so it can be tested anywhere.
struct Beat {
    static constexpr float IDLE = 30;                       // seconds of silence before the built-in beat takes over
    enum { N = 2048, BANDS = 32 };
    float ring[N] = {}, spec[BANDS] = {}, rate = 48000, agc = 0.02f, bassMax = 0.02f;
    int pos = 0; float lp1 = 0, lp2 = 0, env = 0, peak = 0, loud = 0, prev = 0, avg = 0;      // low end, followed sample by sample
    float punch = 0, mid = 0, high = 0, live = 1, quiet = 0, go = 0;      // quiet: seconds since the last sound. live: 1 = follow the music, 0 = built-in beat
    double count = 0, last = -10, gap = 60 / 128.0, clock = 0, corr = 0;
    enum { H = 600 }; float on[H] = {}, hard[H] = {}, tickMax = 0, tickPrev = 0; int hp = 0, tickN = 0, ticks = 0, solved = 0;   // 6 s of low-end onsets at 100 per second
    void feed(const float* s, int n, int ch) {
        float a = 1 - expf(-6.2832f * 130 / rate), rel = expf(-1 / (0.055f * rate));
        for (int i = 0; i < n; i++, s += ch) {
            float m = ch > 1 ? (s[0] + s[1]) * 0.5f : s[0]; ring[pos] = m; pos = (pos + 1) % N;
            lp1 += (m - lp1) * a; lp2 += (lp1 - lp2) * a; env = std::max(fabsf(lp2), env * rel); peak = std::max(peak, env); loud = std::max(loud, fabsf(m));
            tickMax = std::max(tickMax, env); if (++tickN >= rate / 100) { float lv = std::min(1.f, tickMax / bassMax); on[hp] = std::max(0.f, tickMax - tickPrev) / bassMax; hard[hp] = on[hp] * lv * lv * lv;    /* loudest hits count most, so kicks beat off-beat bass */ hp = (hp + 1) % H; tickPrev = tickMax; tickMax = 0; tickN = 0; ticks++; }
        }
    }
    static void fft(float* re, float* im, int n) {
        for (int i = 1, j = 0; i < n; i++) { int b = n >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { std::swap(re[i], re[j]); std::swap(im[i], im[j]); } }
        for (int len = 2; len <= n; len <<= 1) {
            float an = -6.2831853f / len, wr = cosf(an), wi = sinf(an);
            for (int i = 0; i < n; i += len) { float cr = 1, ci = 0; for (int k = 0; k < len / 2; k++) { int a = i + k, b = a + len / 2; float tr = re[b] * cr - im[b] * ci, ti = re[b] * ci + im[b] * cr; re[b] = re[a] - tr; im[b] = im[a] - ti; re[a] += tr; im[a] += ti; float t = cr * wr - ci * wi; ci = cr * wi + ci * wr; cr = t; } }
        }
    }
    // which steady pulse explains the last six seconds best, and where in it are we now?
    void lock() {
        static float o[H], w[H]; float sum = 0; for (int i = 0; i < H; i++) w[i] = hard[(hp + i) % H] + (i ? 0.5f * hard[(hp + i - 1) % H] : 0) + (i < H - 1 ? 0.5f * hard[(hp + i + 1) % H] : 0); for (int i = 0; i < H; i++) { o[i] = on[(hp + i) % H] * 0.5f + on[(hp + i + 1 < hp + H ? hp + i + 1 : hp + i) % H] * 0.25f + on[(hp + (i ? i - 1 : 0)) % H] * 0.25f; sum += o[i]; } if (sum <= 0) return;
        float best = -1, bestL = 0, bestP = 0;
        auto comb = [&](const float* o, float L, float& ph) { float top = -1; for (float p = 0; p < L; p += 1) { float v = 0; int c = 0; for (float x = H - 1 - p; x >= 1; x -= L) { int k = (int)(x + 0.5f); v += o[k] * (0.4f + 0.6f * x / H); c++; } v /= sqrtf((float)c); if (v > top) { top = v; ph = p; } } return top; };
        for (float bpm = 82; bpm < 176; bpm += 1.5f) { float L = 6000 / bpm, p, v = comb(o, L, p) * expf(-powf(log2f(bpm / 126) / 1.1f, 2)); if (fabsf(L / 100 - (float)gap) < 0.02f) v *= 1.12f; if (v > best) { best = v; bestL = L; bestP = p; } }
        float c0 = 6000 / bestL; best = -1; for (float bpm = c0 - 1; bpm <= c0 + 1; bpm += 0.2f) { float L = 6000 / bpm, p, v = comb(o, L, p); if (v > best) { best = v; bestL = L; bestP = p; } }
        float heavy = comb(w, bestL, bestP), stay = 0, was = (float)((count + corr) - floor(count + corr)) * bestL;       // only change our mind about where the beat is for a clearly better answer
        for (float p = was - 4; p <= was + 4; p += 1) { float v = 0, x = H - 1 - (p < 0 ? p + bestL : p); int c = 0; for (; x >= 1; x -= bestL) { int k = std::min((int)(x + 0.5f), H - 1); v += w[k] * (0.4f + 0.6f * x / H); c++; } v /= sqrtf((float)std::max(c, 1)); if (v > stay) { stay = v; if (v * 1.18f > heavy) bestP = p; } }
        double g = bestL / 100; gap = fabs(g - gap) < 0.02 ? gap + (g - gap) * 0.35 : g;
        double e = count + corr - bestP / bestL; e -= floor(e + 0.5); corr -= fabs(e) < 0.02 ? 0 : e * 0.6;
    }
    void frame(float dt) {
        clock += dt; bool sound = loud > 0.0008f; loud = 0; quiet = sound ? 0 : quiet + dt;
        live = quiet < IDLE ? std::min(1.f, live + dt * 3) : std::max(0.f, live - dt * 0.5f);              // silence: hold still first, and only then bring in the built-in beat
        go += ((quiet < 1.2f ? 1.f : 0.f) - go) * (1 - expf(-dt * 3));
        // kicks: a jump in the low end well above its recent average
        bassMax = std::max(std::max(bassMax * expf(-dt / 7), peak), 0.004f); float b = peak / bassMax; peak = 0; bool kick = sound && b > 0.38f && b > avg * 1.30f && b - prev > 0.10f && clock - last > 0.27;
        prev += (b - prev) * (b < prev ? 1 - expf(-dt * 22) : 1); avg += (b - avg) * (1 - expf(-dt * 2.2f));
        if (kick) { last = clock; punch = 1; }
        punch = std::max(punch * expf(-dt * 5.5f), sound ? 0.42f * b * b : 0.f);
        if (ticks - solved >= 50 && quiet < 1) { solved = ticks; lock(); }
        double d = corr * (1 - exp(-dt * 6.0)); corr -= d; count += std::max(0.0, dt * (quiet < IDLE ? go / gap : (1 - live) * 128 / 60.0) + (quiet < 1 ? d : 0));      // slides into step, never runs backwards
        if (!sound) { for (float& v : spec) v *= expf(-dt * 7); mid *= expf(-dt * 7); high *= expf(-dt * 7); return; }
        static float re[N], im[N]; for (int i = 0; i < N; i++) { re[i] = ring[(pos + i) % N] * (0.5f - 0.5f * cosf(6.2831853f * i / N)); im[i] = 0; }
        fft(re, im, N); float raw[BANDS], top = 0, hz = rate / N;
        for (int k = 0; k < BANDS; k++) {
            float f0 = 42 * powf(300.f, k / (float)BANDS), f1 = 42 * powf(300.f, (k + 1) / (float)BANDS), m = 0; int a = std::max(1, (int)(f0 / hz)), z = std::min(N / 2 - 1, std::max(a, (int)(f1 / hz)));
            for (int i = a; i <= z; i++) m = std::max(m, re[i] * re[i] + im[i] * im[i]); raw[k] = sqrtf(m) / N * 4 * powf(f0 / 100, 0.42f); top = std::max(top, raw[k]);
        }
        agc = std::max(std::max(agc * expf(-dt / 6), top), 0.003f); float M = 0, Hh = 0;
        for (int k = 0; k < BANDS; k++) { float v = powf(std::min(1.f, raw[k] / agc), 0.65f); spec[k] += (v - spec[k]) * (1 - expf(-dt * (v > spec[k] ? 38 : 8))); if (k >= 9 && k < 21) M += spec[k] / 12; if (k >= 21) Hh += spec[k] / 11; }
        mid = M; high = Hh;
    }
};
