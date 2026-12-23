class_name Prop extends Node3D
## Objects heroes bring into a fight: bell, stars, black sun, spirit tree, ice wall, claws. Meshes are built once and shared.
var kind := ""; var t := 0.0; var gone := false; var mi: MeshInstance3D; var spin := 0.0; var sw := 0.0
static var _c := {}
static func glow_mat(c: Color, e := 2.0) -> StandardMaterial3D:
	var k := "g%s%.1f" % [c.to_html(), e]
	if not _c.has(k): var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c.r * e, c.g * e, c.b * e); _c[k] = m
	return _c[k]
static func lathe(P: Array, n := 28) -> ArrayMesh:
	# profile of [radius, y]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	for i in P.size(): for j in n + 1: var a := TAU * j / n; st.set_uv(Vector2(float(j) / n * 3.0, float(i) / P.size())); st.add_vertex(Vector3(cos(a) * P[i][0], P[i][1], sin(a) * P[i][0]))
	for i in P.size() - 1: for j in n: var o := i * (n + 1) + j; for q in [o, o + n + 1, o + n + 2, o, o + n + 2, o + 1]: st.add_index(q)
	st.generate_normals(); return st.commit()
static func bronze() -> StandardMaterial3D:
	if not _c.has("br"): var m := StandardMaterial3D.new(); m.albedo_color = Color(.23, .155, .085); m.metallic = .8; m.roughness = .46; m.emission_enabled = true; m.emission = Color(1, .28, .06); m.emission_energy_multiplier = .03; m.rim_enabled = true; m.rim = .35; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _c.br = m
	return _c.br
static func _new(k: String) -> Prop: var p := Prop.new(); p.kind = k; p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; return p
func _add(m: Mesh, mat: Material, xf := Transform3D(), par: Node3D = null) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = m; o.material_override = mat; o.transform = xf; (par if par else self).add_child(o); return o
static func bell() -> Prop:
	var p := _new("bell"); if not _c.has("bell"): _c.bell = lathe([[0.0, .98], [.10, .97], [.16, .92], [.19, .83], [.215, .82], [.215, .78], [.20, .77], [.235, .52], [.26, .42], [.285, .41], [.29, .36], [.275, .35], [.30, .26], [.36, .13], [.40, .12], [.43, .06], [.45, 0.0], [.41, .02], [.27, .26], [.20, .52], [.05, .86]])
	var h := Node3D.new(); h.position.y = 1.05; p.add_child(h); p.mi = p._add(_c.bell, bronze(), Transform3D(Basis(), Vector3(0, -.95, 0)), h); var s := SphereMesh.new(); s.radius = .09; s.height = .18; p._add(s, glow_mat(Color(1, .45, .12), 2.5), Transform3D(Basis(), Vector3(0, -.95, 0)), h); var l := OmniLight3D.new(); l.light_color = Color(1, .45, .15); l.light_energy = .9; l.omni_range = 4.0; l.position.y = .3; p.add_child(l); p.scale = Vector3.ONE * .01; return p
