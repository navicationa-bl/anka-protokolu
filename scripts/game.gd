class_name Game extends Node3D
## Boot, world streaming around the player, encounters, interaction and session flow.
static var inst: Game
var world: World; var hero: Hero; var cam: CamRig; var ui: Ui; var story: Story; var fac: Factory; var traffic: Traffic; var peds: Peds; var jobs: Jobs; var ote: Ote; var core: Core; var ready_ := false; var bot: Node
var enemies := {}; var _nid := 1; var camps := {}; var inter := []; var near_i: Variant = null; var _ti := 0.0; var _tc := 0.0; var _ts := 0.0; var region := ""; var _slow := 0; var _tsc := 1.0; var combat_t := 0.0; var boss: Enemy; var beacons := []; var args := {}; var raid := {}; var tokens := 0.0; var combo := 0; var combo_t := 0.0; var fight_dmg := 0.0; var _surf := ""

func _ready() -> void:
	inst = self; process_mode = Node.PROCESS_MODE_ALWAYS; Fx.root = self
	for a in OS.get_cmdline_user_args(): args[a.get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "1"
	if args.has("server"): await _server(); return
	if args.has("fresh"): G.no_save = true; G.s = G.fresh()
	if args.has("q"): G.set_.q = int(args.q)
	if args.has("scale"): G.set_.scale = float(args.scale)
	add_child(Post.new()); ui = Ui.new(); add_child(ui)
	if args.has("bot"): bot = load("res://dev/bot.gd").new(); add_child(bot); Inp.bot = true
	if args.has("net"): add_child(load("res://dev/nettest.gd").new())
	if args.has("shots"): add_child(load("res://dev/shots.gd").new())
	if args.has("lab"): add_child(load("res://dev/lab.gd").new())
	apply_settings()
	if args.has("play"): await start()
	else: ui.title()
func apply_settings() -> void:
	var v := get_viewport(); var q: int = G.set_.q; apply_scale()
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q < 3 else Viewport.SCREEN_SPACE_AA_SMAA; v.mesh_lod_threshold = [4.0, 2.0, 1.0, .7][q]; Engine.max_fps = int(G.set_.fps); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if G.set_.vsync else DisplayServer.VSYNC_DISABLED)
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][q], q < 3); Fx.low = q == 0; var sq: int = [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][q]; RenderingServer.directional_soft_shadow_filter_set_quality(sq); RenderingServer.positional_soft_shadow_filter_set_quality(sq); if world: world.apply_quality(q)
	Sfx.apply()

func _server() -> void:
	Net.dedicated = true; G.no_save = true; G.s.name = "Sunucu"; var port := int(args.get("port", OS.get_environment("PORT") if OS.get_environment("PORT") != "" else str(Net.PORT))); print("ANKA PROTOKOLU sunucusu basliyor, port ", port)
	world = World.new(); add_child(world); await world.build(0); _systems(); ready_ = true
	if not Net.host(port, args.has("ws")): get_tree().quit(1); return
	Net.chat.connect(func(w, t): print("[sohbet] ", w, ": ", t)); Net.status.connect(func(t): print("[durum] ", t)); print("Sunucu hazir")
func _systems() -> void:
	core = Core.new(); add_child(core); var d: Array = world.pts.factory.p; core.position = Vector3(d[0], d[1], d[2]); ote = Ote.new(); add_child(ote)
func shake_at(p: Vector3, k: float) -> void:
	if cam: cam.shake(clampf(k - p.distance_to(cam.global_position) * .02, 0, .6))
func start() -> void:
	ui.loading(true); await get_tree().process_frame; await get_tree().process_frame
	world = World.new(); add_child(world); world.progress.connect(func(p, w): ui.load_p(p, w)); world.hour = G.s.hour; await world.build(G.set_.q); _systems()
	cam = CamRig.new(); add_child(cam); cam.current = true; hero = Hero.new(); hero.cam = cam; add_child(hero); cam.focus = hero
	fac = Factory.new(); add_child(fac); traffic = Traffic.new(); add_child(traffic); peds = Peds.new(); add_child(peds); jobs = Jobs.new(); add_child(jobs); _places(); story = Story.new(); add_child(story)
	var st: Array = world.pts.start; var pos := Vector3(st[0], st[1] + .1, st[2]); var y := deg_to_rad(st[3])
	if G.s.pos.size() == 3 and absf(G.s.pos[0]) < 1600 and G.s.pos[1] < 700: pos = Vector3(G.s.pos[0], maxf(G.s.pos[1], world.ground(G.s.pos[0], G.s.pos[2])) + .3, G.s.pos[2])
	hero.teleport(pos, y); ready_ = true; for i in 5: await get_tree().process_frame
	ui.loading(false); ui.play_hud(); Inp.capture(true); story.begin()

