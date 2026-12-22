extends Node
## Fast combat lab: hides the city, keeps its light, and records a move as a strip of frames at fixed game times.
## lab=<hero> do=attack*3 | skill | ult | dodge | swap | heavy | air   at=.05,.1,.2   e=yanki_avci:2.2;sentinel:6
var g: Game; var A := {}
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func _ready() -> void: g = Game.inst; A = g.args; process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func _run() -> void:
	while not g.ready_: await fr(1)
	G.s.quest = "m4"; G.s.step = 2; Inp.bot = true
	for id in DB.HEROES: G.unlock(id)
	for id in G.s.own: G.s.own[id].lv = 24
	var hid: String = A.lab; var L := [hid]; for id in DB.HEROES: if id != hid and L.size() < 4: L.append(id)
	G.s.party = L; g.hero.build_team(); await fr(4); g.ui.advance.emit(-1); await fr(2); g.story.in_talk = false; g.hero.st = "move"; g.hero.cam.end_cine(); Inp.blocked = false; g.hero.god = true; g.ui.visible = A.has("ui"); World.inst.hour = float(A.get("hour", "17")); World.inst.weather_timer = 9999.0
	var o := Vector3(-170, 0, 146); o.y = World.inst.ground(o.x, o.z)
	if not A.has("city"):
		o = Vector3(0, 900, 0); var fl := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(80, 1, 80); cs.shape = bx; fl.add_child(cs); fl.position = o - Vector3.UP * .5; g.add_child(fl); var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); mi.mesh = pm; var m := StandardMaterial3D.new(); m.albedo_color = Color(.16, .165, .18); m.roughness = .55; m.albedo_texture = load("res://assets/tex/g_rock_d.jpg"); m.uv1_scale = Vector3(14, 14, 14); mi.material_override = m; mi.position = o; g.add_child(mi)
		for c in World.inst.get_children(): if c is Node3D and not c is DirectionalLight3D: c.visible = false
		World.inst.set_process(false); World.inst.set_physics_process(false)
	g.hero.teleport(o + Vector3.UP * .05, 0.0); g.hero.cam.yaw = deg_to_rad(float(A.get("yaw", "205"))); g.hero.cam.pitch = -.16
	for q in String(A.get("e", "yanki_avci:2.4;yanki_avci:3.4")).split(";"): if q != "": var x := q.split(":"); var a := randf_range(-.5, .5); g.spawn(x[0], 14, o + Vector3(sin(a), 0, cos(a)) * float(x[1]), "x")
	Inp.bot = true; await fr(8); g.hero.st = "move"; g.hero.cam.end_cine(); Inp.blocked = false; Fx.post.hurt = 0.0; g.hero.me.en = 100; g.hero.in_combat = 6.0
	if String(A.get("do", "")) == "port": await _port(o); return
	if String(A.get("do", "")) == "timing": await _timing(o); return
	var act := String(A.get("do", "attack")); var n := int(act.get_slice("*", 1)) if "*" in act else 1; act = act.get_slice("*", 0); var T := String(A.get("at", ".04,.1,.16,.24,.34,.5")).split_floats(","); var ims: Array[Image] = []; var k := 0; var t0 := 0.0; var pushed := 0; var next := 0.0
	get_viewport().get_texture().get_image()
	if act == "run": Inp.bot_move = Vector2(0, -1)
	while k < T.size():
		if act in ["attack", "air"] and pushed < n and t0 >= next: Inp.tap("attack"); pushed += 1; next = t0 + .12
		elif pushed == 0:
			pushed = 1
			match act:
				"heavy": g.hero.buf = "heavy"; g.hero.buf_t = .5
				"dodge": Inp.bot_move = Vector2(.8, -.5); Inp.tap("dodge")
				"swap": Inp.tap("swap2")
				"skill", "ult": Inp.tap(act)
		await get_tree().process_frame; t0 += get_process_delta_time()
		if t0 >= T[k]: await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); ims.append(im); print("INFO t=%.3f st=%s anim=%s pos=%.2f hits=%d" % [t0, g.hero.st, g.hero.vis._cur, g.hero.vis.anim.current_animation_position, g.combo]); k += 1
	var cols := int(A.get("cols", "3")); var w := ims[0].get_width(); var h := ims[0].get_height(); var S := Image.create(w * cols, h * ceili(float(ims.size()) / cols), false, Image.FORMAT_RGB8)
	for i in ims.size(): S.blit_rect(ims[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	S.save_jpg(A.get("out", "/tmp") + "/lab_" + A.get("name", hid) + ".jpg", .88); get_tree().quit()
func _port(o: Vector3) -> void: # close portraits of characters: ids=a,b  z=distance
	g.hero.visible = false; var ims: Array[Image] = []; var ids := String(A.get("ids", "deniz_f,mira,selin,defne,idil,kaan,poyraz,teo")).split(","); var z := float(A.get("z", "1.5")); var ly := float(A.get("ly", "-.10"))
	for id in ids:
		var v := CharVisual.new(); g.add_child(v); v.setup(id); v.global_position = o + Vector3(20, 0, 0); v.play(A.get("an", "idle_a"), 0.0); v.anim.advance(.3); v.morph("smile", .3); await fr(2)
		var hp := v.skel.global_transform * v.skel.get_bone_global_pose(v.skel.find_bone("head")).origin; g.hero.cam.set_cine(hp + v.global_basis * Vector3(.45 * z, .02 * z, z), hp + Vector3(0, ly, 0), float(A.get("f", "26")), false); await fr(4); await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); ims.append(im); v.queue_free()
	var cols := int(A.get("cols", "4")); var w := ims[0].get_width(); var h := ims[0].get_height(); var S := Image.create(w * cols, h * ceili(float(ims.size()) / cols), false, Image.FORMAT_RGB8)
	for i in ims.size(): S.blit_rect(ims[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	S.save_jpg(A.get("out", "/tmp") + "/lab_" + A.get("name", "port") + ".jpg", .9); get_tree().quit()
func _timing(o: Vector3) -> void: # seconds from button to contact, and hits landed in three seconds of tapping
	for id in DB.HEROES:
		G.s.party = [id]; g.hero.build_team(); g.hero.cur = 0; g.clear_tag("x"); await fr(8); g.hero.teleport(o + Vector3.UP * .05, 0.0); g.hero.cam.yaw = PI
		g.spawn("kolos", 60, o + Vector3(0, 0, 6.0 if DB.HEROES[id].w == "pistol" else 3.6), "x"); await fr(20); g.hero.st = "move"; g.combo = 0; g.combo_t = 0.0; Inp.blocked = false
		var r := {}
		for act in ["attack", "skill"]:
			g.combo = 0; g.hero.me.cd = 0.0; g.hero.me.en = 50.0; var tt := 0.0; var first := -1.0; var nx := 0.0; var h3 := 0
			while tt < 3.0:
				if tt >= nx and (act == "attack" or nx == 0.0): Inp.tap(act); nx = tt + .1
				await get_tree().process_frame; tt += get_process_delta_time()
				if first < 0.0 and g.combo > 0: first = tt
				h3 = maxi(h3, g.combo)
			r[act] = [first, h3]; await fr(50)
		print("TIME %-7s ilk vurus %.2f sn, 3 sn'de %d vurus | yetenek ilk vurus %.2f sn, %d vurus" % [id, r.attack[0], r.attack[1], r.skill[0], r.skill[1]])
	get_tree().quit()
