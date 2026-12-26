// Neural Net - a network thinking out loud
// scale: 2
// fps: 30
// tags: tech
float2 cursor() { return float2(iMouse.x - floor(iResolution.x / 2), iResolution.y - iMouse.y) / (iResolution.y / 270); }
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float cnt(float l) { return l < 0.5 ? 5 : l < 1.5 ? 8 : l < 2.5 ? 8 : l < 3.5 ? 6 : 3; }
float2 node(float l, float i, float t) { float n = cnt(l); return float2(-172 + l * 86 + 5 * sin(t * 0.31 + i * 2.1 + l), 135 + (i - (n - 1) / 2) * (l > 3.5 ? 42 : 27) + 4 * sin(t * 0.43 + i * 1.3 + l * 2)); }
float fire(float l, float i, float t) { float T = t * 0.55 - l * 0.22, n = floor(T), f = frac(T); float a = step(0.48, h1(n * 13.1 + l * 5.3 + i * 1.7)); return a * (f < 0.10 ? f * 10 : exp(-(f - 0.10) * 4.2)); }
float3 shade(float2 p, float t)
{
    float3 c = lerp(float3(0.040, 0.046, 0.090), float3(0.012, 0.014, 0.032), saturate(length(p - float2(0, 135)) / 250)); float2 gr = frac(p / 18) - 0.5; c += 0.028 * smoothstep(0.07, 0.03, length(gr)); float3 A = float3(0.26, 0.86, 0.86), B = float3(0.72, 0.42, 1.0), O = float3(1.0, 0.68, 0.34);
    float L = clamp(floor((p.x + 172) / 86), 0, 3);
    for (int o = 0; o < 2; o++)
    {
        float l = L + (o == 0 ? 0 : (p.x + 172 - L * 86 < 43 ? -1 : 1)); if (l >= 0 && l < 4 && (o == 0 || abs(p.x + 172 - (L + (l > L ? 1 : 0)) * 86) < 7))
        for (int i = 0; i < 8; i++) if (i < cnt(l)) { float2 a = node(l, i, t); float fa = fire(l, i, t); for (int j = 0; j < 8; j++) if (j < cnt(l + 1)) {
            float w = h1(l * 91 + i * 11.3 + j * 3.7); float2 b = node(l + 1, j, t), d = b - a, q = p - a; float s = dot(q, d) / dot(d, d); if (s > 0 && s < 1 && w > 0.22) { float r = length(q - d * s); float3 k = lerp(A, B, (l + s) / 4); float ln = smoothstep(1.0, 0.2, r); c += k * ln * (0.045 + 0.13 * w * w); float T = frac(t * 0.55 - l * 0.22), u = (T - 0.04) / 0.30; float on = step(0.48, h1(floor(t * 0.55 - l * 0.22) * 13.1 + l * 5.3 + i * 1.7)); float z = (s - u) * length(d); c += k * on * step(u, 1.05) * w * (0.75 * exp(-r * r * 0.9) * (z < 0 ? exp(z / 15) : exp(-z * z))); } } }
    }
    for (int l2 = 0; l2 < 5; l2++) for (int n = 0; n < 8; n++) if (n < cnt(l2)) { float2 d = p - node(l2, n, t); float r = length(d); if (r < 36) { float f = max(fire(l2, n, t), iMouse.z * saturate(1.25 - length(node(l2, n, t) - cursor()) / 48)), R = 6.2 + 1.5 * f; float3 k = l2 == 4 ? O : lerp(A, B, l2 / 4.0); c += k * (0.09 + 0.48 * f) * exp(-max(r - R, 0) / 6.5); float in1 = smoothstep(R + 0.5, R - 0.5, r); c = lerp(c, lerp(float3(0.045, 0.052, 0.10), lerp(k, 1, 0.35), 0.10 + 0.88 * f), in1); c = lerp(c, k * (0.75 + 0.35 * f), smoothstep(1.2, 0.3, abs(r - R))); } }
    for (int m = 0; m < 3; m++) { float2 e = p - node(4, m, t) - float2(20, 0); float bw = 26 * (0.22 + 0.78 * n1(t * 0.55 + m * 9)); if (abs(e.y) < 2 && e.x > 0 && e.x < 26) c = e.x < bw ? O * 0.95 : float3(0.075, 0.08, 0.125); }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
