#version 140

in highp vec2 var_uv;
in mediump vec2 var_at;
in mediump vec2 var_scr;
in mediump vec4 var_tint;
in mediump vec4 var_wave;
out vec4 out_fragColor;

uniform mediump sampler2D sheet;

uniform fs_uniforms
{
    mediump vec4 cloud_lit;
    mediump vec4 cloud_dim;
    mediump vec4 sky_b;
    mediump vec4 sky_c;
    mediump vec4 sun_disc;
    mediump vec4 sun_at;
    mediump vec4 aspect;
};

void main()
{
    // the billows flow: the picture bends in slow waves, less at its borders, so that the neighbour on the sheet never shows
    vec2 q = var_at;
    float in_ = clamp(20.0 * q.x * (1.0 - q.x) * q.y * (1.0 - q.y), 0.0, 1.0);
    vec2 w = vec2(sin(q.y * 11.0 + var_wave.x) + 0.6 * sin(q.x * 19.0 - var_wave.y), sin(q.x * 13.0 + var_wave.z) + 0.6 * sin(q.y * 17.0 - var_wave.w));
    vec2 uv = var_uv + w * in_ * vec2(0.0030, 0.0021);
    float a = texture(sheet, uv + vec2(0.0, 0.5)).r * (1.0 + 0.10 * sin(q.x * 9.0 + q.y * 7.0 + var_wave.y));
    float l = texture(sheet, uv).r;
    float b = texture(sheet, uv + vec2(0.5, 0.0)).r;
    vec3 c = mix(cloud_dim.rgb, cloud_lit.rgb, l);
    // the edges in front of the sun burn, the belly takes the colour of the depth
    vec2 p = (var_scr - sun_at.xy) * vec2(aspect.x, 1.0);
    float near = exp(-length(p) * 2.6);
    c += sun_disc.rgb * (b * b * near * 0.75 + near * 0.06);
    c = mix(c, sky_c.rgb, smoothstep(0.42, 0.10, var_at.y) * 0.34);
    c = mix(c, sky_b.rgb, clamp(var_tint.y + (1.0 - var_at.y) * var_tint.y * 0.35, 0.0, 1.0));
    out_fragColor = vec4(min(c, vec3(1.0)), smoothstep(0.02, 0.96, a) * var_tint.z);
}
