class_name Factory extends Node3D
## Endfield-style automation: miners, belts, recipes, power network, turrets and ziplines on a 2 m grid.
const DIR := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
var M := []; var grid := {}; var root: Node3D; var mode := false; var kind := "conveyor"; var rot := 0; var del := false; var ghost: Node3D; var gk := ""; var cur := Vector2i.ZERO; var ok := false; var pan := Vector3.ZERO; var zoom := 26.0; var last := Vector2i(99999, 0); var held := false; var ptr := Vector2.ZERO
var _t := 0.0; var _tp := 0.0; var wires: MeshInstance3D; var it_a: MultiMeshInstance3D; var it_b: MultiMeshInstance3D; var flow := {}; var flow_t := 0.0; var stats := {"sup": 0.0, "dem": 0.0}; var dcell := Rect2i(); var gplane: MeshInstance3D; var gm: StandardMaterial3D
## One baked machine part, or null on a server.
static var _pm := {}
func part(k: String) -> MeshInstance3D:
	if not Fx.ok(): return null
	if not _pm.has(k): _pm[k] = load("res://assets/world/m/%s.res" % k)
	var mi := MeshInstance3D.new(); mi.mesh = _pm[k]; mi.material_override = World.inst.pmat; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; mi.visibility_range_end = 170.0 if k not in ["pylon", "depot"] else 500.0; return mi
func w2c(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))
func gy(x: float, z: float) -> float: return World.inst.height(x, z)
func size(k: String, r: int) -> Vector2i: var s: Vector2i = DB.MACH[k].s; return s if r % 2 == 0 else Vector2i(s.y, s.x)
func center(m: Dictionary) -> Vector3: var s := size(m.k, int(m.r)); var x = (m.x + s.x * .5) * 2.0; var z = (m.z + s.y * .5) * 2.0; return Vector3(x, gy(x, z), z)
func _ready() -> void:
	root = Node3D.new(); add_child(root); wires = MeshInstance3D.new(); add_child(wires); var wm := StandardMaterial3D.new(); wm.albedo_color = Color(.02, .02, .02); wm.roughness = .5; wm.cull_mode = BaseMaterial3D.CULL_DISABLED; wires.material_override = wm
	it_a = _items(true); it_b = _items(false); gm = StandardMaterial3D.new(); var p := Game.inst.core.position; var c := w2c(p); dcell = Rect2i(c.x - 3, c.y - 3, 6, 6); var d := part("depot"); if d: add_child(d); d.position = p
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = CylinderShape3D.new(); cs.shape.radius = 4.7; cs.shape.height = 9.0; cs.position = p + Vector3.UP * 4.0; sb.add_child(cs); add_child(sb); Game.inst.add_inter("depot", p, 7.6, "Merkez Depo", func(): Game.inst.ui.open("depot"), "▣")
	for m in G.s.fac.m: _norm(m); _add(m)
	_rewire(); var el: float = Time.get_unix_time_from_system() - float(G.s.fac.get("t", 0)); var fl: Dictionary = G.s.fac.get("flow", {})
	if G.s.fac.get("t", 0) and el > 120 and fl.size():
		var got := []; for k in fl: var n := int(float(fl[k]) * minf(el / 60.0, 480)); if n > 0 and DB.ITEMS.has(k): G.add(k, n, false); got.append("%s ×%d" % [DB.ITEMS[k].n, n])
		if got.size(): Game.inst.note.call_deferred("Sen yokken üretim: " + ", ".join(got))
func _norm(m: Dictionary) -> void:
	for q in ["x", "z", "r", "rc"]: m[q] = int(m.get(q, 0))
	for q in ["i", "o"]: if not m.has(q): m[q] = {}
	m.t = float(m.get("t", 0)); m.f = float(m.get("f", 0)); m.rr = 0; m.pw = 0.0; m.it = str(m.get("it", "")); m.p = 0.0; m.s = "bosta"
