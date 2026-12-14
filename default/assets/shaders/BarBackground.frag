#version 440
// Background of a Bar: a tint fading from the screen edge to transparent, with
// Hyprland's blur behind it fading out the same way. Hyprland blurs a pixel
// only if its alpha is above the layer rule's ignore_alpha (blurThreshold), so
// where the tint gets faint a thinning scatter of pixels is kept just above it.
// A black shade over the tint darkens it towards the screen edge.
//
// Rebuild after editing (from this directory):
//   /usr/lib/qt6/bin/qsb --qt6 -o BarBackground.frag.qsb BarBackground.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec3 edgeRgb;
    float edgeAlpha;
    float shadeAlpha;
    float blurThreshold;
    float atBottom;
};

// Interleaved gradient noise: an even, pattern-free scatter of 0..1 per pixel.
float dither(vec2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void main() {
    // 0 at the screen edge, 1 at the inner edge.
    float t = atBottom > 0.5 ? 1.0 - qt_TexCoord0.y : qt_TexCoord0.y;
    float fade = 1.0 - t;
    float tint = edgeAlpha * fade * fade;
    // Barely there near the inner edge, building up steeply towards the
    // screen edge.
    float shade = shadeAlpha * fade * fade;

    // The shade drawn over the tint, as premultiplied colour and alpha.
    vec3 rgb = edgeRgb * tint * (1.0 - shade);
    float alpha = shade + tint * (1.0 - shade);
    vec3 straightRgb = alpha > 0.0 ? rgb / alpha : vec3(0.0);

    // Chance of this pixel being blurred: certain while the background is
    // above the threshold anyway, dropping to none at the inner edge.
    float blurChance = clamp(alpha / blurThreshold, 0.0, 1.0);
    if (dither(floor(gl_FragCoord.xy)) < blurChance)
        alpha = max(alpha, blurThreshold + 0.01);
    else
        alpha = min(alpha, blurThreshold - 0.01);
    alpha = max(alpha, 0.0);

    fragColor = vec4(straightRgb * alpha, alpha) * qt_Opacity;
}
