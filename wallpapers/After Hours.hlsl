// After Hours - an endless market that never closes
// scale: 2
// fps: 30
// tags: tech
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float price(float i) { return 118 + 74 * (n1(i * 0.045) - 0.5) * 2 * 0.72 + 34 * (n1(i * 0.17 + 50) - 0.5) + 17 * (n1(i * 0.61 + 9) - 0.5); }
float avg(float x) { return (price(x) + price(x - 2) + price(x - 4) + price(x - 6) + price(x - 8)) / 5; }
float3 shade(float2 p, float t)
{
    float3 c = lerp(float3(0.040, 0.050, 0.085), float3(0.020, 0.024, 0.045), saturate(p.y / 270)); float s = 9, sc = t * 5, X = p.x + sc, i = floor(X / s), f = X - i * s, live = floor((150 + sc) / s);
    if (frac(p.y / 30) < 0.034 || frac(X / 72) < 0.014) c += float3(0.020, 0.026, 0.044);
    float o = price(i), cl = price(i + 1), hi = max(o, cl) + 11 * h1(i + 3), lo = min(o, cl) - 11 * h1(i + 8); float edge = p.x - 150;
    if (i == live) { float w = 0.5 + 0.5 * sin(t * 3.1) * 0.5 + 0.25 * sin(t * 7.3); cl = lerp(o, cl, w); hi = max(o, cl) + 3; lo = min(o, cl) - 3; }
    float up = step(o, cl); float3 k = lerp(float3(0.96, 0.27, 0.40), float3(0.16, 0.84, 0.62), up);
    if (i <= live)
    {
        float vol = 8 + 30 * h1(i + 21) * (0.5 + abs(cl - o) / 10); if (p.y < vol && f > 1.5 && f < 7.5) c = lerp(c, k, 0.24);
        if (p.y > min(o, cl) - 14 && p.y < max(o, cl) + 14 && f > 0 ) c += k * 0.045;
        if (abs(f - 4.5) < 0.6 && p.y > lo && p.y < hi) c = k * 0.72; if (f > 1.5 && f < 7.5 && p.y > min(o, cl) - 0.6 && p.y < max(o, cl) + 0.6) c = k * (f < 2.6 ? 1.0 : 0.86);
        float a = avg(X / s), a2 = avg(X / s - 7) * 0.5 + avg(X / s - 14) * 0.5; float d = abs(p.y - a), d2 = abs(p.y - a2); c += float3(0.42, 0.50, 1.0) * (saturate(1.5 - d) * 0.9 + 0.12 * exp(-d / 6)); c += float3(1.0, 0.66, 0.24) * (saturate(1.4 - d2) * 0.75 + 0.07 * exp(-d2 / 6));
    }
    float lp = price(live), lw = 0.5 + 0.5 * sin(t * 3.1) * 0.5 + 0.25 * sin(t * 7.3); lp = lerp(lp, price(live + 1), lw); float3 lk = lerp(float3(0.96, 0.27, 0.40), float3(0.16, 0.84, 0.62), step(price(live), lp));
    if (abs(p.y - lp) < 0.55 && frac(p.x / 6) < 0.5) c = lerp(c, lk, 0.55); float lx = (live + 0.5) * s - sc; float2 dd = p - float2(lx, lp); c += lk * 0.55 * exp(-length(dd) / 9);
    if (box(p, 204, lp - 6, 236, lp + 6) > 0) { c = lk * 0.90; float2 q = p - float2(220, lp); float dir = step(price(live), lp) * 2 - 1; if (abs(q.y) < 3.5 && abs(q.x) < 3.5 - q.y * dir) c = float3(0.03, 0.05, 0.06); }
    // order book flicker on the far right
    if (p.x > 178 && p.x < 200) { float r = floor(p.y / 5), z = 20 * n1(r * 0.7 + floor(t * 1.5 + h1(r) * 3) * 0.37); if (frac(p.y / 5) > 0.25 && 200 - p.x < z && p.y > 45) c = lerp(c, r * 5 > lp ? float3(0.96, 0.27, 0.40) : float3(0.16, 0.84, 0.62), 0.20); }
    c *= 0.72 + 0.28 * saturate(1.35 - length((p - float2(20, 135)) / float2(290, 190))); return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
