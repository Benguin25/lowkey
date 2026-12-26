// Drum Machine - a 16 step beat that plays itself (silently)
// scale: 1.5
// fps: 60
// tags: tech
float h1(float n) { return frac(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(h1(i), h1(i + 1), f); }
float n2(float2 p) { float2 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return lerp(lerp(h2(i), h2(i + float2(1, 0)), f.x), lerp(h2(i + float2(0, 1)), h2(i + float2(1, 1)), f.x), f.y); }
float box(float2 p, float x0, float y0, float x1, float y1) { return step(x0, p.x) * step(p.x, x1 - 0.01) * step(y0, p.y) * step(p.y, y1 - 0.01); }
float tex(float2 p, float s) { return 0.86 + 0.24 * h2(floor(p / s)); }

float rbox(float2 p, float2 b, float r) { float2 d = abs(p) - b + r; return length(max(d, 0)) + min(max(d.x, d.y), 0) - r; }
float3 hue(float r) { return r < 0.5 ? float3(1.0, 0.36, 0.42) : r < 1.5 ? float3(1.0, 0.62, 0.28) : r < 2.5 ? float3(0.98, 0.86, 0.38) : r < 3.5 ? float3(0.30, 0.88, 0.66) : r < 4.5 ? float3(0.34, 0.66, 1.0) : float3(0.74, 0.46, 1.0); }
float pat(float r, float s, float v)
{
    if (r < 0.5) return step(fmod(s, 4), 0.5) + step(0.90, h1(s + v * 9)) * step(1.5, fmod(s, 4)); if (r < 1.5) return step(abs(fmod(s, 8) - 4), 0.5); if (r < 2.5) return step(abs(fmod(s, 4) - 2), 0.5) + step(0.80, h1(s + v * 5 + 3)); if (r < 3.5) return step(0.70, h1(s + v * 3 + 20)); if (r < 4.5) return step(0.64, h1(s * 1.7 + v * 7 + 40)); return step(0.80, h1(s * 2.3 + v * 11 + 60));
}
float3 shade(float2 p, float t)
{
    float st = iBeat * 4, cur = fmod(floor(st), 16), fr = frac(st), v = fmod(floor(st / 64), 6); float3 c = lerp(float3(0.060, 0.058, 0.082), float3(0.022, 0.022, 0.034), saturate(length(p - float2(0, 135)) / 280));
    float body = rbox(p - float2(0, 133), float2(208, 112), 12); c *= 1 - 0.55 * exp(-max(body, 0) / 16); if (body < 0) { c = lerp(float3(0.105, 0.108, 0.142), float3(0.145, 0.148, 0.190), saturate((p.y - 20) / 220)); if (body > -1.3) c = float3(0.24, 0.245, 0.31); }
    // pads
    float2 g = p - float2(-160, 34); float col = floor(g.x / 21.8), row = floor(g.y / 21.5); float bias = floor(col / 4) * 0; float2 q = float2(g.x - (col + 0.5) * 21.8, g.y - (row + 0.5) * 21.5);
    if (col >= 0 && col < 16 && row >= 0 && row < 6)
    {
        float on = saturate(pat(row, col, v)), d = rbox(q, float2(9, 8.8), 2.6), age = fmod(cur - col + 16, 16) + fr, hit = on * exp(-age * 0.85), eq = iBand(col * 2), lit = step(row + 0.35, eq * 6.4); on = lerp(on, lit, iAudio.w); hit = lerp(hit, lit * (0.25 + 0.75 * step(eq * 6.4, row + 1.35)), iAudio.w); float3 h = hue(row); float3 off = fmod(floor(col / 4), 2) < 0.5 ? float3(0.185, 0.19, 0.24) : float3(0.150, 0.154, 0.200); if (col == cur) off += 0.055;
        float3 pad = lerp(off, h * 0.60, on); pad = lerp(pad, lerp(h, 1, 0.45), hit); pad *= 0.93 + 0.12 * saturate(q.y / 9 + 0.5); c = lerp(c, pad, smoothstep(0.7, -0.3, d)); c += h * hit * 0.42 * exp(-max(d, 0) / 3.2);
    }
    for (int r = 0; r < 6; r++) { float2 n = p - float2(-184, 44.75 + r * 21.5); float hit = 0; for (int b = 0; b < 4; b++) { float cc = fmod(cur - b + 16, 16); hit = max(hit, saturate(pat(r, cc, v)) * exp(-(b + fr) * 0.8)); } hit = lerp(hit, iBand(r * 5 + 1), iAudio.w); float d = length(n) - 5.2; c = lerp(c, hue(r) * (0.42 + 0.75 * hit), smoothstep(0.7, -0.3, d)); c += hue(r) * hit * 0.28 * exp(-max(d, 0) / 5); }
    float2 ps = p - float2(-160 + (cur + 0.5) * 21.8, 170); if (rbox(ps, float2(7, 1.3), 1.2) < 0) c = float3(0.96, 0.96, 1.0);
    // screen with a rolling waveform
    float2 w = p - float2(-104, 208); float sd = rbox(w, float2(88, 25), 4); if (sd < 0) { c = float3(0.018, 0.034, 0.046); float2 z = w; if (frac((z.x + 88) / 22) < 0.03 || frac((z.y + 25) / 12.5) < 0.05) c += 0.018; float ss = st + (z.x - 60) / 9.5, si = floor(ss), sf = frac(ss), sc = fmod(si + 160, 16); float amp = (saturate(pat(0, sc, v)) * exp(-sf * 2.2) * 16 + saturate(pat(1, sc, v)) * exp(-sf * 3.5) * 11 + saturate(pat(2, sc, v)) * exp(-sf * 6) * 6 + 1.4) * step(z.x, 60); amp = lerp(amp, 1.2 + 20 * iBand(abs(z.x) / 2.8) , iAudio.w); float wv = amp * (0.55 + 0.45 * h1(floor(z.x * 1.3 + st * 12.35))); c += lerp(float3(0.20, 0.90, 0.72), float3(0.55, 0.60, 1.0), saturate(abs(z.y) / 16)) * smoothstep(0.8, -0.4, abs(z.y) - wv) * (z.x > 58 ? 1.2 : 0.75); if (abs(z.x - 60) < 0.5) c += 0.4; }
    // knobs
    for (int k = 0; k < 5; k++) { float2 n = p - float2(16 + k * 40, 208); float d = length(n), a = (n1(floor(st / 16) * 0.0 + t * 0.16 + k * 17) - 0.5) * 4.4; float2 dir = float2(sin(a), cos(a)); if (d < 17) { float ar = dot(n / max(d, 0.01), dir); if (d > 14.3 && d < 16.4 && n.y > -11) c = lerp(float3(0.20, 0.205, 0.26), hue(k), smoothstep(0.35, 0.95, ar)); if (d < 12.4) { c = lerp(float3(0.17, 0.174, 0.22), float3(0.30, 0.305, 0.37), saturate(n.y / 24 + 0.5)); if (d > 11.4) c *= 0.7; if (abs(n.x * dir.y - n.y * dir.x) < 1.0 && dot(n, dir) > 4.5 && dot(n, dir) < 11) c = 0.96; } } }
    return c;
}
float4 mainImage(float2 p)
{
    float u = iResolution.y / 270;
    float2 q = float2(floor(p.x) - floor(iResolution.x / 2), floor(iResolution.y - p.y)) / u;
    return float4(saturate(shade(q, iTime)), 1);
}
