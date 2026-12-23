class_name World extends Node3D
## The Ash Age: baked chunks, height field, sky and mood of every region, the things a wanderer can touch.
static var inst: World
signal progress(p: float, what: String)
const W := "res://assets/world/"; const LAKE := 5.6
const REG := [ # name, subtitle, centre x z, radius, mood, music, ambience
	["KANDİLKALE", "Kaburgaların altındaki son şehir", 0, 0, 190, "kandil", "sehir_gece", {"amb_city": .5, "amb_wind": .25}],
	["FISILTI ORMANI", "Ağaçlar isimleri unutmaz", 368, -120, 205, "orman", "orman", {"amb_forest": .8, "amb_night": .5}],
	["KOR YARIĞI", "Anka'nın kanadığı yer", -372, -50, 205, "yarik", "corak", {"amb_wind": .8}],
	["BATIK MANASTIR", "Dualar suyun altında kaldı", 330, 318, 165, "manastir", "saray", {"amb_sea": .35, "amb_wind": .4, "amb_night": .3}],
	["KAFATASI TAHTI", "İlk kül buraya düştü", 0, -470, 105, "yuva", "saray", {"amb_wind": 1.0}],
	["ANKA'NIN BOYNU", "Kimse geri dönmedi", 0, -290, 130, "yuva", "corak", {"amb_wind": .9}],
	["TARİKAT OCAĞI", "Son Nefes'in dövüldüğü yer", -250, 118, 64, "ova", "tema", {"amb_wind": .4}],
	["KÜL KIYISI", "Denizin yandığı köy", -96, 462, 62, "ova", "corak", {"amb_sea": .7, "amb_wind": .6}]]
var arena := false; var headless := DisplayServer.get_name() == "headless"; var pts := {}; var night := .35; var hour := 21.0; var weather := "kul"; var weather_timer := 0.0; var ote_env: bool: get = _in_set
var env: Environment; var sun: DirectionalLight3D
var H: PackedFloat32Array; var surf: PackedByteArray; var data := {}; var q := 2; var mat: ShaderMaterial; var pmat: ShaderMaterial; var tmat: ShaderMaterial; var fmat: ShaderMaterial; var gfmat: ShaderMaterial; var smat: ShaderMaterial; var lights: PackedFloat32Array; var small := []; var grass := []; var pool := []; var parts := {}; var mood_now := {}; var mood_force := ""; var sky: WorldEnvironment; var _lt := 0.0; var _mk := ""; var _mt := {}; var _isl := {}
func _init() -> void: inst = self
# ---------------------------------------------------------------- story sets far above the map
var set_ := ""; var snap_mood := false; var land: Node3D; var sets := {}; var _set_data := {}; const SET_Y := {"mahzen": 1200.0, "ote": 1600.0}
func _in_set() -> bool: return set_ != ""
func set_org(n := "?") -> Vector3: return Vector3(0, SET_Y.get(set_ if n == "?" else n, 0.0), 0)
func use_set(n: String) -> void:
	if n == set_ or arena: return
	if n != "" and not sets.has(n): _make_set(n)
	set_ = n; for k in sets: sets[k].visible = k == n
	if land: land.visible = n == ""
	for i in grass: i[0].visible = n == ""
	if mist: mist.visible = n == ""
	snap_mood = true
