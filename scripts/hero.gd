class_name Hero extends CharacterBody3D
## The local player: a team of up to four characters sharing one body.
signal swapped(i: int)
var team: Array = [] # {id, vis, hp, mhp, en, cyc, cd, st}
var cur := 0; var st := "move"; var t := 0.0; var dur := 0.0; var ev: Array = []; var combo := 0; var combo_t := 0.0; var buf := ""; var buf_t := 0.0; var hold_t := 0.0
var cam: CamRig; var target: Node3D; var yaw := 0.0; var iframe := 0.0; var dodge_cd := 0.0; var dodges := 2; var dodge_r := 0.0; var swap_cd := 0.0; var sprint := false; var jumps := 0; var air_t := 0.0; var fall_v := 0.0; var in_combat := 0.0
var counter := 0.0; var lunge := Vector3.ZERO; var lunge_t := 0.0; var buff := {"atk": 0.0, "shield": 0.0, "regen": 0.0}; var shield := 0.0; var vehicle: Node3D; var zip: Array = []; var zip_t := 0.0; var stam := 100.0; var stepd := 0.0; var knock := Vector3.ZERO; var god := false; var wings: Node3D; var dead_t := 0.0; var chain := 0
var vis: CharVisual:
	get: return team[cur].vis
var me: Dictionary:
	get: return team[cur]

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 8; floor_max_angle = deg_to_rad(52); floor_snap_length = .45; add_to_group("player"); add_to_group("target")
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .34; s.height = 1.72; c.shape = s; c.position.y = .86; add_child(c)
	build_team(); G.changed.connect(func(w): if w in ["party", "heroes", "gear"]: refresh(w == "party"))
func build_team() -> void:
	for m in team: m.vis.queue_free()
	team.clear()
	for id in G.s.party:
		var d := G.stats(id); var v := CharVisual.new(); add_child(v); v.setup(G.model(id)); v.equip(DB.HEROES[id].w); v.visible = false; team.append({"id": id, "vis": v, "hp": d.hp, "mhp": d.hp, "en": 40.0, "cyc": 0.0, "cd": 0.0, "st": d})
	cur = clampi(cur, 0, team.size() - 1); vis.visible = true; swapped.emit(cur)
func refresh(rebuild: bool) -> void:
	if rebuild:
		var keep := {}; for m in team: keep[m.id] = [m.hp / m.mhp, m.en, m.cyc]
		build_team()
		for m in team: if keep.has(m.id): m.hp = m.mhp * keep[m.id][0]; m.en = keep[m.id][1]; m.cyc = keep[m.id][2]
	else: for m in team: var f: float = m.hp / m.mhp; m.st = G.stats(m.id); m.mhp = m.st.hp; m.hp = m.mhp * f
func heal(f: float, all := true) -> void:
	for i in team.size(): if (all or i == cur) and team[i].hp > 0.0: team[i].hp = minf(team[i].mhp, team[i].hp + team[i].mhp * f)
func revive_all() -> void:
	for m in team: m.hp = m.mhp
func teleport(p: Vector3, y := 0.0) -> void:
	if vehicle: Game.inst.exit_vehicle(true)
	global_position = p; velocity = Vector3.ZERO; yaw = y; rotation.y = y; reset_physics_interpolation(); st = "move"; ev.clear(); if cam: cam.yaw = y + PI; cam.snap()
func targetable() -> bool: return st != "dead" and not Inp.blocked or st == "drive"
func fwd() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func mid() -> Vector3: return global_position + Vector3.UP * 1.1

# ---------------------------------------------------------------- targeting
func find_target(rng := 14.0) -> Node3D:
	if cam.lock and is_instance_valid(cam.lock) and cam.lock.alive() and cam.lock.global_position.distance_to(global_position) < 40.0: return cam.lock
	var best: Node3D = null; var bs := 1e9; var mv := Inp.move(); var d0 := cam.flat_fwd() if mv.length() < .2 else wish(mv)
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.alive(): continue
		var to: Vector3 = e.global_position - global_position; var d = to.length() - e.rad
		if d > rng or absf(to.y) > 9.0: continue
		var s = d - 4.5 * (to * Vector3(1, 0, 1)).normalized().dot(d0)
		if s < bs: bs = s; best = e
	return best
func wish(v: Vector2) -> Vector3: var f := cam.flat_fwd(); var r := Vector3(-f.z, 0, f.x); return (f * -v.y + r * v.x).limit_length(1.0)

