// Turntable - a record that only spins while the music does
// scale: 1.5
// fps: 60
// tags: cozy
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }
float lv(float i) { float s = (0.18 + 0.62 * n1(iTime * 2.6 + i * 1.9)) * (0.62 + 0.50 * iPulse() * exp(-i * 0.09)) * (1 - i * 0.012); return lerp(saturate(s), iBand(i), iAudio.w); }

float rbox(float2 p, float2 b, float r) { float2 d = abs(p) - b + r; return length(max(d, 0)) + min(max(d.x, d.y), 0) - r; }
float bar(float2 p, float2 a, float2 b) { float2 d = b - a, q = p - a; return length(q - d * saturate(dot(q, d) / dot(d, d))); }
float3 shade(float2 p, float t)
{
    float k = iPulse(), a = iBeat * 1.62; float3 c = lerp(float3(0.135, 0.080, 0.058), float3(0.185, 0.112, 0.078), n2(float2(p.x / 90, p.y / 2.2))) * (0.80 + 0.12 * n2(float2(p.x / 14, p.y / 1.3))); c *= 1.1 - 0.45 * length(p / float2(300, 260) - float2(0, 0.5));
    float bd = rbox(p - float2(0, 135), float2(212, 122), 9); c *= 1 - 0.55 * exp(-max(bd, 0) / 9); if (bd < 0) { c = lerp(float3(0.150, 0.155, 0.180), float3(0.215, 0.220, 0.250), saturate(p.y / 270)); c += 0.010 * (h2(floor(p * 2)) - 0.5); if (bd > -1.2) c = float3(0.36, 0.37, 0.41); }
    float2 d = p - float2(-62, 135); float r = length(d); float3 A = float3(0.26, 0.88, 0.84), B = float3(0.98, 0.36, 0.58);
    if (r < 122) { c = float3(0.095, 0.098, 0.115); if (r > 113) { float2 q = float2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a)); c = float3(0.27, 0.275, 0.31); float dots = 0; for (int i = 0; i < 3; i++) { float z = 0.2618 * i; float2 e = abs(float2(q.x * cos(z) - q.y * sin(z), q.x * sin(z) + q.y * cos(z))); dots += step(min(e.x, e.y), 1.5); } if (dots > 0 && r > 115 && r < 120) c = 0.62; } }
    if (r < 110)
    {
        float2 q = float2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a)); c = float3(0.030, 0.030, 0.038) + 0.013 * step(0.5, frac(r * 0.62)); float2 n = d / max(r, 0.01); float sh = pow(abs(dot(n, normalize(float2(0.62, 0.78)))), 26) + 0.55 * pow(abs(dot(n, normalize(float2(-0.80, 0.42)))), 36); c += float3(0.21, 0.225, 0.26) * sh * (0.7 + 0.3 * frac(r * 0.31));
        // each groove is a frequency: bass on the outside, treble by the label
        if (r > 40 && r < 106) { float b = floor((106 - r) / 6.6), f = frac((106 - r) / 6.6), v = lv(b * 3); float w = abs(f - 0.5) * 2; float3 h = lerp(A, B, b / 9); c += h * saturate((v * 0.95 - w) * 3.2) * (0.16 + 0.78 * v); c += h * 0.10 * v; }
        if (abs(r - 106.5) < 0.5 || abs(r - 38.5) < 0.6) c += 0.045;
        if (r < 36) { c = lerp(float3(0.95, 0.63, 0.24), float3(0.92, 0.36, 0.30), step(0, q.y)); if (abs(q.y) < 1.5) c = float3(0.98, 0.92, 0.80); if (r > 32.5) c = float3(0.98, 0.92, 0.80); if (length(q - float2(0, 17)) < 6.5) c = float3(0.98, 0.92, 0.80); if (abs(q.x) < 14 && (abs(q.y + 14) < 1.3 || (abs(q.y + 19) < 1.0 && abs(q.x) < 9))) c = float3(0.36, 0.13, 0.13); c *= 0.92 + 0.12 * k; if (r < 2.6) c = 0.85; }
    }
    // tonearm
    float2 pv = float2(98, 214); float an = 0.045 * sin(t * 0.05) + 0.004 * sin(iBeat * 1.62); float2 e1 = float2(88, 118), hd = float2(18 + 30 * an, 76); if (length(p - pv - float2(3, -4)) < 21 || min(bar(p - float2(3, -4), pv, e1), bar(p - float2(3, -4), e1, hd)) < 2.6) c *= 0.58;
    float pr = length(p - pv); if (pr < 20) c = lerp(float3(0.21, 0.215, 0.245), float3(0.36, 0.365, 0.40), saturate((p.y - pv.y) / 40 + 0.5)); if (abs(pr - 13) < 0.8) c = float3(0.13, 0.133, 0.155); float ar = min(bar(p, pv, e1), bar(p, e1, hd)); if (ar < 2.3) c = lerp(float3(0.84, 0.86, 0.90), float3(0.46, 0.47, 0.53), saturate(ar / 2.3)); if (bar(p, pv, pv + float2(3, 20)) < 5) c = float3(0.50, 0.51, 0.56); if (bar(p, hd, hd + float2(-9, -7)) < 4.2) c = float3(0.90, 0.33, 0.35);
    // meters, pitch fader, start button
    for (int m = 0; m < 2; m++) { float2 q = p - float2(140 + m * 22, 42); if (q.x > -2 && q.x < 17 && q.y > -2 && q.y < 104) { c = float3(0.050, 0.052, 0.064); float s = floor(q.y / 6), v = m == 0 ? max(lv(1), lv(3)) : max(lv(12), lv(18)); if (q.x > 0 && q.x < 15 && frac(q.y / 6) > 0.25 && q.y > 0 && s < 17) { float3 h = s > 14 ? float3(1.0, 0.30, 0.34) : s > 10 ? float3(1.0, 0.74, 0.28) : float3(0.28, 0.88, 0.60); c = h * (s < v * 17.5 ? 0.95 : 0.13); } } }
    float2 z = p - float2(196, 94); if (abs(z.x) < 2 && abs(z.y) < 52) c = float3(0.055, 0.057, 0.070); if (abs(z.x) < 8 && abs(z.y - 9) < 5) c = abs(z.y - 9) < 0.8 ? 0.95 : float3(0.42, 0.43, 0.48);
    float2 st = p - float2(-186, 38); if (max(abs(st.x), abs(st.y)) < 14) { c = float3(0.25, 0.255, 0.29); if (max(abs(st.x), abs(st.y)) < 11.5) c = float3(0.17, 0.175, 0.205); if (length(st) < 5) c = lerp(float3(0.15, 0.36, 0.34), A * 1.1, k); } c += A * 0.20 * k * saturate(1 - length(st) / 26);
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