# ---------------------------------------------------------------- places
func add_inter(id: String, p: Vector3, r: float, txt: String, cb: Callable, icon := "") -> void: inter.append({"id": id, "p": p, "r": r, "t": txt, "cb": cb, "i": icon})
func del_inter(id: String) -> void: inter = inter.filter(func(x): return x.id != id)
func model(id: String, p: Vector3, y := 0.0, s := 1.0) -> Node3D:
	var n := Node3D.new(); add_child(n); n.position = p; n.rotation.y = y; n.scale = Vector3.ONE * s
	for m in world.mesh_of(id): var mi := MeshInstance3D.new(); mi.mesh = m[0]; mi.transform = m[1]; mi.visibility_range_end = 300.0; n.add_child(mi)
	return n
func _places() -> void:
	for b in world.pts.beacons:
		var p := Vector3(b[1], b[2], b[3]); var n: Node3D = load("res://assets/mach/charger.glb").instantiate(); add_child(n); MatLib.bind(n); n.position = p; n.scale = Vector3.ONE * .62; world.box(p + Vector3.UP * .7, Vector3(1.8, 1.4, 1.8)); beacons.append({"n": b[0], "p": p, "node": n, "spin": n.find_child("spin", true, false)}); add_inter("b:" + b[0], p, 3.4, "", func(): use_beacon(b[0]), "◈")
	for i in world.pts.chests.size(): if not float(i) in G.s.chests and not i in G.s.chests: var a: Array = world.pts.chests[i]; var p := Vector3(a[0], a[1], a[2]); var n := model("treasure_chest", p, deg_to_rad(a[3])); add_inter("c:%d" % i, p, 2.3, "Sandığı aç", func(): open_chest(i, n), "▣")
	for i in world.pts.feathers.size(): if not float(i) in G.s.feathers and not i in G.s.feathers: var a: Array = world.pts.feathers[i]; _feather(i, Vector3(a[0], a[1], a[2]))
	for i in world.pts.ores.size(): var a: Array = world.pts.ores[i]; var p := Vector3(a[1], a[2], a[3]); model("ore_" + a[0], p, i * 1.7); add_inter("o:%d" % i, p, 4.0, "%s topla" % DB.ITEMS[DB.ORE[a[0]]].n, func(): mine(i), "◆")
	for a in world.pts.park: var v := Vehicle.new(); add_child(v); v.setup("car", Vehicle.COLS[int(G.s.car) % 8]); v.position = Vector3(a[0], a[1] + .1, a[2]); v.rotation.y = deg_to_rad(a[3]); v.yaw = v.rotation.y
var feathers := []
func _feather(i: int, p: Vector3) -> void:
	var m := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var P := [[Vector3(0, -.45, 0), Vector2(.5, 0)], [Vector3(-.16, .1, 0), Vector2(0, .6)], [Vector3(.05, .55, 0), Vector2(.5, 1)], [Vector3(.16, .1, 0), Vector2(1, .6)]]
	for j in [0, 1, 2, 0, 2, 3]: st.set_uv(P[j][1]); st.add_vertex(P[j][0])
	m.mesh = st.commit(); var s := ShaderMaterial.new(); s.shader = load("res://shaders/wings.gdshader"); m.material_override = s; m.visibility_range_end = 160.0; add_child(m); m.position = p + Vector3.UP * .3; m.scale = Vector3.ONE * 1.5; feathers.append([i, p, m])
