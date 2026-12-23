shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
#include "res://shaders/world.gdshaderinc"
uniform sampler2D ta : source_color, filter_linear_mipmap, repeat_disable; uniform sampler2D tg : source_color, filter_linear_mipmap, repeat_disable; uniform sampler2D hm : filter_nearest, repeat_disable; uniform sampler2D den : filter_linear, repeat_disable;
global uniform float wind; global uniform vec3 player_pos; uniform vec3 pick = vec3(1,0,0); uniform float area = 56.0; uniform vec2 centre; uniform float sc = 1.0;
varying vec3 lamp; varying vec2 wx; varying float k; varying float vr; uniform vec3 tip = vec3(1.0); uniform float lift = 1.0;
float ht(vec2 xz){ vec2 g = (xz/1280.0+.5)*1024.0; ivec2 i = ivec2(floor(g)); vec2 f = fract(g); float a = texelFetch(hm,i,0).r, b = texelFetch(hm,i+ivec2(1,0),0).r, c = texelFetch(hm,i+ivec2(0,1),0).r, d = texelFetch(hm,i+ivec2(1,1),0).r; return mix(mix(a,b,f.x),mix(c,d,f.x),f.y); }
void vertex(){ // a fixed carpet of tufts that wraps around the player: no work on the processor
	vec4 r = INSTANCE_CUSTOM; vec2 o = r.xy*area; vec2 p = o+floor((centre-o)/area+.5)*area; float d = dot(texture(den,p/1280.0+.5).rgb,pick); float h = fract(r.z*7.31+p.x*.013); float dist = length(p-centre)/(area*.5); float s = step(h, d)*(1.0-smoothstep(.72,1.0,dist))*sc*(.7+.6*r.w)*smoothstep(0.0,.25,d);
	s *= smoothstep(.7,2.1,distance(p,CAMERA_POSITION_WORLD.xz)); float a = r.z*6.2831; vec3 v = VERTEX*s; v.xz = mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*v.xz; vec3 w = vec3(p.x,ht(p),p.y)+v; k = UV2.x; vr = fract(r.w*3.7+p.x*.031); float t = TIME*1.3; w.xz += vec2(sin(t+p.x*.21+p.y*.13)+.4*sin(t*2.3+p.x), cos(t*.8+p.y*.19))*.10*k*wind*s;
	vec2 q = w.xz-player_pos.xz; float l = length(q); float push = max(0.0,1.0-l/1.0)*k*step(abs(w.y-player_pos.y),2.0); w.xz += normalize(q+.001)*push*.5; w.y -= push*.35; lamp = lamp_light(p); wx = p; VERTEX = w; NORMAL = vec3(0,1,0); }
void fragment(){ vec4 a = texture(ta,UV); if (a.a < .42) discard; vec3 c = a.rgb*COLOR.rgb*2.0*lift*mix(.28,1.0,clamp(k*1.3,0.0,1.0))*(.75+.5*vr); c = mix(c, c*tip, smoothstep(.35,1.0,k)*(.4+.6*vr)); ALBEDO = c; ROUGHNESS = .95; BACKLIGHT = c*.7; EMISSION = c*lamp*.8 + pow(texture(tg,UV).rgb,vec3(2.0))*(1.6+.7*sin(TIME*.9+wx.x*.31+wx.y*.27)); }
