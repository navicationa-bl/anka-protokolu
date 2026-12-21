shader_type spatial;
global uniform float night;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D glow : filter_linear_mipmap;
uniform float cols = 2.0; uniform float rows = 12.047; uniform float count = 24.0; uniform float power = 2.6;
varying flat float seed;
void vertex(){ seed = floor(MODEL_MATRIX[3].x*.29 + MODEL_MATRIX[3].z*.53); }
void fragment(){
	float i = floor(UV.x); float k = mod(abs(i*7.0 + seed*5.0 + floor(seed*.5)), count); vec2 f = vec2(fract(UV.x), clamp(UV.y,.01,.99)); vec2 c = vec2(mod(k,cols), floor(k/cols));
	vec2 u = (c + vec2(clamp(f.x,.004,.996), f.y))/vec2(cols, rows); vec4 a = textureGrad(atlas, u, dFdx(UV)/vec2(cols,rows), dFdy(UV)/vec2(cols,rows)); float g = textureGrad(glow, u, dFdx(UV)/vec2(cols,rows), dFdy(UV)/vec2(cols,rows)).r;
	ALBEDO = a.rgb; ROUGHNESS = .35; EMISSION = a.rgb*(g*power*(.18+night) + night*.12);
}
