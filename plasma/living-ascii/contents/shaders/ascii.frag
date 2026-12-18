// The converter of logo-convert, on the GPU: every character cell samples the centre
// pixel of its part of the photo, turns its brightness into a character of the ramp
// (with the same contrast), and draws that character from the glyph atlas in the
// pixel's colour. Two pictures (A on screen, B coming) for the transitions.
//
// Compile after a change:  plasma/build-shader.sh
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 viewSize;      // item size in pixels
    float dpr;          // device pixels per item pixel
    float nglyph;       // characters in the ramp
    float contrast;
    float brightness;
    float time;         // seconds
    // picture A (on screen) and B (coming): area on screen, photo size, columns, rows
    vec4 areaA; vec4 dimsA;
    vec4 areaB; vec4 dimsB;
    float hasA; float hasB;
    vec4 palA0; vec4 palA1; vec4 palA2; float midA;
    vec4 palB0; vec4 palB1; vec4 palB2; float midB;
    // transition: 0 none, 1 morph, 2 type-in, 3 focus, 4 fade
    float trans; float prog; float colourVer;
    // colours: 0 original, 1 palette, 2 monochrome, 3 duotone, 4 white, 5 boosted
    float modeA; float modeB; float forcePal;      // each picture its own (it keeps its look)
    // palette cycling: each picture cycles its own colours (A and B)
    float cycleOnA; float cycleOnB; float phCycle;   // phCycle: turns of the cycle so far
    vec4 cycA0; vec4 cycA1; vec4 cycA2;
    vec4 cycB0; vec4 cycB1; vec4 cycB2;
    // the colour settings before the last change, faded out while glide goes 0 -> 1
    float glide; float oldMode; float oldCycleOn;
    vec4 oldA0; vec4 oldA1; vec4 oldA2;
    vec4 oldB0; vec4 oldB1; vec4 oldB2;
    vec4 oldPalA0; vec4 oldPalA1; vec4 oldPalA2;     // the picture's colours before (main / spread)
    vec4 oldPalB0; vec4 oldPalB1; vec4 oldPalB2;
    float csweep;
    // reactions
    // (levels 0-1 or strengths, eased; ph*: phases in turns, they run on when a period changes)
    float shimmer; float sweep; float phSweep; float dim;
    // drift: how much the view zooms (0: off) and the seconds of one slow sway
    float drift; float phDrift;
    // ripple: on, seconds between two
    float ripple; float nRipple; float ageRipple;   // which ripple, how old (s)
    // decay: on, seconds between two; crt: strength (0: off)
    float decay; float nDecay; float ageDecay; float decayLife; float crt;
    // sunlight: strength (0: off), where the sun is over the picture (0-1, may be
    // outside), and how high it is (0 at night, 1 at noon)
    float light; float lightX; float lightY; float lightUp;
    // music pulse (0-1 now), mouse lens (on, where, how big), dust (on, its 3 characters)
    float pulse;
    float lens; vec2 lensAt; float lensR;
    float dust; vec4 dustIdx;
    // dust through the picture: characters darker than this (luma 0-255) count as
    // background (0: none)
    float throughA; float throughB;   // dust through the picture: the level of each (luma)
    // fireflies: how many (0: off)
    float fireflies; float fliesIn;   // fliesIn: how far they have come (0-1, they fade in and out)
    // dark edges: the dark that reaches the border (edge maps) is background under this
    // level (luma 0-255; 0: off), for A and B (has: a map exists)
    float edgeLevelA; float edgeLevelB; float hasEdgeA; float hasEdgeB;
    // A's look changed alone: the levels it had, and how far it went to the new (0-1)
    float edgeFromA; float throughFromA; float lookK;
    // pointer trail: on, seconds it lasts, its last 16 places (2 a vec4) and when (4 a vec4)
    float trailOn; float trailLife;
    vec4 trail0; vec4 trail1; vec4 trail2; vec4 trail3; vec4 trail4; vec4 trail5; vec4 trail6; vec4 trail7;
    vec4 trailT0; vec4 trailT1; vec4 trailT2; vec4 trailT3;
    // an animated GIF: its frames in a grid (columns, rows) and the frame shown (column,
    // row); a still photo is a grid of one: (1, 1, 0, 0)
    vec4 frameA; vec4 frameB;
};
layout(binding = 1) uniform sampler2D atlas;
layout(binding = 2) uniform sampler2D photoA;
layout(binding = 3) uniform sampler2D photoB;
layout(binding = 4) uniform sampler2D edgeA;
layout(binding = 5) uniform sampler2D edgeB;

