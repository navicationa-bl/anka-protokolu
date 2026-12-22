extends Node
## Scripted screenshots: shots=a,b,c out=<dir>. Each name is a small scene set-up followed by a capture.
var g: Game; var out := ""; var L: Array = []
func _ready() -> void: g = Game.inst; out = g.args.get("out", "/tmp"); L = String(g.args.shots).split(","); process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func cap(n: String) -> void:
	if g.hero: print("INFO state ", n, " st=", g.hero.st, " pos=", g.hero.global_position.round(), " anim=", g.hero.vis.anim.current_animation, " wings=", g.hero.wings and g.hero.wings.visible)
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.save_jpg(out + "/s_" + n + ".jpg", .9); print("INFO shot ", n, " fps=", Engine.get_frames_per_second(), " draw=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tex=%dMB buf=%dMB vid=%dMB ram=%dMB" % [RenderingServer.get_rendering_info(3) / 1048576, RenderingServer.get_rendering_info(4) / 1048576, RenderingServer.get_rendering_info(5) / 1048576, OS.get_static_memory_usage() / 1048576], " t=", Time.get_ticks_msec())
func _run() -> void:
	if L[0] == "title": await fr(20); await cap("title"); get_tree().quit(); return
	while not g.ready_: await fr(1)
	if L[0] == "dlg": await fr(16); await cap("dlg0"); g.ui.advance.emit(-1); g.ui._typing = false; await fr(3); g.ui.advance.emit(-1); await fr(8); await cap("dlg1"); get_tree().quit(); return
	G.s.quest = "m4"; G.s.step = 2; g.story.in_talk = false; g.hero.god = true
	for id in DB.HEROES: G.unlock(id)
	for id in G.s.own: G.s.own[id].lv = 24; G.s.own[id].wlv = 6
	for k in DB.ITEMS: G.add(k, randi_range(3, 400), false)
	for i in 12: G.new_gear(20)
	G.s.beacons = ["Galata Meydanı", "Kor Üssü"]; G.touch_("party"); g.hero.build_team(); await fr(3); Inp.bot = true
	for n in L:
		n = String(n); World.inst.hour = float(g.args.get("hour", "15")); World.inst.weather_timer = 9999.0
		if g.args.has("rain"): World.inst.weather = "yagmur"; World.inst.rain = 1.0
		if n in ["party", "bag", "quest", "map", "gacha", "online", "settings", "pause", "depot", "shop", "credits"]: g.ui.open(n); await fr(10); await cap(n); g.ui.menus.close(); continue
		match n:
			"street": g.hero.teleport(Vector3(-176, 5.3, 140), .6); g.hero.cam.yaw = .6 + PI; await fr(12); await cap(n)
			"fight":
				g.hero.teleport(Vector3(-150, 5.3, 146), PI * .5); g.hero.cam.yaw = PI * 1.5; g.spawn("yanki_avci", 12, Vector3(-146, 5.2, 145), "x"); g.spawn("yanki_buyucu", 12, Vector3(-142, 5.2, 148), "x"); g.spawn("sentinel", 12, Vector3(-141, 5.2, 143), "x"); await fr(14); Inp.tap("attack"); await fr(3); await cap(n + "1"); Inp.tap("skill"); await fr(4); await cap(n + "2"); g.hero.me.en = 100; g.hero.me.cd = 0; g.hero.st = "move"; Inp.tap("ult"); await fr(4); await cap(n + "3"); await fr(6); await cap(n + "4"); g.clear_tag("x")
			"boss": g.hero.teleport(Vector3(1300, 40.3, -372), PI * .7); g.spawn(g.args.get("b", "kaiju"), 20, Vector3(1316, 40.2, -386), "x"); g.hero.cam.yaw = PI * 1.75; await fr(20); await cap(n); g.clear_tag("x")
			"car": g.hero.teleport(Vector3(-140, 5.4, 48), PI * .5); await fr(3); var v := Vehicle.new(); g.add_child(v); v.setup("car", Vehicle.COLS[1]); v.global_position = Vector3(-140, 5.3, 45.9); v.yaw = PI * .5; v.rotation.y = PI * .5; await fr(3); g.enter_vehicle(v); Inp.bot_move = Vector2(0, -1); await fr(26); await cap(n); Inp.bot_move = Vector2.ZERO; g.exit_vehicle(true)
			"base": await _base(); await cap("base"); g.fac.toggle(); g.fac.select("smelter"); await fr(6); await cap("build"); g.fac.close(); g.hero.teleport(Vector3(884, 22.2, 84), .4); await fr(12); await cap("base2")
			"glide": g.hero.teleport(Vector3(-90, 70, 170), PI); await _gl(); await cap(n); Inp.bot_move = Vector2.ZERO
			"palace": g.hero.teleport(Vector3(-952, 12.4, 48), -PI * .5); g.hero.cam.yaw = PI * .5; await fr(14); await cap(n)
			"key":
				var c := Vector3(float(g.args.get("kx", "-176")), 0, float(g.args.get("kz", "140"))); c.y = g.ground(c) if g.has_method("ground") else 5.2; var yw := deg_to_rad(float(g.args.get("ky", "0"))); g.hero.teleport(c + Vector3(0, .1, 0), yw); g.hero.visible = false; g.ui.visible = false; await fr(6); c.y = g.hero.global_position.y; var B := Basis(Vector3.UP, yw)
				var W := [["deniz_f", 0, .5, "idle_foldarms", "", 0.0], ["mira", -.85, .1, "pistol_idle_aim", "", .25], ["poyraz", 1.1, -.05, "polearm_idle", "halberd", -.15], ["kaan", -1.75, -.55, "idle_foldarms", "", .3], ["selin", 2.0, -.4, "idle_foldarms", "", -.3], ["teo", -2.75, -1.0, "idle_foldarms", "", .12], ["defne", 2.85, -.9, "idle_subtle", "", -.35], ["idil", .5, -1.0, "idle_subtle", "claw", 0.0]]
				for w in W:
					var v := CharVisual.new(); g.add_child(v); v.setup(w[0]); v.global_position = c + B * Vector3(w[1], 0, w[2]); v.rotation.y = yw + w[5]; if w[4] != "": v.equip(w[4]); v.show_weapon(true)
					v.play(w[3] if v.anim.has_animation(w[3]) else "idle_a", 0.0); v.anim.advance(.4); v.morph("smile", .25)
				for q in [[Vector3(2.6, 2.6, 4.2), Color(1, .86, .7), .22], [Vector3(-3.4, 2.2, 3.4), Color(.6, .75, 1), .35], [Vector3(0, 3.0, -3.8), Color(1, .55, .8), .8]]: var ol := OmniLight3D.new(); g.add_child(ol); ol.global_position = c + B * q[0]; ol.light_color = q[1]; ol.light_energy = q[2] * float(g.args.get("li", "1")); ol.omni_range = 9.0
				g.hero.cam.set_cine(c + B * Vector3(float(g.args.get("cx", ".0")), float(g.args.get("cy", ".75")), float(g.args.get("cz", "7.2"))), c + B * Vector3(float(g.args.get("lx", "0")), float(g.args.get("ly", "1.75")), 0), float(g.args.get("cf", "36")), false); await fr(int(g.args.get("n", "8"))); print("INFO key ready ", Time.get_ticks_msec()); await cap(n + g.args.get("tag", "")); g.ui.visible = true; g.hero.visible = true; g.hero.cam.end_cine(); for x in g.get_children(): if x is CharVisual: x.queue_free()
			"hero":
				var c := Vector3(float(g.args.get("kx", "48")), 0, float(g.args.get("kz", "36"))); g.hero.teleport(c + Vector3(0, 5.3, 0), 0); g.hero.visible = false; g.ui.visible = false; await fr(6); c.y = g.hero.global_position.y
				var W := [["deniz_f", 0.0, -1.1, "glide", "", -.1, .85], ["mira", -.95, .55, "idle_foldarms", "", .2, 0.0], ["poyraz", 1.15, .45, "polearm_idle", "halberd", -.2, 0.0], ["kaan", -1.95, .0, "idle_foldarms", "", .3, 0.0], ["selin", 2.1, .05, "idle_foldarms", "", -.3, 0.0]]
				for w in W:
					var v := CharVisual.new(); g.add_child(v); v.setup(w[0]); v.global_position = c + Vector3(w[1], w[6], w[2]); v.rotation.y = w[5]; if w[4] != "": v.equip(w[4]); v.show_weapon(true)
					v.play(w[3] if v.anim.has_animation(w[3]) else "idle_a", 0.0); v.anim.advance(.5); v.anim.pause(); v.morph("smile", .2)
					if w[0] == "deniz_f": var aw := AnkaWings.new(); v.add_child(aw); aw.position = Vector3(0, 1.32, -.2); aw.show_w(true)
				for q in [[Vector3(1.6, 3.2, 2.6), Color(1, .86, .70), .75], [Vector3(-3.0, 2.0, 3.0), Color(.5, .7, 1), .4], [Vector3(0, 2.4, -2.6), Color(1, .62, .25), 1.6], [Vector3(.3, 2.7, 1.2), Color(1, .88, .76), .22]]: var ol := OmniLight3D.new(); g.add_child(ol); ol.global_position = c + q[0]; ol.light_color = q[1]; ol.light_energy = q[2] * float(g.args.get("li", "1")); ol.omni_range = 7.0
				for x in g.find_children("*", "", true, false): if x is Vehicle and x.global_position.distance_to(c) < 26.0: x.visible = false
				g.hero.cam.set_cine(c + Vector3(float(g.args.get("cx", "-.9")), float(g.args.get("cy", ".62")), float(g.args.get("cz", "5.4"))), c + Vector3(float(g.args.get("lx", "-1.15")), float(g.args.get("ly", "1.5")), 0), float(g.args.get("cf", "48")), false); await fr(26)
				Fx.ring(c + Vector3(0, .05, .6), Color(1, .6, .2), 2.6, .8) if g.args.has("ring") else null; await cap(n + g.args.get("tag", "")); g.ui.visible = true; g.hero.visible = true; g.hero.cam.end_cine(); for x in g.get_children(): if x is CharVisual: x.queue_free()
			"vista":
				var i := 0
				for v in [[Vector3(-300, 58, 330), Vector3(-20, 42, 20), 46.0, 18.45], [Vector3(-905, 26, 96), Vector3(-1030, 20, 40), 52.0, 17.0], [Vector3(852, 40, 120), Vector3(930, 22, 20), 50.0, 16.5]]:
					i += 1; World.inst.hour = v[3]; g.hero.teleport(Vector3(v[0].x, World.inst.ground(v[0].x, v[0].z) + 1.0, v[0].z), 0); g.hero.visible = false; g.ui.visible = false; g.hero.cam.set_cine(v[0], v[1], v[2], false); await fr(12); World.inst.update_sky(true); await fr(3); await cap("vista%d" % i)
				g.ui.visible = true; g.hero.visible = true; g.hero.cam.end_cine()
			"ote": g.ote.enter(false); await fr(30); await cap(n); g.ote.leave()
	get_tree().quit()
