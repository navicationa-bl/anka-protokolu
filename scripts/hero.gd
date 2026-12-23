class_name Hero extends CharacterBody3D
## The local player: movement, input buffering, action timing, damage. What an attack *does* lives in the Kit of each hero.
signal swapped(i: int)
const RUN := 6.2; const SPRINT := 9.6; const JUMP := 8.4; const GRAV := 23.0; const HOLD_T := .22
var team: Array[Dictionary] = []; var cur := 0; var cam: CamRig
var me: Dictionary: get = _me
var vis: CharVisual: get = _vis
var kit: Kit: get = _kit
var st := "move"; var t := 0.0; var dur := 0.0; var cancel_t := 0.0; var ev: Array = []; var later_: Array = []; var buf := ""; var buf_t := 0.0; var yaw := 0.0; var target: Enemy; var iframe := 0.0; var stam := 100.0; var stam_cd := 0.0; var in_combat := 0.0; var sprint := false; var jumps := 0; var coyote := 0.0; var swap_cd := 0.0; var hs := 0.0; var knock := Vector3.ZERO; var armor := 0.0; var shield := 0.0; var god := false; var dead_t := 0.0; var god_t := 0.0
var lunge := Vector3.ZERO; var lunge_t := 0.0; var counter := 0.0; var chain := 0; var chain_t := 0.0; var press_t := -1.0; var holding := false; var buff := {"atk": 0.0, "atkv": 0.0, "spd": 0.0}; var speed_k := 1.0; var bike: Node3D; var zip := []; var zip_t := 0.0; var safe := Vector3.ZERO; var _safe_t := 0.0; var _step := 0.0; var _fallv := 0.0; var _wing: AnkaWings; var _lastyaw := 0.0; var assist := 0.0; var heal_cd := 0.0; var gspd := 0.0; var show_t := 0.0; var aim_t := 0.0; var bounds := Callable()
func _me() -> Dictionary: return team[cur]
func _vis() -> CharVisual: return team[cur].vis if team.size() else null
func _kit() -> Kit: return team[cur].kit if team.size() else null

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 8; floor_max_angle = deg_to_rad(52); floor_snap_length = .45; add_to_group("target"); var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .32; s.height = 1.65; c.shape = s; c.position.y = .83; add_child(c); build_team(); G.changed.connect(func(w): if w in ["heroes", "gear", "party", ""]: _stale = true)
var _stale := false
func _sync() -> void: # levels, weapons, gear and new companions take effect right away
	_stale = false; if team.map(func(m): return m.id) != G.s.party: build_team()
	else: refresh()
func build_team() -> void:
	var old := {}; for m in team: old[m.id] = m
	var keep: String = team[cur].id if team.size() else ""; var out: Array[Dictionary] = []
	for id: String in G.s.party:
		var s := G.stats(id); var m: Dictionary
		if old.has(id): m = old[id]; m.hp = m.hp / m.mhp * s.hp; old.erase(id)
		else:
			var v := CharVisual.new(); add_child(v); v.setup(id); v.equip(DB.HEROES[id].w); v.show_weapon(false); v.visible = false; v.lod(2); var k := Kit.make(id); m = {"id": id, "vis": v, "kit": k, "hp": s.hp, "en": 0.0, "cyc": 0.0, "scd": 0.0, "el": DB.HEROES[id].el}; k.h = self; k.m = m; k.id = id; k.cv = v; k.setup()
		m.st = s; m.mhp = s.hp; out.append(m)
	for k in old: old[k].kit.leave(); old[k].kit.gone(); old[k].vis.queue_free()
	team = out; cur = 0
	for i in team.size(): if team[i].id == keep: cur = i
	_show()
func _show() -> void:
	for i in team.size(): var on := i == cur; team[i].vis.visible = on; team[i].vis.lod(0 if on else 2); if on: team[i].vis.reset_springs()
func refresh() -> void: for m in team: var s := G.stats(m.id); m.hp = m.hp / m.mhp * s.hp; m.st = s; m.mhp = s.hp

# ---------------------------------------------------------------- helpers used by the kits
func fwd() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func mid() -> Vector3: return global_position + Vector3.UP * 1.05
func bas() -> Basis: return Basis(Vector3.UP, yaw)
func col() -> Color: return DB.EL[me.el].c
func targetable() -> bool: return st not in ["dead", "talk"] and visible and team.size() > 0
func after(s: float, f: Callable) -> void: ev.append([s, f]); ev.sort_custom(func(a, b): return a[0] < b[0]) # tied to the current action
func later(s: float, f: Callable) -> void: later_.append([s, f]) # survives a cancel
func find_target(r := 13.0) -> Enemy:
	if cam and cam.lock and is_instance_valid(cam.lock) and cam.lock.alive(): return cam.lock
	var b: Enemy = null; var bs := 1e9; var mv := wish(); var look := mv if mv.length() > .2 else (cam.flat_fwd() if cam else fwd())
	for e in Enemy.all:
		if not e.alive(): continue
		var to := (e.global_position - global_position) * Vector3(1, .35, 1); var d := to.length() - e.rad
		if d > r: continue
		var s := d * (1.6 - .75 * look.dot(to.normalized())) - (1.4 if e == target else 0.0)
		if s < bs: bs = s; b = e
	return b
