shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform vec3 rim_col;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float desat = 0.0;
uniform float normal_strength = 1.0;
uniform float detail_strength = 0.0;
uniform float detail_scale = 14.0;
uniform float rough = 0.72;
uniform float metal = 0.0;
uniform bool cutout = false;
uniform vec3 glow : source_color = vec3(0.0);
instance uniform float flash : hint_range(0,1), instance_index(0) = 0.0;
instance uniform float dissolve : hint_range(0,1), instance_index(1) = 0.0;
instance uniform vec3 fx_color : source_color, instance_index(2) = vec3(1.0,0.8,0.5);
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	vec4 t=texture(albedo_tex,UV);
	if(cutout && t.a<0.45) discard;
	vec3 a=mix(t.rgb,vec3(dot(t.rgb,vec3(0.3,0.59,0.11))),desat)*tint;
	vec3 nm=texture(normal_tex,UV).rgb; vec3 dn=texture(detail_normal,UV*detail_scale).rgb;
	nm.xy=mix(vec2(0.5),nm.xy,normal_strength)+(dn.xy-0.5)*detail_strength;
	NORMAL_MAP=nm; NORMAL_MAP_DEPTH=1.0;
	float dr=texture(detail_rough,UV*detail_scale).r;
	ALBEDO=clamp(a*mix(1.0,0.75+dr*0.5,detail_strength),0.0,1.0);
	ALBEDO=ALBEDO/(1.0+max(0.0,max(ALBEDO.r,max(ALBEDO.g,ALBEDO.b))-.62)*.9); // white cloth keeps its folds
	ROUGHNESS=clamp(rough+(dr-0.5)*0.25*detail_strength,0.05,1.0);
	METALLIC=metal; SPECULAR=0.4;
	if(dot(NORMAL,VIEW)<0.0) NORMAL=-NORMAL;
	vec3 upv=normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz); float nv=clamp(1.0-dot(NORMAL,VIEW),0.0,1.0); float rm=nv*nv*nv*smoothstep(-.55,.75,dot(NORMAL,upv)+NORMAL.x*.35);
	float f=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),4.0);
	ALBEDO+=f*0.05*(1.0-metal);
	EMISSION=fx_color*flash*(0.03+f*1.5)+glow*f*2.0+rim_col*rm*(ALBEDO*.9+.05);
	if(dissolve>0.0){ float q=n(UV*90.0)*0.6+n(UV*25.0)*0.4; if(q<dissolve) discard; EMISSION+=fx_color*4.0*smoothstep(0.08,0.0,q-dissolve); }
}
