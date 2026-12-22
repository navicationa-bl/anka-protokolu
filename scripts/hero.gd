class_name Hero extends CharacterBody3D
## The local player: a team of up to four characters sharing one body.
signal swapped(i: int)
var team: Array = [] # {id, vis, hp, mhp, en, cyc, cd, st}
var cur := 0; var st := "move"; var t := 0.0; var dur := 0.0; var ev: Array = []; var combo := 0; var combo_t := 0.0; var buf := ""; var buf_t := 0.0; var hold_t := 0.0
var cam: CamRig; var target: Node3D; var yaw := 0.0; var iframe := 0.0; var dodge_cd := 0.0; var dodges := 2; var dodge_r := 0.0; var swap_cd := 0.0; var sprint := false; var jumps := 0; var air_t := 0.0; var fall_v := 0.0; var in_combat := 0.0
var counter := 0.0; var lunge := Vector3.ZERO; var lunge_t := 0.0; var buff := {"atk": 0.0, "shield": 0.0, "regen": 0.0}; var shield := 0.0; var vehicle: Node3D; var zip: Array = []; var zip_t := 0.0; var stam := 100.0; var stepd := 0.0; var knock := Vector3.ZERO; var god := false; var wings: Node3D; var dead_t := 0.0; var chain := 0
var can := 0.0; var mv_t := 0.0; var hs := 0.0; var air_n := 0; var key := "a"; var _lean := Vector2.ZERO; var _pyaw := 0.0; var _pspd := 0.0; var gh_n := 0; var gh_t := 0.0; var assist := 0.0
const GRAV := 30.0; const RUN := 6.1; const SPRINT := 10.2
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
	if hs > 0.0: # contact pause: only the fighters stop, camera and effects keep moving
		hs -= dt; if st not in ["dead", "drive", "zip", "talk"]: _controls(false)
		if hs > 0.0: return
	_timers(dt); _ghosts(dt)
	if st == "drive": return
	if st == "zip": _zip(dt); return
	if st == "dead":
		dead_t -= dt; velocity.y -= GRAV * dt; velocity.x = 0; velocity.z = 0; move_and_slide()
		if dead_t < 0.0: Game.inst.respawn()
		return
	_controls(); var mv := Inp.move(); var on := is_on_floor(); var water := global_position.y < -.75 and World.inst and World.inst.ground(global_position.x, global_position.z) < -1.0
	if water and st in ["move", "air", "glide"]: st = "swim"; vis.show_weapon(false); Fx.burst(global_position + Vector3.UP, Color(.8, .9, 1, .5), 20, 4.0, .3, .5, -9.0, false); Sfx.at("splash", global_position)
	match st:
		"move": _move(mv, dt, on)
		"air": _air(mv, dt, on)
		"glide": _glide(mv, dt, on)
		"swim": _swim(mv, dt, water)
		"talk": velocity.x = 0; velocity.z = 0; velocity.y -= GRAV * dt
		_: _action(dt, on)
	velocity += knock; move_and_slide(); velocity -= knock; knock = knock.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * dt))
	for e in get_tree().get_nodes_in_group("enemy"): # soft separation keeps fighters from overlapping
		if e.alive():
			var d: Vector3 = global_position - e.global_position; d.y = 0.0; var m: float = e.rad + .38; var L := d.length()
			if L < m and L > .01 and absf(e.global_position.y - global_position.y) < 2.5 and st != "dodge": global_position += d / L * (m - L) * .4
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-22.0 * dt))
	if global_position.y < -60.0 or World.inst and global_position.y < World.inst.gh(global_position.x, global_position.z) - 6.0 and not World.inst.ote_env and absf(global_position.x) < 1500: global_position.y = World.inst.ground(global_position.x, global_position.z) + 1.0; velocity = Vector3.ZERO
	RenderingServer.global_shader_parameter_set("player_pos", global_position)

func _timers(dt: float) -> void:
	t += dt; iframe -= dt; swap_cd -= dt; combo_t -= dt; counter -= dt; assist -= dt; in_combat -= dt; lunge_t -= dt; dodge_r += dt
	if dodge_r > .75 and dodges < 2: dodges += 1; dodge_r = 0.0
	for k in buff: buff[k] = maxf(0.0, buff[k] - dt)
	if buff.shield <= 0.0: shield = 0.0
	if buff.regen > 0.0: heal(.022 * dt)
	for m in team: m.cd = maxf(0.0, m.cd - dt)
	if _ult_cam and st != "ult": # whatever interrupted the finisher, give the camera back
		_ult_cam = false; Fx.hold.focus = 0.0; Fx.hold.lines = 0.0
		if cam.cine and st != "talk" and not Game.inst.fac.mode: cam.end_cine()
	stam = minf(100.0, stam + dt * (22.0 if not (sprint and st == "move") else 0.0))
	if in_combat < -6.0 and not in_combat < -900: heal(.01 * dt)
	if in_combat <= 0.0 and in_combat > -.05: chain = 0

var _ult_cam := false
func _process(dt: float) -> void: # body language: lean into turns and acceleration
	if not visible or vis == null or dt <= 0.0: return
	var w := wrapf(rotation.y - _pyaw, -PI, PI) / dt; _pyaw = rotation.y; var v := Vector2(velocity.x, velocity.z).length(); var ac := (v - _pspd) / dt; _pspd = v; var mv := st in ["move", "glide"]
	var L := Vector2(clampf(ac * .010, -.16, .20) + (.10 if sprint and v > 7.0 else 0.0), clampf(-w * .045 * clampf(v / 6.0, 0, 1.4), -.30, .30)) if mv else Vector2(.16, 0) if st == "dodge" and t < .2 else Vector2.ZERO
	_lean = _lean.lerp(L, 1.0 - exp(-11.0 * dt)); vis.rotation = Vector3(_lean.x, 0, _lean.y)
	if sprint and st == "move" and v > 8.0: Fx.pulse("lines", .28)
