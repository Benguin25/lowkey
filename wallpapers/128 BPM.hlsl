// 128 BPM - a clean pulsing equaliser ring
// scale: 1.5
// fps: 60
// tags: minimal
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 shade(float2 p, float t)
{
    float2 d = p - float2(0, 135); float r = length(d), q0 = abs(d.x) / max(r, 0.001), cs = d.y / max(r, 0.001), as0 = min(q0, abs(cs)), z0 = as0 / max(max(q0, abs(cs)), 0.001), at = z0 * (0.9724 - 0.1919 * z0 * z0) , a = (q0 < abs(cs) ? at : 1.5708 - at); a = (cs < 0 ? 3.14159 - a : a) / 6.28318; float beat = iBeat, k = iPulse();
    float3 c = lerp(float3(0.050, 0.045, 0.085), float3(0.015, 0.016, 0.030), saturate(r / 230));
    float N = 96, i = floor(abs(a) * N * 2) , f = frac(abs(a) * N * 2); float low = exp(-i * 0.05);
    float v = low * (0.35 + 0.65 * k) * 0.8 + (1 - low) * (0.25 + 0.75 * n1(t * 5 + i * 3.1)) * 0.55 + 0.22 * n1(i * 0.31 - t * 2.4);
    v = lerp(v, 0.10 + 1.02 * iBand(i / 6) , iAudio.w);
    float R = 58 + 4.0 * k, L = 4 + 42 * v * v; float3 col = lerp(float3(0.16, 0.92, 0.80), float3(0.98, 0.25, 0.62), saturate(i / N * 1.05 + 0.10 * sin(t * 0.3))); col = lerp(col, float3(0.45, 0.42, 1.0), 0.45 * (0.5 + 0.5 * sin(t * 0.17)));
    float gap = smoothstep(0.10, 0.22, f) * smoothstep(0.90, 0.78, f), bar = smoothstep(R, R + 0.8, r) * smoothstep(R + L + 0.8, R + L, r) * gap; c += col * bar;
    float in2 = smoothstep(R - 3, R - 3.8, r) * smoothstep(R - 3 - L * 0.35, R - 2.2 - L * 0.35, r) * gap; c += col * in2 * 0.35;
    c += col * 0.20 * exp(-abs(r - R) / 20) * (0.6 + 0.6 * k); c += col * 0.35 * smoothstep(1.1, 0.0, abs(r - R + 1.5));
    float w = frac(beat / 4), W = R + 8 + w * 190; c += col * 0.13 * (1 - w) * (1 - w) * smoothstep(2.0, 0.0, abs(r - W));
    for (int j = 0; j < 30; j++) { float A = h1(j + 1.0) * 6.283 + t * 0.03, q = frac(h1(j + 7.0) + t * 0.025); float2 e = float2(sin(A), cos(A)) * (70 + q * 200); c += col * 0.55 * saturate(1.4 - length(d - e)) * sin(q * 3.14159); }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
