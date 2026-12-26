// Example custom wallpaper. Edit it, then pick it again from the tray menu.
// scale: 2     (render at 1/2 resolution; higher = lighter)
// fps: 30
// tags: cozy, minimal
// You get: iResolution (pixels), iTime (seconds)
//   iMouse.xy = cursor position in pixels, iMouse.z = 1 while it's on this monitor, iLean() = -1..1 from the centre
//   iPulse() = 1 on each beat, fading to 0;  iBeat = beats so far;  iBand(0..31) = how loud, bass to treble
//   iAudio.w = 1 while music is playing, otherwise 0
float4 mainImage(float2 p)          // p = pixel position, origin top left
{
    float2 uv = (p - 0.5 * iResolution) / iResolution.y;
    float f = 0;
    for (int i = 0; i < 9; i++)
    {
        float k = i * 1.7;
        float2 c = float2(0.8 * sin(iTime * 0.11 + k * 2.3), 0.5 * sin(iTime * (0.10 + 0.02 * i) + k));
        float2 m = (iMouse.xy - 0.5 * iResolution) / iResolution.y;          // blobs drift towards the cursor
        c = lerp(c, m, 0.55 * iMouse.z * exp(-2.2 * length(m - c)));
        float2 d = uv - c;
        f += (0.010 + 0.0022 * i) / (dot(d, d) + 0.002);
    }
    float edge = smoothstep(0.95, 1.05, f);
    float3 bg = lerp(float3(0.05, 0.02, 0.10), float3(0.16, 0.03, 0.17), uv.y + 0.5);
    float3 hot = lerp(float3(0.95, 0.22, 0.30), float3(1.0, 0.68, 0.25), saturate(uv.y + 0.5 + 0.08 * f));
    return float4(lerp(bg + 0.05 * f * float3(1, 0.3, 0.5), hot, edge), 1);
}
