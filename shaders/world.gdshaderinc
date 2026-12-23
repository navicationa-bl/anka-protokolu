// shared helpers of every static world surface
global uniform sampler2D light_map : filter_linear_mipmap, repeat_disable; // baked lamp and crystal light seen from above, sqrt/8
global uniform vec4 mood; // rgb: ash colour, a: amount of settled ash
vec3 lamp_light(vec2 xz){ vec3 l = texture(light_map, xz/1280.0+.5).rgb; return l*l*8.0; }
vec3 bump(vec3 n_view, vec3 view_pos, vec2 uv, vec2 nxy, float k){ // tangent frame from screen derivatives: no tangents in the vertex data
	vec3 dp1 = dFdx(view_pos), dp2 = dFdy(view_pos); vec2 du1 = dFdx(uv), du2 = dFdy(uv);
	vec3 p1 = cross(dp2, n_view), p2 = cross(n_view, dp1); vec3 t = p1*du1.x + p2*du2.x; vec3 b = p1*du1.y + p2*du2.y; float m = inversesqrt(max(max(dot(t,t), dot(b,b)), 1e-12));
	vec2 q = (nxy*2.0-1.0)*k; return normalize(n_view*sqrt(max(1.0-dot(q,q), .05)) + (t*m)*q.x - (b*m)*q.y); }
