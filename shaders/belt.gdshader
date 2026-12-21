shader_type spatial;
global uniform float wetness; instance uniform float speed : instance_index(0) = 1.0;
void fragment(){ float y = UV.y + TIME*speed*.5; float r = smoothstep(.0,.12,abs(fract(y*4.0)-.5)); float ar = step(abs(UV.x-.5)*1.4 , .5-fract(y)*.9)*step(fract(y),.5)*step(.25,.5-abs(UV.x-.5)); ALBEDO = mix(vec3(.028),vec3(.05),r); ALBEDO = mix(ALBEDO, vec3(.75,.45,.04), ar*.55); ROUGHNESS=.75; NORMAL = normalize(NORMAL + vec3(0,0,(r-.5)*.1)); }
