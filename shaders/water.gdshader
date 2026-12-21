shader_type spatial;
render_mode depth_draw_always, cull_disabled, specular_schlick_ggx;
global uniform float wetness; global uniform float wind;
uniform sampler2D nm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform bool simple = false; uniform vec3 deep : source_color = vec3(.008,.045,.062); uniform vec3 shallow : source_color = vec3(.05,.26,.26);
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float d = distance(wp, CAMERA_POSITION_WORLD); float k = 1.0 - smoothstep(60.0, 260.0, d); float t = TIME; VERTEX.y += k*(sin(wp.x*.18+t*1.1)*.12 + sin(wp.z*.23+t*1.4+wp.x*.07)*.10 + sin((wp.x+wp.z)*.41-t*1.9)*.05); }
void fragment(){
	float t = TIME*.035; float dist = length(VERTEX);
	vec3 n = texture(nm, wp.xz*.045+vec2(t,t*.6)).xyz + texture(nm, wp.xz*.11-vec2(t*1.3,t*.4)).xyz + texture(nm, wp.xz*.011+vec2(-t*.3,t*.2)).xyz*1.4 - vec3(1.7); n = normalize(vec3(n.xy*mix(.55,.22,smoothstep(20.0,400.0,dist)), 1.0));
	vec3 vn = normalize((VIEW_MATRIX*vec4(n.x, n.z, n.y, 0.0)).xyz); NORMAL = vn; float fr = pow(1.0-clamp(dot(vn,VIEW),0.0,1.0), 4.0);
	vec3 col = deep; float foam = 0.0; float a = .96;
	if (!simple) {
		float z = texture(depth_tex, SCREEN_UV).r; vec4 p = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0, z, 1.0); float th = max(0.0, VERTEX.z - p.z/p.w);
		vec2 ru = SCREEN_UV + n.xy*.035*clamp(th*.4,0.0,1.0)/max(1.0,dist*.06); float z2 = texture(depth_tex, ru).r; vec4 p2 = INV_PROJECTION_MATRIX*vec4(ru*2.0-1.0, z2, 1.0); if (p2.z/p2.w > VERTEX.z) ru = SCREEN_UV; 
		vec3 bg = textureLod(screen, ru, 0.0).rgb; float ab = exp(-th*.32); col = mix(deep, shallow, exp(-th*.12)); EMISSION = bg*ab*(1.0-fr); foam = (1.0-smoothstep(0.0,1.1,th))*smoothstep(.35,.75, .5+.5*sin(th*7.0-TIME*2.0+n.x*9.0)+n.y*.8); ALBEDO = col*(1.0-ab) + vec3(foam*.7); a = 1.0;
	} else { ALBEDO = mix(deep, shallow, .12); a = .94; }
	ALPHA = a; ROUGHNESS = .06 + foam*.5 + smoothstep(100.0,900.0,dist)*.12; METALLIC = 0.0; SPECULAR = .6;
}
