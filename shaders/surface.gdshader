shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// shared solid surface: PBR set + metre UVs + rain wetness + macro variation
global uniform float wetness; global uniform float damp;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.5;
uniform vec3 tint = vec3(1.0);
uniform float normal_strength = 1.0;
uniform float metal = -1.0;
uniform float rough_mul = 1.0;
uniform float macro = 0.25;
uniform float puddles = 0.0;
uniform bool world_uv = false;
uniform float paintmode = 0.0; // >0: tint is the final colour, texture only adds wear
instance uniform vec4 paint : source_color, instance_index(0) = vec4(1.0, 1.0, 1.0, 0.0);
varying vec3 wp; varying vec3 wn;
float h2(vec2 p){ vec3 q = fract(vec3(p.xyx)*.1031); q += dot(q, q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float vn(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX*NORMAL); if (world_uv) UV = wp.xz; }
void fragment(){
	vec2 uv = UV*scale; vec3 a = texture(albedo_tex, uv).rgb; vec3 o = texture(orm_tex, uv).rgb;
	float m1 = vn(wp.xz*.13 + wp.y*.17); a *= mix(1.0, .72 + .56*m1, macro);
	if (paintmode > 0.0) { float l = dot(a, vec3(.3333)); float av = dot(textureLod(albedo_tex, uv, 9.0).rgb, vec3(.3333)); a = tint*clamp(1.0 + (l/max(av,.01) - 1.0)*paintmode, .35, 1.6); a = mix(a, a*paint.rgb, paint.a); }
	else a *= mix(tint, tint*paint.rgb, paint.a);
	float up = clamp(wn.y, 0.0, 1.0); float r = clamp(o.g*rough_mul, .04, 1.0);
	float grime = (1.0 - smoothstep(0.0, 2.2, wp.y - floor(wp.y*0.0))) * 0.0;
	float wn_ = max(wetness, puddles > 0.0 ? damp*puddles : 0.0); float wet = wn_*(.35 + .65*up);
	float pud = puddles*smoothstep(.56, .68, vn(wp.xz*.22) + .25*vn(wp.xz*1.3) - .12)*up*smoothstep(.15, .7, wn_);
	a *= 1.0 - wet*.38 - grime; r = mix(r, r*.42, wet); r = mix(r, .03, pud); a = mix(a, a*.55, pud);
	ALBEDO = a; ROUGHNESS = r; METALLIC = metal >= 0.0 ? metal : o.b; AO = o.r; AO_LIGHT_AFFECT = .3; SPECULAR = mix(.45, .55, wet);
	NORMAL_MAP = texture(normal_tex, uv).xyz; NORMAL_MAP_DEPTH = normal_strength*(1.0 - pud);
}
