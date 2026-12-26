// Northern Lights - aurora over frozen blocky peaks and a campfire
// scale: 4
// fps: 30
// tags: blocky, snow, pixel, cozy
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 sky(float2 p, float t)
{
    float3 c = lerp(float3(0.075, 0.125, 0.235), float3(0.012, 0.02, 0.065), saturate(p.y / 250)); float2 s = floor(p / 2); float h = h2(s); if (h > 0.9955) c += (0.32 + 0.28 * sin(t * (0.6 + h2(s + 3)) + h * 7000)) * saturate(p.y / 120 - 0.5);
    for (int i = 0; i < 3; i++)
    {
        float x = p.x / 100 + i * 3.7, base = 146 + i * 25 + 25 * sin(x * 1.3 + t * 0.10 + i) + 13 * sin(x * 3.1 - t * 0.16), d = p.y - base; float ray = 0.42 + 0.58 * n1(p.x / 7 + 9 * sin(x + t * 0.07) + i * 40 + t * 0.35), len = 34 + 44 * n1(x * 2 + t * 0.12);
        float v = d > 0 ? exp(-d / len) : exp(d / 3.5); v *= ray * (0.50 + 0.50 * n1(x * 1.1 - t * 0.09 + 20)); v = floor(v * 14) / 14; c += lerp(lerp(float3(0.10, 0.92, 0.56), float3(0.12, 0.70, 0.86), i / 2.0), float3(0.66, 0.24, 0.92), saturate(d / 88)) * v * 0.80;
    }
    return c;
}
float3 land(float2 p, float t)
{
    float3 c = sky(p, t);
    float2 p0 = p;
    for (int i = 0; i < 3; i++)
    {
        p = p0 + float2(iLean().x * (3 + 5 * i), 0); float s = 3 + i * 1.5; float2 b = floor(float2(p.x + i * 419, p.y) / s); float x = b.x * s, r = 1 - abs(frac(x / (190 - i * 28) + i * 0.37) * 2 - 1), h = 62 - i * 3 + r * r * (104 - i * 36) + 15 * n1(x / 15 + i * 3) + 7 * n1(x / 5);
        float y = b.y * s; if (y < h) { float snow = step(h - 16 - 24 * r - 11 * h1(b.x + i), y), side = frac(x / (190 - i * 28) + i * 0.37) < 0.5 ? 1 : 0.70; c = lerp(lerp(float3(0.115, 0.145, 0.225), float3(0.06, 0.082, 0.135), i / 2.0), lerp(float3(0.36, 0.52, 0.66), float3(0.42, 0.58, 0.70), i / 2.0) * side, snow) * (0.86 + 0.22 * h2(b + i * 5)); }
    }
    for (int k = 0; k < 14; k++) { float id = k + 1, x = -236 + k * 35 + 14 * h1(id), z = 0.8 + 0.5 * h1(id + 7); if (abs(x - 62) < 40) z = 0; float2 q = floor((p - float2(x, 62)) / 3) * 3; if (z > 0) { float yy = q.y / z; if (yy >= 0 && yy < 44 && abs(q.x) < (1 - frac(yy / 14.7)) * (10 - 2.4 * floor(yy / 14.7)) * z + 1) c = (frac(yy / 14.7) < 0.28 ? float3(0.40, 0.56, 0.66) : float3(0.035, 0.085, 0.105)) * (0.85 + 0.25 * h2(q)); } }
    if (p.y < 64 + 2 * n1(p.x / 13)) c = float3(0.36, 0.52, 0.64) * (0.84 + 0.18 * h2(floor(p / 3)));
    // tent + campfire
    float2 q = p - float2(48, 63); float e = 27 - q.y; if (q.y > 0 && q.y < 27 && abs(q.x) < e * 0.95) { c = float3(0.86, 0.44, 0.17) * (q.x > 0 ? 0.62 : 0.92); if (abs(q.x + 6) < (20 - q.y) * 0.40 && q.y < 20) c = float3(1.0, 0.80, 0.42); }
    float2 f = p - float2(88, 63); float fl = 0.88 + 0.12 * sin(t * 11) * sin(t * 7.3); if (abs(f.x) < 8 && f.y > 0 && f.y < 3) c = float3(0.21, 0.125, 0.08); float2 g = floor(f / 2); if (f.y > 2 && f.y < 6 + 13 * n1(g.x * 0.9 + t * 5) * (1 - abs(f.x) / 8) && abs(f.x) < 7) c = lerp(float3(1.0, 0.44, 0.10), float3(1.0, 0.90, 0.46), h2(g + floor(t * 9)));
    c += float3(0.52, 0.24, 0.07) * pow(saturate(1 - length(f * float2(0.8, 1)) / 62), 2) * fl; for (int m = 0; m < 7; m++) { float v = frac(t * 0.28 + h1(m + 2.0)); float2 z = abs(f - floor(float2(9 * sin(v * 5 + m), 10 + v * 58))); if (max(z.x, z.y) < 0.8) c = lerp(c, float3(1.0, 0.68, 0.28), 1 - v); }
    return c;
}
float3 shade(float2 p, float t)
{
    if (p.y >= 54) return land(p, t); float d = 54 - p.y; float3 c = land(float2(p.x + floor(sin(d * 0.5 + t * 0.35) * d * 0.030 + 0.5), 54 + d * 3.1), t) * float3(0.60, 0.68, 0.78) + float3(0.018, 0.035, 0.055);
    float k = n1(p.x * 0.05 + d * 0.33) + n1(p.x * 0.017 - d * 0.21 + 7); if (frac(k * 4) < 0.028) c += 0.075; if (d < 1.6) c += 0.16; return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
