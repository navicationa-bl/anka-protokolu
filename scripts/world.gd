class_name World extends Node3D
## Builds the whole open world from baked data: terrain, city, foliage, sky, lights and collision.
signal progress(p: float, what: String)
const CELL := 64.0
const BLOCK_MESHCOL := ["palace", "bridge", "teahouse", "gatehouse", "riftgate", "shrine", "gantry", "billboard", "ote_platform", "ote_stairs", "tower_galata"]
const TREES := {"island_tree_02": 23.4, "fir_tree_01": 18.8, "jacaranda_tree": 17.5, "fir_sapling_medium": 8.8, "tree_small_02": 12.4}
const NOCOL := ["fern_02", "shrub_02", "shrub_03", "flower_gazania", "periwinkle_plant", "wild_rooibos_bush", "searsia_lucida", "grate", "water_manhole_cover", "exterior_aircon_unit", "streetlight_glow", "cardboard_box_01"]
const ROCKS := ["namaqualand_cliff_01", "namaqualand_cliff_02", "coastal_cliff_01", "coastal_cliff_04", "mountainside", "rock_face_01", "boulder_01", "namaqualand_boulder_03", "namaqualand_boulder_05", "rock_moss_set_01#0", "rock_moss_set_01#1", "rock_moss_set_01#2", "rock_moss_set_02#0", "dead_tree_trunk", "dead_tree_trunk_02"]
static var inst: World
var layout := {}
var pts := {}
var H := PackedFloat32Array()
var hx0 := 0.0; var hz0 := 0.0; var hst := 2.0; var hnx := 0; var hnz := 0
var hour := 16.6
var day_speed := 1.0 / 90.0 # hours per second
var weather := "acik"; var rain := 0.0; var rain_t := 0.0; var weather_timer := 240.0
var env: Environment; var sun: DirectionalLight3D; var sky_mat: ShaderMaterial; var we: WorldEnvironment
var water: MeshInstance3D; var grass: MultiMeshInstance3D; var rain_fx: GPUParticles3D
var lamp_pool: Array[OmniLight3D] = []
var lamp_pos := []
var night := 0.0
var _shapes := []; var _bodies: Array[RID] = []
var mesh_cache := {}
var headless := DisplayServer.get_name() == "headless"
var quality := 2
var ote_env := false

func gh(x: float, z: float) -> float:
	var fx := clampf((x - hx0) / hst, 0.0, hnx - 1.001); var fz := clampf((z - hz0) / hst, 0.0, hnz - 1.001); var i := int(fx); var j := int(fz); var a := fx - i; var b := fz - j; var k := j * hnx + i
	return lerpf(lerpf(H[k], H[k + 1], a), lerpf(H[k + hnx], H[k + hnx + 1], a), b)

func ground(x: float, z: float) -> float:
	var h := gh(x, z)
	if absf(x) < 352.0 and absf(z) < 352.0: return 5.0
	return h

func build(q: int) -> void:
	inst = self; quality = q; visible = false
	progress.emit(.02, "Arazi verisi"); await get_tree().process_frame
	var hj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/height.json")); hx0 = hj.x0; hz0 = hj.z0; hst = hj.step; hnx = int(hj.nx); hnz = int(hj.nz)
	H = FileAccess.get_file_as_bytes("res://assets/world/height.bin").to_float32_array()
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/layout.json")); pts = layout.points
	if Game.inst and Game.inst.args.has("near"): # quick look at one neighbourhood: near=x:z:radius
		var nq := String(Game.inst.args.near).split_floats(":"); var nc := Vector2(nq[0], nq[1]); layout.buildings = layout.buildings.filter(func(b): return nc.distance_to(Vector2(b.p[0], b.p[2])) < nq[2])
		for gk in layout.groups: layout.groups[gk] = layout.groups[gk].filter(func(a): return nc.distance_to(Vector2(a[0], a[2])) < nq[2])
		for gk in layout.groups.keys(): if layout.groups[gk].is_empty(): layout.groups.erase(gk)
	_terrain_collision()
	if Game.inst and Game.inst.args.has("lite"): _sky(); _lamps(); _rain(); visible = true; return # combat lab: light and sky only
	if not headless: _sky(); _terrain(); _water(); _grass()
	progress.emit(.18, "Yollar"); await get_tree().process_frame
	_ground()
	progress.emit(.25, "Binalar"); await get_tree().process_frame
	await _buildings()
	progress.emit(.55, "Şehir ve doğa"); await get_tree().process_frame
	await _groups()
	if not headless: _lamps(); _rain()
	_bounds(); _motes(); visible = true
	progress.emit(.95, "Hazırlanıyor"); await get_tree().process_frame

