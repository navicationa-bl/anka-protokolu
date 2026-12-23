class_name Fx
## Combat and ambience effects. Emitters, meshes and materials are pooled and keyed, so a busy fight allocates almost nothing.
static var root: Node3D
static var _tex := {}
static var _mm := {}
static var _pool := {}
static var low := false # phones on the lowest setting: fewer particles, no extra layers
static func ghost_mat() -> ShaderMaterial:
	if not _mm.has("g2"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/ghost2.gdshader"); _mm["g2"] = m
	return _mm["g2"]
static func ok() -> bool: return root != null and is_instance_valid(root) and DisplayServer.get_name() != "headless"
# element -> [shadow tone, body, hot core]; tuned to stay readable in daylight
const PAL := {"kor": [Color(.50, .03, .0), Color(1, .25, .03), Color(1, .84, .42)], "akim": [Color(.13, .03, .60), Color(.50, .25, 1), Color(.88, .82, 1)], "ayaz": [Color(.01, .16, .55), Color(.16, .62, 1), Color(.86, .98, 1)], "bosluk": [Color(.17, .0, .16), Color(.95, .05, .44), Color(1, .74, .92)],
	"filiz": [Color(.01, .26, .10), Color(.18, .85, .24), Color(.88, 1, .68)], "isima": [Color(.62, .18, .0), Color(1, .54, .06), Color(1, .94, .68)], "fiz": [Color(.12, .22, .42), Color(.56, .78, 1), Color(1, 1, 1)]}
static func pal(c: Color) -> Array:
	for e in PAL: if DB.EL[e].c.is_equal_approx(c): return PAL[e]
	var h := Color.from_hsv(c.h, minf(1.0, c.s * 1.35), maxf(.55, c.v)); return [Color.from_hsv(c.h, minf(1.0, c.s * 1.3), .35), h, h.lerp(Color.WHITE, .72)]
static func mask(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load("res://assets/fx/%s.png" % n)
	return _tex[n]
static func smat(sh: String, P: Array, tex := "sweep", tn := "sweep") -> ShaderMaterial:
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/%s.gdshader" % sh); s.set_shader_parameter(tn, mask(tex)); s.set_shader_parameter("deep", P[0]); s.set_shader_parameter("tint", P[1]); s.set_shader_parameter("core", P[2]); return s
static func spark_tex() -> Texture2D:
	if not _tex.has("s"): var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, .5), Color(1, 1, 1, .1), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0, .1, .42, 1]); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(.5, 0); t.width = 64; t.height = 64; _tex["s"] = t
	return _tex["s"]
static func smoke_tex() -> Texture2D:
	if not _tex.has("m"):
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8); var n := FastNoiseLite.new(); n.frequency = .035; n.fractal_octaves = 4
		for y in 128:
			for x in 128: var d := Vector2(x - 64, y - 64).length() / 64.0; im.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 1.6 * (.5 + n.get_noise_2d(x, y)), 0, 1)))
		im.generate_mipmaps(); _tex["m"] = ImageTexture.create_from_image(im)
	return _tex["m"]
static func pmat(c: Color, add := true, tex := "s", e := 3.0, streak := false) -> StandardMaterial3D:
	var k := "%s%s%s%s%s" % [c.to_html(), add, tex, e, streak]
	if _mm.has(k): return _mm[k]
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX; m.vertex_color_use_as_albedo = true
	m.albedo_texture = spark_tex() if tex == "s" else smoke_tex(); m.albedo_color = Color(c.r * e, c.g * e, c.b * e, c.a) if add else c; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.no_depth_test = false; m.disable_fog = add; m.proximity_fade_enabled = tex == "m"; m.proximity_fade_distance = .6
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = .6; m.distance_fade_max_distance = 3.2
	if streak: m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mm[k] = m; return m

