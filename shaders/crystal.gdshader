shader_type spatial;
uniform vec4 col : source_color; uniform float glow = 2.0; varying vec3 op;
void vertex(){ op=VERTEX; }
void fragment(){ float v = sin(op.x*9.0+sin(op.y*7.0)*2.0)*sin(op.y*6.0+op.z*8.0)*.5+.5; float fr = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.0); ALBEDO = col.rgb*.35+v*.05; ROUGHNESS=.12; METALLIC=.1; SPECULAR=.8; EMISSION = col.rgb*glow*(.12+.5*fr+.35*pow(v,3.0))*(.8+.2*sin(TIME*1.5+op.y)); }