func face_to(p: Vector3, k := 1.0) -> void: var d := p - global_position; if Vector2(d.x, d.z).length() > .15: yaw = lerp_angle(yaw, atan2(d.x, d.z), k)
func wish() -> Vector3:
	var v := Inp.move(); if v.length() < .05 or cam == null: return Vector3.ZERO
	return (cam.flat_fwd() * -v.y + cam.flat_fwd().cross(Vector3.UP) * v.x).limit_length(1.0)
## Start an action. Contact of the clip lands exactly at `tc`; the next input is accepted from tc + .05 on.
func act(kind: String, clip: String, tc: float, total: float, lung := 0.0, blend := .05) -> void:
	st = "attack" if kind == "attack" else kind; t = 0.0; dur = total; cancel_t = tc + .05; ev.clear(); lunge_t = 0.0; show_t = 6.0; vis.show_weapon(true); sprint = false
	var mv := wish(); target = find_target()
	if target and (mv.length() < .3 or mv.normalized().dot((target.global_position - global_position).normalized()) > -.25): face_to(target.global_position)
	elif mv.length() > .2: yaw = atan2(mv.x, mv.z)
	if clip != "": vis.strike(clip, tc, blend); Net.act(clip, tc, me.el, kind != "attack")
	if lung != 0.0: _lunge(lung, tc)
func _lunge(d: float, tc: float) -> void:
	# close the distance to the target, never through it
	var L := d; if target and d > 0.0: var gap := ((target.global_position - global_position) * Vector3(1, 0, 1)).length() - target.rad - 1.05; L = clampf(gap, -.4, d * 2.1 + 1.0)
	lunge_t = maxf(.05, tc); lunge = fwd() * L / lunge_t
func end_action() -> void: st = "move" if is_on_floor() else "air"; t = 0.0; ev.clear(); lunge_t = 0.0; vis.ap.speed_scale = 1.0
func stop(s: float) -> void: hs = maxf(hs, s)
func swoosh(clip: String, r := 3.2, heavy := false, el := "") -> void:
	var p := DB.plane(clip); var b := bas(); var c: Color = DB.EL[el if el != "" else me.el].c
	if (p[0] as Vector3).length() < .5: Fx.thrust(mid() + fwd() * .5, fwd(), c, r * 1.15, .4 if not heavy else .7)
	else: Fx.sweep(mid() + fwd() * .25, b * p[0], b * p[1], c, r * .82, 235.0 if heavy else 200.0, .30 if heavy else .24, heavy)
	Sfx.at("swing_h" if heavy else "swing", global_position, -5.0 if heavy else -8.0)
## Sweep in front of the hero; returns the enemies it touched.
func cleave(mult: float, r: float, arc: float, poise: float, kind := "attack", el := "fiz", heavy := false) -> Array:
	var out := []; var c := global_position; var f := fwd()
	for e in Enemy.all.duplicate():
		if not is_instance_valid(e) or not e.alive(): continue
		var to: Vector3 = (e.global_position - c) * Vector3(1, 0, 1); var d: float = to.length() - e.rad
		if d > r or absf(e.global_position.y + e.fly_h - c.y) > 2.6 + e.rad: continue
		if arc < 340.0 and d > .5 and rad_to_deg(f.angle_to(to.normalized())) > arc * .5 + 8.0: continue
		deal(e, el, mult, poise, kind, heavy); out.append(e)
	if out.size(): _impact(kind, heavy)
	return out
func area(c: Vector3, r: float, mult: float, poise: float, kind := "skill", el := "", heavy := true) -> Array:
	var out := []; var q: String = el if el != "" else me.el
	for e in Enemy.all.duplicate(): if is_instance_valid(e) and e.alive() and e.mid().distance_to(c) < r + e.rad + .3: deal(e, q, mult, poise, kind, heavy); out.append(e)
	if out.size(): _impact(kind, heavy)
	return out
func _impact(kind: String, heavy: bool) -> void:
	stop(.075 if heavy else .035); cam.shake(.30 if heavy else .11); cam.punch(fwd(), .15 if heavy else .06)
	if heavy: Fx.pulse("split", .4); if kind != "attack": Fx.pulse("blur", .14)
