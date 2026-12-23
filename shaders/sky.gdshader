shader_type sky;
render_mode use_half_res_pass;
uniform vec3 zenith : source_color = vec3(.018,.020,.045); uniform vec3 mid_c : source_color = vec3(.075,.065,.11); uniform vec3 horizon : source_color = vec3(.30,.17,.13); uniform vec3 fire : source_color = vec3(1.0,.36,.10);
uniform vec3 sun_dir = vec3(.0,.50,-.86); uniform float sun_r = .088; uniform float wound = 1.0; uniform float dawn = 0.0; uniform sampler2D nz : repeat_enable, filter_linear_mipmap;
float nn(vec2 p){ return texture(nz, p).r; }
float fb(vec2 p){ return nn(p)*.5+nn(p*2.1+.3)*.25+nn(p*4.3+.7)*.15+nn(p*9.1)*.10; }
vec4 clouds(vec3 d){ // long, thin ash sheets; only their edges near the sun catch the ember light
	float y = max(d.y, .02); vec2 p = d.xz/(y+.30)*.055; float t = TIME*.0009; float w = nn(p*.5+t); float c = nn(p*vec2(1.0,1.7)+vec2(w*.10,-w*.08)+t*1.7)*.62+nn(p*vec2(2.6,5.2)+t*2.3)*.26+nn(p*vec2(7.0,13.0))*.12; float s = smoothstep(.46,.82,c); float edge = smoothstep(.46,.58,c)*(1.0-smoothstep(.58,.80,c));
	vec3 sd = normalize(sun_dir); float g = max(dot(d,sd),0.0); float near = pow(g,14.0); vec3 col = mix(vec3(.018,.018,.030), vec3(.070,.058,.078), w); col = mix(col, mid_c*1.15, .45); col += fire*edge*(.02+.55*near)+fire*s*.05*pow(g,4.0); return vec4(col, s*.78*smoothstep(.015,.22,d.y)); }
void sky(){
	if (AT_HALF_RES_PASS) { vec4 c = clouds(EYEDIR); COLOR = c.rgb; ALPHA = c.a; }
	else {
		vec3 d = EYEDIR; float y = d.y; vec3 sd = normalize(sun_dir); vec3 col = mix(mid_c, zenith, smoothstep(.05,.65,y)); col = mix(horizon, col, smoothstep(-.02,.26,y)); if (y < 0.0) col = mix(horizon, horizon*.35, smoothstep(0.0,-.25,y));
		// stars and the drifting feathers of the dead bird
		vec3 q = d*180.0; vec3 id = floor(q); float h = fract(sin(dot(id,vec3(12.99,78.23,37.72)))*43758.5453); float st = step(.9965,h)*smoothstep(.30,.0,length(fract(q)-.5)); col += vec3(.75,.80,1.0)*st*(.35+.3*sin(TIME*1.3+h*90.0))*smoothstep(.1,.5,y);
		vec2 a = vec2(atan(d.x,-d.z), y); float fw = fb(vec2(a.x*.55, a.y*.30)+vec2(TIME*.0009,0)); float band = exp(-pow((y-.30-.16*sin(a.x*2.0+1.0)-.25*(fw-.5))/.07,2.0)); float barbs = .45+.55*nn(vec2(a.x*4.2+a.y*2.8, a.y*.35)); col += mix(vec3(.55,.08,.10), vec3(.18,.10,.55), smoothstep(-1.2,1.6,a.x))*band*barbs*.13*wound;
		// the black sun: a hole with a burning rim
		float c = dot(d,sd); float r = acos(clamp(c,-1.0,1.0))/sun_r; vec3 up = abs(sd.y)<.95?vec3(0,1,0):vec3(1,0,0); vec3 X = normalize(cross(up,sd)), Y = cross(sd,X); float th = atan(dot(d,Y),dot(d,X)); float tn = th/6.28318; float fl = nn(vec2(tn*3.0, r*.10-TIME*.006))*.6+nn(vec2(tn*9.0, r*.22-TIME*.011))*.4;
		float rays = pow(fl,2.2)*2.4; float co = exp(-max(r-1.0,0.0)*max(2.1-1.1*rays,.62))*(.35+rays); float rim = exp(-pow((r-1.02)/.035,2.0)); float disc = smoothstep(1.02,.985,r); vec3 cc = mix(fire, vec3(1.0,.80,.50), clamp(co*.7,0.0,1.0)); col += cc*co*.50*step(.98,r)*wound + vec3(1.0,.72,.42)*rim*2.7*wound; col += fire*exp(-r*.55)*.11*wound; col = mix(col, vec3(.004,.003,.006)+fire*.02*fl, disc*(1.0-dawn)); col += vec3(1.0,.78,.45)*disc*dawn*9.0;
		vec4 cl = HALF_RES_COLOR; float seen = 1.0-smoothstep(1.9,.9,r)*.88; col = mix(col, cl.rgb, cl.a*seen); COLOR = col; }
}
