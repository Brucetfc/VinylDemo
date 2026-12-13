#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>

using namespace metal;

/// Anisotropic brushed-groove specular sheen for the rotating vinyl platter.
/// Produces conical studio-lamp reflection lobes, fine concentric groove luminance,
/// and subtle warm/cool micro-iridescence along specular highlights.
[[ stitchable ]] half4 vinylAnisotropicSheen(
    float2 position,
    half4 color,
    float2 size,
    float angleRad,
    float intensity,
    float innerRatio,
    float outerRatio
) {
    float4 c = float4(color);
    float a = c.a;
    if (a <= 0.001f) {
        return color;
    }

    float minDim = max(1.0f, min(size.x, size.y));
    float2 center = size * 0.5f;
    float2 delta = (position - center) / (minDim * 0.5f);
    float r = length(delta);

    // Normalize color back from premultiplied alpha for accurate lighting math
    float3 baseRGB = c.rgb / a;

    if (r >= innerRatio && r <= outerRatio) {
        float theta = atan2(delta.y, delta.x);
        // Primary studio lamp diagonal axis + subtle organic wobble tied to platter rotation
        float lampAxis = -0.68f + 0.055f * sin(angleRad * 2.0f);
        float cosTheta = cos(theta - lampAxis);
        float lobeMain = pow(max(0.0f, abs(cosTheta)), 5.0f);

        // Secondary softer fill reflection perpendicular-ish to main lamp
        float fillAxis = 0.92f + 0.03f * cos(angleRad);
        float lobeFill = pow(max(0.0f, abs(cos(theta - fillAxis))), 8.0f) * 0.45f;

        // Concentric micro-groove shimmer
        float grooveWave = 0.5f + 0.5f * sin(r * 420.0f + sin(angleRad + theta * 2.0f) * 0.35f);
        float radialFade = smoothstep(innerRatio, innerRatio + 0.04f, r)
                         * (1.0f - smoothstep(outerRatio - 0.03f, outerRatio, r));

        float spec = (lobeMain * 0.28f + lobeFill * 0.16f) * (0.68f + 0.32f * grooveWave) * radialFade * intensity;

        // Subtle warm champagne & cool cyan diffraction tint at peak specular lobes
        float3 tint = mix(float3(0.95f, 0.86f, 0.72f), float3(0.76f, 0.88f, 1.00f), 0.5f + 0.5f * sin(r * 28.0f + theta));
        baseRGB += tint * spec;
    } else if (r < innerRatio) {
        // Gentle satin paper sheen across center record label
        float2 uv = position / max(size, float2(1.0f));
        float labelSheen = max(0.0f, 1.0f - length(uv - float2(0.42f, 0.38f)) * 2.4f);
        baseRGB += float3(0.10f, 0.09f, 0.07f) * labelSheen * intensity;
    }

    baseRGB = clamp(baseRGB, 0.0f, 1.0f);
    return half4(half3(baseRGB * a), half(a));
}

/// Semi-transparent smoked acrylic dust cover optical reflections.
/// Renders sweeping studio light bands and beveled perimeter edge highlights as the lid closes.
[[ stitchable ]] half4 acrylicCoverReflection(
    float2 position,
    half4 color,
    float2 size,
    float closeProgress,
    float sheenOpacity
) {
    float4 c = float4(color);
    float a = c.a;
    if (a <= 0.001f) {
        return color;
    }

    float2 safeSize = max(size, float2(1.0f));
    float2 uv = position / safeSize;
    float3 baseRGB = c.rgb / a;

    // Angled reflection band sweeping subtly with closeProgress
    float diag = uv.x * 0.72f + uv.y * 0.68f;
    float sweepOffset = mix(0.28f, 0.64f, clamp(closeProgress, 0.0f, 1.0f));
    float band1 = exp(-pow((diag - sweepOffset) / 0.095f, 2.0f)) * 0.24f;
    float band2 = exp(-pow((diag - (sweepOffset - 0.22f)) / 0.035f, 2.0f)) * 0.13f;

    // Beveled acrylic rim highlight
    float edgeDist = min(min(uv.x, 1.0f - uv.x), min(uv.y, 1.0f - uv.y));
    float rimGlow = exp(-edgeDist * 42.0f) * 0.34f;

    float3 reflectionColor = float3(0.92f, 0.95f, 1.00f);
    baseRGB += reflectionColor * (band1 + band2 + rimGlow) * sheenOpacity;
    baseRGB = clamp(baseRGB, 0.0f, 1.0f);

    return half4(half3(baseRGB * a), half(a));
}

/// Shrink-wrap cellophane reflection creases that shift dynamically as the user tears open a new LP.
[[ stitchable ]] half4 plasticWrapCrinkle(
    float2 position,
    half4 color,
    float2 size,
    float tearProgress,
    float phase
) {
    float4 c = float4(color);
    float a = c.a;
    if (a <= 0.001f) {
        return color;
    }

    float2 safeSize = max(size, float2(1.0f));
    float2 uv = position / safeSize;
    float3 baseRGB = c.rgb / a;

    // Sharp cellophane crease waves radiating from the tear front
    float distFromTear = uv.x - tearProgress;
    float creaseA = pow(0.5f + 0.5f * sin(uv.x * 24.0f + uv.y * 16.0f + phase * 3.0f), 6.0f);
    float creaseB = pow(0.5f + 0.5f * sin(uv.x * 13.0f - uv.y * 28.0f - tearProgress * 12.0f), 8.0f);
    float tearEdgeHighlight = exp(-pow(distFromTear / 0.028f, 2.0f)) * 0.42f;

    // Specular plastic glaze across intact region
    float filmSheen = (creaseA * 0.24f + creaseB * 0.20f) + tearEdgeHighlight;
    float intactMask = smoothstep(tearProgress - 0.03f, tearProgress + 0.04f, uv.x);

    baseRGB += float3(0.96f, 0.98f, 1.00f) * filmSheen * intactMask;
    baseRGB = clamp(baseRGB, 0.0f, 1.0f);

    return half4(half3(baseRGB * a), half(a));
}