float hash(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)) * 255.0; }
float d2(vec3 a, vec3 b) { vec3 d = a - b; return dot(d, d); }

// which cell of a picture this pixel is in
bool cellAt(vec2 p, vec4 area, vec4 dims, out vec2 cell, out vec2 local, out vec2 csize) {
    csize = area.zw / dims.zw;
    vec2 q = (p - area.xy) / csize;
    cell = floor(q);
    local = q - cell;
    return q.x >= 0.0 && q.y >= 0.0 && q.x < dims.z && q.y < dims.w;
}

// the centre pixel of the cell, exactly as render() picks it. With drift, the photo
// slides and zooms slowly under the cells (the frame stays put), so the characters
// keep being made again from slightly different pixels
vec3 pixelOf(sampler2D photo, vec4 dims, vec4 frame, vec2 cell) {
    vec2 uv = (cell + 0.5) / dims.zw;
    if (drift > 0.0) {
        float a = phDrift * 6.2831853;
        float z = 1.0 + drift * (0.5 - 0.5 * cos(a * 0.61));
        float room = (1.0 - 1.0 / z) * 0.5;              // how far it can move, still inside
        uv = 0.5 + (uv - 0.5) / z + room * vec2(sin(a), sin(a * 0.73 + 1.3));
    }
    vec2 px = clamp(floor(uv * dims.xy), vec2(0.0), dims.xy - 1.0);
    // the pixel in the frame's own square of the grid (whole pixels: no bleeding)
    return texture(photo, (frame.zw * dims.xy + px + 0.5) / (max(frame.xy, vec2(1.0)) * dims.xy)).rgb;
}

// decay: now and then a few patches of characters crumble into lighter ones, stay
// almost empty for a moment, and build up again; each character at its own time
float decayIndex(float idx, vec2 centre, vec4 area, vec2 cell) {
    if (decay <= 0.001 || idx < 0.5) return idx;
    float n = nDecay;
    float age = ageDecay;
    float life = decayLife;
    if (age > life) return idx;
    float x = age / life;
    float depth = smoothstep(0.0, 0.4, x) * (1.0 - smoothstep(0.6, 1.0, x)) * decay;
    float size = length(area.zw);
    float k = 0.0;
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 from = area.xy + area.zw * vec2(0.15 + 0.7 * hash(vec2(n, 3.1 + fi)), 0.15 + 0.7 * hash(vec2(n, 9.7 + fi)));
        float r = size * 0.07 * (0.7 + 0.6 * hash(vec2(n, fi + 0.5)));
        float d = length(centre - from) / r;
        if (d < 1.0)
            k = max(k, clamp((depth - (hash(cell + fi * 7.3) * 0.5 + d * 0.5)) * 3.0, 0.0, 1.0));
    }
    return floor(idx * (1.0 - k) + 0.5);
}

// sunlight: the side the sun is on gets denser characters, the other side lighter ones
// (the colours stay the picture's); returns how lit this cell is, for its brightness
float lightAt(vec2 centre, vec4 area) {
    if (light <= 0.0 || lightUp <= 0.0) return 0.0;
    vec2 n = (centre - area.xy) / area.zw;
    float f = 1.0 - smoothstep(0.0, 1.4, length(n - vec2(lightX, lightY)));
    return light * lightUp * (f * 2.4 - 0.9);
}
float litIndex(float idx, float l) {
    if (l == 0.0 || idx < 0.5) return idx;
    return clamp(idx + floor(l * 3.0 + 0.5), 1.0, nglyph - 1.0);
}