# ------------------------------------------------------------------ terrain
func _grid(n: int) -> ArrayMesh:
	var st := 128.0 / n; var V := PackedVector3Array(); var U2 := PackedVector2Array(); var I := PackedInt32Array()
	for j in n + 1:
		for i in n + 1: V.append(Vector3(i * st, 0, j * st)); U2.append(Vector2.ZERO)
	for j in n:
		for i in n: var a := j * (n + 1) + i; I.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	for e in 4:
		var b := V.size()
		for i in n + 1:
			var p := [Vector3(i * st, 0, 0), Vector3(128, 0, i * st), Vector3((n - i) * st, 0, 128), Vector3(0, 0, (n - i) * st)][e] as Vector3
			V.append(p); U2.append(Vector2.ZERO); V.append(p); U2.append(Vector2(1, 0))
		for i in n: var a := b + i * 2; I.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_INDEX] = I
	var N := PackedVector3Array(); N.resize(V.size()); N.fill(Vector3.UP); A[Mesh.ARRAY_NORMAL] = N
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
var hmap: ImageTexture
func _terrain() -> void:
	hmap = ImageTexture.create_from_image(Image.create_from_data(hnx, hnz, false, Image.FORMAT_RF, H.to_byte_array()))
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/terrain.gdshader")
	m.set_shader_parameter("hmap", hmap); m.set_shader_parameter("splat", load("res://assets/world/splat.png")); m.set_shader_parameter("alb", load("res://assets/world/terrain_d.jpg")); m.set_shader_parameter("nrm", load("res://assets/world/terrain_n.jpg")); m.set_shader_parameter("orm", load("res://assets/world/terrain_o.jpg"))
	m.set_shader_parameter("origin", Vector2(hx0, hz0)); m.set_shader_parameter("step_m", hst); m.set_shader_parameter("dim", Vector2(hnx, hnz))
	var lods := [_grid(64), _grid(32), _grid(16)]; var rng := [[0.0, 230.0], [230.0, 560.0], [560.0, 0.0]]
	for cz in 16:
		for cx in 26:
			var lo := 1e9; var hi := -1e9
			for j in range(0, 65, 4):
				for i in range(0, 65, 4): var h := H[(cz * 64 + j) * hnx + cx * 64 + i]; lo = minf(lo, h); hi = maxf(hi, h)
			if hi < -9.0: continue
			var p := Vector3(hx0 + cx * 128.0, 0, hz0 + cz * 128.0)
			for l in 3:
				var mi := MeshInstance3D.new(); mi.mesh = lods[l]; mi.material_override = m; mi.position = p; mi.custom_aabb = AABB(Vector3(0, lo - 6, 0), Vector3(128, hi - lo + 8, 128)); mi.visibility_range_begin = rng[l][0]; mi.visibility_range_end = rng[l][1]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if l == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _terrain_collision() -> void:
	for cz in 16:
		for cx in 26:
			var d := PackedFloat32Array(); d.resize(65 * 65); var hi := -1e9
			for j in 65:
				var row := (cz * 64 + j) * hnx + cx * 64
				for i in 65: var h := H[row + i]; d[j * 65 + i] = h / hst; hi = maxf(hi, h)
			if hi < -9.0: continue
			var s := HeightMapShape3D.new(); s.map_width = 65; s.map_depth = 65; s.map_data = d
			_static(s, Transform3D(Basis().scaled(Vector3.ONE * hst), Vector3(hx0 + cx * 128.0 + 64.0, 0, hz0 + cz * 128.0 + 64.0)), 1)

func _static(s: Shape3D, t: Transform3D, layer := 1) -> void:
	_shapes.append(s); var b := PhysicsServer3D.body_create(); PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC); PhysicsServer3D.body_set_space(b, get_world_3d().space)
	PhysicsServer3D.body_set_collision_layer(b, layer); PhysicsServer3D.body_set_collision_mask(b, 0); PhysicsServer3D.body_add_shape(b, s.get_rid(), Transform3D(Basis().scaled(t.basis.get_scale()), Vector3.ZERO)); PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(t.basis.orthonormalized(), t.origin)); PhysicsServer3D.body_attach_object_instance_id(b, get_instance_id()); _bodies.append(b)
func box(c: Vector3, s: Vector3, yaw := 0.0) -> void:
	var b := BoxShape3D.new(); b.size = s; _static(b, Transform3D(Basis(Vector3.UP, yaw), c))