# ---------------------------------------------------------------- pooled emitters
## name -> [mask, count, life, width, height, speed min, speed max, damping, gravity, spread, aligned, additivity, gain, emission radius, upward bias]
const SP := {
	"sparks": ["spark", 18, .30, .055, .62, 5.0, 17.0, 16.0, -16.0, 180, true, .85, 3.0, .05, 0.0], "sparks_big": ["spark", 34, .40, .075, .95, 7.0, 26.0, 20.0, -18.0, 180, true, .85, 3.0, .15, .25],
	"star": ["star", 1, .13, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0, false, .95, 3.2, 0.0, 0.0], "ringb": ["ring", 1, .24, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0, false, .75, 1.8, 0.0, 0.0],
	"kor": ["flame", 14, .55, .9, 1.5, .6, 4.0, 2.0, 3.5, 70, false, .72, 2.2, .5, 1.0], "akim": ["bolt", 7, .22, 1.3, 1.9, 0.0, .6, 0.0, 0.0, 180, false, .85, 3.0, .7, 0.0], "ayaz": ["shard", 14, .62, .26, .80, 3.0, 9.0, 9.0, -11.0, 180, true, .40, 1.7, .3, .5],
	"bosluk": ["ink", 9, .52, .75, .75, 1.0, 5.0, 6.0, -1.0, 180, false, .12, 1.3, .3, 0.0], "filiz": ["petal", 16, 1.1, .20, .42, 2.0, 6.5, 5.0, -1.6, 180, false, .30, 1.5, .4, .4], "isima": ["plume", 12, .95, .34, .74, 2.0, 7.0, 6.0, -.8, 180, false, .55, 2.0, .35, .5], "fiz": ["puff", 6, .45, .9, .9, 1.0, 3.5, 4.0, .4, 180, false, .05, .9, .2, .2],
	"embers": ["spark", 26, 1.3, .035, .12, .6, 3.4, 1.0, 2.4, 60, true, .9, 3.4, 1.0, 1.0], "dust": ["puff", 12, .95, 1.5, 1.5, 2.0, 6.5, 6.0, .5, 180, false, .0, .62, .6, .15], "mist": ["puff", 10, 1.1, 2.0, 2.0, .6, 3.0, 2.0, .5, 180, false, .35, .75, 1.0, .1],
	"motes": ["star", 22, .9, .16, .16, 1.0, 5.0, 4.0, 1.2, 180, false, .95, 2.6, .6, .5], "step": ["puff", 3, .5, .55, .55, .3, 1.2, 1.0, .5, 80, false, .0, .55, .1, .8]}
const STEPS := [.35, .5, .7, 1.0, 1.4, 2.0, 2.8, 4.0, 5.6, 8.0]
static func ps(n: String, P: Array, pos: Vector3, k := 1.0, dir := Vector3.ZERO, spread := -1.0, amt := 1.0) -> void:
	if not ok(): return
	var S: Array = SP[n]; var q: float = STEPS[-1]
	for s in STEPS: if s >= k * .85: q = s; break
	var cnt := maxi(1, int(S[1] * amt * (.5 if low else 1.0))); var key := "%s|%s|%.1f|%d|%.0f" % [n, (P[1] as Color).to_html(false), q, cnt, spread]
	var p := _take(key)
	if p == null:
		p = GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.spread = spread if spread >= 0.0 else S[9]; var sk := sqrt(q); m.initial_velocity_min = S[5] * sk; m.initial_velocity_max = S[6] * sk; m.gravity = Vector3(0, S[8], 0); m.damping_min = S[7] * sk * .6; m.damping_max = S[7] * sk * 1.2; m.scale_min = .55; m.scale_max = 1.25; m.lifetime_randomness = .35 if S[1] > 1 else 0.0
		if S[13] > 0.0: m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = S[13] * q
		if not S[10]: m.angle_min = -180.0 if n not in ["kor", "akim"] else -28.0; m.angle_max = 180.0 if n not in ["kor", "akim"] else 28.0
		if n in ["filiz", "isima"]: m.angular_velocity_min = -220.0; m.angular_velocity_max = 220.0; m.turbulence_enabled = not low; m.turbulence_noise_strength = 1.4; m.turbulence_noise_scale = 3.0
		var cu := Curve.new(); var big: bool = S[0] in ["puff", "ink"]; cu.add_point(Vector2(0, .35 if big else .25 if n in ["star", "ringb"] else 1.0)); cu.add_point(Vector2(.22 if big or n in ["star", "ringb"] else .5, .85 if big else 1.0)); cu.add_point(Vector2(1, 1.5 if big else 1.25 if n == "ringb" else .15)); var ct := CurveTexture.new(); ct.curve = cu; m.scale_curve = ct
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0, .6, 1]); g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt
		var sm := smat("fxp", P, S[0], "tex"); sm.set_shader_parameter("add", S[11]); sm.set_shader_parameter("gain", S[12]); sm.set_shader_parameter("cells", 1.0 if S[0] == "ring" else 2.0); sm.set_shader_parameter("align", S[10]); sm.set_shader_parameter("erode", .0 if S[0] in ["spark", "star", "bolt"] else .8); sm.set_shader_parameter("flicker", 1.0 if S[0] == "bolt" else 0.0)
		var qm := QuadMesh.new(); qm.size = Vector2(S[3], S[4]) * q; qm.material = sm
		if S[10]: p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
		p.process_material = m; p.draw_pass_1 = qm; p.amount = cnt; p.lifetime = S[2]; p.one_shot = true; p.explosiveness = .94; p.fixed_fps = 0; p.interpolate = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; p.visibility_aabb = AABB(Vector3(-12, -8, -12), Vector3(24, 20, 24)); root.add_child(p); _pool[key].append([p, 0]); p.set_meta("k", key)
	var d := dir if dir != Vector3.ZERO else Vector3.UP; if dir == Vector3.ZERO and S[14] > 0.0: d = Vector3.UP
	(p.process_material as ParticleProcessMaterial).direction = d; p.global_position = pos; p.restart(); _busy(key, p, int(S[2] * 1000.0) + 60)
