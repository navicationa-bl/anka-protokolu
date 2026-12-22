shader_type spatial;
// Blade sweep. UV.x runs along the arc, UV.y from the inner to the cutting edge.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D sweep : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color; uniform vec3 tint : source_color; uniform vec3 core : source_color;
uniform float k = 0.0; uniform float dir = 1.0; uniform float seed = 0.0; uniform float gain = 1.5; uniform float dens = 1.0;
void fragment(){
	float vv = clamp(UV.y,1e-4,1.0); float u = dir > 0.0 ? UV.x : 1.0-UV.x; float v = vv; float head = 1.0-pow(1.0-clamp(k/.42,0.0,1.0),2.2); float t = head*1.12-u;
	float tail = smoothstep(1.05,.0,t+k*.35)*smoothstep(.0,.035,t); vec4 n = texture(sweep, vec2(u*.42-k*.55+seed, v*.62+seed)); vec4 q = texture(sweep, vec2(u*.9+k*.3, v*1.7+seed*2.0));
	float tp = smoothstep(.0,.34,t)*smoothstep(.0,.16,1.0-u)*smoothstep(.0,.10,u); float cut = 1.0-tp; float crescent = smoothstep(cut*.98, cut*.98+.10+.25*tp, v); // tapers to a point at both ends
	float body = tail*pow(v,1.25)*smoothstep(1.0,.985,v)*crescent; float er = pow(k,1.7)*1.05; float a = smoothstep(er*.75, er*.75+.24, body*(.38+.85*n.r))*(1.0-smoothstep(.78,1.0,k));
	float edge = smoothstep(.86,.97,v)*smoothstep(1.0,.985,v)*tail*smoothstep(.0,.1,tp)*(1.0-smoothstep(.35,.8,k)); float st = pow(q.r,3.0)*body*(1.0-smoothstep(.3,.85,k)); float lead = smoothstep(.16,.0,t)*smoothstep(.0,.02,t)*v*crescent*(1.0-smoothstep(.3,.5,k));
	vec3 c = mix(deep, tint, clamp(body*1.35+n.g*.25,0.0,1.0)); c = c*a*gain + core*(edge*2.6 + st*1.5 + lead*2.2);
	ALBEDO = clamp(c*dens, vec3(0.0), vec3(9.0)); ALPHA = clamp(a*.62+edge*.5,0.0,1.0)*dens; PREMUL_ALPHA_FACTOR = 1.0;
}