func _exit_tree() -> void:
	for b in _bodies: PhysicsServer3D.free_rid(b)
	if inst == self: inst = null

func _bounds() -> void:
	for a in [[Vector3(-1500, 150, 0), Vector3(20, 500, 2200)], [Vector3(1740, 150, 0), Vector3(20, 500, 2200)], [Vector3(120, 150, -990), Vector3(3400, 500, 20)], [Vector3(120, 150, 990), Vector3(3400, 500, 20)]]: box(a[0], a[1])

func _ground() -> void:
	var g: Node3D = load("res://assets/world/ground.glb").instantiate()
	if not headless: MatLib.bind(g)
	for m in g.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 1400.0
		if m.name == "highway": _static(m.mesh.create_trimesh_shape(), Transform3D())
	if headless: g.queue_free()
	else: add_child(g)
	box(Vector3(0, 3.5, 0), Vector3(704, 3.0, 704)); box(Vector3(900, 20.5, 48), Vector3(216, 3.0, 214))
	for i in 7: # kerbed blocks with sloped rims so feet and wheels climb them
		for j in 7:
			var c := ConvexPolygonShape3D.new(); var P := PackedVector3Array()
			for sx in [-1, 1]:
				for sz in [-1, 1]: P.append(Vector3(sx * 40.25, -.3, sz * 40.25)); P.append(Vector3(sx * 39.8, .15, sz * 39.8))
			c.points = P; _static(c, Transform3D(Basis(), Vector3(-288 + 96 * i, 5, -288 + 96 * j)))
	box(Vector3(-348, 5.0, 0), Vector3(8, .3, 704)); box(Vector3(0, 5.0, 348), Vector3(704, .3, 8)); box(Vector3(0, 5.0, -348), Vector3(704, .3, 8))

# ------------------------------------------------------------------ buildings
func mesh_of(id: String) -> Array:
	## returns [[mesh, local transform], ...] for a model id ("name" or "name#part")
	if mesh_cache.has(id): return mesh_cache[id]
	var n := id.split("#")[0]; var part := int(id.split("#")[1]) if id.contains("#") else -1; var path := "res://assets/env/%s/%s.gltf" % [n, n]
	var own := false
	for f in ["city", "mach"]:
		if ResourceLoader.exists("res://assets/%s/%s.glb" % [f, n]): path = "res://assets/%s/%s.glb" % [f, n]; own = true
	if not ResourceLoader.exists(path): push_warning("missing model " + id); mesh_cache[id] = []; return []
	var s: Node3D = load(path).instantiate(); var out := []; var k := 0
	for m in s.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = m.transform; var p: Node = m.get_parent()
		while p != s and p is Node3D: t = p.transform * t; p = p.get_parent()
		if part < 0 or part == k: out.append([m.mesh, t if part < 0 else Transform3D(t.basis, Vector3.ZERO)])
		k += 1
	s.free()
	if not headless:
		for o in out:
			if own: MatLib.bind_mesh(o[0])
			else: _fix_env(o[0], n)
	mesh_cache[id] = out
	return out

func _fix_env(mesh: Mesh, n: String) -> void:
	if mesh.has_meta("fixed"): return
	mesh.set_meta("fixed", true)
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		if m == null: continue
		if m.resource_name.begins_with("leaf_"):
			var s := ShaderMaterial.new(); s.shader = load("res://shaders/leaf.gdshader"); s.set_shader_parameter("tex", load("res://assets/env/%s/%s_leaf.png" % [n, n])); s.set_shader_parameter("sway", .06 if n != "fir_tree_01" else .035)
			if TREES.has(n) and not n.begins_with("fir"): s.set_shader_parameter("crown", mesh.get_aabb().size.y)
			mesh.surface_set_material(i, s)
		elif m is BaseMaterial3D:
			if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .4; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = Color(.18, .2, .12)
			m.metallic_specular = .4

