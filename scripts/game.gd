class_name Game extends Node3D
## Boot, places, encounters, interaction and session flow.
static var inst: Game
var world: World; var hero: Hero; var cam: CamRig; var ui: Node; var story: Node; var fac: Node; var npcs: Node; var ote: Node; var core: Core; var ready_ := false; var bot: Node; var bike: Bike
var enemies := {}; var _nid := 1; var camps := {}; var inter := []; var near_i: Variant = null; var _ti := 0.0; var _tc := 0.0; var _ts := 0.0; var region := ""; var combat_t := 0.0; var boss: Enemy; var lamps := []; var args := {}; var raid := {}; var combo := 0; var combo_t := 0.0; var fight_dmg := 0.0

func _ready() -> void:
	inst = self; process_mode = Node.PROCESS_MODE_ALWAYS; Fx.root = self
	if Upd.installing: set_process(false); set_physics_process(false); return
	for a in OS.get_cmdline_user_args(): args[a.get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "1"
	if args.has("server"): await _server(); return
	if args.has("fresh"): G.no_save = true; G.s = G.fresh()
	if args.has("q"): G.set_.q = int(args.q)
	if args.has("scale"): G.set_.scale = float(args.scale)
	add_child(Post.new())
	if ResourceLoader.exists("res://scripts/ui.gd") and not args.has("noui"): ui = load("res://scripts/ui.gd").new(); add_child(ui)
	if args.has("dev"): var n: Node = load("res://dev/%s.gd" % args.dev).new(); add_child(n); bot = n; Inp.bot = true
	if args.has("net"): add_child(load("res://dev/nettest.gd").new())
	apply_settings()
	if args.has("play") or ui == null: await start()
	else: ui.title()
func apply_settings() -> void:
	var v := get_viewport(); var q: int = G.set_.q; apply_scale(); var fwd := RenderingServer.get_current_rendering_method() == "forward_plus"
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q < 3 else Viewport.SCREEN_SPACE_AA_SMAA; v.mesh_lod_threshold = [3.0, 1.6, 1.0, .7][q]; Engine.max_fps = int(G.set_.fps); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if G.set_.vsync else DisplayServer.VSYNC_DISABLED); v.positional_shadow_atlas_size = 0
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 4096][q], q < 3); Fx.low = q == 0; var sq: int = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q]; RenderingServer.directional_soft_shadow_filter_set_quality(sq); if fwd: RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_MEDIUM][q], true, .5, 2, 50, 300)
	if world: world.apply_quality(q)
	Sfx.apply()

func _server() -> void:
	Net.dedicated = true; G.no_save = true; G.s.name = "Sunucu"; var port := int(args.get("port", OS.get_environment("PORT") if OS.get_environment("PORT") != "" else str(Net.PORT))); print("ANKA PROTOKOLU sunucusu basliyor, port ", port)
	world = World.new(); add_child(world); await world.build(0); _systems(); ready_ = true
	if not Net.host(port, args.has("ws")): get_tree().quit(1); return
	Net.chat.connect(func(w, t): print("[sohbet] ", w, ": ", t)); Net.status.connect(func(t): print("[durum] ", t)); print("Sunucu hazir")
func _systems() -> void:
	core = Core.new(); add_child(core); core.position = world.pt("factory"); if ResourceLoader.exists("res://scripts/ote.gd"): ote = load("res://scripts/ote.gd").new(); add_child(ote)
