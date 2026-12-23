class_name Enemy extends CharacterBody3D
## Enemy with poise, element aura, marks and telegraphed attacks. The host runs the AI, every peer evaluates hits on its own hero.
static var all: Array[Enemy] = []; static var tempo := 1.0; static var _till := 0.0
var type := ""; var d := {}; var lv := 1; var nid := 0; var hp := 1.0; var mhp := 1.0; var poise := 1.0; var mpoise := 1.0; var el := "fiz"; var aura := ""; var aura_t := 0.0; var rad := .5; var react_cd := 0.0; var parry_t := 0.0
var vis: Node3D; var cv: CharVisual; var st := "idle"; var t := 0.0; var dur := 0.0; var ev: Array = []; var home := Vector3.ZERO; var camp := ""; var cd := 1.5; var tgt: Node3D; var yaw := 0.0; var broken_t := 0.0; var fx_t := {"shred": 0.0, "freeze": 0.0, "dot": 0.0, "slow": 0.0, "stun": 0.0}; var slowk := 1.0; var dotv := 0.0; var dott := 0.0; var hitf := 0.0
var puppet := false; var npos := Vector3.ZERO; var nyaw := 0.0; var nspd := 0.0; var strafe := 1.0; var boss := false; var scale_k := 1.0; var raid := false; var phase := 0; var wander := 0.0; var warned := false; var flying := false; var fly_h := 0.0; var atk_i := 0; var hurt_by_me := false; var _hf := false; var tagn := 0; var think := 0.0; var hs := 0.0; var kv := Vector3.ZERO; var shk := 0.0; var stg := 0.0; var armor := 0.0; var vuln := 1.0; var min_hp := 0.0
var marks := {}; var mark_t := 0.0; var _mk: Label3D; var _col: Color; var _wp := Vector3.ZERO; var _lunge := Vector3.ZERO; var _lt0 := 0.0; var _lt1 := 0.0; var pullv := Vector3.ZERO; var _lod := 0; var _near := 0.0; var _skip := 0; var _acc := 0.0
## Everyone but the hero slows down (perfect dodge, assist, finisher). Shared worlds keep running at full speed.
static func slow(s: float, k := .12) -> void:
	if Net.online: return
	tempo = k; _till = s; Fx.hold.slow = .7 if k > .01 else 0.0
static func slow_tick(dt: float) -> void:
	if _till <= 0.0: return
	_till -= dt; if _till <= 0.0: _till = 0.0; tempo = 1.0; Fx.hold.slow = 0.0
static func girth(n: Node3D) -> float: return 4.7 if n is Core else .35
func _enter_tree() -> void: if st != "dead" and not all.has(self): all.append(self)
func _exit_tree() -> void: all.erase(self)
func shove(dir: Vector3, po: float, stop: float) -> void:
	# contact: short freeze, rattle, push along the blow
	hs = maxf(hs, stop * (.5 if boss else 1.0)); shk = clampf(po * .004, .05, .16)
	if not boss: kv = dir * (2.0 + minf(po, 40.0) * .15) * (1.0 if rad < .7 else .35)
func pull(p: Vector3, sp: float) -> void: if not boss: pullv = ((p - global_position) * Vector3(1, 0, 1)).limit_length(1.0) * sp
func alive() -> bool: return st != "dead" and is_inside_tree()
func broken() -> bool: return broken_t > 0.0
func mid() -> Vector3: return global_position + Vector3.UP * ((1.05 * scale_k if cv else rad * .9) + fly_h)
func setup(ty: String, level: int, id: int, pos: Vector3, yw := 0.0) -> Enemy:
	if not DB.ENEMIES.has(ty): ty = ty.trim_suffix("2")
	type = ty; d = DB.ENEMIES[ty]; lv = level; nid = id; boss = d.get("boss", false); scale_k = d.get("scale", 1.0); el = d.el; _col = DB.EL[el].c; mhp = d.hp * (1.0 + .17 * (lv - 1)) * (1.0 + .5 * maxi(0, Net.count() - 1) if boss else 1.0); hp = mhp; mpoise = d.poise * (1.0 + .02 * lv); poise = mpoise; home = pos; yaw = yw; nyaw = yw; position = pos; npos = pos; rotation.y = yw; name = "E%d" % id
	collision_layer = 4; collision_mask = 1; floor_max_angle = deg_to_rad(56); floor_snap_length = .6; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); think = randf() * .3
	if d.vis == "char": cv = CharVisual.new(); vis = cv; add_child(cv); cv.setup("yanki_er2" if ty == "yanki_er" and id % 2 == 1 else d.m, boss); cv.equip(d.w); cv.show_weapon(true); cv.scale = Vector3.ONE * scale_k; rad = .42 * scale_k; cv.play(d.idle, 0.0); cv.ap.seek(randf() * 1.5)
	else: vis = Beast.new(); add_child(vis); vis.setup(d.m); rad = {"spider": 1.3, "dragon": 3.4, "anka": 3.0}[d.m]
	flying = ty == "anka" or ty == "yanki_dokuyan"; fly_h = 5.5 if ty == "anka" else .55 if ty == "yanki_dokuyan" else 0.0
	if fly_h > 0.0: vis.position.y = fly_h
	s.radius = minf(rad, 1.6) * .8; s.height = maxf(1.7 * scale_k, s.radius * 2.05); c.shape = s; c.position.y = s.height * .5; add_child(c); return self

