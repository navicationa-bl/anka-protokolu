shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec2 g = abs(fract(w.xz*.5)-.5); vec2 fw = fwidth(w.xz*.5); float l = max(smoothstep(.5-fw.x*1.6,.5,g.x), smoothstep(.5-fw.y*1.6,.5,g.y)); vec2 u = UV-.5; ALBEDO = vec3(.35,.8,1.0); ALPHA = l*.42*smoothstep(.5,.3,length(u)); }
