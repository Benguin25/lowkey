// Small Boat - one very small rower, one very large sea
// scale: 1.5
// fps: 15
// tags: painted, water, sunset
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float cap(float2 p, float2 a, float2 b, float r) { float2 d = b - a, q = p - a; return length(q - d * saturate(dot(q, d) / dot(d, d))) - r; }
float ell(float2 p, float2 c, float2 r) { return (length((p - c) / r) - 1) * min(r.x, r.y); }
void ov(inout float3 c, float3 k, float d) { c = lerp(c, k, saturate(0.5 - d / 0.45)); }

float sw(int i, float x, float t) { return 176 - i * 33 + (7 + 3.6 * i) * sin(x / (44 + i * 13) + t * (0.20 + 0.045 * i) + i * 2.1) + (2 + i) * sin(x / (19 + i * 5) - t * 0.17 + i); }
float2 flo(float2 c, float t)
{
    for (int i = 4; i >= 0; i--) if (c.y < sw(i, c.x, t)) return float2(8, sw(i, c.x + 4, t) - sw(i, c.x - 4, t) + 2.5 * sin(c.x / 21 + c.y / 9));
    float2 s = c - float2(112, 206); if (length(s) < 44) return float2(-s.y, s.x) + 0.01; return float2(1, 0.8 * sin(c.x / 47 + c.y / 31 + t * 0.05));
}
float3 col(float2 c, float t)
{
    for (int i = 4; i >= 0; i--)
    {
        float d = sw(i, c.x, t) - c.y;
        if (d > 0) { float n = n2(float2(c.x / 24 + t * 0.12, c.y / 9 + i * 5)); d += 13 * (n - 0.5); float3 k = lerp(float3(0.10, 0.60, 0.66), float3(0.02, 0.17, 0.40), saturate(d / 26)); k = lerp(k, float3(0.025, 0.07, 0.22), saturate((d - 22) / 34)); if (d < 3.4) k = float3(0.97, 0.95, 0.86); else if (d < 8.5) k = float3(0.47, 0.85, 0.79); else if (n > 0.80) k = float3(0.25, 0.71, 0.76); return lerp(k, float3(0.93, 0.56, 0.54), 0.11 * (4 - i)); }
    }
    float s = saturate((c.y - 165) / 100 + 0.34 * (n2(float2(c.x / 60 - t * 0.02, c.y / 15)) - 0.5)); float3 k = lerp(float3(1.0, 0.72, 0.45), float3(0.94, 0.42, 0.47), saturate(s * 2)); k = lerp(k, float3(0.42, 0.27, 0.56), saturate(s * 2 - 1));
    float r = length(c - float2(112, 206)); if (r < 24) k = float3(1.0, 0.93, 0.70); else if (r < 38) k = lerp(k, float3(1.0, 0.80, 0.50), 0.75); return k;
}
float det(float2 c, float t) { float d = 99; for (int i = 0; i < 5; i++) { float e = sw(i, c.x, t) - c.y; if (e > -2 && e < d) d = e; } return d < 12 ? 0.62 : length(c - float2(112, 206)) < 31 ? 0.97 : 0.10; }
float3 top(float3 c, float2 p, float t, float li)
{
    float x = -62 + 10 * sin(t * 0.07), y = sw(3, x, t) + 2.5; float2 dir = normalize(float2(16, sw(3, x + 8, t) - sw(3, x - 8, t))), q = p - float2(x, y); q = float2(dot(q, dir), dot(q, float2(-dir.y, dir.x))) / 1.3; if (length(q) > 42) return c;
    float r = t * 1.5, lean = 2.6 * sin(r); float2 sh = float2(-1 + lean, 15.5), hd = float2(7 + 5 * sin(r + 0.6), 10), bl = float2(-13 - 9 * cos(r), -2 + 4.5 * saturate(sin(r)));
    ov(c, float3(0.93, 0.95, 0.86) * li, max(cap(q, float2(-24, -1.5), float2(23, -1.5), 1.5), -q.y - 2.2)); 
    ov(c, float3(0.20, 0.23, 0.36) * li, cap(q, float2(-2, 5), float2(7, 7), 2.4)); ov(c, float3(0.98, 0.76, 0.17) * li, cap(q, float2(-3, 6), sh, 3.7)); ov(c, float3(0.85, 0.57, 0.10) * li, cap(q, float2(-4.4, 6), sh - float2(2.4, 1), 1.5));
    ov(c, float3(0.96, 0.74, 0.58) * li, ell(q, sh + float2(1.4, 6), float2(2.7, 3))); ov(c, float3(0.98, 0.76, 0.17) * li, max(ell(q, sh + float2(0.6, 6.8), float2(3.7, 3.7)), q.x - sh.x - 1.6)); ov(c, float3(0.98, 0.76, 0.17) * li, cap(q, sh + float2(-2, 8.6), sh + float2(5, 7.8), 0.7));
    float hull = max(max(q.y - 5.5 - 0.0075 * q.x * q.x, -q.y - 1 + 0.5 * sin(p.x / 3 + t * 2)), abs(q.x) - 15 - 0.95 * q.y); ov(c, float3(0.80, 0.17, 0.16) * li, hull); ov(c, float3(0.99, 0.93, 0.80) * li, max(hull, 3.9 + 0.0075 * q.x * q.x - q.y)); ov(c, float3(0.50, 0.08, 0.13) * li, max(hull, q.y - 0.9));
    ov(c, float3(0.90, 0.66, 0.13) * li, cap(q, sh + float2(0.4, -1), hd, 1.5)); ov(c, float3(0.42, 0.25, 0.14) * li, cap(q, hd, bl, 0.75)); ov(c, float3(0.62, 0.38, 0.20) * li, cap(q, bl, bl + normalize(bl - hd) * 6, 1.5)); return c;
}
struct Dab { float2 c, d; float u, v, L, W, id, on; };
void dabs(inout Dab b, float2 p, float s, float seed, float fine, float t)
{
    float2 g = floor(p / s); float best = -1;
    for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++)
    {
        float2 k = g + float2(i, j); float h = h2(k + seed), h3 = h2(k * 1.31 + seed + 9);
        float2 c = (k + 0.5 + 0.66 * (float2(h3, h2(k + seed + 23)) - 0.5)) * s;
        if (h > best && (fine < 0.5 ? h > (fine > 0.2 ? 0.34 : -1) : h < det(c, t)))
        {
            float2 d = normalize(flo(c, t)); float a = 0.95 * (h3 - 0.5); d = float2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
            float2 q = p - c; float u = dot(q, d), v = dot(q, float2(-d.y, d.x)), L = s * (0.92 + 0.22 * h3), W = s * (0.34 + 0.20 * h);
            float w = W * (1 - 0.30 * pow(abs(u) / L, 3)) + 0.07 * s * (n1(u * 5 / s + h * 90) - 0.5);
            if (abs(v) < w && abs(u) + 0.36 * s * n1(v * 9 / s + h * 70) < L) { best = h; b.c = c; b.d = d; b.u = u; b.v = v; b.L = L; b.W = w; b.id = h; b.on = 1; }
        }
    }
}
float bump(Dab b, float u, float v)
{
    float e = saturate(1 - (b.W - abs(v)) / 1.25), f = saturate(1 - (b.L * 0.92 - u) / 2.6);
    return 1.25 * e * e + 0.9 * f * f + 0.95 * n1(v * 2.1 + b.id * 60 + 0.25 * n1(u * 0.3)) + 0.45 * n1(v * 5.3 + b.id * 31) + 0.35 * n1(u * 0.45 + b.id * 80);
}
float4 paint(float2 p, float t)
{
    Dab b = (Dab)0; b.c = p; b.d = float2(1, 0); b.L = 20; b.W = 9;
    dabs(b, p, 21, 1, 0, t); dabs(b, p, 13, 40, 0.3, t); dabs(b, p, 6, 80, 1, t);
    float gu = bump(b, b.u + 0.4, b.v) - bump(b, b.u - 0.4, b.v), gv = bump(b, b.u, b.v + 0.4) - bump(b, b.u, b.v - 0.4);
    float2 g = b.d * gu + float2(-b.d.y, b.d.x) * gv; float l = clamp(dot(g, float2(0.55, -0.83)), -1, 1);
    float3 c = col(b.c, t); c *= 0.90 + 0.20 * frac(b.id * 17.3); c = lerp(c, col(b.c + b.d * 7 + float2(0, 5), t), 0.42 * n1(b.v * 1.5 + b.id * 44));
    c = c * (1 + 0.42 * l) + 0.13 * pow(saturate(l), 2); return float4(c, l);
}
float3 shade(float2 p, float t) { float4 a = paint(p, t); return top(a.rgb, p, t, 1 + 0.30 * a.w); }

float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