func use_beacon(n: String) -> void:
	if not n in G.s.beacons: G.s.beacons.append(n); G.touch_("beacons"); Sfx.play("beacon"); callout("İşaret bağlandı · " + n, "isima"); G.gain_xp(60); G.add("anka_isigi", 40)
	else: hero.revive_all(); hero.stam = 100; Sfx.play("heal"); note("Ekip dinlendi"); ui.open("map")
	Fx.element_burst(hero.global_position, "isima", 5.0); G.save()
func travel(n: String) -> void:
	for b in beacons: if b.n == n: ui.fade(func(): leave_ote(); hero.teleport(b.p + Vector3(2.4, .3, 1.6), 0.6)); return
func open_chest(i: int, n: Node3D) -> void:
	if i in G.s.chests: return
	G.s.chests.append(i); del_inter("c:%d" % i); Sfx.play("chest"); Fx.element_burst(n.position, "isima", 3.0); G.add("kredi", randi_range(300, 900)); G.add("anka_isigi", 20); G.add(["xp_kitap", "devre", "yanki_tozu", "demir_kulce"].pick_random(), randi_range(2, 4)); if randf() < .45: G.new_gear(int(G.s.lv))
	G.gain_xp(40); var tw := create_tween(); tw.tween_interval(.4); tw.tween_property(n, "scale", Vector3.ONE * .01, .4); tw.tween_callback(n.queue_free); stat("chest", 1)
var _mined := {}
func mine(i: int) -> void:
	var a: Array = world.pts.ores[i]; if Time.get_ticks_msec() < int(_mined.get(i, 0)): note("Damar dinleniyor"); return
	_mined[i] = Time.get_ticks_msec() + 9000; hero.yaw = atan2(a[1] - hero.global_position.x, a[3] - hero.global_position.z); hero._begin("mine", 1.2); hero.vis.play("mining", .1, 1.7, true); Sfx.at("mine", hero.global_position); var tw := create_tween(); tw.tween_interval(.9); tw.tween_callback(func(): G.add(DB.ORE[a[0]], 6); Fx.burst(Vector3(a[1], a[2] + 1, a[3]), DB.EL.kor.c, 20, 5, .12, .5, -9.0); stat("mine", 6))

# ---------------------------------------------------------------- vehicles
func enter_vehicle(v: Vehicle) -> void:
	if hero.st != "move": return
	hero.st = "drive"; hero.vehicle = v; hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; hero.collision_layer = 0; hero.collision_mask = 0; hero.vis.show_weapon(false); hero.vis.visible = v.kind == "car"; hero.vis.play("driving", .1); v.enter(); cam.vehicle = true; cam.focus = v; cam.dist = 7.2 if v.kind in ["car", "van"] else 12.0; cam.off = Vector3(0, 1.5 if v.kind == "car" else 3.0, 0); cam.yaw = v.rotation.y + PI; note("%s · Gaz/Fren %s · Nitro %s · El freni %s · İn %s" % [Vehicle.V[v.kind].n, "W/S", "Shift", "Boşluk", "F"] if not Inp.touch else Vehicle.V[v.kind].n); stat("drive", 1)
func exit_vehicle(_force := false) -> void:
	var v: Vehicle = hero.vehicle; if v == null: return
	v.leave(); hero.vehicle = null; hero.st = "move"; hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT; hero.collision_layer = 2; hero.collision_mask = 1 | 8; hero.vis.visible = true; hero.vis.position = Vector3.ZERO; var s = v.global_basis.x * (Vehicle.V[v.kind].size.x * .5 + .7); var p = v.global_position + s; var q := PhysicsRayQueryParameters3D.create(v.global_position + Vector3.UP, p + Vector3.UP + s * .3, 1); if get_world_3d().direct_space_state.intersect_ray(q): p = v.global_position - s
	hero.global_position = p + Vector3.UP * .3; hero.velocity = Vector3.ZERO; hero.reset_physics_interpolation(); cam.vehicle = false; cam.focus = hero; cam.dist = 3.9; cam.off = Vector3(0, 1.55, 0)
func focus_pos() -> Vector3: return hero.vehicle.global_position if hero.vehicle else hero.global_position