## A burning camp fire: flames, sparks and smoke that never stop until the node is freed.
static func loop_fire(k := 1.0) -> Node3D:
	var n := Node3D.new()
	for S in [["flame", 16, .7, Vector2(.55, .95), 1.1, 2.0, .16, .72, 2.4], ["spark", 14, 1.5, Vector2(.03, .10), 1.4, 3.2, .3, .9, 3.4], ["puff", 6, 2.2, Vector2(1.0, 1.0), 1.0, 1.6, .2, 0.0, .28]]:
		var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 14.0 if S[0] != "spark" else 32.0; m.initial_velocity_min = S[4] * k; m.initial_velocity_max = S[5] * k; m.gravity = Vector3(0, .6, 0); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = S[6] * k; m.angle_min = -25.0; m.angle_max = 25.0; m.scale_min = .6; m.scale_max = 1.2; m.turbulence_enabled = S[0] == "spark"; m.turbulence_noise_strength = .8
		var cu := Curve.new(); cu.add_point(Vector2(0, .3)); cu.add_point(Vector2(.3, 1.0)); cu.add_point(Vector2(1, .1 if S[0] != "puff" else 1.8)); var ct := CurveTexture.new(); ct.curve = cu; m.scale_curve = ct; var g := Gradient.new(); g.offsets = PackedFloat32Array([0, .15, .6, 1]); g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt
		var sm := smat("fxp", PAL.kor, S[0], "tex"); sm.set_shader_parameter("add", S[7]); sm.set_shader_parameter("gain", S[8]); sm.set_shader_parameter("cells", 2.0); sm.set_shader_parameter("align", S[0] == "spark"); sm.set_shader_parameter("erode", .0 if S[0] == "spark" else .8); var qm := QuadMesh.new(); qm.size = S[3] * k; qm.material = sm; if S[0] == "spark": p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
		p.process_material = m; p.draw_pass_1 = qm; p.amount = S[1]; p.lifetime = S[2]; p.preprocess = S[2]; p.position.y = .18 if S[0] != "puff" else 1.0; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(p)
	return n
static func _take(key: String) -> Node3D:
	if not _pool.has(key): _pool[key] = []
	var L: Array = _pool[key]; var now := Time.get_ticks_msec()
	for e in L: if is_instance_valid(e[0]) and e[1] < now: return e[0]
	if L.size() >= 10: L.sort_custom(func(a, b): return a[1] < b[1]); return L[0][0] if is_instance_valid(L[0][0]) else null
	return null
static func _busy(key: String, n: Node, ms: int) -> void:
	for e in _pool[key]: if e[0] == n: e[1] = Time.get_ticks_msec() + ms
