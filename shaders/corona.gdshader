shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// ring of dead light around a black disc
uniform vec3 inner : source_color = vec3(1.0,.95,.9); uniform vec3 outer : source_color = vec3(.35,.55,1.0); uniform float gain = 2.4; uniform float hole = .345;
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1]), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
float h(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){ vec2 u = UV*2.0-1.0; float r = length(u); float a = atan(u.y,u.x); float ray = n(vec2(a*5.0+TIME*.15, r*2.0-TIME*.4))*.6+n(vec2(a*13.0-TIME*.2, r*3.0))*.4; float d = max(0.0, r-hole); float ring = exp(-d*46.0)*step(hole*.96, r); float glow = exp(-d*7.0)*(.25+ray*.9)*smoothstep(hole*.9,hole*1.02,r); ALBEDO = (inner*ring*2.2 + outer*glow)*gain*smoothstep(1.0,.7,r); ALPHA = 1.0; }