func _make_set(n: String) -> void:
	if _set_data.is_empty(): _set_data = JSON.parse_string(FileAccess.get_file_as_string(W + "sets.json"))
	var d: Dictionary = _set_data[n]; var r := Node3D.new(); r.name = n; r.position = set_org(n); add_child(r); sets[n] = r; var b := StaticBody3D.new(); r.add_child(b)
	for h in d.hull:
		var v := PackedVector3Array(); var bb := AABB(Vector3(h[0][0], h[0][1], h[0][2]), Vector3.ZERO)
		for p in h: v.append(Vector3(p[0], p[1], p[2])); bb = bb.expand(v[-1])
		if v.size() < 4 or bb.size.length() < .3: continue
		var s := ConvexPolygonShape3D.new(); s.points = v; var c := CollisionShape3D.new(); c.shape = s; b.add_child(c)
	var la := PackedFloat32Array(); for l in d.light: la.append_array([l[0], l[1] + r.position.y, l[2], l[3], l[4], l[5], l[6]])
	_set_data[n + "_l"] = la
	if headless: return
	_mi(load(W + "s/%s.res" % n), mat, r)
	if n == "mahzen":
		var gm := StandardMaterial3D.new(); gm.albedo_color = Color(.75, .62, .55, .10); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.roughness = .06; gm.metallic_specular = .9; gm.emission_enabled = true; gm.emission = Color(1, .35, .1); gm.emission_energy_multiplier = .035; var qm := QuadMesh.new(); qm.size = Vector2(1.18, 2.24)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = qm; mm.instance_count = d.glass.size(); for i in d.glass.size(): var q: Array = d.glass[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1], q[2])))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = gm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; r.add_child(mi)
		for q in d.glass: if int(q[4]) == 47: var t := Label3D.new(); t.text = String(G.s.name).to_upper(); t.font = UiKit.font("title"); t.font_size = 72; t.pixel_size = .0042; t.modulate = Color(.92, .84, .78, .9); t.position = Vector3(q[0], 1.5, q[2]) + Basis(Vector3.UP, q[3]) * Vector3(0, 0, .02); t.rotation = Vector3(0, q[3], .09); t.shaded = false; t.double_sided = true; r.add_child(t)
	else: # black mirror water around the arena
		var pm := PlaneMesh.new(); pm.size = Vector2(1400, 1400); var m := ShaderMaterial.new(); m.shader = load("res://shaders/sea.gdshader"); m.set_shader_parameter("nz", env.sky.sky_material.get_shader_parameter("nz")); m.set_shader_parameter("lake", 1.0); var wa := _mi(pm, m, r); wa.position.y = -1.2; wa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func build(q_: int) -> void:
	q = q_
	if arena: _arena(); apply_quality(q); await get_tree().process_frame; return
	land = Node3D.new(); land.name = "Land"; add_child(land); data = JSON.parse_string(FileAccess.get_file_as_string(W + "world.json")); pts = data.pts
	var f := FileAccess.open(W + "world.dat", FileAccess.READ); H = f.get_buffer(1025 * 1025 * 4).to_float32_array(); surf = f.get_buffer(1025 * 1025); var nl := f.get_32(); lights = f.get_buffer(nl * 28).to_float32_array()
	_collide(f); await _step(.1, "Kemikler diziliyor")
	if headless: _instances(); return
	_mats(); var list := []; for d in ["c", "t", "i"]: for n in ResourceLoader.list_directory(W + d): list.append(W + d + "/" + n)
	for p in list: ResourceLoader.load_threaded_request(p)
	var i := 0; var res := {}
	for p in list: res[p] = ResourceLoader.load_threaded_get(p); i += 1; if i % 40 == 0: await _step(.1 + .5 * i / list.size(), "Kandilkale'nin fenerleri yakılıyor" if i < 200 else "Ormanın sesi dinleniyor")
	for p in res:
		var k: String = p.get_file().get_basename()
		if "/c/" in p: _mi(res[p], mat).name = k
		elif "/t/" in p: var c := k.split("_"); var tm := _mi(res[p], tmat); tm.position = Vector3(int(c[0]) * 80 - 640, 0, int(c[1]) * 80 - 640); tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else: mesh_[k] = res[p]
	_instances(); _occluders(); await _step(.7, "Kül savruluyor"); _sky(); _seas(); _grass(); _motes(); _ores(); apply_quality(q); await _step(.78, "Ruhlar uyanıyor")
var mesh_ := {}
func _step(p: float, t: String) -> void: progress.emit(p, t); await get_tree().process_frame
func _mi(m: Mesh, mt: Material, par: Node = null) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mt; i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; (par if par else land if land else self).add_child(i); return i
func _mats() -> void:
	var a: TextureLayered = load(W + "arr_a.png"); var n: TextureLayered = load(W + "arr_n.png"); var mk := func(s: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % s); return m
	mat = mk.call("world"); pmat = mk.call("world"); tmat = mk.call("terrain"); for m in [mat, pmat, tmat]: m.set_shader_parameter("ta", a); m.set_shader_parameter("tn", n)
	pmat.set_shader_parameter("prop", true); for t in ["w0", "w1", "tnorm"]: tmat.set_shader_parameter(t, load(W + t + ".png"))
	fmat = mk.call("folia"); gfmat = mk.call("folia"); gfmat.set_shader_parameter("ground", true); for m in [fmat, gfmat]: m.set_shader_parameter("ta", load(W + "folia.png")); m.set_shader_parameter("tg", load(W + "folia_g.png"))