# ---------------------------------------------------------------- marks (Nefes)
func mark(k: String, n: int, mx: int) -> void: marks[k] = mini(mx, int(marks.get(k, 0)) + n); mark_t = 14.0; _show_marks()
func marks_of(k: String) -> int: return int(marks.get(k, 0))
func clear_marks() -> void: marks.clear(); _show_marks()
func _show_marks() -> void:
	if not Fx.ok(): return
	var n := marks_of("nefes")
	if _mk == null:
		if n == 0: return
		_mk = Label3D.new(); _mk.font = UiKit.font("bold"); _mk.font_size = 60; _mk.outline_size = 14; _mk.pixel_size = .0006; _mk.fixed_size = true; _mk.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _mk.no_depth_test = true; _mk.render_priority = 6; _mk.modulate = Color(1, .62, .25); _mk.outline_modulate = Color(.25, .02, 0, .9); add_child(_mk)
	_mk.position.y = 2.05 * scale_k + .15 if cv else rad * 2.0 + .4; _mk.text = "✦".repeat(n); _mk.visible = n > 0; if n >= 5: _mk.modulate = Color(1, .35, .10)
	else: _mk.modulate = Color(1, .72, .40)

# ---------------------------------------------------------------- brain
func _physics_process(dt: float) -> void:
	if st == "idle" and not puppet and hs <= 0.0: # far or resting enemies think ten times a second
		_skip += 1; _acc += dt; if _skip < (12 if _near > 60.0 else 5): return
		dt = _acc; _skip = 0; _acc = 0.0
	if shk > 0.0: shk = maxf(0.0, shk - dt * .7); var a := shk if hs > 0.0 else 0.0; vis.position = Vector3(randf_range(-a, a), fly_h, randf_range(-a, a))
	if hs > 0.0:
		hs -= dt; hitf = maxf(0.0, hitf - dt * 9.0); _flash_vis(); _anim_speed(.02); if hs > 0.0: return
	var k := tempo * (slowk if fx_t.slow > 0.0 else 1.0); _anim_speed(.02 if fx_t.freeze > 0.0 or fx_t.stun > 0.0 and not cv else k)
	for q in fx_t: fx_t[q] = maxf(0.0, fx_t[q] - dt)
	dt *= k; stg = maxf(0.0, stg - dt * .35); armor -= dt; t += dt; react_cd -= dt; parry_t -= dt; aura_t -= dt; hitf = maxf(0.0, hitf - dt * 9.0); mark_t -= dt
	if mark_t < 0.0 and marks.size(): clear_marks()
	if aura_t < 0.0 and aura != "": aura = ""
	if hitf > 0.0 or _hf: _flash_vis()
	if fx_t.freeze <= 0.0 and fx_t.stun <= 0.0: while ev.size() > 0 and t >= ev[0][0]: var e: Array = ev.pop_front(); e[1].call()
	if st == "dead":
		if t > .7: _dissolve(clampf((t - .7) * 1.0, 0.0, 1.0)); if randf() < dt * 14.0: Fx.ps("embers", Fx.PAL[el], global_position + Vector3(randf_range(-.6, .6), .4, randf_range(-.6, .6)), .5, Vector3.UP, 30.0, .3)
		if t > 1.8: queue_free()
		return
	if broken_t > 0.0: broken_t -= dt; if broken_t <= 0.0: poise = mpoise; st = "chase"; t = 0.0; cd = .8; _loco(0.0)
	if fx_t.dot > 0.0: dott -= dt; if dott < 0.0: dott = .5; if not puppet: apply(dotv * .5, 2.0); Fx.number(mid(), int(dotv * .5), DB.EL.filiz.c)
	if puppet: _puppet(dt); return
	think -= dt
	if think < 0.0: think = .3; tgt = _pick()
	var near := tgt.global_position.distance_to(global_position) - girth(tgt) + .35 if tgt and is_instance_valid(tgt) else 999.0; _near = near
	if near > 110.0 and st in ["idle", "return"] and not raid: return
	if not flying: velocity.y = -1.5 if is_on_floor() else velocity.y - 22.0 * dt
	else: velocity.y = (home.y - global_position.y) * 2.0 if type == "anka" else (-1.5 if is_on_floor() else velocity.y - 22.0 * dt)
	var want := Vector3.ZERO; var held: bool = fx_t.freeze > 0.0 or fx_t.stun > 0.0 or broken_t > 0.0
	if held: pass
	elif st == "idle": want = _idle(dt, near)
	elif st == "chase": want = _chase(dt, near)
	elif st == "return":
		var to := (home - global_position) * Vector3(1, 0, 1); want = to.normalized() * d.spd; hp = minf(mhp, hp + mhp * .15 * dt)
		if to.length() < 2.0: st = "idle"; hp = mhp; poise = mpoise; warned = false; phase = 0
	elif st == "attack":
		want = _lunge if t < _lt1 and t > _lt0 else Vector3.ZERO
		if t >= dur: st = "chase"; t = 0.0; cd = randf_range(.5, 1.4) * (.6 if boss else 1.0) * (.7 if phase > 0 else 1.0); _loco(0.0)
	elif st == "hurt" and t > dur: st = "chase"
	if not held and st in ["chase", "return"]: want = _unstick(dt, want, near)
	var ac := 1.0 - exp(-10.0 * dt); velocity.x = lerpf(velocity.x, want.x, ac); velocity.z = lerpf(velocity.z, want.z, ac); kv = kv.lerp(Vector3.ZERO, ac); pullv = pullv.lerp(Vector3.ZERO, 1.0 - exp(-3.5 * dt))
	if k > .02: var ov := velocity; velocity = velocity * k + kv + pullv; move_and_slide(); velocity = Vector3(ov.x, ov.y if k < .9 else velocity.y, ov.z)
	if global_position.y < home.y - 14.0: global_position = home + Vector3.UP * .5; velocity = Vector3.ZERO; reset_physics_interpolation() # knocked off a ledge
	var v := Vector2(velocity.x, velocity.z).length()
	if st in ["chase", "return", "idle"] and v > .4: yaw = atan2(velocity.x, velocity.z) if not (st == "chase" and near < d.range * 1.6 and tgt) else _to_yaw(tgt.global_position)
	if (st != "attack" or t < _lt0 * .8) and not held: rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-7.0 * dt))
	if st in ["chase", "return", "idle"] and not held: _loco(v)