func _items(ore: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.roughness = .35 if not ore else .8; mt.metallic = .6 if not ore else .1
	if ore: var s := SphereMesh.new(); s.radius = .34; s.height = .56; s.radial_segments = 7; s.rings = 4; s.material = mt; mm.mesh = s
	else: var bx := BoxMesh.new(); bx.size = Vector3(.5, .26, .72); bx.material = mt; mm.mesh = bx
	mm.instance_count = 512; mm.visible_instance_count = 0; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.custom_aabb = AABB(Vector3(-3000, -100, -3000), Vector3(6000, 400, 6000)); add_child(mi); return mi

# ---------------------------------------------------------------- placement
func can(k: String, c: Vector2i, r: int) -> String:
	var s := size(k, r); var x := (c.x + s.x * .5) * 2.0; var z := (c.y + s.y * .5) * 2.0; var base := Vector2(x + 250.0, z - 118.0).length() < 62.0
	for i in s.x: for j in s.y:
		var q := c + Vector2i(i, j); if grid.has(q): return "Dolu"
		if dcell.has_point(q): return "Depo alanı"
	if not base and k not in ["miner", "pole", "pylon", "turret", "generator"]: return "Yalnız Tarikat Ocağı'nda kurulur"
	if Vector2(x, z).length() < 190.0 and k != "pylon": return "Şehirde kurulamaz"
	var y := gy(x, z); if y < .5: return "Su üstüne kurulamaz"
	for i in [0, s.x]: for j in [0, s.y]: if absf(gy((c.x + i) * 2.0, (c.y + j) * 2.0) - y) > 1.3: return "Zemin çok eğimli"
	if k == "miner" and ore_at(Vector3(x, y, z)) == "": return "Cevher damarına yaklaş"
	if k != "miner":
		var sh := BoxShape3D.new(); sh.size = Vector3(s.x * 2.0 - .3, 2.0, s.y * 2.0 - .3); var q := PhysicsShapeQueryParameters3D.new(); q.shape = sh; q.transform = Transform3D(Basis(), Vector3(x, y + 1.9, z)); q.collision_mask = 1; if get_world_3d().direct_space_state.intersect_shape(q, 1).size(): return "Engel var"
	for it in DB.MACH[k].cost: if not G.has(it, DB.MACH[k].cost[it]): return "Eksik: " + DB.ITEMS[it].n
	return ""
func ore_at(p: Vector3) -> String:
	for a in World.inst.pts.ores: if Vector2(a[1] - p.x, a[3] - p.z).length() < 4.6: return DB.ORE[a[0]]
	return ""
func place(k: String, c: Vector2i, r: int, free := false) -> bool:
	var e := can(k, c, r); if e != "" and not free: Game.inst.note(e); Sfx.play("ui_bad"); return false
	if not free: G.pay(DB.MACH[k].cost)
	var m := {"k": k, "x": c.x, "z": c.y, "r": r}; _norm(m); _add(m); G.s.fac.m.append(m); _rewire(); G.touch_("fac"); Sfx.play("build", -4.0); Fx.ps("sparks", Fx.PAL.kor, center(m) + Vector3.UP * .5, 1.0); Fx.ps("dust", Fx.PAL.kor, center(m), 1.0); Game.inst.stat("build", 1); Game.inst.stat("build_" + k, 1); return true
func remove(c: Vector2i) -> void:
	if not grid.has(c): return
	var m: Dictionary = grid[c]; var s := size(m.k, m.r); for i in s.x: for j in s.y: grid.erase(Vector2i(m.x + i, m.z + j))
	M.erase(m); G.s.fac.m = G.s.fac.m.filter(func(q): return not is_same(q, m)); m.n.queue_free(); for it in DB.MACH[m.k].cost: G.add(it, DB.MACH[m.k].cost[it], false)
	for b in [m.i, m.o]: for it in b: G.add(it, int(b[it]), false)
	if m.it != "": G.add(m.it, 1, false)
	Sfx.play("remove"); _rewire(); G.touch_("fac")
const PARTS := {"miner": ["spin"], "press": ["move"], "assembler": ["arm1", "arm2"], "generator": ["spin"], "turret": ["head"]}
const OFF := {"assembler_arm1": Vector3(-1.1, 1.1, 0), "assembler_arm2": Vector3(1.1, 1.1, 0), "generator_spin": Vector3(0, 2.15, 0), "turret_head": Vector3(0, 1.52, 0)}
func _add(m: Dictionary) -> void:
	var n := Node3D.new(); root.add_child(n); m.n = n; n.position = center(m); n.rotation.y = m.r * PI * .5; m.parts = {}; var s := part(m.k); if s: n.add_child(s); m.parts["base"] = s
	for q in PARTS.get(m.k, []): var u := part(m.k + "_" + q); if u: n.add_child(u); u.position = OFF.get(m.k + "_" + q, Vector3.ZERO); m.parts[q] = u
	var z := size(m.k, 0); if m.k not in ["conveyor", "splitter"]: var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); var th = m.k in ["pole", "pylon"]; bx.size = Vector3(.6 if th else z.x * 2.0 - .2, 4.0 if not th else 8.0, .6 if th else z.y * 2.0 - .2); cs.shape = bx; cs.position.y = bx.size.y * .5; b.add_child(cs); n.add_child(b)
	if DB.MACH[m.k].p != 0 and Fx.ok(): var l := Label3D.new(); l.text = "⚡"; l.font = UiKit.font(); l.font_size = 120; l.modulate = Color(1, .3, .2); l.outline_size = 16; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.pixel_size = .008; l.position.y = 5.0 if z.x > 1 else 3.0; l.no_depth_test = true; l.visible = false; l.visibility_range_end = 60; n.add_child(l); m.ic = l
	var sz := size(m.k, m.r); for i in sz.x: for j in sz.y: grid[Vector2i(m.x + i, m.z + j)] = m
	M.append(m); if m.k == "miner": m.ore = ore_at(center(m))
	if m.k == "pylon": Game.inst.add_inter("py:%d,%d" % [m.x, m.z], center(m), 3.0, "Kor hattına tutun", func(): zip(m), "⤢")
