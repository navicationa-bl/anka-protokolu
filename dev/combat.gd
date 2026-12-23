extends Node
## Arena bot: plays one hero (or a team) against a group, prints numbers, optionally films stills.
## args: arena dev=combat party=a,b foes=yanki_er,yanki_er lv=1 sec=20 mode=all|tap|hold|skill|ult shots=name every=.5
var g: Game; var t := 0.0; var T := {}; var sec := 20.0; var mode := "all"; var hits := 0; var first := -1.0; var dmg0 := 0.0; var taken := 0.0; var kills := 0; var n := 0; var shots := ""; var every := .5; var st := 0.0; var img: Image; var cols := 4; var rows := 3; var cell := Vector2i(640, 360); var rng := RandomNumberGenerator.new(); var last_hp := 0.0; var holdt := 0.0; var swapt := 6.0; var pc := {}
func _ready() -> void:
	g = Game.inst; sec = float(g.args.get("sec", "20")); mode = g.args.get("mode", "all"); shots = g.args.get("shots", ""); every = float(g.args.get("every", ".5")); rng.seed = 7; process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 200
func spawn() -> void:
	var L: Array = g.args.get("foes", "yanki_er,yanki_er,yanki_er").split(","); for i in L.size(): var e := g.spawn(L[i], int(g.args.get("lv", "1")), Vector3((i - (L.size() - 1) * .5) * 2.6, .05, 6.0 + (i % 2) * 1.5), "arena", PI); if g.args.has("tank"): e.mhp *= 50; e.hp = e.mhp
func k(a: String, p: float) -> bool: # is action a due again?
	T[a] = float(T.get(a, 0.0)) - get_physics_process_delta_time(); if T[a] <= 0.0: T[a] = p * rng.randf_range(.8, 1.2); return true
	return false
func _physics_process(dt: float) -> void:
	if not g.ready_ or g.hero == null: return
	var h := g.hero; if t == 0.0: spawn(); last_hp = h.me.hp; if g.args.has("en"): for m in h.team: m.en = 100.0; if g.args.has("god"): h.god = true
	t += dt; if h.me.hp < last_hp: taken += last_hp - h.me.hp
	last_hp = h.me.hp; if g.combo > 0 and first < 0.0: first = t
	if Enemy.all.filter(func(e): return e.alive()).is_empty() and k("respawn", .1): kills += 1; spawn()
	if g.args.has("en"): h.me.en = maxf(h.me.en, 100.0 if k("en", 4.0) else 0.0)
	var e := h.find_target(40.0); Inp.bot_move = Vector2.ZERO
	if e and is_instance_valid(e):
		var to := (e.global_position - h.global_position) * Vector3(1, 0, 1); g.cam.yaw = lerp_angle(g.cam.yaw, atan2(-to.x, -to.z) + .5, .03); var far := to.length() - e.rad > (2.2 if DB.HEROES[h.me.id].w not in ["pistol", "astrolabe"] else 9.0)
		if far: var f := g.cam.flat_fwd(); var r := f.cross(Vector3.UP); var d := to.normalized(); Inp.bot_move = Vector2(d.dot(r), -d.dot(f))
		if e.parry_t > 0.0 and mode == "all" and e.global_position.distance_to(h.global_position) < 7.0 and rng.randf() < .25: Inp.tap("dodge")
	match mode:
		"tap": if k("a", .12): Inp.tap("attack")
		"hold": _hold(dt, 1.1)
		"skill": h.me.scd = minf(h.me.scd, 1.2); if k("s", 1.6): Inp.tap("skill")
		"ult": h.me.en = 100.0; if k("u", 1.0): Inp.tap("ult")
		"move": var a := t * .8; Inp.bot_move = Vector2(cos(a), sin(a)); if k("j", 2.5): Inp.tap("jump"); if k("d", 3.3): Inp.tap("dodge")
		"bike": if h.st != "ride" and t > .5 and t < 1.0: g.call_bike(); Inp.bot_move = Vector2(sin(t * .9), -1); Inp.hold("jump", fmod(t, 5.0) > 3.4); Inp.hold("dodge", fmod(t, 9.0) > 6.0)
		_:
			if h.me.en >= 100.0:
				if k("u", .3): Inp.tap("ult")
			elif h.kit.skill_ready() and k("s", .6): Inp.tap("skill")
			elif holdt > 0.0 or k("h", 3.5): _hold(dt, 0.0)
			elif k("a", .13): Inp.tap("attack")
			swapt -= dt; if h.team.size() > 1 and swapt < 0.0: swapt = 4.0; Inp.tap("swap%d" % ((h.cur + 1) % h.team.size() + 1))
	if g.args.has("trace") and Engine.get_physics_frames() % 12 == 0: print("%.1f st=%s t=%.2f c=%.2f buf=%s hold=%s hs=%.2f en=%.0f clip=%s d=%.1f y=%.1f" % [t, h.st, h.t, h.cancel_t, h.buf, h.holding, h.hs, h.me.en, h.vis.cur, e.global_position.distance_to(h.global_position) if e else -1.0, h.global_position.y])
	if t > sec: _end()
func _hold(dt: float, gap: float) -> void:
	if holdt <= 0.0: holdt = 1.0 + gap; Inp.hold("attack", true)
	holdt -= dt; if holdt < gap: Inp.hold("attack", false)
	if holdt <= 0.0: Inp.hold("attack", false)
func _process(_d: float) -> void:
	if shots == "" or not g.ready_ or t < float(g.args.get("from", ".3")): return
	if g.args.has("side"): var h := g.hero; g.cam.set_cine(h.global_position + Vector3(6.0, 1.6, 1.5).rotated(Vector3.UP, float(g.args.side)), h.global_position + Vector3(0, 1.1, 1.2), 42.0)
	st -= get_process_delta_time(); if st > 0.0: return
	st = every; await RenderingServer.frame_post_draw
	if img == null: cols = int(g.args.get("cols", "4")); rows = int(g.args.get("rows", "3")); cell = Vector2i(1920 / cols, 1080 / cols); img = Image.create(cell.x * cols, cell.y * rows, false, Image.FORMAT_RGB8)
	if n >= cols * rows: return
	var f := get_viewport().get_texture().get_image(); f.convert(Image.FORMAT_RGB8); f.resize(cell.x, cell.y, Image.INTERPOLATE_BILINEAR); img.blit_rect(f, Rect2i(Vector2i.ZERO, cell), Vector2i(n % cols, n / cols) * cell); n += 1; if n >= cols * rows: img.save_jpg("/tmp/claude-0/s/745991232482/scratchpad/%s.jpg" % shots, .9); get_tree().quit()
func _end() -> void:
	print("%-22s mode=%-5s hits/s=%.1f dps=%.0f first=%.2f taken=%.0f waves=%d st=%s hp=%.0f/%.0f enemies=%d nodes=%d" % [",".join(PackedStringArray(G.s.party)), mode, g.combo_t if false else float(G.s.daily.get("x", 0)) + hitsn / t, g.fight_dmg / t, first, taken, kills, g.hero.st, g.hero.me.hp, g.hero.me.mhp, Enemy.all.size(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]); get_tree().quit()
var hitsn := 0