var _nfx := 0
func deal(e: Enemy, el: String, mult: float, poise: float, kind: String, big := false, own := true) -> void:
	if not is_instance_valid(e) or not e.alive(): return
	var s: Dictionary = me.st; var k: float = kit.power(e, kind) if own else 1.0; var a: float = s.atk * mult * s.dmg * k * randf_range(.95, 1.05) * (1.0 + (buff.atkv if buff.atk > 0.0 else 0.0)); var cr: bool = randf() < s.crit + (.5 if counter > 0.0 and kind == "attack" else 0.0)
	if cr: a *= s.cd
	a *= 1.0 + _mercy()
	if e.broken(): a *= 1.6
	if e.el == el: a *= .7
	in_combat = 6.0; chain += 1; chain_t = 3.0; me.en = minf(100.0, me.en + {"attack": 2.2, "hold": 4.0, "skill": 4.0, "echo": .6}.get(kind, 0.0)); me.cyc = minf(100.0, me.cyc + {"attack": 4.5, "hold": 9.0, "skill": 8.0, "ult": 3.0}.get(kind, 0.0))
	var dr := ((e.global_position - global_position) * Vector3(1, 0, 1)).normalized(); _nfx += 1
	if _nfx <= 4:
		var p := DB.plane(vis.cur); var cut: Vector3 = bas() * (p[0] as Vector3).cross(p[1]) if (p[0] as Vector3).length() > .5 else dr
		Fx.hit(e.mid() - dr * e.rad * .6, el if el != "fiz" else me.el, big or poise > 25.0, dr, cut); Sfx.at("hit_h" if big or poise > 25.0 else "hit", e.global_position, -4.0)
	e.shove(dr, poise, .09 if big else .05); var rx := []
	if el != "fiz" and e.react_cd <= 0.0 and e.aura != "" and e.aura != el: rx = DB.react(e.aura, el)
	if rx.size(): e.react_cd = 1.0; e.aura = ""; reaction(e, rx, el)
	elif el != "fiz": e.set_aura(el)
	if own: kit.on_hit(e, kind, a)
	e.take(a, el, poise, cr, global_position)
	if not e.alive(): kit.on_kill(e, kind)
func reaction(e: Enemy, rx: Array, el: String) -> void:
	var s: Dictionary = me.st; var a: float = s.atk * rx[1] * s.dmg; var p := e.global_position; Fx.number(e.mid() + Vector3.UP * .9, 0, DB.EL[el].c, true, rx[0].to_upper()); Fx.pulse("split", .7); Fx.element_burst(p, el, 5.0); Sfx.at("react", p); cam.shake(.35); me.en = minf(100.0, me.en + 6.0); Game.inst.stat("react", 1)
	match rx[2]:
		"aoe": for o in Enemy.all.duplicate(): if is_instance_valid(o) and o.alive() and o.global_position.distance_to(p) < 6.0 + o.rad: o.take(a, el, 45.0, false, global_position)
		"shred": e.take(a, el, 30.0, false, global_position); e.effect("shred", 8.0)
		"freeze": e.take(a, el, 20.0, false, global_position); e.effect("freeze", 2.4)
		"dot": e.take(a * .5, el, 20.0, false, global_position); e.effect("dot", 6.0, a * .22)
		"heal": e.take(a, el, 25.0, false, global_position); heal_all(.07)
func heal(k: float, m := {}) -> void:
	var o: Dictionary = m if m.size() else me; if o.hp <= 0.0: return
	var a: float = o.mhp * k; o.hp = minf(o.mhp, o.hp + a)
	if o == me and k > .012: Fx.number(mid() + Vector3.UP * .4, 0, DB.EL.filiz.c, false, "+%d" % int(a))
func heal_all(k: float) -> void: for m in team: heal(k, m)
func revive_all(k := 1.0) -> void:
	for m in team: m.hp = maxf(m.hp, m.mhp * k); m.kit.rest()
## short, precise movement used by dashes: stops at walls
func blink_to(p: Vector3) -> void:
	var a := mid(); var b := p + Vector3.UP * 1.05; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)); if r: b = r.position - (b - a).normalized() * .5
	var q := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(b, b + Vector3.DOWN * 6.0, 1)); var y: float = q.position.y if q else (b.y - 1.05); if q.is_empty() or global_position.y - y > 3.0: y = global_position.y
	global_position = Vector3(b.x, y + .02, b.z); reset_physics_interpolation(); velocity = Vector3.ZERO