func _rewire() -> void: # belts bend toward their feeders, power graph is rebuilt
	for m in M:
		if m.k != "conveyor": continue
		var c := Vector2i(m.x, m.z); var back := _feeds(c - DIR[m.r], c); var l := _feeds(c + DIR[(m.r + 1) % 4], c); var r := _feeds(c + DIR[(m.r + 3) % 4], c); var want := 0 if back or l == r else 1 if l else -1
		if m.get("bend", 0) != want:
			m.bend = want; for q in m.n.get_children(): q.queue_free()
			var s := part("conveyor" if want == 0 else "conveyor_turn"); if s: m.n.add_child(s); if want == -1: s.scale.x = -1.0
	var poles := M.filter(func(q): return q.k in ["pole", "pylon"]); var comp := []; for i in poles.size(): comp.append(i)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var cores := Game.inst.core.position; var any := false
	for i in poles.size():
		var a := center(poles[i]); if a.distance_to(cores) < 22.0: poles[i].base = true; _wire(st, a + Vector3.UP * 6.3, cores + Vector3(0, 7.4, 0)); any = true
		else: poles[i].base = false
		for j in i: var b := center(poles[j]); if a.distance_to(b) < (90.0 if poles[i].k == "pylon" and poles[j].k == "pylon" else 18.5): var ci: int = comp[i]; var cj: int = comp[j]; for q in comp.size(): if comp[q] == ci: comp[q] = cj
	for i in poles.size(): for j in i: var a := center(poles[i]); var b := center(poles[j]); if a.distance_to(b) < 18.5 or poles[i].k == "pylon" and poles[j].k == "pylon" and a.distance_to(b) < 90: _wire(st, a + Vector3.UP * (9.8 if poles[i].k == "pylon" else 6.3), b + Vector3.UP * (9.8 if poles[j].k == "pylon" else 6.3)); any = true
	var hot := {}; for i in poles.size(): if poles[i].base: hot[comp[i]] = true
	for i in poles.size(): poles[i].net = HUB if hot.has(comp[i]) else comp[i] # everything tied to the depot shares one net
	for m in M:
		if DB.MACH[m.k].p == 0: continue
		m.net = -1; var bd := 12.5; var bp: Dictionary = {}
		for q in poles: if not is_same(q, m): var d := center(q).distance_to(center(m)); if d < bd: bd = d; bp = q
		m.fed = _is_fed(m)
		if m.k != "pylon" and center(m).distance_to(cores) < 24.0 and (bp.is_empty() or bp.net != HUB): m.net = HUB; _wire(st, cores + Vector3(0, 7.4, 0), center(m) + Vector3.UP * (2.4 if m.k != "turret" else 1.2)); any = true
		elif bp.size() and m.k != "pylon": m.net = bp.net; _wire(st, center(bp) + Vector3.UP * (6.2 if bp.k == "pole" else 9.6), center(m) + Vector3.UP * (2.4 if m.k != "turret" else 1.2)); any = true
		elif m.k == "pylon": m.net = poles[poles.find(m)].net
	wires.mesh = st.commit() if any else null