func _buildings() -> void:
	var n := 0; var tot: int = layout.buildings.size()
	for b in layout.buildings:
		var id: String = b.m; var t := Transform3D(Basis(Vector3.UP, deg_to_rad(b.r)), Vector3(b.p[0], b.p[1], b.p[2])); var ms := mesh_of(id)
		if ms.is_empty(): continue
		var bb: AABB = ms[0][0].get_aabb(); var small := id in ["container", "tent", "quay", "wallseg", "billboard"] or id.begins_with("neon")
		if not headless:
			for m in ms:
				var mi := MeshInstance3D.new(); mi.mesh = m[0]; mi.transform = t * m[1]; add_child(mi)
				mi.visibility_range_end = 260.0 if id.begins_with("neon") else 520.0 if id in ["container", "tent"] else 0.0
				mi.lod_bias = .7 if id.begins_with("apt") or id.begins_with("fac") else 1.0
				if b.has("c"): mi.set_instance_shader_parameter("paint", Color(b.c[0], b.c[1], b.c[2], b.c[3]))
			if id.begins_with("neon"): lamp_pos.append([t * Vector3(0, -2.6, 1.4), NEON[int(id.right(1)) % NEON.size()], 15.0, 7.5])
			elif id.begins_with("apt") or id.begins_with("tower"): # shop fronts spill colour on the pavement
				var hz := bb.size.z * .5; for sx in [-.28, .28]: lamp_pos.append([t * Vector3(bb.size.x * sx, 2.7, hz + 1.7), [Color(1, .84, .62), NEON[(n * 3 + int(sx * 10)) % NEON.size()]][0 if (n + int(sx > 0)) % 3 == 0 else 1], 11.0, 4.6])
			if not small and not id in BLOCK_MESHCOL and not id in ["silo", "tank", "fountain"]:
				var oc := OccluderInstance3D.new(); var bo := BoxOccluder3D.new(); bo.size = bb.size * Vector3(.82, .84, .82); oc.occluder = bo; oc.transform = t.translated_local(Vector3(0, bb.size.y * .42, 0)); add_child(oc)
		if id in BLOCK_MESHCOL:
			if not _tri.has(id): _tri[id] = ms[0][0].create_trimesh_shape(); _tri[id].backface_collision = true
			_static(_tri[id], t)
		elif id in ["silo", "tank", "fountain"]:
			var c := CylinderShape3D.new(); c.radius = minf(bb.size.x, bb.size.z) * .5; c.height = bb.size.y if id != "fountain" else 1.6; _static(c, t.translated_local(Vector3(0, c.height * .5, 0)))
		elif not id.begins_with("neon"):
			var c := bb.get_center(); var s := bb.size
			if id.begins_with("apt") or id.begins_with("fac"): s.x -= .7; s.z -= .7; s.y *= .8; c.y = s.y * .5; c.x = 0; c.z = 0
			box(t * c, s, deg_to_rad(b.r))
		n += 1
		if n % 60 == 0: progress.emit(.25 + .3 * n / tot, "Binalar"); await get_tree().process_frame
var _tri := {}
const NEON := [Color(1, .16, .50), Color(.10, .72, 1), Color(.62, .25, 1), Color(1, .48, .12), Color(.10, 1, .72), Color(1, .22, .24), Color(.25, .45, 1), Color(1, .30, .80)]

func _imp_mesh(n: String) -> Mesh:
	var S: float = TREES[n]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in 2:
		var r := Vector3(1, 0, 0) if q == 0 else Vector3(0, 0, -1); var nn := Vector3(0, 0, 1) if q == 0 else Vector3(1, 0, 0); var u := q * .5
		var P := [[-r * S * .5, Vector2(u, 1)], [r * S * .5, Vector2(u + .5, 1)], [r * S * .5 + Vector3.UP * S, Vector2(u + .5, 0)], [-r * S * .5 + Vector3.UP * S, Vector2(u, 0)]]
		for i in [0, 2, 1, 0, 3, 2]: st.set_normal(nn); st.set_uv(P[i][1]); st.add_vertex(P[i][0])
	var m := st.commit(); var s := ShaderMaterial.new(); s.shader = load("res://shaders/impostor.gdshader"); s.set_shader_parameter("tex", load("res://assets/env/%s_imp/%s_imp.png" % [n, n])); m.surface_set_material(0, s); return m