# ---------------------------------------------------------------- main loop
func _physics_process(dt: float) -> void:
	if not is_inside_tree() or cam == null: return
	_timers(dt)
	if st == "drive": return
	if st == "zip": _zip(dt); return
	if st == "dead":
		dead_t -= dt; velocity.y -= 22.0 * dt; velocity.x = 0; velocity.z = 0; move_and_slide()
		if dead_t < 0.0: Game.inst.respawn()
		return
	_controls(); var mv := Inp.move(); var on := is_on_floor(); var water := global_position.y < -.75 and World.inst and World.inst.ground(global_position.x, global_position.z) < -1.0
	if water and st in ["move", "air", "glide"]: st = "swim"; vis.show_weapon(false); Fx.burst(global_position + Vector3.UP, Color(.8, .9, 1, .5), 20, 4.0, .3, .5, -9.0, false); Sfx.at("splash", global_position)
	match st:
		"move": _move(mv, dt, on)
		"air": _air(mv, dt, on)
		"glide": _glide(mv, dt, on)
		"swim": _swim(mv, dt, water)
		"talk": velocity.x = 0; velocity.z = 0; velocity.y -= 22.0 * dt
		_: _action(dt, on)
	velocity += knock; move_and_slide(); velocity -= knock; knock = knock.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * dt))
	for e in get_tree().get_nodes_in_group("enemy"): # soft separation keeps fighters from overlapping
		if e.alive():
			var d: Vector3 = global_position - e.global_position; d.y = 0.0; var m: float = e.rad + .38; var L := d.length()
			if L < m and L > .01 and absf(e.global_position.y - global_position.y) < 2.5 and st != "dodge": global_position += d / L * (m - L) * .4
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-16.0 * dt))
	if global_position.y < -60.0 or World.inst and global_position.y < World.inst.gh(global_position.x, global_position.z) - 6.0 and not World.inst.ote_env and absf(global_position.x) < 1500: global_position.y = World.inst.ground(global_position.x, global_position.z) + 1.0; velocity = Vector3.ZERO
	RenderingServer.global_shader_parameter_set("player_pos", global_position)

func _timers(dt: float) -> void:
	t += dt; iframe -= dt; swap_cd -= dt; combo_t -= dt; buf_t -= dt; counter -= dt; in_combat -= dt; lunge_t -= dt; dodge_r += dt
	if dodge_r > 1.1 and dodges < 2: dodges += 1; dodge_r = 0.0
	for k in buff: buff[k] = maxf(0.0, buff[k] - dt)
	if buff.shield <= 0.0: shield = 0.0
	if buff.regen > 0.0: heal(.022 * dt)
	for m in team: m.cd = maxf(0.0, m.cd - dt)
	if _ult_cam and st != "ult": # whatever interrupted the finisher, give the camera back
		_ult_cam = false
		if cam.cine and st != "talk" and not Game.inst.fac.mode: cam.end_cine()
	stam = minf(100.0, stam + dt * (22.0 if not (sprint and st == "move") else 0.0))
	if in_combat < -6.0 and not in_combat < -900: heal(.01 * dt)
	if in_combat <= 0.0 and in_combat > -.05: chain = 0

var _ult_cam := false
func _controls() -> void:
	if Inp.blocked: return
	for i in team.size(): if Inp.just("swap%d" % (i + 1)): swap(i)
	if Inp.just("lock"): _toggle_lock()
	if Inp.just("heal"): use_heal()
	if Inp.just("attack"): buf = "attack"; buf_t = .32; hold_t = 0.0
	if Inp.held("attack"):
		hold_t += get_physics_process_delta_time()
		if hold_t > .34 and st in ["move", "attack"] and hold_t < 90.0 and (st == "move" or t > dur * .4): hold_t = 99.0; buf = "heavy"; buf_t = .5
	if Inp.just("skill"): buf = "skill"; buf_t = .35
	if Inp.just("ult"): buf = "ult"; buf_t = .35
	if Inp.just("dodge"): buf = "dodge"; buf_t = .2
	if Inp.just("jump"): buf = "jump"; buf_t = .18
	if buf_t > 0.0: _try_buf()