# ---------------------------------------------------------------- physics
func height(x: float, z: float) -> float:
	var gx := clampf((x + 640.0) / 1.25, 0, 1023.99); var gz := clampf((z + 640.0) / 1.25, 0, 1023.99); var i := int(gx); var j := int(gz); var u := gx - i; var v := gz - j; var k := j * 1025 + i; return lerpf(lerpf(H[k], H[k + 1], u), lerpf(H[k + 1025], H[k + 1026], u), v)
func _collide(f: FileAccess) -> void:
	var b := StaticBody3D.new(); b.name = "Ground"; add_child(b)
	for cz in 16: for cx in 16:
		var a := PackedFloat32Array(); var top := -99.0; for z in 65: a.append_array(H.slice((cz * 64 + z) * 1025 + cx * 64, (cz * 64 + z) * 1025 + cx * 64 + 65))
		for v in range(0, a.size(), 16): top = maxf(top, a[v])
		if top < -2.0: continue
		for i in a.size(): a[i] /= 1.25
		var s := HeightMapShape3D.new(); s.map_width = 65; s.map_depth = 65; s.map_data = a; var c := CollisionShape3D.new(); c.shape = s; c.scale = Vector3.ONE * 1.25; c.position = Vector3(cx * 80 - 600, 0, cz * 80 - 600); b.add_child(c)
	var walls := StaticBody3D.new(); walls.name = "Walls"; add_child(walls); var n := f.get_32()
	for i in n:
		var k := f.get_32(); var v: PackedVector3Array = f.get_buffer(k * 12).to_vector3_array(); var o := v[0]
		for j in v.size(): v[j] -= o # hull points are kept local: large coordinates cost precision
		var s := ConvexPolygonShape3D.new(); s.points = v; s.margin = .02; var c := CollisionShape3D.new(); c.shape = s; c.position = o; walls.add_child(c)
func _instances() -> void:
	var b := StaticBody3D.new(); b.name = "Props"; add_child(b); var far := {"tree": 0.0, "dead": 260.0, "mush": 150.0, "cry": 170.0, "rock": 150.0, "grav": 120.0, "fern": 60.0}; var ferns := {}; var bag := {} # props of one kind in one 104 m cell become a single draw
	for t in data.inst:
		var kind: String = t.substr(0, 4) if not t.begins_with("cry") else "cry"
		for e in data.inst[t]:
			var bs := Basis(Vector3.UP, e[3]).scaled(Vector3.ONE * float(e[4])); var p := Vector3(e[0], e[1], e[2])
			if kind == "fern": var c := Vector2i(floori(e[0] / 64.0), floori(e[2] / 64.0)); if not ferns.has(c): ferns[c] = []
			if kind == "fern": ferns[Vector2i(floori(e[0] / 64.0), floori(e[2] / 64.0))].append(Transform3D(bs, p)); continue
			var col: Shape3D = null; var cp := p; var sc: float = e[4]
			if kind == "rock":
				if sc > .5 and data.hull.has(t):
					var v := PackedVector3Array(); for w in data.hull[t][0]: v.append(bs * Vector3(w[0], w[1], w[2]))
					col = ConvexPolygonShape3D.new(); col.points = v
			elif kind == "grav": col = BoxShape3D.new(); col.size = Vector3(.7, 1.6, .3) * sc; cp.y += .5
			else:
				var sz: Array = {"tree": [2.0, 16.0], "dead": [.5, 5.0], "mush": [.34, 3.0]}.get(kind, [.8, 2.6]); col = CylinderShape3D.new(); col.radius = sz[0] * sc; col.height = sz[1] * sc; cp.y += col.height * .5 - .4
			if col:
				var c := CollisionShape3D.new(); c.shape = col; c.position = cp; b.add_child(c)
				if kind == "grav": c.rotation.y = e[3]
			if headless: continue
			for sf in ["", "f"]:
				if not mesh_.has(t + sf): continue
				var fr: float = far[kind] * (1.0 if kind != "rock" else clampf(sc * 1.4, .45, 1.8)); var step := 0 if kind != "rock" else int(fr / 70.0); var no: bool = kind in ["grav", "mush"] or sc < .6 and kind == "rock"
				var key := [t + sf, floori(p.x / 104.0), floori(p.z / 104.0), step, no]; if not bag.has(key): bag[key] = [[], 0.0]
				bag[key][0].append(Transform3D(bs, p)); bag[key][1] = maxf(bag[key][1], fr)
	for key in bag:
		var mb := MultiMesh.new(); mb.transform_format = MultiMesh.TRANSFORM_3D; mb.mesh = mesh_[key[0]]; mb.instance_count = bag[key][0].size(); _fill(mb, bag[key][0]); var mr := MultiMeshInstance3D.new(); mr.multimesh = mb; mr.material_override = fmat if key[0].ends_with("f") else pmat; mr.set_meta("far", bag[key][1] + 40.0 if bag[key][1] > 0.0 else 0.0); mr.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; land.add_child(mr); small.append(mr)
		if key[4]: mr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if headless: return
	for c in ferns: var mm2 := MultiMesh.new(); mm2.transform_format = MultiMesh.TRANSFORM_3D; mm2.mesh = mesh_["fernf"]; mm2.instance_count = ferns[c].size(); _fill(mm2, ferns[c]); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm2; mi.material_override = gfmat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("far", 100.0); add_child(mi); small.append(mi)
	if mesh_.has("motherf"): _mi(mesh_["motherf"], fmat)
