shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
global uniform float wind; global uniform vec3 player_pos; global uniform float wetness;
uniform sampler2D hmap : filter_nearest, repeat_disable; uniform sampler2D splat : filter_linear, repeat_disable;
uniform vec2 origin; uniform float step_m = 2.0; uniform vec2 dim; uniform float span = 64.0; uniform vec4 parks[2];
varying float t; varying vec3 col; varying float vis;
float hs(vec2 p){ vec2 g=(p-origin)/step_m; vec2 i=floor(g), f=g-i; ivec2 a=ivec2(i); float x=texelFetch(hmap,a,0).r,y=texelFetch(hmap,a+ivec2(1,0),0).r,z=texelFetch(hmap,a+ivec2(0,1),0).r,w=texelFetch(hmap,a+ivec2(1,1),0).r; return mix(mix(x,y,f.x),mix(z,w,f.x),f.y); }
float h2(vec2 p){ vec3 q = fract(vec3(p.xyx)*.1031); q += dot(q, q.yzx+33.33); return fract((q.x+q.y)*q.z); }
void vertex(){
	vec2 b = MODEL_MATRIX[3].xz; vec2 c = CAMERA_POSITION_WORLD.xz; vec2 p = b + floor((c-b)/span+.5)*span; float r = h2(floor(p*3.0)); vec4 s = textureLod(splat, ((p-origin)/step_m+.5)/dim, 0.0);
	float y = hs(p); float dens = s.r; float dry = 0.0; if (s.b > .3) { dens = max(dens, step(.86, h2(floor(p*.25)))*.8); dry = 1.0 - s.r; }
	bool city = abs(p.x) < 352.0 && abs(p.y) < 352.0; if (city) { dens = 0.0; for (int i=0;i<2;i++) { vec4 k = parks[i]; vec2 q = abs(p-k.xy); if (max(q.x,q.y) < k.z && min(q.x,q.y) > 2.2 && length(p-k.xy) > 11.0) { dens = 1.0; y = k.w; } } }
	float d = distance(p, c); float fade = 1.0 - smoothstep(span*.36, span*.5, d); float keep = step(r, dens*1.05)*fade; vis = keep; t = UV.y;
	float hgt = (.55+.75*h2(p*1.7))*(dry > .5 ? .8 : 1.0)*(city ? .32 : 1.0)*keep; vec3 v = VERTEX; float a = r*6.283; v.xz = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*v.xz; v.xz *= .8+.6*r; v.y *= hgt;
	float w = sin(TIME*1.7 + p.x*.25 + p.y*.18) + .5*sin(TIME*3.9+p.x*1.3); v.xz += t*t*vec2(.14,.08)*w*wind*hgt; vec2 dp = p - player_pos.xz; float pd = length(dp); v.xz += normalize(dp+vec2(.001))*t*.35*(1.0-smoothstep(.2,.9,pd))*step(abs(player_pos.y-y),1.6);
	vec3 W = vec3(p.x, y, p.y) + v; if (keep < .01) W = vec3(0.0,-500.0,0.0); VERTEX = (inverse(MODEL_MATRIX)*vec4(W,1.0)).xyz; NORMAL = normalize(vec3(v.x*.3,1.0,v.z*.3));
	col = mix(mix(vec3(.045,.085,.018), vec3(.11,.13,.03), h2(floor(p*.4))), vec3(.24,.16,.07), dry)*(.9+.4*r);
}
void fragment(){ ALBEDO = col*mix(.45,1.35,t); ROUGHNESS = .8 - wetness*.3; SPECULAR = .2; BACKLIGHT = col*.6*t; if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(NORMAL); }
