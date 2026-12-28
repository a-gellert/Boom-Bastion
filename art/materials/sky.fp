#version 140

// Colours come with the theme (src/data/themes_db.lua): sky_a the top, sky_b the horizon, sky_c the depth, the sun. tint.x: width / height of the screen, tint.y: where the horizon is, tint.z: stars, tint.w: aurora.
in highp vec2 var_uv;
in mediump vec4 var_tint;
out vec4 out_fragColor;

uniform fs_uniforms
{
    highp vec4 time;
    mediump vec4 sky_a;
    mediump vec4 sky_b;
    mediump vec4 sky_c;
    mediump vec4 sun_disc; // rgb, w: size
    mediump vec4 sun_at;   // xy on the screen 0..1, z: rays
};

highp float hash(highp vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(highp vec2 p)
{
    highp vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void main()
{
    float y = var_uv.y;
    float h = var_tint.y;
    vec2 p = vec2((var_uv.x - sun_at.x) * var_tint.x, y - sun_at.y);
    float d = length(p);
    // three steps of blue instead of two: the middle keeps its colour
    float k = clamp((y - h) / (1.0 - h), 0.0, 1.0);
    vec3 mid = mix(sky_a.rgb, sky_b.rgb, 0.46);
    mid += (mid - vec3(dot(mid, vec3(0.333)))) * 0.22;
    vec3 c = k < 0.42 ? mix(sky_b.rgb, mid, smoothstep(0.0, 0.42, k)) : mix(mid, sky_a.rgb, smoothstep(0.42, 1.05, k));
    if (y < h) c = mix(sky_b.rgb, sky_c.rgb, smoothstep(h, h - 0.30, y));
    // the air glows at the horizon, more on the side of the sun
    float band = exp(-abs(y - h) * 7.0);
    c += sun_disc.rgb * band * (0.05 + 0.16 * exp(-abs(p.x) * 1.5));
    // the sun: a hot middle, a soft edge, a wide light around
    float s = sun_disc.w;
    vec2 q = p / max(d, 0.001); // a circle through the noise has no seam
    float ray = noise(q * 3.1 + vec2(20.0 + time.x * 0.020, 7.0)) * 0.6 + noise(q * 7.3 + vec2(50.0, 31.0 - time.x * 0.035)) * 0.4;
    float wide = exp(-d * 2.4) * 0.30 + exp(-d * 7.0) * 0.30;
    c += sun_disc.rgb * wide * (0.72 + 0.56 * ray * sun_at.z);
    c += sun_disc.rgb * smoothstep(0.45, 0.95, ray) * exp(-d * 2.0) * 0.13 * sun_at.z;
    c = mix(c, min(sun_disc.rgb * 1.12 + 0.10, vec3(1.0)), smoothstep(s * 1.12, s * 0.80, d));
    if (var_tint.z > 0.0) {
        vec2 g = vec2(var_uv.x * var_tint.x, y) * 30.0;
        vec2 i = floor(g), f = fract(g) - 0.5;
        float r = hash(i + 0.5);
        vec2 o = (vec2(hash(i + 3.1), hash(i + 7.7)) - 0.5) * 0.7;
        float q2 = length(f - o);
        float z = smoothstep(0.70, 1.0, r);
        c += vec3(1.0, 0.95, 0.88) * step(0.70, r) * (smoothstep(0.055 + 0.05 * z, 0.0, q2) + z * 0.25 * smoothstep(0.35, 0.0, q2)) * (0.55 + 0.45 * sin(time.x * (1.0 + r * 2.0) + r * 40.0)) * var_tint.z * smoothstep(h, h + 0.35, y);
    }
    if (var_tint.w > 0.0) { // curtains of light in the cold and in the night
        float x = var_uv.x * var_tint.x;
        float w = noise(vec2(x * 1.3 + time.x * 0.03, 1.0)) * 0.22 + 0.60;
        float e = (y - w) * 3.4;
        float v = smoothstep(-0.04, 0.05, e) * exp(-max(e, 0.0) * 2.6);
        float f = 0.45 + 0.55 * noise(vec2(x * 9.0 + time.x * 0.12, y * 0.8));
        c += mix(vec3(0.20, 1.0, 0.72), vec3(0.62, 0.40, 1.0), clamp(e * 1.1, 0.0, 1.0)) * v * f * var_tint.w;
    }
    c += (hash(gl_FragCoord.xy + fract(time.x)) - 0.5) / 160.0; // no steps in the gradient
    out_fragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
