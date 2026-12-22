shader_type spatial;
render_mode diffuse_burley, cull_back;
global uniform float wetness;
uniform sampler2D hmap : filter_nearest, repeat_disable;
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray orm : filter_linear_mipmap, repeat_enable;
uniform vec2 origin; uniform float step_m = 2.0; uniform vec2 dim;
varying vec3 wp; varying vec3 wn;
float hh(ivec2 i){ return texelFetch(hmap, clamp(i, ivec2(0), ivec2(dim)-1), 0).r; }
float h2(vec2 p){ vec3 q = fract(vec3(p.xyx)*.1031); q += dot(q, q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float vn(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
void vertex(){
	wp = (MODEL_MATRIX*vec4(VERTEX.x,0.0,VERTEX.z,1.0)).xyz; ivec2 i = ivec2(round((wp.xz-origin)/step_m));
	float h = hh(i); wn = normalize(vec3(hh(i-ivec2(1,0))-hh(i+ivec2(1,0)), 2.0*step_m, hh(i-ivec2(0,1))-hh(i+ivec2(0,1))));
	wp.y = h - UV2.x*6.0; VERTEX.y = wp.y; NORMAL = wn;
}
void lay(float l, vec2 uv, float far, inout vec3 a, inout vec3 n, inout float r, float w){
	if (w < .02) return;
	vec3 u = vec3(uv, l); vec3 c = mix(texture(alb,u).rgb, texture(alb, vec3(uv*.17+.3, l)).rgb, .35+.4*far); c = mix(c, texture(alb, vec3(vec2(uv.x*.8+uv.y*.6, uv.y*.8-uv.x*.6)*.041+.6, l)).rgb, far*.45); a += c*w; n += (texture(nrm,u).xyz*2.0-1.0)*w*(1.0-far*.6); r += texture(orm,u).g*w;
}
void fragment(){
	vec4 s = texture(splat, ((wp.xz-origin)/step_m+.5)/dim); vec3 N = normalize(wn); float dist = length(VERTEX); float far = smoothstep(18.0, 120.0, dist);
	float slope = 1.0 - N.y; float n1 = vn(wp.xz*.035), n2 = vn(wp.xz*.21); float rock = smoothstep(.20, .36, slope + (n2-.5)*.12);
	vec3 a = vec3(0), n = vec3(0); float r = 0.0; vec2 uv = wp.xz/5.0; float k = 1.0 - rock;
	float forest = smoothstep(.42,.62,n1+(n2-.5)*.4); float road = clamp(s.a,0.0,1.0);
	float g = s.r*k; float red = s.b*k; float sand = s.g*k; float rd = road*k; float tot = g+red+sand+rd; if (tot > 1.0) { g/=tot; red/=tot; sand/=tot; rd/=tot; tot=1.0; }
	vec3 ga = vec3(0.0); lay(0.0, uv, far, ga, n, r, g*(1.0-forest)); a += ga*mix(vec3(.80,.94,.62), vec3(.46,.72,.36), smoothstep(-800.0, -850.0, wp.x)); lay(1.0, uv, far, a, n, r, g*forest); lay(2.0, uv, far, a, n, r, sand);
	float crack = smoothstep(.45,.85,n1); lay(3.0, uv, far, a, n, r, red*(1.0-crack)); vec3 ca = vec3(0.0); lay(6.0, uv, far, ca, n, r, red*crack); a += ca*vec3(.62,.40,.29); vec3 ra = vec3(0.0); lay(5.0, uv*.8, far, ra, n, r, rd); float rl = dot(ra, vec3(.35,.5,.15)); a += mix(vec3(rl)*vec3(1.75,1.55,1.32), ra, smoothstep(700.0, 420.0, wp.x)*.45);
	float rr = max(rock, 1.0 - tot);
	if (rr > .02) { vec3 bw = pow(abs(N), vec3(4.0)); bw /= bw.x+bw.y+bw.z; vec2 ux = wp.zy/8.0, uz = wp.xy/8.0; vec3 c = (texture(alb, vec3(ux,4.0)).rgb*bw.x + texture(alb, vec3(uz,4.0)).rgb*bw.z + texture(alb, vec3(wp.xz/8.0,4.0)).rgb*bw.y); vec2 uw = abs(N.x)>abs(N.z)?wp.zy:wp.xy; float f2 = smoothstep(50.0, 320.0, dist); c = mix(c, texture(alb, vec3(uw*.03,4.0)).rgb, .4);
		vec2 ur = vec2(uw.x*.8+uw.y*.6, uw.y*.8-uw.x*.6); vec3 cf = mix(texture(alb, vec3(ur*.011,4.0)).rgb, texture(alb, vec3(uw*vec2(.0043,.0061)+.37,4.0)).rgb, .5); c = mix(c, cf, f2*.88);
		float redz = smoothstep(480.0, 640.0, wp.x); c = mix(c, c*vec3(1.25,.72,.52), redz*.85); c *= .85+.3*sin(wp.y*.9+n2*4.0)*redz*.5; a += c*rr; vec3 nr = texture(nrm, vec3(abs(N.x)>abs(N.z)?ux:uz,4.0)).xyz*2.0-1.0; nr.xy *= 1.0-f2*.85; n += nr*rr; r += texture(orm, vec3(ux,4.0)).g*rr; }
	a *= .78 + .44*n1; float up = N.y; float snow = smoothstep(190.0, 235.0, wp.y + n2*30.0)*smoothstep(.55,.75,up)*(1.0-smoothstep(420.0,560.0,wp.x)); a = mix(a, vec3(.82,.86,.9), snow);
	float shore = 1.0 - smoothstep(.3, 1.6, wp.y); a *= 1.0 - .45*shore; float wet = clamp(wetness*up + shore, 0.0, 1.0); a *= 1.0 - wet*.28;
	ALBEDO = a; ROUGHNESS = mix(clamp(r,.3,1.0), .28, wet*.7); SPECULAR = .35;
	n = normalize(n+vec3(0,0,.001)); vec3 T = normalize(vec3(N.y,-N.x,0.0)); vec3 Bt = normalize(cross(T,N)); NORMAL = normalize((VIEW_MATRIX*vec4(normalize(T*n.x + Bt*(-n.y) + N*max(n.z,.2)),0.0)).xyz);
}