func _groups() -> void:
	var done := 0; var tot: int = layout.groups.size()
	for id: String in layout.groups:
		var arr: Array = layout.groups[id]; var ms := mesh_of(id)
		done += 1
		if ms.is_empty(): continue
		var bb: AABB = ms[0][1] * ms[0][0].get_aabb()
		for k in range(1, ms.size()): bb = bb.merge(ms[k][1] * ms[k][0].get_aabb())
		var size := bb.size.length(); var tree := TREES.has(id); var cells := {}
		var full: float = {0: 45.0, 1: 70.0, 2: 105.0, 3: 160.0}[quality]
		var vis: float = full if tree else clampf(size * 60.0, 60.0, 900.0) * [.5, .7, 1.0, 1.3][quality]
		for a in arr:
			var t := Transform3D(Basis(Vector3.UP, deg_to_rad(a[3])).scaled(Vector3.ONE * a[4]), Vector3(a[0], a[1], a[2])); var key := Vector2i(floori(a[0] / CELL), floori(a[2] / CELL))
			if not cells.has(key): cells[key] = []
			cells[key].append(t)
			if id in NOCOL: continue
			if tree or id == "quiver_tree_01": var c := CylinderShape3D.new(); c.radius = .28 * a[4]; c.height = 5.0; _static(c, Transform3D(Basis(), t.origin + Vector3(0, 2.5, 0)))
			elif id in ROCKS:
				if not _tri.has(id): _tri[id] = ms[0][0].create_trimesh_shape(); _tri[id].backface_collision = true
				_static(_tri[id], t * ms[0][1])
			elif id in ["streetlight", "trafficlight", "bollard", "street_lamp_01"]: var c := CylinderShape3D.new(); c.radius = .16; c.height = 5.0; _static(c, Transform3D(Basis(), t.origin + Vector3(0, 2.5, 0)))
			else: box(t * bb.get_center(), bb.size * a[4], deg_to_rad(a[3]))
		if headless: continue
		var imp: Mesh = _imp_mesh(id) if tree else null
		for key in cells:
			var L: Array = cells[key]; var o := Vector3((key.x + .5) * CELL, L[0].origin.y, (key.y + .5) * CELL)
			for m in ms: _mm(m[0], L, m[1], o, 0.0, vis + CELL * .5, size > .8, [2.0, 4.0, 10.0, 24.0][quality] if tree or id in NOCOL else 1.0)
			if imp: _mm(imp, L, Transform3D(), o, vis + CELL * .5, 0.0, false)
		if done % 6 == 0: progress.emit(.55 + .38 * done / tot, "Şehir ve doğa"); await get_tree().process_frame

func _mm(mesh: Mesh, L: Array, local: Transform3D, o: Vector3, a: float, b: float, shadow: bool, lod := 1.0) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = L.size()
	for i in L.size(): var t: Transform3D = L[i] * local; t.origin -= o; mm.set_instance_transform(i, t)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = o; mi.visibility_range_begin = a; mi.visibility_range_end = b; mi.lod_bias = lod; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

# ------------------------------------------------------------------ sea, grass, rain, lamps
func _water() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var R := [0.0, 8, 16, 26, 40, 60, 90, 130, 190, 280, 420, 700, 1300, 2600, 6000]; var n := 64
	for k in R.size() - 1:
		for i in n:
			var a := TAU * i / n; var b := TAU * (i + 1) / n; var p := func(r, t): return Vector3(cos(t) * r, 0, sin(t) * r)
			for v in [p.call(R[k], a), p.call(R[k + 1], a), p.call(R[k + 1], b), p.call(R[k], a), p.call(R[k + 1], b), p.call(R[k], b)]: st.set_normal(Vector3.UP); st.add_vertex(v)
	water = MeshInstance3D.new(); water.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader")
	var nz := FastNoiseLite.new(); nz.frequency = .012; nz.fractal_octaves = 4; var nt := NoiseTexture2D.new(); nt.width = 512; nt.height = 512; nt.seamless = true; nt.as_normal_map = true; nt.bump_strength = 6.0; nt.generate_mipmaps = true; nt.noise = nz
	m.set_shader_parameter("nm", nt); m.set_shader_parameter("simple", quality == 0 or RenderingServer.get_current_rendering_method() == "mobile"); water.material_override = m; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; water.extra_cull_margin = 16000.0; add_child(water)

func _grass() -> void:
	var cnt: int = [0, 9000, 26000, 52000][quality]
	if cnt == 0: return
	var span: float = [0, 40.0, 60.0, 84.0][quality]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 4
	for b in 7:
		var a := r.randf() * TAU; var o := Vector3(r.randf_range(-.16, .16), 0, r.randf_range(-.16, .16)); var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-d.z, 0, d.x) * r.randf_range(.008, .014); var h := r.randf_range(.28, .62); var bend := d * r.randf_range(.05, .22)
		var P := [[o - s, 0.0], [o + s, 0.0], [o + s * .8 + bend * .3 + Vector3.UP * h * .55, .55], [o - s * .8 + bend * .3 + Vector3.UP * h * .55, .55], [o + bend + Vector3.UP * h, 1.0]]
		for i in [0, 1, 2, 0, 2, 3, 3, 2, 4]: st.set_normal(Vector3.UP); st.set_uv(Vector2(0, P[i][1])); st.add_vertex(P[i][0])
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/grass.gdshader"); m.set_shader_parameter("hmap", hmap); m.set_shader_parameter("splat", load("res://assets/world/splat.png")); m.set_shader_parameter("origin", Vector2(hx0, hz0)); m.set_shader_parameter("dim", Vector2(hnx, hnz)); m.set_shader_parameter("span", span); m.set_shader_parameter("parks", [Vector4(0, -288, 35, 5.2), Vector4(-96, 192, 35, 5.2)])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = st.commit(); mm.instance_count = cnt
	for i in cnt: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(r.randf() * span, 0, r.randf() * span)))
	grass = MultiMeshInstance3D.new(); grass.multimesh = mm; grass.material_override = m; grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; grass.custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 800, 8000)); add_child(grass)