func _fill(mm: MultiMesh, a: Array) -> void: for i in a.size(): mm.set_instance_transform(i, a[i])
func _occluders() -> void:
	var V := PackedVector3Array(); var I := PackedInt32Array(); var cells := {}
	for o in data.occ:
		var k := Vector2i(floori(o[0] / 96.0), floori(o[2] / 96.0)); if not cells.has(k): cells[k] = [PackedVector3Array(), PackedInt32Array()]
		var a: Array = cells[k]; var bs := Basis(Vector3.UP, o[6]); var h := Vector3(o[3], o[4], o[5]) * .5; var n: int = a[0].size(); for s in 8: a[0].append(Vector3(o[0], o[1], o[2]) + bs * (h * Vector3(1 if s & 1 else -1, 1 if s & 2 else -1, 1 if s & 4 else -1)))
		for t in [0, 1, 3, 0, 3, 2, 4, 7, 5, 4, 6, 7, 0, 5, 1, 0, 4, 5, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3]: a[1].append(n + t)
	for k in cells: var oc := ArrayOccluder3D.new(); oc.set_arrays(cells[k][0], cells[k][1]); var oi := OccluderInstance3D.new(); oi.occluder = oc; add_child(oi)
# ---------------------------------------------------------------- sky, sea, grass, air
func _sky() -> void:
	sky = SkyKit.make(q); env = sky.environment; add_child(sky); sun = DirectionalLight3D.new(); sun.basis = Basis.looking_at(-Vector3(.62, .60, -.42)); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 95.0; sun.directional_shadow_split_1 = .22; sun.directional_shadow_blend_splits = true; sun.shadow_bias = .06; sun.shadow_normal_bias = 1.6; sun.shadow_blur = 1.2; sun.light_angular_distance = 0.0; add_child(sun); mood_now = SkyKit.MOODS.ova.duplicate(); SkyKit.apply(env, sun, mood_now)
	for i in 5: var l := OmniLight3D.new(); l.omni_range = 7.5; l.light_color = Color(1, .62, .32); l.shadow_enabled = false; l.visible = false; l.light_cull_mask = 2; add_child(l); pool.append(l)
