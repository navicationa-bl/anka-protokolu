shader_type spatial; render_mode unshaded, fog_disabled;
uniform vec3 col : source_color = vec3(1.0,.8,.4);
float h(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){ vec2 u=(UV-.5)*vec2(14.0,9.0); float r=length(u*vec2(.8,1.0)); float s=n(u*.9+3.0)*.5+n(u*2.3)*.3+n(u*5.1)*.2;
	vec3 c=mix(vec3(.012,.016,.026),col*.07,smoothstep(4.2,.4,r)*(.35+s)); float d=abs(u.x*.7+u.y-1.1+s*.35); c+=col*.16*smoothstep(.07,.0,d)*smoothstep(4.5,.5,r); d=abs(u.x*.7+u.y+.55); c+=col*.03*smoothstep(.5,.0,d)*smoothstep(4.0,.5,r);
	vec2 g=u*3.0; g.x+=step(1.0,mod(g.y,2.0))*.5; vec2 k=fract(g)-.5; float sp=step(.985,h(floor(g)))*smoothstep(.16,.0,length(k)); c+=col*sp*.8*smoothstep(4.0,1.0,r); ALBEDO=c; }
