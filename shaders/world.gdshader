shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/world.gdshaderinc"
uniform sampler2DArray ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ash = 1.0; uniform bool prop = false; instance uniform vec3 tnt : source_color = vec3(1.0);
varying flat float ly; varying vec4 bl; varying vec3 wp; varying vec3 wn;
void vertex(){ ly = floor(UV2.x + .5); bl = CUSTOM0; wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn = MODEL_NORMAL_MATRIX*NORMAL; }
void fragment(){
	vec4 a = texture(ta, vec3(UV, ly)); vec4 n = texture(tn, vec3(UV, ly)); vec3 alb = a.rgb*COLOR.rgb*2.0*tnt; float ro = n.b; float ao = n.a*COLOR.a;
	float up = normalize(wn).y; float s = smoothstep(.50,.92, up + (a.r-.2)*.5)*ash*mood.a*(1.0-step(20.5,ly)*step(ly,23.5)); alb = mix(alb, mood.rgb*(.6+.8*n.a), s*.75); ro = mix(ro, .92, s*.7);
	float streak = smoothstep(.45,.75, sin(wp.x*1.7+wp.z*1.3)*.5+.5)*smoothstep(.3,-.2, abs(up)-.2)*.16; alb *= 1.0-streak;
	NORMAL = bump(NORMAL, -VIEW*length(VERTEX), UV, n.rg, 1.0);
	vec3 lamp = bl.rgb*bl.rgb*8.0; if (prop) lamp += lamp_light(wp.xz); float fl = .93+.07*sin(TIME*2.3+floor(wp.x*.13)*7.0+floor(wp.z*.17)*3.0);
	ALBEDO = alb; ROUGHNESS = ro; METALLIC = (ly > 16.5 && ly < 18.5) ? .55 : 0.0; SPECULAR = .4; AO = ao; AO_LIGHT_AFFECT = .35;
	EMISSION = alb*lamp*fl*(.55+.45*n.a) + a.rgb*tnt*a.a*bl.a*3.0*2.6*fl;
}
