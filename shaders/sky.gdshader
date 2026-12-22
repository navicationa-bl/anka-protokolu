shader_type sky;
uniform sampler2D a : source_color, filter_linear, repeat_enable; uniform sampler2D b : source_color, filter_linear, repeat_enable; uniform float mixv = 0.0; uniform float ea = 1.0; uniform float eb = 1.0; uniform float rot = 0.0; uniform vec3 horizon : source_color = vec3(.5); uniform float hz = .5;
uniform float nt = 0.0; // night: deep blue with a violet glow over the city
uniform float ote = 0.0; // the Beyond: a dark nebula around a burning eclipse
float h3(vec3 p){ p = fract(p*.1031); p += dot(p, p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float n3(vec3 p){ vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fbm(vec3 p){ float s=0.0, w=.5; for(int i=0;i<4;i++){ s+=n3(p)*w; p=p*2.07+3.1; w*=.5; } return s; }
void sky(){
	if (ote > .5) {
		vec3 d = EYEDIR; float n = fbm(d*3.0+vec3(0.0,.7,0.0)); float m = fbm(d*7.0+n*2.0); vec3 c = mix(vec3(.010,.006,.022), vec3(.10,.03,.17), smoothstep(.35,.75,n)); c += vec3(.32,.07,.12)*pow(smoothstep(.45,.8,m),2.0)*smoothstep(.3,.7,n);
		vec3 g = d*210.0; float st = step(.9955, h3(floor(g)))*smoothstep(.42, .05, length(fract(g)-.5)); c += st*vec3(.8,.85,1.0)*1.6*h3(floor(g)+7.0);
		float q = distance(d, normalize(vec3(.12,.42,-1.0))); float disc = smoothstep(.150,.146,q); float cor = exp(-abs(q-.15)*26.0); float ray = .6+.4*n3(vec3(normalize(d.xy-vec2(.11,.385))*5.0, 2.3)); c = mix(c, vec3(0.0), disc); c += vec3(2.4,.95,.32)*cor*ray*(1.0-disc*.92) + vec3(.5,.16,.12)*exp(-q*3.6)*(1.0-disc*.93);
		COLOR = c;
	} else {
		vec2 u = SKY_COORDS + vec2(rot,0.0); vec3 c = mix(texture(a,u).rgb*ea, texture(b,u).rgb*eb, mixv); float k = 1.0 - smoothstep(-.02,.16,EYEDIR.y); float hl = exp(-max(EYEDIR.y,0.0)*5.5); vec3 nc = vec3(dot(c,vec3(.3,.5,.2)))*vec3(.50,.78,1.55) + vec3(.010,.016,.050) + vec3(.13,.045,.15)*hl; vec3 hc = mix(horizon, horizon*vec3(.8,.75,1.5)+vec3(.10,.035,.13), nt); c = mix(c, nc, nt); COLOR = mix(c, hc, k*hz); if (EYEDIR.y < -.02) COLOR = hc*.8;
	}
}
