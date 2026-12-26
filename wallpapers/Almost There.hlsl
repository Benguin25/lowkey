// Almost There - someone has to push the loading bar
// scale: 1.5
// fps: 15
// tags: painted, quotes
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
    if (p.y > 56.0 && p.y < 87.0)
    {
        if (p.x > -109.5 && p.x < -83.1) { d = min(d, cap(p, float2(-103.5, 61.6), float2(-96.3, 80.6), 2.0)); d = min(d, cap(p, float2(-96.3, 80.6), float2(-89.1, 61.6), 2.0)); d = min(d, cap(p, float2(-100.5, 68.1), float2(-92.2, 68.1), 2.0)); }
        if (p.x > -89.2 && p.x < -67.0) { d = min(d, cap(p, float2(-82.1, 80.5), float2(-82.5, 61.5), 2.0)); d = min(d, cap(p, float2(-82.5, 61.5), float2(-73.0, 61.9), 2.0)); }
        if (p.x > -73.1 && p.x < -44.0) { d = min(d, cap(p, float2(-67.1, 61.9), float2(-65.5, 80.9), 2.0)); d = min(d, cap(p, float2(-65.5, 80.9), float2(-58.5, 67.6), 2.0)); d = min(d, cap(p, float2(-58.5, 67.6), float2(-51.5, 80.9), 2.0)); d = min(d, cap(p, float2(-51.5, 80.9), float2(-50.0, 61.9), 2.0)); }
        if (p.x > -50.1 && p.x < -24.0) { d = min(d, cap(p, float2(-37.2, 80.5), float2(-42.2, 77.9), 2.0)); d = min(d, cap(p, float2(-42.2, 77.9), float2(-44.1, 71.0), 2.0)); d = min(d, cap(p, float2(-44.1, 71.0), float2(-42.2, 64.0), 2.0)); d = min(d, cap(p, float2(-42.2, 64.0), float2(-37.0, 61.5), 2.0)); d = min(d, cap(p, float2(-37.0, 61.5), float2(-31.9, 64.0), 2.0)); d = min(d, cap(p, float2(-31.9, 64.0), float2(-30.0, 71.0), 2.0)); d = min(d, cap(p, float2(-30.0, 71.0), float2(-31.9, 78.1), 2.0)); d = min(d, cap(p, float2(-31.9, 78.1), float2(-37.2, 80.5), 2.0)); }
        if (p.x > -30.1 && p.x < -6.3) { d = min(d, cap(p, float2(-12.7, 76.6), float2(-15.0, 79.9), 2.0)); d = min(d, cap(p, float2(-15.0, 79.9), float2(-20.3, 80.2), 2.0)); d = min(d, cap(p, float2(-20.3, 80.2), float2(-23.2, 77.0), 2.0)); d = min(d, cap(p, float2(-23.2, 77.0), float2(-22.4, 73.4), 2.0)); d = min(d, cap(p, float2(-22.4, 73.4), float2(-14.2, 69.2), 2.0)); d = min(d, cap(p, float2(-14.2, 69.2), float2(-12.7, 65.6), 2.0)); d = min(d, cap(p, float2(-12.7, 65.6), float2(-15.4, 61.8), 2.0)); d = min(d, cap(p, float2(-15.4, 61.8), float2(-20.7, 61.4), 2.0)); d = min(d, cap(p, float2(-20.7, 61.4), float2(-23.9, 64.8), 2.0)); }
        if (p.x > -12.5 && p.x < 12.8) { d = min(d, cap(p, float2(-6.5, 80.5), float2(6.8, 80.9), 2.0)); d = min(d, cap(p, float2(0.2, 80.9), float2(0.0, 61.9), 2.0)); }
        if (p.x > 14.7 && p.x < 40.0) { d = min(d, cap(p, float2(20.7, 81.2), float2(34.0, 81.6), 2.0)); d = min(d, cap(p, float2(27.4, 81.6), float2(27.2, 62.6), 2.0)); }
        if (p.x > 33.9 && p.x < 58.8) { d = min(d, cap(p, float2(40.5, 81.4), float2(40.7, 62.4), 2.0)); d = min(d, cap(p, float2(52.2, 81.4), float2(52.2, 62.4), 2.0)); d = min(d, cap(p, float2(40.7, 72.3), float2(52.2, 72.1), 2.0)); }
        if (p.x > 52.7 && p.x < 75.3) { d = min(d, cap(p, float2(69.5, 81.2), float2(59.7, 81.2), 2.0)); d = min(d, cap(p, float2(59.7, 81.2), float2(59.5, 62.4), 2.0)); d = min(d, cap(p, float2(59.5, 62.4), float2(69.5, 62.5), 2.0)); d = min(d, cap(p, float2(59.7, 72.2), float2(67.8, 72.2), 2.0)); }
        if (p.x > 69.2 && p.x < 93.0) { d = min(d, cap(p, float2(76.0, 61.6), float2(76.2, 80.3), 2.0)); d = min(d, cap(p, float2(76.2, 80.3), float2(83.2, 80.4), 2.0)); d = min(d, cap(p, float2(83.2, 80.4), float2(86.6, 77.2), 2.0)); d = min(d, cap(p, float2(86.6, 77.2), float2(86.1, 72.8), 2.0)); d = min(d, cap(p, float2(86.1, 72.8), float2(82.5, 70.6), 2.0)); d = min(d, cap(p, float2(82.5, 70.6), float2(76.4, 70.4), 2.0)); d = min(d, cap(p, float2(81.3, 70.4), float2(87.4, 61.6), 2.0)); }
        if (p.x > 86.9 && p.x < 109.5) { d = min(d, cap(p, float2(103.7, 80.9), float2(93.9, 80.9), 2.0)); d = min(d, cap(p, float2(93.9, 80.9), float2(93.7, 62.0), 2.0)); d = min(d, cap(p, float2(93.7, 62.0), float2(103.7, 62.2), 2.0)); d = min(d, cap(p, float2(93.9, 71.9), float2(102.0, 71.9), 2.0)); }
    }
    return d;
}

