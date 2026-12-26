// Bass Tunnel - flying down a neon corridor on every beat
// scale: 2
// fps: 60
// tags: neon
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float lv(float i) { float s = (0.18 + 0.62 * n1(iTime * 2.6 + i * 1.9)) * (0.62 + 0.50 * iPulse() * exp(-i * 0.09)) * (1 - i * 0.012); return lerp(saturate(s), iBand(i), iAudio.w); }

float3 shade(float2 p, float t)
{
    float k = iPulse(), ro = 0.32 * sin(t * 0.09) + 0.10 * sin(iBeat * 0.3927); float2 d = p - float2(22 * sin(t * 0.21), 135 + 13 * sin(t * 0.17)); d = float2(d.x * cos(ro) - d.y * sin(ro), d.x * sin(ro) + d.y * cos(ro)); d.x /= 1.45;
    float2 a = abs(d); float m = max(max(a.x, a.y), 0.6), side = a.x > a.y ? (d.x > 0 ? 0 : 2) : (d.y > 0 ? 1 : 3), u = (a.x > a.y ? d.y : d.x) / m, z = 92 / m, Z = z + iBeat * 1.0 + t * 0.35, far = saturate(1.25 - z / 13);
    float cell = floor((u + 1) * 4), row = floor(Z * 2), fu = frac((u + 1) * 4), fz = frac(Z * 2); float b = abs(cell - 3.5) - 0.5, v = lv(b * 8 + side * 1.2); float3 A = 0.56 + 0.44 * cos(t * 0.15 + side * 0.55 + row * 0.10 + float3(0.2, 2.0, 4.2)), c = float3(0.024, 0.020, 0.046);
    float on = step(1 - (0.10 + 0.72 * v), h2(float2(cell + side * 9, row))), px = 1 / (m * 0.30), gx = smoothstep(0.04, 0.04 + 0.03 * px * 0.4 + 0.02, fu) * smoothstep(0.04, 0.06 + 0.012 * px, 1 - fu), gz = smoothstep(0.07, 0.12, fz) * smoothstep(0.07, 0.12, 1 - fz);
    c = lerp(c, A * lerp(0.085, 0.22 + 0.82 * v, on), gx * gz * far); c += A * 0.34 * (1 - gx * gz) * far * (0.22 + 0.55 * k);
    // light rings race toward you, one per beat
    float rz = frac(z * 0.125 + iBeat * 0.5); float ring = smoothstep(0.90, 0.985, rz) * smoothstep(1.0, 0.99, rz); c += (0.6 + 0.4 * cos(floor(z * 0.125 + iBeat * 0.5) * 2.1 + float3(0, 2.1, 4.2))) * ring * far * 0.95; float cr = abs(a.x - a.y) / m; c += A * exp(-cr * 26) * far * (0.22 + 0.55 * k);
    c += lerp(A, 1, 0.35) * exp(-m / (6 + 9 * k)) * (0.65 + 0.75 * k); c *= 0.60 + 0.42 * saturate(m / 60) + 0.18 * k; return c * (1.12 - 0.35 * length((p - float2(0, 135)) / float2(280, 180)));
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