func _try_buf() -> void:
	var free := st in ["move"] or st == "attack" and t > dur * .62 or st == "hurt" and t > .25
	match buf:
		"dodge": if st in ["move", "attack", "heavy", "skill", "hurt"] and dodges > 0 and is_on_floor(): buf = ""; _dodge()
		"jump": if st == "move" and is_on_floor(): buf = ""; _jump()
		"attack":
			if free or st == "dodge" and t > .18: buf = ""; _attack()
			elif st in ["air", "glide"]: buf = ""; _plunge()
		"heavy": if free: buf = ""; _heavy()
		"skill": if (free or st in ["attack", "dodge", "heavy"]) and me.cd <= 0.0 and is_on_floor(): buf = ""; _skill()
		"ult": if (free or st in ["attack", "dodge", "heavy", "skill"]) and me.en >= 100.0 and is_on_floor(): buf = ""; _ult()

# ---------------------------------------------------------------- locomotion
func _move(mv: Vector2, dt: float, on: bool) -> void:
	if not on:
		air_t += dt; velocity.y -= 22.0 * dt
		if air_t > .16: st = "air"; jumps = maxi(jumps, 1); vis.play("jump_air", .25); return
	else: air_t = 0.0; jumps = 0; fall_v = 0.0; velocity.y = -1.0
	var w := wish(mv); var spd := 0.0
	if w.length() > .08:
		yaw = atan2(w.x, w.z); sprint = (Inp.held("dodge") or sprint and Inp.touch) and stam > 1.0
		spd = 8.4 if sprint else 4.9 if w.length() > .55 else 1.9
		if sprint: stam -= dt * (0.0 if in_combat < 0.0 else 9.0)
	else: sprint = false
	var hv := Vector3(velocity.x, 0, velocity.z); hv = hv.lerp(w.normalized() * spd if spd > 0 else Vector3.ZERO, 1.0 - exp(-(11.0 if spd > 0 else 14.0) * dt)); velocity.x = hv.x; velocity.z = hv.z; var v := hv.length()
	if v > 6.6: vis.play("sprint", .2, v / 8.0)
	elif v > 2.6: vis.play("jog", .2, v / 4.6)
	elif v > .35: vis.play("walk", .2, v / 1.55)
	else: vis.play("fighting_idle" if in_combat > 0.0 and me.st and DB.HEROES[me.id].w == "claw" else "idle_sword" if in_combat > 0.0 and DB.HEROES[me.id].w != "pistol" else "pistol_idle" if in_combat > 0.0 else "idle_subtle", .3)
	vis.show_weapon(in_combat > 0.0)
	stepd += v * dt
	if stepd > (2.5 if v > 6 else 1.6 if v > 2.6 else .8): stepd = 0.0; Sfx.at("step_" + Game.inst.surface(global_position), global_position, -14.0 if v < 6 else -10.0)
func _jump() -> void:
	velocity.y = 8.6; st = "air"; jumps = 1; air_t = .2; t = 0; vis.play("jump_air", .1); Sfx.at("jump", global_position, -8.0)
func _air(mv: Vector2, dt: float, on: bool) -> void:
	velocity.y = maxf(velocity.y - 22.0 * dt, -42.0); fall_v = minf(fall_v, velocity.y); var w := wish(mv) * (7.0 if sprint else 5.4); velocity.x = lerpf(velocity.x, w.x, 1.0 - exp(-3.0 * dt)); velocity.z = lerpf(velocity.z, w.z, 1.0 - exp(-3.0 * dt))
	if w.length() > .5: yaw = atan2(w.x, w.z)
	if Inp.just("jump"):
		if jumps < 2: jumps = 2; velocity.y = 8.8; Fx.ring(global_position, DB.EL[DB.HEROES[me.id].el].c, 1.8, .3); Sfx.at("jump2", global_position, -6.0); vis.play("ninjajump_idle", .1, 1.4)
		else: st = "glide"; velocity.y = maxf(velocity.y, -3.0); _wings(true); Sfx.at("wings", global_position, -4.0); vis.play("glide", .2)
	if on and t > .12: _land()
func _land() -> void:
	_wings(false); st = "move"; air_t = 0.0; Sfx.at("land", global_position, -8.0 if fall_v > -14 else 0.0)
	if fall_v < -26.0: hurt((-fall_v - 24.0) * me.mhp * .014, global_position, 0.0, true); cam.shake(.5)
	fall_v = 0.0
