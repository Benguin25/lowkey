// Hot Spring - a capybara, a penguin and a turtle not doing anything at all
// scale: 4
// fps: 30
// tags: animals, snow, pixel, cozy
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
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

float3 capy(float3 c, float2 p, float2 o, float s, float id, float t)
{
    float2 q = (p - o) / s; if (length(q - float2(0, 8)) > 52) return c; float back = ell(q, float2(-17, 2), float2(22, 13)), head = min(ell(q, float2(3, 14), float2(14, 12)), cap(q, float2(6, 11), float2(18, 10), 8.6)), ears = min(ell(q, float2(-5, 25), float2(3.6, 4)), ell(q, float2(3, 26.5), float2(3.4, 3.8))); float2 oq = q - float2(2, 33 + 0.5 * sin(t * 1.2)); float org = length(oq) - 6.6, all = min(min(back, head), min(ears, org)); if (all > 1.2) return c; c = INK;
    float3 k = float3(0.71, 0.49, 0.33); if (back < 0) { c = lit(k * 0.94, q, float2(-17, 2), float2(22, 13), p); if (h2(floor(q / float2(2, 4)) + 5) > 0.86) c *= 0.88; } if (ears < 0) c = k * 0.78; if (head < 1.1 && q.x > -13 && back < 0.5) c = head > 0 ? INK : c; if (head < 0) { c = lit(k, q, float2(6, 13), float2(20, 13), p); if (q.x > 15) c = lerp(c, k * 0.66, 0.75); }
    if (abs(q.y - 16.4 + 0.10 * abs(q.x - 5)) < 0.75 && abs(q.x - 5) < 3.4) c = INK; if (ell(q, float2(22, 14.5), float2(3.0, 2.2)) < 0) c = INK; if (abs(q.y - 6.6 - 0.10 * (q.x - 20)) < 0.7 && q.x > 14 && q.x < 24) c = INK; if (ell(q, float2(4, 10.5), float2(3, 1.8)) < 0) c = float3(0.95, 0.56, 0.50);
    if (org < 1.1) c = org < 0 ? lit(float3(1.0, 0.61, 0.17), oq, 0, 6.6, p) : INK; if (cap(oq, float2(0.5, 6), float2(4.5, 8.4), 1.7) < 0) c = float3(0.33, 0.68, 0.34); return c;
}
float3 shade(float2 p, float t)
{
    float2 L = iLean(); float3 c = lerp(float3(0.42, 0.29, 0.52), float3(0.085, 0.095, 0.245), steps((p.y - 96) / 150, 9, p)); float2 s = floor(p / 2); if (h2(s) > 0.9968 && p.y > 150) c = lerp(c, 1, 0.55 + 0.35 * sin(t * 1.1 + h2(s + 4) * 80));
    float2 mo = p - float2(128, 214) + L * 2; float r = length(mo); if (dith(p) < 0.55 * pow(saturate(1 - r / 66), 1.5)) c = lerp(c, float3(0.86, 0.82, 0.98), 0.50); if (r < 19) c = lit(float3(0.99, 0.96, 0.86), mo, 0, 19, p); for (int cl = 0; cl < 3; cl++) c = cloud(c, p, float2(fmod(t * (1.4 + 0.5 * cl) + cl * 190, 580) - 290, 226 + 14 * h1(cl + 2.0)), 0.8 + 0.3 * h1(cl + 6.0), float3(0.52, 0.48, 0.78));
    float2 P = p + float2(L.x * 4, 0); for (int i = 0; i < 2; i++) { float x = P.x + i * 170, h = 122 - i * 14 + 40 * pow(n1(x / 88 + i * 3), 1.5) + 8 * n1(x / 19); if (P.y < h) c = P.y > h - 13 - 10 * n1(x / 8) + 6 * dith(p) ? lerp(float3(0.62, 0.62, 0.90), float3(0.76, 0.77, 0.98), i) : lerp(float3(0.30, 0.29, 0.56), float3(0.36, 0.36, 0.64), i); }
    P = p + float2(L.x * 8, 0); for (int k = 0; k < 9; k++) { float x = -230 + k * 57 + 18 * h1(k + 1.0), sc = 1.15 + 0.55 * h1(k + 8.0); float2 q = (P - floor(float2(x, 96))) / sc; float ti = frac((q.y - 5) / 12), n = floor((q.y - 5) / 12), w = (1 - ti) * (16 - 2.8 * n) + 1.5; if (abs(q.x) < 2.2 && q.y > 0 && q.y < 6) c = float3(0.29, 0.19, 0.25); if (q.y > 5 && q.y < 53 && abs(q.x) < w + 0.9) { c = INK; if (abs(q.x) < w - 0.1) c = ti < 0.09 ? INK : ti > 0.60 + 0.12 * dith(p) ? float3(0.86, 0.88, 1.0) : q.x > 1 ? float3(0.105, 0.245, 0.335) : float3(0.16, 0.35, 0.40); } }
    // bamboo fence and lanterns
    P = p + float2(L.x * 11, 0); if (P.y > 88 && P.y < 126) { float f = frac(P.x / 9) * 9; c = f < 1 ? INK : f < 3.4 ? float3(0.86, 0.73, 0.45) : f < 7 ? float3(0.73, 0.57, 0.34) : float3(0.53, 0.39, 0.27); if (frac((P.y + 11 * floor(P.x / 9)) / 17) < 0.07) c *= 0.66; if (abs(P.y - 112) < 2.4 || abs(P.y - 96) < 2.4) c = abs(abs(P.y - (P.y > 104 ? 112 : 96)) - 1.9) < 0.6 ? INK : float3(0.44, 0.29, 0.25); if (P.y > 124) c = INK; } if (P.y >= 126 && P.y < 129 + 2.6 * n1(P.x / 6)) c = float3(0.94, 0.95, 1.0);
    for (int a = 0; a < 3; a++) { float2 o = float2(-150 + a * 150 + (a == 1 ? 26 : 0), 137), q = P - o; q.x -= 1.4 * sin(t * 0.9 + a) * saturate((22 - q.y) / 30); float g = 0.88 + 0.12 * sin(t * 2.1 + a * 2); if (abs(P.x - o.x + 14) < 1.9 && P.y > 88 && P.y < 162) c = float3(0.36, 0.23, 0.24); if (abs(P.y - 160) < 1.7 && P.x > o.x - 15 && P.x < o.x + 3) c = float3(0.36, 0.23, 0.24); if (abs(q.x) < 0.8 && q.y > 8 && q.y < 22) c = INK; float d = ell(q, 0, float2(9.5, 11)); if (d < 1.2) c = INK; if (d < 0) { c = lerp(float3(1.0, 0.52, 0.30), float3(1.0, 0.88, 0.58), steps(1 - length(q / float2(9, 11)), 4, p)) * g; if (frac((q.y + 20) / 5) < 0.16) c *= 0.80; } if (abs(q.x) < 5 && abs(abs(q.y) - 11) < 1.6) c = INK; else if (d > 1.2 && dith(p) < 0.55 * g * pow(saturate(1 - length(q) / 46), 1.7)) c = lerp(c, float3(1.0, 0.64, 0.38), 0.42); }
    // snow bank and the pool
    float bank = 92 + 5 * n1(p.x / 27) + 9 * pow(abs(p.x) / 240, 2); if (p.y < bank) { c = lerp(float3(0.95, 0.96, 1.0), float3(0.66, 0.68, 0.94), steps((bank - p.y) / 100, 6, p)); }
    float2 w = (p - float2(0, 42)) / float2(194, 46); float ring = length(w) + 0.045 * n1(p.x / 13) + 0.02 * sin(p.x / 9);
    for (int st = 0; st < 30; st++) { float an = st * 0.20944; float2 q = p - floor(float2(cos(an) * 200, 41 + sin(an) * 47)); float R = 10 + 6 * h1(st + 2.0); if (an > 3.3 && an < 6.1) q.y += 0; float d = ell(q, 0, float2(R * 1.35, R * 0.85)); if (d < 1.2) c = INK; if (d < 0) { c = lit(float3(0.50, 0.49, 0.65), q, 0, float2(R * 1.35, R * 0.85), p); if (q.y > R * 0.30 + 1.6 * n1(p.x / 4)) c = float3(0.97, 0.97, 1.0); } }
    if (ring < 0.95) { float d = saturate((88 - p.y) / 92); c = lerp(float3(0.55, 0.90, 0.90), float3(0.17, 0.52, 0.68), steps(d, 7, p)); float cu = n2(float2(p.x / 21 + t * 0.20, p.y / 4.2 - t * 0.12)); if (cu > 0.735) c = float3(0.82, 0.99, 0.97); if (ring > 0.915) c = float3(0.13, 0.36, 0.52); for (int a2 = 0; a2 < 3; a2++) { float x = -150 + a2 * 150 + (a2 == 1 ? 26 : 0); if (abs(p.x - x + 5 * sin(p.y * 0.55 + t * 1.3)) < 9 && p.y > 30 && dith(p) < 0.58) c = lerp(c, float3(1.0, 0.74, 0.46), 0.62); } }
    // bathers, cut off at their own waterlines
    float b0 = 1.4 * sin(t * 0.9), b1 = 1.4 * sin(t * 0.8 + 2), b2 = 1.2 * sin(t * 0.7 + 4); float2 at;
    at = float2(86, 60); if (p.y > at.y) c = penguin(c, p, float2(at.x, 42 + b1), 1.12, -1, 0.03 * sin(t * 0.8), 0.02, 4, 3, t); if (abs(p.y - at.y) < 1.2 && abs(p.x - at.x) < 23 + 3 * sin(t * 1.4)) c = float3(0.88, 1.0, 0.99);
    at = float2(-52, 48); if (p.y > at.y) c = capy(c, p, float2(at.x, 48 + b0), 1.42, 1, t); if (abs(p.y - at.y) < 1.2 && abs(p.x - at.x + 8) < 53 + 3 * sin(t * 1.2)) c = float3(0.88, 1.0, 0.99);
    // little turtle doing laps
    { float ph = t * 0.13, f = cos(ph) > 0 ? 1 : -1; float2 o = float2(62 * sin(ph) + 26, 21 + b2), q = p - floor(o); q.x *= f; float sh = ell(q, float2(0, 2), float2(17, 11)), hd = min(ell(q, float2(22, 7), float2(7.5, 6.6)), cap(q, float2(13, 2), float2(20, 5), 3.4)); if (q.y > 0) { if (min(sh, hd) < 1.2) c = INK; if (hd < 0) c = lit(float3(0.55, 0.80, 0.48), q, float2(22, 7), float2(8, 7), p); if (abs(q.y - 8 + 0.12 * abs(q.x - 23)) < 0.7 && abs(q.x - 23) < 2.4) c = INK; if (ell(q, float2(20.5, 4.6), float2(2, 1.2)) < 0) c = float3(0.98, 0.60, 0.55); if (sh < 0) { c = lit(float3(0.33, 0.58, 0.40), q, float2(0, 2), float2(17, 11), p); if (abs(frac((q.x + q.y * 0.35 + 40) / 10) - 0.5) < 0.07 || abs(q.y - 6.5) < 0.7) c = float3(0.19, 0.38, 0.30); if (q.y < 2.2) c = float3(0.93, 0.85, 0.57); } } if (abs(q.y) < 1.1 && q.x > -22 - 3 * sin(t * 2) && q.x < 28) c = float3(0.88, 1.0, 0.99); for (int v = 0; v < 2; v++) if (q.x < -18 && abs(abs(q.y + 1) + (q.x + 18) * 0.30 + v * 3) < 0.7 && q.x > -44) c = lerp(c, 1, 0.55); }
    // a yuzu or two
    for (int y = 0; y < 4; y++) { float2 o = float2(-132 + y * 71 + 6 * sin(t * 0.3 + y), 33 + 23 * h1(y + 3.0) + sin(t * 1.0 + y * 2)), q = p - floor(o); if (y == 1) q += 900; float d = length(q) - 4.4; if (d < 1.1) c = INK; if (d < 0) c = lit(float3(1.0, 0.80, 0.26), q, 0, 4.4, p); }
    // steam, then snow
    for (int e = 0; e < 9; e++) { float u = frac(t * 0.075 + h1(e + 2.0)); float2 o = float2(-165 + e * 41 + 13 * sin(u * 5 + e * 2), 66 + 92 * u); float R = 9 + 24 * u; float d = length((p - o) / float2(1.35, 1)) / R; if (dith(p) < 0.52 * saturate(1.15 - d) * sin(u * 3.14159) * step(d, 1)) c = lerp(c, float3(0.95, 0.95, 1.0), 0.55); }
    for (int f = 0; f < 3; f++) { float zz = 13 + f * 7; float2 q = float2(p.x + t * (2 + f * 2) + 8 * sin(t * 0.35 + f), p.y + t * (9 + f * 7)), ce = floor(q / zz), o = q - ce * zz - zz * (0.2 + 0.6 * float2(h2(ce + f), h2(ce + 40 + f))); if (h2(ce * 1.7 + f) > 0.62 && max(abs(o.x), abs(o.y)) < 0.6 + f * 0.40) c = float3(0.97, 0.98, 1.0); }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
