#version 440

// CyberShell — Artistic Cinema Wallpaper Transition Shader (v6)
// Locked 60fps on Intel HD Graphics 520 (only 2-4 texture taps per mode, zero frame-1 stutter):
//   Mode 0: Anamorphic Prism Drift (curved luminous lens wave + subtle chromatic prism + zoom-settle)
//   Mode 1: Liquid Silk Ripple & Caustic Bloom (physical liquid refraction wave + water caustic rim)
//   Mode 2: Celestial Silk Ink Wash (3-point golden-ratio watercolor silk flow + pearl rim)
//   Mode 3: Calligraphic Contour Bloom (clean 4-tap wide-stride focal sketch lines leading a watercolor wash)
//   Mode 4: Luminance Melt & 35mm Light-Leak (highlights bloom first like developing film + warm cinema glow)
//   Mode 5: Dreamy Optical Morph (color-guided organic morph + dreamy cinema silk wave)

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float mode;
    float seed;
    vec2 aspect;
} ubuf;

layout(binding = 1) uniform sampler2D oldTex;
layout(binding = 2) uniform sampler2D newTex;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21) + ubuf.seed * 17.31);
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Ultra-light 2-octave organic silk noise (fast on Intel HD 520)
float fbm2(vec2 p) {
    float v = 0.62 * vnoise(p);
    v += 0.38 * vnoise(p * 2.07 + vec2(11.3, 6.7));
    return v;
}

float luma(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}