// ripple: now and then a slow ring spreads from a point of the picture; the characters
// it passes step along the ramp and settle back
float rippleIndex(float idx, vec2 centre, vec4 area) {
    if (ripple <= 0.001 || idx < 0.5) return idx;
    float n = nRipple;
    float age = ageRipple;
    float life = 7.0;
    if (age > life) return idx;
    vec2 from = area.xy + area.zw * vec2(0.2 + 0.6 * hash(vec2(n, 1.3)), 0.2 + 0.6 * hash(vec2(n, 7.1)));
    float size = length(area.zw);
    float d = length(centre - from) - age * size * 0.11;
    float band = size * 0.035;
    float w = exp(-d * d / (band * band)) * (1.0 - age / life) * smoothstep(0.0, 0.6, age) * ripple;
    return clamp(idx + floor(4.0 * w * sin(d / band * 2.2) + 0.5), 1.0, nglyph - 1.0);
}

float rampIndex(vec3 c) {
    float l = clamp((luma(c) - 128.0) * contrast + 128.0 + brightness, 0.0, 255.0);
    return floor(l * (nglyph - 1.0) / 255.0 + 0.5);
}

float glyph(float idx, vec2 local, vec2 csize) {
    if (idx < 0.5) return 0.0;
    vec2 uv = vec2((idx + local.x) / nglyph, local.y);
    vec2 px = csize * dpr;
    return textureGrad(atlas, uv, vec2(1.0 / (nglyph * px.x), 0.0), vec2(0.0, 1.0 / px.y)).a;
}

vec3 boosted(vec3 c) {
    float mx = max(max(c.r, c.g), max(c.b, 0.004)), mn = min(min(c.r, c.g), c.b);
    vec3 r = mn + (c - mn) * 1.6;
    float k = 1.0 / max(max(r.r, r.g), max(r.b, 0.004));
    return min(vec3(1.0), r * min(k, 1.2 / mx));
}

vec3 palColour(float k, vec3 p0, vec3 p1, vec3 p2) { return k < 0.5 ? p0 : k < 1.5 ? p1 : p2; }

// fireflies: each wanders slowly over the whole screen on its own curves and blinks
// now and then (x, y in pixels, glow 0-1)
vec3 fly(float i) {
    float s1 = hash(vec2(i, 1.3)), s2 = hash(vec2(i, 2.7)), s3 = hash(vec2(i, 4.1)), s4 = hash(vec2(i, 6.3));
    vec2 q = vec2(0.5 + 0.46 * sin(time * (0.021 + 0.02 * s1) + s2 * 6.283) * cos(time * (0.013 + 0.012 * s3) + s4 * 6.283),
                  0.5 + 0.42 * sin(time * (0.017 + 0.016 * s3) + s1 * 6.283) + 0.04 * sin(time * (0.09 + 0.05 * s2) + s3 * 9.0));
    float b = 0.5 + 0.5 * sin(time * (0.25 + 0.3 * s4) + s2 * 20.0);
    return vec3(q * viewSize, 0.15 + 0.85 * b * b);
}
vec2 trailPoint(float i) {
    float j = floor(i / 2.0);
    vec4 v = j < 0.5 ? trail0 : j < 1.5 ? trail1 : j < 2.5 ? trail2 : j < 3.5 ? trail3 : j < 4.5 ? trail4 : j < 5.5 ? trail5 : j < 6.5 ? trail6 : trail7;
    return mod(i, 2.0) < 0.5 ? v.xy : v.zw;
}
float trailTime(float i) {
    float j = floor(i / 4.0), m = mod(i, 4.0);
    vec4 v = j < 0.5 ? trailT0 : j < 1.5 ? trailT1 : j < 2.5 ? trailT2 : trailT3;
    return m < 0.5 ? v.x : m < 1.5 ? v.y : m < 2.5 ? v.z : v.w;
}
// dust, fireflies and the trail: their own grid, fixed on the screen (not the picture's),
// so they go on where they are when the picture changes
vec2 fxCell() { float h = max(viewSize.y / 36.0, 8.0); return vec2(h * 0.55, h); }
// their colours: the picture's, turning into the next one's during a transition
vec3 fxColour(float k) {
    vec3 a = palColour(k, palA0.rgb, palA1.rgb, palA2.rgb);
    if (trans > 0.5 && hasB > 0.5) a = mix(a, palColour(k, palB0.rgb, palB1.rgb, palB2.rgb), smoothstep(0.0, 1.0, prog));
    return a;
}
float flyRadius() { return max(viewSize.y * 0.075, 50.0); }
// how much the fireflies light this point (0-1)
float flyLight(vec2 at) {
    float l = 0.0, r = flyRadius();
    for (float i = 0.0; i < 12.0; i += 1.0) {
        if (i >= ceil(fireflies)) break;
        vec3 f = fly(i);
        float k = smoothstep(r, 0.0, length(at - f.xy));
        l += f.z * k * k * clamp(fireflies - i, 0.0, 1.0);  // soft to the edge (the last one: its part)
    }
    return min(l, 1.0) * fliesIn;
}