const HUB := 9999
func _is_fed(m: Dictionary) -> bool:
	var s := size(m.k, m.r)
	for i in range(-1, s.x + 1):
		for j in range(-1, s.y + 1):
			var c := Vector2i(m.x + i, m.z + j); if not grid.has(c) or grid[c].k not in ["conveyor", "splitter"]: continue
			var b: Dictionary = grid[c]; if b.k == "splitter" or is_same(grid.get(c + DIR[b.r]), m): return true
	return false
## A machine wired to the depot and without a belt is served by hand cart: slower than belts, but it works right away.
func _cart(m: Dictionary, dt: float) -> void:
	if m.get("fed", false) or m.get("net", -1) != HUB: return
	m.ct = float(m.get("ct", 0.0)) + dt; if m.ct < 1.0: return
	m.ct = 0.0
	match m.k:
		"generator":
			if m.f > 0.0 or m.i.size(): return
			for it in ["pil", "kor_kulce"]:
				if G.count(it) > 0: G.s.items[it] = G.count(it) - 1; m.i[it] = 1; return
		"turret": if int(m.i.get("muhimmat", 0)) < 10 and G.count("muhimmat") > 0: G.s.items.muhimmat = G.count("muhimmat") - 1; m.i.muhimmat = int(m.i.get("muhimmat", 0)) + 1
		_:
			var r := recipe(m); if r.is_empty(): return
			for it in r["in"]: if int(m.i.get(it, 0)) < int(r["in"][it]) and G.count(it) > 0: G.s.items[it] = G.count(it) - 1; m.i[it] = int(m.i.get(it, 0)) + 1