func pl(k: String, x: int, z: int, r := 0) -> void:
	var e := g.fac.can(k, Vector2i(x, z), r); if e != "": print("INFO cannot ", k, " ", x, ",", z, " ", e)
	if e == "": g.fac.place(k, Vector2i(x, z), r)
func _base() -> void:
	for k in DB.ITEMS: G.add(k, 900, false)
	g.hero.teleport(Vector3(884, 22.3, 70), .4); g.hero.cam.yaw = .4 + PI; await fr(4)
	var c := g.fac.w2c(g.core.position); print("INFO core cell ", c, " depot ", g.fac.dcell); var b := Vector2i(c.x - 6, c.y + 8)
	pl("pole", b.x - 3, b.y); pl("pole", b.x + 3, b.y); pl("smelter", b.x, b.y - 3); for i in 5: pl("conveyor", b.x + 2 + i, b.y - 2, 1)
	pl("press", b.x + 7, b.y - 3); pl("generator", b.x - 4, b.y + 3); pl("turret", b.x + 8, b.y + 3); G.s.fac.out = "demir_cevher"; await fr(20)
func _gl() -> void:
	await fr(4); g.hero.global_position.y = 62.0; g.hero.st = "glide"; g.hero._wings(true); g.hero.vis.play("glide", .1); Inp.bot_move = Vector2(0, -1); await fr(12)
