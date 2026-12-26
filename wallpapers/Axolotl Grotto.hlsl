// Axolotl Grotto - axolotls pottering about a glowing blocky cave
// scale: 4
// fps: 30
// tags: blocky, animals, pixel, water
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float2 cursor() { return float2(iMouse.x - floor(iResolution.x / 2), iResolution.y - iMouse.y) / (iResolution.y / 270); }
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
    float3 c = lerp(float3(0.045, 0.175, 0.265), float3(0.115, 0.485, 0.555), steps(p.y / 270 * 0.85 + 0.12 * n2(p / 55), 10, p)); float2 m = cursor();
    for (int r = 0; r < 4; r++) { float x = p.x - (-120 + r * 88 + 16 * sin(t * 0.15 + r * 2)) + (270 - p.y) * 0.34, w = 11 + (270 - p.y) * 0.13; if (dith(p) < 0.50 * saturate(1 - abs(x) / w) * saturate(p.y / 200) * (0.7 + 0.3 * sin(t * 0.6 + r))) c += float3(0.09, 0.16, 0.13); }
    // blocky cave, three layers deep
    for (int i = 0; i < 3; i++)
    {
        float s = 6 + i * 3; float2 P = p + float2(iLean().x * (3 + 5 * i), 0), b = floor((P + float2(i * 311, 0)) / s); float x = b.x * s, y = b.y * s, side = pow(saturate((abs(p.x) - 95 - 26 * (2 - i)) / 120), 1.6);
        float up = 262 - i * -14 - 46 * n1(x / 52 + i * 4) - 20 * n1(x / 15 + i) - 118 * side, lo = 30 - i * 13 + 34 * n1(x / 47 + i * 7) + 92 * side; float3 rk = lerp(float3(0.10, 0.31, 0.37), float3(0.085, 0.145, 0.225), i / 2.0);
        if (y > up || y < lo) { c = rk * (0.80 + 0.32 * h2(b + i * 7)); float2 e = frac((P + float2(i * 311, 0)) / s) * s; if (e.x < 1 || e.y < 1) c *= 0.80; if (y < lo && y > lo - s * 1.4) c = lerp(float3(0.19, 0.50, 0.36), float3(0.15, 0.40, 0.31), i / 2.0) * (0.84 + 0.30 * h2(b)); float o = h2(b * 1.7 + i * 5); if (o > 0.965) c = (o > 0.985 ? float3(1.0, 0.76, 0.34) : float3(0.42, 0.92, 0.90)) * (0.72 + 0.28 * sin(t * 1.1 + b.x * 2)); }
        // glow berries on hanging vines
        for (int v = 0; v < 5; v++) { float id = v + i * 9 + 1, vx = -205 + v * 98 + 50 * h1(id) + i * 13, len = 40 + 62 * h1(id + 3), top = 268 - 30 * h1(id + 5) - 62 * pow(saturate((abs(vx) - 90) / 150), 1.6), dy = top - P.y, sw = 4 * sin(t * 0.7 + dy * 0.035 + id) * saturate(dy / 50); float2 q = float2(P.x - floor(vx + sw), dy); if (q.y > 0 && q.y < len) { if (abs(q.x) < 1.1) c = float3(0.20, 0.52, 0.30) * (0.75 + 0.12 * i); float lf = frac(q.y / 9), sd = fmod(floor(q.y / 9), 2) * 2 - 1; if (length(float2(q.x - sd * 3.2, lf * 9 - 4.5) / float2(2.8, 2.0)) < 1) c = float3(0.29, 0.68, 0.36) * (0.75 + 0.12 * i); } float2 bq = q - float2(0, len + 3); float gl = 0.82 + 0.18 * sin(t * 1.3 + id * 2); float bd = length(bq); if (bd < 4.6) c = INK; if (bd < 3.6) c = lerp(float3(1.0, 0.62, 0.22), float3(1.0, 0.90, 0.52), step(bq.x + bq.y, -0.5)) * gl; else if (dith(p) < 0.55 * pow(saturate(1 - bd / 27), 1.5) * gl) c += float3(0.24, 0.14, 0.04); }
    }
    // floor plants: tube corals and big leaves
    for (int k = 0; k < 9; k++) { float id = k + 40, x = -214 + k * 53 + 20 * h1(id), g = 24 + 9 * h1(id + 2) + 46 * pow(saturate((abs(x) - 105) / 130), 1.4); float2 q = p - floor(float2(x, g)); if (h1(id + 4) > 0.5) { for (int l = 0; l < 3; l++) { float hh = 14 + 9 * h1(id + l * 3.0); float2 d = q - float2((l - 1) * 9, 0); if (abs(d.x) < 4.6 && d.y > -4 && d.y < hh + 1) c = INK; if (abs(d.x) < 3.4 && d.y > -4 && d.y < hh) { float3 kk = l == 1 ? float3(0.96, 0.46, 0.60) : float3(0.99, 0.66, 0.42); c = d.x < -1 ? kk * 1.08 : d.x > 1.6 ? kk * 0.74 : kk; if (d.y > hh - 2.2 && abs(d.x) < 2.2) c = kk * 0.42; } } } else for (int f = 0; f < 5; f++) { float a = (f - 2) * 0.46 + 0.08 * sin(t * 0.8 + id + f); float2 n = float2(sin(a), cos(a)); float al = dot(q, n), of = abs(q.x * n.y - q.y * n.x), L = 31 - abs(f - 2) * 5; float wd = 4.4 * sin(saturate(al / L) * 3.0) ; if (al > 0 && al < L + 1 && of < wd + 1) c = INK; if (al > 0 && al < L && of < wd) c = of < 0.7 ? float3(0.55, 0.88, 0.50) : f % 2 ? float3(0.24, 0.62, 0.42) : float3(0.31, 0.72, 0.45); } }
    // clay pot with someone living in it
    float2 pt = p - float2(118, 38); float peek = smoothstep(-0.2, 0.5, sin(t * 0.42)); float2 hp = float2(103, 73 - 30 * (1 - peek)); if (p.y > 64 && p.x > 101) c = axolotl(c, p, hp, 0.92, 1, 0.0, float3(0.74, 0.62, 0.98), float3(0.98, 0.50, 0.78), 9, 0, t); float pot = min(ell(pt, float2(0, 9), float2(24, 19)), max(abs(pt.x) - 17, abs(pt.y - 27) - 3.5)); if (pot < 1.2) c = INK; if (pot < 0) { c = lit(float3(0.82, 0.48, 0.33), pt, float2(0, 9), float2(24, 20), p); if (abs(pt.y - 12) < 2.6) c = frac(pt.x / 9) < 0.5 ? float3(0.98, 0.86, 0.66) : float3(0.55, 0.27, 0.24); if (pt.y > 23.5) c = pt.x > 8 ? float3(0.66, 0.36, 0.27) : float3(0.92, 0.59, 0.41); }
    // a very sleepy one on the floor
    c = axolotl(c, p, float2(-92, 47 + 0.8 * sin(t * 1.1)), 1.08, 1, 0, float3(0.55, 0.42, 0.40), float3(0.86, 0.48, 0.44), 4, 1, t); for (int z = 0; z < 3; z++) { float u = frac(t * 0.22 + z / 3.0); float2 q = p - floor(float2(-62 + 12 * u + 3 * sin(u * 9), 62 + 34 * u)); float s = 2.2 + 1.6 * u; if (u < 0.92 && abs(q.x) < s && abs(q.y) < s && (abs(abs(q.y) - s) < 1.1 || abs(q.x - q.y) < 0.9)) c = lerp(c, 1, 0.85 * (1 - u * 0.6)); }
    // swimmers; they're curious about the cursor
    for (int a = 0; a < 4; a++)
    {
        float w = 0.16 + 0.035 * a, ph = t * w + a * 1.9; float2 o = float2((132 - 16 * a) * sin(ph), 128 + a * 24 - (a == 3 ? 92 : 0) + 17 * sin(ph * 1.7 + a)); float2 to = m - o; float pull = iMouse.z * saturate(1 - length(to) / 190); float turn = clamp(cos(ph) * 5, -1, 1); if (pull > 0.05) turn = lerp(turn, clamp(to.x / 14, -1, 1), saturate(pull * 3)); o += to * 0.36 * pull;
        float3 k = a == 0 ? float3(1.0, 0.71, 0.80) : a == 1 ? float3(1.0, 0.84, 0.42) : a == 2 ? float3(0.58, 0.84, 0.99) : float3(0.98, 0.95, 0.96), g = a == 0 ? float3(0.98, 0.36, 0.52) : a == 1 ? float3(0.98, 0.56, 0.24) : a == 2 ? float3(0.40, 0.46, 0.94) : float3(0.98, 0.42, 0.50);
        c = axolotl(c, p, floor(o), a == 3 ? 0.68 : 1.16 - 0.08 * a, turn, 0.16 * cos(ph * 1.7 + a) * (turn < 0 ? -1 : 1), k, g, a, 0, t);
    }
    for (int u2 = 0; u2 < 14; u2++) { float v = frac(t * (0.06 + 0.04 * h1(u2 + 1.0)) + h1(u2 + 30.0)); float2 e = p - floor(float2(-190 + 390 * h1(floor(u2 / 3.0) + 5) + 6 * sin(t * 1.5 + u2 * 2), 30 + v * 240)); float l = length(e), R = 1.6 + 2.2 * h1(u2 + 8.0); if (l < R) c = lerp(c, float3(0.84, 0.99, 1.0), l > R - 1.2 || (e.x < 0 && e.y > 0 && l < R * 0.6) ? 0.8 : 0.22); }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
