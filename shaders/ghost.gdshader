shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color; uniform vec3 core : source_color; uniform float k = 0.0;
void fragment(){ float f = pow(clamp(1.0-dot(NORMAL,VIEW),1e-4,1.0),1.8); float a = (1.0-k)*(1.0-k); ALBEDO = (tint*(.05+f*1.05)+core*f*f*.7)*a; ALPHA = a*(.04+f*.30); PREMUL_ALPHA_FACTOR = 1.0; }
