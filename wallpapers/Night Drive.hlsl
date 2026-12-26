// Night Drive - cruising into the city after dark
// scale: 3
// fps: 60
// tags: city, cozy
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float3 shade(float2 p, float t)
{
    float hz = 128, go = t * 9; float bend = 26 * sin(t * 0.11); float3 c = lerp(float3(0.25, 0.115, 0.27), float3(0.022, 0.024, 0.075), saturate((p.y - hz) / 105)); float2 s = floor(p / 2); if (h2(s) > 0.9972 && p.y > 185) c += 0.30 + 0.18 * sin(t + h2(s + 1) * 60);
    // skyline
    for (int l = 0; l < 3; l++)
    {
        float w = 13 + l * 6, X = p.x + bend * (0.5 + 0.25 * l) + l * 77, id = floor(X / w), f = X - id * w, mid = saturate(1 - abs(id * w - l * 77) / 210), h = (16 + 76 * h1(id + l * 31) * mid + 12 * h1(id + 9)) * (1 - l * 0.24); if (p.y > hz && p.y < hz + h && f > 0.8) { c = lerp(float3(0.135, 0.085, 0.215), float3(0.05, 0.04, 0.105), l / 2.0); float2 v = floor(float2(f, p.y) / 3); if (h2(v + id * 3 + l * 50) > 0.56 && frac(f / 3) > 0.33 && frac(p.y / 3) > 0.33) c = lerp(float3(0.95, 0.66, 0.34), float3(0.42, 0.70, 0.95), step(0.72, h1(id + 5))) * (0.45 + 0.45 * h2(v + 7)); }
        if (h > 74 && abs(f - w / 2) < 0.7 && p.y > hz + h && p.y < hz + h + 13) c = float3(0.10, 0.075, 0.16); if (h > 74 && length(float2(f - w / 2, p.y - hz - h - 14)) < 1.3) c = float3(1.0, 0.22, 0.24) * (0.55 + 0.45 * sin(t * 2.2 + id));
    }
    c += float3(0.36, 0.145, 0.21) * exp(-abs(p.y - hz) / 13) * 0.62;
    if (p.y < hz)
    {
        float d = hz - p.y, z = 62 / d, X = (p.x + bend * saturate(1 - d / 90)) * z / 62, Z = z * 6 + go; c = float3(0.032, 0.038, 0.062) + 0.018 * h2(floor(float2(X * 14, Z * 5))); float road = 2.35;
        if (abs(X) < road) { c = float3(0.074, 0.074, 0.098) * (0.88 + 0.20 * h2(floor(float2(X * 26, Z * 9)))); float px = z / 62; if (abs(abs(X) - 2.18) < 0.032 + px * 0.5) c = 0.74; if (abs(abs(X) - 0.72) < 0.026 + px * 0.5 && frac(Z / 2.6) < 0.45) c = 0.78; float wet = exp(-abs(X * 1.4) * 1.3); c += float3(0.21, 0.10, 0.14) * wet * saturate(1 - d / 75) * 0.75; }
        else if (abs(X) < 2.62) c = float3(0.17, 0.17, 0.215) * (frac(Z / 1.3) < 0.5 ? 1 : 0.7);
        c += float3(0.27, 0.245, 0.17) * saturate(1 - length(float2(X * 0.75, (d - 52) / 44))) * 0.85;
    }
    // guard rail reflectors, street lights, traffic: all fly past in depth
    for (int i = 9; i >= 0; i--)
    {
        float z = (i + 1 - frac(go / 5)) * 5 / 6 + 0.12, k = 62 / z, n = i + floor(go / 5), dd = 62 / z, sh = bend * saturate(1 - dd / 90), fade = saturate(1.25 - z / 9);
        for (int sd = -1; sd <= 1; sd += 2)
        {
            float2 q = float2(p.x + sh - sd * 3.05 * k, p.y - (hz - k)) / k; if (abs(q.x) < 0.045 + 0.5 / k && q.y > 0 && q.y < 3.1) c = lerp(c, float3(0.115, 0.11, 0.15), fade); float ar = q.x * -sd; if (ar > -0.04 && ar < 0.95 && abs(q.y - 3.1) < 0.045 + 0.4 / k) c = lerp(c, float3(0.115, 0.11, 0.15), fade);
            float2 L = float2(ar - 0.9, q.y - 3.03); float3 am = fmod(n, 2) > 0.5 ? float3(1.0, 0.68, 0.33) : float3(1.0, 0.74, 0.42); if (abs(L.x) < 0.20 && abs(L.y) < 0.055 + 0.5 / k) c = lerp(c, am * 1.1, fade); c += am * 0.28 * pow(saturate(1 - length(L) / 0.85), 2) * fade;
        }
    }
    for (int v = 0; v < 5; v++)
    {
        float on = v < 3 ? 1 : 0, u = on > 0 ? frac(t * 0.13 + v * 0.37 + 0.1) : frac(-t * 0.021 + v * 0.5 + 0.3), z = on > 0 ? 9 * (1 - u) + 0.28 : 1.4 + 6 * u, k = 62 / z, lane = on > 0 ? -1.45 : (v == 3 ? 1.45 : 0.0); float2 q = float2(p.x + bend * saturate(1 - k / 90) - lane * k, p.y - (hz - k)) / k; float fade = saturate((9.4 - z) / 2);
        if (on < 1 && abs(q.x) < 0.42 && q.y > 0.05 && q.y < 0.62 - 0.25 * step(0.30, abs(q.x))) { c = float3(0.04, 0.042, 0.065); if (q.y > 0.40 && abs(q.x) < 0.26) c = float3(0.10, 0.115, 0.17); }
        float2 e = float2(abs(q.x) - 0.31, q.y - 0.27); float3 lc = on > 0 ? float3(1.0, 0.95, 0.80) : float3(1.0, 0.11, 0.13); if (abs(e.x) < 0.085 && abs(e.y) < 0.045 + 0.5 / k) c = lerp(c, lc * 1.1, fade); c += lc * (on > 0 ? 0.62 : 0.30) * pow(saturate(1 - length(e) / 0.50), 3) * fade;
    }
    // dash
    float2 q = p; float top = 33 - pow(abs(p.x + 60) / 250, 2) * 11; if (p.y < top) { c = float3(0.022, 0.022, 0.034) + 0.028 * saturate(1 - (top - p.y) / 3);
        for (int g = 0; g < 2; g++) { float2 d = p - float2(-104 + g * 58, 6); float r = length(d); if (d.y > -6 && r < 23) { c = float3(0.014, 0.015, 0.026); if (r > 20.5) c = float3(0.17, 0.62, 0.72) * 0.72; float a = g == 0 ? 0.55 + 0.07 * sin(t * 0.4) : 0.15 + 0.11 * sin(t * 0.7 + 1); float2 n = float2(sin(a), cos(a)); if (abs(d.x * n.y - d.y * n.x) < 0.8 && dot(d, n) > 3 && dot(d, n) < 18) c = float3(1.0, 0.34, 0.27); for (int m = 0; m < 7; m++) { float b = -1.35 + m * 0.45; if (length(d - 17 * float2(sin(b), cos(b))) < 0.9) c = 0.8; } } }
        float2 m = p - float2(52, 13); if (abs(m.x) < 42 && abs(m.y) < 11) { c = float3(0.04, 0.055, 0.10); float bar = floor((m.x + 42) / 4); if (m.y < -8 + 17 * lerp(n1(bar * 2.3 + t * 5), iBand(bar * 1.5), iAudio.w) && frac((m.x + 42) / 4) > 0.3) c = lerp(float3(0.20, 0.72, 0.86), float3(0.92, 0.34, 0.66), (bar) / 21); } }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
