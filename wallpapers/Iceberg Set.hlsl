// Iceberg Set - a penguin DJ playing to a very cold crowd, on beat
// scale: 4
// fps: 60
// tags: animals, snow, pixel, party
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float lv(float i) { float s = (0.18 + 0.62 * n1(iTime * 2.6 + i * 1.9)) * (0.62 + 0.50 * iPulse() * exp(-i * 0.09)) * (1 - i * 0.012); return lerp(saturate(s), iBand(i), iAudio.w); }
static const float3 INK = float3(0.105, 0.085, 0.165);
float slant(float x) { return abs(x) < 1 ? x / (1 + 0.28 * x * x) : (x < 0 ? -1.5708 : 1.5708) - x / (x * x + 0.28); }
float bm(float2 a) { return a.x * 2 + a.y * 3 - a.x * a.y * 4; }
float dith(float2 p) { float2 a = floor(p); a -= 4 * floor(a / 4); float2 hi = floor(a / 2); return (4 * bm(a - 2 * hi) + bm(hi) + 0.5) / 16; }
float steps(float v, float n, float2 p) { return saturate(floor(saturate(v) * n + dith(p)) / n); }
float ell(float2 p, float2 c, float2 r) { return (length((p - c) / r) - 1) * min(r.x, r.y); }
float cap(float2 p, float2 a, float2 b, float r) { float2 d = b - a, q = p - a; return length(q - d * saturate(dot(q, d) / dot(d, d))) - r; }
// light comes from the top left; the shadow edge is dithered
float3 lit(float3 k, float2 q, float2 c, float2 r, float2 p) { float l = dot((q - c) / r, float2(-0.50, 0.72)) + (dith(p) - 0.5) * 0.42; return l < -0.34 ? k * float3(0.70, 0.68, 0.80) : l > 0.66 ? saturate(k * 1.13 + 0.035) : k; }
float3 cloud(float3 c, float2 p, float2 o, float s, float3 k)
{
    float2 q = (p - floor(o)) / s; if (abs(q.x) > 30 || abs(q.y) > 18) return c; float d = min(min(ell(q, float2(-11, 0), float2(12, 8)), ell(q, float2(2, 5), float2(12, 11))), min(ell(q, float2(14, 0), float2(11, 7)), cap(q, float2(-15, -3), float2(17, -3), 4.5)));
    if (d < 0) c = q.y < -3.5 + 2.2 * dith(p) ? k * float3(0.80, 0.85, 0.96) : k; return c;
}
// hat: 1 beanie, 2 scarf, 3 headphones, 4 folded towel, 5 party hat. arm: 0 down .. 1 up. ang: lean in radians
float3 penguin(float3 c, float2 p, float2 o, float s, float dir, float ang, float arm, float hat, float id, float t)
{
    float2 q = (p - o) / s; if (length(q - float2(0, 0)) > 62) return c; q = float2(q.x * cos(ang) - q.y * sin(ang), q.x * sin(ang) + q.y * cos(ang)); q.x *= dir;
    float2 wa = float2(-12, 22), wb = wa + 14 * float2(-0.55 - 0.35 * arm, -0.85 + 1.65 * arm), va = float2(11, 21), vb = va + 13 * float2(0.62 + 0.25 * arm, -0.80 + 1.60 * arm);
    float body = ell(q, float2(0, 16), float2(13.5, 16)), head = ell(q, float2(1, 34), float2(11.5, 10.5)), w1 = cap(q, wa, wb, 3.2), w2 = cap(q, va, vb, 3.0), ft = min(ell(q, float2(-5, 0.5), float2(5.5, 2.4)), ell(q, float2(7, 0.5), float2(5.5, 2.4))), beak = cap(q, float2(9, 32), float2(14, 31), 1.7);
    float all = min(min(min(body, head), min(w1, w2)), min(ft, beak)); float3 navy = float3(0.205, 0.235, 0.405), orange = float3(1.0, 0.63, 0.22);
    float top = hat < 1.5 && hat > 0.5 ? min(ell(q, float2(0, 42), float2(10.5, 6.5)), ell(q, float2(-1, 50), float2(3.2, 3.2))) : hat > 3.5 && hat < 4.5 ? cap(q, float2(-6, 45), float2(7, 45), 2.7) : hat > 4.5 ? max(abs(q.x + 0.5) - (58 - q.y) * 0.42, 43 - q.y) : 99; all = min(all, top);
    if (all > 1.25) return c; c = INK;
    if (ft < 0) c = orange * (q.y < 0 ? 0.80 : 1); if (w1 < 0) c = navy * 0.86; if (body < 0) c = lit(navy, q, float2(0, 16), float2(13.5, 16), p); if (ell(q, float2(4, 14), float2(9, 12.5)) < 0) c = lit(float3(0.96, 0.96, 1.0), q, float2(3, 14), float2(10, 13), p);
    if (head < 0) c = lit(navy, q, float2(1, 34), float2(11.5, 10.5), p); if (min(ell(q, float2(7, 34.5), float2(5.4, 5.6)), ell(q, float2(4, 30.5), float2(7, 4.6))) < 0 && head < -0.7) c = float3(0.97, 0.97, 1.0);
    float bl = frac(t * 0.21 + id * 0.37) > 0.965 ? 1 : 0; if (abs(q.x - 6.5) < 1.35 && abs(q.y - 35.5) < (bl > 0 ? 0.55 : 2.3)) c = INK; if (bl < 1 && abs(q.x - 6.1) < 0.6 && abs(q.y - 36.8) < 0.7) c = 1; if (ell(q, float2(3.4, 31), float2(2.3, 1.5)) < 0) c = float3(1.0, 0.66, 0.70);
    if (beak < 1.0) c = INK; if (beak < 0) c = orange; if (w2 < 1.0) c = INK; if (w2 < 0) c = lit(navy, q, (va + vb) / 2, float2(7, 9), p);
    if (hat > 0.5 && hat < 1.5) { if (top < 0) { c = lit(float3(0.93, 0.29, 0.33), q, float2(0, 42), float2(10, 7), p); if (q.y < 40.5) c = float3(0.97, 0.95, 0.95); if (q.y > 47) c = float3(0.97, 0.95, 0.95); } }
    if (hat > 1.5 && hat < 2.5) { if (abs(q.y - 25.5) < 2.7 && abs(q.x) < 12 || cap(q, float2(-8, 24), float2(-11, 13), 2.4) < 0) c = frac((q.x + q.y) / 6) < 0.5 ? float3(0.25, 0.64, 0.86) : float3(0.94, 0.95, 1.0); }
    if (hat > 2.5 && hat < 3.5) { float b2 = abs(length(q - float2(1, 34)) - 12.4); if (b2 < 1.5 && q.y > 35) c = float3(0.96, 0.32, 0.52); if (ell(q, float2(-3, 34), float2(4.6, 5.6)) < 0.9) c = INK; if (ell(q, float2(-3, 34), float2(4.6, 5.6)) < 0) c = lit(float3(0.96, 0.32, 0.52), q, float2(-3, 34), float2(4.6, 5.6), p); }
    if (hat > 3.5 && hat < 4.5 && top < 0) c = abs(q.y - 45) < 0.7 ? float3(0.44, 0.70, 0.90) : float3(0.97, 0.97, 0.98);
    if (hat > 4.5 && top < 0) c = frac((q.y + q.x * 0.5) / 5) < 0.5 ? float3(0.99, 0.80, 0.30) : float3(0.95, 0.36, 0.52);
    return c;
}
// turn: -1..1, squashes the body as it turns round. swim: tail and leg motion
float3 axolotl(float3 c, float2 p, float2 o, float s, float turn, float ang, float3 k, float3 g, float id, float sleep, float t)
{
    float2 q = (p - o) / s; if (length(q) > 58) return c; q = float2(q.x * cos(ang) + q.y * sin(ang), -q.x * sin(ang) + q.y * cos(ang)); q.x /= (turn < 0 ? -1 : 1) * max(abs(turn), 0.30);
    float m = t * (sleep > 0.5 ? 0.8 : 4.2) + id * 2, tl = saturate((-q.x - 12) / 30), cy = -2 + 5.0 * tl * sin(m - tl * 4.2) * (sleep > 0.5 ? 0.25 : 1), fin = q.x < -10 && q.x > -43 ? abs(q.y - cy) - (3.0 + 7.5 * sin(saturate((tl + 0.10) / 1.1) * 3.14159)) : 99;
    float body = cap(q, float2(8, -1.5), float2(-13, -2), 7.4), head = ell(q, float2(18, 1), float2(12.5, 10)), gl = 99, tip = 99;
    for (int i = 0; i < 3; i++) { float w = 1.3 * sin(m * 0.5 + i * 1.3), a = 1.62 + i * 0.52; float2 r = float2(12.5 - i * 1.8, 7.0 - i * 0.6), e = r + float2(cos(a), sin(a)) * (13.5 - i * 0.5) + float2(w * 0.5, w); gl = min(gl, cap(q, r, e, 1.25)); tip = min(tip, min(length(q - e) - 2.0, min(length(q - lerp(r, e, 0.66) - float2(-1.9, 0.6)) - 1.5, length(q - lerp(r, e, 0.50) - float2(1.7, 1.3)) - 1.4))); }
    float kick = 3 * sin(m), legs = min(cap(q, float2(7, -7), float2(5 + kick, -13), 1.9), cap(q, float2(-9, -7), float2(-12 - kick, -13), 1.9)), all = min(min(min(body, head), min(fin, legs)), min(gl, tip)); if (all > 1.2) return c; c = INK;
    if (fin < 0) c = lerp(k, g, 0.45) * (abs(q.y - cy) < 1.3 ? 0.82 : 1.05); if (legs < 0) c = k * 0.86;
    if (body < 0) { c = lit(k, q, float2(-2, -2), float2(20, 8), p); if (q.y < -5.5) c = saturate(k * 1.10 + 0.05); } if (head < 1.0 && q.x > 9) c = head > 0 ? INK : c; if (head < 0) { c = lit(k, q, float2(18, 1), float2(12.5, 10), p); if (q.y < -4.2 && q.x > 12) c = saturate(k * 1.08 + 0.07); }
    if (min(gl, tip) < 0.9 && head > 0.4) { c = INK; if (gl < 0) c = g * 0.84; if (tip < 0) c = g; }
    float bl = sleep > 0.5 || frac(t * 0.17 + id * 0.31) > 0.97 ? 1 : 0; for (int e2 = 0; e2 < 2; e2++) { float2 d = q - float2(e2 ? 26.5 : 16.5, 2.5); if (bl > 0) { if (abs(d.y + 0.35 * abs(d.x)) < 0.65 && abs(d.x) < 2.3) c = INK; } else { if (abs(d.x) < 1.5 && abs(d.y) < 2.2) c = INK; if (abs(d.x + 0.5) < 0.6 && abs(d.y - 1.2) < 0.7) c = 1; } if (ell(d, float2(e2 ? 1.6 : -2.6, -4.0), float2(2.1, 1.3)) < 0) c = lerp(k, float3(1.0, 0.42, 0.50), 0.62); }
    if (abs(q.y + 2.4 - 0.10 * (q.x - 21.5) * (q.x - 21.5)) < 0.65 && abs(q.x - 21.5) < 3.2) c = INK; if (h2(floor(q / 2.5) + id) > 0.90 && body < -2 && head > 1) c *= 0.88;
    return c;
}

