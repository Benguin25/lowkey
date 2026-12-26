// Speaker Wall - a wall of subs, each one moving to its own frequency
// scale: 2
// fps: 60
// tags: party
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float lv(float i) { float s = (0.18 + 0.62 * n1(iTime * 2.6 + i * 1.9)) * (0.62 + 0.50 * iPulse() * exp(-i * 0.09)) * (1 - i * 0.012); return lerp(saturate(s), iBand(i), iAudio.w); }

float3 cone(float3 c, float2 d, float R, float v, float3 h)
{
    float r = length(d); if (r > R + 3) return c; float push = v * v * 0.16; c = r > R ? float3(0.215, 0.215, 0.255) : float3(0.050, 0.050, 0.064); float2 n = d / max(r, 0.01); float li = dot(n, normalize(float2(-0.5, 0.85)));
    if (r < R * 0.95) { float u = r / (R * 0.95); c = float3(0.098, 0.098, 0.122) * (1 + 0.45 * li * sin(saturate((u - 0.80) / 0.20) * 3.1416)); if (u < 0.80) { float w = u / 0.80; c = lerp(float3(0.150, 0.150, 0.186), float3(0.066, 0.066, 0.088), pow(w, 0.6 + push)) * (1 - 0.32 * li * w) * (1 + 0.9 * push); if (frac(w * 7 - v * 0.8) < 0.10) c *= 0.80; } }
    float cp = R * (0.27 + 0.085 * v); if (r < cp) c = lerp(float3(0.27, 0.27, 0.33), float3(0.105, 0.105, 0.135), saturate(length(d - float2(-0.3, 0.35) * cp) / (cp * 1.25))) + h * 0.30 * v; if (abs(r - R * 0.965) < 0.9) c = lerp(c, h, 0.15 + 0.85 * v); return c;
}
float3 shade(float2 p, float t)
{
    float k = iPulse(), shake = floor(1.6 * k * k); p.y += shake * (h1(floor(iBeat)) > 0.5 ? 1 : -1); float2 g = float2(floor((p.x + 240) / 80), floor(p.y / 90)), q = float2(p.x + 240 - g.x * 80 - 40, p.y - g.y * 90 - 45); float3 c;
    float id = g.x + g.y * 6, band = abs(g.x - 2.5) - 0.5, v = lv(g.y * 7 + band * 3.2); float3 h = 0.58 + 0.42 * cos(t * 0.12 + g.y * 0.9 + band * 0.45 + float3(3.6, 1.8, 5.6)); float2 a = abs(q);
    c = float3(0.082, 0.080, 0.100) * (0.90 + 0.18 * h2(floor(p))); if (a.x > 37.5 || a.y > 42.5) c = float3(0.017, 0.017, 0.024); else if (a.x > 36 || a.y > 41) c = float3(0.17, 0.168, 0.205); if (length(a - float2(33, 38)) < 1.9) c = float3(0.36, 0.36, 0.42);
    float kind = fmod(g.x + g.y * 2, 3);
    if (kind < 0.5) c = cone(c, q, 33, v, h);
    else if (kind < 1.5) { c = cone(c, q - float2(0, -9), 25, v, h); float w = lv(g.y * 7 + band * 3.2 + 9); if (abs(q.x) < 29 && abs(q.y - 28) < 8) { c = float3(0.058, 0.058, 0.074); float s = floor((q.x + 27) / 4.5); if (abs(q.x) < 27 && abs(q.y - 28) < 5.5 && frac((q.x + 27) / 4.5) > 0.28) c = h * (abs(s - 5.5) < w * 6.8 ? 0.95 : 0.11); } }
    else { for (int i = 0; i < 4; i++) { float2 o = float2(i % 2 ? 17.5 : -17.5, i < 2 ? 19.5 : -19.5); c = cone(c, q - o, 14.5, lv(g.y * 7 + band * 3.2 + i * 2.5), h); } }
    c += h * (0.018 + 0.13 * v * v) * saturate(1.15 - length(q) / 62);
    float beam = 0; for (int b = 0; b < 3; b++) { float x = (b - 1) * 150 + 55 * sin(t * 0.33 + b * 2.1); beam += saturate(1 - abs(p.x - x - (270 - p.y) * 0.24 * sin(t * 0.27 + b)) / (15 + (270 - p.y) * 0.24)); } c *= 0.95 + 0.62 * beam + 0.30 * k; return c * (1.08 - 0.40 * length((p - float2(0, 135)) / float2(290, 200)));
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