func ring() -> void: sw = 1.0; Fx.ring(global_position + Vector3.UP * .2, Color(1, .5, .15), 3.4, .5)
static func star() -> Prop:
	var p := _new("star")
	if not _c.has("star"):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var T := Vector3(0, .17, 0); var B := -T; var R := []
		for i in 8: var a := i * PI / 4.0; R.append(Vector3(cos(a), 0, sin(a)) * (.11 if i % 2 == 0 else .035))
		for i in 8: for v in [T, R[(i + 1) % 8], R[i], B, R[i], R[(i + 1) % 8]]: st.add_vertex(v)
		st.generate_normals(); _c.star = st.commit()
	p._add(_c.star, glow_mat(Color(.62, .85, 1), 2.2)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var q := QuadMesh.new(); q.size = Vector2(.6, .6); q.material = Fx.pmat(Color(.4, .65, 1), true, "s", 1.2); p._add(q, null).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return p
static func black_sun() -> Prop:
	var p := _new("sun"); var s := SphereMesh.new(); s.radius = 2.6; s.height = 5.2; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(.004, .006, .014); p._add(s, m); var q := QuadMesh.new(); q.size = Vector2(15, 15); var c := ShaderMaterial.new(); c.shader = load("res://shaders/corona.gdshader"); p._add(q, c).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.scale = Vector3.ONE * .01; return p
static func ghost_tree() -> Prop:
	var p := _new("tree")
	if not _c.has("tree"):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var tips := []; var rng := RandomNumberGenerator.new(); rng.seed = 7; _branch(st, rng, Vector3.ZERO, Vector3.UP, 2.6, .30, 0, tips); st.generate_normals(); _c.tree = st.commit(); _c.tips = tips
	var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/spirit.gdshader"); bm.set_shader_parameter("nz", SkyKit.noise_tex()); p._add(_c.tree, bm); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var lq := QuadMesh.new(); lq.size = Vector2(1.5, 1.5); mm.mesh = lq; var L: Array = _c.tips; mm.instance_count = L.size() * 5; var k := 0
	for q: Vector3 in L: for i in 5: mm.set_instance_color(k, Color(1.1, 2.6, .9).lerp([Color(2.6, 3.0, .9), Color(4.6, 1.7, .5), Color(.8, 3.0, 1.6)][k % 3], randf())); mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(randf() * 6, randf() * 6, randf() * 6)), q + Vector3(randf_range(-1.0, 1.0), randf_range(-.6, .6), randf_range(-1.0, 1.0)))); k += 1
	var lm := StandardMaterial3D.new(); lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.albedo_texture = load("res://assets/world/folia.png"); lm.uv1_scale = Vector3(.25, .5, 1); lm.albedo_color = Color(.7, 1.7, .6); lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; lm.alpha_scissor_threshold = .3; lm.cull_mode = BaseMaterial3D.CULL_DISABLED; lm.blend_mode = BaseMaterial3D.BLEND_MODE_MIX; var lm2 := lm.duplicate(); lm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; lm2.blend_mode = BaseMaterial3D.BLEND_MODE_MIX; lm2.vertex_color_use_as_albedo = true; lm2.albedo_color = Color.WHITE; lm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = lm2; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(mmi); var l := OmniLight3D.new(); l.light_color = Color(.5, 1, .5); l.light_energy = 1.1; l.omni_range = 12.0; l.position.y = 4.0; p.add_child(l); p.scale = Vector3.ONE * .01; return p
static func _branch(st: SurfaceTool, rng: RandomNumberGenerator, a: Vector3, d: Vector3, L: float, r: float, lv: int, tips: Array) -> void:
	var b := a + d * L; var x := d.cross(Vector3(.31, .2, .93)).normalized(); var z := x.cross(d); var r2 := r * .66
	for i in 6: var u := i * TAU / 6.0; var w := (i + 1) * TAU / 6.0; var p0 := a + (x * cos(u) + z * sin(u)) * r; var p1 := a + (x * cos(w) + z * sin(w)) * r; var q0 := b + (x * cos(u) + z * sin(u)) * r2; var q1 := b + (x * cos(w) + z * sin(w)) * r2; for v in [p0, q1, p1, p0, q0, q1]: st.add_vertex(v)
	if lv >= 4: tips.append(b); return
	for i in (3 if lv < 2 else 2): var ang := rng.randf() * TAU; var nd := (d + (x * cos(ang) + z * sin(ang)) * rng.randf_range(.45, .95) + Vector3.UP * .12).normalized(); _branch(st, rng, b, nd, L * rng.randf_range(.62, .80), r2, lv + 1, tips)
