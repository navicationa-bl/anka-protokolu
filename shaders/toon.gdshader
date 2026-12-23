shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled, depth_prepass_alpha, ambient_light_disabled;
// Anime skin/cloth/hair: two-tone ramp with tinted shade, sky-lit rim, hair ring, metal from a mask.
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mask : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float hair_amt = 0.0; uniform float glow = 2.2; instance uniform float dissolve = 0.0; instance uniform vec4 flash : source_color = vec4(0.0);
global uniform vec3 rim_col; global uniform vec3 char_amb; global uniform sampler2D light_map : filter_linear_mipmap, repeat_disable; varying vec3 lampc;
varying vec3 shade_c; varying float is_skin; varying float eye;
void vertex() { eye = COLOR.b; vec3 o = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 l = textureLod(light_map, o.xz/1280.0+.5, 1.0).rgb; lampc = l*l*8.0*step(o.y, 200.0); }
void fragment() {
	vec4 a = texture(alb, UV); vec3 m = texture(mask, UV).rgb;
	ALPHA = a.a; ALPHA_SCISSOR_THRESHOLD = .5;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = n;
	float fr = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0); vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	is_skin = m.b; a.rgb *= mix(vec3(1.0), vec3(1.0, .945, .905), is_skin); float L = dot(a.rgb, vec3(.3, .59, .11));
	shade_c = mix(mix(vec3(.50, .47, .62), vec3(.36, .33, .46), smoothstep(.1, .7, L)) , vec3(.90, .60, .56), is_skin); shade_c = mix(shade_c, vec3(1.0), eye);
	ALBEDO = mix(a.rgb * (FRONT_FACING || eye > .1 ? 1.0 : .42), flash.rgb, max(flash.a, 0.0)); METALLIC = m.r * .85; ROUGHNESS = mix(.8, .32, m.r); SPECULAR = mix(.15, .5, m.r);
	vec3 vup = normalize(up - VIEW * dot(up, VIEW)); float h = dot(n, vup); float ring = exp(-pow((h - .42) / .10, 2.0)) * hair_amt * step(m.b, .5) * (1.0 - eye) * step(m.r, .3);
	float rim = smoothstep(.58, .86, fr) * .55 * (.30 + .65 * clamp(dot(n, up) * .6 + .5, 0.0, 1.0)) * (1.0 - eye) * float(FRONT_FACING);
	EMISSION = a.rgb * mix(mix(char_amb, vec3(dot(char_amb, vec3(.333))), .35 * is_skin) * (.86 + .14 * dot(n, up)), vec3(.62), eye * .6) * (1.0 - max(flash.a, 0.0)) + a.rgb * m.g * glow + rim_col * rim * (a.rgb * .8 + .25) * mix(.8, .30, is_skin) + a.rgb * ring * rim_col * .9 + flash.rgb * max(flash.a, 0.0) + a.rgb * min(lampc, vec3(1.6)) * mix(vec3(.34), shade_c * .42, .5) * (.75 + .35 * dot(n, up));
	AO = 1.0;
	if (flash.a < 0.0) { float g = pow(L, .8); float e2 = pow(fr, 2.2); vec3 wp = (INV_VIEW_MATRIX*vec4(VERTEX,1.0)).xyz; float sh = pow(.5+.5*sin(dot(wp, vec3(3.1,5.3,2.3))*2.2-TIME*2.4), 14.0); ALBEDO = vec3(0.0); METALLIC = 0.0;
		EMISSION = mix(vec3(.020,.006,.034), flash.rgb*.40, g*g) + flash.rgb*e2*1.5 + vec3(1.0,.8,.95)*pow(fr,6.0)*1.2 + mix(flash.rgb,vec3(1.0),.5)*sh*.16*(.3+g) + a.rgb*eye*.5;
	}
}
void light() {
	vec3 lc = mix(vec3(dot(LIGHT_COLOR, vec3(.3, .55, .15))), LIGHT_COLOR, mix(.62, .42, is_skin)); // coloured lamps tint skin only gently
	float d = dot(NORMAL, LIGHT) * .5 + .5; float soft = mix(.055, .10, is_skin); float s = smoothstep(.50 - soft, .50 + soft, d);
	if (LIGHT_IS_DIRECTIONAL) { float sh = min(s, mix(smoothstep(.15, .75, ATTENUATION), 1.0, step(.9, is_skin))); DIFFUSE_LIGHT += mix(shade_c, vec3(1.0), sh) * lc * .20; }
	else { DIFFUSE_LIGHT += mix(shade_c * .35, vec3(1.0), s) * lc * ATTENUATION * .22; }
	vec3 h = normalize(LIGHT + VIEW); float sp = pow(max(dot(NORMAL, h), 0.0), mix(24.0, 70.0, METALLIC)); SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(.25, .75, sp) * METALLIC * .8;
}
