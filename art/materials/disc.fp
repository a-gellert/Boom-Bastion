#version 140

// kinds: 0 lava, 1 spring, 2 mud, 3 whirl of sand, 4 black hole, 5 portal, 6 mark of a strike, 7 lane of danger, 8 belt,
// 9 ring of the one who shoots, 10 area, 11 wave, 12 light, 13 dot, 14 arrow, 15 burn on the floor, 16 beam, 17 solid ring, 18 crack
in highp vec2 var_uv;
in highp vec2 var_pos;
in mediump vec4 var_tint;
in highp vec4 var_anim;

out vec4 out_fragColor;

uniform fs_uniforms
{
    highp vec4 time;
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.30 + noise(p * 4.3 + 3.1) * 0.15; }

void main()
{
    int kind = int(var_anim.x + 0.5);
    highp float t = time.x;
    vec2 uv = var_uv;
    float r = length(uv);
    float a = atan(uv.y, uv.x);
    vec3 c = var_tint.rgb;
    float k = 0.0;    // how much is seen
    float solid = 1.0; // 0: light is added, 1: covers what is under it
    if (kind == 0) {
        vec2 p = var_pos * 1.1;
        float n = fbm(p + vec2(t * 0.16, -t * 0.12) + fbm(p * 1.3 - t * 0.10) * 1.2);
        float crust = smoothstep(0.42, 0.62, n);
        c = mix(vec3(1.0, 0.86, 0.32), vec3(1.0, 0.33, 0.05), smoothstep(0.22, 0.48, n));
        c = mix(c, vec3(0.36, 0.09, 0.07), crust * 0.82);
        c += vec3(0.35, 0.10, 0.0) * (0.5 + 0.5 * sin(t * 1.7)) * (1.0 - crust);
        float e = r + (noise(vec2(a * 3.0, 2.0)) - 0.5) * 0.10;
        c = mix(c, vec3(0.20, 0.07, 0.09), smoothstep(0.80, 0.93, e));
        k = smoothstep(1.0, 0.94, e);
    } else if (kind == 1) {
        vec2 p = var_pos * 1.4;
        float w = abs(sin(noise(p + t * 0.35) * 6.0 + noise(p * 1.7 - t * 0.3) * 5.0));
        c = mix(vec3(0.16, 0.72, 0.62), vec3(0.42, 0.98, 0.72), smoothstep(0.9, 0.0, r));
        c += vec3(0.55, 0.60, 0.45) * pow(1.0 - w, 5.0);
        float q = fract(r * 1.6 - t * 0.35);
        c += vec3(0.35, 0.45, 0.25) * smoothstep(0.0, 0.08, q) * smoothstep(0.24, 0.10, q) * (1.0 - r);
        k = smoothstep(1.0, 0.94, r) * 0.86;
        c = mix(vec3(0.92, 1.0, 0.86), c, smoothstep(1.0, 0.86, r));
    } else if (kind == 2) {
        float e = r + (noise(vec2(a * 2.0 + 5.0, var_anim.y)) - 0.5) * 0.16;
        vec2 p = var_pos * 1.2;
        float n = fbm(p + t * 0.05);
        c *= 0.78 + 0.40 * n;
        c += vec3(1.0, 0.95, 0.85) * smoothstep(0.62, 0.70, fbm(p * 0.9 + vec2(t * 0.06, 3.0))) * 0.30;
        for (int i = 0; i < 3; i++) {
            float f = float(i), q = fract(t * 0.32 + f * 0.37 + var_anim.y);
            vec2 b = vec2(sin(f * 2.4 + floor(t * 0.32 + f * 0.37 + var_anim.y) * 1.9), cos(f * 1.7 + floor(t * 0.32 + f * 0.37 + var_anim.y) * 2.3)) * 0.52;
            float d = length(uv - b);
            c += vec3(0.30) * smoothstep(0.03, 0.0, abs(d - q * 0.14)) * (1.0 - q);
        }
        c = mix(c, c * 0.62, smoothstep(0.80, 0.94, e));
        k = smoothstep(1.0, 0.92, e) * var_tint.a;
    } else if (kind == 3) {
        float s = sin(a * 5.0 + log(r + 0.06) * 7.5 + t * 2.4) * 0.5 + 0.5;
        float s2 = sin(a * 3.0 + log(r + 0.06) * 5.0 + t * 1.6 + 1.0) * 0.5 + 0.5;
        c = mix(c * 0.72, c * 1.18, s * 0.6 + s2 * 0.4);
        c = mix(vec3(0.24, 0.13, 0.07), c, smoothstep(0.04, 0.42, r));
        k = smoothstep(1.0, 0.70, r);
    } else if (kind == 4) {
        float s = sin(a * 3.0 + 5.0 / (r + 0.18) - t * 3.2) * 0.5 + 0.5;
        float n = fbm(vec2(a * 1.6 + 3.0 / (r + 0.2) - t * 1.2, r * 5.0));
        vec3 hot = mix(vec3(0.45, 0.20, 1.0), vec3(1.0, 0.62, 0.95), n);
        float ring = smoothstep(0.20, 0.27, r) * smoothstep(0.62, 0.26, r);
        c = hot * ring * (0.75 + 0.9 * s) + vec3(1.0, 0.86, 0.72) * smoothstep(0.035, 0.0, abs(r - 0.225)) * 1.3;
        float halo = smoothstep(1.0, 0.30, r);
        c += vec3(0.25, 0.10, 0.60) * halo * s * 0.55;
        k = max(smoothstep(0.27, 0.22, r), halo * 0.72);
    } else if (kind == 5) {
        float s = sin(a * 4.0 + log(r + 0.05) * 6.0 - t * 5.0) * 0.5 + 0.5;
        c = mix(c * 0.35, mix(c, vec3(1.0), 0.45), s * smoothstep(1.05, 0.2, r));
        c += vec3(0.8) * smoothstep(0.35, 0.0, r);
        k = smoothstep(1.0, 0.93, r);
    } else if (kind == 6) {
        float p = 0.5 + 0.5 * sin(t * 6.0);
        float dash = smoothstep(0.1, 0.2, abs(fract(a * 1.2732 + t * 0.25) - 0.5) * 2.0);
        k = smoothstep(0.05, 0.02, abs(r - 0.93)) * dash + smoothstep(0.93, 0.90, r) * (0.18 + 0.16 * p);
        float q = fract(-t * 0.9);
        k += smoothstep(0.05, 0.0, abs(r - q * 0.9)) * (1.0 - q) * 0.8;
        k = min(k, 1.0) * var_tint.a;
    } else if (kind == 7) {
        float x = uv.x * var_anim.z;
        float p = 0.5 + 0.5 * sin(t * 7.0);
        float ch = smoothstep(0.42, 0.50, abs(fract(x * 0.42 - abs(uv.y) * 0.35 - t * 0.9) - 0.5) * 2.0) - 0.0;
        float side = smoothstep(1.0, 0.94, abs(uv.y)) * smoothstep(1.0, 0.985, abs(uv.x));
        k = side * (0.10 + ch * (0.16 + 0.24 * p) + smoothstep(0.86, 0.90, abs(uv.y)) * 0.65) * var_tint.a;
    } else if (kind == 8) {
        float y = uv.y * var_anim.z;
        float ch = smoothstep(0.55, 0.62, abs(fract(y * 0.55 + abs(uv.x) * 0.42 + t * var_anim.w) - 0.5) * 2.0);
        float bar = smoothstep(0.90, 0.95, abs(fract(y * 1.65 + t * var_anim.w * 3.0) - 0.5) * 2.0);
        c = mix(vec3(0.20, 0.23, 0.30), vec3(0.12, 0.14, 0.20), bar);
        c = mix(c, var_tint.rgb, ch * smoothstep(0.80, 0.72, abs(uv.x)));
        c *= 0.72 + 0.28 * smoothstep(1.0, 0.75, abs(uv.x));
        k = 1.0;
    } else if (kind == 9) {
        float dash = smoothstep(0.16, 0.26, abs(fract(a * 0.95493 + t * 0.35) - 0.5) * 2.0);
        k = smoothstep(0.075, 0.035, abs(r - 0.86)) * dash + smoothstep(0.20, 0.0, abs(r - 0.80)) * 0.35;
        solid = 0.75;
        k *= var_tint.a;
    } else if (kind == 10) {
        k = (smoothstep(0.03, 0.010, abs(r - 0.965)) + smoothstep(0.96, 0.95, r) * (0.10 + 0.14 * r * r)) * var_tint.a;
    } else if (kind == 11) {
        float w = var_anim.w;
        k = smoothstep(1.0, 0.97, r) * smoothstep(1.0 - w, 1.0, r);
        k = (k + smoothstep(0.03, 0.0, abs(r - 0.965)) * 0.9) * var_tint.a;
        solid = 0.35;
    } else if (kind == 12) {
        k = pow(max(1.0 - r, 0.0), 2.0) * var_tint.a;
        solid = 0.0;
    } else if (kind == 13) {
        k = smoothstep(1.0, 0.82, r) * var_tint.a;
        c = mix(c * 0.25, c, smoothstep(0.86, 0.68, r));
    } else if (kind == 14) {
        float d = max(abs(uv.x) * 1.15 + uv.y * 0.72 - 0.62, -uv.y * 1.0 - 0.62);
        d = max(d, -(abs(uv.x) * 1.0 + uv.y * 0.55 + 0.30));
        k = smoothstep(0.10, 0.04, d) * var_tint.a;
        c = mix(c, c * 0.25, smoothstep(-0.08, -0.02, d));
    } else if (kind == 15) {
        float e = r + (fbm(vec2(a * 2.5, var_anim.y)) - 0.5) * 0.7;
        k = smoothstep(0.95, 0.35, e) * var_tint.a;
    } else if (kind == 16) {
        float n = fbm(vec2(uv.x * var_anim.z * 0.8 - t * 14.0, uv.y * 1.5 + var_anim.y));
        float w = abs(uv.y + (n - 0.5) * 0.7 * var_anim.w);
        k = smoothstep(0.75, 0.0, w);
        c = mix(c, vec3(1.0), smoothstep(0.30, 0.05, w) * 0.9);
        k *= smoothstep(1.0, 0.94, abs(uv.x)) * var_tint.a;
        solid = 0.25;
    } else if (kind == 17) {
        k = smoothstep(1.0, 0.96, r) * smoothstep(0.80, 0.85, r) * var_tint.a;
    } else if (kind == 18) {
        float n = abs(noise(vec2(a * 2.2 + var_anim.y, r * 1.5)) - 0.5);
        float ray = smoothstep(0.10, 0.02, abs(fract(a * 1.11408 + n * 0.8 + var_anim.y) - 0.5) * (0.35 + r)) * smoothstep(1.0, 0.45, r + n * 0.5);
        k = max(ray, smoothstep(0.24, 0.10, r)) * var_tint.a;
    }
    k = clamp(k, 0.0, 1.0);
    out_fragColor = vec4(c * k, k * solid);
}