func start() -> void:
	if ui: ui.loading(true)
	await get_tree().process_frame; await get_tree().process_frame
	world = World.new(); world.arena = args.has("arena"); add_child(world); if ui: world.progress.connect(func(p, w): ui.load_p(p, w))
	await world.build(G.set_.q); _systems()
	cam = CamRig.new(); add_child(cam); cam.current = true; if args.has("party"): G.s.party.assign(args.party.split(",")); for h in G.s.party: if not G.own(h): G.s.own[h] = G.hero_new()
	hero = Hero.new(); hero.cam = cam; hero.bounds = world.inside; add_child(hero); cam.focus = hero
	var pos := world.pt("start"); var y := deg_to_rad(world.pts.start[3])
	if not world.arena:
		for f in ["factory", "npcs", "story"]: var n: Node = load("res://scripts/%s.gd" % f).new(); set({"factory": "fac"}.get(f, f), n); add_child(n)
		_places()
		if G.s.pos.size() == 3 and world.inside(Vector3(G.s.pos[0], G.s.pos[1], G.s.pos[2])): pos = Vector3(G.s.pos[0], G.s.pos[1] + .2, G.s.pos[2])
	hero.teleport(pos, y); ready_ = true; if ui: await ui.warm()
	else: for i in 5: await get_tree().process_frame
	if ui: ui.loading(false); ui.play_hud()
	Inp.capture(true); if story: story.begin()

# ---------------------------------------------------------------- places
func add_inter(id: String, p: Vector3, r: float, txt: String, cb: Callable, icon := "") -> void: inter.append({"id": id, "p": p, "r": r, "t": txt, "cb": cb, "i": icon})
func del_inter(id: String) -> void: inter = inter.filter(func(x): return x.id != id)
func _places() -> void:
	for l in world.pts.lamps: var p := Vector3(l.p[0], l.p[1], l.p[2]); var n := world.lamp(p, l.id in G.s.lamps); lamps.append({"id": l.id, "n": l.n, "p": p, "node": n, "y": l.get("y", 0.0)}); add_inter("b:" + l.id, p, 3.2, "", func(): use_lamp(l.id), "◈")
	for i in world.pts.chests.size(): if not float(i) in G.s.chests and not i in G.s.chests: var a: Array = world.pts.chests[i]; var p := Vector3(a[0], a[1], a[2]); var n := world.chest(p, deg_to_rad(a[3])); add_inter("c:%d" % i, p, 2.3, "Sandığı aç", func(): open_chest(i, n), "▣")
	for i in world.pts.feathers.size(): if not float(i) in G.s.feathers and not i in G.s.feathers: var a: Array = world.pts.feathers[i]; var p := Vector3(a[0], a[1], a[2]); feathers.append([i, p, world.feather(p)])
	for i in world.pts.ores.size(): var a: Array = world.pts.ores[i]; var p := Vector3(a[1], a[2], a[3]); add_inter("o:%d" % i, p, 3.4, "%s topla" % DB.ITEMS[DB.ORE[a[0]]].n, func(): mine(i), "◆")
	for i in world.pts.zips.size(): var z: Array = world.pts.zips[i]; for k in 2: var a := Vector3(z[k * 3], z[k * 3 + 1], z[k * 3 + 2]); var b := Vector3(z[3 - k * 3], z[4 - k * 3], z[5 - k * 3]); add_inter("z:%d:%d" % [i, k], a - Vector3.UP * 2.0, 2.6, "Kor hattına tutun", func(): hero.start_zip(a, b), "⟿")
var feathers := []
func use_lamp(id: String) -> void:
	for l in lamps:
		if l.id != id: continue
		if not id in G.s.lamps: G.s.lamps.append(id); G.touch_("lamps"); Sfx.play("bell"); Sfx.play("beacon", -4.0); callout("Fener yandı · " + l.n, "isima"); G.gain_xp(60); G.add("anka_isigi", 40); world.light_lamp(l.node, true); stat("lamp", 1)
		else: hero.revive_all(); hero.stam = 100; Sfx.play("heal"); note("Ekip dinlendi"); if ui: ui.open("map")
		Fx.element_burst(l.p, "isima", 4.0); G.save(); return
func travel(id: String) -> void:
	for l in lamps: if l.id == id: ui.fade(_arrive.bind(l)); return
