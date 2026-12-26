// Dust Trail - a dirt bike chasing the sunset
// scale: 3
// fps: 30
// tags: sunset, sports
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float dune(float x) { return 50 + 13 * sin(x / 71) + 8 * sin(x / 31 + 1) + 3 * sin(x / 13); }
float bar(float2 p, float2 a, float2 b, float w) { float2 d = b - a, q = p - a; return step(length(q - d * saturate(dot(q, d) / dot(d, d))), w); }
float3 shade(float2 p, float t)
{
    float go = t * 88, BX = -46; float3 c = lerp(float3(1.0, 0.66, 0.32), float3(0.86, 0.30, 0.34), saturate((p.y - 70) / 75)); c = lerp(c, float3(0.27, 0.13, 0.36), saturate((p.y - 145) / 115)); c = floor(c * 26) / 26;
    float2 su = p - float2(74, 118); float r = length(su); c += float3(0.32, 0.17, 0.05) * pow(saturate(1 - r / 160), 2); if (r < 42 && (su.y > -4 || frac((su.y + t * 1.2) / 9) > 0.30 - su.y * 0.006)) c = lerp(float3(1.0, 0.62, 0.30), float3(1.0, 0.92, 0.56), saturate((su.y + 42) / 84));
    float2 p0 = p;
    for (int i = 0; i < 4; i++)
    {
        p = p0 + float2(iLean().x * (2 + 4 * i), 0);
        float s = 3 + i * 0.5, sp = 0.035 + 0.075 * i; float2 b = floor(float2(p.x + go * sp + i * 257, p.y) / s); float x = b.x * s, w = 78 - i * 9, id = floor(x / w), f = abs(frac(x / w) - 0.5) * 2, h = 76 - i * 10 + 7 * n1(x / 24 + i); float H = h1(id + i * 17) > 0.42 ? (52 + 42 * h1(id + 5)) * (1 - i * 0.18) : 0; h += H * saturate((0.76 + 0.10 * h1(b.y * 0.4 + id) - f) * 5) * (f < 0.8 ? 1 : 0);
        if (b.y * s < h) { float3 k = lerp(float3(0.80, 0.37, 0.33), float3(0.33, 0.125, 0.205), i / 3.0); c = k * (0.90 + 0.10 * step(0.5, frac(b.y * s / 17 + 0.3 * h1(id)))) * (0.95 + 0.09 * h2(b)); }
    }
    p = p0;
    for (int k = 0; k < 4; k++) { float n = floor((go * 0.55 - k * 150) / 600), x = 300 - (go * 0.55 + k * 150 - 600 * floor((go * 0.55 + k * 150) / 600)); float2 q = p - float2(floor(x), 50); float H = 40 + 20 * h1(k + 3.0); float3 g = float3(0.20, 0.13, 0.19); if ((abs(q.x) < 3.4 && q.y < H && q.y > 0) || (abs(q.x - 10) < 2.4 && q.y > 18 && q.y < 34) || (abs(q.y - 19) < 2.3 && q.x > 0 && q.x < 12) || (abs(q.x + 9) < 2.4 && q.y > 25 && q.y < 43) || (abs(q.y - 26) < 2.3 && q.x < 0 && q.x > -11)) c = q.x > 1.4 ? g * 1.8 : g; }
    float X = p.x + go, gy = dune(X); if (p.y < gy) { float d = gy - p.y; float2 b = floor(float2(X, p.y) / 3); c = lerp(float3(0.62, 0.30, 0.20), float3(0.21, 0.085, 0.125), saturate(d / 58)) * (0.84 + 0.28 * h2(b)); if (d < 2.6) c = float3(1.0, 0.58, 0.30); if (h2(floor(b / 2) + 9) > 0.965) c *= 0.62; }
    // bike: airborne off the crests, lands on the next slope
    float wx = go + BX, a0 = dune(wx - 13), a1 = dune(wx + 13), far = 0; for (int e = -3; e <= 3; e++) far = max(far, dune(wx + e * 17) - 1.6 * abs(e) * abs(e)); float by = max((a0 + a1) / 2, far), air = by - (a0 + a1) / 2, sl = lerp((a1 - a0) / 26, 0.16 * sin(t * 1.1), saturate(air / 8)); sl = clamp(sl, -0.55, 0.55); float cs = 1 / sqrt(1 + sl * sl), sn = sl * cs; float2 d = p - float2(BX, by + 7), q = float2(d.x * cs + d.y * sn, -d.x * sn + d.y * cs);
    for (int u = 0; u < 20; u++) { float v = frac(t * 0.95 + u * 0.05), n = floor(t * 0.95 + u * 0.05), ex = go + BX - 14 - v * 95 * 0 - 0; float2 o = float2(BX - 16 - v * (62 + 45 * h1(n * 3 + u)), dune(wx - 16 - v * 84) + 2 + v * 25 * h1(n + u * 7)); float R = 2.5 + 9 * v; if (length(p - o) < R && h2(floor(p / 2) + u) > 0.25 + 0.6 * v) c = lerp(c, float3(1.0, 0.70, 0.46), 0.50 * (1 - v) * saturate(1.2 - air / 12)); }
    for (int s2 = -1; s2 <= 1; s2 += 2) { float2 o = q - float2(s2 * 14, 0); float l = length(o); if (l < 7.6) { float a = -go / 7; float2 z = float2(o.x * cos(a) - o.y * sin(a), o.x * sin(a) + o.y * cos(a)); if (l > 5.2) c = float3(0.075, 0.055, 0.085) * (1 + 0.9 * step(0.62, frac((z.x + z.y) / 3))); else if (abs(z.x) < 0.7 || abs(z.y) < 0.7 || l < 1.7) c = float3(0.66, 0.60, 0.62); } }
    float3 dk = float3(0.10, 0.07, 0.115), pl = float3(0.13, 0.66, 0.66); if (bar(q, float2(14, 0), float2(8, 17), 1.2) + bar(q, float2(-14, 0), float2(-1, 4), 1.4) > 0) c = float3(0.62, 0.58, 0.64); if (bar(q, float2(-3, 4), float2(5, 5), 4.2) > 0) c = dk * 1.6; if (bar(q, float2(-4, 11), float2(6, 11.5), 3.2) > 0) c = pl; if (bar(q, float2(-17, 14.5), float2(-5, 12.5), 1.4) + bar(q, float2(8, 11), float2(19, 10.5), 1.2) > 0) c = pl * 1.15; if (bar(q, float2(-8, 14.5), float2(4, 14.5), 1.2) > 0) c = dk; if (bar(q, float2(8, 17), float2(5, 20.5), 1.1) > 0) c = dk;
    float cr = 2 * saturate(air / 8); if (bar(q, float2(-3, 19 + cr), float2(3, 13), 2.1) + bar(q, float2(3, 13), float2(-1, 5), 1.9) > 0) c = float3(0.93, 0.90, 0.88); if (bar(q, float2(-1, 4), float2(3, 4), 1.6) > 0) c = dk; if (bar(q, float2(-3, 20 + cr), float2(1.5, 29 + cr), 3.5) > 0) c = float3(0.97, 0.42, 0.22); if (bar(q, float2(1.5, 28 + cr), float2(5.5, 21), 1.5) > 0) c = float3(0.80, 0.31, 0.19); if (length(q - float2(4, 35 + cr)) < 4.7) c = float3(0.95, 0.92, 0.90); if (abs(q.y - 35 - cr) < 1.6 && q.x > 4.2 && q.x < 8.7) c = float3(0.16, 0.12, 0.23); if (bar(q, float2(5, 39 + cr), float2(10, 38 + cr), 1.0) > 0) c = float3(0.97, 0.42, 0.22);
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
