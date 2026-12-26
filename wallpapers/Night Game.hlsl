// Night Game - a ballpark at dusk, number 25 on the board
// scale: 4
// fps: 30
// tags: sports, pixel
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float seg(float2 p, float code)
{
    // seven-segment digit in a 10 x 18 box; code is a bit mask a..g
    float r = 0; float2 q = p;
    r += fmod(floor(code / 1), 2) * box(q, 1, 16, 9, 18) + fmod(floor(code / 2), 2) * box(q, 8, 9, 10, 18) + fmod(floor(code / 4), 2) * box(q, 8, 0, 10, 9) + fmod(floor(code / 8), 2) * box(q, 1, 0, 9, 2);
    r += fmod(floor(code / 16), 2) * box(q, 0, 0, 2, 9) + fmod(floor(code / 32), 2) * box(q, 0, 9, 2, 18) + fmod(floor(code / 64), 2) * box(q, 1, 8, 9, 10); return saturate(r);
}
float3 shade(float2 p, float t)
{
    float g = saturate(floor(p.y / 7) * 7 / 260); float3 c = lerp(float3(0.96, 0.50, 0.30), float3(0.42, 0.20, 0.44), saturate((g - 0.38) * 3)); c = lerp(c, float3(0.10, 0.09, 0.27), saturate((g - 0.62) * 2.7));
    float2 b = floor(float2(p.x + t * 1.6, p.y) / float2(9, 4)); float cl = n2(b * float2(0.10, 0.33)); if (p.y > 140 && cl > 0.60) c = lerp(c, float3(0.96, 0.50, 0.46), 0.28 * saturate((cl - 0.6) * 6));
    if (p.y < 128 + floor(6 * h1(floor(p.x / 17))) * 6 && p.y < 160) { c = float3(0.17, 0.10, 0.23); float2 w = floor(p / 4); if (h2(w) > 0.80 && frac(p.x / 4) > 0.4 && frac(p.y / 4) > 0.4) c = float3(0.80, 0.56, 0.32); }
    // stands
    float top = 136 - 14 * saturate(1 - abs(p.x) / 150);
    if (p.y < top && p.y > 90) { float row = floor(p.y / 5); c = float3(0.105, 0.10, 0.19) * (0.8 + 0.3 * fmod(row, 2)); float2 f = floor(float2(p.x / 3, row)); float h = h2(f), up = sin(t * 1.1 - f.x * 0.055) > 0.93 ? 1 : 0; if (h > 0.30 && frac(p.y / 5) < 0.55 + 0.35 * up) c = lerp(float3(0.30, 0.22, 0.32), h2(f + 5) > 0.5 ? float3(0.62, 0.22, 0.22) : float3(0.68, 0.66, 0.70), 0.55 * h2(f + 9)); if (h2(f + floor(t * 1.5) * 7.0) > 0.9982) c = 1; }
    if (abs(p.y - top) < 1) c = float3(0.26, 0.24, 0.36);
    // scoreboard
    if (box(p, -58, 118, 58, 184) > 0) { c = float3(0.045, 0.065, 0.070); if (p.x < -55 || p.x > 55 || p.y > 181 || p.y < 121) c = float3(0.16, 0.20, 0.21); }
    if (box(p, -36, 100, -30, 118) + box(p, 30, 100, 36, 118) > 0) c = float3(0.09, 0.10, 0.13);
    float2 n = (p - float2(-24, 142)) / 1.8; float on = seg(n, 91) + seg(n - float2(14.5, 0), 109); if (on > 0) c = float3(1.0, 0.74, 0.24); else if (box(p, -30, 137, 30, 179) > 0) c += float3(0.09, 0.055, 0.01);
    for (int k = 0; k < 9; k++) { float2 q = p - float2(-48 + k * 11.2, 125); if (box(q, 0, 0, 7, 8) > 0) c = float3(0.09, 0.13, 0.13); if (h1(k + 3.0) > 0.42 && box(q, 2.5, 1.5, 4.5, 6.5) > 0) c = float3(0.95, 0.86, 0.60); }
    // outfield wall, grass
    if (p.y < 92) c = p.y > 89.6 ? float3(0.90, 0.74, 0.20) : float3(0.05, 0.19, 0.16) * (frac(p.x / 40) < 0.03 ? 0.7 : 1);
    if (p.y < 76)
    {
        float d = 76 - p.y, z = 1 + d / 26, X = p.x / z; c = (fmod(floor(X / 15 + 100), 2) > 0.5 ? float3(0.14, 0.40, 0.19) : float3(0.17, 0.46, 0.22)) * (0.80 + 0.28 * d / 76) * tex(p, 2);
        if (d < 4) c = float3(0.46, 0.29, 0.19); float D = 18 / z; float dirt = length(float2(X, 26 - 34 / z * 1.9 + 8)); float2 m = float2(X, D - 7.0);
        float dia = abs(m.x) / 46 + abs(m.y) / 5.2; if (dia < 1.32) c = float3(0.60, 0.38, 0.25) * tex(p, 2); if (dia < 0.86) c = float3(0.17, 0.46, 0.22) * tex(p, 2); if (length(m * float2(0.14, 1.3)) < 1.0) c = float3(0.64, 0.42, 0.28);
        if (abs(dia - 1.0) < 0.05 && m.y < 0) c = 0.92; float2 bs = abs(float2(abs(m.x) - 46, m.y)); if (bs.x < 2.6 && bs.y < 0.35) c = 0.95; if (abs(m.x) < 2.6 && abs(m.y - 5.2) < 0.4) c = 0.95; if (abs(m.x) < 1.8 && abs(m.y) < 0.13) c = 0.95;
    }
    // light towers
    for (int s = -1; s <= 1; s += 2)
    {
        float2 q = p - float2(s * 176, 214); if (abs(q.x) < 2 && q.y < 0 && p.y > 92) c = float3(0.13, 0.12, 0.20); if (abs(q.x) < 25 && abs(q.y) < 13) { c = float3(0.16, 0.16, 0.24); float2 o = frac((q + float2(25, 13)) / float2(10, 8.67)) - 0.5; if (length(o * float2(10, 8.67)) < 3.1) c = float3(1.0, 0.98, 0.88); }
        c += float3(0.50, 0.46, 0.36) * pow(saturate(1 - length(q / float2(1.25, 1)) / 105), 2.4); float2 bd = p - float2(s * 176, 214); float ax = -s * bd.x * 0.80 - bd.y * 0.60, ay = abs(bd.x * 0.60 - s * bd.y * 0.80); c += float3(0.10, 0.095, 0.075) * step(0, ax) * saturate(1 - ay / (14 + ax * 0.35)) * saturate(1 - ax / 260);
    }
    // a home run every so often
    float T = frac(t / 9) * 2.6; for (int e = 0; e < 7; e++) { float v = T - e * 0.018; if (v > 0 && v < 1) { float2 o = floor(float2(lerp(8, -150, v), 18 + 520 * v * (1 - v) * 0.78 + 98 * v)), d = abs(p - o); if (max(d.x, d.y) < (e == 0 ? 2.1 : 1.1)) c = lerp(c, 1, e == 0 ? 1 : 0.5 - e * 0.06); } }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