func _glide(mv: Vector2, dt: float, on: bool) -> void:
	var w := wish(mv) * 11.5; velocity.x = lerpf(velocity.x, w.x, 1.0 - exp(-1.6 * dt)); velocity.z = lerpf(velocity.z, w.z, 1.0 - exp(-1.6 * dt)); velocity.y = move_toward(velocity.y, -1.9, 30.0 * dt); fall_v = 0.0
	if w.length() > .5: yaw = atan2(w.x, w.z)
	if on: _land()
	elif Inp.just("jump") or Inp.just("dodge"): st = "air"; _wings(false); t = 0; jumps = 3; vis.play("jump_air", .2)
func _wings(on: bool) -> void:
	if on and wings == null: wings = AnkaWings.new(); add_child(wings); wings.position = Vector3(0, 1.32, -.14)
	if wings: wings.show_w(on)
func _swim(mv: Vector2, dt: float, water: bool) -> void:
	var w := wish(mv) * (4.6 if Inp.held("dodge") else 2.8); velocity.x = lerpf(velocity.x, w.x, 1.0 - exp(-4.0 * dt)); velocity.z = lerpf(velocity.z, w.z, 1.0 - exp(-4.0 * dt)); velocity.y = (-1.28 - global_position.y) * 5.0; fall_v = 0
	if w.length() > .3: yaw = atan2(w.x, w.z); vis.play("swim_fwd", .3)
	else: vis.play("swim_idle", .3)
	if World.inst.ground(global_position.x, global_position.z) > -1.15 or is_on_floor() and not water: st = "move"; global_position.y = maxf(global_position.y, World.inst.gh(global_position.x, global_position.z) + .05)
	elif Inp.just("jump"): velocity.y = 9.0; global_position.y = -.6; st = "air"; jumps = 1; t = 0; vis.play("jump_air")

# ---------------------------------------------------------------- actions
func _begin(state: String, anim: String, spd: float, d := 0.0) -> void:
	st = state; t = 0.0; ev.clear(); dur = d if d > 0.0 else vis.length(anim) / spd; vis.show_weapon(true); vis.play(anim, .08, spd, true); in_combat = maxf(in_combat, 4.0)
func _action(dt: float, on: bool) -> void:
	while ev.size() > 0 and t >= ev[0][0]: var e: Array = ev.pop_front(); e[1].call()
	velocity.y = -1.0 if on else velocity.y - 22.0 * dt; var h := lunge if lunge_t > 0.0 else Vector3.ZERO; velocity.x = lerpf(velocity.x, h.x, 1.0 - exp(-24.0 * dt)); velocity.z = lerpf(velocity.z, h.z, 1.0 - exp(-24.0 * dt))
	if st == "plunge":
		velocity.y = -34.0
		if on: _plunge_hit()
		return
	if st == "emote" and (Inp.move().length() > .3 or Inp.just("jump")): st = "move"
	if st == "attack" and t > dur * .72 and Inp.move().length() > .3: st = "move"
	if st == "dodge" and t > .34 and Inp.move().length() > .3: st = "move"; sprint = Inp.held("dodge") or Inp.touch
	if t >= dur: st = "move"; ev.clear(); sprint = false
func _face(m: Array) -> void:
	target = find_target(m[4] + 6.0 if m[4] < 14 else m[4]); lunge_t = 0.0
	if target:
		var to := target.global_position - global_position; to.y = 0; yaw = atan2(to.x, to.z); rotation.y = yaw; var gap: float = to.length() - target.rad - m[4] * .55
		var L = clampf(gap, 0.0, m[6] + 1.5) if m[6] > 0.0 else m[6]
		if absf(L) > .1: lunge = to.normalized() * L / .16; lunge_t = .16
	else:
		var mv := Inp.move(); if mv.length() > .2: var w := wish(mv); yaw = atan2(w.x, w.z); rotation.y = yaw
		elif m[4] >= 14: yaw = cam.yaw + PI; rotation.y = yaw
		lunge = fwd() * m[6] * .5 / .16; lunge_t = .16
func _swing(m: Array, state: String, el: String, mult := 1.0) -> void:
	_face(m); var real: float = vis.length(m[0]) / m[1]; var multi: bool = "combo" in m[0]; var hits := [real * .22, real * .42, real * .66] if multi else [m[2]]
	if multi and state == "attack": hits = [real * .22, real * .42]
	_begin(state, m[0], m[1], minf(real, hits[-1] + (.42 if state == "attack" else .6)))
	for i in hits.size():
		var hh: float = hits[i]; var last: bool = i == hits.size() - 1
		ev.append([maxf(.02, hh - .07), func(): _whoosh(m, el, i, state)]); ev.append([hh, func(): _hit(m, el, mult * m[3] / hits.size(), last, state)])