# ---------------------------------------------------------------- frame
func _physics_process(dt: float) -> void:
	if team.is_empty(): return
	_nfx = 0
	if _stale and st == "move": _sync()
	if god_t > 0.0: god_t -= dt
	for i in range(later_.size() - 1, -1, -1): later_[i][0] -= dt; if later_[i][0] <= 0.0: var f: Callable = later_[i][1]; later_.remove_at(i); if f.is_valid(): f.call()
	for i in team.size(): team[i].scd = maxf(0.0, team[i].scd - dt); team[i].kit.tick(dt, i == cur)
	if hs > 0.0:
		hs -= dt; vis.ap.speed_scale = .02 if hs > 0.0 else _spd_keep; _read(dt, true); if hs > 0.0: return
	elif vis.ap.speed_scale > .03: _spd_keep = vis.ap.speed_scale
	t += dt; iframe -= dt; armor -= dt; swap_cd -= dt; in_combat -= dt; counter -= dt; heal_cd -= dt; assist -= dt; show_t -= dt; aim_t -= dt; chain_t -= dt; shield = shield if god_t > 0.0 or in_combat > 0.0 else 0.0
	for k in ["atk", "spd"]: buff[k] = maxf(0.0, buff[k] - dt)
	if chain_t < 0.0: chain = 0
	stam_cd -= dt; if stam_cd < 0.0 and st not in ["glide"] and not sprint: stam = minf(100.0, stam + 34.0 * dt)
	if st == "ride" or st == "talk": buf = ""; return
	_read(dt, false)
	while ev.size() > 0 and t >= ev[0][0]: var e: Array = ev.pop_front(); e[1].call(); if hs > 0.0: break
	match st:
		"zip": _zip(dt); return
		"dead": _dead(dt); return
		"move": _move(dt)
		"air", "glide": _air(dt)
		"dodge": _dodge(dt)
		_: _action(dt)
	_anim(dt); _record(dt)
var _spd_keep := 1.0
func _read(dt: float, frozen: bool) -> void:
	buf_t -= dt; if buf_t < 0.0: buf = ""
	for a in ["dodge", "ult", "skill", "attack", "jump"]: if Inp.just(a): buf = a; buf_t = .26 if a != "jump" else .16; if a == "attack": press_t = 0.0
	for i in 4: if Inp.just("swap%d" % (i + 1)): swap(i)
	if Inp.just("heal"): use_heal()
	if Inp.just("lock"): _lock()
	if press_t >= 0.0:
		if Inp.held("attack"): press_t += dt
		else:
			press_t = -1.0
			if holding: holding = false; kit.hold_end()
	if frozen: return
	if holding:
		if st in ["dead", "hurt", "dodge"]: holding = false; kit.hold_cancel()
		else: kit.hold(dt)
	elif press_t > kit.hold_after() and can_act() and kit.can_hold(): holding = true; buf = ""; kit.hold_start()
	if buf == "": return
	match buf:
		"dodge": if st not in ["ult", "dead", "dive"] and (st != "hurt" or t > .12) and stam > 12.0: buf = ""; dodge()
		"ult": if can_act() and me.en >= 100.0: buf = ""; me.en = 0.0; kit.ult()
		"skill": if can_act() and kit.skill_ready(): buf = ""; kit.use_skill()
		"attack":
			if kit.on_press(): buf = ""
			elif st == "dodge" and t > .10 and counter > 0.0: buf = ""; end_action(); kit.counter_hit()
			elif can_act():
				buf = ""
				if is_on_floor() or st != "air": kit.press()
				else: kit.air()
		"jump": if (can_act() or st == "dodge" and t > .12) and _jump(): buf = ""
func can_act() -> bool: return st in ["move", "air", "glide"] or st in ["attack", "hold", "skill"] and t >= cancel_t and not holding or st == "dodge" and t > .20 or st == "hurt" and t > dur * .7
func _move(dt: float) -> void:
	var w := wish(); var v := w.length(); if v > .1 and Inp.held("dodge") and stam > 1.0 and t > .15 and not Inp.touch: sprint = true
	if v < .25 or stam <= 0.0: sprint = false
	if sprint and in_combat > 0.0: stam -= 9.0 * dt; stam_cd = .5
	var top: float = (SPRINT if sprint else RUN if v > .55 else 2.0) * kit.speed() * (1.25 if buff.spd > 0.0 else 1.0); var want := w.normalized() * top if v > .1 else Vector3.ZERO; var hv := Vector3(velocity.x, 0, velocity.z); var a := 15.0 if v > .1 else 20.0; hv = hv.lerp(want, 1.0 - exp(-a * dt)); if hv.length() < .05: hv = Vector3.ZERO
	if v > .1: yaw = lerp_angle(yaw, atan2(w.x, w.z), 1.0 - exp(-(16.0 if aim_t <= 0.0 else 6.0) * dt))
	if knock.length() > .1: hv += knock; knock = knock.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * dt))
	velocity = Vector3(hv.x, -2.0 if is_on_floor() else velocity.y - GRAV * dt, hv.z); move_and_slide(); _vault(w)
	if is_on_floor(): coyote = .12; jumps = 0
	else: coyote -= dt; if coyote <= 0.0 and velocity.y < -3.0: st = "air"; t = 0.0
	rotation.y = yaw
