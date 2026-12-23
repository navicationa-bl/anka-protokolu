shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color; varying vec3 lp;
float hx(vec2 p){ p*=vec2(1.0,1.1547); vec2 i=floor(p); p.x+=mod(i.y,2.0)*.5; vec2 f=abs(fract(p)-.5); return max(f.x*1.5+f.y,f.y*2.0); }
void vertex(){ lp = VERTEX; }
void fragment(){ float f = pow(1.0-abs(dot(NORMAL,VIEW)),2.4); vec3 q = normalize(lp); vec2 u = vec2(atan(q.z,q.x)*5.0, q.y*7.0); float g = smoothstep(.82,.98,hx(u)); float s = smoothstep(.10,.0,abs(fract(q.y*1.5-TIME*.35)-.5)); ALBEDO = tint*(f*1.2+g*.22+s*.12+.015); ALPHA = clamp(f*.8+g*.25+.05,0.0,1.0); }