var _sp := Vector3.ZERO; var _st := 0.0; var _bad := 0; var _bend := 0.0
## Walls and wreckage: walk around first, after seven seconds fall to ash and rise again beside the target.
func _unstick(dt: float, want: Vector3, near: float) -> Vector3:
	_bend = move_toward(_bend, 0.0, dt)
	if want.length() < d.spd * .7 or st == "chase" and near < d.range + rad + 2.0: _st = 0.0; _sp = global_position; _bad = 0; return want
	_st += dt
	if _st > .9:
		_st = 0.0
		if global_position.distance_to(_sp) < .9: _bad += 1; _bend = 1.3 * (1.0 if _bad % 4 < 2 else -1.0)
		else: _bad = maxi(0, _bad - 1)
		_sp = global_position
		if _bad >= 7: _bad = 0; _reform(); return Vector3.ZERO
	return want.rotated(Vector3.UP, signf(_bend) * 1.35) if absf(_bend) > .05 else want
func _reform() -> void:
	var c := home
	if st == "chase" and tgt and is_instance_valid(tgt):
		c = tgt.global_position; var a0 := randf() * TAU
		for i in 12:
			var q := tgt.global_position + Vector3(sin(a0 + i * TAU / 12), 0, cos(a0 + i * TAU / 12)) * 7.5; q.y = World.inst.floor_at(q, tgt.global_position.y)
			if absf(q.y - tgt.global_position.y) < 2.5 and Game.inst.free_at(q): c = q; break
	Fx.ps("embers", Fx.PAL[el], mid(), 1.6); global_position = c + Vector3.UP * .2; velocity = Vector3.ZERO; reset_physics_interpolation(); Fx.ps("embers", Fx.PAL[el], mid(), 1.6)