func _whoosh(m: Array, el: String, i: int, state: String) -> void:
	var w: String = DB.HEROES[me.id].w; Sfx.at("swing_h" if w in ["hammer", "halberd", "staff"] else "swing", global_position, -5.0)
	if m[4] >= 14: return
	var c: Color = DB.EL[el].c; var tr := Transform3D(Basis(Vector3.UP, rotation.y + PI), mid()); var tilt := [-.55, .5, -.12][(combo + i) % 3] as float
	Net.slash(me.id, m[4], tilt)
	Fx.slash(tr, c, m[4] * .92, clampf(m[5], 80, 330), .26 if state == "attack" else .34, tilt, (combo + i) % 2 == 1)
func _attack() -> void:
	var H: Dictionary = DB.HEROES[me.id]
	if combo_t < 0.0: combo = 0
	var m: Array = H.combo[combo % H.combo.size()]; _swing(m, "attack", H.el if counter > 0 else "fiz", 1.8 if counter > 0 else 1.0); if counter > 0: counter = 0
	combo = (combo + 1) % H.combo.size(); combo_t = dur + .7
func _heavy() -> void: var H: Dictionary = DB.HEROES[me.id]; combo = 0; _swing(H.heavy, "heavy", H.el); iframe = maxf(iframe, .1)
func _plunge() -> void:
	if World.inst and global_position.y - World.inst.ground(global_position.x, global_position.z) < 1.6 and st == "air" and velocity.y > 0: return
	_wings(false); _begin("plunge", "land_three_point", .5, 9.0); t = 0
func _plunge_hit() -> void:
	var c: String = DB.HEROES[me.id].el; Fx.element_burst(global_position, c, 4.5); cam.shake(.5); Sfx.at("slam", global_position); fall_v = 0; _hit(["", 1, 0, 1.6, 4.5, 360, 0, 30], c, 1.6, true, "heavy"); st = "recover"; t = 0; dur = .4; vis.play("land_three_point", .05, 2.4, true)
func _dodge() -> void:
	var mv := Inp.move(); dodges -= 1; dodge_r = 0.0; var back := mv.length() < .2; var w := -fwd() if back else wish(mv).normalized()
	if not back: yaw = atan2(w.x, w.z); rotation.y = yaw
	_begin("dodge", "dodge_back" if back else "roll", 1.7 if back else 2.6, .46); iframe = .30; lunge = w * 11.5; lunge_t = .27; Sfx.at("dodge", global_position, -4.0); Fx.burst(global_position + Vector3.UP * .2, Color(.7, .72, .75, .35), 8, 2.5, .8, .5, .4, false, "m")
func perfect(e: Node3D) -> void:
	counter = 1.6; me.en = minf(100, me.en + 12); me.cyc = minf(100, me.cyc + 18); dodges = 2; iframe = maxf(iframe, .6); Sfx.play("perfect"); Fx.ring(mid(), Color(.6, .85, 1), 5.0, .5); Fx.number(mid() + Vector3.UP, 0, Color(.7, .9, 1), true, "KUSURSUZ"); Game.inst.slowmo(.22, .55); cam.kick = -8.0
	if e and is_instance_valid(e): target = e
func _skill() -> void:
	var H: Dictionary = DB.HEROES[me.id]; var m: Array = H.skill; me.cd = m[8] * (1.0 - minf(.6, me.st.get("cdr", 0.0))); me.en = minf(100, me.en + 14); me.cyc = minf(100, me.cyc + 24); _swing(m, "skill", H.el); iframe = maxf(iframe, .25); Sfx.at("skill_" + H.el, global_position); Game.inst.callout(m[9], H.el)
	match me.id:
		"poyraz": buff.shield = 12.0; shield = me.mhp * .45; ev.append([.3, func(): Fx.element_burst(global_position, "ayaz", 6.0)])
		"defne": buff.regen = 8.0; heal(.18); ev.append([.3, func(): Fx.element_burst(global_position, "filiz", 7.0)])
		"kaan", "mira": ev.append([m[2], func(): Fx.element_burst(target.global_position if target and is_instance_valid(target) and me.id == "mira" else global_position, H.el, m[4] if m[4] < 14 else 5.0)])
	ev.sort_custom(func(a, b): return a[0] < b[0])
