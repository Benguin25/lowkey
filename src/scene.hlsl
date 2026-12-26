// Blocky Night - the built-in Lowkey wallpaper
// scale: 4
// fps: 30
// tags: blocky, pixel, cozy
float hash(float n) { return frac(sin(n * 127.1) * 43758.5453); }
float hash2(float2 p) { return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
float noise1(float x) { float i = floor(x), f = x - i; f = f * f * (3 - 2 * f); return lerp(hash(i), hash(i + 1), f); }

float3 layer(float3 col, float2 p, float seed, float speed, float base, float amp, float bs, float3 dirt, float3 grass, float treeRate)
{
    float2 q = float2(p.x + iTime * speed + seed * 977, p.y);
    float2 b = floor(q / bs);
    float h = floor((base + amp * (noise1(b.x * 0.09 + seed) * 0.7 + noise1(b.x * 0.27 + seed * 3) * 0.3)) / bs);
    // trees: one candidate per 7-block cell
    float cell = floor(b.x / 7);
    if (hash(cell + seed * 13) < treeRate)
    {
        float tx = cell * 7 + 3;
        float th = floor((base + amp * (noise1(tx * 0.09 + seed) * 0.7 + noise1(tx * 0.27 + seed * 3) * 0.3)) / bs);
        float tall = 3 + floor(hash(cell + seed) * 3);
        float dx = abs(b.x - tx), dy = b.y - th;
        if (dx < 0.5 && dy > 0 && dy <= tall) col = dirt * 0.75;
        float r = dy > tall + 1.5 ? 1.5 : 2.5;
        if (dx < r && dy >= tall - 0.5 && dy < tall + 3.5) col = grass * (0.62 + 0.3 * hash2(b + seed));
    }
    if (b.y <= h)
    {
        float v = 0.82 + 0.3 * hash2(b + seed);
        col = (b.y > h - 0.5 ? grass : dirt) * v;
        float2 e = frac(q / bs) * bs;
        if (bs > 5 && (e.x < 1 || e.y < 1)) col *= 0.84;
    }
    return col;
}

float3 scene(float2 p, float2 r)
{
    float y = p.y / r.y;
    float3 col = lerp(float3(0.20, 0.17, 0.36), float3(0.025, 0.035, 0.11), saturate(floor(y * 22) / 22 * 1.15));
    col += float3(0.30, 0.12, 0.10) * pow(saturate(1 - abs(y - 0.36) * 2.6), 3);

    float2 s = floor(p / 2);
    float st = hash2(s);
    if (st > 0.9965) col += saturate(0.4 + 0.45 * sin(iTime * (0.6 + 2 * hash2(s + 7)) + st * 9000)) * saturate(y * 2 - 0.6);

    float2 m = p - floor(r * float2(0.74, 0.76));
    float ms = floor(r.y * 0.055);
    float md = max(abs(m.x), abs(m.y));
    col += float3(0.30, 0.34, 0.48) * 0.5 * saturate(1 - md / (ms * 5)) * saturate(1 - md / (ms * 5));
    if (md < ms) col = hash2(floor(m / (ms * 0.4)) + 3) > 0.72 ? float3(0.72, 0.76, 0.86) : float3(0.90, 0.93, 1.0);

    float2 c = floor(float2(p.x + iTime * 3, p.y) / float2(12, 6));
    float band = saturate(1 - abs(y - 0.72) * 5);
    if (noise1(c.x * 0.22 + c.y * 19) * 0.75 + noise1(c.x * 0.6 + c.y * 7) * 0.25 > 0.80 - 0.18 * band && band > 0)
        col = lerp(col, float3(0.50, 0.54, 0.74), 0.22);

    float u = r.y / 270;
    col = layer(col, p + float2(iLean().x * 4 * u, 0), 1, 1.0 * u, r.y * 0.30, r.y * 0.30, 3 * u, float3(0.13, 0.13, 0.27), float3(0.16, 0.17, 0.33), 0.0);
    col = layer(col, p + float2(iLean().x * 9 * u, 0), 2, 2.5 * u, r.y * 0.25, r.y * 0.20, 4 * u, float3(0.10, 0.12, 0.22), float3(0.10, 0.20, 0.27), 0.45);
    col = layer(col, p + float2(iLean().x * 18 * u, 0), 3, 6.0 * u, r.y * 0.19, r.y * 0.15, 6 * u, float3(0.11, 0.085, 0.12), float3(0.07, 0.19, 0.18), 0.55);
    return col;
}

float4 mainImage(float2 p)          // p = pixel position, origin top left
{
    float2 r = iResolution;
    p = float2(floor(p.x), floor(r.y - p.y));
    float water = floor(r.y * 0.19);
    float3 col;
    if (p.y >= water) col = scene(p, r);
    else
    {
        float d = water - p.y;
        float2 q = float2(p.x + floor(sin(d * 0.9 + iTime * 1.6) * (0.6 + d * 0.05) + 0.5), water + d * 1.5);
        col = scene(q, r) * float3(0.42, 0.52, 0.72) + float3(0.0, 0.015, 0.05);
        if (hash2(float2(floor((p.x + iTime * 4) / 9), floor(p.y / 2))) > 0.965) col += 0.06;
        if (d < 2) col += 0.07;
    }
    // fireflies
    for (int i = 0; i < 14; i++)
    {
        float2 f = float2(hash(i + 1.0) * r.x + sin(iTime * 0.31 + i * 2.1) * 26, r.y * (0.20 + 0.20 * hash(i + 40.0)) + sin(iTime * 0.47 + i) * 9);
        float g = saturate(sin(iTime * (0.7 + hash(i + 9.0)) + i * 5));
        float2 k = abs(p - floor(f));
        float dd = max(k.x, k.y);
        if (dd < 1) col = lerp(col, float3(1.0, 0.86, 0.42), g);
        else col += float3(0.20, 0.14, 0.04) * g * saturate(1 - dd / 6);
    }
    return float4(col, 1);
}
