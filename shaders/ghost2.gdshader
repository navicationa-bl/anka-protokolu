shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
instance uniform vec4 col : source_color = vec4(1.0,.5,.2,1.0); instance uniform float a = 1.0;
void fragment(){ float f = pow(clamp(1.0-dot(NORMAL,VIEW),1e-4,1.0),1.6); float k = a*a; ALBEDO = (col.rgb*(.10+f*1.3)+vec3(1.0)*f*f*f*.6)*k; ALPHA = k*(.08+f*.45); PREMUL_ALPHA_FACTOR = 1.0; }