float edge(float t) { return 84 + 34 * sin(t * 0.11) + 1.6 * sin(t * 2.4); }
float bar(float2 p, float g) { return cap(p, float2(-158, 152), float2(158, 152), 33 + g); }
float2 flo(float2 c, float t) { return bar(c, 3) < 0 ? (c.x < edge(t) ? float2(1, 0.35 * sin(c.x / 17 + c.y / 11 - t * 0.6)) : float2(1, 0.12)) : float2(1, 0.75 + 0.9 * sin(c.x / 63 - c.y / 47 + t * 0.06)); }
float3 col(float2 c, float t)
{
    float n = n2(c / float2(31, 19) + float2(t * 0.05, 0)); float3 k = lerp(float3(0.95, 0.40, 0.33), float3(1.0, 0.62, 0.50), n); if (n > 0.76) k = float3(1.0, 0.79, 0.68);
    float2 s = c + float2(-7, 11); if (bar(s, 5) < 0) k = float3(0.60, 0.17, 0.22); float d = bar(c, 5); if (d < 0) k = c.y > 156 ? float3(1.0, 0.97, 0.91) : float3(0.90, 0.80, 0.74);
    if (bar(c, -2) < 0) { k = lerp(float3(0.36, 0.13, 0.23), float3(0.50, 0.20, 0.29), n2(c / 13)); if (c.x < edge(t) - 2) { float m = n2(float2(c.x / 27 - t * 0.35, c.y / 9)); k = lerp(float3(0.05, 0.53, 0.42), float3(0.38, 0.83, 0.52), saturate((c.y - 122) / 62 + 0.8 * (m - 0.5))); if (m > 0.78) k = float3(0.80, 0.97, 0.66); } }
    return k;
}
float det(float2 c, float t) { return abs(bar(c, 1)) < 7 || bar(c, 0) < 0 && abs(c.x - edge(t)) < 12 ? 0.95 : 0.16; }
float3 top(float3 c, float2 p, float t, float li)
{
    float3 m = 99; [loop] for (int k = 0; k < 3; k++) { float v = msg(p + (k == 0 ? float2(0, 0) : k == 1 ? float2(-1.6, 2.0) : float2(-0.7, 0.9))); if (k == 0) m.x = v; else if (k == 1) m.y = v; else m.z = v; } float d = m.x; ov(c, c * 0.60, m.y - 0.6); if (d < 1) ov(c, float3(1.0, 0.96, 0.88) * li * (1 + 0.11 * clamp(m.z - d, -1, 1)), d + 0.5 * (n1(p.x * 0.9) - 0.5));
    // rim, then whoever is on shift
    if (bar(p, 6) < 0 && bar(p, -1) > 0) c *= 1.03; float e = edge(t); float2 q = (p - float2(e + 2, 120.5)) / 1.18; if (abs(q.x - 12) > 30 || q.y < -3 || q.y > 46) return c;
    float w = t * 2.4, st = 5 * sin(w); float2 hip = float2(17, 15 + 0.6 * sin(w * 2)), sh = float2(9.5, 28 + 0.5 * sin(w * 2)), f1 = float2(22 + st, 1.4 + 2.2 * saturate(cos(w))), f2 = float2(22 - st, 1.4 + 2.2 * saturate(-cos(w)));
    ov(c, c * 0.55, ell(q, float2(18, 0), float2(15, 1.8))); ov(c, float3(0.13, 0.15, 0.29) * li, min(cap(q, hip, (hip + f2) / 2 + float2(-2.2, 1), 2.3), cap(q, (hip + f2) / 2 + float2(-2.2, 1), f2, 1.8))); ov(c, float3(0.20, 0.23, 0.42) * li, min(cap(q, hip, (hip + f1) / 2 + float2(-2.2, 1), 2.4), cap(q, (hip + f1) / 2 + float2(-2.2, 1), f1, 1.9)));
    ov(c, float3(0.98, 0.95, 0.90) * li, min(cap(q, f1 - float2(2.2, 0.3), f1 + float2(0.6, -0.3), 1.2), cap(q, f2 - float2(2.2, 0.3), f2 + float2(0.6, -0.3), 1.2))); ov(c, float3(0.99, 0.75, 0.24) * li, cap(q, hip + float2(0, 0.6), sh, 4)); ov(c, float3(0.84, 0.54, 0.13) * li, cap(q, hip + float2(2, 0), sh + float2(2.6, -1.6), 1.5));
    float2 h = sh + float2(-3.2, 7.4); ov(c, float3(0.93, 0.67, 0.50) * li, ell(q, h, float2(3.3, 3.8))); ov(c, float3(0.24, 0.13, 0.10) * li, max(ell(q, h + float2(0.7, 0.9), float2(3.9, 4)), -(q.y - h.y) - 0.7 * (q.x - h.x) - 0.6));
    ov(c, float3(0.99, 0.80, 0.33) * li, min(cap(q, sh + float2(-0.6, -0.5), float2(1.6, 27), 1.6), cap(q, sh + float2(-0.4, -3.4), float2(1.6, 20), 1.6))); ov(c, float3(0.93, 0.67, 0.50) * li, min(ell(q, float2(0.8, 27.4), float2(1.5, 2)), ell(q, float2(0.8, 20.2), float2(1.5, 2))));
    for (int i = 0; i < 2; i++) { float u = frac(t * 0.7 + i * 0.5); ov(c, float3(0.78, 0.93, 1.0), ell(q, h + float2(6 + 7 * u, 3 + 6 * u - 9 * u * u), float2(0.9, 1.3) * (1 - 0.5 * u))); } return c;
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
