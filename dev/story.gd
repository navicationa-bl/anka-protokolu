extends Node
## Plays the whole story on foot. Every place it cannot walk to is a map bug, every script error shows in the log.
## -- play fresh dev=story [from=b5] [until=b8] [god] [side] [lv=9] [bikeuse] ; run with --headless --fixed-fps 60
var g: Game; var nav: AStarGrid2D; var fh := PackedFloat32Array(); const C := 2.5; const N := 512
var path := PackedVector2Array(); var pi := 0; var goal := Vector3.INF; var stuck := 0.0; var lastp := Vector3.ZERO; var tele := 0; var total := 0.0; var key := ""; var kt := 0.0; var deaths := 0; var was_dead := false; var T := {}; var holdt := 0.0; var rng := RandomNumberGenerator.new(); var fightt := 0.0; var busy := false; var ft := {}; var walked := 0.0; var min_y := 1e9; var ready2 := false; var heals := 0; var nostuck := 0.0; var hop := 0.0
func say(s: String) -> void: print("BOT %7.1f  %s" % [total, s])
func line(_w: String, _t: String) -> void: pass
func _ready() -> void: g = Game.inst; rng.seed = 5; process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 200
func _grid() -> void:
	var t0 := Time.get_ticks_msec(); var w := g.world; var sp := w.get_world_3d().direct_space_state; fh.resize(N * N); nav = AStarGrid2D.new(); nav.region = Rect2i(0, 0, N, N); nav.cell_size = Vector2(C, C); nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE; nav.update()
	var sh := SphereShape3D.new(); sh.radius = .62; var q := PhysicsShapeQueryParameters3D.new(); q.shape = sh; q.collision_mask = 1
	for ji in N * N:
		var i := ji % N; var j := ji / N; var x := (i + .5) * C - 640.0; var z := (j + .5) * C - 640.0; var y := w.floor_at(Vector3(x, 0, z), w.height(x, z)); fh[j * N + i] = y
		if y < .8: nav.set_point_solid(Vector2i(i, j)); continue
		q.transform = Transform3D(Basis(), Vector3(x, y + 1.15, z)); if sp.intersect_shape(q, 1).size(): nav.set_point_solid(Vector2i(i, j))
	for ji in N * N:
		var i := ji % N; var j := ji / N; if i == 0 or j == 0 or i == N - 1 or j == N - 1: continue
		var y := fh[ji]; var d := maxf(maxf(absf(y - fh[ji - 1]), absf(y - fh[ji + 1])), maxf(absf(y - fh[ji - N]), absf(y - fh[ji + N])))
		if d > 2.1: nav.set_point_solid(Vector2i(i, j))
		else: nav.set_point_weight_scale(Vector2i(i, j), 1.0 + d * 1.5)
	say("grid ready in %d ms" % (Time.get_ticks_msec() - t0))
func cell(p: Vector3) -> Vector2i: return Vector2i(clampi(int((p.x + 640.0) / C), 0, N - 1), clampi(int((p.z + 640.0) / C), 0, N - 1))
func open_near(c: Vector2i) -> Vector2i:
	for r in 6: for dx in range(-r, r + 1): for dz in range(-r, r + 1): var q := c + Vector2i(dx, dz); if maxi(absi(dx), absi(dz)) == r and nav.is_in_boundsv(q) and not nav.is_point_solid(q): return q
	return c
func plan(to: Vector3) -> void:
	goal = to; pi = 0; path = nav.get_point_path(open_near(cell(g.hero.global_position)), open_near(cell(to)))
	if path.is_empty(): say("NO PATH %s -> %s  (%s)" % [g.hero.global_position.round(), to.round(), key]); tele += 1; _tp(to)
