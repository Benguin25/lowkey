// Crystal Cave - glowing violet crystals around a still pool
// scale: 4
// fps: 30
// tags: blocky, pixel, cozy
float2 cursor() { return float2(iMouse.x - floor(iResolution.x / 2), iResolution.y - iMouse.y) / (iResolution.y / 270); }
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 cave(float2 p, float t)
{
    float3 c = lerp(float3(0.10, 0.055, 0.19), float3(0.035, 0.022, 0.085), saturate(p.y / 240));
    c += float3(0.14, 0.13, 0.30) * saturate(1 - abs(p.x - 40 + (p.y - 270) * 0.35) / (26 + (270 - p.y) * 0.16)) * (0.45 + 0.15 * n1(t * 0.4));
    float2 p0 = p;
    for (int i = 0; i < 3; i++)
    {
        p = p0 + float2(iLean().x * (4 + 7 * i), 0);
        float s = 4 + i * 2; float2 b = floor(float2(p.x + i * 517, p.y) / s); float x = b.x * s, y = b.y * s;
        float up = 236 - i * 0 - 52 * n1(x / 60 + i * 3) - 26 * n1(x / 17 + i) + i * 16, lo = 74 - i * 9 + 30 * n1(x / 52 + i * 7) + 34 * pow(abs(p.x) / 250, 2);
        // crystals grow behind each rock layer
        for (int k = 0; k < 7; k++)
        {
            float id = k + i * 11, cx = (k - 3) * 74 + (h1(id) - 0.5) * 50, g = lo - 6;
            for (int j = -1; j <= 1; j++)
            {
                float lean = j * 0.42 + (h1(id + 3) - 0.5) * 0.25, tall = (34 + 34 * h1(id + 5)) * (j == 0 ? 1 : 0.62), w = (j == 0 ? 8 : 5.5);
                float2 q = floor((p - float2(cx, 66 - i * 7)) / 2) * 2; float yy = q.y, xx = q.x - yy * lean, taper = w * saturate((tall - yy) / 13);
                if (yy > 0 && abs(xx) < taper)
                {
                    float pulse = 0.72 + 0.28 * sin(t * 0.7 + id * 2.1); float3 a = h1(id + 8) > 0.7 ? float3(0.36, 0.62, 1.0) : float3(0.70, 0.40, 1.0);
                    c = a * (xx < -taper * 0.25 ? 1.0 : xx < taper * 0.35 ? 0.72 : 0.46) * pulse * (0.55 + 0.17 * i) + 0.14 * step(tall - 7, yy);
                }
            }
            float2 dd = (p - float2(cx, 92 - i * 7)) / float2(52, 46); c += float3(0.17, 0.085, 0.30) * pow(saturate(1 - length(dd)), 2) * (0.6 + 0.3 * sin(t * 0.7 + id * 2.1));
        }
        if (y > up || y < lo - 8) { float3 r = lerp(float3(0.17, 0.125, 0.26), float3(0.065, 0.05, 0.115), i / 2.0); c = r * (0.72 + 0.45 * h2(b + i * 5)); if (h2(b + 31 + i) > 0.982) c += float3(0.30, 0.18, 0.46) * (0.5 + 0.5 * sin(t * 0.9 + b.x * 3)); }
    }
    return c;
}
float3 shade(float2 p, float t)
{
    float3 c;
    if (p.y >= 56) c = cave(p, t);
    else { float d = 56 - p.y; c = cave(float2(p.x + floor(sin(d * 0.7 + t * 0.9) * (0.5 + d * 0.035) + 0.5), 56 + d * 1.7), t) * float3(0.62, 0.62, 0.80) + float3(0.012, 0.014, 0.04); if (d < 1.5) c += 0.09; }
    c += c * 1.6 * iMouse.z * pow(saturate(1 - length(p - cursor()) / 75), 2);
    for (int k = 0; k < 26; k++)
    {
        float2 e = float2((h1(k + 2.0) - 0.5) * 480 + sin(t * 0.21 + k * 1.9) * 22, 60 + h1(k + 21.0) * 150 + sin(t * 0.33 + k) * 12), d = abs(p - floor(e));
        float g = saturate(sin(t * (0.5 + h1(k + 4.0)) + k * 3)); if (max(d.x, d.y) < 1.1) c = lerp(c, float3(0.86, 0.78, 1.0), g);
    }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
