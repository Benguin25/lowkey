// House in the Rain - a dark modern waterfront build on a wet night
// scale: 4
// fps: 30
// tags: city, pixel, cozy
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 tree(float3 c, float2 p, float x, float y, float s)
{
    float2 b = floor((p - float2(x, y)) / s);
    if (abs(b.x) < 0.5 && b.y >= 0 && b.y < 5) c = float3(0.10, 0.075, 0.07);
    float w = b.y > 7.5 ? 1.5 : b.y > 6.5 ? 2.5 : 3.5;
    if (abs(b.x) < w && b.y >= 4 && b.y < 9) c = float3(0.06, 0.14, 0.12) * (0.7 + 0.6 * h2(b + x));
    return c;
}
float3 world(float2 p, float t)
{
    float3 c = lerp(float3(0.16, 0.20, 0.27), float3(0.05, 0.065, 0.11), saturate(p.y / 250));
    c += 0.035 * (n2(float2(p.x / 46 + t * 0.05, p.y / 17)) - 0.5) * step(150, p.y);
    float bolt = pow(saturate(sin(t * 0.37) * sin(t * 0.83 + 1)), 24); c += float3(0.10, 0.12, 0.17) * bolt;
    float2 b = floor(p / 5);
    if (b.y < 15 + floor(13 * n1(b.x * 0.10 + 4))) c = float3(0.075, 0.10, 0.145) * tex(p, 5);
    b = floor(p / 4);
    if (b.y < 18 + floor(8 * n1(b.x * 0.16 + 40))) c = float3(0.05, 0.085, 0.10) * tex(p, 4);
    c = tree(c, p, -176, 72, 6); c = tree(c, p, -138, 72, 5); c = tree(c, p, 176, 72, 6); c = tree(c, p, 214, 72, 5); c = tree(c, p, -222, 72, 5);
    // ground
    if (p.y < 74) c = (p.y > 70 ? float3(0.07, 0.15, 0.11) : float3(0.12, 0.11, 0.12)) * tex(p, 4);
    // lower floor
    float glow = 0.93 + 0.07 * sin(t * 0.7);
    float3 warm = float3(1.0, 0.70, 0.34) * glow, wall = float3(0.125, 0.13, 0.155) * tex(p, 4);
    if (box(p, -96, 74, 60, 112) > 0) c = wall;
    if (box(p, -88, 78, -20, 106) > 0) { c = warm * (0.60 + 0.35 * saturate((p.y - 76) / 30)); if (box(p, -78, 78, -58, 88) + box(p, -48, 78, -44, 98) > 0) c *= 0.42; }
    if (box(p, -12, 74, 4, 102) > 0) c = float3(0.27, 0.165, 0.10) * tex(p, 4);
    if (box(p, 12, 78, 54, 106) > 0) { c = warm * 0.62; if (box(p, 22, 78, 44, 86) > 0) c *= 0.5; }
    // floating upper floor
    if (box(p, -60, 112, 104, 156) > 0) c = float3(0.082, 0.086, 0.108) * tex(p, 4);
    if (box(p, -52, 120, -16, 148) > 0) c = float3(0.30, 0.18, 0.105) * (0.8 + 0.25 * step(0.5, frac(p.x / 8)));
    if (box(p, -8, 118, 96, 150) > 0) { c = warm * (0.55 + 0.35 * saturate((p.y - 118) / 32)); if (box(p, 16, 118, 40, 126) + box(p, 70, 118, 76, 140) > 0) c *= 0.4; }
    if (box(p, -88, 74, 104, 156) > 0 && frac((p.x + 200) / 26) < 0.07 && (box(p, -88, 78, -20, 106) + box(p, 12, 78, 54, 106) + box(p, -8, 118, 96, 150)) > 0) c = float3(0.05, 0.05, 0.065);
    if (box(p, -66, 156, 110, 160) + box(p, -100, 110, 66, 113) > 0) c = float3(0.19, 0.20, 0.235);
    // rooftop garden, posts, balcony rail
    if (box(p, -56, 160, -26, 165) > 0) c = float3(0.07, 0.17, 0.12) * tex(p, 3);
    if (box(p, 98, 74, 102, 112) > 0) c = float3(0.15, 0.155, 0.18);
    if (box(p, -96, 113, -60, 122) > 0 && (p.y > 120 || frac(p.x / 6) < 0.2)) c = float3(0.24, 0.25, 0.28);
    // infinity pool
    if (box(p, 104, 66, 166, 76) > 0) c = p.y > 73 ? float3(0.20, 0.80, 0.82) * (0.75 + 0.2 * sin(p.x * 0.4 + t * 1.5)) : float3(0.10, 0.36, 0.42) * tex(p, 4);
    // path lights
    for (int i = 0; i < 5; i++) { float2 d = p - float2(-216 + i * 27, 77); c += float3(0.60, 0.38, 0.16) * saturate(1 - length(d) / 9) * 0.8; }
    c += float3(0.16, 0.095, 0.035) * saturate(1 - length((p - float2(10, 115)) / float2(170, 90)));
    return c;
}
float3 shade(float2 p, float t)
{
    float3 c; float shore = 60;
    if (p.y >= shore) c = world(p, t);
    else
    {
        float d = shore - p.y;
        float2 q = float2(p.x + floor(sin(d * 0.8 + t * 2.2) * (0.8 + d * 0.06) + 0.5), shore + d * 1.6);
        c = world(q, t) * float3(0.46, 0.55, 0.66) + float3(0.0, 0.01, 0.022);
        float2 cell = floor(float2(p.x / 14, p.y / 5)); float ph = frac(t * 0.9 + h2(cell)); float2 o = (frac(float2(p.x / 14, p.y / 5)) - 0.5) * float2(14, 9);
        if (h2(cell + floor(t * 0.9 + h2(cell))) > 0.6 && abs(length(o) - ph * 5) < 0.6) c += 0.10 * (1 - ph);
    }
    for (int k = 0; k < 3; k++)
    {
        float s = 1 + k * 0.5, x = floor((p.x + p.y * 0.10) * s), v = 260 + 90 * h1(x + k * 31), y = frac((p.y + t * v) / 190 + h1(x * 1.7 + k));
        if (h1(x + k * 77) > 0.86 && y < 0.055) c += float3(0.17, 0.20, 0.25) / s;
    }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
