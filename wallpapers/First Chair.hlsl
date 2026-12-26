// First Chair - an early morning on the ski hill
// scale: 3
// fps: 30
// tags: snow, sports
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float hill(float x) { return 66 + x * 0.27 + 7 * sin(x / 62) + 3 * sin(x / 23 + 1); }
float3 shade(float2 p, float t)
{
    float3 c = lerp(float3(1.0, 0.78, 0.66), float3(0.33, 0.55, 0.84), saturate(floor(p.y / 7) * 7 / 230 - 0.18)); float2 su = p - float2(-138, 158); c += float3(0.40, 0.24, 0.10) * pow(saturate(1 - length(su) / 130), 2); if (length(su) < 13) c = float3(1.0, 0.97, 0.86);
    float2 cb = floor(float2(p.x + t * 2.2, p.y) / float2(9, 4)); float cl = n2(cb * float2(0.11, 0.35) + 4); if (p.y > 168 && cl > 0.62) c = lerp(c, float3(1.0, 0.93, 0.90), 0.62 * saturate((cl - 0.62) * 7));
    float2 p0 = p;
    for (int i = 0; i < 3; i++)
    {
        p = p0 + float2(iLean().x * (2 + 3.5 * i), 0);
        float s = 3; float2 b = floor(float2(p.x + t * 0 + i * 173, p.y) / s); float x = b.x * s, P = 176 - i * 34, u = frac(x / P + 0.21 * i + 0.12), r = 1 - abs(u * 2 - 1), h = 92 - i * 14 + pow(r, 1.25) * (118 - i * 30) + 11 * n1(x / 14 + i) + 5 * h1(b.x + i);
        if (b.y * s < h) { float rk = n2(float2(x / 15 + b.y * 0.33, b.y / 5 + i * 9)); float lit = u < 0.5 - 0.09 * (n1(b.y * 0.23 + i) - 0.5) ? 1 : 0; float3 sn = lerp(float3(0.56, 0.64, 0.86), float3(1.0, 0.90, 0.86), lit); c = rk > 0.62 && b.y * s < h - 12 ? lerp(float3(0.35, 0.37, 0.53), float3(0.50, 0.44, 0.52), lit) : sn; c = lerp(float3(0.82, 0.74, 0.82), c, 0.45 + 0.24 * i) * (0.95 + 0.08 * h2(b)); }
    }
    p = p0;
    for (int k = 0; k < 18; k++) { float id = k + 1, x = -240 + k * 28 + 14 * h1(id), z = 0.62 + 0.42 * h1(id + 3); float2 q = floor((p - float2(x, hill(x) + 3)) / 2) * 2 / z; float f = frac(q.y / 14); if (q.y > 0 && q.y < 48 && abs(q.x) < (1 - f) * (13 - 3 * floor(q.y / 14)) + 1) c = f < 0.24 ? float3(0.90, 0.92, 0.98) : q.x < 0 ? float3(0.16, 0.33, 0.35) : float3(0.10, 0.22, 0.29); }
    float gy = hill(p.x);
    if (p.y < gy)
    {
        float d = gy - p.y; c = lerp(float3(1.0, 0.95, 0.93), float3(0.70, 0.79, 0.95), saturate(d / 118)); if (frac((d + 0.5 * sin(p.x / 40)) / 5) < 0.17) c *= 0.965; c += 0.02 * (h2(floor(p / 2)) - 0.5);
        for (int m = 0; m < 3; m++) { float ln = 24 + m * 31, w = 9 + 2.5 * m; float cx = (p.x - 250) / 1; float off = d - ln - w * sin(p.x / (21 + 4 * m) + m * 2); float head = 260 - fmod(t * (26 + 6 * m) + m * 190, 560); if (abs(off) < 0.9 && p.x > head) c = lerp(c, float3(0.56, 0.67, 0.89), saturate(1 - (p.x - head) / 260)); }
        if (h2(floor(p) + floor(t * 1.4)) > 0.9994) c = 1.2;
    }
    // skiers
    for (int m = 0; m < 3; m++)
    {
        float w = 9 + 2.5 * m, ln = 24 + m * 31, X = 260 - fmod(t * (26 + 6 * m) + m * 190, 560), ph = X / (21 + 4 * m) + m * 2, tilt = 0.42 * cos(ph), z = 0.9 + 0.32 * m; float2 q = (p - float2(floor(X), floor(hill(X) - ln - w * sin(ph)))) / z; float3 jk = m == 0 ? float3(0.96, 0.36, 0.28) : m == 1 ? float3(0.98, 0.76, 0.20) : float3(0.22, 0.62, 0.72); q.x += q.y * tilt;
        if (abs(q.y + q.x * 0.16) < 0.8 && abs(q.x) < 8) c = float3(0.16, 0.16, 0.25); if (abs(q.x) < 2 && q.y > 0.6 && q.y < 6) c = float3(0.17, 0.19, 0.31); if (abs(q.x + 0.8) < 2.9 && q.y >= 6 && q.y < 12) c = jk; if (length(q - float2(-1.6, 14)) < 2.5) c = float3(0.20, 0.20, 0.29); if (abs(q.y - 8 - q.x * 0.5) < 0.7 && q.x > 0 && q.x < 7) c = jk * 0.75;
        float2 sp = q - float2(5, 1); if (sp.x > 0 && sp.x < 17 && sp.y > 0 && sp.y < 9 * sin(saturate(sp.x / 17) * 3.14) && h2(floor(q * 1.2) + floor(t * 13)) > 0.55) c = 1;
    }
    // chairlift
    float cab = 150 + p.x * 0.27 + 5 * cos(p.x / 38.2); if (abs(p.y - cab) < 0.6) c = float3(0.19, 0.20, 0.30);
    for (int v = 0; v < 3; v++) { float x = -120 + v * 120; float2 q = p - float2(x, 0); if (abs(q.x) < 2.6 && p.y < 150 + x * 0.27 + 3 && p.y > hill(x) - 3) c = q.x < 0 ? float3(0.47, 0.50, 0.62) : float3(0.32, 0.35, 0.47); if (abs(q.x) < 12 && abs(p.y - 147 - x * 0.27) < 1.7) c = float3(0.32, 0.35, 0.47); }
    float cc = floor((p.x - t * 9) / 60), chx = (cc + 0.5) * 60 + t * 9, chy = 150 + chx * 0.27 + 5 * cos(chx / 38.2); float2 q = p - floor(float2(chx, chy)); if (abs(q.x) < 0.7 && q.y < 0 && q.y > -17) c = float3(0.19, 0.20, 0.30); if (abs(q.x) < 9 && (abs(q.y + 26) < 1.3 || (abs(q.y + 21) < 0.7))) c = float3(0.19, 0.20, 0.30); if ((abs(q.x) > 7.8 && abs(q.x) < 9 && q.y < -17 && q.y > -26) || (abs(q.y + 17) < 0.8 && abs(q.x) < 9)) c = float3(0.19, 0.20, 0.30);
    if (h1(cc) > 0.35) for (int r = -1; r <= 1; r += 2) if (h1(cc * 2.0 + r) > 0.3) { float2 e = q - float2(r * 4, -25); float3 j = 0.55 + 0.42 * cos(h1(cc * 3 + r) * 6.28 + float3(0, 2.1, 4.2)); if (abs(e.x) < 2.3 && e.y > 0 && e.y < 7) c = j; if (length(e - float2(0, 9)) < 2.2) c = float3(0.21, 0.21, 0.30); if (abs(e.x) < 1.6 && e.y < 0 && e.y > -6) c = float3(0.17, 0.19, 0.31); if (abs(e.y + 7) < 0.8 && abs(e.x - 1) < 4.6) c = j * 0.7; }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
