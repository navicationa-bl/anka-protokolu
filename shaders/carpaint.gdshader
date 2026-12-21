shader_type spatial;
render_mode diffuse_burley;
global uniform float wetness; instance uniform vec4 paint : source_color, instance_index(0) = vec4(.55,.02,.03,1.0);
float h(vec3 p){ p=fract(p*.3183099+.1); p*=17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
varying vec3 op; void vertex(){ op=VERTEX; }
void fragment(){ float f = h(floor(op*900.0)); float fl = smoothstep(6.0,1.0,-VERTEX.z*.4); ALBEDO = paint.rgb*(.85+.3*f*fl); METALLIC=.45; ROUGHNESS=.32; CLEARCOAT=1.0; CLEARCOAT_ROUGHNESS=.04; float fr=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0); ALBEDO = mix(ALBEDO, ALBEDO*.45, fr); }
