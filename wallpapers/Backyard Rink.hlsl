// Backyard Rink - an outdoor rink under string lights in the snow
// scale: 4
// fps: 30
// tags: sports, snow, pixel, cozy
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 pine(float3 c, float2 p, float x, float y, float s, float3 k)
{
    float2 q = floor((p - float2(x, y)) / 2) * 2 / s; if (abs(q.x) < 2 && q.y > -2 && q.y < 8) c = float3(0.10, 0.075, 0.08);
    float tier = frac((q.y - 6) / 14), n = floor((q.y - 6) / 14), w = (1 - tier) * (17 - n * 3.4) + 1.5; if (q.y > 6 && q.y < 62 && abs(q.x) < w) { c = k; if (tier < 0.26 + 0.1 * h1(floor(p.x / 3)) && abs(q.x) > w * 0.35 || q.x < -w * 0.72) c = lerp(k, float3(0.66, 0.75, 0.90), 0.72); }
    return c;
}
float3 shade(float2 p, float t)
{
    float3 c = lerp(float3(0.13, 0.17, 0.33), float3(0.025, 0.04, 0.11), saturate(p.y / 260)); float2 s = floor(p / 2); float st = h2(s); if (st > 0.9972 && p.y > 130) c += 0.35 + 0.25 * sin(t * (1 + st) + st * 5000);
    for (int i = 0; i < 9; i++) c = pine(c, p, -240 + i * 60 + 20 * h1(i + 1.0), 100, 0.95 + 0.45 * h1(i + 5.0), float3(0.045, 0.085, 0.14));
    for (int j = 0; j < 6; j++) c = pine(c, p, (j < 3 ? -236 + j * 34 : 168 + (j - 3) * 34), 92, 1.45 + 0.35 * h1(j + 15.0), float3(0.035, 0.085, 0.10));
    // warm-up cabin
    if (box(p, -52, 100, 34, 134) > 0) c = float3(0.22, 0.13, 0.085) * (0.78 + 0.3 * step(0.18, frac(p.y / 6)));
    float rf = 160 - abs(p.x + 9) * 0.52; if (p.y > 133 && p.y < rf && abs(p.x + 9) < 51) c = p.y > rf - 6 ? float3(0.80, 0.87, 0.97) : float3(0.15, 0.095, 0.075);
    if (box(p, -42, 108, -20, 126) + box(p, 8, 108, 26, 126) > 0) { c = float3(1.0, 0.72, 0.34) * (0.88 + 0.06 * sin(t * 2.3)); if (frac((p.x + 42) / 11) < 0.12 || abs(p.y - 117) < 0.8) c = float3(0.16, 0.10, 0.07); }
    if (box(p, -13, 100, 1, 125) > 0) c = float3(0.36, 0.10, 0.09);
    if (box(p, 14, 146, 22, 166) > 0) c = float3(0.24, 0.17, 0.17); float2 sm = p - float2(18 + (p.y - 166) * 0.22 + 4 * sin(p.y * 0.07 - t * 0.8), 166); if (sm.y > 0 && sm.y < 70 && abs(sm.x) < 3 + sm.y * 0.10) c = lerp(c, 0.55, 0.32 * (1 - sm.y / 70) * step(0.35, n2(float2(p.x / 5, (p.y - t * 12) / 6))));
    if (p.y < 104 + 2 * n1(p.x / 22)) c = float3(0.52, 0.62, 0.80) * (0.92 + 0.10 * h2(floor(p / 3)));
    // boards
    if (abs(p.x) < 216 && p.y > 78 && p.y < 98) { c = p.y > 95.5 ? float3(0.20, 0.32, 0.62) : p.y < 81.5 ? float3(0.88, 0.70, 0.20) : float3(0.78, 0.83, 0.92); if (frac(p.x / 48) < 0.025) c *= 0.7; }
    // ice
    if (p.y < 78)
    {
        float d = 78 - p.y, z = 1 + d / 60, X = p.x / z; c = lerp(float3(0.60, 0.73, 0.88), float3(0.36, 0.50, 0.72), d / 78); c += 0.05 * (n2(float2(X / 26, d / 5)) - 0.5);
        if (abs(X) < 2.6) c = lerp(c, float3(0.76, 0.16, 0.20), 0.75); if (abs(abs(X) - 70) < 2.6) c = lerp(c, float3(0.14, 0.27, 0.72), 0.75);
        float cr = length(float2(X, (d - 37) * 1.55 / z)); if (abs(cr - 27) < 1.2 || cr < 2.6) c = lerp(c, float3(0.14, 0.27, 0.72), 0.7);
        float sc = n1(X * 0.13 + d * 0.21) + n1(X * 0.05 - d * 0.33 + 9); if (frac(sc * 7) < 0.035) c += 0.09;
        c += float3(0.36, 0.23, 0.08) * saturate(1 - abs(p.x + 9 + 1.5 * sin(d + t)) / 38) * saturate(1 - d / 55) * 0.55;
    }
    // net at the far right
    float2 g = p - float2(150, 66); if (abs(g.x) < 23 && g.y > 0 && g.y < 30) { if (frac(g.x / 4) < 0.26 || frac(g.y / 4) < 0.26) c = lerp(c, 0.95, 0.55); if (abs(g.x) > 20.6 || g.y > 27.6) c = float3(0.82, 0.13, 0.15); }
    // a puck sliding in, over and over
    float ph = frac(t / 7), e = 1 - pow(1 - saturate(ph * 1.6), 3); float2 pk = p - floor(float2(lerp(-190, 150, e), lerp(18, 69, e))); if (abs(pk.x) < 4 && abs(pk.y) < 1.6) c = 0.05; else if (abs(pk.y) < 0.6 && pk.x < 0 && pk.x > -46 * (1 - saturate(ph * 1.6))) c += 0.16;
    // string lights
    float span = frac((p.x + 240) / 120) - 0.5, wire = 172 + 46 * span * span * 2; if (abs(p.y - wire) < 0.6) c = lerp(c, 0.03, 0.8); if (box(float2(fmod(p.x + 480, 120), p.y), 119, 78, 122, 197) > 0) c = float3(0.10, 0.08, 0.09);
    for (int b = 0; b < 17; b++) { float bx = -240 + b * 30, sp = frac((bx + 240) / 120) - 0.5; float2 q = p - float2(bx, 169 + 92 * sp * sp); float l = length(q), tw = 0.86 + 0.14 * sin(t * 1.3 + b * 2); if (l < 2.2) c = float3(1.0, 0.90, 0.62); else c += float3(0.42, 0.26, 0.09) * pow(saturate(1 - l / 24), 2) * tw; }
    for (int f = 0; f < 4; f++) { float z2 = 9 + f * 5; float2 w = float2(p.x + t * (3 + f * 3) + 9 * sin(t * 0.3 + f), p.y + t * (13 + f * 9)), cl = floor(w / z2), o = (w - cl * z2) - z2 * (0.2 + 0.6 * float2(h2(cl + f), h2(cl + 40 + f))); if (h2(cl * 1.7 + f) > 0.62 && max(abs(o.x), abs(o.y)) < 0.55 + f * 0.30) c = lerp(c, float3(0.92, 0.96, 1.0), 0.45 + 0.13 * f); }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
