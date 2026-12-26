// Sorting Room - an automatic machine that never stops sorting
// scale: 4
// fps: 30
// tags: blocky, pixel, tech
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 hue(float k) { return k < 0.5 ? float3(0.24, 0.78, 0.82) : k < 1.5 ? float3(0.98, 0.72, 0.24) : k < 2.5 ? float3(0.92, 0.34, 0.40) : float3(0.62, 0.44, 0.95); }
float3 cube(float3 c, float2 d, float k) { if (max(abs(d.x), abs(d.y)) < 8) { c = hue(k) * (0.80 + 0.22 * h2(floor(d / 2.7) + k)); if (d.x < -6 || d.y > 6) c = hue(k) * 1.18; if (d.x > 6 || d.y < -6) c = hue(k) * 0.58; } return c; }
float3 gear(float3 c, float2 d, float R, float a, float3 k) { float r = length(d); if (r > R + 5) return c; float on = step(r, R); for (int i = 0; i < 4; i++) { float b = a + i * 0.7854; float2 q = float2(d.x * cos(b) - d.y * sin(b), d.x * sin(b) + d.y * cos(b)); on += step(abs(q.x), R * 0.20) * step(abs(q.y), R + 4.5); } if (on > 0 && r > R * 0.30) c = k * (r > R * 0.62 && r < R * 0.78 ? 0.72 : 1); return c; }
float3 shade(float2 p, float t)
{
    float2 b = floor(float2(p.x + 8 * fmod(floor(p.y / 10), 2), p.y) / float2(20, 10)), m = float2(frac((p.x + 8 * fmod(floor(p.y / 10), 2)) / 20), frac(p.y / 10));
    float3 c = float3(0.115, 0.12, 0.155) * (0.82 + 0.30 * h2(b)); if (m.x < 0.06 || m.y < 0.12) c *= 0.68; c *= 0.55 + 0.45 * saturate(p.y / 200);
    c = gear(c, p - float2(-196, 134), 30, t * 0.5, float3(0.185, 0.19, 0.235)); c = gear(c, p - float2(-154, 110), 15, -t * 1.0 + 0.4, float3(0.23, 0.20, 0.19)); c = gear(c, p - float2(202, 128), 34, -t * 0.42, float3(0.185, 0.19, 0.235));
    for (int l = 0; l < 4; l++)
    {
        float cx = -138 + l * 92, ph = t * 26 - 270 - cx, j = floor(ph / 46), dt = (ph - j * 46) / 26, mine = step(abs(floor(h1(j * 1.7 + 5) * 4) - l), 0.5);
        c += hue(l) * 0.10 * saturate(1 - abs(p.x - cx) / 34) * step(48, p.y) * step(p.y, 186) * saturate(1 - (p.y - 48) / 190);
        if (abs(p.x - cx) < 15 && p.y > 150 && p.y < 186) { c = float3(0.20, 0.21, 0.26); if (abs(p.x - cx) < 11) c = float3(0.055, 0.058, 0.082); }
        float y = 194 - 95 * dt * dt * 2; if (mine > 0.5 && y > 56) c = cube(c, p - floor(float2(cx, y)), l);
        // storage crate, with the stack showing through the glass
        float2 q = p - float2(cx, 36); float hit = mine * saturate(1 - abs(dt - 0.95) * 4);
        if (abs(q.x) < 31 && q.y > 0 && q.y < 48) { c = float3(0.33, 0.22, 0.145) * tex(p, 4); if (abs(q.x) > 28 || q.y < 3 || q.y > 44) c = float3(0.45, 0.31, 0.20); if (abs(q.x) < 23 && q.y > 7 && q.y < 38) { c = float3(0.05, 0.052, 0.075); float2 g = floor((q + float2(23, -7)) / 7.7); if (g.y * 6 + g.x < 7 + fmod(floor((t * 26 / 46 + l * 5) / 4), 17)) { c = hue(l) * (0.52 + 0.34 * h2(g + l)); float2 e = frac((q + float2(23, -7)) / 7.7); if (e.x < 0.13 || e.y < 0.13) c *= 0.55; } } }
        if (abs(q.x) < 5 && q.y > 39 && q.y < 43) c = hue(l) * (0.55 + 0.75 * hit); c += hue(l) * hit * 0.30 * saturate(1 - length(q - float2(0, 46)) / 40);
    }
    // main belt
    float jj = floor((t * 26 - 270 - p.x + 23) / 46), jx = t * 26 - 270 - jj * 46, kk = floor(h1(jj * 1.7 + 5) * 4); if (jx < -138 + kk * 92) c = cube(c, p - floor(float2(jx, 194)), kk);
    if (p.y < 186 && p.y > 176) { float open = 0; for (int o = 0; o < 4; o++) open += step(abs(p.x + 138 - o * 92), 11); if (p.y > 183) c = frac((p.x - t * 26) / 11) < 0.5 ? float3(0.34, 0.35, 0.41) : float3(0.24, 0.25, 0.30); else { c = float3(0.17, 0.175, 0.22); float2 w = float2(frac(p.x / 23) * 23 - 11.5, p.y - 179.5); if (length(w) < 3) c = float3(0.40, 0.41, 0.47); } }
    // ceiling pipes and lamps
    if (p.y > 246 && p.y < 256) c = float3(0.36, 0.23, 0.165) * (1.1 - abs(p.y - 252) * 0.09); if (frac((p.x + 240) / 80) < 0.09 && p.y > 243 && p.y < 259) c = float3(0.45, 0.30, 0.21);
    for (int a = 0; a < 3; a++) { float2 d = p - float2(-160 + a * 160, 236); if (abs(d.x) < 17 && abs(d.y) < 4) c = float3(1.0, 0.92, 0.74); c += float3(0.24, 0.205, 0.145) * step(d.y, 0) * saturate(1 - abs(d.x) / (18 - d.y * 0.65)) * saturate(1 + d.y / 200) * 0.62; }
    if (p.y < 36) { c = float3(0.135, 0.14, 0.175) * tex(p, 6); if (p.y > 33) c = float3(0.24, 0.25, 0.30); if (p.y > 14 && p.y < 21) c = frac((p.x + p.y) / 16) < 0.5 ? float3(0.62, 0.47, 0.14) : float3(0.085, 0.085, 0.10); }
    float2 arm = p - float2(0, 0); for (int st = 0; st < 10; st++) { float u = frac(t * 0.13 + h1(st + 3.0)); float2 e = abs(p - floor(float2(196 + 8 * h1(st + 8.0) + 9 * sin(u * 5 + st), 165 + u * 80))); if (max(e.x, e.y) < 2 + 4 * u) c = lerp(c, 0.55, 0.14 * (1 - u)); }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