var _as := -1.0
func _anim_speed(k: float) -> void: if k != _as: _as = k; vis.set("tempo", k)
func _flash_vis() -> void:
	_hf = hitf > 0.0; var c := Color(1, .82, .62, hitf * .42) if hitf > 0.0 else Color(.5, .8, 1, .45) if fx_t.freeze > 0.0 else Color(0, 0, 0, 0); vis.tint(c)
func _dissolve(v: float) -> void: vis.dissolve(v)
func _to_yaw(p: Vector3) -> float: return atan2(p.x - global_position.x, p.z - global_position.z)
func _loco(v: float) -> void:
	nspd = v
	if cv:
		if v > 3.2: cv.play(d.run, .15, clampf(v / (5.0 * scale_k), .6, 1.7))
		elif v > .4: cv.play(d.walk, .2, clampf(v / (1.6 * scale_k), .6, 1.6))
		else: cv.play(d.idle, .25)
	elif type == "anka": vis.play("flap" if v > 1.0 or fmod(t, 4.0) < 2.0 else "glide", .3)
	else: vis.play("walk" if v > .4 else "idle", .25, clampf(v / (3.0 if type != "orumcek" else 3.6), .7, 1.7) if v > .4 else 1.0)
func _pick() -> Node3D:
	var b: Node3D = null; var bd := 1e9
	for h in get_tree().get_nodes_in_group("target"):
		if h.has_method("targetable") and not h.targetable(): continue
		var q: float = h.global_position.distance_to(global_position) * (.55 if raid and h is Core else .6 if h is Mirror else 1.0); if q < bd: bd = q; b = h
	return b
func _idle(dt: float, near: float) -> Vector3:
	wander -= dt
	if near < (28.0 if boss else 15.0) or raid or hp < mhp:
		st = "chase"; t = 0.0; cd = .8
		if not warned:
			warned = true; Sfx.at("alert" if not boss else "roar", global_position); Game.inst.engaged(self); if boss and not cv and type != "anka": _start_roar()
	if wander < 0.0: wander = randf_range(3, 7); _wp = home + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	var to := (_wp - global_position) * Vector3(1, 0, 1); return to.normalized() * 1.2 if to.length() > 1.0 and not boss and wander > 1.5 else Vector3.ZERO
func _start_roar() -> void: st = "attack"; ev.clear(); t = 0.0; vis.play("roar", .2, 1.0, -1.0, true); dur = minf(vis.clen("roar"), 3.0); _lt0 = 99.0; _lt1 = 0.0
func _chase(dt: float, near: float) -> Vector3:
	if raid and (tgt == null or not is_instance_valid(tgt)): tgt = _pick(); if tgt == null: return Vector3.ZERO
	if tgt == null or not is_instance_valid(tgt) or near > (46.0 if not boss else 70.0) and not raid or not raid and global_position.distance_to(home) > (55.0 if not boss else 75.0): st = "return"; return Vector3.ZERO
	cd -= dt; var to := (tgt.global_position - global_position) * Vector3(1, 0, 1); var gap := to.length() - rad - girth(tgt); var dir := to.normalized(); var L: Array = d.atks
	if cd <= 0.0 and (Game.inst.attack_token(self) or boss):
		var opts := []
		for i in L.size(): if gap <= L[i][4] * .85 + (12.0 if L[i][0] in ["blink", "charge", "dive"] else 0.0): opts.append(i)
		if L.size() > 1 and L[0][4] > 12 and gap < 5.0 and 1 in opts: opts = [1]
		if opts.size(): Net.enemy_attack(self, opts.pick_random(), tgt.global_position); return Vector3.ZERO
	if randf() < dt * .4: strafe = -strafe
	var side := Vector3(-dir.z, 0, dir.x) * strafe; var sep := Vector3.ZERO
	for o in all: if o != self and o.st != "dead": var q: Vector3 = (global_position - o.global_position) * Vector3(1, 0, 1); var m: float = rad + o.rad + .7; if q.length_squared() < m * m: sep += q.normalized() * 2.0
	var r: float = d.range
	if gap > r: return dir * d.spd * (1.15 if phase > 0 else 1.0) + sep
	if r > 6.0 and gap < r * .45: return -dir * d.spd * .6 + side + sep
	return side * (1.5 if not boss else .8) + sep

