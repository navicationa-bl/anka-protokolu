shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled, ambient_light_disabled;
uniform sampler2D alb : source_color, filter_linear_mipmap, repeat_disable; uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable; global uniform vec3 rim_col; global uniform vec3 char_amb; instance uniform float dissolve = 0.0; instance uniform vec4 flash : source_color = vec4(0.0);
varying float lay;
void vertex() { lay = COLOR.g; }
void fragment() {
	float n = texture(noise_t, UV2).r; float cl = texture(noise_t, UV2 * .23).r; float t = lay * (1.0 - .35 * cl);
	if (lay > .01 && n < t * .92 + .06) discard;
	vec3 a = texture(alb, UV).rgb; float ao = mix(.42, 1.12, pow(lay, .8)); float fa = max(flash.a, 0.0); ALBEDO = mix(a * ao * (.86 + .28 * cl), flash.rgb, fa); ROUGHNESS = .9; SPECULAR = .1;
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; EMISSION = ALBEDO * char_amb * (1.0 - fa) + rim_col * pow(fr, 2.4) * lay * (a * .9 + .16) * (.4 + .6 * clamp(dot(NORMAL, up) * .6 + .5, 0.0, 1.0)) + flash.rgb * fa;
	if (flash.a < 0.0) { float g = dot(a, vec3(.3,.59,.11)); ALBEDO = vec3(0.0); EMISSION = mix(vec3(.020,.006,.034), flash.rgb*.45, g*g*ao) + flash.rgb*pow(fr, 2.2)*lay*1.1; }
}
void light() { vec3 lc = mix(vec3(dot(LIGHT_COLOR, vec3(.3, .55, .15))), LIGHT_COLOR, .62); float d = dot(NORMAL, LIGHT) * .5 + .5; float s = smoothstep(.36, .66, d); float at = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION; float sh = LIGHT_IS_DIRECTIONAL ? min(s, smoothstep(.1, .8, ATTENUATION)) : s; DIFFUSE_LIGHT += mix(vec3(.46, .42, .56), vec3(1.0), sh) * lc * at * .20; }
