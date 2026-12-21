shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float normal_strength = 0.8;
uniform vec3 glow : source_color = vec3(0.0);
instance uniform float flash : hint_range(0,1), instance_index(0) = 0.0;
instance uniform float dissolve : hint_range(0,1), instance_index(1) = 0.0;
instance uniform vec3 fx_color : source_color, instance_index(2) = vec3(1.0,0.8,0.5);
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	vec3 a=texture(albedo_tex,UV).rgb;
	ALBEDO=a*tint;
	NORMAL_MAP=texture(normal_tex,UV).rgb; NORMAL_MAP_DEPTH=normal_strength;
	ROUGHNESS=texture(rough_tex,UV).r;
	SPECULAR=0.42;
	SSS_STRENGTH=0.22;
	float f=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),4.0);
	EMISSION=fx_color*flash*(0.25+f*1.6)+glow*f*2.0;
	if(dissolve>0.0){ float q=n(UV*90.0)*0.6+n(UV*25.0)*0.4; if(q<dissolve) discard; EMISSION+=fx_color*4.0*smoothstep(0.08,0.0,q-dissolve); }
}