static func ice_wall() -> Prop:
	var p := _new("wall"); if not _c.has("ice"): var c := CylinderMesh.new(); c.top_radius = 0.02; c.bottom_radius = .5; c.height = 1.0; c.radial_segments = 6; c.rings = 1; _c.ice = c; var s := ShaderMaterial.new(); s.shader = load("res://shaders/ice.gdshader"); s.set_shader_parameter("nz", SkyKit.noise_tex()); _c.icem = s
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _c.ice; mm.instance_count = 26
	for i in 26: var u := (i / 25.0 - .5) * 6.4; var hh := randf_range(1.6, 3.2) * (1.25 - absf(u) * .16); var up := (Vector3(u * .06 + randf_range(-.14, .14), 1, randf_range(-.22, .22))).normalized(); var x := up.cross(Vector3.FORWARD).normalized(); mm.set_instance_transform(i, Transform3D(Basis(x, up, x.cross(up)).scaled_local(Vector3(hh * .30, hh, hh * .30)), Vector3(u, hh * .40, -absf(u) * absf(u) * .07 + randf_range(-.2, .2))))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = _c.icem; p.add_child(o); var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(6.4, 3.0, .7); cs.shape = bx; cs.position.y = 1.5; b.add_child(cs); p.add_child(b); p.scale = Vector3(1, .01, 1); Fx.ps("mist", Fx.PAL.ayaz, p.position, 1.0); return p
static func claws(cv: CharVisual) -> Array:
	if not _c.has("claw"):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 8; var R := []
		for i in N + 1: var u := float(i) / N; var w := sin(pow(u, .55) * PI) * .016 + .001; var c := Vector3(0, -u * u * .07, 0) + Vector3(0, 0, u * .26); R.append([c + Vector3(0, w, 0), c + Vector3(w * .35, 0, 0), c - Vector3(0, w, 0), c - Vector3(w * .35, 0, 0)])
		for i in N: for k in 4: var j := (k + 1) % 4; for v: Vector3 in [R[i][k], R[i + 1][j], R[i + 1][k], R[i][k], R[i][j], R[i + 1][j]]: st.add_vertex(v)
		st.generate_normals(); _c.claw = st.commit(); var m := StandardMaterial3D.new(); m.albedo_color = Color(.12, .10, .14); m.metallic = .9; m.roughness = .25; m.emission_enabled = true; m.emission = Color(1, .15, .55); m.emission_energy_multiplier = .7; m.rim_enabled = true; _c.clawm = m
	var out := []
	for s in ["R_Hand", "L_Hand"]:
		var a := BoneAttachment3D.new(); a.bone_name = s; cv.sk.add_child(a); var r: bool = s == "R_Hand"; for i in 3: var o := MeshInstance3D.new(); o.mesh = _c.claw; o.material_override = _c.clawm; a.add_child(o); o.transform = Transform3D(Basis(Vector3(0, 0, -1) if r else Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0) if r else Vector3(1, 0, 0)), Vector3(-.115 if r else .115, .012, (i - 1) * .026))
		out.append(a)
	return out
func fade() -> void:
	if gone: return
	gone = true; for b in find_children("*", "CollisionShape3D", true, false): b.set_deferred("disabled", true)
	var tw := create_tween(); tw.tween_property(self, "scale", Vector3(.01, .01, .01) if kind != "wall" else Vector3(1, .01, 1), .4).set_ease(Tween.EASE_IN); tw.tween_callback(queue_free); if kind == "wall": Fx.ps("ayaz", Fx.PAL.ayaz, global_position + Vector3.UP, 1.8)
func _process(dt: float) -> void:
	t += dt
	if not gone and scale.x < .999 or kind == "wall" and scale.y < .999 and not gone: scale = scale.lerp(Vector3.ONE, 1.0 - exp(-(14.0 if kind != "tree" else 3.2) * dt)); if scale.distance_to(Vector3.ONE) < .005: scale = Vector3.ONE
	match kind:
		"bell": sw = maxf(0.0, sw - dt * .7); if mi: mi.get_parent().rotation.x = sin(t * 9.0) * sw * .5; rotation.y += dt * .3
		"star": rotation.y += dt * 3.0
