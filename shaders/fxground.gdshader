shader_type spatial;
// Flat ground mark: shock ring, sigil or crack. k is its age.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_disable; uniform vec3 deep : source_color; uniform vec3 tint : source_color; uniform vec3 core : source_color;
uniform float k = 0.0; uniform int mode = 0; uniform float gain = 1.6;
void fragment(){
	vec2 p = UV*2.0-1.0; float r = length(p); vec4 m; vec3 c; float a;
	if (mode == 0) { m = texture(tex, UV); a = smoothstep(k*.95, k*.95+.3, m.a)*(1.0-smoothstep(.7,1.0,k)); c = mix(tint, core*1.4, m.r*(1.0-k))*a*gain; ALPHA = a*.35; }
	else if (mode == 1) { float s = sin(k*2.2), o = cos(k*2.2); m = texture(tex, mat2(vec2(o,s),vec2(-s,o))*p*.5+.5); float on = smoothstep(.0,.16,k-r*.12)*(1.0-smoothstep(.72,1.0,k)); a = m.a*on; c = mix(tint, core*1.3, m.r)*a*gain; ALPHA = a*.25; }
	else { m = texture(tex, UV); float grow = smoothstep(r-.05, r+.12, clamp(k*14.0,0.0,1.1)); float hot = (1.0-smoothstep(.12,.62,k)); a = m.a*grow*(1.0-smoothstep(.66,1.0,k)); c = (mix(tint, core*1.5, hot*m.r)*(m.r*1.6+m.g*.7)*hot*gain)*grow; ALPHA = a*.82; }
	ALBEDO = c; PREMUL_ALPHA_FACTOR = 1.0;
}
