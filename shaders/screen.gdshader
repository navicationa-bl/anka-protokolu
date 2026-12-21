shader_type spatial;
global uniform float night;
uniform sampler2D ads : source_color, filter_linear_mipmap; uniform float frames = 4.0;
void fragment(){
	float t = TIME*.12; float i = mod(floor(t), frames); float k = smoothstep(.9,1.0,fract(t)); vec2 u = UV; vec2 px = floor(u*vec2(240.0,390.0)); vec2 uu = (px+.5)/vec2(240.0,390.0);
	float gl = step(.985, fract(sin(floor(TIME*12.0)+px.y*.013)*43758.5))*.03;
	vec3 a = texture(ads, vec2((clamp(uu.x+gl,.005,.995)+i)/frames, uu.y)).rgb, b = texture(ads, vec2((uu.x+mod(i+1.0,frames))/frames, uu.y)).rgb; vec3 c = mix(a,b,step(1.0-k, fract(uu.y*8.0+uu.x)));
	vec2 f = fract(u*vec2(240.0,390.0)); float led = smoothstep(.5,.2,length(f-.5)); led = mix(led*1.6, .8, smoothstep(.2, 1.2, length(fwidth(u*vec2(240.0,390.0)))));
	ALBEDO = vec3(.01); EMISSION = c*led*mix(1.7, 2.8, night); ROUGHNESS = .4;
}
