// Warehouse Set - lasers, haze and a moving crowd at 128 bpm
// scale: 4
// fps: 60
// tags: party, pixel, neon
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float beam(float2 p, float2 o, float a, float w) { float2 d = p - o, n = float2(sin(a), -cos(a)); float along = dot(d, n), off = abs(d.x * n.y - d.y * n.x); return step(0, along) * saturate(1 - off / (w + along * 0.012)) * saturate(1 - along / 330); }
float3 shade(float2 p, float t)
{
    float beat = iBeat, k = iPulse(), bar = floor(beat / 16); float3 A = lerp(float3(0.10, 0.95, 0.75), float3(0.35, 0.45, 1.0), fmod(bar, 2)), B = lerp(float3(1.0, 0.18, 0.55), float3(0.95, 0.35, 0.12), fmod(bar, 2));
    float haze = n2(float2(p.x / 58 + t * 0.10, p.y / 34 - t * 0.05)) * 0.6 + n2(float2(p.x / 21 - t * 0.14, p.y / 15)) * 0.4;
    float3 c = float3(0.020, 0.018, 0.036) + float3(0.060, 0.050, 0.105) * haze + A * 0.10 * haze * saturate(1 - length((p - float2(0, 120)) / float2(260, 120)));
    // brick back wall + steel
    if (p.y < 190) c += 0.010 * step(0.12, frac(p.y / 7)) * step(0.08, frac(p.x / 16 + 0.5 * floor(p.y / 7)));
    // led wall behind the booth
    float2 w = p - float2(0, 118);
    if (abs(w.x) < 92 && abs(w.y) < 34)
    {
        float2 g = floor(w / 4); float r = length(g * float2(1, 1.25)); float v = 0.5 + 0.5 * sin(r * 0.75 - beat * 3.1416); v = pow(v, 3);
        c = lerp(A, B, saturate(r / 24)) * (0.14 + 1.05 * v * (0.65 + 0.35 * k)); c *= step(0.2, frac(w.x / 4)) * step(0.2, frac(w.y / 4)) * 0.75 + 0.25;
    }
    // truss
    if (abs(p.y - 222) < 6) { float z = abs(frac(p.x / 12) - 0.5) * 24 - 6; if (abs(p.y - 222) > 4.6 || abs(p.y - 222 - z) < 1) c = 0.11; }
    float lit = 0.62 + 0.38 * haze;
    for (int i = 0; i < 6; i++)
    {
        float x = (i - 2.5) * 78, a = sin(t * 0.55 + i * 0.9) * 0.62; c += lerp(A, B, i % 2) * beam(p, float2(x, 214), a, 4.0) * lerp(0.72, 0.35 + 0.80 * iBand(4 + i * 4), iAudio.w) * lit; float2 d = p - float2(x, 213); if (max(abs(d.x), abs(d.y)) < 3.5) c = 0.55 + 0.45 * A;
    }
    for (int j = 0; j < 9; j++)
    {
        float s = (j - 4) / 4.0, a = 3.1416 + s * (0.95 + 0.30 * sin(t * 0.42)) + 0.10 * sin(t * 0.9); c += (fmod(floor(beat / 8), 2) > 0.5 ? B : A) * step(0.45, beam(p, float2(0, 82), a, 1.0)) * lerp(0.95, 0.30 + 0.95 * k, iAudio.w) * lit;
    }
    // booth, speakers, dj
    float bob = floor(1.7 * k);
    if (abs(p.x) < 5 && p.y > 78 && p.y < 100 - bob) c = float3(0.02, 0.018, 0.03); if (max(abs(p.x), abs(p.y - 104 + bob)) < 4.6) c = float3(0.02, 0.018, 0.03);
    if (abs(p.x) < 34 && p.y < 82 && p.y > 50) { c = float3(0.045, 0.042, 0.065); if (p.y > 79) c = A * 0.8; }
    float sx = abs(p.x) - 132; if (abs(sx) < 21 && p.y < 122) { c = float3(0.036, 0.034, 0.05); float2 d = float2(sx, fmod(p.y, 40) - 20); float r = length(d); if (r < 15) c = 0.075 - 0.04 * step(r, 12) + 0.07 * step(r, 5 + 1.6 * k); if (abs(sx) > 19) c = 0.07; }
    // crowd, three rows deep
    for (int l = 0; l < 3; l++)
    {
        float s = 11 + l * 4, x = p.x + l * 7, id = floor(x / s), f = x - (id + 0.5) * s, r = h1(id + l * 40); float jump = 3.6 * abs(sin(3.14159 * (beat * 0.5 + 0.06 * r))) * (0.5 + 0.5 * h1(id + 9));
        float top = 54 - l * 15 + 9 * r + jump; float3 dark = float3(0.030, 0.026, 0.050) * (1 - l * 0.30) + A * 0.028 * (2 - l); float hd = s * 0.25;
        float body = step(abs(f), s * 0.40) * step(p.y, top - hd * 1.5), head = step(length(float2(f, p.y - top)), hd), arm = r > 0.60 ? step(abs(f - s * 0.33), 1.1 + l * 0.35) * step(p.y, top + 13 + l * 4) : 0;
        if (body + head + arm > 0) c = dark; if (r > 0.93 && length(float2(f - s * 0.33, p.y - top - 14 - l * 4)) < 2) c = float3(0.75, 0.82, 0.95);
    }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