func _ult() -> void:
	var H: Dictionary = DB.HEROES[me.id]; var m: Array = H.ult; me.en = 0.0; var real: float = vis.length(m[0]) / m[1]; _face(m); lunge_t = 0; iframe = real + .4; _begin("ult", "power_up", 1.0, .95 + real); vis.play("power_up", .1, .85, true)
	_ult_cam = true; Sfx.play("ult"); Game.inst.ult_show(me.id, m[8]); var p := global_position + fwd() * 2.3 + fwd().cross(Vector3.UP) * .7 + Vector3.UP * 1.2; cam.set_cine(p, global_position + Vector3.UP * 1.42, 34.0); for e in get_tree().get_nodes_in_group("enemy"): e.visible = e.global_position.distance_to(p) > 3.4 + e.rad
	Game.inst.slowmo(.12, .9, true); Fx.element_burst(global_position, H.el, 4.0)
	ev.append([.62, func():
		for e in get_tree().get_nodes_in_group("enemy"): e.visible = true
		cam.set_cine(global_position - fwd() * 5.6 + Vector3.UP * 2.6 + fwd().cross(Vector3.UP) * 1.6, global_position + fwd() * 3.0 + Vector3.UP, 62.0, true); vis.play(m[0], .08, m[1], true)])
	var n := 4
	for i in n:
		var q: float = .72 + real * (.18 + .62 * i / (n - 1)); var last := i == n - 1
		ev.append([q, func():
			var tp: Vector3 = target.global_position if target and is_instance_valid(target) else global_position + fwd() * 3.0
			var ce: Vector3 = tp if m[4] >= 12 or last else global_position; Fx.slash(Transform3D(Basis(Vector3.UP, rotation.y + PI + i * 1.3), mid()), DB.EL[H.el].c, 5.5, 330, .3, [-.6, .5, .1, 0.0][i], i % 2 == 1); Fx.element_burst(ce, H.el, 9.0 if last else 5.0); cam.shake(.9 if last else .35); Sfx.at("slam" if last else "swing_h", ce); _hit_at(ce, m[4], m, H.el, m[3] / 6.0 * (3.0 if last else 1.0), last, "ult")
			if last and me.id == "defne": heal(.6)])
	ev.append([.75 + real * .85, func(): cam.end_cine()])
func _toggle_lock() -> void:
	if cam.lock and is_instance_valid(cam.lock): cam.lock = null
	else: cam.lock = find_target(34.0)
func use_heal() -> void:
	for it in ["ilac", "cay", "simit"]:
		if G.has(it): G.add(it, -1, false); heal({"ilac": .6, "cay": .3, "simit": .15}[it]); Sfx.play("heal"); Fx.burst(mid(), Color(.4, 1, .5), 30, 2.0, .16, .9, 2.0); Game.inst.note("%s kullanıldı  (kalan %d)" % [DB.ITEMS[it].n, G.count(it)]); return
	Game.inst.note("İyileştirici yok")

# ---------------------------------------------------------------- hits
func _hit(m: Array, el: String, mult: float, last: bool, kind: String) -> void:
	if m[4] >= 14.0: _shoot(m, el, mult, last, kind); return
	_hit_at(global_position, m[4], m, el, mult, last, kind)
func _hit_at(c: Vector3, r: float, m: Array, el: String, mult: float, last: bool, kind: String) -> void:
	var any := false
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.alive(): continue
		var to: Vector3 = e.global_position - c; var dy := absf(to.y); to.y = 0; var d: float = to.length() - e.rad
		if d > r + .35 or dy > 4.5 + e.rad: continue
		if m[5] < 330 and d > .6 and rad_to_deg(fwd().angle_to(to.normalized())) > m[5] * .5 + 12.0: continue
		deal(e, el, mult, m[7] * (1.0 if last else .5), kind); any = true
	if any:
		cam.shake(.16 if kind == "attack" else .34)
		if kind != "ult": Game.inst.hitstop(.045 if kind == "attack" else .09)
