#version 140

in highp vec2 var_uv;
in mediump vec4 var_tint;
out vec4 out_fragColor;
uniform fs_uniforms
{
    highp vec4 time;
};

void main()
{
    float r = length(var_uv);
    float a = atan(var_uv.y, var_uv.x);
    float ray = smoothstep(-0.12, 0.12, sin(a * 9.0 + time.x * 0.22));
    vec3 c = mix(var_tint.rgb * 1.25, var_tint.rgb * 0.30, smoothstep(0.02, 0.62, r));
    c += var_tint.rgb * ray * 0.20 * smoothstep(0.75, 0.05, r);
    vec2 g = fract(var_uv * 22.0 + vec2(time.x * 0.10, time.x * 0.06)) - 0.5;
    c += var_tint.rgb * smoothstep(0.17, 0.13, length(g)) * 0.07;
    out_fragColor = vec4(min(c, vec3(1.0)), 1.0);
}
