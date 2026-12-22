shader_type canvas_item;
// Final grade plus the short combat accents (radial blur, colour split, speed lines, focus dimming).
render_mode unshaded, blend_disabled;
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float blur = 0.0; uniform float split = 0.0; uniform float lines = 0.0; uniform float flash = 0.0; uniform float focus = 0.0; uniform float slow = 0.0; uniform float hurt = 0.0; uniform vec3 tint = vec3(1.0,.6,.2); uniform vec2 centre = vec2(.5,.5);
uniform float grade = 1.0; uniform float sharp = .35; uniform float night = 0.0;
float h1(float p){ return fract(sin(p*127.1)*43758.5453); }
void fragment(){
	vec2 uv = SCREEN_UV; vec2 d = uv-centre; float asp = SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x; float r = length(d*vec2(asp,1.0)); vec3 c;
	if (blur > .003) { c = vec3(0.0); float j = h1(dot(FRAGCOORD.xy, vec2(.0671,.0583))); for (int i=0;i<8;i++) c += textureLod(scr, uv-d*blur*((float(i)+j)/8.0)*smoothstep(.04,.6,r), 0.0).rgb; c /= 8.0; }
	else { c = textureLod(scr, uv, 0.0).rgb; if (sharp > .01) { vec3 b = textureLod(scr, uv+SCREEN_PIXEL_SIZE*vec2(1.0,0.0),0.0).rgb+textureLod(scr, uv-SCREEN_PIXEL_SIZE*vec2(1.0,0.0),0.0).rgb+textureLod(scr, uv+SCREEN_PIXEL_SIZE*vec2(0.0,1.0),0.0).rgb+textureLod(scr, uv-SCREEN_PIXEL_SIZE*vec2(0.0,1.0),0.0).rgb; c = clamp(c+(c-b*.25)*sharp, 0.0, 1.0); } }
	if (split > .0003) { c.r = mix(c.r, textureLod(scr, uv-d*split, 0.0).r, .9); c.b = mix(c.b, textureLod(scr, uv+d*split, 0.0).b, .9); }
	float l = dot(c, vec3(.2126,.7152,.0722));
	if (grade > 0.0) {
		vec3 s = c*c*(3.0-2.0*c); vec3 g = mix(c, s, .42); float gl = dot(g, vec3(.2126,.7152,.0722)); float sat = max(g.r,max(g.g,g.b))-min(g.r,min(g.g,g.b));
		g = mix(vec3(gl), g, 1.20+.22*(1.0-sat)); vec3 sh = mix(vec3(-.012,.004,.020), vec3(-.010,-.002,.034), night); vec3 hi = mix(vec3(.026,.010,-.016), vec3(.020,.004,.006), night); g += sh*(1.0-smoothstep(.0,.5,gl)) + hi*smoothstep(.45,1.0,gl); c = mix(c, clamp(g,0.0,1.0), grade);
		c *= 1.0-.30*smoothstep(.45,1.15,r)*grade;
	}
	if (slow > 0.0) { float q = dot(c, vec3(.3,.59,.11)); c = mix(c, mix(vec3(q), vec3(q*.62,q*.86,q*1.18), .8)*mix(1.0,.72,smoothstep(.2,.9,r)), slow*.72); }
	if (focus > 0.0) { float q = dot(c, vec3(.3,.59,.11)); c = mix(c, c*mix(vec3(.30), tint*.55+.12, .45)*(1.0+smoothstep(.55,1.0,q)*1.7), focus); }
	if (lines > .01) { float an = atan(d.y, d.x*asp)*38.0; float i0 = floor(an); float t0 = floor(TIME*24.0); float n = h1(i0+t0*3.7); float w = smoothstep(.5,.0,abs(fract(an)-.5)); c += w*step(.80,n)*smoothstep(.34+n*.12,.95,r)*lines*mix(vec3(1.0),tint,.35)*.55; }
	if (hurt > 0.0) c = mix(c, vec3(.55,.02,.03), hurt*smoothstep(.25,.95,r)*.75);
	COLOR = vec4(mix(c, mix(vec3(1.0),tint,.18), flash), 1.0);
}
