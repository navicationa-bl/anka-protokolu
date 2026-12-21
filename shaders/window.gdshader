shader_type spatial;
render_mode diffuse_burley;
// interior mapped glazing: real rooms behind every pane, lights at night, no transparency cost
global uniform float wetness; global uniform float night;
uniform sampler2D rooms : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 room = vec2(3.0, 3.2);
uniform vec2 offs = vec2(0.0);
uniform int kind = 0; // 0 homes 1 shops 2 offices
uniform bool use_uv = true;
uniform vec3 glass = vec3(.75, .86, .9);
uniform float lit_ratio = .45;
uniform float mirror = .35;
varying vec3 op; varying vec3 oc; varying vec3 on; varying flat float seed; // flat: an interpolated seed flickers between two rooms
float h2(vec2 p){ vec3 q = fract(vec3(p.xyx)*.1031); q += dot(q, q.yzx+33.33); return fract((q.x+q.y)*q.z); }
void vertex(){ op = VERTEX; on = NORMAL; oc = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz; seed = floor(MODEL_MATRIX[3].x*.37 + MODEL_MATRIX[3].z*.71); }
void fragment(){
	vec3 n = normalize(on); vec3 t = normalize(cross(vec3(0,1,0), n)+vec3(1e-5));
	vec2 p = vec2(use_uv ? UV.x : dot(op, t), op.y) - offs; vec2 q = p/room; vec2 c = floor(q); vec2 f = q - c;
	vec3 vd = normalize(op - oc); vec3 d = vec3(dot(vd,t)/room.x, vd.y/room.y, max(-dot(vd,n), .02)/3.4);
	d = normalize(d*vec3(1.0)); vec3 pos = vec3(f*2.0-1.0, -1.0); vec3 id = 1.0/d; vec3 k = abs(id) - pos*id; float km = min(min(k.x,k.y),k.z); pos += km*d;
	float it = clamp(pos.z*.5+.5, 0.0, 1.0); it = (1.0 - 1.0/(it+1.0))*2.0; vec2 iu = pos.xy*mix(1.0,.5,it)*.5+.5;
	float r1 = h2(c + seed*3.7), r2 = h2(c*1.7 + seed + 9.1), r3 = h2(c.yx*2.3 + seed + 4.4);
	float base = kind == 1 ? 8.0 : (kind == 2 ? 4.0 : 0.0); float cnt = kind == 1 ? 8.0 : 4.0; float idx = base + floor(r1*cnt*.999); if (kind == 0 && r1 > .86) idx = 7.0;
	vec2 cell = vec2(mod(idx,4.0), floor(idx/4.0)); iu.y = 1.0 - iu.y; if (r3 > .5) iu.x = 1.0 - iu.x;
	vec2 w = fwidth(q)*512.0; float lod = max(0.0, log2(max(w.x,w.y))); vec3 rm = textureLod(rooms, (cell + clamp(iu,.012,.988))/4.0, min(lod,6.0)).rgb;
	float on_ = step(r2, kind == 1 ? .88 : lit_ratio); vec3 warm = mix(vec3(1.0,.74,.46), vec3(.8,.92,1.0), kind == 2 ? step(.25,r3) : step(.82,r3));
	float cur = 0.0; if (kind == 0) { float cw = r3*.42; cur = max(step(f.x, cw), step(1.0-cw*.8, f.x)); cur = max(cur, step(1.0 - r1*r1*.7, f.y)); if (r2 > .93) cur = 1.0; } if (kind == 2) cur = step(1.0 - step(.45,r2)*r3*.8, f.y);
	float folds = kind == 2 ? .85+.15*step(.5,fract(q.y*28.0)) : .8+.2*sin(f.x*90.0); vec3 cc = mix(vec3(.75,.7,.62), vec3(.55,.6,.66), r1)*folds;
	float fr = pow(1.0 - clamp(dot(-vd, n),0.0,1.0), 4.0); float nightly = night*on_;
	vec3 inside = rm*(mix(.32, .06, night) + nightly*(kind == 1 ? 2.4 : 1.5))*mix(vec3(1.0),warm,night*.6);
	inside = mix(inside, cc*(.10*(1.0-night) + nightly*.55*warm), cur);
	ALBEDO = mix(vec3(.012,.016,.02), glass*.10, mirror)*(1.0-cur*.4) + cc*cur*.10; METALLIC = mirror*.6; ROUGHNESS = .045 + .03*r1; SPECULAR = .85;
	EMISSION = inside*glass*(1.0-fr)*(1.0 - mirror*.45);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX*MODEL_MATRIX*vec4(t*(r1-.5)+vec3(0,1,0)*(r2-.5),0.0)).xyz*.012);
}
