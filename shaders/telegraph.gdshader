shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
uniform float k = 0.0;
void fragment(){ float e = smoothstep(.94,.985,UV.y); float f = step(UV.y, k); ALBEDO = mix(vec3(1.0,.16,.05), vec3(1.0,.75,.3), step(.97,k))*2.0; ALPHA = clamp(.10 + f*.20 + e*.75, 0.0, 1.0)*smoothstep(0.0,.12,k); }