func _jump() -> bool:
	if st in ["air", "glide"] and coyote <= 0.0 or not is_on_floor() and st == "attack":
		if jumps >= kit.max_jumps():
			if st == "air": st = "glide"; t = 0.0; Sfx.play("glide", -8.0); return true
			if st == "glide": st = "air"; t = 0.0; return true
			return false
	jumps += 1; ev.clear(); var w := wish(); var sp := maxf(Vector2(velocity.x, velocity.z).length(), RUN * .8 if w.length() > .2 else 0.0); if w.length() > .2: yaw = atan2(w.x, w.z); velocity.x = w.x * sp; velocity.z = w.z * sp
	velocity.y = JUMP * (1.0 if jumps == 1 else .95); st = "air"; t = 0.0; coyote = 0.0; vis.play("jump2" if jumps == 1 else "flip", .06, 1.15 if jumps == 1 else 1.4, -1.0, true); Sfx.at("jump", global_position, -9.0); Fx.ps("step", Fx.PAL.fiz, global_position, 1.0); floor_snap_length = 0.0
	if jumps > 1: Fx.ring(global_position, col(), 1.4, .28)
	return true
func _air(dt: float) -> void:
	var w := wish(); var hv := Vector3(velocity.x, 0, velocity.z); var g := st == "glide"; var top := (8.6 if g else maxf(RUN, minf(hv.length(), SPRINT))) * (1.25 if buff.spd > 0.0 else 1.0); hv = hv.lerp(w * top, 1.0 - exp(-(2.6 if g else 4.5) * dt)) if w.length() > .1 else hv.lerp(Vector3.ZERO, 1.0 - exp(-1.2 * dt))
	if w.length() > .1: yaw = lerp_angle(yaw, atan2(w.x, w.z), 1.0 - exp(-7.0 * dt))
	velocity.x = hv.x; velocity.z = hv.z
	if g:
		velocity.y = lerpf(velocity.y, -1.7, 1.0 - exp(-7.0 * dt)); stam -= 4.0 * dt; stam_cd = .6; if stam <= 0.0: st = "air"
	else: velocity.y = maxf(velocity.y - GRAV * (1.0 if velocity.y > 0.0 else 1.25) * dt, -38.0)
	_fallv = velocity.y; move_and_slide(); rotation.y = yaw; if t > .1: floor_snap_length = .45
	if t > .06: _vault(w)
	if is_on_floor() and t > .05:
		st = "move"; t = 0.0; jumps = 0; Sfx.at("land", global_position, -8.0 if _fallv > -14.0 else -2.0)
		if _fallv < -15.0: Fx.ps("dust", [Color(.1, .09, .09), Color(.34, .31, .3), Color(.6, .57, .55)], global_position + Vector3.UP * .2, 1.0); cam.punch(Vector3.DOWN, .12)
		if wish().length() < .2: vis.play("land", .06, 1.5, -1.0, true); _idle_wait = .25
var _idle_wait := 0.0
## Walk straight into a ledge up to 1.9 m high and the hero hops onto it.
func _vault(w: Vector3) -> void:
	if w.length() < .5 or not is_on_wall(): return
	var n := get_wall_normal(); if n.y > .5 or w.normalized().dot(-n) < .55: return
	var f := -(n * Vector3(1, 0, 1)).normalized(); var sp := get_world_3d().direct_space_state; var top := global_position + f * .62 + Vector3.UP * 2.15; var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 2.0, 1)); if r.is_empty() or r.normal.y < .7: return
	var h: float = r.position.y - global_position.y; if h < .3 or h > 1.95: return
	if sp.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * (h + .4), global_position + Vector3.UP * (h + .4) + f * .8, 1)): return
	velocity = f * 4.2 + Vector3.UP * sqrt(2.0 * GRAV * (h + .32)); floor_snap_length = 0.0; st = "air"; t = 0.0; if h > .8: vis.play("climbup", .08, 2.2, -1.0, true); _busy = .32
var _busy := 0.0
func dodge() -> void:
	var w := wish(); var back := w.length() < .2; var was_air := not is_on_floor(); if holding: holding = false; kit.hold_cancel()
	st = "dodge"; t = 0.0; dur = .36; ev.clear(); hs = 0.0; stam = maxf(0.0, stam - 16.0); stam_cd = .7; iframe = .30; var d := w.normalized() if not back else -fwd(); if not back: yaw = atan2(d.x, d.z)
	lunge = d * 17.0 * kit.speed(); rotation.y = yaw; kit.combo_t = .5; kit.on_dash(d)
	if kit.dash_clip() != "": vis.play(kit.dash_clip() if not back else "dodge_b", .04, 1.5, -1.0, true)
	if was_air: velocity.y = 1.5
	Sfx.at("dodge", global_position, -6.0); vis.ghost(Fx.pal(col())[1], .30); later(.09, func(): if st == "dodge": vis.ghost(Fx.pal(col())[1], .26)); Fx.ps("step", Fx.PAL.fiz, global_position, 1.4); Fx.pulse("lines", .22)