func _tp(to: Vector3) -> void: g.hero.teleport(Vector3(to.x, g.world.floor_at(to, to.y) + .3, to.z)); path = PackedVector2Array(); lastp = g.hero.global_position; stuck = 0.0
func walk(to: Vector3, dt: float, near := 2.0) -> bool:
	var h := g.hero; var p := h.global_position; if Vector2(p.x - to.x, p.z - to.z).length() < near: return true
	if g.world.ote_env: _steer(to, p); return false
	if h.st == "ride" and Vector2(p.x - to.x, p.z - to.z).length() < 16.0: roff = 6.0; Inp.hold("dodge", false); Inp.bot_move = Vector2(0, .8); if k("off", .3): Inp.tap("bike")
	if h.st == "ride" and Vector2(p.x - to.x, p.z - to.z).length() < 16.0: return false
	if goal.distance_to(to) > 3.0 or path.is_empty() and Vector2(p.x - to.x, p.z - to.z).length() > 6.0: plan(to); return false
	while pi < path.size() and Vector2(path[pi].x - 640.0 + C * .5 - p.x, path[pi].y - 640.0 + C * .5 - p.z).length() < 1.9: pi += 1
	if g.args.has("ride") and _ride(to, dt): return false
	_steer(Vector3(path[pi].x - 640.0 + C * .5, p.y, path[pi].y - 640.0 + C * .5) if pi < path.size() else to, p)
	stuck += dt; walked += Vector2(p.x - lastp.x, p.z - lastp.z).length() if p.distance_to(lastp) < 3.0 else 0.0
	if stuck > 1.6:
		if p.distance_to(_sp) < 1.0:
			nostuck += 1.0; if nostuck == 1: Inp.tap("jump")
			elif nostuck == 3: plan(to)
			elif nostuck >= 6:
				say("STUCK at %s heading %s st=%s (%s)" % [p.snapped(Vector3.ONE * .1), to.round(), h.st, key]); tele += 1; nostuck = 0.0
				if pi + 2 < path.size(): var a := path[pi + 2]; var i := pi + 2; h.teleport(Vector3(a.x - 640.0 + C * .5, 0, a.y - 640.0 + C * .5) + Vector3.UP * (g.world.floor_at(Vector3(a.x - 640.0 + C * .5, 0, a.y - 640.0 + C * .5), g.world.height(a.x - 640.0 + C * .5, a.y - 640.0 + C * .5)) + .3)); pi = i
				else: _tp(to)
		else: nostuck = 0.0
		stuck = 0.0; _sp = p
	lastp = p; return false
## Rides the hover bike along the same path the way a player would: gas, brake before bends, boost on straights.
var rs := {"t": 0.0, "m": 0.0, "bumps": 0, "slow": 0.0, "falls": 0, "max": 0.0}; var rb := 0.0; var roff := 0.0
func _ride(to: Vector3, dt: float) -> bool:
	var h := g.hero; var left := Vector2(h.global_position.x - to.x, h.global_position.z - to.z).length(); roff -= dt
	if h.st != "ride":
		if left > 45.0 and roff < 0.0 and h.st == "move" and h.is_on_floor(): G.s.bike = true; Inp.tap("bike"); roff = 1.2; say("  mount try %s blocked=%s" % [h.global_position.round(), Inp.blocked])
		return false
	var b: Bike = h.bike; var p := b.global_position; 	while pi < path.size() and Vector2(path[pi].x - 640.0 + C * .5 - p.x, path[pi].y - 640.0 + C * .5 - p.z).length() < 6.0: pi += 1
	var sp := b.hv.length(); var q := mini(pi + int(2 + sp * .22), path.size() - 1); if q < 0: return true
	var d := Vector3(path[q].x - 640.0 + C * .5 - p.x, 0, path[q].y - 640.0 + C * .5 - p.z); var er := wrapf(atan2(d.x, d.z) - b.heading, -PI, PI)
	Inp.bot_move = Vector2(clampf(-er * 2.4, -1, 1), -1.0 if absf(er) < .5 or sp < 9.0 else 1.0 if absf(er) > .9 and sp > 7.0 else -.35)
	if absf(er) < .12 and sp > 20.0: Inp.hold("dodge", true)
	else: Inp.hold("dodge", false)
	rs.t += dt; rs.m += sp * dt; rs.max = maxf(rs.max, sp); if sp < 4.0: rs.slow += dt
	if b._bump > .38 and rb <= 0.0: rs.bumps += 1; rb = .5; say("  bump at %s sp %.0f" % [p.round(), sp])
	rb -= dt; if rs.slow > 0.0 and sp < 1.5:
		stuck += dt; if stuck > 2.0: say("  RIDE STUCK at %s" % p.snapped(Vector3.ONE * .1)); stuck = 0.0; Inp.tap("bike"); roff = 5.0
	else: stuck = 0.0
	_sp = p; return true
var _sp := Vector3.ZERO
func _steer(to: Vector3, p: Vector3) -> void:
	var d := (to - p) * Vector3(1, 0, 1); if d.length() < .05: return
	d = d.normalized(); g.cam.yaw = lerp_angle(g.cam.yaw, atan2(-d.x, -d.z), .12); var f := g.cam.flat_fwd(); var r := f.cross(Vector3.UP); Inp.bot_move = Vector2(d.dot(r), -d.dot(f))
func k(a: String, p: float) -> bool:
	T[a] = float(T.get(a, 0.0)) - get_physics_process_delta_time(); if T[a] <= 0.0: T[a] = p * rng.randf_range(.8, 1.2); return true
	return false