float nearestK(vec3 c, vec3 p0, vec3 p1, vec3 p2) {
    float k = d2(c, p1) < d2(c, p0) ? 1.0 : 0.0;
    return d2(c, p2) < d2(c, palColour(k, p0, p1, p2)) ? 2.0 : k;
}

// the colour of a character in a colour mode (cyc*: the colours cycled, if cycling)
vec3 modeColourWith(float mode, float cycleOn, vec3 cy0, vec3 cy1, vec3 cy2,
                    vec3 c, float idx, vec2 p, vec4 area, vec3 p0, vec3 p1, vec3 p2, float mid) {
    if (csweep > 0.001) {                             // (on the screen: it goes on across pictures)
        float ph = fract(phSweep) * 1.6 - 0.3;
        vec2 n = p / viewSize;
        if (abs(n.x * 0.7 + n.y * 0.3 - ph) < 0.09 && csweep > 0.999) return c;
    }
    float m = forcePal > 0.5 ? 1.0 : mode;
    // cycling goes through 3 colours: in a mode without a palette (original, white,
    // boosted) it takes the nearest of them, as the palette mode does
    if (cycleOn > 0.5 && (m < 0.5 || m > 3.5)) m = 1.0;
    if (m < 0.5) return c;
    if (m > 3.5 && m < 4.5) return vec3(1.0);
    if (m > 4.5) return boosted(c);
    float k;
    if (m < 1.5) {                                    // nearest of the 3 colours
        k = nearestK(c, p0, p1, p2);
    } else if (m < 2.5) {                             // the main colour
        k = 0.0;
    } else {                                          // darkest or brightest colour
        float l0 = luma(p0), l1 = luma(p1), l2 = luma(p2);
        float dk = l0 <= l1 && l0 <= l2 ? 0.0 : l1 <= l2 ? 1.0 : 2.0;
        float br = l0 >= l1 && l0 >= l2 ? 0.0 : l1 >= l2 ? 1.0 : 2.0;
        k = luma(c) < mid ? dk : br;
    }
    if (cycleOn > 0.5) {
        // each colour holds, then glides into the next (no jump, even when two of
        // the colours are close and the third is far)
        float ph = phCycle + idx / nglyph * 2.999;
        float s = floor(ph);
        float f = smoothstep(0.45, 1.0, fract(ph));
        return mix(palColour(mod(k + s, 3.0), cy0, cy1, cy2), palColour(mod(k + s + 1.0, 3.0), cy0, cy1, cy2), f);
    }
    return palColour(k, p0, p1, p2);
}

// colour sweep while it comes or goes: the band shows the photo's colours, partly
vec3 csweepMix(vec3 now, vec3 c, vec2 p) {
    if (csweep <= 0.001 || csweep > 0.999) return now;
    float ph = fract(phSweep) * 1.6 - 0.3;
    vec2 n = p / viewSize;
    return abs(n.x * 0.7 + n.y * 0.3 - ph) < 0.09 ? mix(now, c, csweep) : now;
}
// with the current settings, mixed with the previous ones just after a change
vec3 colourA(vec3 c, float idx, vec2 p) {
    vec3 now = csweepMix(modeColourWith(modeA, cycleOnA, cycA0.rgb, cycA1.rgb, cycA2.rgb, c, idx, p, areaA, palA0.rgb, palA1.rgb, palA2.rgb, midA), c, p);
    if (glide >= 1.0) return now;
    vec3 before = modeColourWith(oldMode, oldCycleOn, oldA0.rgb, oldA1.rgb, oldA2.rgb, c, idx, p, areaA, oldPalA0.rgb, oldPalA1.rgb, oldPalA2.rgb, midA);
    return mix(before, now, glide);
}
vec3 colourB(vec3 c, float idx, vec2 p) {
    return csweepMix(modeColourWith(modeB, cycleOnB, cycB0.rgb, cycB1.rgb, cycB2.rgb, c, idx, p, areaB, palB0.rgb, palB1.rgb, palB2.rgb, midB), c, p);   // (it came with its own)
}

