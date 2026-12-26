// Rail Run - an ore cart rattling through an endless mine
// scale: 4
// fps: 30
// tags: blocky, pixel
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 shade(float2 p, float t)
{
    float go = t * 46; float3 c = lerp(float3(0.115, 0.085, 0.115), float3(0.035, 0.03, 0.055), saturate(p.y / 250));
    float2 p0 = p;
    for (int i = 0; i < 3; i++)
    {
        p = p0 + float2(iLean().x * (2 + 4 * i), 0);
        float s = 4 + i * 2; float2 q = float2(p.x + go * (0.12 + 0.17 * i) + i * 300, p.y), b = floor(q / s); float x = b.x * s, y = b.y * s;
        float up = 226 - i * 0 + i * 12 - 50 * n1(x / 48 + i * 5) - 18 * n1(x / 13 + i), lo = 40 - i * 17 + 58 * pow(n1(x / 54 + i * 11), 1.6);
        if (y > up || y < lo) { c = lerp(float3(0.165, 0.125, 0.155), float3(0.075, 0.062, 0.085), i / 2.0) * (0.74 + 0.42 * h2(b + i * 9)); float2 v = floor(b / 3); float o = h2(v + i * 3); if (o > 0.955 && h2(b * 1.3) > 0.45) c = (o > 0.985 ? float3(0.95, 0.70, 0.24) : o > 0.97 ? float3(0.30, 0.78, 0.80) : float3(0.86, 0.36, 0.30)) * (0.55 + 0.25 * sin(t * 2 + b.x)); }
    }
    float wx = p.x + go, cell = floor(wx / 112), f = wx - cell * 112 - 56;
    // trestle
    if (p.y < 66) { if (abs(f) < 4) c = float3(0.30, 0.195, 0.125) * tex(float2(wx, p.y), 4); if (abs(abs(f) - (66 - p.y) * 0.85) < 1.8 && p.y > 8) c = float3(0.21, 0.135, 0.095); }
    if (p.y > 60 && p.y < 67) c = float3(0.36, 0.235, 0.145) * (0.80 + 0.28 * h1(floor(wx / 9))) * (frac(wx / 9) < 0.12 ? 0.55 : 1);
    // frames and lanterns
    if (abs(abs(f) - 40) < 3.2 && p.y > 66 && p.y < 184) c = float3(0.265, 0.17, 0.115) * tex(float2(wx, p.y), 4); if (abs(f) < 50 && p.y > 180 && p.y < 189) c = float3(0.33, 0.215, 0.14) * tex(float2(wx, p.y), 4);
    float2 l = float2(f - 2 * sin(t * 1.7 + cell), p.y - 158); if (abs(l.x) < 0.8 && l.y > 5 && l.y < 23) c = 0.09; if (abs(l.x) < 5 && abs(l.y) < 6) c = abs(l.x) < 3.4 && abs(l.y) < 4 ? float3(1.0, 0.82, 0.44) : float3(0.17, 0.13, 0.12);
    c += float3(0.42, 0.245, 0.09) * pow(saturate(1 - length(l) / 78), 2) * (0.92 + 0.08 * sin(t * 9 + cell * 3));
    if (p.y > 66 && p.y < 69.5) c = float3(0.50, 0.51, 0.58) * (p.y > 68 ? 1.25 : 0.7);
    // the cart
    float bob = frac(go / 56) < 0.10 ? 1 : 0; float2 k = p - float2(-24, 70 + bob); float w = 25 + k.y * 0.16;
    if (k.y > 33 && k.y < 34 + 13 * (1 - pow(abs(k.x) / 27, 2)) + 3 * h1(floor(k.x / 5)) && abs(k.x) < 27) { float g = h2(floor(k / 5) + 3); c = (g > 0.66 ? float3(0.98, 0.74, 0.26) : g > 0.33 ? float3(0.32, 0.80, 0.80) : float3(0.62, 0.42, 0.92)) * (0.70 + 0.35 * h2(floor(k / 2.5))); }
    if (k.y > 6 && k.y < 35 && abs(k.x) < w) { c = float3(0.27, 0.285, 0.35) * (0.86 + 0.22 * h2(floor(k / 4))); if (k.y > 31 || abs(k.x) > w - 3) c = float3(0.42, 0.44, 0.52); if (frac((k.x + 60) / 13) < 0.14 && k.y < 30) c *= 0.7; }
    for (int s2 = -1; s2 <= 1; s2 += 2) { float2 o = k - float2(s2 * 15, 6); float r = length(o); if (r < 7) { float a = go / 7; float2 d = float2(o.x * cos(a) - o.y * sin(a), o.x * sin(a) + o.y * cos(a)); c = r > 5 ? float3(0.36, 0.37, 0.44) : (abs(d.x) < 1 || abs(d.y) < 1) ? float3(0.40, 0.41, 0.48) : float3(0.09, 0.09, 0.12); } }
    float2 h = k - float2(31, 25); if (abs(h.x) < 3 && abs(h.y) < 3) c = float3(1.0, 0.94, 0.70); if (h.x > 0) c += float3(0.40, 0.33, 0.18) * saturate(1 - abs(h.y + h.x * 0.06) / (4 + h.x * 0.27)) * saturate(1 - h.x / 230) * 0.75;
    for (int e = 0; e < 7; e++) { float u = frac(t * 1.9 + h1(e + 1.0)), n = floor(t * 1.9 + h1(e + 1.0)); if (h1(n * 3.1 + e) > 0.45) { float2 z = abs(k - floor(float2(-20 - u * 60, 1 + 26 * u * (1 - u) * (1 + h1(n + e))))); if (max(z.x, z.y) < 0.9) c = float3(1.0, 0.74, 0.30); } }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