# ---------------------------------------------------------------- enemies
func enemy_by_id(i: int) -> Enemy: var e = enemies.get(i); return e if e != null and is_instance_valid(e) and not e.is_queued_for_deletion() else null
func make_enemy(ty: String, lv: int, id: int, p: Vector3, y := 0.0) -> Enemy: var e := Enemy.new(); e.setup(ty, lv, id, p, y); add_child(e); enemies[id] = e; e.reset_physics_interpolation(); Fx.element_burst(p, e.el, 3.0); return e
func spawn(ty: String, lv: int, p: Vector3, tag: String, y := 0.0) -> Enemy: _nid += 1; var e := make_enemy(ty, lv, _nid, p, y); e.camp = tag; e.tagn = tag.hash() % 60000; return e
func spawn_wave(types: Array, p: Vector3, lv: int, tag: String) -> void:
	for i in types.size():
		var a := TAU * i / types.size(); var q := p + Vector3(cos(a), 0, sin(a)) * (0.0 if types.size() == 1 else 3.0 + types.size() * .4); if not world.ote_env or q.y < 1000: q.y = maxf(p.y if absf(world.ground(q.x, q.z) - p.y) > 3.0 else world.ground(q.x, q.z), -50) + .1
		spawn(types[i], lv, q, tag, randf() * TAU)
func clear_puppet_enemies() -> void:
	for k in enemies.keys(): var e := enemy_by_id(k); if e and e.puppet: e.queue_free(); enemies.erase(k)
func clear_tag(tag: String) -> void: for k in enemies.keys(): var e := enemy_by_id(k); if e and e.camp == tag: e.queue_free()
func count_tag(tag: String) -> int:
	var n := 0; var h := tag.hash() % 60000
	for e in get_tree().get_nodes_in_group("enemy"): if e.tagn == h and e.alive(): n += 1
	return n
func _targets_near(p: Vector3, r: float) -> bool:
	for h in get_tree().get_nodes_in_group("target"): if not h is Core and h.global_position.distance_to(p) < r: return true
	return false
func _encounters() -> void:
	if not Net.is_host(): return
	var now := Time.get_ticks_msec() / 1000.0; var L := []
	for c in world.pts.camps: L.append([c.id, c.p, c.lv, c.t])
	for b in world.pts.bosses: if story == null or story.boss_open(b.id): L.append([b.id, b.p, b.lv, [b.t]])
	for c in L:
		var k: String = c[0]; var p := Vector3(c[1][0], c[1][1], c[1][2]); var s: Dictionary = camps.get(k, {"on": false, "cd": 0.0}); camps[k] = s; var near := _targets_near(p, 95.0)
		if not s.on and near and now > s.cd and not world.ote_env: s.on = true; spawn_wave(c[3], p, maxi(int(c[2]), int(G.s.lv) - 1), k)
		elif s.on and count_tag(k) == 0: s.on = false; s.cd = now + 480.0
		elif s.on and not _targets_near(p, 170.0): s.on = false; clear_tag(k)
func attack_token(e: Enemy) -> bool:
	var n := 0
	for o in get_tree().get_nodes_in_group("enemy"): if o != e and o.alive() and o.st == "attack": n += 1
	return n < (2 if e.d.atks[0][4] < 13 else 3) + Net.count() - 1
func nearest_target(p: Vector3) -> Node3D:
	var b: Node3D = null; var d := 1e9; for h in get_tree().get_nodes_in_group("target"): if not h.has_method("targetable") or h.targetable(): var q: float = h.global_position.distance_to(p); if q < d: d = q; b = h
	return b
func local_targets() -> Array:
	var o := []
	if hero and hero.targetable(): o.append(hero)
	if core and core.on and Net.is_host(): o.append(core)
	return o
func engaged(e: Enemy) -> void: if e.boss: boss = e; Sfx.music("boss"); if ui: ui.boss_intro(e)
func on_kill(e: Enemy) -> void:
	enemies.erase(e.nid)
	if hero == null: return
	if hero.global_position.distance_to(e.global_position) < 75.0 or e.hurt_by_me:
		G.s.kills += 1; var k := 1.0 + e.lv * .12; G.gain_xp(int((420 if e.boss else 26) * k)); G.add("kredi", int((2600 if e.boss else 90) * k), e.boss); G.add(e.d.drop, 6 if e.boss else 1)
		if e.boss: G.add("anka_isigi", 320 if not G.s.flags.get("kill_" + e.type, false) else 60); G.s.flags["kill_" + e.type] = true; for i in 2: G.new_gear(int(G.s.lv))
		elif randf() < .06: G.new_gear(int(G.s.lv))
		if story: story.on_kill(e)
	if e == boss: boss = null
	if ui: ui.on_kill(e)

