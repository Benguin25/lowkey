// Festival Night - main stage, fireworks and a ferris wheel
// scale: 4
// fps: 60
// tags: party, pixel
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float seg(float2 p, float2 a, float2 b) { float2 d = b - a, q = p - a; return length(q - d * saturate(dot(q, d) / dot(d, d))); }
float3 shade(float2 p, float t)
{
    float beat = iBeat, k = iPulse(); float3 A = 0.55 + 0.45 * cos(t * 0.13 + float3(0, 2.1, 4.2)), B = 0.55 + 0.45 * cos(t * 0.13 + 2.4 + float3(0, 2.1, 4.2));
    float g = saturate(floor(p.y / 6) * 6 / 260); float3 c = lerp(float3(0.62, 0.25, 0.36), float3(0.20, 0.115, 0.34), saturate((g - 0.22) * 2.8)); c = lerp(c, float3(0.035, 0.035, 0.125), saturate((g - 0.50) * 2)); float2 s = floor(p / 2); if (h2(s) > 0.9972 && p.y > 150) c += 0.35;
    // fireworks
    for (int i = 0; i < 4; i++)
    {
        float cyc = t / 3.4 + i * 0.27, n = floor(cyc), u = frac(cyc), id = n * 7 + i; float2 o = float2((h1(id) - 0.5) * 390, 196 + 48 * h1(id + 3)); float3 col = 0.60 + 0.40 * cos(h1(id + 5) * 6.28 + float3(0, 2.1, 4.2));
        if (u < 0.25) { float y = lerp(70, o.y, 1 - pow(1 - u * 4, 2)); if (abs(p.x - floor(o.x)) < 0.8 && p.y < y && p.y > y - 13) c += float3(0.65, 0.48, 0.28); }
        else { float v = (u - 0.25) / 0.75, R = 47 * (1 - pow(1 - v, 3)); float2 d = p - o; d.y += 24 * v * v; if (length(d) < R + 4) for (int a = 0; a < 18; a++) { float an = a * 0.349 + id; float2 r = float2(cos(an), sin(an)) * (a % 2 ? 1 : 0.62); float l = seg(d, r * R * 0.72, r * R); if (l < 1.0) c += col * (1 - v) * 1.1; } c += col * 0.30 * pow(saturate(1 - length(d) / 105), 2) * pow(1 - v, 3); }
    }
    // hills
    if (p.y < 74 + 13 * n1(p.x / 60)) c = float3(0.095, 0.06, 0.155);
    // ferris wheel
    float2 w = p - float2(-168, 128); float r = length(w); if (r < 62)
    {
        if (abs(r - 51) < 1.1 || abs(r - 43) < 0.8) c = float3(0.50, 0.44, 0.66); for (int a = 0; a < 6; a++) { float an = a * 0.5236 + t * 0.10; float2 d = float2(cos(an), sin(an)); if (abs(w.x * d.y - w.y * d.x) < 0.65 && r < 51) c = lerp(float3(0.36, 0.32, 0.50), A, 0.35 + 0.35 * sin(r * 0.25 - t * 3)); for (int z = -1; z <= 1; z += 2) { float2 q = w - floor(d * 51 * z) + float2(0, 5); if (abs(q.x) < 4.2 && abs(q.y) < 4) c = (a % 2 ? A : B) * (q.y > 1.5 ? 1.0 : 0.62); } }
        if (r < 5) c = float3(1.0, 0.86, 0.56);
    }
    if (p.y < 128 && p.y > 56 && abs(abs(w.x) - (128 - p.y) * 0.42) < 1.5) c = float3(0.29, 0.25, 0.40);
    // stage
    float2 q = p - float2(34, 58); float ax = abs(q.x);
    for (int b = 0; b < 6; b++) { float sx = b < 3 ? -1 : 1, a = sx * (0.28 + 0.30 * (b % 3) + 0.17 * sin(t * 0.6 + b)); float2 o = q - float2(sx * (22 + 34 * (b % 3)), 112), d = float2(sin(a), cos(a)); float al = dot(o, d), of = abs(o.x * d.y - o.y * d.x); if (al > 0) c += (b % 2 ? A : B) * 0.42 * saturate(1 - of / (2 + al * 0.05)) * saturate(1 - al / 150); }
    float arch = 118 - pow(ax / 104, 2) * 34; if (ax < 108 && q.y < arch && q.y > 0) { c = float3(0.065, 0.055, 0.105); if (q.y > arch - 7) { c = float3(0.115, 0.10, 0.17); if (frac(q.x / 9 + 0.5) < 0.42 && abs(q.y - arch + 3.5) < 1.6) c = lerp(A, B, step(0.5, frac(floor(q.x / 9 + 0.5) / 2 + floor(beat) / 2))); } }
    if (ax < 58 && q.y > 26 && q.y < 98) { float2 v = floor((q - float2(0, 62)) / 3); float m = max(abs(v.x) * 0.62, abs(v.y)), R = frac(m / 9 - beat * 0.5), di = abs(abs(v.x) * 0.62 - abs(v.y)); c = lerp(A, B, saturate(m / 14)) * (0.16 + 0.80 * step(R, 0.40) * (0.72 + 0.28 * k)); if (di < 0.7) c = lerp(c, 1, 0.35); if (frac(q.x / 3) < 0.22 || frac(q.y / 3) < 0.22) c *= 0.62; }
    if (ax > 66 && ax < 98 && q.y > 22 && q.y < 80) { float bar = floor((ax - 66) / 5.4), hh = 8 + 48 * lerp(n1(bar * 3 + t * 4) * (0.6 + 0.4 * k), iBand(1 + bar * 5), iAudio.w); c = q.y - 22 < hh && frac((ax - 66) / 5.4) > 0.2 && frac(q.y / 4) > 0.25 ? lerp(B, A, (q.y - 22) / 58) * 0.9 : float3(0.05, 0.045, 0.085); }
    if (ax < 116 && q.y > 0 && q.y < 14) { c = float3(0.09, 0.08, 0.13); if (q.y > 12) c = A * 0.75; } if (ax < 17 && q.y > 13 && q.y < 25) c = float3(0.15, 0.13, 0.21); float bo = floor(2 * k); if (ax < 3.5 && q.y > 24 && q.y < 35 - bo) c = 0.03; if (length(q - float2(0, 38 - bo)) < 3.6) c = 0.03;
    // tents
    for (int v = 0; v < 3; v++) { float2 d = p - float2(-76 - v * 52 + (v == 2 ? 382 : 0), 56); if (abs(d.x) < 19 && d.y > 0 && d.y < 15) c = frac(d.x / 9.5) < 0.5 ? float3(0.62, 0.24, 0.32) : float3(0.62, 0.55, 0.60); if (d.y >= 15 && d.y < 29 && abs(d.x) < (29 - d.y) * 1.6) c = float3(0.50, 0.21, 0.30); if (abs(d.x) < 5 && d.y > 0 && d.y < 11) c = float3(1.0, 0.76, 0.42); }
    // crowd
    for (int l = 0; l < 4; l++)
    {
        float z = 8 + l * 4, x = p.x + l * 5, id = floor(x / z), f = x - (id + 0.5) * z, h = h1(id + l * 50), y = 58 - l * 14 + 7 * h + 3.2 * abs(sin(3.14159 * (beat * 0.5 + 0.05 * h))) * (0.4 + h1(id + 4)); float a = h > 0.58 ? 1 : 0;
        if ((abs(f) < z * 0.38 && p.y < y - z * 0.36) || length(float2(f, p.y - y)) < z * 0.26 || (a > 0 && abs(abs(f) - z * 0.34) < 0.7 + l * 0.3 && p.y < y + z * 0.95)) c = lerp(float3(0.135, 0.085, 0.20), float3(0.018, 0.014, 0.036), l / 3.0) + A * 0.035 * k * (3 - l);
        if (l == 2 && h > 0.93) { float2 d = float2(f, p.y - y); if (abs(d.x) < 0.7 && d.y > 0 && d.y < 40) c = 0.05; float wv = 1.6 * sin(d.x * 0.5 - t * 4); if (d.x > 0 && d.x < 19 && abs(d.y - 34 - wv) < 6) c = d.y - 34 - wv > 0 ? A : B; }
    }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
