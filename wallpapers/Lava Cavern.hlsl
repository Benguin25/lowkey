// Lava Cavern - a blocky underground sea of fire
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
    float3 c = lerp(float3(0.55, 0.16, 0.05), float3(0.10, 0.025, 0.035), saturate((p.y - 40) / 150));
    float2 p0 = p;
    for (int i = 0; i < 4; i++)
    {
        p = p0 + float2(iLean().x * (3 + 6 * i), 0);
        float s = 3 + i * 1.5, sp = 0.6 + i * 1.1; float2 q = float2(p.x + t * sp + i * 311, p.y), b = floor(q / s);
        float up = 215 - i * 1 + 0 - 62 * n1(b.x * s / 46 + i * 9) - 34 * pow(n1(b.x * s / 13 + i * 5), 3) + i * 22;
        float lo = 34 + (3 - i) * 7 + 50 * pow(n1(b.x * s / 58 + i * 17 + 3), 2.0) - i * 9;
        float3 rock = lerp(float3(0.30, 0.085, 0.05), float3(0.055, 0.03, 0.045), (i + 1) / 4.0);
        float y = b.y * s;
        // falls of lava pour from the ceiling
        float cell = floor(q.x / 92), fx = cell * 92 + 20 + 50 * h1(cell + i * 3);
        if (i < 3 && h1(cell * 3 + i * 7) > 0.45 && abs(q.x - fx) < 5 - i && p.y > 30)
        { float f = h2(floor(float2(q.x / 2, (p.y + t * 34) / 5))); c = lerp(float3(0.95, 0.30, 0.05), float3(1.0, 0.72, 0.20), f) * (0.72 + 0.09 * i); }
        if (y > up || y < lo)
        {
            float lit = saturate(1 - (y - 20) / 95); c = rock * (0.72 + 0.5 * h2(b + i * 7)) + float3(0.34, 0.09, 0.015) * lit * lit * (0.6 + 0.4 * h2(b));
            if (h2(b * 1.3 + i) > 0.985) c += float3(0.55, 0.30, 0.08) * (0.6 + 0.4 * sin(t + b.x));
        }
    }
    if (p.y < 34 + 1.2 * sin(p.x * 0.05 + t * 0.6))
    {
        float z = 1 + (34 - p.y) / 16; float2 b = floor(float2(p.x / (5 * z) + t * 0.12, z * 5));
        float v = n2(b * 0.45 + float2(t * 0.22, -t * 0.10)); v = v * 0.75 + 0.25 * h2(b);
        c = lerp(float3(0.42, 0.055, 0.02), float3(1.0, 0.47, 0.07), smoothstep(0.28, 0.62, v)); c = lerp(c, float3(1.0, 0.86, 0.38), smoothstep(0.64, 0.80, v));
        if (p.y > 32) c += 0.2;
    }
    c += float3(0.30, 0.09, 0.015) * saturate(1 - abs(p.y - 34) / 60) * 0.55;
    for (int k = 0; k < 22; k++)
    {
        float a = h1(k + 1.0), life = frac(t * (0.05 + 0.06 * a) + h1(k + 50.0));
        float2 e = float2((h1(k + 9.0) - 0.5) * 500 + sin(t * 0.8 + k) * 9, 34 + life * 170), d = abs(p - floor(e));
        if (max(d.x, d.y) < 1.1) c = lerp(c, float3(1.0, 0.66, 0.22), 1 - life);
    }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
