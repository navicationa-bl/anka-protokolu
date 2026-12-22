shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;
global uniform vec3 rim_col;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec3 tint : source_color = vec3(0.2,0.13,0.08);
uniform float rough = 0.62;
uniform float strand = 1.0;
uniform float alpha_boost = 1.35;
instance uniform float flash : hint_range(0,1), instance_index(0) = 0.0;
instance uniform float dissolve : hint_range(0,1), instance_index(1) = 0.0;
instance uniform vec3 fx_color : source_color, instance_index(2) = vec3(1.0,0.8,0.5);
float h(float p){ return fract(sin(p*127.1)*43758.5453); }
void fragment(){
	vec4 t=texture(albedo_tex,UV);
	float l=t.r*1.7;
	float s=mix(1.0,0.82+0.36*h(floor(UV.x*900.0)),strand*0.6);
	ALBEDO=clamp(tint*l*s,0.0,1.0);
	ROUGHNESS=max(rough,.5); SPECULAR=0.34*strand; ANISOTROPY=0.45*strand; ANISOTROPY_FLOW=vec2(0.0,1.0);
	if(dot(NORMAL,VIEW)<0.0) NORMAL=-NORMAL; // cards must face the viewer whatever their winding
	BACKLIGHT=tint*0.35*strand;
	vec3 upv=normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz); float nv=clamp(1.0-dot(NORMAL,VIEW),0.0,1.0); float rm=nv*nv*nv*smoothstep(-.55,.75,dot(NORMAL,upv)+NORMAL.x*.35);
	ALPHA=clamp(t.a*alpha_boost,0.0,1.0)*(1.0-dissolve);
	float f=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),4.0);
	EMISSION=fx_color*flash*(0.03+f*1.5)+rim_col*rm*(ALBEDO*1.6+.05)*strand*t.r;
}
