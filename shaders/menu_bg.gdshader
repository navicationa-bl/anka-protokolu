shader_type canvas_item;
uniform vec3 col : source_color = vec3(1.0,.45,.15);
float h(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fb(vec2 p){ return n(p)*.5+n(p*2.1+3.1)*.27+n(p*4.3+7.7)*.15+n(p*8.9)*.08; }
void fragment(){
	vec2 u=UV*vec2(1.78,1.0); float t=TIME*.03; vec2 q=u*2.2+vec2(t,-t*2.0); float s=fb(q+fb(q*1.7)*1.4);
	float g=smoothstep(1.25,.0,length((UV-vec2(.42,.62))*vec2(1.5,1.1)));
	vec3 c=mix(vec3(.014,.011,.020),vec3(.050,.036,.056),s); c+=col*g*(.05+.16*s*s);
	c+=col*.35*smoothstep(.012,.0,abs(fb(u*3.1+vec2(0.0,t*2.0))-.52))*g*.28;
	for(int i=0;i<3;i++){ float k=float(i); vec2 p=u*(7.0+k*4.0)+vec2(sin(TIME*.3+k)*.4,TIME*(.35+.12*k)); vec2 id=floor(p); vec2 f=fract(p)-.5-(vec2(h(id),h(id+7.1))-.5)*.7; float on=step(.90,h(id+k*3.7)); c+=mix(col,vec3(1.0,.8,.5),.4)*on*smoothstep(.055,.0,length(f))*(.5+.5*sin(TIME*2.0+h(id)*40.0))*.9*smoothstep(.0,.7,UV.y+.2); }
	COLOR=vec4(c*(1.0-.55*pow(length(UV-.5)*1.25,3.0)),1.0);
}
