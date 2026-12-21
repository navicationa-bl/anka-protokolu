shader_type spatial;
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=abs(NORMAL); }
void fragment(){ float s = on.y>.6 ? op.x+op.z : op.x+op.z+op.y; float k = step(.5, fract(s*1.8)); ALBEDO = mix(vec3(.03), vec3(.85,.52,.03), k); ROUGHNESS=.55; }
