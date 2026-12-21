shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying float v;
void vertex(){ vec3 o = (MODEL_MATRIX*vec4(0,0,0,1)).xyz; v = fract(sin(dot(floor(o.xz),vec2(12.98,78.23)))*43758.5); NORMAL = normalize(vec3(NORMAL.x*.4, .8, NORMAL.z*.4)); }
void fragment(){ vec4 c = texture(tex, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = .3; ALBEDO = c.rgb*mix(vec3(.72,.8,.66), vec3(.98,.92,.8), v); ROUGHNESS = .9; SPECULAR = .1; BACKLIGHT = c.rgb*.3; if (!FRONT_FACING) NORMAL = -NORMAL; }