func _seas() -> void:
	var nz: Texture2D = env.sky.sky_material.get_shader_parameter("nz")
	for k in 2:
		var pm: PrimitiveMesh = PlaneMesh.new() if k == 0 else CylinderMesh.new()
		if k == 0: pm.size = Vector2(5200, 5200)
		else: pm.top_radius = 166.0; pm.bottom_radius = 166.0; pm.height = .001; pm.cap_bottom = false; pm.rings = 0; pm.radial_segments = 48
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/sea.gdshader"); m.set_shader_parameter("nz", nz); m.set_shader_parameter("lake", float(k)); var i := _mi(pm, m); i.position = Vector3(0, .05, 0) if k == 0 else Vector3(330, LAKE, 318); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _grass() -> void:
	var im := Image.create_from_data(1025, 1025, false, Image.FORMAT_RF, H.to_byte_array()); var ht := ImageTexture.create_from_image(im); var rng := RandomNumberGenerator.new(); rng.seed = 4
	for g in [["t_ashf", Vector3(1, 0, 0), 60.0, 11000, Vector3(1.25, .62, .66), 1.35], ["t_glowf", Vector3(0, 1, 0), 60.0, 7000, Vector3.ONE, 1.0], ["t_lilyf", Vector3(0, 0, 1), 60.0, 6500, Vector3(1.35, .9, .9), 1.25]]:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/grass.gdshader"); m.set_shader_parameter("ta", load(W + "folia.png")); m.set_shader_parameter("tg", load(W + "folia_g.png")); m.set_shader_parameter("hm", ht); m.set_shader_parameter("den", load(W + "grass.png")); m.set_shader_parameter("pick", g[1]); m.set_shader_parameter("tip", g[4]); m.set_shader_parameter("lift", g[5]); m.set_shader_parameter("area", g[2])
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh_[g[0]]; mm.instance_count = g[3]; var n := int(ceilf(sqrt(g[3]))); var od := range(g[3]); seed(7); od.shuffle(); for i in g[3]: mm.set_instance_transform(od[i], Transform3D.IDENTITY); mm.set_instance_custom_data(od[i], Color(fposmod((i % n + rng.randf()) / n, 1.0), fposmod((i / n + rng.randf()) / n, 1.0), rng.randf(), rng.randf()))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(8000, 800, 8000)); add_child(mi); grass.append([mi, m, g[2], g[3], g[1]])
	var ms := ShaderMaterial.new(); ms.shader = load("res://shaders/mist.gdshader"); ms.set_shader_parameter("hm", ht); ms.set_shader_parameter("nz", SkyKit.noise_tex()); var qd := QuadMesh.new(); var mq := MultiMesh.new(); mq.transform_format = MultiMesh.TRANSFORM_3D; mq.use_custom_data = true; mq.mesh = qd; mq.instance_count = 90
	var om := range(90); om.shuffle(); for i in 90: mq.set_instance_transform(om[i], Transform3D.IDENTITY); mq.set_instance_custom_data(om[i], Color(fposmod((i % 10 + rng.randf()) / 10.0, 1.0), fposmod((i / 10 + rng.randf()) / 9.0, 1.0), rng.randf(), rng.randf()))
	mist = MultiMeshInstance3D.new(); mist.multimesh = mq; mist.material_override = ms; mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mist.custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(8000, 800, 8000)); add_child(mist)
var mist: MultiMeshInstance3D
func _motes() -> void:
	for d in [["ash", 420, Vector3(26, 10, 26), 9.0, Color(.62, .60, .64), .035, Vector3(.5, -.35, .2), .5], ["ember", 90, Vector3(24, 7, 24), 5.0, Color(3.2, .9, .2), .045, Vector3(.2, .55, .1), .9], ["fly", 120, Vector3(22, 4, 22), 7.0, Color(.5, 2.6, 2.2), .06, Vector3(0, .05, 0), .35]]:
		var p := GPUParticles3D.new(); p.amount = d[1]; p.lifetime = d[3]; p.preprocess = d[3]; p.local_coords = false; p.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = d[2]; m.gravity = Vector3.ZERO; m.direction = d[6].normalized(); m.initial_velocity_min = d[6].length() * .5; m.initial_velocity_max = d[6].length() * 1.4; m.spread = 35.0; m.turbulence_enabled = q > 0; m.turbulence_noise_strength = d[7]; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = .04; m.turbulence_influence_max = .12; m.scale_min = .5; m.scale_max = 1.5
		var c := Curve.new(); c.add_point(Vector2(0, 0)); c.add_point(Vector2(.2, 1)); c.add_point(Vector2(.8, 1)); c.add_point(Vector2(1, 0)); var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct; p.process_material = m; var qm := QuadMesh.new(); qm.size = Vector2.ONE * d[5]; var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.albedo_color = d[4]; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_texture = _dot(); if d[0] != "ash": sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qm.material = sm; p.draw_pass_1 = qm; add_child(p); parts[d[0]] = p
