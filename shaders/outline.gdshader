shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform sampler2D alb : source_color, filter_linear_mipmap, repeat_disable; uniform float width = 1.0; global uniform vec3 rim_col;
void vertex() {
	vec4 c = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL); float px = 1.7 * width * COLOR.r * clamp(3.2 / c.w, .25, 1.6);
	c.xy += normalize((PROJECTION_MATRIX * vec4(n, 0.0)).xy + 1e-5) * px * c.w * 2.0 / VIEWPORT_SIZE * VIEWPORT_SIZE.y / 1080.0; c.z -= .0002 * c.w; POSITION = c;
}
void fragment() { vec4 a = texture(alb, UV); if (a.a < .5) discard; ALBEDO = a.rgb * a.rgb * .28 * (rim_col * .5 + .5); }