func _dodge(dt: float) -> void:
	var k := clampf(1.0 - t / .32, 0.0, 1.0); var v := lunge * (k * .85 + .15); velocity = Vector3(v.x, -2.0 if is_on_floor() else maxf(velocity.y - GRAV * .5 * dt, -8.0), v.z); move_and_slide(); rotation.y = yaw
	if t > .17 and (wish().length() > .3): st = "move" if is_on_floor() else "air"; t = 0.0; sprint = Inp.held("dodge") or Inp.touch and Inp._hold.get("dodge", false)
	elif t >= dur: end_action()
func perfect(src: Node3D) -> void:
	counter = 1.6; iframe = maxf(iframe, .55); me.en = minf(100.0, me.en + 8.0); stam = minf(100.0, stam + 30.0); Enemy.slow(1.15, .12); Fx.pulse("flash", .22); Fx.pulse("split", .9); Sfx.play("perfect"); Fx.ps("ringb", Fx.PAL[me.el], mid(), 2.6); vis.ghost(Fx.pal(col())[2], .7); Fx.number(mid() + Vector3.UP * .8, 0, UiKit.GOLD, true, "KUSURSUZ"); Game.inst.stat("dodge", 1); if src is Enemy: target = src
	kit.on_perfect(src)
func _action(dt: float) -> void:
	var v := Vector3.ZERO
	if lunge_t > 0.0: lunge_t -= dt; v = lunge
	elif st == "attack" and t > cancel_t or st == "hold" and kit.hold_moves(): v = wish() * RUN * (.55 if st == "attack" else kit.hold_speed())
	if knock.length() > .1: v += knock; knock = knock.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * dt))
	if float_ and st != "hurt": velocity = Vector3(v.x, lunge.y if lunge_t > 0.0 else 0.0, v.z)
	else: velocity = Vector3(v.x, -2.0 if is_on_floor() else velocity.y - GRAV * (.55 if st == "attack" else 1.0) * dt, v.z)
	if v.length() > .3 and lunge_t <= 0.0 and st == "hold" and not kit.hold_locks(): yaw = lerp_angle(yaw, atan2(v.x, v.z), 1.0 - exp(-10.0 * dt))
	if target and is_instance_valid(target) and target.alive() and t < cancel_t and st != "ult" and knock.length() < .2: face_to(target.global_position, 1.0 - exp(-14.0 * dt))
	move_and_slide(); rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-24.0 * dt))
	if st == "attack" and t > cancel_t + .06 and wish().length() > .4 and buf == "" and not Inp.held("attack"): end_action(); return # walking cancels recovery
	if t >= dur and not holding: end_action()
var float_ := false

# ---------------------------------------------------------------- damage taken
func _mercy() -> float: return Game.inst.story.mercy() if Game.inst.story else 0.0
func hurt(dmg: float, from: Vector3, kb := 5.0, raw := false, src: Node3D = null) -> void:
	if st in ["dead", "talk", "zip"] or god or god_t > 0.0: return
	if st == "ride": if bike: bike.hit(dmg, from); return
	if iframe > 0.0 and not raw:
		if st == "dodge" and t < .32 and counter <= 0.0: perfect(src)
		return
	var a := dmg if raw else dmg * 120.0 / (120.0 + float(me.st.def)); if not raw: a = kit.on_hurt(a, from, src)
	a *= 1.0 - _mercy()
	if a <= 0.0: return
	if shield > 0.0: var ab := minf(shield, a); shield -= ab; a -= ab; Fx.ring(mid(), DB.EL.ayaz.c, 1.6, .25)
	me.hp -= a; in_combat = 6.0; Game.inst.damaged(a); Fx.number(mid(), int(a), UiKit.RED); Sfx.at("hurt", global_position, -4.0); cam.shake(.28); Fx.pulse("hurt", .35 + a / me.mhp); var d := (global_position - from) * Vector3(1, 0, 1); me.en = minf(100.0, me.en + 3.0)
	if me.hp <= 0.0: _down(); return
	if st in ["ult", "skill"] or raw or armor > 0.0: return
	var hard: bool = a > me.mhp * .20; Fx.pulse("split", .5); vis.face("aci"); later(.5, func(): vis.face(""))
	if hard or a > me.mhp * .09: if holding: holding = false; kit.hold_cancel()
	if hard or a > me.mhp * .09: st = "hurt"; t = 0.0; ev.clear(); lunge_t = 0.0; float_ = false; dur = .46 if hard else .24; iframe = .35 if hard else 0.0; vis.play("hit_h" if hard else "hit", .04, 1.5, -1.0, true); knock = d.normalized() * kb