func _process(dt: float) -> void:
	if arena or headless or sun == null: return
	var c := get_viewport().get_camera_3d(); if c == null: return
	var p := c.global_position; var r := reg(p); var want: String = mood_force if mood_force != "" else set_ if set_ != "" else r[5]
	if want != _mk: _mk = want; _mt = SkyKit.MOODS[want]
	if snap_mood: snap_mood = false; mood_now = _mt.duplicate(); _lt = 0.0
	_lt -= dt
	if _lt <= 0.0:
		_lt = .1; mood_now = SkyKit.blend(mood_now, _mt, .06); SkyKit.apply(env, sun, mood_now); _camb(); RenderingServer.global_shader_parameter_set("rim_col", Vector3(mood_now.key.r, mood_now.key.g, mood_now.key.b) * .42 + Vector3(mood_now.amb.r, mood_now.amb.g, mood_now.amb.b) * .20); _pool(p); parts.ember.emitting = want in ["yarik", "yuva", "ote", "mahzen"]; parts.fly.emitting = want in ["orman", "manastir"]; parts.ash.emitting = want != "orman"
	var f := p - c.global_basis.z * 14.0; for k in parts: parts[k].global_position = Vector3(f.x, p.y + (1.0 if k == "ash" else -1.0), f.z)
	var hp := Game.inst.hero.global_position if Game.inst and Game.inst.hero else p; RenderingServer.global_shader_parameter_set("player_pos", hp)
	for g in grass: if g[0].visible: g[1].set_shader_parameter("centre", Vector2(f.x, f.z))
	if mist and mist.visible: var mm: ShaderMaterial = mist.material_override; mm.set_shader_parameter("centre", Vector2(p.x, p.z)); var mc: Color = (mood_now.fog as Color).lerp(mood_now.hor, .45).lerp(mood_now.key, .16); mm.set_shader_parameter("tint", mc * 1.7); mm.set_shader_parameter("amount", float(mood_now.get("mist", .5)))
func _camb() -> void: # people keep readable, natural skin in every coloured mood
	var a: Color = mood_now.amb * float(mood_now.ae); var l := a.r * .3 + a.g * .55 + a.b * .15; var v := Vector3(a.r, a.g, a.b).lerp(Vector3(l, l * .98, l * 1.06), .55); RenderingServer.global_shader_parameter_set("char_amb", v * clampf(.40 / maxf(l, .01), 1.0, 2.2))
func _pool(p: Vector3) -> void: # the nearest lanterns light the characters for real
	var A: PackedFloat32Array = lights if set_ == "" else _set_data[set_ + "_l"]; var b := []; for i in range(0, A.size(), 7): var dx := A[i] - p.x; var dz := A[i + 2] - p.z; var d := dx * dx + dz * dz; if d < 420.0 and absf(A[i + 1] - p.y) < 12.0: b.append([d, i])
	b.sort_custom(func(x, y): return x[0] < y[0]); for k in pool.size(): var l: OmniLight3D = pool[k]; l.visible = k < b.size(); if l.visible: var i: int = b[k][1]; var cl := Color(A[i + 3], A[i + 4], A[i + 5]); var e := maxf(cl.r, maxf(cl.g, cl.b)); l.position = Vector3(A[i], A[i + 1], A[i + 2]); l.light_color = cl / e; l.light_energy = clampf(e * .8, .8, 3.0); l.omni_range = clampf(A[i + 6], 5.0, 14.0)
# ---------------------------------------------------------------- queries
func reg(p: Vector3) -> Array:
	var b: Array = ["MEZAR OVASI", "Külün altında bir ordu yatıyor", 0, 0, 0, "ova", "corak", {"amb_wind": .7}]; var bd := 1.0
	for r in REG: var d: float = Vector2(p.x - r[2], p.z - r[3]).length() / r[4]; if d < bd: bd = d; b = r
	return b
func region_of(p: Vector3) -> Dictionary:
	if arena: return {"n": "Arena", "s": "DENEME", "amb": {}, "mus": "battle"}
	if set_ == "mahzen": return {"n": "ALT MAHZEN", "s": "Işığın yandığı yer", "amb": {"amb_night": .5}, "mus": "ote"}
	if ote_env: return {"n": "ÖTE", "s": "Ölülerin nefes aldığı yer", "amb": {"amb_night": .6}, "mus": "ote"}
	var r := reg(p); return {"n": r[0], "s": r[1], "amb": r[7], "mus": r[6]}
