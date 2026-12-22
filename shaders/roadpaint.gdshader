shader_type spatial;
render_mode depth_draw_opaque;
global uniform float wetness; global uniform float damp; uniform vec4 col : source_color = vec4(.85,.85,.83,1.0);
varying vec3 wp;
float h2(vec2 p){ vec3 q = fract(vec3(p.xyx)*.1031); q += dot(q, q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float vn(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ float w = vn(wp.xz*2.1)*.6+vn(wp.xz*11.0)*.4; ALPHA = clamp(smoothstep(.22,.5,w)*.75+.12,0.0,1.0); ALBEDO = col.rgb*(.62+.3*w); ROUGHNESS = mix(.75,.2,max(wetness,damp*.8)); }