func _wire(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var n := 8; var L := a.distance_to(b); var s := (b - a).cross(Vector3.UP).normalized() * .022
	for i in n: var u := float(i) / n; var v := float(i + 1) / n; var p := a.lerp(b, u) - Vector3.UP * sin(u * PI) * L * .05; var q := a.lerp(b, v) - Vector3.UP * sin(v * PI) * L * .05; for w in [s, Vector3.UP * .022]: for x in [p - w, p + w, q + w, p - w, q + w, q - w]: st.set_normal(Vector3.UP); st.add_vertex(x)
func _feeds(src: Vector2i, to: Vector2i) -> bool:
	if not grid.has(src): return false
	var m: Dictionary = grid[src]; return m.k == "conveyor" and Vector2i(m.x, m.z) + DIR[m.r] == to or m.k == "splitter"

# ---------------------------------------------------------------- simulation
func _physics_process(dt: float) -> void:
	if M.is_empty(): return
	_t += dt; _tp += dt; flow_t += dt
	if _tp > .5: _power(_tp); _tp = 0.0
	if _t >= .1: _sim(_t); _t = 0.0
	if flow_t > 60.0: G.s.fac.flow = flow.duplicate(); G.s.fac.t = Time.get_unix_time_from_system(); flow.clear(); flow_t = 0.0; G.dirty = true
func _power(dt: float) -> void:
	var sup := {}; var dem := {}; stats = {"sup": 0.0, "dem": 0.0}
	sup[HUB] = 30.0
	for m in M:
		if m.k == "generator":
			if m.f <= 0.0: for it in ["pil", "kor_kulce"]: if m.i.get(it, 0) > 0: m.i[it] -= 1; m.f = 60.0 if it == "pil" else 14.0; break
			m.pw = 1.0 if m.f > 0 else 0.0; m.f = maxf(0.0, m.f - dt); if m.pw > 0 and m.get("net", -1) >= 0: sup[m.net] = sup.get(m.net, 0.0) + 40.0
		elif DB.MACH[m.k].p < 0 and m.get("net", -1) >= 0: dem[m.net] = dem.get(m.net, 0.0) - DB.MACH[m.k].p
	for k in sup: stats.sup += sup[k]
	for k in dem: stats.dem += dem[k]
	for m in M: if DB.MACH[m.k].p < 0: var n: int = m.get("net", -1); m.pw = clampf(sup.get(n, 0.0) / maxf(1.0, dem.get(n, 1.0)), 0, 1) if n >= 0 else 0.0; if m.has("ic"): m.ic.visible = m.pw < .3
func recipe(m: Dictionary) -> Dictionary: var L: Array = DB.RECIPES.get(m.k, []); return L[clampi(m.rc, 0, L.size() - 1)] if L.size() else {}
func accept(m: Dictionary, it: String) -> bool:
	match m.k:
		"conveyor": if m.it == "": m.it = it; m.p = 0.0; return true
		"splitter": if m.it == "": m.it = it; m.p = 0.0; return true
		"storage": to_depot(it); return true
		"generator": if it in ["kor_kulce", "pil"] and m.i.get(it, 0) < 6: m.i[it] = m.i.get(it, 0) + 1; return true
		"turret": if it == "muhimmat" and m.i.get(it, 0) < 40: m.i[it] = m.i.get(it, 0) + 1; return true
		"smelter", "press", "refinery", "assembler":
			var r := recipe(m)
			if m.k == "smelter" and m.i.is_empty() and not r["in"].has(it): for q in DB.RECIPES.smelter.size(): if DB.RECIPES.smelter[q]["in"].has(it) and m.o.is_empty(): m.rc = q; r = recipe(m)
			if r["in"].has(it) and int(m.i.get(it, 0)) < int(r["in"][it]) * 3: m.i[it] = int(m.i.get(it, 0)) + 1; return true
	return false
func to_depot(it: String) -> void: G.add(it, 1, false); flow[it] = flow.get(it, 0) + 1; Game.inst.stat("make_" + it, 1)
func _out(m: Dictionary, it: String) -> bool: # push to any belt that leaves this machine
	var s := size(m.k, m.r); var ring := []
	for i in s.x: ring.append([Vector2i(m.x + i, m.z - 1)]); ring.append([Vector2i(m.x + i, m.z + s.y)])
	for j in s.y: ring.append([Vector2i(m.x - 1, m.z + j)]); ring.append([Vector2i(m.x + s.x, m.z + j)])
	for q in ring.size():
		var c: Vector2i = ring[(q + m.rr) % ring.size()][0]; if not grid.has(c): continue
		var b: Dictionary = grid[c]; if b.k == "conveyor" and not is_same(grid.get(c + DIR[b.r]), m) and accept(b, it): m.rr = (m.rr + q + 1) % ring.size(); return true
	return false
func _has_out(m: Dictionary) -> bool:
	var s := size(m.k, m.r); for i in range(-1, s.x + 1): for j in range(-1, s.y + 1): var c := Vector2i(m.x + i, m.z + j); if grid.has(c) and grid[c].k == "conveyor" and not is_same(grid.get(c + DIR[grid[c].r]), m) and not is_same(grid[c], m): return true
	return false
func _sim(dt: float) -> void:
	for m in M:
		if m.k not in ["conveyor", "splitter", "miner", "pole", "pylon", "storage"]: _cart(m, dt)
		match m.k:
			"conveyor":
				if m.it == "": continue
				m.p = minf(1.0, m.p + dt * 2.2)
				if m.p >= 1.0:
					var c = Vector2i(m.x, m.z) + DIR[m.r]
					if dcell.has_point(c): to_depot(m.it); m.it = ""
					elif grid.has(c) and not (grid[c].k == "conveyor" and (grid[c].r + 2) % 4 == m.r) and accept(grid[c], m.it): m.it = ""
			"splitter":
				if m.it == "": continue
				m.p = minf(1.0, m.p + dt * 3.0)
				if m.p >= 1.0: for q in 4: var a: int = (m.rr + q) % 4; var c = Vector2i(m.x, m.z) + DIR[a]; if grid.has(c) and grid[c].k != "splitter" and not (grid[c].k == "conveyor" and Vector2i(grid[c].x, grid[c].z) + DIR[grid[c].r] == Vector2i(m.x, m.z)) and accept(grid[c], m.it): m.it = ""; m.rr = (a + 1) % 4; break
			"miner":
				m.t += dt * m.pw; m.s = "çalışıyor" if m.pw > 0 else "elektrik yok"
				if m.t > 1.8:
					if _out(m, m.ore): m.t = 0.0
					elif not _has_out(m): if m.t > 3.6: to_depot(m.ore); m.t = 0.0
			"smelter", "press", "refinery", "assembler":
				for it in m.o.keys():
					if m.o[it] > 0:
						if _out(m, it): m.o[it] -= 1
						elif not _has_out(m): to_depot(it); m.o[it] -= 1
				for it in m.o.keys(): if m.o[it] <= 0: m.o.erase(it)
				var r := recipe(m); var tot := 0; for it in m.o: tot += m.o[it]
				if m.get("run", false):
					m.t += dt * m.pw; m.s = "üretiyor" if m.pw > 0 else "elektrik yok"; if m.t >= r.t: m.t = 0.0; m.run = false; for it in r.out: m.o[it] = int(m.o.get(it, 0)) + int(r.out[it])
				elif tot < 6:
					var yes := true; for it in r["in"]: if int(m.i.get(it, 0)) < int(r["in"][it]): yes = false
					if yes: for it in r["in"]: m.i[it] -= int(r["in"][it]); if m.i[it] <= 0: m.i.erase(it)
					m.run = yes; m.s = "girdi bekliyor"
			"turret": _turret(m, dt)
	var out: String = str(G.s.fac.get("out", "")) # depot feeds belts that lead away from it
	if out != "" and G.has(out):
		for i in range(dcell.position.x - 1, dcell.end.x + 1): for j in range(dcell.position.y - 1, dcell.end.y + 1):
			var c := Vector2i(i, j); if grid.has(c) and grid[c].k == "conveyor" and grid[c].it == "" and not dcell.has_point(c + DIR[grid[c].r]) and dcell.has_point(c - DIR[grid[c].r]) and G.has(out): grid[c].it = out; grid[c].p = 0.0; G.s.items[out] = G.count(out) - 1
func _turret(m: Dictionary, dt: float) -> void:
	m.t -= dt; if m.pw < .2: return
	var c := center(m) + Vector3.UP * 1.9; var b: Enemy = null; var bd := 30.0
	for e in Enemy.all: if is_instance_valid(e) and e.alive(): var d: float = e.global_position.distance_to(c); if d < bd: bd = d; b = e
	m.tg = b; if b == null or m.t > 0.0: return
	var am: int = m.i.get("muhimmat", 0); m.t = .28 if am > 0 else .7; m.f += 1.0; if am > 0 and m.f > 5: m.f = 0; m.i.muhimmat = am - 1
	var dir := (b.mid() - c).normalized(); Bolt.fire(c + dir * 1.8, dir, 60.0, (34.0 + 14.0 * G.s.lv) * (1.0 if am > 0 else .5), Color(1, .7, .25), m.n, true); Sfx.at("shot", c, -6.0)

# ---------------------------------------------------------------- visuals
func _process(dt: float) -> void:
	var a := 0; var b := 0; var ma := it_a.multimesh; var mb := it_b.multimesh; var cp := Game.inst.focus_pos() if Game.inst.hero else Vector3.ZERO
	for m in M:
		if m.n.position.distance_to(cp) > 130.0 and not mode: continue
		if m.k in ["conveyor", "splitter"]:
			if m.it != "" and a < 500 and b < 500:
				var o: Vector3 = m.n.position; var f := Vector3(DIR[m.r].x, 0, DIR[m.r].y); var q = o + f * (m.p * 2.0 - 1.0); var bd: int = m.get("bend", 0)
				if bd != 0 and m.p < .5: var s := Vector3(DIR[(m.r + (1 if bd == 1 else 3)) % 4].x, 0, DIR[(m.r + (1 if bd == 1 else 3)) % 4].y); q = o + s * (1.0 - m.p * 2.0)
				var t := Transform3D(Basis(Vector3.UP, m.n.rotation.y), q + Vector3.UP * .78); var col := Color(DB.ITEMS[m.it].get("c", "#cccccc"))
				if m.it in ["demir_cevher", "kor_cevher", "akim_tasi", "kristal"]: ma.set_instance_transform(a, t); ma.set_instance_color(a, col); a += 1
				else: mb.set_instance_transform(b, t); mb.set_instance_color(b, col); b += 1
		elif m.parts.size() > 1:
			var w: bool = m.pw > .05 and (m.k in ["miner", "generator"] or m.get("run", false))
			match m.k:
				"miner": if w: m.parts.spin.rotation.y += dt * 6.0; m.parts.spin.position.y = sin(Time.get_ticks_msec() * .002) * .22 - .1
				"generator": if w: m.parts.spin.rotation.x += dt * 7.0
				"press": m.parts.move.position.y = -absf(sin(m.t * 3.0)) * 1.0 if w else 0.0
				"assembler": if w: m.parts.arm1.rotation.y = sin(m.t * 3.0) * .9; m.parts.arm2.rotation.y = -sin(m.t * 3.0 + 1.0) * .9
				"turret": var e = m.get("tg"); if e != null and is_instance_valid(e): var d: Vector3 = e.global_position - m.n.position; m.parts.head.global_rotation.y = lerp_angle(m.parts.head.global_rotation.y, atan2(d.x, d.z), 1.0 - exp(-12.0 * dt))
	ma.visible_instance_count = a; mb.visible_instance_count = b
	if mode: _build(dt)

# ---------------------------------------------------------------- build mode
func toggle() -> void:
	if mode: close(); return
	var h := Game.inst.hero; if h.st != "move" or World.inst.ote_env or h.in_combat > 0.0: Game.inst.note("Şimdi inşa edilemez"); return
	mode = true; Inp.blocked = true; Inp.capture(false); pan = h.global_position; pan.y = gy(pan.x, pan.z); last = Vector2i(99999, 0); Game.inst.ui.build(true); ptr = get_viewport().get_visible_rect().size * .5
	if gplane == null and Fx.ok(): gplane = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); gplane.mesh = pm; var s := ShaderMaterial.new(); s.shader = load("res://shaders/grid.gdshader"); gplane.material_override = s; gplane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(gplane)
	if gplane: gplane.visible = true