func _start() -> void:
	ready2 = true; _grid(); g.hero.god = g.args.has("god")
	if g.args.has("from"):
		for q in Quests.Q:
			if q == g.args.from: break
			G.s.done.append(q)
		for id in {"b3": ["yaren"], "b5": ["yaren", "nihan"], "b8": ["yaren", "nihan", "boran"], "b10": ["yaren", "nihan", "boran", "tomris"], "b12": ["yaren", "nihan", "boran", "tomris", "leyl"], "b14": ["yaren", "nihan", "boran", "tomris", "leyl", "sera"]}.get(_floor_key(g.args.from), []): G.unlock(id)
		var l: int = int(g.args.get("lv", str(Quests.Q[g.args.from].lv))); for id in G.s.own: G.s.own[id].lv = l; G.s.own[id].wlv = maxi(1, l / 3)
		G.s.quest = g.args.from; G.s.step = 0; G.touch_("heroes"); g.hero.build_team(); g.story._enter("q")
func _floor_key(q: String) -> String:
	var o := ""
	for x in ["b3", "b5", "b8", "b10", "b12", "b14"]: if int(x.substr(1)) <= int(q.substr(1)): o = x
	return o
func _physics_process(dt: float) -> void:
	if not g.ready_ or g.hero == null: return
	if not ready2: _start(); return
	total += dt; Inp.bot_move = Vector2.ZERO; var h := g.hero
	if h.st == "dead":
		if not was_dead: was_dead = true; deaths += 1; say("DEATH %d in %s  foes=%s" % [deaths, key, _foes()])
		return
	was_dead = false
	if h.global_position.y < -20.0: say("FELL OUT at %s (%s)" % [h.global_position, key]); _tp(lastp)
	if g.args.get("until", "-") == G.s.quest: _end("reached"); return
	if G.s.quest == "" and G.s.get("side", "") == "":
		if g.args.has("side"):
			for id in Quests.SIDE:
				if g.story.side_open(id): g.story.start_side(id); return
		_end("ALL DONE"); return
	if g.story.in_talk or g.ui.menus.visible and false: return
	var sk: String = g.story.pinned(); var s: Array = g.story.step(sk); var kk := "%s:%d" % [G.s.side if sk == "s" else G.s.quest, g.story.idx(sk)]
	if kk != key:
		if key != "": ft[key] = kt
		key = kk; kt = 0.0; path = PackedVector2Array(); if s.size(): say("%-9s %s   lv %d hp %d%%" % [kk, str(s.slice(0, 2)).left(60), G.s.own[G.s.party[0]].lv, 100.0 * h.me.hp / h.me.mhp]); _manage(); if s.size() and s[0] in ["boss", "raid"]: _cmp()
	kt += dt; if kt > 260.0 and not busy: say("TIMEOUT %s st=%s p=%s foes=%s" % [key, h.st, h.global_position.round(), _foes()]); _end("FAILED"); return
	if g.args.has("raidlog") and s.size() and s[0] == "raid" and Engine.get_physics_frames() % 240 == 0:
		say("  RAID w=%s t=%.1f core=%.0f on=%s hero=%s p=%s en=%.0f" % [g.raid.get("w"), g.raid.get("t", 0.0), g.core.hp, g.core.on, g.hero.st, g.hero.global_position.snapped(Vector3.ONE * .1), g.hero.me.en])
		for q in Enemy.all: if is_instance_valid(q) and q.raid: say("  %s st=%s p=%s v=%.1f near=%.0f hp=%.0f%% tgt=%s bad=%d floor=%s hs=%.2f fr=%.1f tk=%s skip=%d" % [q.type, q.st, q.global_position.snapped(Vector3.ONE * .1), q.velocity.length(), q._near, 100.0 * q.hp / q.mhp, q.tgt.get_class() if q.tgt else null, q._bad, q.is_on_floor(), q.hs, q.fx_t.freeze, q.cd, q._skip])
	if s.is_empty() or busy: return
	var e := _foe(); var tag := "q:" + String(s[1]) if s[0] in ["kill", "boss"] else ""
	if e: _fight(e, dt); return
	if holdt > 0.0: holdt = 0.0; Inp.hold("attack", false)
	var p = g.story.pos_of(s)
	match s[0]:
		"go": if p: walk(p, dt, 1.0)
		"kill", "boss":
			if p: walk(p, dt, 3.0)
		"lamp": if walk(p, dt, 2.7) and k("lamp", .7): _press("b:" + s[1])
		"raid":
			var rb: Enemy = null; var rd := 75.0
			for q in Enemy.all: if is_instance_valid(q) and q.raid and q.alive() and q.global_position.distance_to(g.core.global_position) < rd: rd = q.global_position.distance_to(g.core.global_position); rb = q
			if g.core.on and rb: walk(rb.global_position, dt, 6.0)
			elif g.hero.global_position.distance_to(g.core.global_position) > 11.0 or not g.core.on: walk(p + Vector3(6, 0, 6), dt, 4.0)
		"have": busy = true; _give(s[1], s[2])
		"stat": busy = true; _stat(String(s[1]), int(s[2]))