func _ghosts(dt: float) -> void:
	if gh_n <= 0: return
	gh_t -= dt
	if gh_t <= 0.0: gh_n -= 1; gh_t = .045; Fx.ghost(vis, DB.EL[DB.HEROES[me.id].el].c, .30)
func _controls(tick := true) -> void:
	if Inp.blocked: return
	for i in team.size(): if Inp.just("swap%d" % (i + 1)): swap(i)
	if Inp.just("lock"): _toggle_lock()
	if Inp.just("heal"): use_heal()
	if tick: buf_t -= get_physics_process_delta_time()
	if Inp.just("attack"): buf = "attack"; buf_t = .38; hold_t = 0.0
	if Inp.held("attack"):
		hold_t += get_physics_process_delta_time()
		if hold_t > .30 and st in ["move", "attack"] and hold_t < 90.0 and (st == "move" or t >= can): hold_t = 99.0; buf = "heavy"; buf_t = .5
	if Inp.just("skill"): buf = "skill"; buf_t = .4
	if Inp.just("ult"): buf = "ult"; buf_t = .4
	if Inp.just("dodge"): buf = "dodge"; buf_t = .25
	if Inp.just("jump"): buf = "jump"; buf_t = .2
	if buf_t > 0.0: _try_buf()
func _try_buf() -> void:
	var acting := st in ["attack", "heavy", "skill", "recover", "airatk"]; var free := st == "move" or acting and t >= can or st == "hurt" and t > .14; var ground := is_on_floor() or st == "airatk"
	match buf:
		"dodge": if (st in ["move", "attack", "heavy", "skill", "hurt", "recover", "airatk", "air", "glide"] or st == "dodge" and t > .16) and dodges > 0: buf = ""; _dodge()
		"jump": if (free or st == "dodge" and t > .14) and is_on_floor(): buf = ""; _jump()
		"attack":
			if st == "air" or st == "airatk" and t >= can: buf = ""; _air_attack()
			elif st == "glide": buf = ""; _plunge()
			elif (free or st == "dodge" and t > .12) and is_on_floor(): buf = ""; _attack()
		"heavy": if free and is_on_floor(): buf = ""; _heavy()
		"skill": if (free or st in ["attack", "dodge", "heavy", "airatk", "recover"]) and me.cd <= 0.0 and ground: buf = ""; _skill()
		"ult": if (free or st in ["attack", "dodge", "heavy", "skill", "airatk", "recover"]) and me.en >= 100.0 and ground: buf = ""; _ult()

# ---------------------------------------------------------------- locomotion
func _move(mv: Vector2, dt: float, on: bool) -> void:
	if not on:
		air_t += dt; velocity.y -= GRAV * dt
		if air_t > .12: st = "air"; jumps = maxi(jumps, 1); vis.play("jump_air", .18); return
	else: air_t = 0.0; jumps = 0; air_n = 0; fall_v = 0.0; velocity.y = -1.0
	var w := wish(mv); var spd := 0.0
	if w.length() > .08:
		yaw = atan2(w.x, w.z); var was := sprint; sprint = (Inp.held("dodge") or sprint and Inp.touch) and stam > 1.0
		if sprint and not was: Fx.ps("dust", [Color(.12, .11, .10), Color(.42, .40, .38), Color(.7, .68, .64)], global_position + Vector3.UP * .2, .5, -fwd() + Vector3.UP * .4, 40.0, .6)
		spd = SPRINT if sprint else RUN if w.length() > .55 else 2.1
		if sprint: stam -= dt * (0.0 if in_combat < 0.0 else 7.0)
	else: sprint = false
	var hv := Vector3(velocity.x, 0, velocity.z); hv = hv.lerp(w.normalized() * spd if spd > 0 else Vector3.ZERO, 1.0 - exp(-(19.0 if spd > 0 else 26.0) * dt)); velocity.x = hv.x; velocity.z = hv.z; var v := hv.length()
	if v > 7.6: vis.play("run_anime", .14, v / 6.6)
	elif v > 2.9: vis.play("run_female" if fem() else "jog", .14, v / (4.3 if fem() else 4.5))
	elif v > .35: vis.play("walk", .16, v / 1.45)
	else: vis.play("fighting_idle" if in_combat > 0.0 and me.st and DB.HEROES[me.id].w == "claw" else "idle_sword" if in_combat > 0.0 and DB.HEROES[me.id].w != "pistol" else "pistol_idle" if in_combat > 0.0 else "idle_subtle", .2)
	vis.show_weapon(in_combat > 0.0)
	stepd += v * dt
	if stepd > (2.9 if v > 7.6 else 1.9 if v > 2.6 else .8): stepd = 0.0; Sfx.at("step_" + Game.inst.surface(global_position), global_position, -14.0 if v < 7 else -10.0); if v > 7.6: Fx.ps("step", [Color(.12, .11, .10), Color(.40, .38, .36), Color(.7, .68, .64)], global_position + Vector3.UP * .08)
func fem() -> bool: return me.id in ["mira", "selin", "defne", "idil"] or me.id == "deniz" and not G.model("deniz").ends_with("_m")
func _jump() -> void:
	velocity.y = 10.6; st = "air"; jumps = 1; air_t = .2; t = 0; vis.play("jump_air", .06); Sfx.at("jump", global_position, -8.0); Fx.ps("step", [Color(.12, .11, .10), Color(.42, .40, .38), Color(.7, .68, .64)], global_position + Vector3.UP * .1, 1.4)
