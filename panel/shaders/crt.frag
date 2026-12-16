#version 440
// The sidebar's old TV: the terminal on curved glass. Barrel distortion, a little
// colour fringing and glow, scanlines, a dark rim and a faint flicker.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 size;
    vec4 tint;
};
layout(binding = 1) uniform sampler2D src;

void main() {
    vec2 c = qt_TexCoord0 * 2.0 - 1.0;
    c *= 1.0 + 0.03 * (c.yx * c.yx);                 // the glass bulges
    vec2 uv = c * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        fragColor = vec4(0.0, 0.0, 0.0, qt_Opacity);
        return;
    }
    vec2 px = 1.0 / size;
    vec3 col;
    col.r = texture(src, uv + vec2(px.x * 0.45, 0.0)).r;
    col.g = texture(src, uv).g;
    col.b = texture(src, uv - vec2(px.x * 0.45, 0.0)).b;
    vec3 glow = (texture(src, uv + vec2(px.x * 2.0, 0.0)).rgb + texture(src, uv - vec2(px.x * 2.0, 0.0)).rgb
               + texture(src, uv + vec2(0.0, px.y * 2.0)).rgb + texture(src, uv - vec2(0.0, px.y * 2.0)).rgb) * 0.25;
    col = col + glow * 0.18;
    // one phosphor: every colour becomes a shade of it (green, on an old monitor)
    float lum = dot(col, vec3(0.30, 0.59, 0.11));
    col = tint.rgb * pow(lum, 0.8) * 1.25;
    col += tint.rgb * 0.045;                          // a lit screen is never quite black
    float scan = 0.78 + 0.22 * sin(uv.y * size.y * 3.14159);
    float rim = clamp(1.0 - 0.55 * pow(dot(c * 0.72, c * 0.72), 1.6), 0.0, 1.0);
    float flicker = 0.985 + 0.015 * sin(time * 50.0);
    fragColor = vec4(col * scan * rim * flicker, 1.0) * qt_Opacity;
}
