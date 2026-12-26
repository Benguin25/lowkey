// Slow Is Fine - a snail with the right idea
// scale: 1.5
// fps: 15
// tags: painted, quotes, animals
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float cap(float2 p, float2 a, float2 b, float r) { float2 d = b - a, q = p - a; return length(q - d * saturate(dot(q, d) / dot(d, d))) - r; }
float ell(float2 p, float2 c, float2 r) { return (length((p - c) / r) - 1) * min(r.x, r.y); }
void ov(inout float3 c, float3 k, float d) { c = lerp(c, k, saturate(0.5 - d / 0.45)); }
float msg(float2 p)
{
    float d = 99;
    if (p.y > 170.0 && p.y < 215.0)
    {
        if (p.x > -171.0 && p.x < -138.5) { d = min(d, cap(p, float2(-145.2, 201.8), float2(-149.2, 207.4), 3.3)); d = min(d, cap(p, float2(-149.2, 207.4), float2(-158.4, 208.1), 3.3)); d = min(d, cap(p, float2(-158.4, 208.1), float2(-163.3, 202.5), 3.3)); d = min(d, cap(p, float2(-163.3, 202.5), float2(-162.0, 196.2), 3.3)); d = min(d, cap(p, float2(-162.0, 196.2), float2(-147.8, 188.9), 3.3)); d = min(d, cap(p, float2(-147.8, 188.9), float2(-145.2, 182.7), 3.3)); d = min(d, cap(p, float2(-145.2, 182.7), float2(-149.8, 176.1), 3.3)); d = min(d, cap(p, float2(-149.8, 176.1), float2(-159.1, 175.4), 3.3)); d = min(d, cap(p, float2(-159.1, 175.4), float2(-164.7, 181.3), 3.3)); }
        if (p.x > -140.3 && p.x < -110.5) { d = min(d, cap(p, float2(-132.3, 208.1), float2(-133.0, 175.1), 3.3)); d = min(d, cap(p, float2(-133.0, 175.1), float2(-116.5, 175.7), 3.3)); }
        if (p.x > -112.3 && p.x < -75.8) { d = min(d, cap(p, float2(-94.4, 208.8), float2(-103.0, 204.1), 3.3)); d = min(d, cap(p, float2(-103.0, 204.1), float2(-106.3, 192.3), 3.3)); d = min(d, cap(p, float2(-106.3, 192.3), float2(-103.0, 180.0), 3.3)); d = min(d, cap(p, float2(-103.0, 180.0), float2(-94.1, 175.8), 3.3)); d = min(d, cap(p, float2(-94.1, 175.8), float2(-85.1, 180.0), 3.3)); d = min(d, cap(p, float2(-85.1, 180.0), float2(-81.8, 192.3), 3.3)); d = min(d, cap(p, float2(-81.8, 192.3), float2(-85.1, 204.5), 3.3)); d = min(d, cap(p, float2(-85.1, 204.5), float2(-94.4, 208.8), 3.3)); }
        if (p.x > -77.6 && p.x < -34.6) { d = min(d, cap(p, float2(-71.6, 208.2), float2(-64.0, 175.2), 3.3)); d = min(d, cap(p, float2(-64.0, 175.2), float2(-56.1, 199.6), 3.3)); d = min(d, cap(p, float2(-56.1, 199.6), float2(-48.5, 175.2), 3.3)); d = min(d, cap(p, float2(-48.5, 175.2), float2(-40.6, 208.2), 3.3)); }
        if (p.x > -22.5 && p.x < -7.2) { d = min(d, cap(p, float2(-14.9, 208.0), float2(-14.9, 175.0), 3.3)); }
        if (p.x > -9.0 && p.x < 23.5) { d = min(d, cap(p, float2(16.8, 202.2), float2(12.9, 207.8), 3.3)); d = min(d, cap(p, float2(12.9, 207.8), float2(3.6, 208.4), 3.3)); d = min(d, cap(p, float2(3.6, 208.4), float2(-1.3, 202.8), 3.3)); d = min(d, cap(p, float2(-1.3, 202.8), float2(-0.0, 196.6), 3.3)); d = min(d, cap(p, float2(-0.0, 196.6), float2(14.2, 189.3), 3.3)); d = min(d, cap(p, float2(14.2, 189.3), float2(16.8, 183.0), 3.3)); d = min(d, cap(p, float2(16.8, 183.0), float2(12.2, 176.4), 3.3)); d = min(d, cap(p, float2(12.2, 176.4), float2(3.0, 175.8), 3.3)); d = min(d, cap(p, float2(3.0, 175.8), float2(-2.6, 181.7), 3.3)); }
        if (p.x > 35.6 && p.x < 68.0) { d = min(d, cap(p, float2(61.4, 203.4), float2(57.4, 209.0), 3.3)); d = min(d, cap(p, float2(57.4, 209.0), float2(48.2, 209.6), 3.3)); d = min(d, cap(p, float2(48.2, 209.6), float2(43.2, 204.0), 3.3)); d = min(d, cap(p, float2(43.2, 204.0), float2(44.5, 197.8), 3.3)); d = min(d, cap(p, float2(44.5, 197.8), float2(58.7, 190.5), 3.3)); d = min(d, cap(p, float2(58.7, 190.5), float2(61.4, 184.2), 3.3)); d = min(d, cap(p, float2(61.4, 184.2), float2(56.8, 177.6), 3.3)); d = min(d, cap(p, float2(56.8, 177.6), float2(47.5, 177.0), 3.3)); d = min(d, cap(p, float2(47.5, 177.0), float2(41.9, 182.9), 3.3)); }
        if (p.x > 66.3 && p.x < 101.4) { d = min(d, cap(p, float2(72.3, 209.0), float2(95.4, 209.7), 3.3)); d = min(d, cap(p, float2(83.8, 209.7), float2(83.5, 176.7), 3.3)); }
        if (p.x > 99.6 && p.x < 114.9) { d = min(d, cap(p, float2(107.2, 209.6), float2(107.2, 176.6), 3.3)); }
        if (p.x > 113.1 && p.x < 142.9) { d = min(d, cap(p, float2(121.1, 208.4), float2(120.4, 175.4), 3.3)); d = min(d, cap(p, float2(120.4, 175.4), float2(136.9, 176.0), 3.3)); }
        if (p.x > 141.2 && p.x < 171.0) { d = min(d, cap(p, float2(149.2, 209.1), float2(148.5, 176.1), 3.3)); d = min(d, cap(p, float2(148.5, 176.1), float2(165.0, 176.7), 3.3)); }
    }
    if (p.y > 120.0 && p.y < 165.0)
    {
        if (p.x > -117.5 && p.x < -87.7) { d = min(d, cap(p, float2(-93.1, 158.5), float2(-109.9, 157.8), 3.3)); d = min(d, cap(p, float2(-109.9, 157.8), float2(-110.2, 125.5), 3.3)); d = min(d, cap(p, float2(-109.9, 142.6), float2(-96.4, 143.0), 3.3)); }
        if (p.x > -89.5 && p.x < -53.1) { d = min(d, cap(p, float2(-71.6, 158.2), float2(-80.2, 153.6), 3.3)); d = min(d, cap(p, float2(-80.2, 153.6), float2(-83.5, 141.7), 3.3)); d = min(d, cap(p, float2(-83.5, 141.7), float2(-80.2, 129.5), 3.3)); d = min(d, cap(p, float2(-80.2, 129.5), float2(-71.3, 125.2), 3.3)); d = min(d, cap(p, float2(-71.3, 125.2), float2(-62.4, 129.5), 3.3)); d = min(d, cap(p, float2(-62.4, 129.5), float2(-59.1, 141.7), 3.3)); d = min(d, cap(p, float2(-59.1, 141.7), float2(-62.4, 154.0), 3.3)); d = min(d, cap(p, float2(-62.4, 154.0), float2(-71.6, 158.2), 3.3)); }
        if (p.x > -54.8 && p.x < -22.4) { d = min(d, cap(p, float2(-47.5, 125.1), float2(-47.2, 157.4), 3.3)); d = min(d, cap(p, float2(-47.2, 157.4), float2(-35.0, 157.8), 3.3)); d = min(d, cap(p, float2(-35.0, 157.8), float2(-29.0, 152.2), 3.3)); d = min(d, cap(p, float2(-29.0, 152.2), float2(-30.0, 144.6), 3.3)); d = min(d, cap(p, float2(-30.0, 144.6), float2(-36.3, 140.6), 3.3)); d = min(d, cap(p, float2(-36.3, 140.6), float2(-46.9, 140.3), 3.3)); d = min(d, cap(p, float2(-38.3, 140.3), float2(-27.7, 125.1), 3.3)); }
        if (p.x > -24.2 && p.x < 18.9) { d = min(d, cap(p, float2(-18.2, 158.3), float2(-10.6, 125.3), 3.3)); d = min(d, cap(p, float2(-10.6, 125.3), float2(-2.6, 149.8), 3.3)); d = min(d, cap(p, float2(-2.6, 149.8), float2(4.9, 125.3), 3.3)); d = min(d, cap(p, float2(4.9, 125.3), float2(12.9, 158.3), 3.3)); }
        if (p.x > 17.1 && p.x < 54.2) { d = min(d, cap(p, float2(23.1, 127.0), float2(35.6, 160.0), 3.3)); d = min(d, cap(p, float2(35.6, 160.0), float2(48.2, 127.0), 3.3)); d = min(d, cap(p, float2(28.4, 138.2), float2(42.9, 138.2), 3.3)); }
        if (p.x > 52.4 && p.x < 84.9) { d = min(d, cap(p, float2(59.7, 126.8), float2(60.1, 159.1), 3.3)); d = min(d, cap(p, float2(60.1, 159.1), float2(72.3, 159.4), 3.3)); d = min(d, cap(p, float2(72.3, 159.4), float2(78.2, 153.8), 3.3)); d = min(d, cap(p, float2(78.2, 153.8), float2(77.2, 146.2), 3.3)); d = min(d, cap(p, float2(77.2, 146.2), float2(70.9, 142.3), 3.3)); d = min(d, cap(p, float2(70.9, 142.3), float2(60.4, 141.9), 3.3)); d = min(d, cap(p, float2(69.0, 141.9), float2(79.5, 126.8), 3.3)); }
        if (p.x > 83.1 && p.x < 117.5) { d = min(d, cap(p, float2(90.4, 126.7), float2(90.7, 159.4), 3.3)); d = min(d, cap(p, float2(90.7, 159.4), float2(101.6, 158.4), 3.3)); d = min(d, cap(p, float2(101.6, 158.4), float2(110.2, 151.1), 3.3)); d = min(d, cap(p, float2(110.2, 151.1), float2(111.5, 141.9), 3.3)); d = min(d, cap(p, float2(111.5, 141.9), float2(108.2, 132.3), 3.3)); d = min(d, cap(p, float2(108.2, 132.3), float2(100.3, 127.4), 3.3)); d = min(d, cap(p, float2(100.3, 127.4), float2(90.4, 126.7), 3.3)); }
    }
    return d;
}

