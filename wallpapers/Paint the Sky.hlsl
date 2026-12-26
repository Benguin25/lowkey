// Paint the Sky - grey morning, so somebody got the ladder out
// scale: 1.5
// fps: 15
// tags: painted, sunset
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float cap(float2 p, float2 a, float2 b, float r) { float2 d = b - a, q = p - a; return length(q - d * saturate(dot(q, d) / dot(d, d))) - r; }
float ell(float2 p, float2 c, float2 r) { return (length((p - c) / r) - 1) * min(r.x, r.y); }
void ov(inout float3 c, float3 k, float d) { c = lerp(c, k, saturate(0.5 - d / 0.45)); }

float fr(float y, float t) { return 46 + 9 * sin(y / 23) + 6 * sin(y / 9 + 2) + 5 * sin(t * 0.09); }
float hill(int i, float x) { return 66 - i * 17 + (9 - i) * sin(x / (57 + i * 16) + i * 2.4 + 0.7) + 3 * sin(x / 21 + i); }
float2 rol(float t) { float y = 176 + 34 * sin(t * 0.8); return float2(fr(y, t) + 1, y); }
float2 flo(float2 c, float t) { for (int i = 2; i >= 0; i--) if (c.y < hill(i, c.x)) return float2(8, hill(i, c.x + 4) - hill(i, c.x - 4) + 1.5 * sin(c.x / 11)); if (c.x > fr(c.y, t)) return float2(1, 0.16 * sin(c.x / 31)); float2 s = c - float2(-92, 92); return lerp(float2(-s.y, s.x) / (length(s) + 1), float2(1, 0.4 * sin(c.x / 37 + t * 0.06)), 0.35); }
float3 col(float2 c, float t)
{
    for (int i = 2; i >= 0; i--) { float h = hill(i, c.x); if (c.y < h) { float n = n2(c / float2(19, 8) + i * 7); float3 k = lerp(float3(0.10, 0.26, 0.30), float3(0.24, 0.47, 0.34), n) * (1 - 0.17 * i); if (h - c.y < 5) k = c.x < 40 ? float3(0.98, 0.70, 0.36) : float3(0.55, 0.65, 0.58); if (i == 2 && n > 0.77) k = c.x < 40 ? float3(0.98, 0.52, 0.44) : float3(0.60, 0.60, 0.62); return k; } }
    float n = n2(float2(c.x / 41 - t * 0.04, c.y / 14)); if (c.x > fr(c.y, t)) { float3 g = lerp(float3(0.64, 0.68, 0.72), float3(0.80, 0.82, 0.83), n); if (n > 0.77) g = float3(0.92, 0.92, 0.90); return g; }
    float r = length(c - float2(-92, 92)); if (r < 31) return float3(1.0, 0.95, 0.66); float s = saturate(r / 215 + 0.34 * (n - 0.5)); float3 k = lerp(float3(1.0, 0.80, 0.30), float3(1.0, 0.47, 0.28), saturate(s * 3)); k = lerp(k, float3(0.93, 0.33, 0.52), saturate(s * 3 - 1)); k = lerp(k, float3(0.29, 0.30, 0.72), saturate(s * 2.6 - 1.45)); if (n > 0.80) k = lerp(k, float3(1.0, 0.86, 0.72), 0.7); return k;
}
float det(float2 c, float t) { if (abs(c.x - fr(c.y, t)) < 9) return 0.75; for (int i = 0; i < 3; i++) if (abs(hill(i, c.x) - 2 - c.y) < 6) return 0.8; return length(c - float2(-92, 92)) < 38 ? 0.97 : 0.13; }
float3 top(float3 c, float2 p, float t, float li)
{
    float2 r = rol(t); float g = 38; if (p.x < 30 || p.x > 128) return c; float2 a = float2(84, 148), l0 = float2(70, g), l1 = float2(108, g); float3 wd = float3(0.82, 0.57, 0.31);
    ov(c, wd * 0.62 * li, min(cap(p, l1, a, 1.2), cap(p, l1 + float2(9, 1), a + float2(6, 0), 1.2))); ov(c, wd * li, min(cap(p, l0, a, 1.4), cap(p, l0 + float2(12, -2), a + float2(6, 0), 1.4))); for (int i = 0; i < 8; i++) { float u = (i + 0.7) / 8; ov(c, wd * 1.10 * li, cap(p, lerp(l0, a, u), lerp(l0 + float2(12, -2), a + float2(6, 0), u), 0.95)); } ov(c, wd * 1.05 * li, cap(p, a - float2(3, 0), a + float2(9, 0), 1.6));
    // bucket of sunrise
    float2 b = p - float2(102, 132); ov(c, float3(0.30, 0.31, 0.38), max(abs(length(b - float2(0, 6)) - 6) - 0.6, 6 - b.y)); ov(c, wd * 0.62 * li, cap(p, float2(92, 145), float2(104, 144.4), 1.1)); ov(c, float3(0.20, 0.45, 0.74) * li, max(abs(b.x) - 5.4 - 0.1 * b.y, abs(b.y) - 6)); ov(c, float3(1.0, 0.50, 0.33) * li, ell(b, float2(0, 6), float2(6, 1.7))); ov(c, float3(1.0, 0.50, 0.33) * li, cap(b, float2(-3, 5), float2(-3, 0.5 + sin(t * 0.3)), 1.0));
    float2 q = p - float2(87, 149), lk = normalize(r - float2(87, 190)); float2 sh = float2(-1, 27), hn = (r - float2(87, 149)) * 0.40 + float2(3, 15); float2 rq = r - float2(87, 149);
    ov(c, float3(0.21, 0.25, 0.40) * li, min(cap(q, float2(-1, 14), float2(-3, 2), 2.5), cap(q, float2(1.6, 14), float2(3.5, 2), 2.5))); ov(c, float3(0.16, 0.13, 0.16), min(cap(q, float2(-5, 1.2), float2(-2, 1.2), 1.3), cap(q, float2(1.5, 1.2), float2(4.5, 1.2), 1.3))); 
    ov(c, float3(1.0, 0.74, 0.20) * li, cap(q, float2(0, 15), sh, 4.2)); ov(c, float3(0.21, 0.25, 0.40) * li, max(cap(q, float2(0, 13), float2(-0.4, 21), 4.0), abs(q.x) - 3.4)); ov(c, float3(0.55, 0.56, 0.60), cap(p, r + float2(2, 0), float2(87, 149) + hn + (hn - rq) * 0.35, 0.65));
    ov(c, float3(0.95, 0.66, 0.15) * li, min(cap(q, sh, hn, 1.7), cap(q, sh + float2(2, -1), hn + (hn - rq) * 0.25, 1.7))); float2 h = sh + float2(-0.6, 7.6); ov(c, float3(0.72, 0.47, 0.33) * li, ell(q, h, float2(3.4, 3.9))); ov(c, float3(0.93, 0.28, 0.27) * li, max(ell(q, h + float2(0.3, 1.2), float2(3.9, 3.6)), h.y + 0.7 - q.y)); ov(c, float3(0.93, 0.28, 0.27) * li, cap(q, h + float2(-5.6, 1), h, 0.7));
    ov(c, float3(0.40, 0.41, 0.46), cap(p, r + float2(2, -5.5), r + float2(2, 0), 0.7)); ov(c, float3(1.0, 0.56, 0.36) * li, cap(p, r + float2(-1.5, -7), r + float2(-1.5, 7), 2.6)); return c;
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
