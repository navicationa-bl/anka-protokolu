shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Sera's spirit tree: dark living bark with sap of light running up through it.
uniform sampler2D nz : filter_linear_mipmap, repeat_enable; varying vec3 p;
void vertex(){ p = VERTEX; }
void fragment(){ float a = atan(p.x,p.z)/6.2831; float b = texture(nz, vec2(a*2.0, p.y*.10)).r; float r = texture(nz, vec2(a*5.0+b*.3, p.y*.16)).r; float v = smoothstep(.055,.0,abs(r-.5))*smoothstep(.35,.65,texture(nz, vec2(a, p.y*.07-TIME*.12)).r);
	float f = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0); ALBEDO = mix(vec3(.055,.070,.050), vec3(.16,.17,.11), r*b*1.8); ROUGHNESS = .85; EMISSION = vec3(.45,1.0,.35)*(v*1.5+f*.16); }
