extends Node
## Sends real keyboard and mouse events and checks what the player would see. -- play fresh dev=keys
var g: Game; var bad := 0
func _ready() -> void: g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func ph(n: int) -> void: for i in n: await get_tree().physics_frame
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func key(k: int, down: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e)
func btn(b: int, down: bool) -> void: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = down; e.position = Vector2(900, 500); Input.parse_input_event(e)
func tap(k: int, n := 3) -> void: key(k, true); await ph(n); key(k, false)
func click(b: int, n := 3) -> void: btn(b, true); await ph(n); btn(b, false)
func ok(n: String, v: bool, info := "") -> void: print("%s %-26s %s" % ["ok  " if v else "FAIL", n, info]); if not v: bad += 1
func rest() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_SPACE, KEY_E, KEY_Q]: key(k, false)
	btn(1, false); btn(2, false); await ph(70); g.hero.in_combat = 0.0; g.hero.stam = 100.0; g.hero.teleport(home, PI); await ph(12)
var home := Vector3.ZERO
func _run() -> void:
	while not g.ready_: await fr(1)
	for i in 900:
		if g.hero.st == "move" and i > 30: break
		g.story.stage.skip = true; Inp.tap("jump"); await fr(2)
	print("start st=", g.hero.st); Inp.bot = false; g.bot = null; g.story.in_talk = false; g.story.set_process(false); if g.ui.menus.visible: g.ui.menus.close()
	for id in DB.HEROES: G.unlock(id)
	G.s.party.assign(["lal", "nihan", "sera", "tomris"]); G.s.bike = true; g.hero.build_team(); home = Vector3(-6, 0, 300); home.y = g.world.floor_at(Vector3(-6, g.world.height(-6, 300) + 1.0, 300), g.world.height(-6, 300)) + .1; g.hero.teleport(home, PI); await ph(30); Inp.blocked = false; var h: Hero = g.hero
	for d in [[KEY_W, "W"], [KEY_S, "S"], [KEY_A, "A"], [KEY_D, "D"], [KEY_UP, "Yukari"]]: var p := h.global_position; key(d[0], true); await ph(40); key(d[0], false); ok("yuru " + d[1], p.distance_to(h.global_position) > 2.0, "%.1f m" % p.distance_to(h.global_position)); await rest()
	var y0 := h.global_position.y; key(KEY_SPACE, true); await ph(12); key(KEY_SPACE, false); ok("zipla", h.global_position.y - y0 > .5, "%.2f m" % (h.global_position.y - y0)); await rest()
	key(KEY_W, true); await ph(6); await tap(KEY_SHIFT); await ph(1); ok("kac Shift", h.st == "dodge", h.st); key(KEY_W, false); await rest()
	await click(2); await ph(1); ok("kac sag tik", h.st == "dodge", h.st); await rest()
	key(KEY_W, true); key(KEY_SHIFT, true); await ph(60); ok("kosu", h.sprint, "%.1f m/s" % h.gspd); await rest()
	var c0 := []; for i in 4: await click(1); c0.append(h.st + ":" + h.vis.cur); await ph(12)
	ok("saldiri x4", c0.all(func(x): return x.begins_with("attack")), str(c0)); await rest()
	btn(1, true); await ph(28); ok("basili saldiri", h.st in ["hold", "attack"], h.st + ":" + h.vis.cur); btn(1, false); await rest()
	await tap(KEY_E); await ph(2); ok("yetenek E", h.st == "skill", h.st); await rest()
	h.me.en = 100.0; await tap(KEY_Q); await ph(2); ok("nihai Q", h.st == "ult", h.st); await ph(260); await rest()
	for i in 4: var want: int = [1, 2, 3, 0][i]; await ph(70); await tap([KEY_1, KEY_2, KEY_3, KEY_4][want]); await ph(4); ok("yoldas %d" % (want + 1), h.cur == want, h.me.id)
	await rest(); var o: Dictionary = {KEY_M: "map", KEY_C: "party", KEY_I: "bag", KEY_TAB: "bag", KEY_J: "quest", KEY_G: "gacha", KEY_ESCAPE: "pause"}
	for k in o: await tap(k); await fr(4); ok("menu " + OS.get_keycode_string(k), g.ui.menus.visible and g.ui.menus.cur == o[k], g.ui.menus.cur if g.ui.menus.visible else "-"); await tap(KEY_ESCAPE); await fr(6); ok("  Esc kapatir", not g.ui.menus.visible and not Inp.blocked)
	for k in [KEY_M, KEY_I]: await tap(k); await fr(4); await tap(k); await fr(4); ok("ayni tus kapatir " + OS.get_keycode_string(k), not g.ui.menus.visible); if g.ui.menus.visible: g.ui.menus.close(); await fr(3)
	await rest(); await tap(KEY_X); await ph(4); ok("motora bin", h.st == "ride", h.st); key(KEY_W, true); await ph(90); ok("motor gaz", h.bike != null and h.bike.spd > 8.0, "%.1f m/s" % (h.bike.spd if h.bike else 0.0)); var hd: float = h.bike.heading if h.bike else 0.0; key(KEY_A, true); await ph(30); ok("motor sola", h.bike != null and wrapf(h.bike.heading - hd, -PI, PI) > .15, "%.2f" % (wrapf(h.bike.heading - hd, -PI, PI) if h.bike else 0.0)); key(KEY_A, false); key(KEY_W, false); key(KEY_S, true); await ph(80); ok("motor fren", h.bike != null and h.bike.spd < 6.0, "%.1f" % (h.bike.spd if h.bike else -1.0)); key(KEY_S, false); await tap(KEY_X); await ph(30); ok("motordan in", h.st != "ride", h.st); await rest()
	await ph(40); g.spawn_wave(["yanki_er", "yanki_er"], h.global_position + Vector3(0, 0, -4), 3, "k"); await ph(20); await tap(KEY_T); await ph(2); ok("kilit T", g.cam.lock != null); await tap(KEY_T); await ph(2); ok("kilit birak", g.cam.lock == null); g.clear_tag("k"); await ph(5); await rest()
	h.me.hp = h.me.mhp * .3; G.add("kozbastiran", 3, false); G.add("ekmek", 3, false); await tap(KEY_H); await ph(60); ok("sifa H", h.me.hp > h.me.mhp * .35, "%.0f%%" % (100.0 * h.me.hp / h.me.mhp))
	var fp := g.world.pt("factory"); h.teleport(Vector3(fp.x + 9, g.world.height(fp.x + 9, fp.z + 9) + .3, fp.z + 9), 0.0); await ph(30); h.in_combat = 0.0; await tap(KEY_B); await fr(4); ok("insa B", g.fac.mode); if g.fac.mode: var r0: int = g.fac.rot; await tap(KEY_R); await fr(3); ok("dondur R", g.fac.rot != r0); await tap(KEY_B); await fr(4); ok("insa kapat", not g.fac.mode)
	await ph(20); if g.near_i != null: print("near: ", g.near_i.id); await tap(KEY_F); await fr(6); ok("etkilesim F", g.ui.menus.visible or h.st != "move", "%s %s" % [g.near_i.id if g.near_i else "yok", h.st])
	print("KEYS bad=%d" % bad); get_tree().quit()