# ---------------------------------------------------------------- attacks (run on every peer)
func begin_attack(i: int, tp: Vector3) -> void:
	if st == "dead": return
	atk_i = i; var A: Array = d.atks[i]; var n: String = A[0]; var spd: float = A[1] * (1.12 if phase > 0 else 1.0); st = "attack"; t = 0.0; ev.clear(); yaw = _to_yaw(tp); _lt0 = 99.0; _lt1 = 0.0; var wind := .34 if not boss else .28; var dir := (tp - global_position) * Vector3(1, 0, 1); var dist := dir.length(); dir = dir.normalized()
	var an := {"charge": "s_to" if cv else "charge", "blink": "s_c", "dive": "glide", "rain": "powerup" if cv else "flap"}.get(n, n) as String; var hit: float = A[2] / spd + wind; var full: float = vis.clen(an) / spd; dur = maxf(hit + .55, minf(full + .1, hit + 1.0))
	if type == "ejder": hit = full * .48; dur = full + .1
	ev.append([wind * .35, func():
		if cv and CharVisual.clips.has(an) and CharVisual.clips[an].has("tc"): cv.strike(an, hit - wind * .35, .12)
		else: vis.play(an, .12, spd, -1.0, true)])
	if n == "blink": ev.append([.20, func(): _blink(tp, dir)]); hit = .74; dur = 1.35
	if n in ["charge", "dive"]: _lt0 = .5; _lt1 = .5 + clampf((dist - rad) / 17.0, .25, 1.3); hit = _lt1; dur = hit + .6; _lunge = dir * 17.0; Fx.telegraph(global_position, yaw + PI, minf(dist + 3, 24), 26, .5)
	elif n == "rain": pass
	elif A[4] < 13.0:
		var sz: float = A[4] + rad; if A[5] >= 100 or A[4] > 5: Fx.telegraph(global_position, yaw + PI, sz, A[5], hit)
		if cv and dist > A[4] * .7: _lt0 = hit - .2; _lt1 = hit; _lunge = dir * minf((dist - A[4] * .5) / .2, 14.0)
	elif n == "fire-breath": Fx.telegraph(global_position, yaw + PI, A[4] + rad, A[5], hit)
	ev.append([maxf(.05, hit - .42), func(): parry_t = .5; _flash()])
	if n == "rain":
		for k in (8 if phase == 0 else 12): ev.append([.5 + k * .20, func(): _drop()])
		dur = 2.8 if phase == 0 else 3.4
	elif A[4] >= 13.0 and n != "fire-breath": var c := 3 if boss else 1; for k in c: ev.append([hit + k * .16, func(): _bolt(A, k - (c - 1) * .5)])
	elif n == "fire-breath": for k in 6: ev.append([hit + k * .2, func(): _breath(A, k)]); dur = hit + 1.7
	else: ev.append([hit, func(): _strike(A, 1.0)])
	if n.begins_with("combo_"): ev.append([hit + .50, func(): _strike(A, .8)]); ev.append([hit + 1.0, func(): _strike(A, 1.2)]); dur = maxf(full + .1, hit + 1.4)
	ev.sort_custom(func(a, b): return a[0] < b[0])
