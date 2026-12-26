// Penguin Slide - belly-sliding penguins and some very generous judges
// scale: 4
// fps: 30
// tags: animals, snow, pixel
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

float hill(float x) { return x < -20 ? 78 + 118 * pow(saturate((-20 - x) / 235), 1.55) : 78 + 17 * pow(saturate((x + 20) / 42), 2); }
float num(float2 q) { return box(q, -5, -4, -3, 5) + box(q, 0, -4, 5, 5) - box(q, 2, -2, 3.2, 3); }
float3 shade(float2 p, float t)
{
    float3 c = lerp(float3(1.0, 0.84, 0.78), float3(0.36, 0.66, 0.95), steps((p.y - 74) / 168, 9, p)); float2 su = p - float2(150, 196); float r = length(su); if (dith(p) < 0.62 * pow(saturate(1 - r / 74), 1.4)) c = lerp(c, float3(1.0, 0.97, 0.84), 0.62); if (r < 17) c = lit(float3(1.0, 0.90, 0.56), su, 0, 17, p);
    for (int i = 0; i < 4; i++) c = cloud(c, p, float2(fmod(t * (1.8 + 0.6 * i) + i * 151, 580) - 290, 212 + 34 * h1(i + 2.0)), 0.75 + 0.35 * h1(i + 7.0), float3(1.0, 0.99, 1.0));
    // icebergs on the horizon
    for (int b = 0; b < 5; b++) { float x = p.x - (-70 + b * 78 + 24 * h1(b + 1.0)), H = 26 + 34 * h1(b + 4.0), W = 25 + 18 * h1(b + 9.0), y = p.y - 66; float2 f = floor(float2(x, y) / 3) * 3; if (abs(f.x) < W * (1 - 0.62 * f.y / H) + 4 * h1(floor(y / 6) + b) && y > 0 && f.y < H - 6 * h1(floor(x / 9) + b)) c = f.x + f.y * 0.30 < 2 + 5 * (dith(p) - 0.5) ? float3(0.90, 0.96, 1.0) : float3(0.60, 0.79, 0.94); }
    // sea
    if (p.y < 68) { float d = 68 - p.y; c = lerp(float3(0.44, 0.76, 0.90), float3(0.13, 0.41, 0.70), steps(d / 72, 6, p)); float w = n2(float2(p.x / 26 + t * 0.35, d / 3.2 - t * 0.25)); if (w > 0.73) c = lerp(c, float3(0.86, 0.96, 1.0), 0.62); if (abs(su.x + 9 * sin(d * 0.6 + t)) < 15 - d * 0.10 && frac(d / 4 + 0.13 * t) < 0.42) c = float3(1.0, 0.93, 0.74); if (d < 1.5) c = float3(0.82, 0.94, 0.99); }
    // judges' ice floe
    float fb = floor(1.4 * sin(t * 0.8)); float2 jf = p - float2(185, 44 + fb); if (abs(jf.x) < 56 - 0.25 * max(0, -jf.y) && jf.y < 4 && jf.y > -10) c = jf.y > 0 ? float3(0.97, 0.99, 1.0) : jf.y > -2 ? float3(0.80, 0.91, 0.99) : float3(0.47, 0.71, 0.89);
    float cyc = frac(t * 0.13 * 4), show = smoothstep(0.02, 0.10, frac(cyc + 0.02)) * smoothstep(0.62, 0.52, frac(cyc + 0.02));
    for (int j = 0; j < 3; j++) { float hop = floor(3.2 * abs(sin(t * 7 + j)) * show); float2 o = float2(150 + j * 34, 47 + fb + hop); c = penguin(c, p, o, 0.72, -1, 0, show, j == 0 ? 2 : j == 1 ? 1 : 5, j + 3, t); float2 g = p - o - float2(0, 46 + 2 * j % 2); if (show > 0.5) { if (abs(g.x) < 1.2 && g.y < -7 && g.y > -16) c = float3(0.55, 0.36, 0.24); if (abs(g.x) < 10 && abs(g.y) < 8.5) c = INK; if (abs(g.x) < 8.8 && abs(g.y) < 7.2) c = float3(1.0, 0.98, 0.92); if (num(g) > 0.5) c = j == 1 ? float3(0.93, 0.29, 0.33) : float3(0.18, 0.44, 0.74); } }
    // the hill, with a ramp at the end
    float hy = hill(p.x); if (p.x < 24 && p.y < hy) { float d = hy - p.y; c = lerp(float3(0.985, 0.99, 1.0), float3(0.69, 0.82, 0.97), steps(d / 105 + 0.10 * n2(p / 23), 6, p)); if (d < 2) c = 1; float2 tr = float2(p.x + 0.4 * d, d); if (d > 2 && d < 13 && frac((d - 3) / 4.5) < 0.25 && n1(p.x / 9) > 0.32) c = float3(0.79, 0.88, 0.98); if (p.x > 18 - 4 * n1(p.y / 7)) c = p.y > 70 ? float3(0.66, 0.84, 0.96) : float3(0.42, 0.67, 0.88); if (h2(floor(p)) > 0.996 && d > 6) c = 1; }
    for (int k = 0; k < 6; k++) { float x = -225 + k * 31 + 11 * h1(k + 1.0), y0 = hill(x) - 24 - 20 * h1(k + 5.0), s = 0.85 + 0.5 * h1(k + 8.0); float2 q = (p - floor(float2(x, y0))) / s; float ti = frac((q.y - 5) / 11), n = floor((q.y - 5) / 11), w = (1 - ti) * (13 - 2.6 * n) + 1.5; if (abs(q.x) < 2 && q.y > 0 && q.y < 6) c = float3(0.42, 0.29, 0.29); if (q.y > 5 && q.y < 38 && abs(q.x) < w + 1) { c = INK; if (abs(q.x) < w - 0.2) c = ti < 0.10 ? INK : ti > 0.62 + 0.10 * dith(p) ? float3(0.96, 0.98, 1.0) : q.x > 1 ? float3(0.16, 0.42, 0.47) : float3(0.24, 0.56, 0.55); } }
    // the queue at the top never gets shorter
    for (int e = 0; e < 3; e++) { float x = -196 - e * 23; c = penguin(c, p, float2(x, hill(x) - 1 + floor(1.6 * abs(sin(t * 2.6 + e * 1.4)))), 0.62, 1, 0, e == 0 ? 0.35 + 0.35 * sin(t * 5) : 0, e == 1 ? 1 : 0, e + 11, t); }
    // four sliders, one run each
    for (int n2i = 0; n2i < 4; n2i++)
    {
        float u = frac(t * 0.13 + n2i * 0.25); float2 pos; float a = 0, on = 1, wet = 0;
        if (u < 0.50) { float v = u / 0.50; pos.x = lerp(-186, 22, v * v * (1.5 - 0.5 * v)); pos.y = hill(pos.x); a = slant((hill(pos.x + 3) - hill(pos.x - 3)) / 6); }
        else if (u < 0.70) { float v = (u - 0.50) / 0.20; pos = float2(lerp(22, 98, v), 95 + 118 * v - 164 * v * v); a = lerp(0.66, -0.95, v); }
        else { on = 0; wet = (u - 0.70) / 0.30; pos = float2(98 + 0 * wet, 49); }
        if (on > 0) { float2 tn = float2(cos(a), sin(a)), nm = float2(-tn.y, tn.x); c = penguin(c, p, pos + nm * 9 - tn * 15, 0.78, 1, 1.5708 - a, u > 0.5 ? 0.55 : 0.10, n2i == 0 ? 2 : n2i == 2 ? 1 : 0, n2i, t); if (u < 0.5 && u > 0.12) for (int f = 0; f < 7; f++) { float z = frac(t * 2.6 + f * 0.143); float2 g = abs(p - floor(pos - tn * (16 + 24 * z) + nm * (2 + 15 * z * h1(f + 2.0)))); if (max(g.x, g.y) < 1.8 * (1 - z)) c = 1; } }
        else
        {
            float2 d = p - pos; if (wet < 0.36) { float v = wet / 0.36; for (int w2 = 0; w2 < 13; w2++) { float an = (w2 - 6) * 0.20; float2 g = abs(d - floor(float2(sin(an) * 56 * v, cos(an) * (88 + 20 * h1(w2 + 1.0)) * v * (1 - v) * 1.5 - 3))); if (max(g.x, g.y) < 2.6 * (1 - 0.6 * v)) c = w2 % 3 ? 1 : float3(0.70, 0.90, 0.99); } if (abs(ell(d, float2(0, -3), float2(8 + 38 * v, 2 + 6 * v))) < 0.9) c = 1; }
            if (wet > 0.30) { float v = (wet - 0.30) / 0.70; float2 o = float2(98 - 58 * v * v, 10 + 13 * smoothstep(0, 0.12, v) + 1.4 * sin(t * 5)); if (p.y > 37) c = penguin(c, p, o, 0.78, -1, 0, 0.15, n2i == 0 ? 2 : n2i == 2 ? 1 : 0, n2i, t); if (abs(p.y - 37) < 1.1 && abs(p.x - o.x) < 15 + 2 * sin(t * 4)) c = 1; }
        }
    }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