# ---------------------------------------------------------------- raid on the base
func start_raid(waves: int, lv: int, tag := "raid") -> void: raid = {"w": 0, "n": waves, "lv": lv, "tag": tag, "t": 4.0}; core.on = true; core.hp = 3000.0 + lv * 260.0; core.mhp = core.hp; ui.callout("YANKI BASKINI — Çekirdeği koru!", "bosluk"); Sfx.music("battle")
func _raid(dt: float) -> void:
	if raid.is_empty() or not Net.is_host(): return
	if count_tag(raid.tag) > 0: return
	raid.t -= dt
	if raid.t > 0.0: return
	if raid.w >= raid.n: raid_end(true); return
	raid.w += 1; raid.t = 4.0; var sets := [["yanki_avci", "yanki_avci", "drone"], ["yanki_avci", "spider", "yanki_buyucu", "drone"], ["spider", "spider", "yanki_avci", "sentinel"], ["yanki_dev", "yanki_avci", "yanki_avci", "yanki_buyucu", "drone"]]; note("Dalga %d / %d" % [raid.w, raid.n]); var a := randf() * TAU; var c := core.position + Vector3(cos(a), 0, sin(a)) * 40.0; c.x = clampf(c.x, 806, 996); c.z = clampf(c.z, -50, 145); c.y = 22.0; spawn_wave(sets[mini(raid.w - 1, 3)], c, raid.lv, raid.tag); for k in enemies: var e := enemy_by_id(k); if e and e.camp == raid.tag: e.raid = true
func raid_end(win: bool) -> void:
	if raid.is_empty(): return
	var tag: String = raid.tag; raid = {}; core.on = false; clear_tag(tag); Sfx.play("quest" if win else "down"); ui.callout("Üs korundu" if win else "Çekirdek düştü — tekrar dene", "isima" if win else "kor"); if win: G.add("celik_parca", 10); G.add("anka_isigi", 80); G.gain_xp(300); stat("raid", 1)

# ---------------------------------------------------------------- feel
func slowmo(s: float, d: float, _solo := false) -> void:
	if Net.online: return
	Engine.time_scale = s; _slow = Time.get_ticks_msec() + int(d * 1000)
func note(t: String) -> void: if ui: ui.note(t)
func callout(t: String, el := "isima") -> void: if ui: ui.callout(t, el)
func ult_show(id: String, n: String) -> void: if ui: ui.ult_show(id, n)
func damaged(a: float) -> void: if ui: ui.damaged(a)
func combo_hit(e: Enemy, a: float) -> void: combo += 1; combo_t = 3.0; fight_dmg += a; if ui: ui.combo(combo); if e.boss: boss = e
func stat(k: String, n: int) -> void: G.s.daily[k] = int(G.s.daily.get(k, 0)) + n; if story: story.on_stat(k, n)
func fallen() -> void: if ui: ui.fade_text("EKİP DÜŞTÜ", 2.8)
func respawn() -> void:
	hero.revive_all(); hero.st = "move"; var b: Dictionary = {}; var bd := 1e9
	if world.ote_env: ote.fail(); return
	for x in beacons: if x.n in G.s.beacons: var d: float = x.p.distance_to(hero.global_position); if d < bd: bd = d; b = x
	hero.teleport(b.p + Vector3(2.4, .3, 1.6)); hero.vis.play("idle_subtle", 0.0); if raid.size(): raid_end(false)
