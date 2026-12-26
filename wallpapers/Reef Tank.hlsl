// Reef Tank - a blocky reef with a turtle passing through
// scale: 4
// fps: 30
// tags: blocky, animals, water, pixel
float2 cursor() { return float2(iMouse.x - floor(iResolution.x / 2), iResolution.y - iMouse.y) / (iResolution.y / 270); }
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 fish(float3 c, float2 d, float s, float3 k, float t) { d /= s; float body = step(abs(d.x), 6) * step(abs(d.y), 3.6 - 0.30 * max(0, abs(d.x) - 1.5)); float wag = sin(t * 9) > 0 ? 1 : 0; float tail = step(-10, d.x) * step(d.x, -5.5) * step(abs(d.y - wag * 0.6), -d.x * 0.62 - 2.6); if (body + tail > 0) { c = k * (d.y > 1.2 ? 1.12 : d.y < -1.4 ? 0.72 : 0.95); if (abs(d.x - 1) < 1.1) c = 0.92; if (abs(d.x - 4) < 0.9 && abs(d.y - 0.8) < 0.9) c = 0.05; } return c; }
// a swept-back paddle hinged at the shoulder; a = angle back from straight down
float3 flip(float3 c, float2 o, float L, float w, float a, float3 k)
{
    float2 dir = float2(-sin(a), -cos(a)); float s = dot(o, dir), u = s / L, n = o.x * -dir.y + o.y * dir.x - w * 0.55 + u * u * L * 0.34; if (s < -w * 0.5 || u > 1) return c;
    float half1 = w * (u < 0.35 ? lerp(0.78, 1.0, saturate(u / 0.35)) : sqrt(saturate(1 - pow((u - 0.35) / 0.65, 2.0)))); float m = n + w * 0.55;
    if (abs(m) < half1) { float2 g = floor(float2(s, m) / 3); c = k * (0.84 + 0.26 * step(0.5, h2(g + L))); if (half1 - m < 1.5) c = k * 1.32; if (m + half1 < 1.4) c = k * 0.66; }
    return c;
}
float3 shade(float2 p, float t)
{
    float3 c = lerp(float3(0.015, 0.095, 0.215), float3(0.10, 0.50, 0.66), pow(saturate(p.y / 270), 1.3));
    for (int r = 0; r < 5; r++) { float x = p.x - (-190 + r * 92 + 22 * sin(t * 0.13 + r * 2)) + (270 - p.y) * 0.42; c += float3(0.10, 0.17, 0.16) * saturate(1 - abs(x) / (9 + (270 - p.y) * 0.10)) * saturate(p.y / 230) * (0.55 + 0.45 * sin(t * 0.5 + r * 1.7)); }
    float ca = n2(float2(p.x / 17 + t * 0.5, p.y / 6 - t * 0.2)); if (p.y > 249) c += 0.22 * step(0.55, ca);
    for (int i = 0; i < 3; i++)
    {
        float s = 4 + i * 1.5; float2 b = floor(float2(p.x + i * 233, p.y) / s); float x = b.x * s, g = 60 - i * 19 + 44 * pow(n1(x / 58 + i * 6), 2) + 7 * n1(x / 11 + i); float3 sea = float3(0.045, 0.235, 0.36);
        for (int k = 0; k < 6; k++)
        {
            float id = k + i * 13 + 1, cx = -215 + k * 84 + 40 * h1(id), gy = 56 - i * 19 + 44 * pow(n1((floor((cx + i * 233) / s) * s) / 58 + i * 6), 2), T = floor(h1(id + 2) * 4); float2 q = floor((p - float2(cx, gy)) / 3) * 3; float3 k3 = h1(id + 4) > 0.66 ? float3(0.98, 0.42, 0.46) : h1(id + 4) > 0.33 ? float3(0.98, 0.66, 0.30) : float3(0.76, 0.42, 0.90); float on = 0;
            if (T < 0.5) { float br = abs(abs(q.x) - 9 * saturate(q.y / 16)); on = step(0, q.y) * step(q.y, 34 + 8 * h1(id + 6)) * step(br, 2.9); on += step(abs(q.x), 1.6) * step(0, q.y) * step(q.y, 44); }
            else if (T < 1.5) { on = step(length(q - float2(0, 6)), 17) * step(0, q.y); k3 *= 0.80 + 0.32 * step(0.5, frac((q.x + q.y) / 12)); }
            else if (T < 2.5) { float2 o = q - float2(0, 21); on = step(length(o), 20) * step(0.3, h2(floor(q / 3) + id)); on += step(abs(q.x), 1.6) * step(0, q.y) * step(q.y, 20); }
            else { float sw = 6 * sin(t * 0.9 + q.y * 0.055 + id) * saturate(q.y / 40); float2 o = float2(p.x - cx - sw, q.y); on = step(abs(o.x + 5), 2) * step(0, q.y) * step(q.y, 78) + step(abs(o.x - 6), 2) * step(0, q.y) * step(q.y, 56) + step(abs(o.x + 5 - 4 * (fmod(floor(q.y / 9), 2) * 2 - 1)), 2.6) * step(6, q.y) * step(q.y, 76) * step(0.4, frac(q.y / 9)); k3 = float3(0.20, 0.62, 0.38); }
            if (on > 0) c = lerp(sea, k3 * (0.76 + 0.32 * h2(q + id)), 0.42 + 0.29 * i);
        }
        if (b.y * s < g) c = lerp(sea, (b.y * s > g - s * 1.5 ? float3(0.86, 0.76, 0.56) : float3(0.50, 0.42, 0.42)) * (0.78 + 0.32 * h2(b + i)), 0.30 + 0.32 * i);
    }
    for (int f = 0; f < 11; f++) { float id = f + 60, dir = h1(id) > 0.5 ? 1 : -1, sp = 13 + 16 * h1(id + 1); float x = fmod(t * sp + 560 * h1(id + 2), 560) - 280, y = 92 + 142 * h1(id + 3) + 5 * sin(t * 0.8 + f); float2 away = float2(x * dir, y) - cursor(); float near = iMouse.z * pow(saturate(1 - length(away) / 85), 2); away = away / max(length(away), 1) * near * 62; float2 d = float2((p.x - floor(x * dir + away.x)) * dir, p.y - floor(y + away.y)); c = fish(c, d, 0.75 + 0.55 * h1(id + 5), h1(id + 6) > 0.6 ? float3(1.0, 0.56, 0.18) : h1(id + 6) > 0.3 ? float3(1.0, 0.84, 0.30) : float3(0.36, 0.62, 1.0), t + f); }
    // the turtle: far limbs, tail, neck and head, shell, then the near flippers on top
    float tx = fmod(t * 11 + 110, 680) - 340, st = t * 1.25, tilt = 0.10 * sin(t * 0.30 + 1.2) + 0.03 * sin(st); float2 d0 = p - floor(float2(tx, 158 + 11 * sin(t * 0.30) + 1.5 * sin(st))), d = float2(d0.x + d0.y * tilt, d0.y - d0.x * tilt);
    c = flip(c, d - float2(17, -3), 24, 4.6, 0.30 + 0.62 * sin(st + 0.5), float3(0.20, 0.42, 0.40)); c = flip(c, d - float2(-19, -3), 12, 3.4, 1.02 + 0.20 * sin(st + 2.6), float3(0.20, 0.42, 0.40));
    float3 skin = float3(0.46, 0.70, 0.50) * (0.86 + 0.26 * step(0.52, h2(floor(d / 2.5) + 3)));
    if (d.x < -23 && d.x > -33 && abs(d.y + 2 + (d.x + 23) * 0.22) < (d.x + 33) * 0.24) c = skin * 0.85;
    float nk = saturate((d.x - 18) / 16); if (d.x > 18 && d.x < 36 && abs(d.y - lerp(-1, 4, nk)) < lerp(5.5, 3.9, nk)) c = skin * (d.y < lerp(-2.5, 2, nk) ? 0.80 : 0.95);
    float2 hd = d - float2(37.5, 5); float up = length(hd / float2(8.2, 6.0)), bk = length((hd - float2(5.2, -1.8)) / float2(5.2, 3.2));
    if (min(up, bk) < 1) { c = skin * (hd.y > 2.5 ? 1.12 : 1.0); if (hd.y < -2.2) c = float3(0.80, 0.84, 0.62); if (abs(hd.y + 1.9 - 0.10 * hd.x) < 0.55 && hd.x > 2.5) c = float3(0.20, 0.36, 0.29); }
    if (length(hd - float2(2.6, 1.3)) < 2.1) c = float3(0.88, 0.90, 0.66); if (length(hd - float2(2.9, 1.2)) < 1.5) c = float3(0.05, 0.07, 0.08); if (abs(hd.x - 3.2) < 0.55 && abs(hd.y - 2.0) < 0.55) c = 1;
    float sx = d.x / (d.x < 0 ? 28 : 25), dome = 15.5 * sqrt(saturate(1 - sx * sx)) * (d.x < 0 ? 1 - 0.22 * sx * sx : 1), belly = -6.2 * sqrt(saturate(1 - sx * sx * 1.12));
    if (abs(sx) < 1 && d.y < dome && d.y > belly)
    {
        float rim = 0.5 - 2.6 * sx * sx, row = 6.4 - 6.0 * sx * sx, k = d.x / (d.y + 17), hi = saturate((d.y - rim) / 15);
        if (d.y < rim - 2.6) c = float3(0.90, 0.84, 0.60) * (frac((d.x + 60) / 8) < 0.14 ? 0.82 : 1) * (d.y < belly + 1.6 ? 0.82 : 1);
        else if (d.y < rim) c = float3(0.60, 0.56, 0.30) * (frac((d.x + 60) / 5) < 0.24 ? 0.70 : 1.05);
        else
        {
            float cell = floor(k / 0.46 + 0.5), e = abs(k / 0.46 + 0.5 - cell - 0.5) * 2, top = d.y > row ? 1 : 0; if (top < 0.5) { cell = floor(k / 0.46) + 20; e = abs(frac(k / 0.46) - 0.5) * 2; }
            c = lerp(float3(0.21, 0.35, 0.20), float3(0.44, 0.56, 0.27), hi) * (0.92 + 0.14 * h1(cell + top * 7)); c = lerp(c, float3(0.58, 0.50, 0.25), 0.34 * saturate(1 - e * 1.5)); if (e > 0.86 || abs(d.y - row) < 0.8) c = float3(0.145, 0.235, 0.165);
            if (dome - d.y < 1.4) c = float3(0.66, 0.74, 0.40);
        }
    }
    c = flip(c, d - float2(-18, -4), 14, 4.0, 1.08 + 0.22 * sin(st + 2.2), float3(0.40, 0.64, 0.46)); c = flip(c, d - float2(14, -4), 31, 6.0, 0.34 + 0.66 * sin(st), float3(0.44, 0.68, 0.49));
    for (int u = 0; u < 16; u++) { float v = frac(t * (0.05 + 0.05 * h1(u + 1.0)) + h1(u + 30.0)); float2 e = p - floor(float2(-200 + 420 * h1(floor(u / 4.0) + 5) + 7 * sin(t * 1.4 + u * 2), 40 + v * 225)); float l = length(e), R = 1.2 + 2 * h1(u + 8.0); if (l < R) c = lerp(c, float3(0.80, 0.97, 1.0), l > R - 1.1 ? 0.75 : 0.25); }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