static func reset() -> void: _pool.clear()
## Generic burst kept for ambience and machines: maps onto the closest pooled emitter.
static func burst(pos: Vector3, c: Color, n := 18, speed := 6.0, size := .16, life := .5, _grav := -6.0, add := true, tex := "s", dir := Vector3.ZERO, spread := -1.0) -> void:
	if not ok(): return
	var P := pal(c)
	if tex == "m" and not add: ps("dust", [c * .35, Color(c.r, c.g, c.b), Color(c.r, c.g, c.b).lightened(.3)], pos, clampf(size / 1.5, .35, 4.0), dir, spread, clampf(n / 12.0, .3, 2.0))
	elif tex == "m": ps("kor", P, pos, clampf(size * .9, .5, 3.0), dir, spread, clampf(n / 14.0, .5, 3.0))
	elif speed < 2.6 or life > .85: ps("motes", P, pos, clampf(size / .16, .5, 3.0), dir, spread, clampf(n / 22.0, .2, 2.0))
	else: ps("sparks", P, pos, clampf(speed / 7.0, .5, 2.8), dir, spread, clampf(n / 18.0, .3, 2.0))

# ---------------------------------------------------------------- blade sweeps
## Crescent strip: full width in the middle, sharp at both ends, slightly coned so it never turns edge-on.
static func arc_mesh(r1: float, w: float, deg: float, cone := .16) -> ArrayMesh:
	var k := "a%.1f_%.2f_%.0f_%.2f" % [r1, w, deg, cone]
	if _mm.has(k): return _mm[k]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := maxi(28, int(deg / 4.0)); var R := 4
	for i in n + 1:
		var t := float(i) / n; var a := deg_to_rad(-deg * .5 + deg * t); var d := Vector3(sin(a), 0, -cos(a)); var ww := w * (pow(sin(PI * clampf(t, .001, .999)), .55) if deg < 350.0 else 1.0)
		for j in R + 1: var v := float(j) / R; st.set_uv(Vector2(t, v)); st.set_normal(Vector3.UP); st.add_vertex(d * (r1 - ww * (1.0 - v)) + Vector3.UP * (1.0 - v) * (1.0 - v) * ww * cone)
	for i in n: for j in R: var o := i * (R + 1) + j; for q in [o, o + 1, o + R + 2, o, o + R + 2, o + R + 1]: st.add_index(q)
	_mm[k] = st.commit(); return _mm[k]
static func _flash(m: Mesh, mat: ShaderMaterial, xf: Transform3D, dur: float, delay := 0.0) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = m; o.material_override = mat; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; root.add_child(o); o.global_transform = xf; o.visible = delay <= 0.0
	var tw := o.create_tween(); if delay > 0.0: tw.tween_interval(delay); tw.tween_callback(func(): o.visible = true)
	tw.tween_method(func(v): mat.set_shader_parameter("k", v), 0.0, 1.0, dur); tw.tween_callback(o.queue_free); return o
## Sweep in the plane with normal n around c; `mid` is where the middle of the crescent points.
static func sweep(c: Vector3, n: Vector3, mid: Vector3, col: Color, r := 2.6, deg := 200.0, dur := .30, heavy := false) -> void:
	if not ok(): return
	var cam := root.get_viewport().get_camera_3d(); n = n.normalized()
	if cam: # tip the plane towards the viewer when it would be seen edge-on
		var v := (cam.global_position - c).normalized(); var a := n.dot(v); if absf(a) < .34: n = (n + v * (.34 - absf(a)) * (1.0 if a >= 0.0 else -1.0) * 1.15).normalized()
	mid = (mid - n * mid.dot(n)).normalized(); if mid.length() < .5: mid = n.cross(Vector3.UP).normalized()
	var b := Basis(n.cross(-mid).normalized(), n, -mid).orthonormalized(); var P := pal(col); var xf := Transform3D(b, c)
	var m := smat("slash", P); m.set_shader_parameter("dir", -1.0); m.set_shader_parameter("seed", randf()); m.set_shader_parameter("gain", 2.1 if heavy else 1.7); _flash(arc_mesh(snappedf(r, .2), snappedf(r * (.62 if heavy else .5), .1), snappedf(deg, 20.0)), m, xf, dur)
	if low: return
	var m2 := smat("slash", [P[1], P[2], Color.WHITE]); m2.set_shader_parameter("dir", -1.0); m2.set_shader_parameter("seed", randf()); m2.set_shader_parameter("dens", .75); m2.set_shader_parameter("gain", 1.2); _flash(arc_mesh(snappedf(r * 1.1, .2), snappedf(r * .16, .1), snappedf(deg * .86, 20.0)), m2, Transform3D(b.rotated(b.x.normalized(), .10), c + n * .08), dur * .8, .015)
	if heavy: var m3 := smat("slash", P); m3.set_shader_parameter("dir", -1.0); m3.set_shader_parameter("seed", randf()); m3.set_shader_parameter("dens", .6); _flash(arc_mesh(snappedf(r * .74, .2), snappedf(r * .3, .1), snappedf(deg, 20.0)), m3, Transform3D(b.rotated(b.z.normalized(), .22), c - n * .1), dur * 1.15, .03)
