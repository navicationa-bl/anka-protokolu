shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Low banks of mist: a few dozen soft cards that wrap around the camera and sit on the terrain.
uniform sampler2D hm : filter_nearest, repeat_disable; uniform sampler2D nz : filter_linear_mipmap, repeat_enable; uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 centre; uniform float area = 170.0; uniform vec3 tint : source_color = vec3(.3); uniform float amount = .5; global uniform sampler2D light_map : filter_linear_mipmap, repeat_disable;
varying float fade; varying float sd; varying vec3 lamp;
float ht(vec2 xz){ ivec2 i = clamp(ivec2(floor((xz/1280.0+.5)*1024.0)), ivec2(0), ivec2(1023)); return texelFetch(hm,i,0).r; }
void vertex(){
	vec4 r = INSTANCE_CUSTOM; vec2 o = r.xy*area + vec2(TIME*.55, TIME*.22)*(.6+r.z); vec2 p = o+floor((centre-o)/area+.5)*area; vec2 to = CAMERA_POSITION_WORLD.xz-p; float d = length(to); to /= max(d,.01);
	float w = mix(16.0,34.0,r.z), h = mix(2.2,6.5,r.w); vec3 side = vec3(to.y,0.0,-to.x); vec3 b = vec3(p.x, max(ht(p),0.0)-.6, p.y);
	VERTEX = b + side*VERTEX.x*w + vec3(0.0,(VERTEX.y+.5)*h,0.0); fade = smoothstep(6.0,20.0,d)*(1.0-smoothstep(.36,.5,d/area)); sd = r.z*7.0; vec3 l = texture(light_map, p/1280.0+.5).rgb; lamp = l*l*8.0; }
void fragment(){
	float z = texture(dep, SCREEN_UV).r; vec4 q = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0, z, 1.0); float dz = -q.z/q.w + VERTEX.z; float soft = clamp(dz*.22,0.0,1.0);
	float n = texture(nz, UV*vec2(.55,.22)+vec2(sd+TIME*.006, sd*.7)).r*.6 + texture(nz, UV*vec2(1.3,.5)-vec2(TIME*.011, sd)).r*.4; vec2 e = UV*2.0-1.0; float m = (1.0-e.x*e.x); m *= m*smoothstep(1.0,.25,1.0-UV.y)*smoothstep(0.0,.12,1.0-UV.y);
	ALBEDO = tint+lamp*.35; ALPHA = clamp(smoothstep(.36,.62,n)*m*fade*soft*amount*1.35,0.0,1.0); }
