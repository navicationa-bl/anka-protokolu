shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
void fragment(){ float e = abs(UV.x-.5)*2.0; float q = smoothstep(.12,.0,e); float b = sin((UV.y*46.0 + e*9.0))*.5+.5; vec3 c = mix(vec3(1.0,.22,.03), vec3(1.0,.72,.28), UV.y); ALBEDO = c*(1.1 + q*2.2 + b*.35); ALPHA = (.30 + .5*q + .2*b)*(1.0-pow(e,3.0)*.6)*smoothstep(0.0,.12,UV.y); }