## Lunging pierce: a long lance of light with a cone of pressure around it.
static func thrust(a: Vector3, dir: Vector3, col: Color, L := 4.6, w := .5, dur := .22) -> void:
	if not ok(): return
	var P := pal(col); ribbon(a, a + dir * L, P, w, dur); ribbon(a + dir * L * .25, a + dir * L * 1.12, [P[1], P[2], Color.WHITE], w * .28, dur * .8); ps("sparks", P, a + dir * L * .8, 1.0, dir, 16.0, .8)
	if not low: var m := smat("fxground", P, "ring", "tex"); m.set_shader_parameter("mode", 0); var x := dir.cross(Vector3.UP).normalized(); for i in 2: var o := _flash(_disc(), m if i == 0 else m.duplicate(), Transform3D(Basis(x, dir, x.cross(dir)).scaled_local(Vector3.ONE * w * (1.5 - i * .5)), a + dir * L * (.45 + .35 * i)), dur * 1.1, i * .03); o.create_tween().tween_property(o, "scale", Vector3.ONE * w * (4.0 - i * 1.4), dur).set_ease(Tween.EASE_OUT)
static func slash(t: Transform3D, c: Color, r := 2.6, deg := 160.0, dur := .30, tilt := 0.0, flip := false) -> void:
	# simple sweep in front of a body (enemies, remote players)
	var x := t.rotated_local(Vector3.FORWARD, tilt); sweep(x.origin, x.basis.y * (-1.0 if flip else 1.0), -x.basis.z, c, r, maxf(deg, 140.0), dur)
static func _quad() -> ArrayMesh:
	if _mm.has("quad"): return _mm["quad"]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: st.set_uv(Vector2(v[0] * .5 + .5, v[1])); st.set_normal(Vector3.BACK); st.add_vertex(Vector3(v[0], v[1], 0))
	_mm["quad"] = st.commit(); return _mm["quad"]
static func _disc() -> ArrayMesh:
	if _mm.has("disc"): return _mm["disc"]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: st.set_uv(Vector2(v[0], v[1]) * .5 + Vector2(.5, .5)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(v[0], 0, v[1]))
	_mm["disc"] = st.commit(); return _mm["disc"]
## Camera-facing ribbon from a to b.
static func ribbon(a: Vector3, b: Vector3, P: Array, w := .3, dur := .2, shaft := false, delay := 0.0) -> void:
	if not ok(): return
	var d := b - a; var L := d.length()
	if L < .05: return
	var cam := root.get_viewport().get_camera_3d(); var y := d / L; var v := (cam.global_position - (a + b) * .5).normalized() if cam else Vector3.BACK; var x := y.cross(v).normalized(); if x.length() < .5: x = y.cross(Vector3.UP).normalized()
	var m := smat("beam", P); m.set_shader_parameter("rep", L * .07); m.set_shader_parameter("shaft", 1.0 if shaft else 0.0); _flash(_quad(), m, Transform3D(Basis(x * w, y * L, x.cross(y)), a), dur, delay)

# ---------------------------------------------------------------- ground marks
static func _ground(p: Vector3) -> Transform3D:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * .6, p + Vector3.DOWN * 7.0, 1); var h := root.get_world_3d().direct_space_state.intersect_ray(q); var n: Vector3 = h.normal if h else Vector3.UP; var o: Vector3 = h.position if h else p
	if n.y < .5: n = Vector3.UP
	var x := n.cross(Vector3.FORWARD).normalized(); return Transform3D(Basis(x, n, x.cross(n)).rotated(n, randf() * TAU), o + n * .06)
