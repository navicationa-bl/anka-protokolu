shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/world.gdshaderinc"
uniform sampler2DArray ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D w0 : filter_linear_mipmap, repeat_disable; uniform sampler2D w1 : filter_linear_mipmap, repeat_disable; uniform sampler2D tnorm : filter_linear_mipmap, repeat_disable;
varying vec3 wp; uniform float puddle = 1.0;
const float L[9] = {0.0, 9.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0}; const float M[9] = {5.0, 7.0, 9.0, 4.0, 5.5, 8.0, 4.5, 3.4, 4.2};
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 uv = wp.xz/1280.0+.5; uv = (uv*1024.0+.5)/1025.0; vec4 a = texture(w0,uv), b = texture(w1,uv); vec3 tn3 = texture(tnorm,uv).rgb; vec3 N; N.xz = tn3.rg*2.0-1.0; N.y = sqrt(max(1.0-dot(N.xz,N.xz),.02));
	float w[9]; w[1]=a.r; w[2]=a.g; w[3]=a.b; w[4]=a.a; w[5]=b.r; w[6]=b.g; w[7]=b.b; w[8]=b.a; w[0]=max(0.0,1.0-dot(a,vec4(1.0))-dot(b,vec4(1.0)));
	vec2 dx = dFdx(wp.xz), dy = dFdy(wp.xz); vec4 A = vec4(0.0); vec4 B = vec4(0.0); float tot = 0.0;
	for (int i = 0; i < 9; i++) { if (w[i] < .05) continue; vec2 p = wp.xz; vec2 gx = dx, gy = dy; if (i == 2) { vec3 an = abs(N); if (an.x > an.y*1.1 && an.x > an.z) { p = wp.zy; gx = dFdx(wp.zy); gy = dFdy(wp.zy); } else if (an.z > an.y*1.1) { p = wp.xy; gx = dFdx(wp.xy); gy = dFdy(wp.xy); } }
		float s = 1.0/M[i]; vec4 c = textureGrad(ta, vec3(p*s, L[i]), gx*s, gy*s); vec4 n = textureGrad(tn, vec3(p*s, L[i]), gx*s, gy*s); float k = w[i]*w[i]*(.25+n.a*1.3); A += c*k; B += n*k; tot += k; }
	A /= tot; B /= tot; float far = smoothstep(20.0,160.0,length(VERTEX)); float mac = texture(ta, vec3(wp.xz/61.0, 2.0)).g; float mac2 = tn3.b; vec3 alb = A.rgb*(.72+mac*1.6)*(.86+.28*mac2);
	float flatn = smoothstep(.80,.97,N.y); alb = mix(alb, mood.rgb*(.75+.5*B.a), flatn*mood.a*.45*(1.0-b.a*.55)*(.4+.6*mac2)*(1.0-a.b*.6)*(1.0-a.a*.8)*(1.0-b.r*.7));
	vec4 lm = texture(light_map, wp.xz/1280.0+.5); vec3 lamp = lm.rgb*lm.rgb*8.0; vec2 q = (B.rg*2.0-1.0)*mix(1.25,.5,far); vec3 nn = normalize(vec3(N.x+q.x*N.y, N.y, N.z-q.y*N.y)); NORMAL = normalize((VIEW_MATRIX*vec4(nn,0.0)).xyz);
	float dry = w[0]+w[1]+w[6]+w[8]*.6+w[3]*.5; float pud = smoothstep(.50,.72,dry)*smoothstep(.985,.997,N.y)*smoothstep(.50,.30,mac2+(B.a-.5)*.55+(mac-.3)*.5)*puddle;
	alb *= 1.0-pud*.62; NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX*vec4(N,0.0)).xyz), pud*.93));
	ALBEDO = alb; ROUGHNESS = mix(clamp(B.b*mix(1.0,.62,b.a+b.b),.2,1.0), .07, pud); SPECULAR = mix(.4,.75,pud); AO = B.a*lm.a; AO_LIGHT_AFFECT = .3; EMISSION = alb*lamp*(.6+.4*B.a) + (A.rgb*A.a*5.5+vec3(2.4,.85,.12)*A.a*A.a*A.a*1.5)*(.8+.2*sin(TIME*.8+wp.x*.2+wp.z*.13));
}