// shimmer: now and then a character steps a little along the ramp
float shimmerIndex(float idx, vec2 cell, out float glow) {
    glow = 0.0;
    if (shimmer <= 0.0 || idx < 0.5) return idx;
    float slot = floor(time * 6.0 + hash(cell) * 6.0);
    if (hash(cell + slot * 0.731) >= shimmer) return idx;
    glow = 0.25;
    float step = (hash(cell * 1.7 + slot) < 0.5 ? -1.0 : 1.0) * (1.0 + floor(hash(cell + slot * 3.1) * 3.0));
    return clamp(idx + step, 1.0, nglyph - 1.0);
}

void main() {
    vec2 p = qt_TexCoord0 * viewSize;
    vec3 outc = vec3(0.0);
    vec2 cell, local, cs;

    // ---- picture A (on screen) ----
    bool drawA = hasA > 0.5 && !(trans == 3.0 && prog >= 0.6);
    // type-in: the old picture stays until the cursor reaches it (no jump in shape):
    // a point is typed over once the cursor passed its place in the new picture's grid
    if (drawA && trans == 2.0 && hasB > 0.5) {
        float typeEnd = colourVer > 0.5 ? 0.55 : 0.97;
        vec2 g = floor((p - areaB.xy) / (areaB.zw / dimsB.zw));
        float row = clamp(g.y, 0.0, dimsB.w - 1.0);
        float i = row * dimsB.z + (g.y < 0.0 ? 0.0 : g.y >= dimsB.w ? dimsB.z - 1.0 : clamp(g.x, 0.0, dimsB.z - 1.0));
        if (i <= floor(prog / typeEnd * dimsB.z * dimsB.w)) drawA = false;
    }
    // mouse lens: twice as many characters near the pointer
    vec4 dA = dimsA;
    if (lens > 0.001 && length(p - lensAt) < lensR * lens) dA.zw *= 2.0;
    if (drawA && cellAt(p, areaA, dA, cell, local, cs)) {
        vec3 c = pixelOf(photoA, dA, frameA, cell);
        float idx = rampIndex(c), glow;
        vec3 col = colourA(c, idx, p);
        float lit = lightAt(areaA.xy + (cell + 0.5) * cs, areaA);
        idx = litIndex(idx, lit);
        col *= 1.0 + lit * 0.4;
        if (pulse > 0.0 && idx > 0.5) { idx = min(idx + floor(pulse * 3.0 + 0.5), nglyph - 1.0); col *= 1.0 + pulse * 0.35; }
        float k = trans == 3.0 ? 1.0 - smoothstep(0.4, 0.6, prog) : 1.0;
        float fl = fireflies > 0.5 ? flyLight(areaA.xy + (cell + 0.5) * cs) : 0.0;
        if (fl > 0.01) {                                   // a firefly near: the characters light up
            idx = min(idx + floor(fl * 3.0 + hash(cell + 4.4)), nglyph - 1.0);   // each its own threshold: one by one
            col = col * (1.0 + fl * 0.8) + vec3(0.22, 0.2, 0.12) * fl;
        }
        if (trans == 1.0) {                                // morph: down the ramp to a space
            float u = clamp((prog - hash(cell) * 0.4) / 0.6, 0.0, 1.0);
            if (colourVer > 0.5 && u > 0.25)               // colour version: through the 3 colours
                col = palColour(nearestK(c, palA0.rgb, palA1.rgb, palA2.rgb), palA0.rgb, palA1.rgb, palA2.rgb);
            idx = floor(idx * (1.0 - min(1.0, u * 2.0)) + 0.5);
        } else if (trans == 4.0) {
            k = 1.0 - prog;
        } else {
            idx = rippleIndex(idx, areaA.xy + (cell + 0.5) * cs, areaA);
            idx = decayIndex(idx, areaA.xy + (cell + 0.5) * cs, areaA, cell);
            idx = shimmerIndex(idx, cell, glow);
            col = mix(col, vec3(1.0), glow);
        }
        // dark enough: background for the dust (unless a firefly lights it); a dark edge:
        // background. With the look before and now, mixed while it glides from one to the other
        float em = hasEdgeA > 0.5 ? texture(edgeA, (cell + 0.5) / dA.zw).r * 255.0 : 999.0;
        float goneNow = (luma(c) < throughA && fl < 0.05) || em < edgeLevelA ? 1.0 : 0.0;
        float goneBefore = (luma(c) < throughFromA && fl < 0.05) || em < edgeFromA ? 1.0 : 0.0;
        k *= 1.0 - mix(goneBefore, goneNow, lookK);
        outc += col * glyph(idx, local, cs) * k;
    }

    // ---- picture B (coming) ----
    bool drawB = hasB > 0.5 && trans > 0.5 && !(trans == 3.0 && prog <= 0.4);
    if (drawB && cellAt(p, areaB, dimsB, cell, local, cs)) {
        vec3 c = pixelOf(photoB, dimsB, frameB, cell);
        float idx = rampIndex(c);
        vec3 col = colourB(c, idx, p);
        float lit = lightAt(areaB.xy + (cell + 0.5) * cs, areaB);
        idx = litIndex(idx, lit);
        col *= 1.0 + lit * 0.4;
        if (pulse > 0.0 && idx > 0.5) { idx = min(idx + floor(pulse * 3.0 + 0.5), nglyph - 1.0); col *= 1.0 + pulse * 0.35; }
        float k = trans == 3.0 ? smoothstep(0.4, 0.6, prog) : 1.0;
        if (trans == 1.0) {                                // morph: up the ramp from a space
            float u = clamp((prog - hash(cell + 17.0) * 0.4) / 0.6, 0.0, 1.0);
            if (colourVer > 0.5 && u < 0.75)
                col = palColour(nearestK(c, palB0.rgb, palB1.rgb, palB2.rgb), palB0.rgb, palB1.rgb, palB2.rgb);
            idx = floor(idx * max(0.0, u * 2.0 - 1.0) + 0.5);
        } else if (trans == 2.0) {                         // type-in, behind a cursor block
            float typeEnd = colourVer > 0.5 ? 0.55 : 0.97;
            float at = prog / typeEnd * dimsB.z * dimsB.w;
            float i = cell.y * dimsB.z + cell.x;
            if (i > floor(at)) idx = 0.0;
            if (i == floor(at) && prog < typeEnd) { outc = vec3(1.0); }
            if (colourVer > 0.5 && prog < typeEnd + (1.0 - typeEnd) * cell.y / dimsB.w) col = vec3(1.0);
        } else if (trans == 4.0) {
            k = prog;
        }
        if (luma(c) < throughB) k = 0.0;   // dark enough: background for the dust
        if (edgeLevelB > 0.0 && hasEdgeB > 0.5 && texture(edgeB, (cell + 0.5) / dimsB.zw).r * 255.0 < edgeLevelB) k = 0.0;
        outc += col * glyph(idx, local, cs) * k;
    }

    // dust: a few faint characters drifting up through the black, in the picture's colours
    if (dust > 0.001 && hasA > 0.5 && max(max(outc.r, outc.g), outc.b) < 0.03) {   // dust: 0-1, it fades in and out
        vec2 cs0 = fxCell();
        vec2 g = p / cs0;
        float col = floor(g.x);
        if (hash(vec2(col, 3.3)) < 0.22) {
            float rows = viewSize.y / cs0.y;
            float v = 0.25 + 0.6 * hash(vec2(col, 5.1));                    // cells a second
            float gy = p.y / cs0.y;
            float r = floor(mod(hash(vec2(col, 7.7)) * rows * 2.0 - time * v, rows * 1.4));
            if (floor(gy) == r) {
                float which = floor(hash(vec2(col, floor(time * 0.4 + hash(vec2(col, 1.1)) * 9.0))) * 3.0);
                float gi = which < 0.5 ? dustIdx.x : which < 1.5 ? dustIdx.y : dustIdx.z;
                float tw = 0.5 + 0.25 * sin(time * (1.5 + hash(vec2(col, 2.2)) * 2.0) + col);
                vec3 dc = fxColour(floor(hash(vec2(col, 9.9)) * 3.0));
                outc += dc * tw * dust * glyph(gi, vec2(fract(g.x), fract(gy)), cs0);
            }
        }
    }

    // fireflies: a bright character with a soft glow around it, in the picture's colours
    if (fireflies > 0.5 && hasA > 0.5) {
        vec2 cs0 = fxCell();
        vec2 g = p / cs0;
        float r = flyRadius();
        for (float i = 0.0; i < 12.0; i += 1.0) {
            if (i >= ceil(fireflies)) break;
            vec3 f = fly(i);
            f.z *= clamp(fireflies - i, 0.0, 1.0);
            vec3 fc = mix(fxColour(mod(i, 3.0)), vec3(1.0, 0.93, 0.7), 0.45);
            float d = length(p - f.xy);
            outc += fc * f.z * 0.10 * fliesIn * exp(-d * d / (r * r * 0.08));           // the glow
            if (floor(g) == floor(f.xy / cs0))                               // the light itself
                outc = max(outc, fc * (0.35 + 0.65 * f.z) * fliesIn * glyph(dustIdx.z, fract(g), cs0));
        }
    }

    // pointer trail: each place the pointer passed scatters 3 characters that float up
    // and apart, fading, like dust it stirred (over the picture too)
    if (trailOn > 0.001 && hasA > 0.5) {
        vec2 cs0 = fxCell();
        vec2 g = p / cs0, gc = floor(g);
        for (float i = 0.0; i < 16.0; i += 1.0) {
            float t0 = trailTime(i), age = time - t0;
            if (age < 0.0 || age > trailLife) continue;
            vec2 P = trailPoint(i);
            float fade = (1.0 - age / trailLife) * sqrt(trailOn);
            for (float k = 0.0; k < 3.0; k += 1.0) {
                vec2 sd = vec2(t0 * 7.13 + k * 3.7, i * 1.31 + k);
                vec2 dir = vec2(hash(sd) - 0.5, -0.3 - hash(sd + 1.9) * 0.7);
                vec2 at = P + dir * (16.0 + 50.0 * hash(sd + 3.3)) * age;
                if (floor(at / cs0) == gc) {
                    float which = floor(hash(sd + 5.5) * 3.0);
                    float gi = which < 0.5 ? dustIdx.x : which < 1.5 ? dustIdx.y : dustIdx.z;
                    vec3 tc = mix(fxColour(mod(k + i, 3.0)), vec3(1.0), 0.3);
                    outc = max(outc, tc * fade * fade * 1.1 * glyph(gi, fract(g), cs0));
                }
            }
        }
    }

    // light sweep: a band that lights the characters up toward white
    if (sweep > 0.001 && hasA > 0.5) {                 // (on the screen: it goes on across pictures)
        float ph = fract(phSweep) * 1.6 - 0.3;
        vec2 n = p / viewSize;
        float b = smoothstep(0.12, 0.0, abs(n.x * 0.7 + n.y * 0.3 - ph)) * sweep;
        outc = mix(outc, vec3(1.0) * max(max(outc.r, outc.g), outc.b), b * 0.6) * (1.0 + b * 0.5);
    }

    // crt: a soft band rolling down the screen, fine scanlines, a slight flicker
    if (crt > 0.0) {
        float y = qt_TexCoord0.y;
        float at = mod(time / 9.0, 1.4) - 0.2;
        float band = exp(-pow((y - at) / 0.05, 2.0));
        float lines = 0.5 + 0.5 * cos(p.y * dpr * 3.14159 * 2.0 / 3.0);
        float flicker = hash(vec2(floor(time * 20.0), 1.7));
        outc *= (1.0 + crt * 0.45 * band) * (1.0 - crt * 0.18 * lines) * (1.0 - crt * 0.04 * flicker);
    }

    vec3 fin = min(outc * dim, vec3(1.0));
    fragColor = vec4(fin, 1.0) * qt_Opacity;
}
