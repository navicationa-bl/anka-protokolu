extends Node
## Real-game stills: -- [play fresh] dev=shots shots=a,b,c [q=2] [touch]. Files go to the scratchpad as s_<name>.jpg.
const OUT := "/tmp/claude-0/s/745991232482/scratchpad/s_%s.jpg"
var g: Game
func _ready() -> void: g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func ph(n: int) -> void: for i in n: await get_tree().physics_frame
func cap(n: String) -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(OUT % n, .92)
	print("SHOT %s draws %d tris %dk vram %d MB st=%s" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, g.hero.st if g.hero else "-"])
func put(x: float, z: float, yaw: float, cy := 0.0) -> void:
	var p := Vector3(x, g.world.height(x, z), z); p.y = g.world.floor_at(p, p.y) + .1; g.hero.teleport(p, yaw); g.cam.yaw = yaw + PI + cy; g.cam.pitch = -.12
func _run() -> void:
	var L: PackedStringArray = g.args.shots.split(",")
	if L[0] == "title": await fr(30); await cap("title"); get_tree().quit(); return
	while not g.ready_: await fr(1)
	if g.args.has("touch"): Inp.touch = true; Inp.mode_changed.emit()
	G.s.quest = g.args.get("quest", "b8"); G.s.step = 0; g.story.in_talk = false; g.hero.god = true
	if g.args.has("q"): G.set_.q = int(g.args.q); g.world.apply_quality(int(g.args.q))
	for id in DB.HEROES: G.unlock(id)
	for id in G.s.own: G.s.own[id].lv = 24; G.s.own[id].wlv = 6; G.s.own[id].sk = 3
	for k in DB.ITEMS: G.add(k, randi_range(3, 400), false)
	for i in 14: G.new_gear(20)
	G.s.lamps = ["kiyi", "ova", "kapi", "meydan", "ocak"]; G.s.done = ["b1", "b2", "b3", "b4", "b5", "b6", "b7"]; G.s.party.assign(g.args.get("party", "lal,nihan,sera,tomris").split(",")); G.s.bike = true; G.touch_("party"); g.hero.build_team(); G.touch_("quest"); put(-6, 60, PI); await fr(12); g.ui.lod.visible = false
	for q in g.ui.find_children("*", "", true, false): if q.name.begins_with("Toast"): q.visible = false
	for n in L:
		var a: PackedStringArray = n.split(":"); var c: String = a[0]
		if c in ["party", "bag", "quest", "map", "gacha", "online", "settings", "pause", "depot", "shop", "credits"]:
			if a.size() > 1 and c == "party": g.ui.menus.tab = a[1]
			if a.size() > 2 and c == "party": g.ui.menus.sel = a[2]
			g.ui.open(c); await fr(10); await cap(n.replace(":", "_")); g.ui.menus.close(); await fr(2); continue
		match c:
			"walk": Inp.bot_move = Vector2(0, -1); await ph(int(a[1]) if a.size() > 1 else 40); await cap("walk"); Inp.bot_move = Vector2.ZERO
			"at": # at:name:x:z:yawdeg
				put(float(a[2]), float(a[3]), deg_to_rad(float(a[4]))); await fr(14); await cap(a[1])
			"fight": # fight:x:z:types+types:frames
				put(float(a[1]), float(a[2]), PI); g.spawn_wave(Array(a[3].split("+")), g.hero.global_position + Vector3(0, 0, -5), 20, "x"); await ph(20); for i in int(a[4]): if i % 14 == 0: Inp.tap("attack")
				for i in int(a[4]): await ph(1); if i % 14 == 0: Inp.tap("attack")
				await cap("fight"); g.clear_tag("x")
			"bike": put(float(a[1]), float(a[2]), deg_to_rad(float(a[3]))); Inp.tap("bike"); await ph(20); Inp.bot_move = Vector2(0, -1); await ph(70); await cap("bike"); g.cam.set_cine(g.hero.global_position + Vector3(4.2, .9, -3.0), g.hero.global_position + Vector3(0, .6, -1.5), 46.0); g.cam.track(func(): return g.hero.global_position, g.hero.global_position); await ph(3); await cap("bike2"); g.cam.end_cine(); Inp.bot_move = Vector2.ZERO; Inp.tap("bike"); await ph(20)
			"ult": # ult:hero:seconds,seconds of the ultimate and the skill
				put(-6, 300, PI); g.spawn_wave(["yanki_er", "yanki_er", "orumcek", "yanki_er"], g.hero.global_position + Vector3(0, 0, -5), 20, "x"); await ph(30); for i in g.hero.team.size(): if g.hero.team[i].id == a[1]: g.hero.cur = i; g.hero._show()
				g.cam.snap(); g.hero.me.en = 100.0; await ph(4); Inp.tap("ult"); var done := 0
				for i in 4: var at := int([24, 70, 100, 130][i]); await ph(at - done); done = at; await cap("ult_%s_%d" % [a[1], i])
				await ph(80); g.hero.me.scd = 0.0; Inp.tap("skill"); await ph(26); await cap("skill_" + a[1]); g.clear_tag("x"); await ph(100)
			"base": await _base(); await cap("base"); g.hero.in_combat = 0.0; await ph(4); g.fac.toggle(); await fr(8); await cap("build"); g.fac.toggle(); var m: Dictionary = g.fac.M.filter(func(q): return q.k == "smelter")[0]; g.ui.machine(m); await fr(6); await cap("machine"); g.ui.menus.close()
	get_tree().quit()
func _base() -> void:
	put(-262, 134, PI * .75)
	var c: Vector2i = g.fac.w2c(g.core.position); var P := []
	for d in [["generator", -7, 5, 0], ["generator", -7, 8, 0], ["smelter", -1, 7, 0], ["press", 3, 7, 0], ["refinery", 7, 6, 0], ["assembler", 7, 0, 0], ["turret", 10, 10, 0], ["pole", 1, 5, 0], ["pole", 6, 4, 0], ["storage", -4, 9, 0], ["conveyor", 0, 6, 2], ["conveyor", 0, 5, 2], ["conveyor", 0, 4, 2], ["splitter", 4, 6, 0], ["conveyor", 4, 5, 2], ["conveyor", 4, 4, 2], ["pylon", 11, 4, 0]]:
		var q: Vector2i = c + Vector2i(d[1], d[2]); var e: String = g.fac.can(d[0], q, d[3]); if e == "": g.fac.place(d[0], q, d[3])
		else: P.append("%s: %s" % [d[0], e])
	for o in g.world.pts.ores:
		if Vector2(o[1] + 250, o[3] - 118).length() < 45: var q: Vector2i = g.fac.w2c(Vector3(o[1], 0, o[3])) - Vector2i.ONE * 0; var e: String = g.fac.can("miner", q, 0); if e == "": g.fac.place("miner", q, 0)
		else: P.append("miner: " + e)
	print("base problems: ", P); await ph(260)
