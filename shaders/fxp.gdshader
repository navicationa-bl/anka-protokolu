shader_type spatial;
// Universal effect particle. Mask texture: R hot core, G shading, A coverage; four variants per sheet.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 deep : source_color; uniform vec3 tint : source_color; uniform vec3 core : source_color;
uniform float add = .6; uniform float gain = 1.6; uniform float cells = 2.0; uniform float erode = 1.0; uniform bool align = false; uniform float flicker = 0.0;
varying flat vec3 vd;
void vertex(){
	float r = fract(sin(float(INSTANCE_ID)*12.9898 + INSTANCE_CUSTOM.w*7.13)*43758.5453); vec2 cell = vec2(mod(floor(r*4.0), 2.0), floor(r*2.0));
	if (flicker > 0.0) { float q = floor(TIME*22.0) + r*31.0; r = fract(sin(q*78.233)*43758.5453); cell = vec2(mod(floor(r*4.0), 2.0), floor(r*2.0)); }
	UV = cells > 1.5 ? (UV + cell)*.5 : UV; vd = vec3(INSTANCE_CUSTOM.y, r, distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz));
	if (!align) {
		float s = sin(INSTANCE_CUSTOM.x), c = cos(INSTANCE_CUSTOM.x);
		mat4 w = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]) * mat4(vec4(c,-s,0,0), vec4(s,c,0,0), vec4(0,0,1,0), vec4(0,0,0,1));
		MODELVIEW_MATRIX = VIEW_MATRIX * w * mat4(vec4(length(MODEL_MATRIX[0].xyz),0,0,0), vec4(0,length(MODEL_MATRIX[1].xyz),0,0), vec4(0,0,length(MODEL_MATRIX[2].xyz),0), vec4(0,0,0,1));
	}
}
void fragment(){
	vec4 m = texture(tex, UV); float e = pow(clamp(vd.x,0.0,1.0)+1e-4, 1.6)*erode; float a = smoothstep(e*.9, e*.9+.22, m.a)*m.a*COLOR.a*smoothstep(.35, 1.4, vd.z);
	vec3 c = mix(deep, tint, m.g); c = mix(c, core*1.35, m.r*(1.0-vd.x*.55)); ALBEDO = clamp(c*COLOR.rgb*gain*a, vec3(0.0), vec3(9.0)); ALPHA = a*(1.0-add); PREMUL_ALPHA_FACTOR = 1.0;
}
