shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 glow : source_color = vec3(0.0);
instance uniform float dissolve : hint_range(0,1), instance_index(1) = 0.0;
void fragment(){
	vec3 a=texture(albedo_tex,UV).rgb;
	ALBEDO=a*0.92; ROUGHNESS=0.08; SPECULAR=0.6; CLEARCOAT=1.0; CLEARCOAT_ROUGHNESS=0.02;
	EMISSION=a*0.05+glow*max(max(a.r,a.g),a.b);
	if(dissolve>0.5) discard;
}