func _air(mv: Vector2, dt: float, on: bool) -> void:
	velocity.y = maxf(velocity.y - GRAV * dt * (.82 if absf(velocity.y) < 2.0 else 1.0), -48.0); fall_v = minf(fall_v, velocity.y); var w := wish(mv) * (8.8 if sprint else 6.6); velocity.x = lerpf(velocity.x, w.x, 1.0 - exp(-6.5 * dt)); velocity.z = lerpf(velocity.z, w.z, 1.0 - exp(-6.5 * dt))
	if w.length() > .5: yaw = atan2(w.x, w.z)
	if Inp.just("jump"):
		if jumps < 2: jumps = 2; velocity.y = 10.4; Fx.ps("ringb", Fx.PAL[DB.HEROES[me.id].el], global_position + Vector3.UP * .2, 1.4); Fx.ring(global_position, DB.EL[DB.HEROES[me.id].el].c, 1.8, .3); Sfx.at("jump2", global_position, -6.0); vis.play("ninjajump_idle", .06, 1.7)
		else: st = "glide"; velocity.y = maxf(velocity.y, -3.0); _wings(true); Sfx.at("wings", global_position, -4.0); vis.play("glide", .15)
	if on and t > .1: _land()
func _land() -> void:
	_wings(false); st = "move"; air_t = 0.0; Sfx.at("land", global_position, -8.0 if fall_v > -16 else 0.0); if fall_v < -9.0: Fx.ps("dust", [Color(.12, .11, .10), Color(.42, .40, .38), Color(.7, .68, .64)], global_position + Vector3.UP * .1, .5 if fall_v > -18.0 else 1.0, Vector3.ZERO, -1.0, .6)
	if fall_v < -31.0: hurt((-fall_v - 28.0) * me.mhp * .013, global_position, 0.0, true); cam.shake(.5)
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
	elif Inp.just("jump"): velocity.y = 10.8; global_position.y = -.6; st = "air"; jumps = 1; t = 0; vis.play("jump_air")

# ---------------------------------------------------------------- actions
func _begin(state: String, d: float, cancel := 0.0, walk := 0.0) -> void:
	st = state; t = 0.0; ev.clear(); dur = d; can = cancel if cancel > 0.0 else d; mv_t = walk if walk > 0.0 else d; vis.show_weapon(true); in_combat = maxf(in_combat, 4.0)
func _action(dt: float, on: bool) -> void:
	while ev.size() > 0 and t >= ev[0][0]: var e: Array = ev.pop_front(); e[1].call(); if hs > 0.0: break
	var float_ := st == "airatk" or st == "dodge" and not on
	velocity.y = -1.0 if on else 0.0 if float_ and t < .22 else velocity.y - GRAV * dt * (.35 if float_ else 1.0); var h := lunge if lunge_t > 0.0 else Vector3.ZERO; var q := 60.0 if lunge_t > 0.0 else 16.0; velocity.x = lerpf(velocity.x, h.x, 1.0 - exp(-q * dt)); velocity.z = lerpf(velocity.z, h.z, 1.0 - exp(-q * dt))
	if st == "plunge":
		velocity.y = -46.0; velocity.x = 0; velocity.z = 0
		if on: _plunge_hit()
		return
	var mv := Inp.move()
	if st == "emote" and (mv.length() > .3 or Inp.just("jump")): st = "move"
	if st in ["attack", "heavy", "skill", "recover"] and t > mv_t and mv.length() > .3: st = "move"; ev.clear()
	if st == "airatk" and (t >= dur or on and t > .1): st = "air" if not on else "move"; ev.clear(); air_t = .2; if st == "air": vis.play("jump_air", .15)
	if st == "dodge" and t > .2 and (mv.length() > .3 or not on): _end_dodge(mv, on)
	if t >= dur and st not in ["move", "air"]: st = "move" if on else "air"; ev.clear(); sprint = false
func _end_dodge(mv: Vector2, on: bool) -> void:
	st = "move" if on else "air"; sprint = Inp.held("dodge") or Inp.touch; ev.clear()
	if on: velocity = wish(mv) * (SPRINT if sprint else RUN)
	else: vis.play("jump_air", .15)
func _face(m: Array) -> void:
	target = find_target(m[4] + 7.0 if m[4] < 14 else m[4]); lunge_t = 0.0; assist = 1.2; var tm := maxf(.05, m[2])
	if target:
		var to := target.global_position - global_position; to.y = 0; yaw = atan2(to.x, to.z); rotation.y = yaw; var gap: float = to.length() - target.rad - minf(1.5, m[4] * .42)
		var L = clampf(gap, 0.0, m[6] + 3.0) if m[6] > 0.0 else m[6]
		if absf(L) > .08: lunge_t = clampf(absf(L) / 30.0, .045, maxf(tm, .06)); lunge = to.normalized() * L / lunge_t
	else:
		var mv := Inp.move(); if mv.length() > .2: var w := wish(mv); yaw = atan2(w.x, w.z); rotation.y = yaw
		elif m[4] >= 14: yaw = cam.yaw + PI; rotation.y = yaw
		lunge_t = clampf(absf(m[6]) * .6 / 26.0, .04, .16); lunge = fwd() * m[6] * .6 / lunge_t