func _rain() -> void:
	rain_fx = GPUParticles3D.new(); var p := ParticleProcessMaterial.new(); p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(18, 1, 18); p.direction = Vector3(.08, -1, 0); p.spread = 2; p.initial_velocity_min = 22; p.initial_velocity_max = 28; p.gravity = Vector3.ZERO
	var q := QuadMesh.new(); q.size = Vector2(.012, .55); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(.75, .82, .9, .22); m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; q.material = m
	rain_fx.process_material = p; rain_fx.draw_pass_1 = q; rain_fx.amount = [600, 1500, 3500, 6000][quality]; rain_fx.lifetime = .8; rain_fx.emitting = false; rain_fx.visibility_aabb = AABB(Vector3(-20, -24, -20), Vector3(40, 30, 40)); add_child(rain_fx)

## Drifting petals by day, glowing embers at night: a little life in every frame.
var motes: GPUParticles3D; var _mm_: StandardMaterial3D
func _motes() -> void:
	if headless or quality == 0: return
	motes = GPUParticles3D.new(); var p := ParticleProcessMaterial.new(); p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(16, 4, 16); p.direction = Vector3(1, -.25, .3); p.spread = 30; p.initial_velocity_min = .3; p.initial_velocity_max = 1.1; p.gravity = Vector3(0, -.12, 0); p.angle_min = 0; p.angle_max = 360; p.angular_velocity_min = -90; p.angular_velocity_max = 90; p.scale_min = .5; p.scale_max = 1.5; p.turbulence_enabled = true; p.turbulence_noise_strength = .5; p.turbulence_noise_scale = 3.0; p.turbulence_influence_min = .05; p.turbulence_influence_max = .2
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, .15, .8, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]); var gt := GradientTexture1D.new(); gt.gradient = g; p.color_ramp = gt
	_mm_ = StandardMaterial3D.new(); _mm_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _mm_.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; _mm_.vertex_color_use_as_albedo = true; _mm_.albedo_texture = load("res://assets/fx/petal.png"); _mm_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _mm_.cull_mode = BaseMaterial3D.CULL_DISABLED; _mm_.proximity_fade_enabled = false
	var q := QuadMesh.new(); q.size = Vector2(.075, .075); q.material = _mm_; motes.process_material = p; motes.draw_pass_1 = q; motes.amount = [0, 60, 130, 220][quality]; motes.lifetime = 9.0; motes.preprocess = 5.0; motes.visibility_aabb = AABB(Vector3(-24, -12, -24), Vector3(48, 24, 48)); add_child(motes)

func _lamps() -> void:
	for l in layout.lights: lamp_pos.append([Vector3(l[0], l[1], l[2]), Color(1, .72, .42), 21.0, 9.0])
	for i in [0, 8, 22, 40][quality]:
		var o := OmniLight3D.new(); o.light_color = Color(1, .78, .52); o.omni_range = 17.0; o.omni_attenuation = 1.3; o.light_energy = 0.0; o.shadow_enabled = i < [0, 0, 2, 5][quality]; o.light_specular = .8; o.distance_fade_enabled = true; o.distance_fade_begin = 70; o.distance_fade_length = 30; add_child(o); lamp_pool.append(o)