func _press(id: String) -> void: # through the real prompt, not the callback
	if g.near_i != null and g.near_i.id == id: Inp.tap("interact")
	elif kt > 25.0:
		say("PROMPT MISSING %s near=%s" % [id, g.near_i.id if g.near_i else "-"])
		for x in g.inter:
			if x.id == id: x.cb.call(); return
func _give(id: String, n: int) -> void: # the refinery chain: machines are placed through the factory's own rules
	await _build("refinery"); await get_tree().create_timer(.5).timeout; G.add(id, n); busy = false
func _stat(kd: String, _n: int) -> void:
	if kd.begins_with("build_"): await _build(kd.substr(6))
	elif kd.begins_with("make_"):
		await get_tree().create_timer(14.0).timeout
		if int(G.s.flags.get("st_q", 0)) == 0:
			say("smelter made nothing in 14 s: hand-feeding")
			for i in 4: g.fac.to_depot(kd.substr(5))
	await get_tree().create_timer(.4).timeout; busy = false
func _build(kind: String) -> void:
	for id in DB.MACH[kind].cost: G.add(id, int(DB.MACH[kind].cost[id]) * 3, false)
	var c0: Vector2i = g.fac.w2c(g.core.position)
	if kind == "miner":
		for o in g.world.pts.ores:
			for q in 25:
				var oc: Vector2i = g.fac.w2c(Vector3(o[1], o[2], o[3])) + Vector2i(q % 5 - 3, q / 5 - 3)
				if g.fac.can(kind, oc, 0) == "" and g.fac.place(kind, oc, 0): say("miner on %s" % o[0]); return
	for q in range(4 * 32, 28 * 32):
		var c: Vector2i = c0 + Vector2i(int(cos((q % 32) * TAU / 32) * (q / 32)), int(sin((q % 32) * TAU / 32) * (q / 32)))
		if g.fac.can(kind, c, 0) == "" and g.fac.place(kind, c, 0): say("%s built" % kind); return
	say("CANNOT PLACE %s: %s" % [kind, g.fac.can(kind, c0 + Vector2i(9, 2), 0)])
func _manage() -> void: # what a player would do in the menu: newest heroes join, levels and weapons are bought
	var own: Array = G.s.own.keys(); var pr := ["lal"]
	for id in ["sera", "tomris", "nihan", "boran", "yaren", "leyl", "mirsa"]: if id in own and pr.size() < 4: pr.append(id)
	if g.args.has("mix"): own.shuffle(); pr = own.slice(0, 4)
	if pr.size() != G.s.party.size() and g.hero.in_combat <= 0.0: G.s.party.assign(pr); G.touch_("heroes"); g.hero.build_team()
	for id in G.s.party:
		while G.has("xp_kitap") and G.s.own[id].lv < G.s.own["lal"].lv + 1 and G.pay({"xp_kitap": 1}): G.hero_xp(id, G.BOOK)
		if not g.args.has("noup"):
			while int(G.s.own[id].wlv) < 20 and G.pay(G.up_cost(id, "w")): G.s.own[id].wlv = int(G.s.own[id].wlv) + 1
			while int(G.s.own[id].sk) < 10 and G.pay(G.up_cost(id, "sk")): G.s.own[id].sk = int(G.s.own[id].sk) + 1
func _cmp() -> void:
	for m in g.hero.team: var q := G.stats(m.id); say("  %s hp %.0f/%.0f (%.0f) atk %.0f (%.0f) def %.0f (%.0f) scd %.1f" % [m.id, m.hp, m.mhp, q.hp, m.st.atk, q.atk, m.st.def, q.def, m.scd])
func _foe() -> Enemy:
	var b: Enemy = null; var bd := 26.0; var hp := g.hero.global_position
	for e in Enemy.all:
		if not is_instance_valid(e) or not e.alive() or e.st == "idle" and e.global_position.distance_to(hp) > 12.0: continue
		var d := e.global_position.distance_to(hp); if d < bd: bd = d; b = e
	return b