float sx(float t) { return frac(t / 110 + 0.40) * 600 - 300; }
float gy(float x) { return 47 + 5 * sin(x / 71) + 2 * sin(x / 23); }
float2 flo(float2 c, float t) { return c.y < gy(c.x) + 3 ? float2(1, 0.14 * sin(c.x / 19)) : float2(1, -0.55 + 1.1 * sin(c.x / 71 + c.y / 53 + t * 0.05)); }
float3 col(float2 c, float t)
{
    float n = n2(c / float2(36, 17) + float2(-t * 0.05, 0)); float3 k = lerp(float3(0.045, 0.27, 0.27), float3(0.09, 0.45, 0.40), n); if (n > 0.74) k = float3(0.25, 0.63, 0.51); if (n < 0.18) k = float3(0.03, 0.17, 0.23);
    float g = gy(c.x); if (c.y < g) { float m = n2(c / float2(25, 7)); k = lerp(float3(0.86, 0.43, 0.42), float3(0.98, 0.65, 0.53), m); if (g - c.y > 24) k *= 0.82; float s = sx(t); if (g - c.y < 7 && c.x < s - 10) k = lerp(k, float3(0.93, 0.98, 0.90), 0.85 * saturate(1 - (s - c.x) / 330)); } return k;
}
float det(float2 c, float t) { return abs(gy(c.x) - 3 - c.y) < 8 ? 0.9 : 0.14; }
float3 top(float3 c, float2 p, float t, float li)
{
    float3 m = 99; [loop] for (int k = 0; k < 3; k++) { float v = msg(p + (k == 0 ? float2(0, 0) : k == 1 ? float2(-2.4, 3) : float2(-0.8, 1.1))); if (k == 0) m.x = v; else if (k == 1) m.y = v; else m.z = v; } float d = m.x; ov(c, c * 0.52, m.y - 0.6); if (d < 1.2) { float b = n1((p.y + p.x * 0.4) * 1.7) - 0.5; ov(c, lerp(float3(1.0, 0.90, 0.66), float3(1.0, 0.97, 0.86), saturate(0.5 + b)) * (0.72 + 0.28 * li) * (1 + 0.13 * clamp(m.z - d, -1.2, 1.2)), d + 0.8 * b); }
    float x = sx(t), pu = sin(t * 1.7); float2 q = (p - float2(x, gy(x) - 2)) / 1.25; if (abs(q.x) > 44 || q.y < -5 || q.y > 52) return c; float s = 1.4 * pu;
    float3 sk = float3(0.98, 0.83, 0.55); ov(c, c * 0.62, ell(q, float2(0, -0.8), float2(30, 2.4))); float body = min(min(cap(q, float2(-26 - s, 1.2), float2(16 + s, 2.6), 2.6), cap(q, float2(14 + s, 4), float2(22 + s, 16), 4.3)), ell(q, float2(23.5 + s, 19), float2(6.2, 5.6))); ov(c, sk * li * (q.y < 1.6 ? 0.80 : 1), body);
    for (int i = 0; i < 2; i++) { float2 a = float2(22 + 4 * i + s, 23), e = a + float2(0.5 + 3.5 * i + 0.8 * sin(t * 0.9 + i), 9.5 - i); ov(c, sk * li * 0.94, cap(q, a, e, 1.0)); ov(c, float3(1, 1, 0.97), ell(q, e, float2(2.5, 2.6))); float bl = frac(t * 0.19) > 0.97 ? 0.3 : 1; ov(c, float3(0.10, 0.09, 0.15), ell(q, e + float2(0.7, 0), float2(1.2, 1.5 * bl))); }
    ov(c, float3(0.42, 0.20, 0.18), max(abs(length(q - float2(25.5 + s, 19.5)) - 2.9) - 0.45, q.y - 18.2)); ov(c, float3(0.97, 0.52, 0.45) * li, ell(q, float2(21 + s, 17.6), float2(1.7, 1.2)));
    float2 z = q - float2(-5, 17.5); float r = length(z); if (r < 18) { float an = z.x / (r + 0.01), sp = r - 15.6; float3 k = lerp(float3(0.93, 0.33, 0.24), float3(1.0, 0.62, 0.22), saturate(0.5 + 0.03 * (z.y - z.x))); ov(c, k * li, sp); 
        for (int j = 0; j < 3; j++) { float R = 13 - 4.4 * j; ov(c, float3(0.55, 0.12, 0.19) * li, max(abs(length(z - float2(z.y > 0 ? 0 : -2.2, 0)) - (z.y > 0 ? R - 2.2 : R)) - 0.7, r - 15)); } ov(c, float3(1.0, 0.86, 0.60), cap(z, float2(-8, 9.5), float2(-3.5, 12.6), 0.9)); } return c;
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