## One move: snap to the target, warp the clip so contact lands on time, open the cancel window right after it.
func _swing(m: Array, state: String, el: String, mult := 1.0) -> void:
	_face(m); key = m[0]; var hh: float = m[2]; _begin(state, m[1], hh + (.10 if state == "attack" else .20), hh + (.17 if state == "attack" else .30)); vis.strike(DB.STRIKE[key], hh, m[1]); Net.slash(me.id, key, hh)
	ev.append([maxf(.0, hh - .05), func(): _whoosh(m, el, state)]); ev.append([hh, func(): _hit(m, el, mult * m[3], true, state)])
func _basis() -> Basis: return Basis(Vector3.UP, rotation.y)
func _whoosh(m: Array, el: String, state: String) -> void:
	var w: String = DB.HEROES[me.id].w; var S: Array = DB.STRIKE[m[0]]; var heavy: bool = state != "attack" or combo == 0; Sfx.at("swing_h" if heavy or w in ["hammer", "halberd"] else "swing", global_position, -5.0)
	if m[4] < 14.0: Fx_strike(global_position, _basis(), m[0], DB.HEROES[me.id].el, m[4], heavy)
static func Fx_strike(p: Vector3, b: Basis, k: String, el: String, r: float, heavy: bool) -> void:
	var S: Array = DB.STRIKE[k]; var c: Color = DB.EL[el].c; var o := p + Vector3.UP * 1.12 + b.z * .35
	if (S[4] as Vector3).length() > .5: Fx.sweep(o, b * (S[4] as Vector3), b * ((S[5] as Vector3) * .55 + Vector3(0, 0, .62)), c, r * (1.0 if heavy else .86), 250.0 if heavy else 200.0, .40 if heavy else .30, heavy)
	elif k == "st": Fx.thrust(o, b.z, c, r, .62 if heavy else .42, .28 if heavy else .22)
func _attack() -> void:
	var H: Dictionary = DB.HEROES[me.id]
	if combo_t < 0.0: combo = 0
	var ix: int = combo % H.combo.size(); var m: Array = H.combo[ix]; var big := counter > 0.0; var fin: bool = ix == H.combo.size() - 1; combo = 0 if fin else ix + 1
	_swing(m, "attack", H.el if big or fin or H.w in ["pistol", "staff"] else "fiz", 1.8 if big else 1.0); combo_t = dur + .8
	if big: counter = 0; gh_n = 3; gh_t = 0.0
func _heavy() -> void: var H: Dictionary = DB.HEROES[me.id]; combo = 0; combo_t = 0.0; _swing(H.heavy, "heavy", H.el); iframe = maxf(iframe, .18); gh_n = 2; gh_t = .02
func _air_attack() -> void: # three floating cuts, then the dive
	if air_n >= 3: _plunge(); return
	var H: Dictionary = DB.HEROES[me.id]; var k: String = ["a", "b", "c"][air_n]; air_n += 1; var m := [k, .40 if air_n < 3 else .52, .09 if air_n < 3 else .15, .5 if air_n < 3 else .9, 3.8, 260, 2.6, 9 if air_n < 3 else 18]
	combo = air_n % 3; _swing(m, "airatk", H.el, 1.0); velocity.y = 0.0; iframe = maxf(iframe, .08)
func _plunge() -> void:
	if World.inst and global_position.y - World.inst.ground(global_position.x, global_position.z) < 1.4 and st == "air" and velocity.y > 0: return
	_wings(false); _begin("plunge", 9.0); vis.play("land_three_point", .06, .5, true); gh_n = 4; gh_t = 0.0; Fx.pulse("lines", .8)
func _plunge_hit() -> void:
	var c: String = DB.HEROES[me.id].el; Fx.element_burst(global_position, c, 5.0); cam.shake(.6); cam.punch(Vector3.DOWN, .35); Fx.pulse("blur", .5); Sfx.at("slam", global_position); fall_v = 0; air_n = 0; _hit(["", 1, 0, 1.6, 5.0, 360, 0, 34], c, 1.8, true, "heavy"); _begin("recover", .36, .10, .14); vis.play("land_three_point", .03, 2.8, true)
func _dodge() -> void:
	var mv := Inp.move(); var on := is_on_floor(); dodges -= 1; dodge_r = 0.0; var back := mv.length() < .2; var w := -fwd() if back else wish(mv).normalized()
	if not back: yaw = atan2(w.x, w.z); rotation.y = yaw
	_wings(false); _begin("dodge", .34, .16, .2); vis.strike(["dodge_back", .10, .30, .72] if back else ["dodge_left", .10, .26, .62], .07, .36, .03); iframe = .30; lunge = w * (20.0 if not back else 16.0); lunge_t = .16; hs = 0.0
	Sfx.at("dodge", global_position, -4.0); gh_n = 4; gh_t = .0; Fx.pulse("blur", .32); Fx.pulse("lines", .5); cam.kick = 5.0
	if on: Fx.ps("dust", [Color(.12, .11, .10), Color(.45, .43, .41), Color(.75, .72, .68)], global_position + Vector3.UP * .15, .7, -w + Vector3.UP * .3, 45.0, .8)
	else: Fx.ps("ringb", Fx.PAL[DB.HEROES[me.id].el], mid(), 1.6)
func perfect(e: Node3D) -> void: # the world slows down, the hero does not
	counter = 2.0; me.en = minf(100, me.en + 12); me.cyc = minf(100, me.cyc + 18); dodges = 2; iframe = maxf(iframe, .7); Sfx.play("perfect"); Fx.ring(mid(), Color(.42, .82, 1), 6.0, .6); Fx.ps("ringb", Fx.PAL.ayaz, mid(), 4.0); Fx.number(mid() + Vector3.UP, 0, DB.EL.ayaz.c, true, "KUSURSUZ"); Enemy.slow(1.3); cam.kick = -9.0; Fx.pulse("split", 1.0); gh_n = 6; gh_t = 0.0
	if e and is_instance_valid(e): target = e
