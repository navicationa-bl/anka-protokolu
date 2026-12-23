shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://shaders/world.gdshaderinc"
uniform sampler2D nz : filter_linear_mipmap, repeat_enable; uniform float lake = 0.0; varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ float t = TIME*.004; float d = length(VERTEX); vec2 p = wp.xz*.011;
	if (lake > .5) { vec2 g = vec2(texture(nz,wp.xz*.045+t*6.0).r-texture(nz,wp.xz*.045+vec2(.012,0)+t*6.0).r, texture(nz,wp.xz*.06-t*5.0).r-texture(nz,wp.xz*.06+vec2(0,.012)-t*5.0).r)*(1.0-smoothstep(30.0,260.0,d)*.8); vec3 n = normalize(vec3(g.x*1.5,1.0,g.y*1.5)); NORMAL = normalize((VIEW_MATRIX*vec4(n,0.0)).xyz); ALBEDO = vec3(.006,.008,.013); ROUGHNESS = .07; METALLIC = 0.0; SPECULAR = .75; vec4 lm = texture(light_map, (wp.xz+g*60.0)/1280.0+.5); EMISSION = lm.rgb*lm.rgb*vec3(1.6); }
	else { float a = texture(nz,p+t).r*.6+texture(nz,p*2.3-t*1.4).r*.4; float r = abs(sin((a+wp.x*.0016)*26.0)); vec3 c = mix(vec3(.020,.019,.024), vec3(.085,.080,.090), smoothstep(.2,1.0,a)*(.4+.6*r)); ALBEDO = c; ROUGHNESS = .95; SPECULAR = .1; float e = smoothstep(.93,1.0,1.0-abs(a-.5)*4.0)*smoothstep(.55,.8,texture(nz,p*.37+t*.5).r); EMISSION = vec3(1.0,.25,.05)*e*.55*(1.0-smoothstep(300.0,900.0,d)*.6); } }