func pt(k: String) -> Vector3: var a: Array = pts.get(k, [0, 0, 0]); return Vector3(a[0], a[1], a[2])
func inside(p: Vector3) -> bool: return ote_env or arena or (p.y > .7 and absf(p.x) < 632 and absf(p.z) < 632)
func indoor(_p: Vector3) -> bool: return false
func floor_at(p: Vector3, y: float) -> float:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 4.0, p.z), Vector3(p.x, y - 12.0, p.z), 1)); return r.position.y if r else (y if arena or ote_env else height(p.x, p.z))
func surface(p: Vector3) -> String:
	if arena or surf.is_empty() or ote_env: return "stone"
	if absf(p.y - height(p.x, p.z)) > .5: return "stone"
	return ["dirt", "dirt", "stone", "grass", "grass", "dirt", "dirt", "stone", "stone"][surf[clampi(roundi((p.z + 640) / 1.25), 0, 1024) * 1025 + clampi(roundi((p.x + 640) / 1.25), 0, 1024)]]
# ---------------------------------------------------------------- things to touch
func lamp(p: Vector3, on: bool) -> Node3D:
	var n := Node3D.new(); n.position = p; add_child(n); if headless: return n
	var m := _mi(SphereMesh.new(), null, n); m.mesh.radius = .30; m.mesh.height = .72; m.position.y = 3.0; var cm := ShaderMaterial.new(); cm.shader = load("res://shaders/crystal.gdshader"); m.material_override = cm; var l := OmniLight3D.new(); l.position.y = 3.2; l.omni_range = 15.0; l.light_color = Color(1, .62, .30); n.add_child(l); n.set_meta("m", cm); n.set_meta("l", l); light_lamp(n, on); return n
func light_lamp(n: Node3D, on: bool) -> void:
	if not n.has_meta("m"): return
	n.get_meta("m").set_shader_parameter("col", Color(1.0, .55, .20) if on else Color(.12, .13, .18)); n.get_meta("m").set_shader_parameter("glow", 5.0 if on else .5); n.get_meta("l").light_energy = 2.6 if on else 0.0; n.get_meta("l").visible = on
	if on and not n.has_meta("p"): n.set_meta("p", true); Fx.ps("embers", Fx.PAL.kor, n.global_position + Vector3.UP * 3.0, 1.0)
func chest(p: Vector3, y: float) -> Node3D:
	var n := Node3D.new(); n.position = p; n.rotation.y = y; add_child(n); if headless: return n
	var a := _mi(load(W + "m/chest.res"), pmat, n); a.visibility_range_end = 90.0; var l := _mi(load(W + "m/chest_lid.res"), pmat, n); l.position = Vector3(0, .63, -.38); l.visibility_range_end = 90.0; n.set_meta("lid", l)
	return n
func feather(p: Vector3) -> Node3D:
	var n := Node3D.new(); n.position = p; add_child(n); if headless: return n
	var m := _mi(_feather(), null, n); var cm := StandardMaterial3D.new(); cm.albedo_color = Color(1, .6, .25); cm.emission_enabled = true; cm.emission = Color(1, .42, .10); cm.emission_energy_multiplier = 3.2; cm.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = cm; m.visibility_range_end = 160.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n
static var _dt: GradientTexture2D
func _dot() -> Texture2D:
	if _dt == null: _dt = GradientTexture2D.new(); _dt.width = 32; _dt.height = 32; _dt.fill = GradientTexture2D.FILL_RADIAL; _dt.fill_from = Vector2(.5, .5); _dt.fill_to = Vector2(1, .5); _dt.gradient = Gradient.new(); _dt.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return _dt
static var _fm: ArrayMesh
func _feather() -> ArrayMesh:
	if _fm: return _fm
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var t := i / 12.0; var t1 := (i + 1) / 12.0; var w := func(x: float) -> float: return sin(minf(x * 1.05, 1.0) * PI) ** .7 * .16
		# a curved quill with two vanes
		for s in [-1.0, 1.0]: var a := Vector3(sin(t * 1.4) * .22, t * 1.1 - .5, 0); var b := Vector3(sin(t1 * 1.4) * .22, t1 * 1.1 - .5, 0); var c := b + Vector3(s * w.call(t1), .07, .04); var d := a + Vector3(s * w.call(t), .07, .04); for v in [a, b, c, a, c, d]: st.add_vertex(v)
	st.generate_normals(); _fm = st.commit(); return _fm