## Adds one timed strike to the running move: pose, sweep and damage. `where` overrides the damage centre (Callable -> Vector3).
func _beat(at: float, k: String, th: float, d: float, el: String, mult: float, r: float, arc: float, poise: float, last := false, where: Variant = null) -> void:
	ev.append([at, func(): vis.strike(DB.STRIKE[k], th, d); gh_n = maxi(gh_n, 1)]); ev.append([at + maxf(0.0, th - .04), func(): Fx_strike(global_position, _basis(), k, el, r, last); Sfx.at("swing_h" if last else "swing", global_position, -5.0)])
	ev.append([at + th, func(): key = k; _hit_at(where.call() if where is Callable else global_position, r, ["", 0, 0, mult, r, arc, 0, poise], el, mult, last, "skill")])
func _tp() -> Vector3: return target.global_position if target and is_instance_valid(target) else global_position + fwd() * 3.2
## Three blades crossing on one point.
func _cross(c: Vector3, el: String, r: float, n := 3) -> void:
	var a0 := randf() * PI; var v := (cam.global_position - c).normalized(); for i in n: var a := a0 + PI * i / n; var x := v.cross(Vector3.UP).normalized(); var y := x.cross(v); var d := x * cos(a) + y * sin(a); Fx.sweep(c - d.cross(v) * r * .55, v, d.cross(v), DB.EL[el].c, r, 160.0, .30, i == n - 1); Fx.ribbon(c - d * r * 1.2, c + d * r * 1.2, Fx.PAL[el], .16, .2, false, i * .03)
func _skill() -> void:
	var H: Dictionary = DB.HEROES[me.id]; var m: Array = H.skill; var el: String = H.el; me.cd = m[8] * (1.0 - minf(.6, me.st.get("cdr", 0.0))); me.en = minf(100, me.en + 14); me.cyc = minf(100, me.cyc + 24)
	_face(m); _begin("skill", m[1], m[1] * .62, m[1] * .72); iframe = maxf(iframe, .35); Sfx.at("skill_" + el, global_position); Game.inst.callout(m[9], el); gh_n = 4; gh_t = 0.0; cam.kick = -6.0; Fx.pulse("lines", .5); Net.slash(me.id, m[0], m[2]); var c: Color = DB.EL[el].c; var M: float = m[3]
	match me.id:
		"deniz": # dash through, the cuts open a heartbeat later
			if target: lunge = (_tp() - global_position) * Vector3(1, 0, 1); lunge = lunge.normalized() * (lunge.length() + 2.6) / .13; lunge_t = .13
			_beat(0.0, "s", .10, .44, el, M * .25, 5.0, 360, 14); ev.append([.02, func(): Fx.ribbon(global_position + Vector3.UP, global_position + Vector3.UP + fwd() * 7.0, Fx.PAL[el], .5, .4)])
			for i in 3: ev.append([.26 + i * .07, func(): _cross(_tp() + Vector3.UP, el, 3.2, 1); _hit_at(_tp(), 3.4, m, el, M * .15, false, "skill")])
			ev.append([.52, func(): Fx.element_burst(_tp(), el, 5.0); _hit_at(_tp(), 4.2, m, el, M * .30, true, "skill")])
		"mira":
			vis.strike(DB.STRIKE.bk, .12, .6); lunge = -fwd() * 26.0; lunge_t = .18
			for i in 5: ev.append([.12 + i * .075, func(): var p := _tp() + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)); Fx.bolt(vis.tip(i % 2), p + Vector3.UP, Fx.PAL[el], .16, .12); Fx.bolt(p + Vector3.UP * 11.0, p, Fx.PAL[el], .6, .2); Fx.ps("akim", Fx.PAL[el], p + Vector3.UP * .6, .7); Sfx.at("shot", global_position, -6.0); _hit_at(p, 3.2, m, el, M * .13, false, "skill")])
			ev.append([.55, func(): Fx.element_burst(_tp(), el, 5.0); _hit_at(_tp(), 4.6, m, el, M * .35, true, "skill")])
		"kaan":
			_beat(0.0, "to", m[2], m[1], el, M * .5, 4.6, 360, 40, true); ev.append([m[2], func(): Fx.element_burst(global_position + fwd() * 1.6, el, 5.5); cam.punch(Vector3.DOWN, .4)])
			for i in 4: ev.append([m[2] + .06 + i * .07, func(): var p := global_position + fwd() * (3.6 + i * 2.2); Fx.mark(p, c, 2, 1.8, 1.4); Fx.ps("kor", Fx.PAL[el], p + Vector3.UP * .4, 2.0, Vector3.UP, 25.0); Fx.ps("embers", Fx.PAL[el], p, 1.0); _hit_at(p, 2.6, m, el, M * .125, i == 3, "skill")])
		"selin": # vanishes in ink, reappears behind the target
			ev.append([.05, func():
				Fx.element_burst(global_position, el, 3.4)
				if target and is_instance_valid(target): var d := (_tp() - global_position) * Vector3(1, 0, 1); var q: Vector3 = _tp() + d.normalized() * (float(target.rad) + 1.3); if not _blocked(_tp(), q): global_position = q; reset_physics_interpolation(); yaw = atan2(-d.x, -d.z); rotation.y = yaw
				Fx.ps("bosluk", Fx.PAL[el], mid(), 1.4)])
			_beat(.08, "a", .06, .24, el, M * .18, 3.6, 200, 7); _beat(.20, "a_m", .06, .24, el, M * .18, 3.6, 200, 7); _beat(.32, "c_m", .12, .5, el, M * .64, 4.6, 360, 22, true); ev.append([.44, func(): _cross(_tp() + Vector3.UP, el, 3.6, 3); Fx.element_burst(_tp(), el, 4.4)])
		"poyraz":
			buff.shield = 12.0; shield = me.mhp * .45; vis.strike(DB.STRIKE.df, .14, .6); ev.append([.14, func(): Fx.element_burst(global_position, el, 7.0); Fx.mark(global_position, c, 1, 6.0, 1.6); _hit_at(global_position, m[4], m, el, M, true, "skill"); cam.punch(Vector3.DOWN, .3)])
		"defne":
			buff.regen = 8.0; heal(.18); vis.strike(DB.STRIKE.bl, .16, .62); ev.append([.10, func(): Fx.mark(global_position, c, 1, 7.0, 2.6)])
			for i in 3: ev.append([.16 + i * .14, func(): Fx.element_burst(global_position, el, 3.4 + i * 2.0); _hit_at(global_position, 4.0 + i * 1.6, m, el, M / 3.0, i == 2, "skill")])
		"teo":
			for i in 5: _beat(i * .095, "st" if i % 2 == 0 else "o", .05, .2, el, M * .12, 5.2, 60, 5)
			_beat(.50, "o", .10, .4, el, M * .40, 6.0, 90, 16, true); ev.append([.60, func(): Fx.thrust(mid(), fwd(), c, 7.0, 1.0, .34); Fx.element_burst(_tp(), el, 4.0)])
		"idil":
			for i in 3: ev.append([i * .13, func(): var d := (_tp() - global_position) * Vector3(1, 0, 1); var s := d.cross(Vector3.UP).normalized() * (1.0 if i % 2 == 0 else -1.0); lunge = (d + s * 2.0 + d.normalized() * 1.6) / .10; lunge = lunge.limit_length(60.0); lunge_t = .10; yaw = atan2(d.x, d.z); rotation.y = yaw; gh_n = 3; gh_t = 0.0; Fx.ps("mist", Fx.PAL[el], global_position + Vector3.UP * .5, .7)]); _beat(i * .13 + .02, ["k", "k_m", "ks"][i], .08, .26, el, M * (.24 if i < 2 else .52), 4.6, 300, 10 if i < 2 else 16, i == 2)
			ev.append([.40, func(): Fx.element_burst(_tp(), el, 4.6)])
	ev.sort_custom(func(a, b): return a[0] < b[0])
