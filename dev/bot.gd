extends Node
## Plays the story on its own (bot), used for automated checks. Args: ts=<time scale>, from=<quest>, until=<quest>, legit (no damage help), limit=<seconds>
var g: Game; var t := 0.0; var log_k := ""; var act_t := 0.0; var stuck := 0.0; var bt := 0; var side_i := 0; var legit := false; var dead := 0; var total := 0.0; var in_fight := 0.0; var dash := 0.0; var t0 := 0; var fps := []; var busy := false
func _ready() -> void: g = Game.inst; legit = g.args.has("legit"); process_mode = Node.PROCESS_MODE_ALWAYS; t0 = Time.get_ticks_msec()
func say(s: String) -> void: print("BOT %6.1f  %s" % [total, s])
var started := false
func _process(dt: float) -> void:
	if not g.ready_ or g.hero == null: return
	if not started:
		started = true; say("world ready after %d ms" % (Time.get_ticks_msec() - t0)); g.hero.god = not legit
		if g.args.has("from"):
			for k in Quests.Q:
				if k == g.args.from: break
				G.s.done.append(k)
			for id in ["mira", "kaan", "selin", "poyraz", "defne", "teo", "idil"]: G.unlock(id)
			for id in G.s.own: G.s.own[id].lv = int(g.args.get("lv", "10")); G.s.own[id].wlv = 4
			G.s.lv = 10; G.s.beacons.append("Galata Meydanı"); G.s.quest = "" if g.args.from == "side" else g.args.from; G.s.step = int(g.args.get("step", "0")); G.touch_("heroes"); g.hero.build_team()
			if G.s.quest != "": g.story._enter.call_deferred(g.story.step(), false)
	total += dt; act_t -= dt
	if Engine.time_scale > .9: Engine.time_scale = float(g.args.get("ts", "1"))
	if total > float(g.args.get("limit", "100000")): say("LIMIT at %s:%d" % [G.s.quest, int(G.s.step)]); _end(1); return
	if G.s.quest == "" and G.s.get("side", "") == "":
		for k in Quests.SIDE: if k not in G.s.done: G.s.side = k; G.s.sstep = 0; G.s.pin = "side"; g.story._enter(g.story.sstep(), true); return
		say("ALL DONE  lv=%d  done=%s" % [G.s.lv, G.s.done]); _end(0); return
	if g.args.get("until", "-") == G.s.quest: say("reached " + G.s.quest); _end(0); return
	var sd: bool = G.s.quest == ""; var s: Array = g.story.sstep() if sd else g.story.step(); var k := "%s:%d" % [G.s.side if sd else G.s.quest, int(G.s.sstep if sd else G.s.step)]
	if k != log_k: log_k = k; stuck = 0; act_t = .3; if s.size(): say("%-8s %s" % [k, str(s.slice(0, 3)).left(110)])
	if g.args.has("v") and int(total) % 10 == 0 and int(total - dt) != int(total):
		var f0 := _foe(); say("  .. st=%s pos=%s hp=%d foe=%s" % [g.hero.st, g.hero.global_position.round(), g.hero.me.hp, "%s %s hp=%d d=%.1f y=%.1f" % [f0.type, f0.st, f0.hp, f0.global_position.distance_to(g.hero.global_position), f0.global_position.y] if f0 else "-"])
	stuck += dt; if stuck > float(g.args.get("stuck", "240")): say("STUCK %s st=%s pos=%s foes=%d talk=%s" % [k, g.hero.st, g.hero.global_position, g.get_tree().get_nodes_in_group("enemy").size(), g.story.in_talk]); _end(1); return
	Inp.bot_move = Vector2.ZERO
	if g.hero.st == "dead": return
	if s.is_empty() or g.story.in_talk or busy: return
	var foe := _foe()
	if foe and (foe.warned or s[0] in ["kill", "boss", "raid", "ote"]): _fight(foe, dt); return
	if act_t > 0: return
	act_t = .6
	var p = g.story.pos_of(s); var h := g.hero
	match s[0]:
		"kill", "go", "boss", "raid":
			if h.vehicle: g.exit_vehicle(true)
			elif p is Vector3 and h.global_position.distance_to(p) > (4.0 if s[0] == "go" else 12.0): h.teleport(p + (Vector3(0, .5, 0) if s[0] == "go" else Vector3(0, .5, 6)))
		"talk":
			if h.global_position.distance_to(p) > 3: h.teleport(p + Vector3(sin(deg_to_rad(Quests.NPC[s[1]][2])), .1, cos(deg_to_rad(Quests.NPC[s[1]][2]))) * 2.0)
			else: _use("n:" + s[1])
		"beacon": h.teleport(p + Vector3(2, .3, 1)); _use.call_deferred("b:" + s[1])
		"ote": if not World.inst.ote_env: h.teleport(Vector3(1318, 40.4, -386)); busy = true; await get_tree().create_timer(1.0).timeout; g.ote.enter(true); busy = false
		"have": G.add(s[1], 1)
		"feather":
			for f in g.feathers: if f[2].visible: h.teleport(f[1] - Vector3.UP * .5); break
		"stat": _stat(String(s[1]))