func _foes() -> String:
	var o := []
	for e in Enemy.all: if is_instance_valid(e) and e.alive() and e.global_position.distance_to(g.hero.global_position) < 60.0: o.append("%s(%s %d%% %.0fm)" % [e.type, e.st, 100.0 * e.hp / e.mhp, e.global_position.distance_to(g.hero.global_position)])
	return ",".join(PackedStringArray(o))
var _lh := 0.0; var _le: Enemy
func _fight(e: Enemy, dt: float) -> void:
	if e.boss:
		if _le == null and g.args.has("bosslog"): e.tree_exiting.connect(func(): say("  boss leaves the tree st=%s hp=%.0f" % [e.st, e.hp]))
		if _le == e and _lh - e.hp > e.mhp * .04: say("  BIG %.0f%% (%.0f of %.0f) by %s st=%s clip=%s t=%.2f broken=%s" % [100.0 * (_lh - e.hp) / e.mhp, _lh - e.hp, e.mhp, g.hero.me.id, g.hero.st, g.hero.vis.cur, g.hero.t, e.broken()])
		_le = e; _lh = e.hp
	var h := g.hero; fightt += dt; var to := (e.global_position - h.global_position) * Vector3(1, 0, 1); g.cam.yaw = lerp_angle(g.cam.yaw, atan2(-to.x, -to.z) + .3, .05); var reach := 2.2 if DB.HEROES[h.me.id].w not in ["pistol", "astrolabe"] else 9.0
	if e.boss and Engine.get_physics_frames() % 60 == 0 and g.args.has("bosslog"): say("  %s %.0f%% st=%s y=%.1f d=%.1f hero=%s/%s mercy=%.2f" % [e.type, 100.0 * e.hp / e.mhp, e.st, e.global_position.y, to.length(), h.me.id, h.st, g.story.mercy()])
	if to.length() - e.rad > reach:
		if to.length() > 12.0 and not g.world.ote_env: walk(e.global_position, dt, 4.0)
		else: _steer(e.global_position, h.global_position)
	if g.args.has("trace") and Engine.get_physics_frames() % 20 == 0: say("  st=%s t=%.2f c=%.2f buf=%s hold=%s hs=%.2f clip=%s d=%.1f dy=%.1f e=%s %.0f/%.0f tgt=%s y=%.0f mv=%s" % [h.st, h.t, h.cancel_t, h.buf, h.holding, h.hs, h.vis.cur, to.length(), e.global_position.y - h.global_position.y, e.st, e.hp, e.mhp, h.target != null, h.me.hp, Inp.bot_move.snapped(Vector2.ONE * .1)])
	roff = 5.0; if h.st == "ride" and k("off", .3): Inp.hold("dodge", false); Inp.tap("bike")
	var threat := false
	for o in Enemy.all: if is_instance_valid(o) and o.alive() and o.st == "attack" and o.global_position.distance_to(h.global_position) < 6.0 + o.rad: threat = true
	if threat and k("dg", 1.3) and rng.randf() < .6: Inp.tap("dodge")
	if h.me.hp < h.me.mhp * .4 and h.heal_cd <= 0.0 and k("hl", 1.0): Inp.tap("heal"); heals += 1
	if h.me.en >= 100.0:
		if k("u", .3): Inp.tap("ult")
	elif h.kit.skill_ready() and k("s", .6): Inp.tap("skill")
	elif holdt > 0.0 or k("h", 4.0):
		if holdt <= 0.0: holdt = 1.0; Inp.hold("attack", true)
		holdt -= dt; if holdt <= 0.0: Inp.hold("attack", false)
	elif k("a", .15): Inp.tap("attack")
	if h.team.size() > 1 and k("sw", 4.5):
		for q in range(1, h.team.size()):
			var i := (h.cur + q) % h.team.size(); if h.team[i].hp > 0.0: Inp.tap("swap%d" % (i + 1)); break
func _end(w: String) -> void:
	var L := []
	for q in ft: if ft[q] > 45.0: L.append("%s %.0fs" % [q, ft[q]])
	print("STORY %s  at %s  sim %.0f s  walked %.0f m  teleports %d  deaths %d  heals %d  fight %.0f s\n  ride: %.0f s, %.0f km/h mean, %.0f km/h top, %d bumps, %.0f s slow\n  long: %s\n  own: %s" % [w, key, total, walked, tele, deaths, heals, fightt, rs.t, rs.m / maxf(rs.t, .1) * 3.6, rs.max * 3.6, rs.bumps, rs.slow, ", ".join(PackedStringArray(L)), G.s.own.keys().map(func(x): return "%s%d w%d s%d" % [x, G.s.own[x].lv, G.s.own[x].wlv, G.s.own[x].sk])]); set_physics_process(false); get_tree().quit()