func _blocked(a: Vector3, b: Vector3) -> bool: # a wall, or no floor, at the landing point
	var s := get_world_3d().direct_space_state; var up := Vector3.UP * .9; if s.intersect_ray(PhysicsRayQueryParameters3D.create(a + up, b + up, 1)): return true
	return s.intersect_ray(PhysicsRayQueryParameters3D.create(b + up, b - Vector3.UP * 1.6, 1)).is_empty()
func _ult() -> void:
	var H: Dictionary = DB.HEROES[me.id]; var m: Array = H.ult; var el: String = H.el; var c: Color = DB.EL[el].c; me.en = 0.0; _face(["", 1, .1, 1, 16.0, 360, 0.0, 0]); lunge_t = 0.0; var I := .82; var N := 8; var step := .10; var T := I + N * step + .22; var far: bool = H.w in ["pistol", "staff"]
	_begin("ult", T + .55); iframe = T + .9; vis.play("power_up", .06, .82, true); _ult_cam = true; Sfx.play("ult"); Game.inst.ult_show(me.id, m[8]); Fx.tint = Fx.PAL[el][1]; Fx.hold.focus = .92; Fx.pulse("flash", .5); Fx.pulse("lines", 1.0); Enemy.slow(T + .1, 0.0); Fx.mark(global_position, c, 1, 4.2, 1.7); Fx.ps("motes", Fx.PAL[el], global_position + Vector3.UP, 2.0, Vector3.UP, 40.0, 2.0); Net.slash(me.id, "c", .2)
	var p := global_position + fwd() * 2.1 + fwd().cross(Vector3.UP) * .75 + Vector3.UP * .80; cam.set_cine(p, global_position + Vector3.UP * 1.08, 40.0); for e in get_tree().get_nodes_in_group("enemy"): e.visible = e.global_position.distance_to(p) > 3.4 + e.rad
	var home := global_position; var hy := yaw; var o := _tp(); if not (target and is_instance_valid(target)): o = global_position + fwd() * 3.4
	ev.append([.40, func(): Fx.element_burst(global_position, el, 4.4); cam.set_cine(p + fwd() * .4, global_position + Vector3.UP * 1.12, 34.0, true)])
	ev.append([I, func():
		for e in get_tree().get_nodes_in_group("enemy"): e.visible = true
		Fx.pulse("flash", .7); Fx.pulse("blur", .8); Fx.hold.lines = .55; var s := fwd().cross(Vector3.UP); var q := o - fwd() * 6.4 + s * 2.6 + Vector3.UP * 2.7; cam.set_cine(q if not _blocked_ray(o + Vector3.UP * 1.4, q) else home + Vector3.UP * 3.0 - fwd() * 3.0, o + Vector3.UP * 1.1, 58.0)])
	var ks := (H.combo as Array).map(func(z): return z[0])
	for i in N:
		var q: float = I + .04 + i * step; var k: String = ks[i % ks.size()]
		ev.append([q, func():
			var a := hy + PI + i * 2.4; var d := Vector3(sin(a), 0, cos(a)); var w := o + d * 2.1
			if not far and not _blocked(o, w): Fx.ghost(vis, c, .5); global_position = w; reset_physics_interpolation(); yaw = atan2(-d.x, -d.z); rotation.y = yaw
			vis.strike(DB.STRIKE[k], .05, .2, .02); Sfx.at("swing_h", o, -4.0)
			if far:
				var z := o + Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * minf(3.6, i * .7); Fx.element_burst(z, el, 3.6)
				if el == "akim": Fx.bolt(z + Vector3.UP * 14.0, z, Fx.PAL[el], .8, .22)
				else: Fx.ribbon(z, z + Vector3.UP * 9.0, Fx.PAL[el], .8, .3, true)
			else: _cross(o + Vector3.UP * 1.2, el, 3.6 + i * .25, 1); Fx.sweep(o + Vector3.UP * 1.2, Vector3(sin(i * 1.7) * .5, 1, cos(i * 1.7) * .5), -d, c, 4.2, 300.0, .32, i % 3 == 2)
			_hit_at(o, m[4], m, el, m[3] * .5 / N, false, "ult"); cam.shake(.28); Fx.pulse("split", .5)])
	ev.append([T - .16, func():
		var d := (home - o) * Vector3(1, 0, 1); d = d.normalized() if d.length() > .3 else -fwd(); var w := o + d * 4.2
		if not far and not _blocked(o, w): Fx.ghost(vis, c, .5); global_position = w; reset_physics_interpolation()
		yaw = atan2(-d.x, -d.z); rotation.y = yaw; Fx.hold.lines = 0.0; vis.strike(DB.STRIKE["c" if not far else "bl"], .16, .62, .03)])
	ev.append([T, func():
		Fx.hold.focus = 0.0; Fx.pulse("flash", 1.0); Fx.pulse("blur", 1.0); Fx.pulse("split", 1.0); _cross(o + Vector3.UP * 1.2, el, 6.5, 3); Fx.element_burst(o, el, 9.0); Fx.mark(o, c, 2, 7.0, 2.6); 
		for i in 6:
			var a := i * TAU / 6.0; var z := o + Vector3(sin(a), 0, cos(a)) * 4.6
			if el == "ayaz": Fx.crystals(z, Fx.PAL[el], 1.8)
			else: Fx.ribbon(z, z + Vector3.UP * 8.0, Fx.PAL[el], .6, .5, true, i * .03)
		cam.shake(1.0); cam.punch(Vector3.DOWN, .5); Sfx.at("slam", o); Sfx.at("skill_" + el, o); _hit_at(o, m[4] + 2.0, m, el, m[3] * .5, true, "ult"); if me.id == "defne": heal(.6)
		if not Net.online: Game.inst.slowmo(.25, .28)])
	ev.append([T + .30, func(): cam.end_cine()])
	ev.sort_custom(func(a, b): return a[0] < b[0])
