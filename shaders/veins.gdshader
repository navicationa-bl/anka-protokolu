shader_type spatial;
// Overlay for Echoes: burning cracks that crawl over the body and a hot silhouette.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
uniform vec3 tint : source_color = vec3(1.0,.3,.1); uniform vec3 core : source_color = vec3(1.0,.9,.8); uniform float scale = 9.0; uniform float power = 1.0;
instance uniform float flash : hint_range(0,1), instance_index(0) = 0.0; instance uniform float dissolve : hint_range(0,1), instance_index(1) = 0.0;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx)*.1031); q += dot(q, q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ VERTEX += NORMAL*.004; }
void fragment(){
	vec2 p = UV*scale; vec2 w = vec2(n(p*1.3), n(p*1.3+7.7))*1.4; float r = abs(n(p*1.6+w)*2.0-1.0); float r2 = abs(n(p*4.2+w*1.7+3.0)*2.0-1.0);
	float mask = smoothstep(.34,.66, n(p*.55+vec2(0.0,-TIME*.10))); float a = smoothstep(.10,.0,r)*mask + smoothstep(.07,.0,r2)*mask*.55; float hot = smoothstep(.035,.0,r)*mask;
	float fr = pow(clamp(1.0-dot(NORMAL,VIEW),1e-4,1.0), 3.0); float pulse = .75+.25*sin(TIME*2.6+UV.y*9.0);
	ALBEDO = (tint*(a*2.6*pulse + fr*.55) + core*hot*1.8*pulse + mix(tint,core,.6)*flash*fr*1.6)*power*(1.0-dissolve);
}