func _down() -> void:
	if kit.on_down(): return
	me.hp = 0.0; ev.clear(); holding = false; float_ = false; if cam.cine: cam.end_cine()
	for i in team.size(): if team[i].hp > 0.0: st = "move"; Game.inst.note("%s düştü" % G.hero_name(me.id)); swap(i, true); return
	st = "dead"; t = 0.0; dead_t = 3.2; vis.play("death_b", .1); cam.lock = null; Sfx.play("down"); Game.inst.fallen()
func _dead(dt: float) -> void:
	velocity = Vector3(0, velocity.y - GRAV * dt, 0); move_and_slide(); dead_t -= dt; if dead_t <= 0.0: st = "move"; Game.inst.respawn()
func use_heal() -> void:
	if heal_cd > 0.0 or st in ["dead", "ult"]: return
	if me.hp >= me.mhp * .99: Game.inst.note("Can zaten tam"); return
	for it in [["ilac", .6], ["cay", .4], ["simit", .25]]: if G.has(it[0]): G.pay({it[0]: 1}); heal_cd = 6.0; heal(it[1]); Sfx.play("heal"); Fx.ps("filiz", Fx.PAL.filiz, mid(), 1.2); Fx.ps("motes", Fx.PAL.filiz, mid(), 1.2); Game.inst.note(DB.ITEMS[it[0]].n + " kullanıldı"); return
	Game.inst.note("Şifa malzemesi kalmadı")
func _lock() -> void:
	if cam.lock and is_instance_valid(cam.lock): cam.lock = null
	else: cam.lock = find_target(26.0)
	Sfx.play("ui_click")

# ---------------------------------------------------------------- swap: the arriving hero attacks, answers a flash, or closes a chain
func swap(i: int, forced := false) -> void:
	if i == cur or i >= team.size() or team[i].hp <= 0.0: return
	if not forced and (swap_cd > 0.0 or st in ["ult", "dead", "talk", "ride", "zip", "dive"]): return
	var o := me; swap_cd = .6; hs = 0.0; ev.clear(); lunge_t = 0.0; float_ = false; if holding: holding = false; kit.hold_cancel()
	kit.leave(); vis.ghost(Fx.pal(col())[1], .5); vis.lean = Vector2.ZERO; var air := st in ["air", "glide"]; cur = i; _show(); press_t = -1.0; kit.enter()
	var P: Array = Fx.PAL[me.el]; Fx.ps("ringb", P, mid(), 2.0); Fx.ps(me.el, P, mid(), .7); Fx.ribbon(global_position, global_position + Vector3.UP * 4.0, P, .6, .30, true); Fx.ring(global_position, col(), 2.4, .35); Sfx.play("swap", -5.0); swapped.emit(i)
	if air: st = "air"; vis.play("jump_air", 0.0); return
	st = "move"; t = 0.0; vis.play(DB.HEROES[me.id].cidle if in_combat > 0.0 else DB.HEROES[me.id].idle, 0.0)
	if in_combat <= 0.0 or forced: iframe = maxf(iframe, .4); return
	iframe = maxf(iframe, .45); target = find_target(12.0); var par: Enemy = null
	for e in Enemy.all: if e.alive() and e.parry_t > 0.0 and e.global_position.distance_to(global_position) < 7.0 + e.rad: par = e; break
	if par: # assist: the incoming hero answers the flash
		iframe = .9; par.take(me.st.atk * 1.8, me.el, 95.0, true, global_position); par.interrupt(); Fx.number(par.mid() + Vector3.UP, 0, UiKit.GOLD, true, "KARŞILAMA"); Sfx.play("parry"); Enemy.slow(1.0); stop(.10); Fx.pulse("flash", .4); Fx.pulse("split", 1.0); Fx.pulse("blur", .5); Fx.ps("ringb", Fx.PAL.isima, par.mid(), 4.0); Fx.ps("sparks_big", Fx.PAL.isima, par.mid(), 1.4); cam.shake(.6); me.en = minf(100.0, me.en + 15.0); Game.inst.stat("parry", 1)
	var rx := DB.react(o.el, me.el)
	if o.cyc >= 100.0 and rx.size() and target: # full gauge + ring neighbour = guaranteed chain reaction
		o.cyc = 0.0; Game.inst.callout("ZİNCİR · " + rx[0], me.el); Game.inst.stat("chain", 1); var c := target.global_position
		for e in Enemy.all.duplicate(): if is_instance_valid(e) and e.alive() and e.global_position.distance_to(c) < 8.0 + e.rad: reaction(e, rx, me.el); if is_instance_valid(e): e.take(me.st.atk * 1.5, me.el, 60.0, false, global_position)
	if target: kit.entry()