func _shoot(m: Array, el: String, mult: float, last: bool, kind: String) -> void:
	var from := vis.tip(combo % 2) if vis.weapons.size() > 0 else mid(); var to = from + fwd() * m[4]; var e: Node3D = target if target and is_instance_valid(target) and target.alive() else null
	if e: to = e.mid()
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(mid(), to, 1)); var blocked := false
	if r and r.position.distance_to(mid()) < mid().distance_to(to) - (e.rad + .5 if e else 0.0): to = r.position; blocked = true
	Fx.beam(from, to, DB.EL[el if el != "fiz" else "akim"].c, .035 if kind == "attack" else .09, .12); Fx.light(from, Color(1, .8, .5), 4.0, 5.0, .08); Sfx.at("shot" if DB.HEROES[me.id].w == "pistol" else "magic", from, -5.0); Fx.burst(to, DB.EL[el].c, 10, 4.0, .1, .3)
	if e and not blocked:
		deal(e, el, mult, m[7], kind)
		if m[5] >= 20 and kind != "attack":
			for o in get_tree().get_nodes_in_group("enemy"): if o != e and o.alive() and o.global_position.distance_to(to) < 5.0 + o.rad: deal(o, el, mult * .7, m[7] * .7, kind)
func deal(e: Node3D, el: String, mult: float, poise: float, kind: String) -> void:
	var s: Dictionary = me.st; var a: float = s.atk * mult * s.dmg * randf_range(.94, 1.06) * (1.25 if buff.atk > 0 else 1.0); var cr: bool = randf() < s.crit + (.5 if kind == "counter" else 0.0); if cr: a *= s.cd
	if e.broken(): a *= 1.55
	if e.el == el: a *= .65
	in_combat = 6.0; me.en = minf(100.0, me.en + {"attack": 2.6, "heavy": 6.0, "skill": 5.0}.get(kind, 0.0)); me.cyc = minf(100.0, me.cyc + {"attack": 5.0, "heavy": 12.0, "skill": 8.0, "ult": 4.0}.get(kind, 0.0)); chain += 1
	Fx.hit(e.mid() + (global_position - e.global_position).normalized() * e.rad * .7, el, kind != "attack"); Sfx.at("hit_h" if poise > 25 else "hit", e.global_position, -3.0)
	var rx := []
	if el != "fiz" and e.react_cd <= 0.0 and e.aura != "" and e.aura != el: rx = DB.react(e.aura, el)
	if rx.size(): e.react_cd = 1.0; e.aura = ""; reaction(e, rx, el)
	elif el != "fiz": e.set_aura(el)
	e.take(a, el, poise, cr, global_position)
func reaction(e: Node3D, rx: Array, el: String) -> void:
	var s: Dictionary = me.st; var a: float = s.atk * rx[1] * s.dmg; var p: Vector3 = e.global_position; Fx.number(e.mid() + Vector3.UP * .9, 0, DB.EL[el].c.lightened(.3), true, rx[0].to_upper()); Fx.element_burst(p, el, 5.5); Sfx.at("react", p); cam.shake(.4); me.en = minf(100, me.en + 8); Game.inst.stat("react", 1)
	match rx[2]:
		"aoe": for o in get_tree().get_nodes_in_group("enemy"): if o.alive() and o.global_position.distance_to(p) < 6.0 + o.rad: o.take(a, el, 45, false, global_position)
		"shred": e.take(a, el, 30, false, global_position); e.effect("shred", 8.0)
		"freeze": e.take(a, el, 20, false, global_position); e.effect("freeze", 2.4)
		"dot": e.take(a * .5, el, 20, false, global_position); e.effect("dot", 6.0, a * .22)
		"heal": e.take(a, el, 25, false, global_position); heal(.09)
func hurt(dmg: float, from: Vector3, kb := 5.0, raw := false, src: Node3D = null) -> void:
	if st in ["dead", "talk", "zip"] or god: return
	if st == "drive": if vehicle: vehicle.damage(dmg); return
	if iframe > 0.0 and not raw:
		if st == "dodge" and t < .32 and counter <= 0.0: perfect(src)
		return
	var a = dmg if raw else dmg * 120.0 / (120.0 + me.st.def)
	if shield > 0.0: var ab := minf(shield, a); shield -= ab; a -= ab; Fx.ring(mid(), DB.EL.ayaz.c, 1.6, .25)
	me.hp -= a; in_combat = 6.0; Game.inst.damaged(a); Fx.number(mid(), int(a), UiKit.RED); Sfx.at("hurt", global_position, -4.0); cam.shake(.3); var d := (global_position - from) * Vector3(1, 0, 1); me.en = minf(100, me.en + 3)
	if me.hp <= 0.0: _down(); return
	if st in ["ult", "skill"] or raw: return
	if a > me.mhp * .07 and st != "heavy": _begin("hurt", "hit_knockback" if a > me.mhp * .2 else "hit_chest", 1.0, .6 if a > me.mhp * .2 else .32); knock = d.normalized() * kb; lunge_t = 0