# ------------------------------------------------------------------ sky and time
const KEYS := [ # hour, sky, sky energy, sun colour, sun energy, fog colour, fog density, night
	[0.0, "night", .55, Color(.45, .58, .95), .16, Color(.022, .034, .062), .0011, 1.0], [4.8, "night", .55, Color(.45, .58, .95), .16, Color(.025, .038, .07), .0013, 1.0], [6.3, "dawn", .95, Color(1, .66, .42), 1.1, Color(.52, .40, .38), .0016, .35], [8.0, "day", 1.0, Color(1, .92, .8), 2.0, Color(.56, .66, .78), .0008, 0.0],
	[13.0, "day", 1.0, Color(1, .97, .9), 2.4, Color(.56, .68, .82), .0006, 0.0], [17.0, "day", 1.0, Color(1, .88, .7), 2.0, Color(.62, .62, .66), .0008, 0.0], [18.8, "dusk", 1.0, Color(1, .56, .3), 1.3, Color(.58, .36, .30), .0014, .45], [20.2, "night", .75, Color(.5, .55, .9), .25, Color(.06, .055, .10), .0013, .95], [24.0, "night", .55, Color(.45, .58, .95), .16, Color(.022, .034, .062), .0011, 1.0]]
var _skies := {}
func _sky() -> void:
	we = WorldEnvironment.new(); env = Environment.new(); we.environment = env; add_child(we)
	for s in ["day", "dusk", "night", "rain", "dawn"]: _skies[s] = load("res://assets/hdri/%s.hdr" % s)
	sky_mat = ShaderMaterial.new(); sky_mat.shader = load("res://shaders/sky.gdshader"); var sky := Sky.new(); sky.sky_material = sky_mat; sky.radiance_size = Sky.RADIANCE_SIZE_128; sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = .74; env.tonemap_white = 6.5; env.fog_enabled = true; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = .35; env.fog_height = 0.0; env.fog_height_density = 0.0
	env.glow_enabled = true; env.glow_intensity = .75; env.glow_bloom = .05; env.glow_hdr_threshold = 1.35; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; env.set_glow_level(0, .3); env.set_glow_level(1, .8); env.set_glow_level(2, 1.0); env.set_glow_level(3, .9); env.set_glow_level(4, .7); env.set_glow_level(5, .5)
	env.adjustment_enabled = false
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 220.0; sun.directional_shadow_blend_splits = true; sun.shadow_blur = 1.2; sun.light_angular_distance = .5; sun.light_specular = .45; add_child(sun)
	apply_quality(quality); update_sky(true)

func apply_quality(q: int) -> void:
	quality = q
	if env == null: return
	var fwd := RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_enabled = q >= 1 and fwd; env.ssao_intensity = 2.8; env.ssao_radius = 1.4; env.ssil_enabled = q >= 3 and fwd; env.ssr_enabled = q >= 2 and fwd; env.ssr_max_steps = 48 if q < 3 else 80; env.ssr_fade_in = .1; env.ssr_fade_out = 1.6
	env.volumetric_fog_enabled = q >= 2 and fwd; env.volumetric_fog_density = .0; env.volumetric_fog_length = 120.0; env.volumetric_fog_gi_inject = .4; env.volumetric_fog_anisotropy = .55
	env.sdfgi_enabled = q >= 3 and fwd; env.sdfgi_use_occlusion = true; env.sdfgi_max_distance = 320.0
	env.glow_enabled = q >= 1
	sun.directional_shadow_max_distance = [70.0, 120.0, 200.0, 320.0][q]; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS

var _sky_t := 0.0
func update_sky(force := false) -> void:
	if env == null: return
	var k := 0
	while k < KEYS.size() - 2 and hour >= KEYS[k + 1][0]: k += 1
	var A: Array = KEYS[k]; var B: Array = KEYS[k + 1]; var t := clampf((hour - A[0]) / (B[0] - A[0]), 0, 1); t = smoothstep(0.0, 1.0, t)
	var fog: Color = A[5].lerp(B[5], t); var en := lerpf(A[4], B[4], t); night = lerpf(A[7], B[7], t); var dens := lerpf(A[6], B[6], t) * .72
	var a_tex: Texture2D = _skies[A[1]]; var b_tex: Texture2D = _skies[B[1]]; var ea: float = A[2]; var eb: float = B[2]
	if rain > .01: # overcast slides over the clear sky
		var re := lerpf(.75, .07, night); b_tex = _skies["rain"]; a_tex = _skies[A[1] if t < .5 else B[1]]; ea = lerpf(ea, B[2], t); eb = re; t = rain; en *= 1.0 - rain * .82; fog = fog.lerp(Color(.42, .46, .5) * lerpf(1.0, .09, night), rain); dens = lerpf(dens, .0034, rain)
	if ote_env: a_tex = _skies["night"]; b_tex = a_tex; fog = Color(.10, .05, .16); dens = .003; en = .9; night = 1.0; ea = 1.4; eb = 1.4
	sky_mat.set_shader_parameter("a", a_tex); sky_mat.set_shader_parameter("b", b_tex); sky_mat.set_shader_parameter("mixv", t); sky_mat.set_shader_parameter("ea", ea); sky_mat.set_shader_parameter("eb", eb); sky_mat.set_shader_parameter("horizon", fog); sky_mat.set_shader_parameter("hz", .55); sky_mat.set_shader_parameter("ote", 1.0 if ote_env else 0.0)
	env.fog_light_color = fog; env.fog_density = dens; env.fog_sun_scatter = .12 * (1.0 - rain); env.ambient_light_sky_contribution = 1.0; env.ambient_light_energy = lerpf(1.0, 1.9, night); env.tonemap_exposure = lerpf(.74, .92, night); sky_mat.set_shader_parameter("nt", 0.0 if ote_env else night * (1.0 - rain * .5))
	var golden := smoothstep(1.0, .55, A[3].lerp(B[3], clampf((hour - A[0]) / (B[0] - A[0]), 0, 1)).b) * (1.0 - night) * (1.0 - rain)
	if env.volumetric_fog_enabled: env.volumetric_fog_density = lerpf(.0010, .014, clampf(rain * .6 + night * .30 + golden * .22, 0, 1)); env.volumetric_fog_albedo = Color(.8, .85, .9)
	var sc: Color = A[3].lerp(B[3], clampf((hour - A[0]) / (B[0] - A[0]), 0, 1)); sun.light_color = sc; sun.light_energy = en
	var day := clampf((hour - 5.8) / 13.4, 0.0, 1.0); var el := sin(day * PI) * 58.0 + 6.0; var az := lerpf(-105.0, 75.0, day)
	if hour < 5.8 or hour > 19.2: el = 42.0; az = 40.0
	sun.rotation_degrees = Vector3(-el, az, 0)
	RenderingServer.global_shader_parameter_set("damp", lerpf(.16 + golden * .12, .62, night)); var rc := sc * en * .42 + Color(.45, .55, .8) * lerpf(.45, .62, night); RenderingServer.global_shader_parameter_set("rim_col", Vector3(rc.r, rc.g, rc.b))
	RenderingServer.global_shader_parameter_set("night", night); RenderingServer.global_shader_parameter_set("wetness", smoothstep(0.0, .8, rain)); RenderingServer.global_shader_parameter_set("wind", lerpf(.8, 2.2, rain))

var _lamp_t := 0.0
func _process(dt: float) -> void:
	hour = fmod(hour + dt * day_speed, 24.0); weather_timer -= dt
	if weather_timer < 0.0: weather_timer = randf_range(200, 420); weather = "yagmur" if weather == "acik" and randf() < .45 else "acik"
	rain = move_toward(rain, 1.0 if weather == "yagmur" else 0.0, dt * .06)
	if env == null: return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var c := cam.global_position
	if water: water.position = Vector3(snappedf(c.x, 8.0), 0.0, snappedf(c.z, 8.0)); water.visible = c.y < 2500.0 and not ote_env
	if rain_fx: rain_fx.emitting = rain > .25 and not ote_env; rain_fx.position = c + Vector3(0, 12, 0) - cam.global_basis.z * 6.0; rain_fx.amount_ratio = clampf(rain, .05, 1.0)
	if motes: motes.position = c + Vector3(0, 1.5, 0) - cam.global_basis.z * 7.0; motes.visible = rain < .3; _mm_.albedo_color = Color(1.0, .74, .80, .85).lerp(Color(2.6, 1.5, .5, .9), night) if not ote_env else Color(2.2, .5, .9, .9)
	_sky_t -= dt
	if _sky_t < 0.0: _sky_t = .5; update_sky()
	_lamp_t -= dt
	if _lamp_t < 0.0:
		_lamp_t = .35; var on := night > .3 and not ote_env
		if on and lamp_pool.size() > 0:
			var near := []
			for p in lamp_pos:
				var d: float = p[0].distance_squared_to(c)
				if d < 8000.0: near.append([d, p])
			near.sort_custom(func(a, b): return a[0] < b[0])
			for i in lamp_pool.size():
				if i < near.size(): var L: Array = near[i][1]; lamp_pool[i].position = L[0]; lamp_pool[i].light_color = L[1]; lamp_pool[i].omni_range = L[2]; lamp_pool[i].light_energy = L[3] * night; lamp_pool[i].visible = true
				else: lamp_pool[i].visible = false
		else:
			for l in lamp_pool: l.visible = false