func leave_ote() -> void: if world.ote_env: ote.leave()
func surface(p: Vector3) -> String: return "metal" if p.y > 1500 else "stone" if absf(p.x) < 352 and absf(p.z) < 352 or p.x < -840 else "dirt" if p.x > 560 else "grass"
const REG := [[-176, 122, 40, "Nermin Çay Evi"], [-108, 100, 60, "Galata Meydanı"], [-1010, 48, 190, "Gümüş Saray"], [900, 48, 112, "Kor Üssü"], [1200, 120, 80, "Kızıl Maden"], [1320, -390, 95, "Yarık"], [-120, -600, 60, "Orman Tapınağı"], [-20, -820, 90, "Anka Yuvası"], [1330, 330, 70, "Vaha"], [300, -640, 70, "Orman Gölü"], [30, 300, 95, "Liman"], [290, 0, 70, "Hangar Bölgesi"], [24, 24, 110, "Neon Merkez"]]
func region_of(p: Vector3) -> Array:
	if world.ote_env: return ["Öte", "ÖTE"]
	for r in REG: if Vector2(p.x - r[0], p.z - r[1]).length() < r[2]: return [r[3], "NOVA GALATA" if absf(p.x) < 400 and absf(p.z) < 400 else "GÜMÜŞ NAİPLİK" if p.x < -700 else "ÇORAK HAT" if p.x > 560 else "KUZEY ORMANI"]
	return ["Nova Galata", "UFUK ŞEHRİ"] if absf(p.x) < 352 and absf(p.z) < 352 else ["Boğaz Köprüsü", "NOVA GALATA"] if p.x < -352 and absf(p.z - 48) < 40 else ["Çorak Hat", "SINIR BÖLGESİ"] if p.x > 460 else ["Kuzey Ormanı", "YABAN"] if p.z < -352 else ["Sahil", "NOVA GALATA"]

var _pf := 0.0; var _pn := 0; var _low := 0; var _ok := 0; var _res := 1.0
## Keeps the chosen frame rate by moving the 3D resolution between 55 % and 100 % of the setting.
func _pace(dt: float) -> void:
	if not G.set_.get("auto", true) or bot or args.has("q") or get_tree().paused or DisplayServer.get_name() == "headless": return
	_pf += dt / maxf(Engine.time_scale, .01); _pn += 1
	if _pf < 1.0: return
	var fps := _pn / _pf; var goal := float(G.set_.fps) if int(G.set_.fps) > 0 else 60.0; goal = minf(goal, maxf(30.0, DisplayServer.screen_get_refresh_rate())); _pf = 0.0; _pn = 0
	_low = _low + 1 if fps < goal * .86 else 0; _ok = _ok + 1 if fps > goal * .97 else 0; var r := _res
	if _low >= 2: _low = 0; r = maxf(.55, _res - .1)
	elif _ok >= 12: _ok = 0; r = minf(1.0, _res + .05)
	if r != _res: _res = r; apply_scale()
func apply_scale() -> void:
	var v := get_viewport(); var s: float = clampf(G.set_.scale * _res, .4, 1.0); v.scaling_3d_scale = s; v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if s < .99 and int(G.set_.q) >= 2 and RenderingServer.get_current_rendering_method() == "forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR
func _process(dt: float) -> void:
	Enemy.slow_tick()
	if _slow > 0 and Time.get_ticks_msec() > _slow: Engine.time_scale = 1.0; _slow = 0
	if not ready_: return
	_pace(dt); _tc -= dt
	if _tc < 0.0: _tc = 1.0; _encounters()
	_raid(dt)
	if hero == null: return
	var p := focus_pos(); combo_t -= dt; if combo_t < 0.0 and combo > 0: combo = 0; ui.combo(0)
	if hero.vehicle: hero.global_transform = hero.vehicle.get_global_transform_interpolated(); hero.vis.position = hero.vehicle.seat(); hero.vis.rotation = Vector3.ZERO; if (Inp.just("interact")) and absf(hero.vehicle.sp) < 14: exit_vehicle(); return
	for b in beacons: if b.spin: b.spin.rotation.y += dt * 1.4
	for f in feathers: if f[2].visible: f[2].rotation.y += dt * 1.6; if f[1].distance_to(p + Vector3.UP) < 2.7: f[2].visible = false; G.s.feathers.append(f[0]); G.add("anka_isigi", 15, false); Sfx.play("feather"); Fx.burst(f[1], Color(1, .6, .2), 40, 4, .16, .8, 1.0); note("Anka tüyü  %d / %d" % [G.s.feathers.size(), world.pts.feathers.size()]); stat("feather", 1); if G.s.feathers.size() % 10 == 0: G.add("anka_tuyu", 1); G.add("anka_isigi", 160)
	_ti -= dt
	if _ti < 0.0: _ti = .12; _find_inter(p); _ambience(p)
	if near_i != null and Inp.just("interact") and hero.st == "move": Sfx.play("ui_click"); near_i.cb.call()
	_ts += dt; if _ts > 5.0: _ts = 0.0; G.s.hour = world.hour; if hero.is_on_floor() and hero.st == "move" and not world.ote_env: G.s.pos = [p.x, p.y, p.z]; G.dirty = true
