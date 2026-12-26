// Sky Islands - floating blocky islands at sunrise
// scale: 4
// fps: 30
// tags: blocky, pixel, sunset
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 shade(float2 p, float t)
{
    float3 c = lerp(float3(1.0, 0.74, 0.55), float3(0.36, 0.52, 0.80), saturate(floor(p.y / 9) * 9 / 235)); c = lerp(c, float3(0.93, 0.55, 0.60), 0.45 * saturate(1 - abs(p.y - 85) / 75));
    float2 sun = p - float2(-92, 92); float m = max(abs(sun.x), abs(sun.y)); c += float3(0.42, 0.26, 0.10) * pow(saturate(1 - length(sun) / 150), 2); if (m < 17) c = float3(1.0, 0.95, 0.78);
    for (int l = 0; l < 3; l++)
    {
        float s = 6 + l * 3; float2 b = floor(float2(p.x + t * (2 + l * 2.2) + l * 400, p.y) / float2(s * 1.6, s));
        float d = n2(float2(b.x * 0.16, b.y * 0.42 + l * 9)); float band = 1 - abs(p.y - (62 - l * 22)) / (44 - l * 5);
        if (d * 0.75 + 0.25 * h2(b) < band * 0.62) c = lerp(c, lerp(float3(1.0, 0.80, 0.74), float3(1.0, 0.95, 0.92), l / 2.0), 0.50 + 0.14 * l);
    }
    float2 p0 = p;
    for (int i = 0; i < 6; i++)
    {
        p = p0 + float2(iLean().x * (3 + 4.5 * i), 0);
        float near = i / 5.0, s = 3 + floor(near * 3), w = 24 + 44 * near + 14 * h1(i + 3.0);
        float X = -200 + 82 * i + (i == 2 ? 24 : i == 3 ? 122 : i == 4 ? -262 : i == 5 ? -120 : 0), Y = (i == 0 ? 176 : i == 1 ? 196 : i == 2 ? 178 : i == 3 ? 172 : i == 4 ? 128 : 116) + floor(sin(t * 0.32 + i * 1.7) * 3.4);
        float2 b = floor((p - float2(X, Y)) / s); float half = floor(w / s), a = abs(b.x) / half; float3 haze = float3(0.80, 0.66, 0.70);
        float bump = floor(2.6 * n1(b.x * 0.3 + i * 7)), under = -(1 - a * a) * (w * 0.62 / s) * (0.65 + 0.6 * h1(b.x + i * 13)) - 1; float3 k = c; float on = 0;
        if (a < 1 && b.y <= bump && b.y >= under) { on = 1; k = (b.y > bump - 1.5 ? float3(0.20, 0.58, 0.56) : b.y > bump - 4 ? float3(0.86, 0.60, 0.44) : float3(0.44, 0.34, 0.54)) * (0.80 + 0.34 * h2(b + i)); }
        for (int q = 0; q < 2; q++)
        {
            float tx = floor((q == 0 ? -0.45 : 0.40) * half + 2 * h1(i + q * 5.0)), g = floor(2.6 * n1(tx * 0.3 + i * 7)), dx = abs(b.x - tx), dy = b.y - g;
            if (dx < 0.5 && dy > 0 && dy < 4) { on = 1; k = float3(0.36, 0.23, 0.16); }
            if (dx < (dy > 5.5 ? 1.5 : 2.5) && dy >= 3.5 && dy < 7.5) { on = 1; k = (h1(i * 3.0 + q) > 0.5 ? float3(0.98, 0.70, 0.36) : float3(0.88, 0.42, 0.44)) * (0.80 + 0.32 * h2(b * 1.7 + i)); }
        }
        if (on > 0) c = lerp(haze, k, 0.52 + 0.48 * near);
        // waterfall off the edge of the big ones
        float fx = p.x - X - w * 0.72; if (i > 1 && abs(fx) < 3 + near && p.y < Y + 2 && p.y > Y - 92) { float f = h2(floor(float2(p.x / 2, (p.y + t * 40) / 5))); c = lerp(c, float3(0.72, 0.90, 1.0) * (0.82 + 0.25 * f), saturate((p.y - Y + 92) / 70) * 0.9); }
    }
    for (int v = 0; v < 5; v++)
    {
        float2 d = p - floor(float2(fmod(t * 9 + v * 13 + 700, 620) - 310, 212 + v * 5 - 9 * abs(v - 2.0) + sin(t * 0.5 + v) * 2)); float flap = sin(t * 5 + v) > 0 ? 1 : -1;
        if (abs(d.x) < 4 && abs(d.y - flap * floor(abs(d.x) / 2)) < 0.6) c = float3(0.25, 0.22, 0.34);
    }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