static func mark(pos: Vector3, c: Color, mode: int, r: float, dur: float, delay := 0.0) -> void:
	# 0 shock ring, 1 sigil, 2 cracks
	if not ok(): return
	var x := _ground(pos); var m := smat("fxground", pal(c), ["ring", "circle", "crack"][mode], "tex"); m.set_shader_parameter("mode", mode); m.render_priority = mode - 2; x.origin += x.basis.y * (.02 * (2 - mode)); var o := _flash(_disc(), m, x.scaled_local(Vector3(r, 1, r) * (Vector3(.15, 1, .15) if mode == 0 else Vector3.ONE)), dur, delay)
	if mode == 0:
		var tw := o.create_tween()
		if delay > 0.0: tw.tween_interval(delay)
		tw.tween_property(o, "scale", Vector3(r, 1, r), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
static func ring(pos: Vector3, c: Color, r := 5.0, dur := .5) -> void: mark(pos, c, 0, r, dur)
static func telegraph(pos: Vector3, yaw: float, r: float, deg: float, dur: float) -> void:
	if not ok(): return
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/telegraph.gdshader"); var o := _flash(arc_mesh(snappedf(r, .1), snappedf(r, .1) - .01, 360.0 if deg >= 350.0 else deg, 0.0), m, Transform3D(Basis(Vector3.UP, yaw), pos + Vector3.UP * .1), dur + .06); o.name = "tele"

# ---------------------------------------------------------------- light, numbers, hits
static func light(pos: Vector3, c: Color, e := 6.0, r := 9.0, dur := .3) -> void:
	if not ok() or low: return
	var p: OmniLight3D = _take("light")
	if p == null: p = OmniLight3D.new(); p.light_specular = .6; root.add_child(p); _pool["light"].append([p, 0])
	p.light_color = c; p.light_energy = e; p.omni_range = r; p.global_position = pos; p.visible = true; _busy("light", p, int(dur * 1000) + 30); var tw := p.create_tween(); tw.tween_property(p, "light_energy", 0.0, dur).set_ease(Tween.EASE_IN); tw.tween_callback(func(): if _pool.get("light", []).any(func(x): return x[0] == p and x[1] <= Time.get_ticks_msec() + 40): p.visible = false)
static func number(pos: Vector3, v: int, c: Color, crit := false, txt := "") -> void:
	if not ok(): return
	var P := pal(c); var l := Label3D.new(); l.text = txt if txt != "" else str(v); l.font = UiKit.font("bold"); l.font_size = 104 if txt != "" else 112 if crit else 68; l.outline_size = 22; l.modulate = P[2] if c.s > .12 else Color(1, 1, 1); l.outline_modulate = Color((P[0] as Color).r * .55, (P[0] as Color).g * .55, (P[0] as Color).b * .55, .95) if c.s > .12 else Color(.05, .07, .12, .92); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.fixed_size = true; l.pixel_size = .00052; l.render_priority = 10; l.outline_render_priority = 9; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; root.add_child(l); var a := randf() * TAU; l.global_position = pos + Vector3(cos(a) * .45, randf_range(0, .35), sin(a) * .45)
	l.scale = Vector3.ONE * (2.5 if crit else 1.9); var up := randf_range(.45, .75); var tw := l.create_tween().set_parallel(); tw.tween_property(l, "scale", Vector3.ONE * (1.12 if crit else 1.0), .13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(l, "global_position", l.global_position + Vector3(cos(a) * .5, up, sin(a) * .5), .6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_property(l, "scale", Vector3.ONE * .6, .22).set_delay(.45); tw.tween_property(l, "modulate:a", 0.0, .2).set_delay(.46); tw.tween_property(l, "outline_modulate:a", 0.0, .2).set_delay(.46); tw.chain().tween_callback(l.queue_free)
static func beam(a: Vector3, b: Vector3, c: Color, w := .05, dur := .12) -> void: ribbon(a, b, pal(c), w * 3.2, dur + .05)
## Contact flash: a hard star, a cut along the blade direction, sparks thrown past the target and a few element motes.
static func hit(pos: Vector3, el: String, big := false, dir := Vector3.ZERO, cut := Vector3.ZERO) -> void:
	if not ok(): return
	var P: Array = PAL[el]; ps("star", P, pos, 2.8 if big else 1.7); ps("sparks_big" if big else "sparks", P, pos, 1.0, dir, 52.0 if dir != Vector3.ZERO else 180.0)
	if cut != Vector3.ZERO: var h := cut.normalized() * (1.9 if big else 1.25); ribbon(pos - h, pos + h, [P[1], P[2], Color.WHITE], .13 if big else .08, .16)
	if el != "fiz": ps(el, P, pos, 1.0 if big else .7, dir * .5 + Vector3.UP * .5 if dir != Vector3.ZERO else Vector3.ZERO, -1.0, 1.0 if big else .55)
	if big: ps("ringb", P, pos, 2.8)
	light(pos, P[1], 7.0 if big else 3.5, 7.0, .16)
static func element_burst(pos: Vector3, el: String, r := 6.0) -> void:
	if not ok(): return
	var P: Array = PAL[el]; var c: Color = DB.EL[el].c; var g := _ground(pos).origin; var k := r / 5.0; var up := g + Vector3.UP * .4
	mark(pos, c, 0, r, .55); mark(pos, c, 0, r * .62, .38, .05); ps("star", P, pos + Vector3.UP * .6, clampf(r * .9, 2.0, 5.6)); ps("sparks_big", P, up, clampf(k, .7, 2.0)); light(pos + Vector3.UP * 1.5, P[1], 7.0, r * 2.0, .40)
	if r >= 4.0: mark(pos, c, 2, r * .62, 1.7); ps("dust", [Color(.10, .09, .09), Color(.36, .33, .31), Color(.62, .58, .54)], up, clampf(k, .7, 2.0))
	match el:
		"kor": ps("kor", P, up, clampf(k * 1.5, 1.0, 2.8), Vector3.UP, 60.0, 2.0); ps("embers", P, up, clampf(k, .7, 2.0)); ps("dust", [Color(.03, .02, .02), Color(.12, .08, .07), Color(.8, .25, .05)], up + Vector3.UP, clampf(k * 1.2, .7, 2.8), Vector3.UP, 50.0, .7)
		"akim":
			ps("akim", P, up + Vector3.UP * .6, clampf(k * 1.5, 1.0, 2.8), Vector3.ZERO, -1.0, 1.6); ps("motes", P, up, clampf(k, 1.0, 2.0))
			for i in (1 if low else 3): var a := i * 2.1 + randf(); var b := g + Vector3(cos(a), 0, sin(a)) * r * .55; bolt(b + Vector3(randf_range(-1, 1), 6.5, randf_range(-1, 1)), b, P, .55, .20, i * .05)
		"ayaz": ps("ayaz", P, up, clampf(k * 1.5, 1.0, 2.8), Vector3.UP, 62.0, 1.8); ps("mist", P, up, clampf(k, .7, 2.0)); crystals(g, P, r * .6)
		"bosluk": ps("bosluk", P, up + Vector3.UP * .5, clampf(k * 1.4, 1.0, 2.8), Vector3.ZERO, -1.0, 1.5); ps("mist", [Color(.02, 0, .03), Color(.18, .02, .14), P[1]], up, clampf(k, .7, 2.0)); ps("ringb", P, pos + Vector3.UP * .8, clampf(r, 2.0, 5.6))
		"filiz": ps("filiz", P, up, clampf(k * 1.2, 1.0, 2.0), Vector3.UP, 75.0, 2.2); ps("motes", P, up, clampf(k * 1.2, 1.0, 2.0), Vector3.UP, 60.0); mark(pos, c, 1, r * .8, 1.3)
		"isima": ps("isima", P, up, clampf(k * 1.2, 1.0, 2.0), Vector3.UP, 70.0, 2.0); ribbon(g, g + Vector3.UP * (4.0 + r), P, clampf(r * .22, .5, 2.0), .5, true); ps("motes", P, up, clampf(k * 1.2, 1.0, 2.0), Vector3.UP, 50.0)
		"fiz": ps("fiz", [Color(.10, .11, .13), Color(.45, .47, .52), Color(.9, .95, 1)], up, clampf(k * 1.2, 1.0, 2.0), Vector3.ZERO, -1.0, 1.4)
## Jagged lightning between two points.
static func bolt(a: Vector3, b: Vector3, P: Array, w := .5, dur := .2, delay := 0.0) -> void:
	if not ok(): return
	var cam := root.get_viewport().get_camera_3d(); var d := b - a; var L := d.length(); var y := d / maxf(L, .01); var v := (cam.global_position - a).normalized() if cam else Vector3.BACK; var x := y.cross(v).normalized(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := clampi(int(L * 1.6), 5, 16); var pts := []
	for i in n + 1: var t := float(i) / n; pts.append(d * t + x * randf_range(-1, 1) * L * .055 * sin(PI * t) + v * randf_range(-1, 1) * L * .02)
	for i in n: for q in [[0, -1], [0, 1], [1, 1], [0, -1], [1, 1], [1, -1]]: st.set_uv(Vector2(q[1] * .5 + .5, .1 + .8 * float(i + q[0]) / n)); st.set_normal(Vector3.UP); st.add_vertex(pts[i + q[0]] + x * q[1] * w)
	var m := smat("beam", P); m.set_shader_parameter("gain", 3.0); _flash(st.commit(), m, Transform3D(Basis(), a), dur, delay); light(b + Vector3.UP * .5, P[1], 8.0, 9.0, .15)
## Ice that bursts out of the ground in a crown and melts away.
static func crystals(p: Vector3, P: Array, r: float) -> void:
	if not ok(): return
	if not _mm.has("cry"): var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = .5; c.height = 1.0; c.radial_segments = 5; c.rings = 1; _mm["cry"] = c
	var k := "crym" + (P[1] as Color).to_html()
	if not _mm.has(k): var s := StandardMaterial3D.new(); s.albedo_color = (P[1] as Color).lerp(Color.WHITE, .45); s.roughness = .08; s.metallic_specular = .9; s.emission_enabled = true; s.emission = P[1]; s.emission_energy_multiplier = .55; s.rim_enabled = true; s.rim = 1.0; s.rim_tint = .2; _mm[k] = s
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _mm["cry"]; var n := 8 if low else 16; mm.instance_count = n; var cam := root.get_viewport().get_camera_3d(); var cp := cam.global_position if cam else p + Vector3.UP * 99.0
	for i in n: var a := TAU * i / n + randf() * .3; var q := r * randf_range(.45, 1.0); var h := randf_range(.7, 1.7) * clampf(r / 3.0, .6, 1.25); h *= .22 if cp.distance_to(p + Vector3(cos(a) * q, .6, sin(a) * q)) < 3.6 else 1.0; var up := (Vector3.UP + Vector3(cos(a), 0, sin(a)) * randf_range(.35, .75)).normalized(); var x := up.cross(Vector3.FORWARD).normalized(); mm.set_instance_transform(i, Transform3D(Basis(x, up, x.cross(up)).scaled_local(Vector3(h * .26, h, h * .26)), Vector3(cos(a) * q, h * .32, sin(a) * q)))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = _mm[k]; root.add_child(o); o.global_position = p; o.scale = Vector3(1, .01, 1); var tw := o.create_tween(); tw.tween_property(o, "scale", Vector3.ONE, .09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_interval(.75); tw.tween_property(o, "scale", Vector3(.9, .01, .9), .35).set_ease(Tween.EASE_IN); tw.tween_callback(o.queue_free)
## Fading copy of a character in its current pose.
static func ghost(v: CharVisual, c: Color, dur := .32) -> void:
	if ok() and v: v.ghost(c, dur)

# ---------------------------------------------------------------- screen accents (read by shaders/post.gdshader)
static var post := {"blur": 0.0, "split": 0.0, "lines": 0.0, "flash": 0.0, "focus": 0.0, "slow": 0.0, "hurt": 0.0}
static var hold := {"focus": 0.0, "slow": 0.0, "lines": 0.0}
const FADE := {"blur": 5.0, "split": 6.0, "lines": 4.0, "flash": 7.0, "focus": 3.5, "slow": 4.0, "hurt": 2.2}
static var tint := Color(1, .6, .2)
static func pulse(k: String, v: float) -> void: post[k] = maxf(post[k], v)