func close() -> void:
	mode = false; Inp.blocked = false; Inp.capture(true); Game.inst.cam.end_cine(); if ghost: ghost.queue_free(); ghost = null; gk = ""
	if gplane: gplane.visible = false
	Game.inst.ui.build(false); G.save()
func select(k: String) -> void: kind = k; del = false; last = Vector2i(99999, 0)
func _build(dt: float) -> void:
	var mv := Inp.raw_move(); pan += Vector3(mv.x, 0, mv.y) * dt * zoom * .9; pan.y = lerpf(pan.y, gy(pan.x, pan.z), .1); var cam := Game.inst.cam; cam.set_cine(pan + Vector3(0, zoom, zoom * .62), pan, 50.0, false); if gplane: gplane.position = Vector3(snappedf(pan.x, 2.0), pan.y + .07, snappedf(pan.z, 2.0))
	var o := cam.project_ray_origin(ptr); var d := cam.project_ray_normal(ptr); if absf(d.y) < .01: return
	var p := o + d * ((pan.y - o.y) / d.y); p.y = gy(p.x, p.z); p = o + d * ((p.y - o.y) / d.y); var s := size(kind, rot); cur = w2c(p - Vector3(s.x - 1, 0, s.y - 1)) if not del else w2c(p)
	if gk != kind and Fx.ok():
		if ghost: ghost.queue_free()
		ghost = Node3D.new(); add_child(ghost); gk = kind; ghost.add_child(part(kind))
		for q in PARTS.get(kind, []): var u := part(kind + "_" + q); ghost.add_child(u); u.position = OFF.get(kind + "_" + q, Vector3.ZERO)
	if ghost:
		ghost.visible = not del; var x := (cur.x + s.x * .5) * 2.0; var z := (cur.y + s.y * .5) * 2.0; ghost.position = Vector3(x, gy(x, z) + .03, z); ghost.rotation.y = rot * PI * .5; var e := can(kind, cur, rot); ok = e == ""; Game.inst.ui.build_hint(e)
		for mi in ghost.find_children("*", "MeshInstance3D", true, false): mi.material_override = _gmat(ok)
	if held: tap()