func _flash() -> void: var p := mid() + global_basis.z * rad * .6 + Vector3.UP * .5; Fx.ps("star", Fx.PAL.isima, p, 4.0); Fx.ps("ringb", Fx.PAL.isima, p, 1.4); Sfx.at("flash", p, -8.0)
func _blink(tp: Vector3, dir: Vector3) -> void: Fx.ps("bosluk", Fx.PAL[el], mid(), 1.4); if not puppet: global_position = tp + dir * 1.8 + Vector3.UP * .1; reset_physics_interpolation(); yaw = _to_yaw(tp); rotation.y = yaw; Fx.ps("bosluk", Fx.PAL[el], mid(), 1.4); Sfx.at("blink", global_position)
func dmg() -> float: return d.atk * (1.0 + .10 * (lv - 1)) * (1.15 if phase > 0 else 1.0)
func _strike(A: Array, k: float) -> void:
	if broken() or fx_t.freeze > 0.0 or fx_t.stun > 0.0: return
	var c := global_position; var r: float = A[4] + rad; Sfx.at("swing_h" if rad > .6 else "swing", c, -4.0)
	if A[5] >= 300 or rad > 2.0: Fx.ring(c, _col, r, .4); Fx.ps("dust", [Color(.10, .09, .09), Color(.30, .27, .26), Color(.55, .50, .47)], c + Vector3.UP * .3, clampf(r * .3, .8, 2.4)); Game.inst.shake_at(c, .7); Sfx.at("slam", c); Fx.mark(c, _col, 2, r * .7, 1.6)
	elif cv:
		var p := DB.plane(cv.cur); var b := Basis(Vector3.UP, rotation.y)
		if (p[0] as Vector3).length() > .5: Fx.sweep(c + Vector3.UP * 1.05 * scale_k, b * p[0], b * p[1], _col, r * .85, 190.0, .24, scale_k > 1.2)
	else: Fx.slash(Transform3D(Basis(Vector3.UP, rotation.y + PI), mid()), _col, A[4] * .9, clampf(A[5], 80, 300), .24, randf_range(-.5, .5))
	for h in Game.inst.local_targets():
		var to: Vector3 = h.global_position - c; var dy := absf(to.y); to.y = 0
		var gi := girth(h) - .35; if to.length() < r + .3 + gi and dy < 2.6 + rad and (A[5] >= 300 or to.length() < rad + .6 + gi or rad_to_deg(global_basis.z.angle_to(to.normalized())) < A[5] * .5 + 10.0): h.hurt(dmg() * A[3] * k, c, 6.0 + rad * 2.0, false, self)
func _bolt(A: Array, off: float) -> void:
	if broken() or fx_t.freeze > 0.0 or fx_t.stun > 0.0: return
	var from := mid() + global_basis.z * rad * .8 + Vector3.UP * .2; var h: Node3D = tgt if tgt and is_instance_valid(tgt) else Game.inst.nearest_target(global_position); if h == null: return
	var dir := (h.global_position + Vector3.UP * 1.0 - from).normalized().rotated(Vector3.UP, off * .16); Bolt.fire(from, dir, 19.0 if not boss else 24.0, dmg() * A[3], _col, self); Sfx.at("magic", from, -4.0)
func _breath(A: Array, k: int) -> void:
	if broken(): return
	var o := mid() + global_basis.z * rad * .8; Fx.ps("kor", Fx.PAL[el], o + global_basis.z * 2.0, 2.8, (global_basis.z - Vector3.UP * .14).normalized(), 15.0, 2.0); Fx.light(o + global_basis.z * 5, _col, 10, 16, .3); if k == 0: Sfx.at("fire", o)
	for h in Game.inst.local_targets(): var to: Vector3 = (h.global_position - global_position) * Vector3(1, 0, 1); if to.length() < A[4] + rad + girth(h) and rad_to_deg(global_basis.z.angle_to(to.normalized())) < A[5] * .5: h.hurt(dmg() * A[3] * .3, global_position, 2.0, false, self)
func _drop() -> void:
	var h := Game.inst.nearest_target(global_position); if h == null: return
	var p := h.global_position + Vector3(randf_range(-4.5, 4.5), 0, randf_range(-4.5, 4.5)); Fx.telegraph(p, 0, 2.8, 360, .8); var tw := create_tween(); tw.tween_interval(.8); tw.tween_callback(func():
		Fx.ribbon(p + Vector3.UP * 26, p, Fx.PAL[el], .9, .3, true); Fx.element_burst(p, el, 3.2); Sfx.at("slam", p, -6.0)
		for q in Game.inst.local_targets(): if q.global_position.distance_to(p) < 2.9: q.hurt(dmg() * .7, p, 6.0, false, self))

