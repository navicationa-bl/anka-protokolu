shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
global uniform float wind; global uniform float wetness;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform float cut = .38; uniform float sway = .05; uniform vec3 tint = vec3(1.0);
varying vec3 wo; varying float ao;
void vertex(){ wo = (MODEL_MATRIX*vec4(0,0,0,1)).xyz; vec3 w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float a = clamp(VERTEX.y*.12,0.0,1.5)*sway*wind; VERTEX += vec3(sin(TIME*1.4+w.x*.35+w.z*.2)*a + sin(TIME*4.7+w.y*1.7+w.x*2.0)*a*.35, sin(TIME*3.1+w.x*1.7)*a*.25, cos(TIME*1.1+w.z*.4)*a); ao = clamp(length(NORMAL), 0.0, 1.0); }
void fragment(){
	vec4 c = texture(tex, UV); float v = fract(sin(dot(floor(wo.xz),vec2(12.98,78.23)))*43758.5); 
	ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = cut; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = UV*vec2(textureSize(tex,0));
	ALBEDO = c.rgb*tint*mix(vec3(.82,.9,.75), vec3(1.12,1.05,.92), v); ROUGHNESS = .72 - wetness*.35; SPECULAR = .25; NORMAL = normalize(FRONT_FACING ? NORMAL : NORMAL); BACKLIGHT = c.rgb*tint*.55;
}
