// Liquid Bass - a blob of liquid metal that the bass pulls apart
// scale: 2
// fps: 60
// tags: neon, minimal
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float lv(float i) { float s = (0.18 + 0.62 * n1(iTime * 2.6 + i * 1.9)) * (0.62 + 0.50 * iPulse() * exp(-i * 0.09)) * (1 - i * 0.012); return lerp(saturate(s), iBand(i), iAudio.w); }

float3 shade(float2 p, float t)
{
    float k = iPulse(); float2 q = p - float2(0, 135); float f = 0; float2 g = 0; float3 tint = 0; float ph = iBeat * 0.3927 + t * 0.16;
    for (int i = 0; i < 11; i++)
    {
        float v = lv(i * 2.7), a = i * 2.39996 + ph * (i % 2 ? 0.8 : -0.65), R = i == 0 ? 0 : 22 + 7 * sin(t * 0.5 + i) + (46 + 3.2 * i) * v; float2 d = q - R * float2(cos(a) * 1.28, sin(a)); float s = i == 0 ? 30 + 13 * k + 8 * lv(0) : 15 - i * 0.55 + 7 * v; float w = s * s / (dot(d, d) + 14); f += w; g += d * w * w / (s * s) * 2; tint += w * (0.56 + 0.44 * cos(i * 0.62 + t * 0.14 + float3(0.3, 2.3, 4.4)));
    }
    tint /= max(f, 0.001); float edge = smoothstep(0.96, 1.05, f); float2 n = g / max(length(g), 0.0001); float h = saturate((f - 1) / 1.5), up = sqrt(saturate(1 - pow(1 - h, 2))); float3 N = normalize(float3(n * (1 - up * 0.94), up + 0.10));
    float r = length(q); float3 c = lerp(float3(0.062, 0.040, 0.110), float3(0.014, 0.012, 0.030), saturate(r / 235)); c += tint * 0.42 * pow(saturate(f), 2.6) * (0.50 + 0.65 * k); float w0 = frac(iBeat / 2), wr = 40 + w0 * 230; c += tint * 0.16 * (1 - w0) * (1 - w0) * smoothstep(3.0, 0.0, abs(r - wr));
    float sky = N.y * 0.5 + 0.5, band = sin(N.y * 7 + N.x * 3.4 + t * 0.5) * 0.5 + 0.5; float3 body = tint * (0.16 + 0.62 * sky * sky) + tint * tint * 0.55 * band * band; body += pow(saturate(dot(N, normalize(float3(-0.45, 0.68, 0.58)))), 26) * 1.05 + pow(saturate(dot(N, normalize(float3(0.72, -0.35, 0.55)))), 16) * tint * 0.75; body += lerp(tint, 1, 0.3) * pow(1 - saturate(N.z), 3) * 0.55;
    return lerp(c, body, edge);
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
