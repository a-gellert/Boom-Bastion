#version 140

in mediump vec2 var_uv;
in mediump vec4 var_tint;

out vec4 out_fragColor;

void main()
{
    float d = length(var_uv);
    out_fragColor = vec4(var_tint.rgb, var_tint.a * smoothstep(1.0, 0.45, d));
}
