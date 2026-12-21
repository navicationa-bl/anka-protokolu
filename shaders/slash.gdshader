shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 col : source_color; uniform float k = 0.0; uniform float dir = 1.0;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){ float u = dir>0.0?UV.x:1.0-UV.x; float head = k*1.7; float t = head-u; float a = step(0.0,t)*smoothstep(.85,.0,t); float edge = pow(UV.y,3.0); float st = n(vec2(UV.y*22.0, u*3.0-k*2.0)); a *= mix(st*UV.y, 1.0, edge)*smoothstep(1.0,.96,UV.y)*(1.0-smoothstep(.65,1.0,k)); vec3 c = mix(col.rgb, vec3(1.0), edge*.75*smoothstep(.35,.0,t)); ALBEDO = c*3.2; ALPHA = clamp(a,0.0,1.0)*.85; }