static var _gm := {}
func _gmat(g: bool) -> Material:
	if not _gm.has(g): var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(.3, .9, 1, .45) if g else Color(1, .2, .15, .45); m.emission_enabled = true; m.emission = Color(.1, .5, .7) if g else Color(.7, .1, .05); _gm[g] = m
	return _gm[g]
func tap() -> void:
	if cur == last: return
	if del: remove(cur); last = cur; return
	if kind == "conveyor" and held and last.x != 99999: # dragging lays a continuous belt
		var st := cur - last; if absi(st.x) + absi(st.y) == 1: rot = DIR.find(st); if grid.has(last) and grid[last].k == "conveyor": grid[last].r = rot; grid[last].n.rotation.y = rot * PI * .5
	elif last.x != 99999 and kind != "conveyor": return
	if grid.has(cur) and kind == "conveyor": last = cur; _rewire(); return
	place(kind, cur, rot); last = cur
func press(on: bool) -> void:
	held = on
	if on: last = Vector2i(99999, 0); _build(0.0)
	else: last = Vector2i(99999, 0)

# ---------------------------------------------------------------- interaction
func near(p: Vector3) -> Variant:
	if M.is_empty() or World.inst.ote_env: return null
	var c := w2c(p); for r in 3: for i in range(-r, r + 1): for j in range(-r, r + 1): var q := c + Vector2i(i, j); if grid.has(q) and grid[q].k in ["smelter", "press", "refinery", "assembler", "generator", "turret", "miner"]: var m: Dictionary = grid[q]; return {"id": "m", "p": center(m), "t": DB.MACH[m.k].n, "cb": func(): Game.inst.ui.machine(m), "i": "✇"}
	return null
func zip(m: Dictionary) -> void:
	var a := center(m); var dir := Game.inst.cam.flat_fwd(); var b: Dictionary = {}; var bs := -1.0
	for q in M: if q.k == "pylon" and not is_same(q, m): var d := center(q) - a; if d.length() < 90.0: var s := (d * Vector3(1, 0, 1)).normalized().dot(dir); if s > bs: bs = s; b = q
	if b.is_empty(): Game.inst.note("Menzilde başka kule yok (90 m)"); return
	Game.inst.hero.start_zip(a + Vector3.UP * 9.6, center(b) + Vector3.UP * 9.6)