func _blocked_ray(a: Vector3, b: Vector3) -> bool: return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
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
	var any := false; _nfx = 0; var big := last and kind != "attack" or kind == "attack" and combo == 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.alive(): continue
		var to: Vector3 = e.global_position - c; var dy := absf(to.y); to.y = 0; var d: float = to.length() - e.rad
		if d > r + .35 or dy > 4.5 + e.rad: continue
		if m[5] < 330 and d > .6 and rad_to_deg(fwd().angle_to(to.normalized())) > m[5] * .5 + 12.0: continue
		deal(e, el, mult, m[7] * (1.0 if last else .5), kind, big); any = true
	if any and kind != "ult": _stop(.10 if big and kind != "attack" else .075 if big else .04); cam.shake(.34 if big else .14); cam.punch(fwd(), .16 if big else .07); Fx.pulse("split", .45 if big else .0); Fx.pulse("blur", .16 if big and kind != "attack" else 0.0)
var _nfx := 0
func _stop(s: float) -> void: hs = maxf(hs, s); vis.freeze(s)
func _shoot(m: Array, el: String, mult: float, last: bool, kind: String) -> void:
	var from := vis.tip(combo % 2) if vis.weapons.size() > 0 else mid(); var to = from + fwd() * m[4]; var e: Node3D = target if target and is_instance_valid(target) and target.alive() else null
	if e: to = e.mid()
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(mid(), to, 1)); var blocked := false
	if r and r.position.distance_to(mid()) < mid().distance_to(to) - (e.rad + .5 if e else 0.0): to = r.position; blocked = true
	var P: Array = Fx.PAL[el if el != "fiz" else "akim"]; Fx.ribbon(from, to, P, .07 if kind == "attack" else .2, .13); Fx.ps("star", P, from, 1.0 if kind == "attack" else 2.0); Fx.ps("sparks", P, from, .5, fwd(), 22.0, .5); Fx.light(from, P[1], 4.0, 5.0, .08); cam.kick = 1.6; Sfx.at("shot" if DB.HEROES[me.id].w == "pistol" else "magic", from, -5.0); if e == null or blocked: Fx.ps("sparks", P, to, .7, -fwd(), 60.0)
	if e and not blocked:
		deal(e, el, mult, m[7], kind)
		if m[5] >= 20 and kind != "attack":
			for o in get_tree().get_nodes_in_group("enemy"): if o != e and o.alive() and o.global_position.distance_to(to) < 5.0 + o.rad: deal(o, el, mult * .7, m[7] * .7, kind)
