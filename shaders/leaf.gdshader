shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
global uniform float wind; global uniform float wetness;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform float cut = .38; uniform float sway = .05; uniform vec3 tint = vec3(1.0); uniform float crown = 0.0; // crown > 0: a tree of that height, shaded as one soft volume
varying vec3 wo; varying float ao; varying float dep;
void vertex(){ vec3 lp = VERTEX; wo = (MODEL_MATRIX*vec4(0,0,0,1)).xyz; vec3 w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float a = clamp(VERTEX.y*.12,0.0,1.5)*sway*wind; VERTEX += vec3(sin(TIME*1.4+w.x*.35+w.z*.2)*a + sin(TIME*4.7+w.y*1.7+w.x*2.0)*a*.35, sin(TIME*3.1+w.x*1.7)*a*.25, cos(TIME*1.1+w.z*.4)*a); ao = clamp(length(NORMAL), 0.0, 1.0); dep = 1.0;
	if (crown > 0.0) { vec3 c = lp - vec3(0.0, crown*.52, 0.0); float rr = length(c*vec3(1.0,.9,1.0))/(crown*.42); dep = smoothstep(.15, 1.0, rr)*.62 + .38*smoothstep(-.5, .7, c.y/(crown*.42)); NORMAL = normalize(mix(NORMAL, normalize(c + vec3(0.0, crown*.10, 0.0)), .72)); } }
void fragment(){
	vec4 c = texture(tex, UV); float cl = fract(sin(dot(floor(UV*vec2(5.0)),vec2(41.3,17.9)))*2731.3); float v = fract(sin(dot(floor(wo.xz),vec2(12.98,78.23)))*43758.5); 
	ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = cut; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = UV*vec2(textureSize(tex,0));
	vec3 g = c.rgb*tint*mix(vec3(.82,.9,.75), vec3(1.12,1.05,.92), v)*(.86+.28*cl); ALBEDO = mix(g*vec3(.30,.40,.42), g*1.12, dep); AO = mix(.35, 1.0, dep); AO_LIGHT_AFFECT = .55; ROUGHNESS = .72 - wetness*.35; SPECULAR = .25; if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(NORMAL); BACKLIGHT = c.rgb*tint*vec3(.95,.85,.35)*dep;
}
