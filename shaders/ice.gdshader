shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_lambert, specular_schlick_ggx;
// Boran's wall: deep blue glassy ice, cracks inside, frosted lit edges.
uniform sampler2D nz : filter_linear_mipmap, repeat_enable; varying vec3 wp; varying float hh;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; hh = VERTEX.y+.5; }
void fragment(){ vec3 fn = normalize(cross(dFdx(VERTEX),dFdy(VERTEX))); if (dot(fn,VIEW)<0.0) fn = -fn; NORMAL = normalize(mix(NORMAL,fn,.75)); float f = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.4); vec2 u = vec2(wp.x+wp.z*.7, wp.y);
	vec3 v = normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz); float a = texture(nz,u*.30).r, b = texture(nz,u*.55-v.xy*.12).r, c = texture(nz,u*.21-v.xy*.25).r; float cr = smoothstep(.030,.0,abs(b-.5))+smoothstep(.022,.0,abs(c-.48))*.6;
	ALBEDO = mix(vec3(.02,.09,.20),vec3(.30,.50,.66),smoothstep(.45,.75,a)*.7+hh*.25); ROUGHNESS = mix(.08,.45,a); SPECULAR = .9; EMISSION = vec3(.05,.24,.55)*(.25+c*.6)*(1.0-hh*.4)+vec3(.45,.80,1.0)*(f*.55+cr*.35+hh*hh*.10); }