float3 shade(float2 p, float t)
{
    float beat = iBeat, k = iPulse(), hop = abs(sin(3.14159 * beat)); float3 c = lerp(float3(0.27, 0.19, 0.46), float3(0.045, 0.055, 0.17), steps((p.y - 70) / 170, 9, p)); float2 s = floor(p / 2); if (h2(s) > 0.9965 && p.y > 110) c = lerp(c, 1, 0.55 + 0.35 * sin(t * 1.3 + h2(s + 4) * 80));
    // the aurora is the spectrum
    for (int l = 0; l < 2; l++) { float X = (p.x + 240) / 15 + l * 0.5, i = floor(X), f = frac(X); float v = lerp(lv(abs(i - 16) * 1.9), lv(abs(i + 1 - 16) * 1.9), f * f * (3 - 2 * f)), y0 = 148 + l * 16 + 10 * sin(p.x * 0.018 + t * 0.3 + l * 2), d = p.y - y0; float a = d > 0 ? saturate(1 - d / (14 + 84 * v)) : saturate(1 + d / 5); a *= 0.30 + 0.75 * v; if (dith(p + l) < a) c = lerp(c, lerp(l ? float3(0.36, 0.52, 1.0) : float3(0.24, 0.96, 0.70), float3(0.86, 0.36, 0.95), saturate(d / 74)), 0.62); }
    for (int b = 0; b < 6; b++) { float x = p.x - (-215 + b * 86 + 20 * h1(b + 1.0)), H = 34 + 40 * h1(b + 4.0), W = 34 + 20 * h1(b + 9.0), y = p.y - 88; float2 f = floor(float2(x, y) / 3) * 3; if (y > -4 && f.y < H - 6 * h1(floor(x / 9) + b) && abs(f.x) < W * (1 - 0.60 * f.y / H) + 4 * h1(floor(y / 6) + b)) c = f.x + f.y * 0.3 < 6 * (dith(p) - 0.5) ? float3(0.42, 0.46, 0.78) : float3(0.27, 0.29, 0.58); }
    for (int m = 0; m < 4; m++) { float sd = m < 2 ? -1 : 1, a = sd * (0.32 + 0.34 * (m % 2)) + 0.20 * sin(beat * 0.7854 + m * 1.7); float2 o = p - float2(sd * 78, 96), n = float2(sin(a), cos(a)); float al = dot(o, n), of = abs(o.x * n.y - o.y * n.x); if (al > 0 && dith(p) < (0.30 + 0.45 * k) * saturate(1 - of / (3 + al * 0.10)) * saturate(1 - al / 210)) c = lerp(c, 0.60 + 0.40 * cos(m * 1.7 + floor(beat / 4) * 1.3 + float3(0, 2.1, 4.2)), 0.72); }
    // ice stage
    if (p.y < 92) { float d = 92 - p.y; c = lerp(float3(0.80, 0.90, 1.0), float3(0.31, 0.45, 0.84), steps(d / 98, 8, p)); if (d < 2) c = float3(0.97, 0.99, 1.0); float ln = n1(p.x * 0.05 + d * 0.20) + n1(p.x * 0.021 - d * 0.13 + 7); if (frac(ln * 4) < 0.035) c = lerp(c, 1, 0.40); if (dith(p) < 0.45 * k * saturate(1 - length((p - float2(0, 66)) / float2(170, 40)))) c = lerp(c, 0.62 + 0.38 * cos(floor(beat) * 1.9 + float3(0, 2.1, 4.2)), 0.55); }
    // speakers cut from ice
    for (int e = -1; e <= 1; e += 2) { float2 q = p - float2(e * 104, 84); if (abs(q.x) < 26 && q.y > -1 && q.y < 82) { c = INK; if (abs(q.x) < 24.6 && q.y > 0.5 && q.y < 80.5) { c = q.x < -17 ? float3(0.79, 0.92, 1.0) : q.x > 18 ? float3(0.42, 0.60, 0.90) : float3(0.60, 0.78, 0.97); for (int w = 0; w < 2; w++) { float R = w ? 12 : 18, v = w ? lv(12) : lv(1); float2 z = q - float2(0, w ? 62 : 25); float r = length(z); if (r < R + 1.2) c = INK; if (r < R) { c = float3(0.22, 0.24, 0.42); if (r < R * 0.80) c = lit(float3(0.31, 0.34, 0.56), z, 0, R * 0.8, p); if (r < R * (0.30 + 0.16 * v)) c = float3(0.97, 0.42, 0.60); if (r > R * 0.80 && r < R * 0.88) c = lerp(c, float3(0.40, 0.95, 0.92), v); } } } } }
    // dj and decks
    float nod = floor(2.6 * hop); c = penguin(c, p, float2(0, 88 - nod), 1.22, fmod(floor(beat / 8), 2) < 0.5 ? 1 : -1, 0.05 * sin(3.14159 * beat), fmod(floor(beat / 4), 4) > 2.5 ? 0.55 + 0.40 * hop : 0.18 + 0.12 * hop, 3, 1, t);
    float2 q = p - float2(0, 80); if (abs(q.x) < 49 && q.y > -2 && q.y < 31) { c = INK; if (abs(q.x) < 47.6 && q.y > -0.6 && q.y < 29.6) { c = q.y > 25 ? float3(0.95, 0.98, 1.0) : lerp(float3(0.52, 0.70, 0.95), float3(0.72, 0.87, 1.0), steps(q.y / 25, 4, p)); float bi = floor((q.x + 40) / 5); if (abs(q.x) < 40 && q.y > 3 && q.y < 22) { c = float3(0.13, 0.13, 0.27); if (frac((q.x + 40) / 5) > 0.25 && q.y - 4 < 17 * lv(bi * 1.9) && frac(q.y / 3) > 0.3) c = lerp(float3(0.34, 0.95, 0.85), float3(0.98, 0.42, 0.68), (q.y - 4) / 17); } } } for (int d2 = -1; d2 <= 1; d2 += 2) { float2 z = (p - float2(d2 * 27, 111)) / float2(15, 4.2); float r = length(z); if (r < 1.12) c = INK; if (r < 0.96) c = float3(0.21, 0.21, 0.34) + (abs(frac(slant(z.y / (abs(z.x) + 0.01)) / 1.57 + beat * 0.5) - 0.5) < 0.12 ? 0.13 : 0); if (r < 0.34) c = d2 > 0 ? float3(1.0, 0.72, 0.30) : float3(0.38, 0.90, 0.86); }
    // front row
    for (int n = 0; n < 5; n++) { float x = -196 + n * 98 + (n > 2 ? 2 : 0), y = 21 + 11 * (n % 2), j = floor((5 + 4 * h1(n + 3.0)) * abs(sin(3.14159 * (beat * (n % 2 ? 0.5 : 1) + 0.07 * n)))); if (n == 2) continue; if (dith(p) < 0.5 && ell(p, float2(x, y), float2(17 - j * 0.6, 3.4)) < 0) c *= 0.70; c = penguin(c, p, float2(x, y + j), 1.05, x < 0 ? 1 : -1, 0.10 * sin(3.14159 * beat * 0.5 + n), 0.25 + 0.75 * step(0.45, frac(beat / 8 + n * 0.23)) * hop, n == 0 ? 5 : n == 1 ? 2 : n == 3 ? 1 : 0, n + 5, t); }
    // the guest who needs to stay wet
    float2 tb = float2(0, 18); float bo = floor(4 * hop); c = axolotl(c, p, tb + float2(-3, 36 + bo), 1.05, 1, 0.10 * sin(3.14159 * beat), float3(1.0, 0.71, 0.80), float3(0.98, 0.36, 0.52), 2, 0, t * 1.3); float2 v2 = p - tb; float wd = 33 + v2.y * 0.14; if (abs(v2.x) < wd + 1.3 && v2.y > -1.3 && v2.y < 29) { c = INK; if (abs(v2.x) < wd && v2.y > 0) { c = v2.y > 24 ? float3(0.46, 0.83, 0.98) : frac((v2.x + 60) / 11) < 0.12 ? float3(0.52, 0.32, 0.22) : lit(float3(0.80, 0.54, 0.35), v2, float2(0, 12), float2(36, 16), p); if (abs(v2.y - 7) < 1.8 || abs(v2.y - 19) < 1.8) c = float3(0.60, 0.65, 0.78); } } if (abs(v2.y - 28) < 1.4 && abs(v2.x) < wd - 2) c = frac((v2.x + t * 9) / 13) < 0.4 ? 1 : float3(0.66, 0.92, 1.0);
    for (int f = 0; f < 3; f++) { float zz = 12 + f * 6; float2 w = float2(p.x + t * (3 + f * 3) + 7 * sin(t * 0.4 + f), p.y + t * (12 + f * 8)), cl = floor(w / zz), o = w - cl * zz - zz * (0.2 + 0.6 * float2(h2(cl + f), h2(cl + 40 + f))); if (h2(cl * 1.7 + f) > 0.70 && max(abs(o.x), abs(o.y)) < 0.6 + f * 0.35) c = float3(0.94, 0.97, 1.0); }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