# ---------------------------------------------------------------- animation, safety net
func _anim(dt: float) -> void:
	var H: Dictionary = DB.HEROES[me.id]; _busy -= dt; _idle_wait -= dt; var hv := Vector2(velocity.x, velocity.z).length(); gspd = hv; var dy := wrapf(yaw - _lastyaw, -PI, PI) / maxf(dt, .001); _lastyaw = yaw
	vis.lean = Vector2(clampf(dy * hv * .012, -.22, .22), clampf(hv / SPRINT, 0.0, 1.0) * (.10 if st == "move" else 0.0)) + kit.lean(); vis.carry = kit.carry()
	var armed := show_t > 0.0 or in_combat > 0.0; vis.show_weapon(armed); vis.look_at = target.mid() if target and is_instance_valid(target) and target.alive() and in_combat > 0.0 and st == "move" else null
	vis.aim_at = target.mid() if aim_t > 0.0 and target and is_instance_valid(target) else null
	if st != "glide" and _wing: _wing.show_w(false)
	if st == "move" and _busy <= 0.0:
		if hv > 7.4: vis.play(H.sprint, .14, clampf(hv / kit.stride(true), .7, 1.9)); _steps(dt, hv)
		elif hv > 2.6: vis.play(H.run, .12, clampf(hv / kit.stride(false), .6, 1.8)); _steps(dt, hv)
		elif hv > .5: vis.play("walk_f" if vis.has("walk_f") and me.id != "boran" else "walk", .18, clampf(hv / 1.5, .6, 1.6)); _steps(dt, hv)
		elif _idle_wait <= 0.0: vis.play(H.cidle if in_combat > 0.0 else H.idle, .22)
	elif st == "air" and _busy <= 0.0 and (velocity.y < 0.5 and vis.cur not in ["fall", "s_air"] and (t > .32 or not vis.playing())): vis.play("fall", .22)
	elif st == "glide":
		vis.play("glide", .2); if _wing == null: _wing = AnkaWings.new(); add_child(_wing); _wing.position = Vector3(0, 1.28, -.12)
		_wing.show_w(true)
	kit.anim(dt)
func _steps(dt: float, v: float) -> void:
	if me.id == "leyl": return
	_step += v * dt; if _step > (2.1 if v > 3.0 else .85): _step = 0.0; Sfx.at("step_" + (Game.inst.surface(global_position)), global_position, -17.0 if v < 7.0 else -13.0); if v > 7.0: Fx.ps("step", Fx.PAL.fiz, global_position, .8)
func _record(dt: float) -> void:
	_safe_t -= dt
	if st == "move" and is_on_floor() and _safe_t < 0.0: _safe_t = .5; if bounds.is_null() or bounds.call(global_position): safe = global_position
	if global_position.y < -60.0 or bounds.is_valid() and not bounds.call(global_position): teleport(safe + Vector3.UP * .2, yaw); hurt(me.mhp * .08, global_position, 0.0, true); Fx.pulse("flash", .6); Game.inst.note("Kül Denizi geri verdi")
func teleport(p: Vector3, y := 0.0) -> void:
	global_position = p; yaw = y; rotation.y = y; velocity = Vector3.ZERO; safe = p; st = "move" if st in ["air", "glide", "dodge", "attack"] else st; ev.clear(); lunge_t = 0.0; reset_physics_interpolation(); if vis: vis.reset_springs()
	if cam: cam.yaw = y + PI; cam.pitch = -.16; cam.snap()

func hide_for_scene(on: bool) -> void:
	if on and bike: bike.dismount(false)
	visible = not on; st = "talk" if on else "move"; velocity = Vector3.ZERO; target = null; show_t = 0.0; ev.clear(); vis.show_weapon(false)

# ---------------------------------------------------------------- zipline
func start_zip(a: Vector3, b: Vector3) -> void: zip = [a, b]; zip_t = 0.0; st = "zip"; show_t = 0.0; vis.show_weapon(false); vis.play("ledge", .2); Sfx.at("zip", global_position)
func _zip(dt: float) -> void:
	var a: Vector3 = zip[0]; var b: Vector3 = zip[1]; var L := a.distance_to(b); zip_t += dt * 24.0 / L; var k := minf(zip_t, 1.0); global_position = a.lerp(b, k) - Vector3.UP * (2.15 + sin(k * PI) * L * .02); yaw = atan2(b.x - a.x, b.z - a.z); rotation.y = lerp_angle(rotation.y, yaw, .2)
	if zip_t >= 1.0 or Inp.just("jump"): st = "air"; t = 0.0; jumps = 1; velocity = (b - a).normalized() * 6.0 + Vector3.UP * 5.0; vis.play("fall", .2)