func deal(e: Node3D, el: String, mult: float, poise: float, kind: String, big := false) -> void:
	var s: Dictionary = me.st; var a: float = s.atk * mult * s.dmg * randf_range(.94, 1.06) * (1.25 if buff.atk > 0 else 1.0); var cr: bool = randf() < s.crit + (.5 if kind == "counter" else 0.0); if cr: a *= s.cd
	if e.broken(): a *= 1.55
	if e.el == el: a *= .65
	in_combat = 6.0; me.en = minf(100.0, me.en + {"attack": 2.6, "heavy": 6.0, "skill": 5.0}.get(kind, 0.0)); me.cyc = minf(100.0, me.cyc + {"attack": 5.0, "heavy": 12.0, "skill": 8.0, "ult": 4.0}.get(kind, 0.0)); chain += 1
	var dr: Vector3 = ((e.global_position - global_position) * Vector3(1, 0, 1)).normalized(); _nfx += 1
	if _nfx <= 4: var S: Array = DB.STRIKE.get(key, DB.STRIKE.a); var cut: Vector3 = _basis() * (S[4] as Vector3).cross(S[5]) if (S[4] as Vector3).length() > .5 else dr; Fx.hit(e.mid() - dr * e.rad * .6, el if el != "fiz" else DB.HEROES[me.id].el, big or poise > 25, dr, cut); Sfx.at("hit_h" if big or poise > 25 else "hit", e.global_position, -3.0)
	e.shove(dr, poise, .10 if big else .055)
	var rx := []
	if el != "fiz" and e.react_cd <= 0.0 and e.aura != "" and e.aura != el: rx = DB.react(e.aura, el)
	if rx.size(): e.react_cd = 1.0; e.aura = ""; reaction(e, rx, el)
	elif el != "fiz": e.set_aura(el)
	e.take(a, el, poise, cr, global_position)
func reaction(e: Node3D, rx: Array, el: String) -> void:
	var s: Dictionary = me.st; var a: float = s.atk * rx[1] * s.dmg; var p: Vector3 = e.global_position; Fx.number(e.mid() + Vector3.UP * .9, 0, DB.EL[el].c, true, rx[0].to_upper()); Fx.pulse("split", .8); Fx.element_burst(p, el, 5.5); Sfx.at("react", p); cam.shake(.4); me.en = minf(100, me.en + 8); Game.inst.stat("react", 1)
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
	var hard: bool = a > me.mhp * .22; Fx.pulse("split", .6)
	if (hard or a > me.mhp * .11 and st in ["move", "attack"]) and st != "heavy": _begin("hurt", .42 if hard else .22); vis.play("hit_knockback" if hard else "hit_chest", .04, 1.5, true); knock = d.normalized() * kb; lunge_t = 0
func _down() -> void:
	me.hp = 0.0; if cam.cine: cam.end_cine()
	for i in team.size(): if team[i].hp > 0.0: swap(i, true); return
	st = "dead"; dead_t = 3.2; vis.play("death_b", .1, 1.0, true); cam.lock = null; Sfx.play("down"); Game.inst.fallen()

# ---------------------------------------------------------------- swap: entry attack, assist parry, ring chain
func swap(i: int, forced := false) -> void:
	if i == cur or i >= team.size() or team[i].hp <= 0.0: return
	if not forced and (swap_cd > 0.0 or st in ["ult", "airatk", "dead", "talk", "drive", "zip", "swim", "plunge"]): return
	var o: Dictionary = me; var ov: CharVisual = vis; swap_cd = .55; hs = 0.0; Fx.ghost(vis, DB.EL[DB.HEROES[me.id].el].c, .55); var pt: float = ov.anim.current_animation_position if ov.anim.is_playing() else 0.0; var air := st in ["air", "glide"]
	ov.visible = false; ov.talking = false; cur = i; vis.visible = true; _wings(false); if st == "glide": st = "air"
	var H: Dictionary = DB.HEROES[me.id]; Fx.ps("ringb", Fx.PAL[H.el], mid(), 2.0); Fx.ps(H.el, Fx.PAL[H.el], mid(), .7); Fx.ribbon(global_position, global_position + Vector3.UP * 5.0, Fx.PAL[H.el], .7, .32, true); Fx.ring(global_position, DB.EL[H.el].c, 2.6, .35); Sfx.play("swap", -4.0); swapped.emit(i); if air: vis.play("jump_air", 0.0); return
	if in_combat <= 0.0 and not forced: st = "move"; vis.play("idle_subtle", 0.0); return
	iframe = maxf(iframe, .45); target = find_target(12.0)
	var par: Node3D = null
	for e in get_tree().get_nodes_in_group("enemy"): if e.alive() and e.parry_t > 0.0 and e.global_position.distance_to(global_position) < 7.0 + e.rad: par = e; break
	if par and not forced: # assist: the incoming hero answers the flash
		iframe = .9; par.take(me.st.atk * 1.8, H.el, 95, true, global_position); par.interrupt(); Fx.ring(mid(), Color(1, .85, .4), 6.0, .5); Fx.number(par.mid() + Vector3.UP, 0, UiKit.GOLD, true, "KARŞILAMA"); Sfx.play("parry"); Enemy.slow(1.0); _stop(.12); Fx.pulse("flash", .45); Fx.pulse("split", 1.0); Fx.pulse("blur", .6); Fx.ps("ringb", Fx.PAL.isima, par.mid(), 4.0); Fx.ps("sparks_big", Fx.PAL.isima, par.mid(), 1.4); cam.shake(.7); me.en = minf(100, me.en + 15); Game.inst.stat("parry", 1)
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
