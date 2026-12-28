#version 140

// Lacquer with a painted sky in it. The surface comes in var_color.a: 0 glow, 1-2 paint, 3 glow of the team, 4 glass, 5 metal, 6 skin and rubber, 7 matt.
in mediump vec3 var_normal;
in highp vec3 var_view;
in mediump vec4 var_color;
in mediump vec4 var_tint;

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 sun_dir;
    mediump vec4 sun_color;
    mediump vec4 sky_top;
    mediump vec4 sky_mid;
    mediump vec4 back;
    mediump vec4 amb_sky;    // w: a lamp by the camera
    mediump vec4 amb_ground;
    mediump vec4 sky_b;
};

void main()
{
    float code = floor(var_color.a + 0.5);
    vec3 base = var_color.rgb;
    vec3 col;
    vec3 n = normalize(var_normal);
    vec3 v = normalize(var_view);
    if (dot(n, v) < 0.0) n = -n;
    float nv = max(dot(n, v), 0.0);
    if (code < 0.5) {
        col = base * (1.05 + 0.20 * nv);
    } else if (code == 3.0) {
        // a crystal with light inside: the faces differ, the edges and the thin ends burn
        float up = dot(n, normalize(vec3(-0.35, 0.55, 0.75)));
        float e = 1.0 - nv;
        vec3 hot = mix(base, vec3(1.0), 0.62);
        vec3 half_ = normalize(sun_dir.xyz + v);
        col = base * (0.58 + 0.52 * smoothstep(-0.4, 1.0, up)) + hot * (e * e * 0.42 + pow(max(dot(n, half_), 0.0), 24.0) * 0.55);
    } else {
        float nl = dot(n, sun_dir.xyz);
        float lit = smoothstep(-0.25, 0.85, nl);
        vec3 amb = mix(amb_ground.rgb, amb_sky.rgb, n.y * 0.5 + 0.5);
        vec3 light = var_tint.rgb;
        vec3 diff = base * light * (amb * 0.72 + sun_color.rgb * lit * 0.80 + amb_sky.w * (0.30 + 0.70 * nv));
        float fr = 1.0 - nv;
        float f5 = fr * fr * fr;
        vec3 r = reflect(-v, n);
        // the painted sky: ground, a bright horizon, blue above
        vec3 hor = mix(vec3(1.0), sky_mid.rgb, 0.45);
        vec3 env = mix(amb_ground.rgb * 0.55, mix(hor, mix(sky_mid.rgb, sky_top.rgb, smoothstep(0.35, 0.95, r.y)), smoothstep(0.02, 0.45, r.y)), smoothstep(-0.10, 0.06, r.y));
        float sp = max(dot(r, sun_dir.xyz), 0.0);
        if (code < 3.5) col = diff + env * (0.08 + 0.50 * f5) + sun_color.rgb * light * (pow(sp, 160.0) * 1.5 + pow(sp, 18.0) * 0.16);
        else if (code < 4.5) col = mix(diff, env, 0.40 + 0.45 * f5) + sun_color.rgb * pow(sp, 120.0) * 1.5;
        else if (code < 5.5) col = base * light * (env * 0.95 + amb * 0.20 + amb_sky.w * 0.35) + base * sun_color.rgb * (pow(sp, 60.0) * 1.5 + lit * 0.18);
        else if (code < 6.5) col = diff + env * (0.03 + 0.24 * f5) + sun_color.rgb * light * pow(sp, 34.0) * 0.20;
        else col = diff;
        float edge = 1.0 - nv;
        col += mix(amb_sky.rgb, vec3(1.0), 0.3) * (edge * edge * edge * amb_sky.w * 0.8);
    }
    if (var_tint.a < 0.0) col = mix(col, sky_b.rgb, -var_tint.a); // far away: the colour of the air
    else col = mix(col, vec3(1.0), var_tint.a);
    out_fragColor = vec4(min(col, vec3(1.0)), 1.0);
}
