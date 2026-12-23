extends Node
## Factory turret, lasting fields, touch build mode. -- play fresh dev=sys touch
var g: Game; var bad := 0
func _ready() -> void: g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func ph(n: int) -> void: for i in n: await get_tree().physics_frame
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func ok(n: String, v: bool, info := "") -> void: print("%s %-26s %s" % ["ok  " if v else "FAIL", n, info]); if not v: bad += 1
func tch(i: int, p: Vector2, d: bool) -> void:
	p = get_viewport().get_screen_transform() * p
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = d; Input.parse_input_event(e); await fr(2)
func drg(i: int, a: Vector2, b: Vector2) -> void: for k in 6: var e := InputEventScreenDrag.new(); e.index = i; e.position = get_viewport().get_screen_transform() * a.lerp(b, (k + 1) / 6.0); e.relative = get_viewport().get_screen_transform().basis_xform((b - a) / 6.0); Input.parse_input_event(e); await fr(1)
func _run() -> void:
	while not g.ready_: await fr(1)
	for i in 900:
		if g.hero.st == "move" and i > 30: break
		g.story.stage.skip = true; Inp.tap("jump"); await fr(2)
	Inp.bot = false; g.bot = null; g.story.in_talk = false; g.story.set_process(false); Inp.blocked = false; var h: Hero = g.hero
	var fp := g.world.pt("factory"); h.teleport(Vector3(fp.x + 9, g.world.height(fp.x + 9, fp.z + 9) + .3, fp.z + 9), 0.0); await ph(30); h.in_combat = 0.0; G.s.bike = true
	for k in ["demir_plaka", "celik_parca", "devre", "bakir_tel", "muhimmat", "pil", "kor_kulce"]: G.s.items[k] = 400
	for k in DB.MACH: for it in DB.MACH[k].cost: G.s.items[it] = 900
	await fr(4); ok("dokunmatik motor dugmesi", g.ui.touch.B.bike.visible); ok("dokunmatik insa dugmesi", g.ui.touch.B.build.visible)
	Inp.tap("build"); await fr(5); print("root ", g.ui.root.size, " win ", get_window().size, " vis ", g.ui.build_c.visible); ok("insa acildi", g.fac.mode); var z0: float = g.fac.zoom; var p0: Vector3 = g.fac.pan; g.fac.select("turret"); var n0: int = g.fac.M.size(); await fr(3)
	await tch(0, Vector2(960, 500), true); await tch(0, Vector2(960, 500), false); await fr(3); ok("dokun: kur", g.fac.M.size() == n0 + 1, "%d" % (g.fac.M.size() - n0))
	await tch(0, Vector2(960, 500), true); await drg(0, Vector2(960, 500), Vector2(700, 400)); await tch(0, Vector2(700, 400), false); ok("surukle: kaydir", g.fac.pan.distance_to(p0) > 2.0 and g.fac.M.size() == n0 + 1, "%.1f m" % g.fac.pan.distance_to(p0))
	await tch(0, Vector2(800, 500), true); await tch(1, Vector2(1000, 500), true); await drg(1, Vector2(1000, 500), Vector2(1300, 500)); await tch(1, Vector2(1300, 500), false); await tch(0, Vector2(800, 500), false); ok("iki parmak: yakinlas", g.fac.zoom < z0 * .8 and g.fac.M.size() == n0 + 1, "%.1f -> %.1f" % [z0, g.fac.zoom])
	g.fac.select("conveyor"); await fr(2); var n1: int = g.fac.M.size(); await tch(0, Vector2(900, 300), true); await drg(0, Vector2(900, 300), Vector2(1300, 300)); await tch(0, Vector2(1300, 300), false); ok("surukle: bant", g.fac.M.size() > n1 + 1, "%d" % (g.fac.M.size() - n1))
	Inp.blocked = false; g.fac.close(); await ph(5); var tm: Dictionary = {}; for m in g.fac.M: if m.k == "turret": tm = m
	if tm.size():
		tm.i.muhimmat = 20; var c: Vector3 = g.fac.center(tm); g.spawn_wave(["yanki_er", "yanki_er"], c + Vector3(6, 0, 6), 3, "k"); await ph(30); var hp := 0.0; for e in Enemy.all: hp += e.hp
		print("taret guc ", tm.pw, " t ", tm.t, " m ", tm.i, " bolts ", g.get_children().filter(func(x): return x is Bolt).size(), " enemies ", Enemy.all.map(func(e): return [e.st, snappedf(e.global_position.distance_to(c), .1), e.hp]), " tg ", tm.get("tg")); if tm.pw < .2: g.fac.set_physics_process(false)
		await ph(240)
		var hp2 := 0.0; for e in Enemy.all: hp2 += maxf(e.hp, 0.0)
		ok("taret vuruyor", hp2 < hp - 50.0, "%.0f -> %.0f" % [hp, hp2]); g.clear_tag("k"); g.fac.set_physics_process(true)
	for k in ["root", "time", "fort"]: var z := Zone.new(); g.add_child(z); z.setup(h, h.me, h.global_position, k, 5.0, .5); await ph(60); ok("alan silinir " + k, not is_instance_valid(z))
	print("SYS bad=%d" % bad); get_tree().quit()