func _ores() -> void:
	var tint := {"kor": Color(1, 1, 1), "demir": Color(.30, .36, .46), "akim": Color(.25, .9, 2.2), "kristal": Color(.5, 2.0, 1.7)}
	for i in pts.ores.size(): var o: Array = pts.ores[i]; var p := Vector3(o[1], o[2], o[3]); var m := _mi(mesh_["cry%d" % (i % 4)], pmat); m.position = p; m.scale = Vector3.ONE * .42; m.rotation.y = i; m.set_instance_shader_parameter("tnt", tint[o[0]]); m.set_meta("far", 130.0); small.append(m); var r := _mi(mesh_["rock%d" % (i % 5)], pmat); r.position = p - Vector3(0, .35, 0); r.scale = Vector3(.9, .5, .9); r.set_meta("far", 120.0); small.append(r)
# ---------------------------------------------------------------- quality 0 mobile low .. 3 ultra
func apply_quality(q_: int) -> void:
	q = q_; if arena or headless or sun == null: return
	var k: float = [.55, .8, 1.0, 1.35][q]; for m in small: var fr: float = m.get_meta("far"); m.visibility_range_end = fr * k; m.visibility_range_end_margin = 6.0; m.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	for g in grass: g[0].multimesh.visible_instance_count = int(g[3] * [.12, .34, .75, 1.0][q]); g[1].set_shader_parameter("area", [28.0, 46.0, 64.0, 74.0][q]); g[1].set_shader_parameter("sc", [1.15, 1.05, 1.0, 1.0][q])
	sun.directional_shadow_max_distance = [42.0, 64.0, 95.0, 130.0][q]; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; env.ssao_enabled = q >= 2; env.ssr_enabled = q >= 3; env.ssr_max_steps = 40; env.ssr_fade_in = .12; env.ssr_fade_out = 1.6; if mist: mist.multimesh.visible_instance_count = [22, 45, 70, 90][q]
	env.glow_enabled = true; env.volumetric_fog_enabled = q >= 3; env.volumetric_fog_density = .0035; env.volumetric_fog_sky_affect = 0.0; env.volumetric_fog_albedo = Color(.55, .55, .62); env.volumetric_fog_length = 90.0; for m in small: if m.material_override == fmat: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q >= 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.ash.amount_ratio = [.35, .6, 1.0, 1.0][q]
	get_viewport().mesh_lod_threshold = [2.6, 1.8, 1.2, .8][q]
func _arena() -> void:
	pts = {"start": [0, .1, 0, 0], "factory": [0, 0, 200, 0], "lamps": [], "chests": [], "feathers": [], "ores": [], "zips": [], "camps": []}
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); b.add_child(c); add_child(b)
	for w in [[Vector3(18, 1, 6), Vector3(4, 2, 6)], [Vector3(24, .6, -8), Vector3(6, 1.2, 6)], [Vector3(-22, 2, 0), Vector3(2, 6, 30)]]: var s := CollisionShape3D.new(); s.shape = BoxShape3D.new(); s.shape.size = w[1]; s.position = w[0]; b.add_child(s); if not headless: var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = w[1]; m.position = w[0]; add_child(m)
	if headless: return
	var g := MeshInstance3D.new(); g.mesh = PlaneMesh.new(); g.mesh.size = Vector2(400, 400); var m := StandardMaterial3D.new(); m.albedo_color = Color(.12, .115, .13); m.roughness = .55; g.material_override = m; add_child(g)
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 150, 0); sun.light_color = Color(1, .80, .62); sun.light_energy = 1.3; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 60; add_child(sun)
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(.07, .06, .10); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.42, .42, .62); env.ambient_light_energy = .7; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.glow_enabled = true; env.glow_intensity = .5; env.fog_enabled = true; env.fog_light_color = Color(.10, .08, .13); env.fog_density = .012; var we := WorldEnvironment.new(); we.environment = env; add_child(we)
