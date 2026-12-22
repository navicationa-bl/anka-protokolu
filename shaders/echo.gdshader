shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 glow : source_color = vec3(1.0,.3,.05); uniform vec3 base : source_color = vec3(.10,.10,.12); uniform float power = 3.0; uniform float scale = 1.0; uniform float feather = 0.0; uniform float metal = .15;
instance uniform float flash : instance_index(0) = 0.0; instance uniform float dissolve : instance_index(1) = 0.0;
varying vec3 rp; varying vec3 rn;
float h(vec3 p){ p=fract(p*.3183+.1); p*=17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float n3(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.0-2.0*f); return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ rp = vec3(UV.x, UV.y, UV2.x)*scale; rn = NORMAL; }
void fragment(){
	vec3 q = rp*1.6; vec3 w = pow(abs(normalize(cross(dFdx(rp),dFdy(rp)))+1e-4), vec3(3.0)); w /= w.x+w.y+w.z;
	vec3 a = texture(alb,q.zy).rgb*w.x+texture(alb,q.xz).rgb*w.y+texture(alb,q.xy).rgb*w.z; vec3 nm = texture(nrm,q.zy).rgb*w.x+texture(nrm,q.xz).rgb*w.y+texture(nrm,q.xy).rgb*w.z;
	float lum = dot(a, vec3(.33)); float v = n3(rp*3.2+vec3(0,-TIME*.05,0)); float r1 = abs(n3(rp*4.2)*2.0-1.0 + (n3(rp*11.0)-.5)*.6); float crack = smoothstep(.085,.0,r1)*smoothstep(.35,.7,v);
	float fe = 0.0; if (feather>0.0) { float s = sin(rp.z*34.0 + n3(rp*5.0)*5.0); fe = smoothstep(.2,1.0,s)*.5 + smoothstep(.25,1.0,abs(rp.x)/2.8); crack = max(crack*.6, fe*(.35+.65*n3(rp*vec3(4,4,9)+vec3(0,0,TIME*1.6)))); }
	float pulse = .72+.28*sin(TIME*1.8 + rp.z*2.0); float fr = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0), 4.0);
	ALBEDO = base*(.35+1.7*lum); NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 1.4; ROUGHNESS = mix(.72,.34,lum); METALLIC = metal; 
	float d = n3(rp*6.0); if (d < dissolve) discard; float edge = smoothstep(dissolve+.12,dissolve,d)*step(.001,dissolve);
	EMISSION = glow*(crack*power*pulse + fr*.35 + edge*8.0) + vec3(1.0,.9,.8)*flash*(.12+fr*3.0);
}
