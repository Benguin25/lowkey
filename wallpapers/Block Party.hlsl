// Block Party - a floor of glowing blocks jumping to the music
// scale: 2
// fps: 60
// tags: blocky, neon, party
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float lv(float i) { float s = (0.18 + 0.62 * n1(iTime * 2.6 + i * 1.9)) * (0.62 + 0.50 * iPulse() * exp(-i * 0.09)) * (1 - i * 0.012); return lerp(saturate(s), iBand(i), iAudio.w); }

float3 shade(float2 p, float t)
{
    float k = iPulse(), W = 16, V = 8; float3 c = lerp(float3(0.115, 0.055, 0.185), float3(0.022, 0.018, 0.058), saturate(length((p - float2(0, 130)) / float2(300, 190)))); float2 s = floor(p / 3); if (h2(s) > 0.994) c += 0.16 + 0.12 * sin(t * 1.2 + h2(s + 2) * 70);
    for (int b = 0; b < 4; b++) { float a = (b - 1.5) * 0.42 + 0.20 * sin(t * 0.45 + b * 1.7); float2 o = p - float2((b - 1.5) * 95, 290), n = float2(sin(a), -cos(a)); float al = dot(o, n), of = abs(o.x * n.y - o.y * n.x); c += (0.55 + 0.45 * cos(t * 0.2 + b * 1.5 + float3(0, 2.1, 4.2))) * 0.17 * (0.45 + 0.75 * k) * step(0, al) * saturate(1 - of / (4 + max(al, 0) * 0.11)); }
    float hit = 0;
    for (int n = 0; n < 25; n++) if (hit < 0.5)
    {
        float d = floor(p.x / W + 0.5); if (fmod(abs(d + n), 2) > 0.5) d += p.x / W > d ? 1 : -1; float i = (n + d) / 2, j = (n - d) / 2;
        if (i >= 0 && j >= 0 && i < 13 && j < 13)
        {
            float2 o = float2(i, j) - 6; float ring = max(abs(o.x), abs(o.y)), e = lv(ring * 4.6 + 1.5 * h2(float2(i, j))); float H = floor(5 + 74 * e * e * (0.72 + 0.42 * h2(float2(i, j) + 5)) + 5 * sin(ring * 0.9 - iBeat * 3.1416) * 0.5 + 2.5), dx = p.x - d * W, y0 = 22 + n * V, dy = p.y - y0 - H, edge = V * (1 - abs(dx) / W);
            float3 h = 0.56 + 0.44 * cos(ring * 0.62 - t * 0.35 + float3(0.4, 2.2, 4.3)); float glow = 0.30 + 0.80 * e;
            if (abs(dy) <= edge) { hit = 1; c = h * glow * (0.95 + 0.10 * h2(floor(float2(dx + dy * 2, dx - dy * 2) / 8) + float2(i, j))); if (edge - abs(dy) < 1.1) c = lerp(h, 1, 0.45) * (0.45 + 0.75 * e); }
            else if (dy < -edge && dy > -H - edge - 10) { hit = 1; float down = (-dy - edge) / 74; c = h * (dx < 0 ? 0.50 : 0.30) * (0.42 + 0.80 * e) * saturate(1.1 - down * 0.95); if (frac((-dy - edge) / 12) < 0.10) c *= 0.72; if (W - abs(dx) < 1.0) c *= 0.75; }
        }
    }
    for (int m = 0; m < 16; m++) { float u = frac(t * (0.05 + 0.05 * h1(m + 3.0)) + h1(m + 11.0)); float2 e = abs(p - floor(float2((h1(m + 1.0) - 0.5) * 430 + 10 * sin(t + m), 60 + u * 215))); float z = 1 + 1.6 * h1(m + 6.0); if (max(e.x, e.y) < z) c = lerp(c, 0.56 + 0.44 * cos(m * 1.3 + float3(0, 2.1, 4.2)), 0.75 * sin(u * 3.14)); }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
