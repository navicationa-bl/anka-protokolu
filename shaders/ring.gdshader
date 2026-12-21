shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 col : source_color; uniform float k = 0.0;
void fragment(){ float r = UV.y; float a = smoothstep(.55,.97,r)*smoothstep(1.0,.985,r) + .15*r; ALBEDO = mix(col.rgb, vec3(1.0), pow(r,14.0)*.6)*3.0; ALPHA = a*(1.0-k)*(1.0-k); }