func _arrive(l: Dictionary) -> void:
	leave_ote(); if hero.bike: hero.bike.dismount(false)
	hero.teleport(l.p + Basis(Vector3.UP, deg_to_rad(l.y)) * Vector3(0, .2, 2.4), deg_to_rad(l.y))
func open_chest(i: int, n: Node3D) -> void:
	if i in G.s.chests: return
	G.s.chests.append(i); del_inter("c:%d" % i); Sfx.play("chest"); Fx.element_burst(n.position, "isima", 3.0); G.add("kredi", randi_range(300, 900)); G.add("anka_isigi", 20); G.add(["xp_kitap", "devre", "yanki_tozu", "demir_kulce"].pick_random(), randi_range(2, 4)); if randf() < .45: G.new_gear(int(G.s.lv))
	G.gain_xp(40); var tw := create_tween(); if n.has_meta("lid"): tw.tween_property(n.get_meta("lid"), "rotation:x", -1.9, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4); tw.tween_property(n, "scale", Vector3.ONE * .01, .4); tw.tween_callback(n.queue_free); stat("chest", 1)
var _mined := {}
func mine(i: int) -> void:
	var a: Array = world.pts.ores[i]; if Time.get_ticks_msec() < int(_mined.get(i, 0)): note("Damar dinleniyor"); return
	_mined[i] = Time.get_ticks_msec() + 9000; var p := Vector3(a[1], a[2], a[3]); hero.face_to(p); hero.st = "skill"; hero.t = 0.0; hero.dur = 1.0; hero.cancel_t = .9; hero.ev.clear(); hero.vis.play("mining", .1, 1.8, -1.0, true)
	hero.after(.55, func(): Sfx.at("mine", p); G.add(DB.ORE[a[0]], 6); Fx.ps("sparks", Fx.PAL.kor, p + Vector3.UP * .8, 1.2); Fx.ps("shards", Fx.PAL.kor, p + Vector3.UP * .8, 1.0); cam.shake(.15); stat("mine", 6))
var bike_cd := 0
func call_bike() -> void:
	if Time.get_ticks_msec() < bike_cd: return
	if not G.s.bike and not args.has("arena"): note("Kor motorun henüz yok"); return
	if hero.st not in ["move", "air", "glide"] or world.indoor(hero.global_position): return
	bike = Bike.new(); add_child(bike); bike.mount(hero); cam.ride = true; stat("ride", 1)
func focus_pos() -> Vector3: return hero.global_position

# ---------------------------------------------------------------- enemies
func enemy_by_id(i: int) -> Enemy: var e = enemies.get(i); return e if e != null and is_instance_valid(e) and not e.is_queued_for_deletion() else null
func make_enemy(ty: String, lv: int, id: int, p: Vector3, y := 0.0) -> Enemy:
	var e := Enemy.new(); e.setup(ty, lv, id, p, y); add_child(e); enemies[id] = e; e.reset_physics_interpolation(); if hero and hero.global_position.distance_to(p) < 50.0: Fx.element_burst(p, e.el, 3.0)
	return e
func spawn(ty: String, lv: int, p: Vector3, tag: String, y := 0.0) -> Enemy: _nid += 1; var e := make_enemy(ty, lv, _nid, p, y); e.camp = tag; e.tagn = tag.hash() % 60000; e.raid = raid.size() > 0 and raid.tag == tag; return e
func spawn_wave(types: Array, p: Vector3, lv: int, tag: String) -> void:
	for i in types.size():
		var a := TAU * i / types.size() + .4; var q := p + Vector3(cos(a), 0, sin(a)) * (0.0 if types.size() == 1 else 2.6 + types.size() * .45); q.y = world.floor_at(q, p.y) + .1; if i == 0: spawn(types[i], lv, q, tag, randf() * TAU)
		else: pend.append([types[i], lv, q, tag]) # one per frame, so a wave never stalls the game
