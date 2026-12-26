// City Levels - a skyline where every tower is a level meter
// scale: 3
// fps: 60
// tags: city, neon
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float lv(float i) { float s = (0.18 + 0.62 * n1(iTime * 2.6 + i * 1.9)) * (0.62 + 0.50 * iPulse() * exp(-i * 0.09)) * (1 - i * 0.012); return lerp(saturate(s), iBand(i), iAudio.w); }

float3 sky(float2 p, float t)
{
    float k = iPulse(); float3 c = lerp(float3(0.30, 0.10, 0.33), float3(0.022, 0.024, 0.085), saturate((p.y - 66) / 150)); float2 s = floor(p / 2); if (h2(s) > 0.9965 && p.y > 130) c += (0.25 + 0.20 * sin(t + h2(s + 3) * 90));
    float2 m = p - float2(128, 206); float r = length(m); c += float3(0.30, 0.22, 0.44) * (0.30 + 0.45 * k) * pow(saturate(1 - r / (70 + 26 * k)), 2); if (r < 17) c = float3(0.95, 0.90, 1.0) * (0.90 + 0.08 * step(0.6, n2(m / 5)));
    float bx = floor(p.x / 9), bh = 86 + 46 * h1(bx + 70) * saturate(1.15 - abs(p.x) / 260); if (p.y < bh) { c = float3(0.115, 0.055, 0.175); if (h2(floor(p / 3) + 9) > 0.86) c = float3(0.33, 0.17, 0.30); }
    float X = p.x + 240, i = floor(X / 15), f = X - i * 15, H = 58 + 84 * h1(i * 1.3 + 2) * saturate(1.25 - abs(p.x) / 330), y = p.y - 62, b = i < 16 ? 15 - i : i - 16; b *= 1.9;
    float v = lv(b), top = H + (h1(i + 9) > 0.6 && abs(f - 7) < 2.6 ? 7 : 0);
    if (f > 0.9 && y < top && y > 0)
    {
        c = float3(0.050, 0.040, 0.092); if (f < 2 || y > H - 1.4) c = float3(0.10, 0.075, 0.165);
        float2 g = float2(floor((f - 2) / 3), floor(y / 4)), e = float2(frac((f - 2) / 3), frac(y / 4)); float rows = floor((H - 5) / 4), on = step(g.y + 0.5, v * rows * 1.05), tip = on * step(v * rows * 1.05, g.y + 1.6);
        if (f > 2 && f < 14 && y < rows * 4 && e.x > 0.28 && e.y > 0.30) { float3 w = lerp(lerp(float3(0.20, 0.86, 0.90), float3(0.60, 0.42, 1.0), saturate(g.y / 16)), float3(1.0, 0.34, 0.62), saturate(g.y / 16 - 0.55) * 2.2); c = lerp(float3(0.092, 0.075, 0.145), w * (0.74 + 0.22 * h2(g + i)), on); if (tip > 0) c = lerp(w, 1, 0.55); }
    }
    if (h1(i + 30) > 0.70 && abs(f - 7.5) < 0.6 && y > top - 2 && y < top + 16) c = float3(0.13, 0.095, 0.20); if (h1(i + 30) > 0.70 && length(float2(f - 7.5, y - top - 16)) < 1.5) c = float3(1.0, 0.24, 0.30) * (0.35 + 0.75 * k);
    return c;
}
float3 shade(float2 p, float t)
{
    if (p.y >= 62) return sky(p, t); float d = 62 - p.y; float3 c = sky(float2(p.x + floor(sin(d * 0.75 + t * 1.6) * (0.7 + d * 0.055) + 0.5), 62 + d * 1.75), t) * float3(0.50, 0.46, 0.66) + float3(0.012, 0.010, 0.034); if (d < 1.5) c += 0.10; if (h2(float2(floor((p.x + t * 5) / 10), floor(p.y / 2))) > 0.96) c += 0.045; return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