func _find_inter(p: Vector3) -> void:
	near_i = null; if hero.st != "move" or Inp.blocked: ui.prompt(null); return
	var bd := 1e9
	for x in inter: var d: float = x.p.distance_to(p); if d < x.r and d < bd: bd = d; near_i = x
	if near_i == null or bd > 1.6:
		for v in get_tree().get_nodes_in_group("vehicle"): var d: float = v.global_position.distance_to(p); if d < 3.4 + (3.0 if v.kind in ["bus", "truck"] else 0.0) and d < bd and v.visible: bd = d; near_i = {"id": "v", "p": v.global_position, "t": "%s — Bin" % Vehicle.V[v.kind].n, "cb": func(): enter_vehicle(v), "i": "⛟"}
	if near_i == null: var f = fac.near(p); if f: near_i = f
	if near_i == null: var k = peds.near(p); if k: near_i = {"id": "ped", "p": k.n.global_position, "t": "Konuş", "cb": func(): peds.talk(k), "i": "✉"}
	if near_i != null and String(near_i.id).begins_with("b:"): var nm: String = String(near_i.id).substr(2); near_i = near_i.duplicate(); near_i.t = ("Dinlen / Seyahat · " if nm in G.s.beacons else "İşareti bağla · ") + nm
	ui.prompt(near_i)
func _ambience(p: Vector3) -> void:
	var r := region_of(p); if r[0] != region: region = r[0]; ui.region(r[0], r[1])
	var city := clampf(1.3 - maxf(absf(p.x), absf(p.z)) / 420.0, 0, 1); var n := world.night; var o := world.ote_env; Sfx.amb("amb_city", 0.0 if o else city * .5); Sfx.amb("amb_wind", .8 if o else clampf((p.y - 10) / 60.0, .1, .55) + (.25 if p.x > 560 else 0.0)); Sfx.amb("amb_forest", 0.0 if o else (.55 if p.z < -360 and p.x < 560 or p.x < -840 else 0.0) * (1 - n)); Sfx.amb("amb_night", 0.0 if o else (1.0 - city * .6) * n * .5); Sfx.amb("amb_rain", 0.0 if o else world.rain * .8); Sfx.amb("amb_sea", 0.0 if o else clampf(1.0 - (absf(world.gh(p.x, p.z)) - 2) / 12.0, 0, .5))
	var fight := false
	for e in get_tree().get_nodes_in_group("enemy"): if e.alive() and e.st in ["chase", "attack", "hurt", "broken"] and e.global_position.distance_to(p) < 45.0: fight = true; break
	if hero.vehicle: fight = false
	combat_t = 4.0 if fight else combat_t - .12
	if story and story.music != "": Sfx.music(story.music)
	elif boss and is_instance_valid(boss) and boss.alive() and boss.global_position.distance_to(p) < 80 and combat_t > 0: Sfx.music("boss")
	elif combat_t > 0.0: Sfx.music("battle")
	elif o: Sfx.music("ote")
	elif p.x < -700: Sfx.music("saray")
	elif p.x > 560: Sfx.music("corak")
	elif p.z < -380: Sfx.music("orman")
	else: Sfx.music("sehir_gece" if n > .5 else "sehir")
func hero_state() -> Array: var v := hero.vis; return [focus_pos(), hero.vehicle.rotation.y if hero.vehicle else hero.rotation.y, G.model(hero.me.id), v._cur, v._spd, v.weapons.size() > 0 and v.weapons[0].visible, hero.vehicle.kind if hero.vehicle else "", hero.me.hp / hero.me.mhp, hero.st == "glide"]