# ---------------------------------------------------------------- damage
func set_aura(e: String) -> void: aura = e; aura_t = 9.0
func take(a: float, e: String, po: float, cr: bool, _from: Vector3) -> void:
	if not alive(): return
	if fx_t.shred > 0.0: a *= 1.3
	a *= vuln; hurt_by_me = true; hitf = 1.0; Fx.number(mid() + Vector3.UP * minf(rad, 1.6) * .5, int(a), DB.EL[e].c.lightened(.35) if e != "fiz" else Color(1, 1, 1), cr); Game.inst.combo_hit(self, a)
	if puppet: Net.hit(nid, a, po); return
	apply(a, po)
func apply(a: float, po: float) -> void:
	if not alive(): return
	hp = maxf(hp - a, min_hp * mhp)
	if st in ["idle", "return"]: st = "chase"
	if broken_t <= 0.0: poise -= po; if poise <= 0.0: Net.enemy_state(self, "break")
	if boss and phase == 0 and hp < mhp * .5 and hp > 0.0: Net.enemy_state(self, "rage")
	if hp <= 0.0: hp = 0.0; Net.enemy_state(self, "die")
	elif not boss and cv and scale_k < 1.3 and armor <= 0.0 and broken_t <= 0.0 and fx_t.freeze <= 0.0 and (st in ["chase", "hurt"] or st == "attack" and po >= 14.0):
		st = "hurt"; t = 0.0; ev.clear(); dur = .40; stg += .30; cv.play("hit_h" if po >= 16.0 else "hit", .04, 1.45, -1.0, true)
		if stg > 2.4: stg = 0.0; armor = 2.2
func on_state(s: String) -> void:
	# break / rage / die on every peer
	match s:
		"break":
			broken_t = 5.0 if boss else 4.0; poise = 0.0; st = "broken"; ev.clear(); t = 0.0; Fx.element_burst(mid(), "fiz", 4.0 + rad); Fx.number(mid() + Vector3.UP, 0, UiKit.GOLD, true, "KIRILDI"); Sfx.at("break", global_position, 2.0); shk = .2; Fx.pulse("split", .7); Fx.pulse("flash", .2); if cv: cv.play("dizzy" if scale_k < 1.3 else "stagger", .1)
			elif vis.has("stagger"): vis.play("stagger", .1)
		"rage": phase = 1; Fx.element_burst(mid(), el, 10.0); Sfx.at("roar", global_position); cd = .5; Game.inst.callout(d.n + " öfkelendi", el); Game.inst.boss_phase(self, phase)
		"die":
			if st == "dead": return
			st = "dead"; t = 0.0; hp = 0.0; ev.clear(); collision_layer = 0; all.erase(self); Fx.element_burst(mid(), el, 3.0 + rad * 2.0); Sfx.at("die", global_position); clear_marks()
			if cv: cv.play(["death_a", "death_b", "death_c", "death_d"].pick_random(), .08, 1.45)
			else: vis.play("death", .2, 1.4)
			Game.inst.on_kill(self)
func interrupt() -> void: if st == "attack" and not boss: ev.clear(); st = "hurt"; t = 0.0; dur = 1.0; if cv: cv.play("hit_h", .04, 1.2, -1.0, true)
func effect(k: String, s: float, v := 0.0) -> void:
	if puppet: Net.effect(nid, k, s, v)
	if k in ["freeze", "stun"] and boss: s *= .3
	fx_t[k] = maxf(fx_t[k], s); if k == "dot": dotv = v; dott = .5
	if k == "slow": slowk = v
func _puppet(dt: float) -> void:
	var o := global_position; global_position = o.lerp(npos, 1.0 - exp(-10.0 * dt)) if o.distance_to(npos) < 12 else npos; rotation.y = lerp_angle(rotation.y, nyaw, 1.0 - exp(-10.0 * dt))
	if st == "attack" and t >= dur: st = "chase"
	if st != "attack" and broken_t <= 0.0 and fx_t.freeze <= 0.0: _loco(nspd)