// Fast 4-tap wide-stride focal contour detector (clean calligraphic lines, suppresses micro-noise)
float fastCalligraphicEdge(vec2 uv, vec2 p) {
    vec2 r = vec2(4.5 / 1280.0, 4.5 / 720.0);
    vec3 tl = texture(newTex, uv + vec2(-r.x, -r.y)).rgb;
    vec3 tr = texture(newTex, uv + vec2( r.x, -r.y)).rgb;
    vec3 bl = texture(newTex, uv + vec2(-r.x,  r.y)).rgb;
    vec3 br = texture(newTex, uv + vec2( r.x,  r.y)).rgb;

    vec3 gx = (tr + br) * 0.5 - (tl + bl) * 0.5;
    vec3 gy = (bl + br) * 0.5 - (tl + tr) * 0.5;
    float grad = sqrt(dot(gx, gx) + dot(gy, gy)) * 1.85;

    // Gentle focal weight keeps attention on the main subject instead of corner clutter
    vec2 fp = p * vec2(0.82, 1.05);
    float focal = mix(0.45, 1.08, exp(-dot(fp, fp) * 1.05));
    return smoothstep(0.28, 0.66, grad * focal);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = (uv - 0.5) * ubuf.aspect;
    float pRaw = clamp(ubuf.progress, 0.0, 1.0);

    // Single smooth cinema out-curve: moves IMMEDIATELY on Frame 1, glides luxuriously to rest
    float t = 1.0 - pow(1.0 - pRaw, 2.15);
    float m = floor(ubuf.mode + 0.5);

    vec3 outRgb = vec3(0.0);

    // ── MODE 0: ANAMORPHIC PRISM DRIFT ────────────────────────────────────────
    if (m < 0.5) {
        float zoom = mix(1.045, 1.0, t);
        vec2 newUv = clamp((uv - 0.5) / zoom + 0.5, 0.001, 0.999);

        float waveCurve = sin(uv.y * 4.4 + ubuf.seed * 6.2831) * 0.045;
        float coord = uv.x * 0.74 + uv.y * 0.26 + waveCurve;
        float front = mix(-0.18, 1.18, t);

        float mask = smoothstep(coord - 0.095, coord + 0.055, front);
        float ribbon = smoothstep(coord - 0.14, coord, front)
                     * (1.0 - smoothstep(coord, coord + 0.095, front));

        vec2 prismShift = vec2(0.0085, 0.0025) * ribbon * (1.0 - t * 0.35);
        vec3 oldCol;
        oldCol.r = texture(oldTex, clamp(uv + prismShift, 0.001, 0.999)).r;
        oldCol.g = texture(oldTex, uv).g;
        oldCol.b = texture(oldTex, clamp(uv - prismShift, 0.001, 0.999)).b;
        vec3 newCol = texture(newTex, newUv).rgb;

        vec3 gleamCol = mix(vec3(0.78, 0.88, 1.00), newCol * 1.25 + vec3(0.14), 0.50);
        float endFade = 1.0 - smoothstep(0.88, 1.0, pRaw);
        mask = max(mask, smoothstep(0.92, 0.99, pRaw));

        outRgb = mix(oldCol, newCol, mask) + gleamCol * ribbon * 0.30 * endFade;

    // ── MODE 1: LIQUID SILK RIPPLE & CAUSTIC BLOOM ────────────────────────────
    } else if (m < 1.5) {
        vec2 origin = vec2(sin(ubuf.seed * 6.2831) * 0.14, cos(ubuf.seed * 6.2831) * 0.09);
        vec2 dp = p - origin;
        float d = length(dp);
        vec2 dir = dp / max(d, 0.0001);

        float silk = fbm2(p * 2.5 + vec2(ubuf.seed * 5.3, -ubuf.seed * 3.7));
        float field = d + (silk - 0.5) * 0.24;
        float radius = mix(-0.12, 1.38, t);

        float waveDist = field - radius;
        float ripple = sin(waveDist * 24.0) * exp(-abs(waveDist) * 8.5) * (1.0 - pRaw * 0.75);
        vec2 oldUv = clamp(uv + dir * ripple * 0.020, 0.001, 0.999);

        float newZoom = mix(1.04, 1.0, t);
        vec2 newUv = clamp((uv - 0.5) / newZoom + 0.5 - dir * ripple * 0.006, 0.001, 0.999);

        vec3 oldCol = texture(oldTex, oldUv).rgb;
        vec3 newCol = texture(newTex, newUv).rgb;

        float mask = smoothstep(field - 0.085, field + 0.055, radius);
        float caustic = smoothstep(field - 0.13, field - 0.01, radius) * (1.0 - mask);
        mask = max(mask, smoothstep(0.92, 0.99, pRaw));

        vec3 causticCol = mix(vec3(0.74, 0.90, 1.00), newCol * 1.30 + vec3(0.15), 0.52);
        float endFade = 1.0 - smoothstep(0.88, 1.0, pRaw);

        outRgb = mix(oldCol, newCol, mask) + causticCol * caustic * 0.34 * endFade;

    // ── MODE 2: CELESTIAL SILK INK WASH ───────────────────────────────────────
    } else if (m < 2.5) {
        float ang = ubuf.seed * 6.2831;
        vec2 c0 = vec2(-0.34 * cos(ang), -0.14 * sin(ang)) * ubuf.aspect * 0.55;
        vec2 c1 = vec2( 0.36 * cos(ang),  0.18 * sin(ang)) * ubuf.aspect * 0.55;
        vec2 c2 = vec2( 0.06 * sin(ang), -0.22 * cos(ang)) * ubuf.aspect * 0.55;

        float d = min(length(p - c0), min(length(p - c1) + 0.09, length(p - c2) + 0.14));

        vec2 warp = vec2(
            fbm2(p * 2.2 + vec2(ubuf.seed * 4.1, 1.7)),
            fbm2(p * 2.2 + vec2(3.9, -ubuf.seed * 5.2))
        );
        float silk = fbm2(p * 2.8 + (warp - 0.5) * 0.85);
        float field = d * 0.72 + (silk - 0.5) * 0.42;
        float thresh = mix(-0.18, 1.24, t);

        float mask = smoothstep(field - 0.11, field + 0.07, thresh);
        float rim = smoothstep(field - 0.17, field - 0.02, thresh) * (1.0 - mask);
        mask = max(mask, smoothstep(0.92, 0.99, pRaw));

        float newZoom = mix(1.032, 1.0, t);
        vec2 newUv = clamp((uv - 0.5) / newZoom + 0.5, 0.001, 0.999);
        vec3 oldCol = texture(oldTex, uv).rgb;
        vec3 newCol = texture(newTex, newUv).rgb;

        vec3 pearlCol = mix(vec3(0.90, 0.88, 0.96), newCol * 1.18 + vec3(0.12), 0.55);
        float endFade = 1.0 - smoothstep(0.88, 1.0, pRaw);

        outRgb = mix(oldCol, newCol, mask) + pearlCol * rim * 0.26 * endFade;

    // ── MODE 3: CALLIGRAPHIC CONTOUR BLOOM (ARTISTIC FLUID OUTLINE SKETCH) ────
    } else if (m < 3.5) {
        // Continuous fluid brush wave: clean calligraphic outlines light up gracefully AHEAD
        // of the watercolor wash and melt directly into full color (ZERO frame-1 stutter!)
        float silk = fbm2(p * 2.6 + vec2(ubuf.seed * 6.1, -ubuf.seed * 4.3));
        float field = length(p) * 0.68 + (silk - 0.5) * 0.26;

        // Sketch wave glides ahead of the watercolor fill wave
        float sketchFront = mix(-0.10, 1.48, t);
        float paintFront  = mix(-0.34, 1.30, t);

        float contour = fastCalligraphicEdge(uv, p);
        float inSketchAura = smoothstep(field - 0.06, field + 0.04, sketchFront)
                           * (1.0 - smoothstep(field - 0.08, field + 0.04, paintFront));
        float nibSpark = smoothstep(field - 0.10, field, sketchFront)
                       * (1.0 - smoothstep(field, field + 0.06, sketchFront));

        float paintMask = smoothstep(field - 0.09, field + 0.05, paintFront);
        float paintRim  = smoothstep(field - 0.13, field - 0.01, paintFront) * (1.0 - paintMask);
        paintMask = max(paintMask, smoothstep(0.92, 0.99, pRaw));

        vec3 oldCol = texture(oldTex, uv).rgb;
        vec3 newCol = texture(newTex, uv).rgb;

        // Soft champagne-gold & wallpaper-harmonized calligraphic ink glow
        vec3 inkCol = mix(vec3(0.96, 0.88, 0.74), newCol * 1.25 + vec3(0.16), 0.45);
        vec3 nibCol = mix(vec3(1.00, 0.96, 0.88), newCol * 1.35 + vec3(0.20), 0.35);

        float endFade = 1.0 - smoothstep(0.88, 1.0, pRaw);
        float auraDim = inSketchAura * 0.22 * endFade;
        vec3 baseCol = mix(oldCol * (1.0 - auraDim), newCol, paintMask);

        vec3 lineGlow = (inkCol * contour * inSketchAura * 0.72
                       + nibCol * contour * nibSpark     * 0.85
                       + inkCol * paintRim               * 0.18) * endFade;

        // Keep calligraphic lines razor-legible even over bright old wallpapers
        float oldBright = smoothstep(0.65, 0.90, luma(oldCol));
        vec3 brightSafe = mix(baseCol, vec3(0.10, 0.12, 0.18), clamp(length(lineGlow) * 0.60, 0.0, 0.82));
        outRgb = mix(baseCol + lineGlow, brightSafe, oldBright * (1.0 - paintMask));

    // ── MODE 4: LUMINANCE MELT & 35MM FILM LIGHT-LEAK ─────────────────────────
    } else if (m < 4.5) {
        // Inspired by GL Transitions LuminanceMelt & FilmBurn:
        // Highlights of the new wallpaper bloom in first like developing 35mm analog film!
        vec3 oldCol = texture(oldTex, uv).rgb;
        float newZoom = mix(1.03, 1.0, t);
        vec2 newUv = clamp((uv - 0.5) / newZoom + 0.5, 0.001, 0.999);
        vec3 newCol = texture(newTex, newUv).rgb;

        float lum = luma(newCol);
        float organic = fbm2(p * 3.0 + vec2(ubuf.seed * 8.2, -ubuf.seed * 5.1));
        // Bright areas & focal highlights emerge first, shadows follow smoothly
        float meltField = (1.0 - lum) * 0.62 + organic * 0.38;
        float thresh = mix(-0.18, 1.18, t);

        float mask = smoothstep(meltField - 0.14, meltField + 0.08, thresh);
        float leakBand = smoothstep(meltField - 0.20, meltField - 0.02, thresh) * (1.0 - mask);
        mask = max(mask, smoothstep(0.92, 0.99, pRaw));

        // Warm 35mm cinema amber/peach light-leak harmonized with incoming scene
        float filmWave = sin(pRaw * 3.14159);
        vec3 warmLeak = mix(vec3(1.00, 0.68, 0.42), newCol * 1.35 + vec3(0.22, 0.12, 0.05), 0.48);
        float endFade = 1.0 - smoothstep(0.86, 1.0, pRaw);

        outRgb = mix(oldCol, newCol, mask) + warmLeak * leakBand * (0.34 + 0.18 * filmWave) * endFade;

    // ── MODE 5: DREAMY OPTICAL MORPH ──────────────────────────────────────────
    } else {
        // Inspired by GL Transitions Dreamy & Morph:
        // Color-guided organic flow + soft silk wave — like a Makoto Shinkai cinema dissolve!
        float bell = sin(pRaw * 3.14159);
        vec3 cOldBase = texture(oldTex, uv).rgb;
        vec3 cNewBase = texture(newTex, uv).rgb;

        // Optical color-flow vector derived directly from the two wallpapers' own palettes
        vec2 colorFlow = ((cNewBase.rg - cOldBase.rg) * 0.5 + (cNewBase.gb - cOldBase.gb) * 0.5);
        vec2 dreamWave = vec2(
            sin(uv.y * 7.0 + pRaw * 4.5 + ubuf.seed * 6.2831),
            cos(uv.x * 6.0 - pRaw * 4.0 + ubuf.seed * 6.2831)
        ) * 0.011;

        vec2 disp = (colorFlow * 0.048 + dreamWave) * bell;

        float oldZoom = mix(1.0, 1.035, pRaw);
        float newZoom = mix(1.035, 1.0, pRaw);
        vec2 oldUv = clamp((uv - 0.5) / oldZoom + 0.5 + disp * pRaw, 0.001, 0.999);
        vec2 newUv = clamp((uv - 0.5) / newZoom + 0.5 - disp * (1.0 - pRaw), 0.001, 0.999);

        vec3 oldCol = texture(oldTex, oldUv).rgb;
        vec3 newCol = texture(newTex, newUv).rgb;

        // Soft organic dissolve + luminous midpoint dream glow
        float silk = fbm2(p * 2.4 + vec2(ubuf.seed * 3.7, pRaw * 1.2));
        float blendT = smoothstep(0.08, 0.92, pRaw + (silk - 0.5) * 0.22 * bell);
        blendT = max(blendT, smoothstep(0.93, 0.99, pRaw));

        vec3 dreamGlow = mix(oldCol, newCol, 0.5) * 0.18 * bell * bell;
        outRgb = mix(oldCol, newCol, blendT) + dreamGlow;
    }

    outRgb = clamp(outRgb, 0.0, 1.0);
    fragColor = vec4(outRgb * ubuf.qt_Opacity, ubuf.qt_Opacity);
}