func _down() -> void:
	me.hp = 0.0; if cam.cine: cam.end_cine()
	for i in team.size(): if team[i].hp > 0.0: swap(i, true); return
	st = "dead"; dead_t = 3.2; vis.play("death_b", .1, 1.0, true); cam.lock = null; Sfx.play("down"); Game.inst.fallen()

# ---------------------------------------------------------------- swap: entry attack, assist parry, ring chain
func swap(i: int, forced := false) -> void:
	if i == cur or i >= team.size() or team[i].hp <= 0.0: return
	if not forced and (swap_cd > 0.0 or st in ["ult", "dead", "talk", "drive", "zip", "swim", "plunge"]): return
	var o: Dictionary = me; var ov: CharVisual = vis; swap_cd = .9; var pt: float = ov.anim.current_animation_position if ov.anim.is_playing() else 0.0; var air := st in ["air", "glide"]
	ov.visible = false; ov.talking = false; cur = i; vis.visible = true; _wings(false); if st == "glide": st = "air"
	var H: Dictionary = DB.HEROES[me.id]; Fx.burst(mid(), DB.EL[H.el].c, 26, 4.0, .14, .4, 0.0); Fx.ring(global_position, DB.EL[H.el].c, 2.0, .3); Sfx.play("swap", -4.0); swapped.emit(i); if air: vis.play("jump_air", 0.0); return
	if in_combat <= 0.0 and not forced: st = "move"; vis.play("idle_subtle", 0.0); vis.anim.advance(pt * 0.0); return
	iframe = maxf(iframe, .45); target = find_target(12.0)
	var par: Node3D = null
	for e in get_tree().get_nodes_in_group("enemy"): if e.alive() and e.parry_t > 0.0 and e.global_position.distance_to(global_position) < 7.0 + e.rad: par = e; break
	if par and not forced: # assist: the incoming hero answers the flash
		iframe = .9; par.take(me.st.atk * 1.8, H.el, 95, true, global_position); par.interrupt(); Fx.ring(mid(), Color(1, .85, .4), 6.0, .5); Fx.number(par.mid() + Vector3.UP, 0, UiKit.GOLD, true, "KARŞILAMA"); Sfx.play("parry"); Game.inst.slowmo(.18, .4); cam.shake(.6); me.en = minf(100, me.en + 15); Game.inst.stat("parry", 1)
	var rx := DB.react(DB.HEROES[o.id].el, H.el)
	if o.cyc >= 100.0 and rx.size() and target and not forced: # full cycle gauge + ring neighbour = guaranteed chain reaction
		o.cyc = 0.0; Game.inst.callout("ZİNCİR · " + rx[0], H.el); var c := target.global_position; Game.inst.stat("chain", 1)
		for e in get_tree().get_nodes_in_group("enemy"): if e.alive() and e.global_position.distance_to(c) < 8.0 + e.rad: reaction(e, rx, H.el); e.take(me.st.atk * 1.5, H.el, 60, false, global_position)
	if not forced: _swing(H.heavy, "heavy", H.el, .7)
	else: st = "move"

# ---------------------------------------------------------------- zipline
func start_zip(a: Vector3, b: Vector3) -> void: zip = [a, b]; zip_t = 0.0; st = "zip"; vis.show_weapon(false); vis.play("ledge_hang", .2); Sfx.at("zip", global_position)
func _zip(dt: float) -> void:
	var a: Vector3 = zip[0]; var b: Vector3 = zip[1]; var L := a.distance_to(b); zip_t += dt * 24.0 / L; var k := minf(zip_t, 1.0); var p := a.lerp(b, k) - Vector3.UP * (2.15 + sin(k * PI) * L * .02); global_position = p; yaw = atan2(b.x - a.x, b.z - a.z); rotation.y = lerp_angle(rotation.y, yaw, .2)
	if zip_t >= 1.0 or Inp.just("jump"): st = "air"; t = 0; jumps = 1; velocity = (b - a).normalized() * 6.0 + Vector3.UP * 5.0; vis.play("jump_air", .2)
