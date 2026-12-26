// Keep Going - a penguin standing firm in the storm, in stippled ink
// scale: 2
// fps: 30
// tags: animals, water
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float ell(float2 p, float2 c, float2 r) { return length((p - c) / r) - 1; }
float3 shade(float2 p, float t)
{
    float v = 0.30 + 0.20 * n2(float2(p.x / 74 + t * 0.10, p.y / 26)) - 0.16 * p.y / 270; v += 0.10 * n2(float2(p.x / 24 + t * 0.22, p.y / 11));
    float2 m = p - float2(0, 158); float r = length(m); v += 0.34 * pow(saturate(1 - r / 190), 2); if (r < 78) v = 0.86 - 0.12 * n2(m / 17) - 0.08 * step(0.62, n2(m / 9 + 7)); if (abs(r - 84) < 1.3) v = 0.92;
    for (int k = 0; k < 24; k++) { float a = k * 0.261799 + t * 0.012; float2 d = float2(sin(a), cos(a)); float al = dot(m, d), of = abs(m.x * d.y - m.y * d.x); if (al > 88 && al < (k % 6 == 0 ? 100 : 94) && of < 0.9) v = 0.88; }
    // the big wave, rearing up from the right
    float sway = 6 * sin(t * 0.45), wy = saturate((p.y - 40) / 150), wx = p.x - 92 - sway + 78 * wy * wy * wy, crest = 48 + 152 * smoothstep(-6, 74, wx) - 46 * smoothstep(74, 230, wx) + 4 * n1(p.x * 0.11 + t * 0.8);
    float lip = crest - p.y;
    if (lip > 0 && wx > -6)
    {
        float s = sin(wx * 0.20 - p.y * 0.05 + 2.2 * n2(float2(wx / 26, p.y / 40 - t * 0.35)) + t * 0.9); v = 0.15 + 0.30 * s * s * saturate(wx / 40 + 0.35) + 0.12 * n2(float2(wx / 8, p.y / 13 - t * 0.7));
        if (lip < 6 + 7 * n1(p.x * 0.17 - t * 1.1) || wx < 1.5 + 3 * n1(p.y * 0.15 + t)) v = 0.95;
    }
    float2 tip = p - float2(72 + sway, 186); float tl = length(tip / float2(1.5, 1)); if (tl < 30 && h2(floor((p + float2(t * 26, t * 34)) / 2)) > 0.70 + 0.28 * tl / 30) v = 0.96;
    // rolling sea
    for (int i = 0; i < 4; i++) { float x = p.x + t * (9 + 6 * i) + i * 90, y = 62 - i * 14 + (5 + i) * sin(x / (32 + i * 7)) + 2.5 * sin(x / 13 + t); if (p.y < y) { v = 0.34 - 0.065 * i + 0.12 * n2(float2(x / 13, p.y / 3.5)); if (y - p.y < 1.8 + 1.7 * n1(x / 7)) v = 0.88 - 0.07 * i; } }
    // rock
    float rk = 60 - pow(abs(p.x + 4) / 52, 2.6) * 42 + 5 * n1(p.x / 7) - 2.5; if (p.y < rk && abs(p.x + 4) < 66) { v = 0.10 + 0.20 * n2(p / float2(8, 6)) + 0.10 * step(0.55, n2(p / 4 + 3)); if (rk - p.y < 2) v = 0.60; }
    float splash = pow(saturate(sin(t * 0.9)), 6); float2 sp = p - float2(56, 40); if (sp.y > 0 && length(sp / float2(30, 62 * splash + 1)) < 1 && h2(floor((p + float2(0, -t * 50)) / 2)) > 0.62) v = 0.95;
    // penguin: leaning in, scarf... just grit
    float lean = 0.10 + 0.018 * sin(t * 1.3); float2 q = p - float2(-6, 56); q.x -= q.y * lean; 
    float body = ell(q, float2(0, 31), float2(19, 32)), head = ell(q, float2(1, 65), float2(12.5, 12.5)), flap = 2.5 * sin(t * 1.3);
    float2 w1 = q - float2(-17, 42); w1.x += w1.y * -0.42; float wing = ell(w1, float2(-1 - flap * 0.3, -13), float2(5, 18)); float2 w2 = q - float2(17, 42); w2.x += w2.y * 0.30; float win2 = ell(w2, float2(1, -13), float2(4.5, 17));
    if (min(min(body, head), min(wing, win2)) < 0.09) v = 0.97; if (min(wing, win2) < 0) v = 0.13; if (min(body, head) < 0) v = 0.09 + 0.07 * n2(q / 5);
    if (ell(q, float2(4, 27), float2(14, 26)) < 0) v = 0.93 - 0.20 * saturate(-q.x / 14 + 0.2) - 0.08 * n2(q / 6); if (ell(q, float2(5.5, 62), float2(6.5, 7.5)) < 0) v = 0.92; if (ell(q, float2(1, 71), float2(11.4, 7)) < 0) v = 0.09;
    float2 bk = q - float2(12, 65); if (bk.x > 0 && bk.x < 11 && abs(bk.y + bk.x * 0.12) < 3 * (1 - bk.x / 11)) v = 0.55; if (length(q - float2(7, 67)) < 1.7) v = 0.98; if (length(q - float2(7.6, 67)) < 0.9) v = 0.0;
    if (box(q, -11, -2, -1, 2) + box(q, 3, -2, 14, 2) > 0) v = 0.50;
    // wind-driven spray
    float2 rn = float2(p.x + t * 210, p.y - p.x * 0.22 + t * 30); float ln = floor(rn.y / 2); if (h1(ln * 1.3 + floor(rn.x / 64) * 9.1) > 0.90 && frac(rn.x / 64) < 0.24) v += 0.22;
    // ink: stipple to four greys
    float2 px = floor(p * 2.001); float n = h2(px) * 0.62 + 0.38 * h2(px * 1.7 + 11); float lv = saturate(floor(saturate(v) * 4 + n) / 4); return lerp(float3(0.045, 0.045, 0.052), float3(0.90, 0.89, 0.86), lv);
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