var pend := []
func _pend_tick() -> void: if pend.size(): var a: Array = pend.pop_front(); spawn(a[0], a[1], a[2], a[3], randf() * TAU)
func clear_puppet_enemies() -> void: for k in enemies.keys(): var e := enemy_by_id(k); if e and e.puppet: e.queue_free(); enemies.erase(k)
func clear_tag(tag: String) -> void: # "*" sends every enemy near the players home
	if not Net.is_host(): return
	pend = pend.filter(func(a): return a[3] != tag and tag != "*")
	for k in enemies.keys():
		var e := enemy_by_id(k); if e and (e.camp == tag or tag == "*"): enemies.erase(k); e.queue_free()
	if tag == "*": for c in camps: camps[c].on = false
func clear_view(p: Vector3, r: float) -> void:
	if Net.count() == 1: pend = pend.filter(func(a): return (a[2] as Vector3).distance_to(p) >= r)
	for k in enemies.keys(): var e := enemy_by_id(k); if e and e.global_position.distance_to(p) < r and Net.count() == 1: enemies.erase(k); e.queue_free()
func free_at(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = CapsuleShape3D.new(); q.shape.radius = .4; q.shape.height = 1.6; q.transform.origin = p + Vector3.UP * 1.1; q.collision_mask = 1; return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func count_tag(tag: String) -> int:
	var n := 0; var h := tag.hash() % 60000; for e in Enemy.all: if e.tagn == h and e.alive(): n += 1
	for a in pend: if a[3] == tag: n += 1
	return n
func _targets_near(p: Vector3, r: float) -> bool:
	for h in get_tree().get_nodes_in_group("target"): if not h is Core and h.global_position.distance_to(p) < r: return true
	return false
func _encounters() -> void:
	if not Net.is_host() or world.arena: return
	var now := Time.get_ticks_msec() / 1000.0
	for c in world.pts.camps:
		var k: String = c.id; var p := Vector3(c.p[0], c.p[1], c.p[2]); if not camps.has(k): camps[k] = {"on": false, "cd": 0.0}
		var s: Dictionary = camps[k]; var near := _targets_near(p, 80.0)
		if not s.on and near and now > s.cd and not world.ote_env and (story == null or story.camp_open(k)): s.on = true; spawn_wave(c.t, p, maxi(int(c.lv), int(G.s.lv) - 1), k)
		elif s.on and count_tag(k) == 0: s.on = false; s.cd = now + 420.0
		elif s.on and not _targets_near(p, 140.0): s.on = false; clear_tag(k)
func attack_token(e: Enemy) -> bool:
	# a crowd takes turns, so every blow can be read
	var n := 0; for o in Enemy.all: if o != e and o.alive() and o.st == "attack" and o.tgt == e.tgt: n += 1
	return n < 2 + Net.count() - 1
func nearest_target(p: Vector3) -> Node3D:
	var b: Node3D = null; var d := 1e9; for h in get_tree().get_nodes_in_group("target"): if not h.has_method("targetable") or h.targetable(): var q: float = h.global_position.distance_to(p); if q < d: d = q; b = h
	return b
func local_targets() -> Array:
	var o := []
	if hero and hero.targetable(): o.append(hero)
	for m in get_tree().get_nodes_in_group("mirror"): o.append(m)
	if core and core.on and Net.is_host(): o.append(core)
	return o
func engaged(e: Enemy) -> void: if e.boss: boss = e; Sfx.music("boss"); if ui: ui.boss_intro(e)
func on_kill(e: Enemy) -> void:
	enemies.erase(e.nid)
	if hero == null: return
	if hero.global_position.distance_to(e.global_position) < 75.0 or e.hurt_by_me:
		G.s.kills += 1; var k := 1.0 + e.lv * .12; G.gain_xp(int((420 if e.boss else 26) * k)); G.add("kredi", int((2600 if e.boss else 90) * k), e.boss); G.add(e.d.drop, 6 if e.boss else 1)
		if e.boss:
			G.add("anka_isigi", 320 if not G.s.flags.get("kill_" + e.type, false) else 60); G.s.flags["kill_" + e.type] = true; for i in 2: G.new_gear(int(G.s.lv))
		elif randf() < .06: G.new_gear(int(G.s.lv))
		if story: story.on_kill(e)
	if e == boss: boss = null
	if ui: ui.on_kill(e)

# ---------------------------------------------------------------- raid on the foundry
func start_raid(waves: int, lv: int, tag := "raid") -> void: raid = {"w": 0, "n": waves, "lv": lv, "tag": tag, "t": 4.0}; core.on = true; core.hp = 3000.0 + lv * 260.0; core.mhp = core.hp; callout("YANKI BASKINI — Ocağı koru!", "bosluk"); Sfx.music("battle")
func _raid(dt: float) -> void:
	if raid.is_empty() or not Net.is_host(): return
	if count_tag(raid.tag) > 0: return
	raid.t -= dt; if raid.t > 0.0: return
	if raid.w >= raid.n: raid_end(true); return
	raid.w += 1; raid.t = 4.0; var sets := [["yanki_er", "yanki_er", "yanki_er"], ["yanki_er", "orumcek", "yanki_dokuyan", "yanki_er"], ["orumcek", "orumcek", "yanki_er", "yanki_dokuyan"], ["yanki_dev", "yanki_er", "yanki_er", "yanki_dokuyan", "yanki_er"]]; note("Dalga %d / %d" % [raid.w, raid.n]); var c := world.pt("raid%d" % (raid.w % 2)); spawn_wave(sets[mini(raid.w - 1, 3)], c, raid.lv, raid.tag); for k in enemies: var e := enemy_by_id(k); if e and e.camp == raid.tag: e.raid = true
func raid_end(win: bool) -> void:
	if raid.is_empty(): return
	var tag: String = raid.tag; raid = {}; core.on = false; clear_tag(tag); Sfx.play("quest" if win else "down"); callout("Ocak korundu" if win else "Ocak söndü — tekrar dene", "isima" if win else "kor"); if win: G.add("celik_parca", 10); G.add("anka_isigi", 80); G.gain_xp(300); stat("raid", 1)

# ---------------------------------------------------------------- feel
func shake_at(p: Vector3, k: float) -> void: if cam: cam.shake(clampf(k - p.distance_to(cam.global_position) * .02, 0, .6))
func note(t: String) -> void: if ui: ui.note(t)
func callout(t: String, el := "isima") -> void: if ui: ui.callout(t, el)
func ult_show(id: String, n: String) -> void: if ui: ui.ult_show(id, n)
func damaged(a: float) -> void: if ui: ui.damaged(a)
func combo_hit(e: Enemy, a: float) -> void:
	combo += 1; combo_t = 3.0; fight_dmg += a; if bot and "hitsn" in bot: bot.hitsn += 1
	if ui: ui.combo(combo)
	if e.boss: boss = e
func stat(k: String, n: int) -> void: G.s.daily[k] = int(G.s.daily.get(k, 0)) + n; if story: story.on_stat(k, n)
func boss_phase(e: Enemy, n: int) -> void: if story and story.has_method("boss_phase"): story.boss_phase(e, n)
func fallen() -> void: if ui: ui.fade_text("HENÜZ DEĞİL", 2.8)
func respawn() -> void:
	hero.revive_all(); hero.st = "move"
	if ote and ote.on: ote.fail(); return
	if story and story.respawn(): return
	var b: Dictionary = {}; var bd := 1e9
	for x in lamps: if x.id in G.s.lamps: var d: float = x.p.distance_to(hero.global_position); if d < bd: bd = d; b = x
	hero.teleport(b.p + Basis(Vector3.UP, deg_to_rad(b.y)) * Vector3(0, .2, 2.4) if b.size() else world.pt("start"), deg_to_rad(b.get("y", 0.0))); if raid.size(): raid_end(false)
func leave_ote() -> void: if ote and ote.on: ote.leave()
func surface(p: Vector3) -> String: return world.surface(p)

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
	Enemy.slow_tick(dt / maxf(Engine.time_scale, .01))
	if not ready_: return
	_pend_tick(); _pace(dt); _tc -= dt
	if _tc < 0.0: _tc = 1.0; _encounters()
	_raid(dt)
	if hero == null: return
	var p := focus_pos(); combo_t -= dt; if combo_t < 0.0 and combo > 0: combo = 0; if ui: ui.combo(0)
	if hero.st == "ride":
		if ui: ui.prompt(null)
	else:
		if cam.ride: cam.ride = false; bike = null
		if Inp.just("bike"): call_bike()
	for f in feathers: if f[2].visible: f[2].rotation.y += dt * 1.6; if f[1].distance_to(p + Vector3.UP) < 2.7: f[2].visible = false; G.s.feathers.append(f[0]); G.add("anka_isigi", 15, false); Sfx.play("feather"); Fx.ps("embers", Fx.PAL.kor, f[1], 1.0); note("Anka tüyü  %d / %d" % [G.s.feathers.size(), world.pts.feathers.size()]); stat("feather", 1); if G.s.feathers.size() % 10 == 0: G.add("anka_tuyu", 1); G.add("anka_isigi", 160)
	_ti -= dt
	if _ti < 0.0: _ti = .12; _find_inter(p); _ambience(p)
	if near_i != null and Inp.just("interact") and hero.st == "move": Sfx.play("ui_click"); near_i.cb.call()
	_ts += dt; if _ts > 5.0 and not world.arena: _ts = 0.0; if hero.is_on_floor() and hero.st == "move" and not world.ote_env and (story == null or story.can_save()): G.s.pos = [p.x, p.y, p.z]; G.dirty = true
func _find_inter(p: Vector3) -> void:
	near_i = null
	if hero.st != "move" or Inp.blocked: if ui: ui.prompt(null)
	if hero.st != "move" or Inp.blocked: return
	var bd := 1e9
	for x in inter: var d: float = x.p.distance_to(p); if d < x.r and d < bd: bd = d; near_i = x
	if near_i == null and npcs: near_i = npcs.near(p)
	if near_i == null and fac: near_i = fac.near(p)
	if near_i != null and String(near_i.id).begins_with("b:"): var nm: String = String(near_i.id).substr(2); near_i = near_i.duplicate(); near_i.t = ("Dinlen / Yolculuk" if nm in G.s.lamps else "Feneri yak")
	if ui: ui.prompt(near_i)
func _ambience(p: Vector3) -> void:
	var r: Dictionary = world.region_of(p); if r.n != region: region = r.n; if ui: ui.region(r.n, r.s)
	for a in ["amb_city", "amb_wind", "amb_forest", "amb_night", "amb_sea"]: Sfx.amb(a, float(r.amb.get(a, 0.0)))
	var fight := false; for e in Enemy.all: if e.alive() and e.st in ["chase", "attack", "hurt", "broken"] and e.global_position.distance_to(p) < 45.0: fight = true; break
	combat_t = 4.0 if fight else combat_t - .12
	if story and story.music != "": Sfx.music(story.music)
	elif boss and is_instance_valid(boss) and boss.alive() and boss.global_position.distance_to(p) < 80 and combat_t > 0: Sfx.music("boss")
	elif combat_t > 0.0 and hero.st != "ride": Sfx.music("battle")
	else: Sfx.music(r.mus)
func hero_state() -> Array: var v := hero.vis; return [focus_pos(), hero.rotation.y, hero.me.id, v.cur, v._spd, hero.show_t > 0.0, hero.st == "ride", hero.me.hp / hero.me.mhp, hero.st == "glide"]