func _use(id: String) -> void:
	for x in g.inter: if x.id == id: x.cb.call(); return
	say("no interaction " + id)
func _stat(k: String) -> void:
	var h := g.hero
	if k == "drive":
		var v: Node3D = null; for x in get_tree().get_nodes_in_group("vehicle"): if x.visible and (v == null or x.global_position.distance_to(h.global_position) < v.global_position.distance_to(h.global_position)): v = x
		if v: h.teleport(v.global_position + Vector3(2, .5, 0)); g.enter_vehicle(v)
	elif k == "race":
		if g.jobs.job == "": g.jobs.race()
		else: h.teleport(g.jobs.goal)
	elif k.begins_with("build_"):
		var kind := k.substr(6); var c0 := g.fac.w2c(g.core.position); for id in DB.MACH[kind].cost: G.add(id, int(DB.MACH[kind].cost[id]) * 6, false)
		if h.global_position.distance_to(g.core.position) > 60: h.teleport(g.core.position + Vector3(14, 1, 14))
		if kind == "miner":
			for o in World.inst.pts.ores: var oc: Vector2i = g.fac.w2c(Vector3(o[1], o[2], o[3])); for dx in range(-3, 2): for dz in range(-3, 2): if oc.distance_to(c0) < 120 and g.fac.can(kind, oc + Vector2i(dx, dz), 0) == "": g.fac.place(kind, oc + Vector2i(dx, dz), 0); say("miner on " + str(o[0])); return
		for r in range(6, 26): for a in 24: var c: Vector2i = c0 + Vector2i(int(cos(a * TAU / 24) * r), int(sin(a * TAU / 24) * r)); if g.fac.can(kind, c, 0) == "": if g.fac.place(kind, c, 0): return
		say("cannot place " + kind + " " + g.fac.can(kind, c0 + Vector2i(9, 0), 0))
	elif k.begins_with("make_"): g.fac.to_depot(k.substr(5))
func _foe() -> Enemy:
	var b: Enemy = null; var bd := 60.0
	for e in get_tree().get_nodes_in_group("enemy"): if e.alive(): var d: float = e.global_position.distance_to(g.hero.global_position); if d < bd: bd = d; b = e
	return b
func _fight(e: Enemy, dt: float) -> void:
	var h := g.hero; in_fight += dt; if h.vehicle: g.exit_vehicle(true)
	h.cam.lock = e; var to: Vector3 = (e.global_position - h.global_position) * Vector3(1, 0, 1); var d := to.length(); var far: float = 9.0 if DB.HEROES[h.me.id].w == "pistol" else 1.9 + e.rad; h.cam.yaw = atan2(-to.x, -to.z)
	if d > far: Inp.bot_move = Vector2(0, -1)
	if d > 34: h.teleport(e.global_position - to.normalized() * 8 + Vector3.UP * .5)
	dash -= dt; if e.st == "attack" and e.t > .35 and dash < 0 and d < 7: dash = 1.6; Inp.tap("dodge")
	bt += 1
	if bt % 11 == 0 and d < far + 1.5: Inp.tap("attack")
	if bt % 90 == 0: Inp.tap("skill")
	if bt % 150 == 0 and h.me.en >= 100: Inp.tap("ult")
	if bt % 260 == 0: Inp.tap("swap%d" % (randi() % h.team.size() + 1))
	if legit and h.me.hp < h.me.mhp * .4 and bt % 60 == 0: Inp.tap("heal")
	if not legit and in_fight > 25.0: in_fight = 0; e.take(e.mhp * .35, "fiz", 10, false, h.global_position)
func _end(c: int) -> void: set_process(false); get_tree().quit(c)
