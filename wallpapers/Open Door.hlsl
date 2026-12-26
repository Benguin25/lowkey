// Open Door - there's a door in the field and it's morning on the other side
// scale: 1.5
// fps: 15
// tags: painted, nature
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float cap(float2 p, float2 a, float2 b, float r) { float2 d = b - a, q = p - a; return length(q - d * saturate(dot(q, d) / dot(d, d))) - r; }
float ell(float2 p, float2 c, float2 r) { return (length((p - c) / r) - 1) * min(r.x, r.y); }
void ov(inout float3 c, float3 k, float d) { c = lerp(c, k, saturate(0.5 - d / 0.45)); }

static const float2 D0 = float2(34, 74);
float gr(float x) { return 96 + 7 * sin(x / 83 + 1) + 3 * sin(x / 29); }
float beam(float2 c) { float d = 76 - c.y; return d > 0 ? saturate(1 - abs(c.x - 52 + d * 0.62) / (17 + d * 0.62)) : 0; }
float2 flo(float2 c, float t) { if (c.y > gr(c.x)) { float2 s = c - float2(-104, 205); return float2(-s.y, s.x) / (length(s) + 1) + saturate(length(s) / 20 - 1.1) * float2(0.8, 0.5 * sin(c.x / 41 + c.y / 27 + t * 0.07)) + 0.001; } return float2(0.35 * sin(c.x / 23 + t * 0.5) + 0.3 * sin(c.y / 9), 1); }
float3 col(float2 c, float t)
{
    float n = n2(float2(c.x / 38 + t * 0.03, c.y / 17));
    if (c.y > gr(c.x)) { float r = length(c - float2(-104, 205)); float3 k = lerp(float3(0.06, 0.09, 0.25), float3(0.16, 0.21, 0.46), n); if (n > 0.73) k = float3(0.29, 0.34, 0.60); if (r < 17) return float3(0.95, 0.93, 0.82); k = lerp(k, float3(0.46, 0.51, 0.72), 0.65 * saturate(1 - r / 62)); return lerp(k, float3(0.30, 0.30, 0.48), saturate(1 - (c.y - gr(c.x)) / 26) * 0.6); }
    float d = (gr(c.x) - c.y) / 100; float3 k = lerp(float3(0.07, 0.22, 0.25), float3(0.04, 0.12, 0.17), d); k = lerp(k, float3(0.15, 0.37, 0.31), step(0.62, n2(c / float2(7, 15)))); float b = beam(c); k = lerp(k, float3(0.88, 0.75, 0.24), 0.86 * smoothstep(0, 0.5, b) * saturate(1.1 - d * 0.75));
    float2 f = floor(c / 5); float h = h2(f + 3); if (h > 0.80 - 0.10 * d && d > 0.06) { float3 fl = h > 0.955 ? float3(0.98, 0.93, 0.86) : h > 0.90 ? float3(0.96, 0.45, 0.56) : h > 0.85 ? float3(0.66, 0.52, 0.93) : float3(0.95, 0.32, 0.28); k = lerp(fl * float3(0.60, 0.62, 0.86), fl, b); } return k;
}
float det(float2 c, float t) { float r = length(c - float2(-104, 205)); return c.y < gr(c.x) + 3 ? 0.86 : r < 24 ? 0.98 : 0.12; }
float3 day(float2 q, float t) { float n = n2(float2(q.x / 9 + t * 0.12, q.y / 5)); float3 k = q.y > 34 ? lerp(float3(0.36, 0.74, 0.96), float3(0.75, 0.92, 1.0), n) : lerp(float3(0.52, 0.80, 0.30), float3(0.86, 0.92, 0.42), n); if (q.y > 34 && n > 0.66) k = 1; float r = length(q - float2(24, 66)); return r < 8 ? float3(1.0, 0.88, 0.36) : lerp(k, float3(1.0, 0.95, 0.70), 0.65 * saturate(1 - r / 24)); }
float3 top(float3 c, float2 p, float t, float li)
{
    float2 q = p - D0; float gl = length((p - float2(52, 116)) / float2(1, 1.35)); c += float3(0.34, 0.24, 0.08) * pow(saturate(1 - gl / 92), 2.2) * (0.94 + 0.06 * sin(t * 0.8));
    float3 wd = float3(0.96, 0.92, 0.82); if (abs(q.x - 10) < 48 && q.y > -8 && q.y < 100) { ov(c, wd * li, max(abs(q.x - 18) - 23, abs(q.y - 43.5) - 46)); ov(c, day(floor(q / float2(3.2, 1.5) + 0.8 * n2(q / 3)) * float2(3.2, 1.5), t) * (0.55 + 0.45 * li) * 1.06, max(abs(q.x - 18) - 18.5, abs(q.y - 41) - 43.5));
        // the door itself, swung open to the left
        float x = q.x + 5, k = x / -27; float up = 89 + 7 * k, lo = -2.5 - 7 * k, dr = max(max(q.x + 4.5, -31 - q.x), max(q.y - up, lo - q.y)); float3 rd = float3(0.86, 0.30, 0.19); ov(c, rd * li * 0.88, dr); float2 z = float2(frac(k * 2 + 0.0) * 13.5, (q.y - lo) / (up - lo)); if (dr < -2 && z.x > 2.6 && z.x < 11 && (z.y > 0.10 && z.y < 0.44 || z.y > 0.52 && z.y < 0.92)) c = rd * li * (z.x < 3.8 ? 0.42 : 0.68); ov(c, rd * 1.25, max(dr, -5.6 - q.x)); ov(c, float3(1.0, 0.83, 0.38), ell(q, float2(-27, 41), float2(1.6, 1.9))); }
    // walking over to see
    float u = 0.5 + 0.5 * sin(t * 0.05 - 0.6), w = t * 3.4 , s = 1.22 - 0.30 * u; float2 o = lerp(float2(21, 25), float2(46, 58), u), m = (p - o) / s; if (abs(m.x) < 26 && m.y > -12 && m.y < 46)
    {
        ov(c, c * 0.42, cap(m, float2(0, 0), float2(-13, -8), 2.6)); float st = 3.6 * sin(w); ov(c, float3(0.09, 0.10, 0.19) * li, cap(m, float2(-0.5, 15), float2(-1 - st, 1.3 + 1.6 * saturate(-cos(w))), 2.2)); ov(c, float3(0.14, 0.16, 0.28) * li, cap(m, float2(0.5, 15), float2(0.5 + st, 1.3 + 1.6 * saturate(cos(w))), 2.3)); float3 co = float3(0.22, 0.46, 0.68);
        ov(c, co * li, cap(m, float2(0, 16), float2(0.6, 26), 4.2)); ov(c, co * 0.72 * li, cap(m, float2(-3.4, 25), float2(-4.2 + 0.7 * st, 15), 1.6)); ov(c, float3(0.83, 0.52, 0.22) * li, max(abs(m.x + 1.2) - 3.7, abs(m.y - 22) - 5.4) - 0.8); ov(c, float3(0.55, 0.32, 0.14) * li, max(abs(m.x + 1.2) - 2.7, abs(m.y - 19.5) - 1.7)); ov(c, co * 1.3 * li, cap(m, float2(4.4, 25), float2(5 - 0.7 * st, 15.5), 1.6));
        ov(c, float3(0.24, 0.14, 0.12) * li, ell(m, float2(0.9, 34), float2(3.7, 4.1))); ov(c, float3(1.0, 0.80, 0.52), max(ell(m, float2(0.9, 34), float2(3.7, 4.1)), 3.4 - m.x));
    }
    for (int i = 0; i < 16; i++) { float2 f = float2(-215 + 430 * h1(i + 1.0) + 11 * sin(t * 0.23 + i * 2), 22 + 92 * h1(i + 30.0) + 7 * sin(t * 0.31 + i)); float r = length(p - f), g = saturate(sin(t * 0.7 + i * 1.9)); c += float3(0.95, 0.85, 0.35) * g * (0.9 * saturate(1.5 - r) + 0.22 * pow(saturate(1 - r / 9), 2)); } return c;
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
