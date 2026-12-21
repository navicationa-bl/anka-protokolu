shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D spec_tex : hint_default_black, filter_linear_mipmap;
uniform bool cutout = false;
uniform float sss = 0.0;
instance uniform float flash : instance_index(0) = 0.0;
instance uniform float dissolve : instance_index(1) = 0.0;
instance uniform vec4 fx_color : source_color, instance_index(2) = vec4(1.0);
float h3(vec3 p){ p = fract(p*.3183099+.1); p *= 17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
varying vec3 op;
void vertex(){ op = VERTEX; }
void fragment(){
	vec4 a = texture(albedo_tex, UV);
	ALBEDO = a.rgb;
	if (cutout) { ALPHA = a.a; ALPHA_SCISSOR_THRESHOLD = 0.45; }
	NORMAL_MAP = texture(normal_tex, UV).xyz;
	float sp = texture(spec_tex, UV).r;
	ROUGHNESS = clamp(0.92 - sp * 0.55, 0.3, 1.0); SPECULAR = 0.4;
	SSS_STRENGTH = sss;
	EMISSION = fx_color.rgb * flash * 2.0;
	if (dissolve > 0.0) { float n = h3(floor(op*40.0)); if (n < dissolve) discard; EMISSION += fx_color.rgb * smoothstep(dissolve+.12, dissolve, n) * 6.0; }
}
