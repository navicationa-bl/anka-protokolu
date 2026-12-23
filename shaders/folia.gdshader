shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, depth_prepass_alpha;
#include "res://shaders/world.gdshaderinc"
uniform sampler2D ta : source_color, filter_linear_mipmap, repeat_disable; uniform sampler2D tg : source_color, filter_linear_mipmap, repeat_disable;
global uniform float wind; global uniform vec3 player_pos; uniform float glow = 1.0; uniform bool ground = false; uniform float fade = 60.0;
varying vec3 wp; varying vec3 lamp;
void vertex(){ vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float w = UV2.x; float t = TIME*1.1; vec2 s = vec2(sin(t+p.x*.23+p.z*.17)+.4*sin(t*2.7+p.x*.9), cos(t*.8+p.z*.21+p.x*.11))*(ground?.10:.16)*w*wind; p.xz += s*(ground?UV2.x:1.0);
	if (ground) { vec2 d = p.xz-player_pos.xz; float l = length(d); p.xz += normalize(d+.001)*max(0.0,1.0-l/1.1)*.55*w; p.y -= max(0.0,1.0-l/1.1)*.35*w; float f = clamp((distance(p,CAMERA_POSITION_WORLD)-fade*.72)/(fade*.28),0.0,1.0); p.y -= f*w*1.1; }
	wp = p; lamp = lamp_light(p.xz); VERTEX = (inverse(MODEL_MATRIX)*vec4(p,1.0)).xyz; }
void fragment(){ vec4 a = texture(ta,UV); ALPHA = a.a; ALPHA_SCISSOR_THRESHOLD = .42; vec3 g = texture(tg,UV).rgb; vec3 c = a.rgb*COLOR.rgb*2.0; if (ground) c = mix(c*.55, c, clamp(UV2.x*1.4,0.0,1.0)); ALBEDO = c; NORMAL = FRONT_FACING ? NORMAL : normalize(NORMAL); ROUGHNESS = .9; BACKLIGHT = c*.55; AO = COLOR.a; EMISSION = c*lamp*.9 + g*g*glow*(1.5+.6*sin(TIME*.9+wp.x*.31+wp.z*.27)); }
