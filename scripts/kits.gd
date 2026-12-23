class_name Kit extends RefCounted
## One subclass per hero. The base class runs the tap combo; everything that makes a hero *that* hero is overridden below.
var h: Hero; var m: Dictionary; var id := ""; var cv: CharVisual; var combo := 0; var combo_t := 0.0; var C: Array = []
static func make(who: String) -> Kit:
	return {"lal": KLal, "nihan": KNihan, "yaren": KYaren, "tomris": KTomris, "sera": KSera, "leyl": KLeyl, "mirsa": KMirsa, "boran": KBoran}[who].new()
func setup() -> void: C = DB.HEROES[id].combo
func P() -> Array: return Fx.PAL[m.el]
func col() -> Color: return DB.EL[m.el].c
# --- tuning hooks
func speed() -> float: return 1.0
func stride(spr: bool) -> float: return 6.6 if spr else 4.6
func max_jumps() -> int: return 2
func power(_e: Enemy, _kind: String) -> float: return 1.0
func hold_after() -> float: return Hero.HOLD_T
func can_hold() -> bool: return true
func hold_moves() -> bool: return false
func hold_speed() -> float: return .5
func hold_locks() -> bool: return false
func skill_ready() -> bool: return m.scd <= 0.0
func dash_clip() -> String: return "sdash"
func carry() -> Dictionary: return {}
func lean() -> Vector2: return Vector2.ZERO
func gauge() -> Dictionary: return {} # {"v": 0..1, "seg": n, "txt": "", "c": Color}
func aim_(dt: float, k: float) -> void: if h.target and is_instance_valid(h.target): h.face_to(h.target.global_position, 1.0 - exp(-k * dt))
# --- events
func tick(_dt: float, _on: bool) -> void: pass
func anim(_dt: float) -> void: pass
func on_hit(_e: Enemy, _kind: String, _a: float) -> void: pass
func on_kill(_e: Enemy, _kind: String) -> void: pass
func on_perfect(_src: Node3D) -> void: pass
func on_dash(_d: Vector3) -> void: pass
func on_hurt(a: float, _from: Vector3, _src: Node3D) -> float: return a
func on_down() -> bool: return false
func on_press() -> bool: return false
func rest() -> void: pass
func enter() -> void: pass
func leave() -> void: pass
func gone() -> void: pass
# --- basic combo
func press() -> void:
	if combo_t <= 0.0: combo = 0
	var i := combo % C.size(); var a: Array = C[i]; combo += 1; combo_t = a[1] + .55; swing(a, i == C.size() - 1)
func swing(a: Array, last := false, kind := "attack", el := "fiz") -> void:
	var k := rate(); h.act("attack", a[0], a[2] / k, a[1] / k, a[6]); h.after(maxf(.01, a[2] / k - .03), func(): h.swoosh(a[0], a[4] + .3, last)); h.after(a[2] / k, func(): var L := h.cleave(a[3], a[4], a[5], a[7], kind, m.el if last and el == "fiz" else el, last); landed(L, a, last))
func landed(_L: Array, _a: Array, _last: bool) -> void: pass
func rate() -> float: return 1.0
func air() -> void:
	# plunge: straight down, area on landing
	h.act("dive", "s_air", .16, 1.2); h.float_ = true; h.lunge = Vector3.ZERO; h.lunge_t = .14
	h.after(.15, func(): h.float_ = false; h.velocity.y = -30.0; h.lunge = Vector3.DOWN * 30.0 + h.fwd() * 5.0; h.float_ = true; h.lunge_t = 1.0)
	for i in 30: h.after(.18 + i * .033, func():
		if h.st == "dive" and (h.is_on_floor() or _near_ground()): h.ev.clear(); h.float_ = false; h.lunge_t = 0.0; h.velocity = Vector3.ZERO; plunge_hit(); h.dur = h.t + .30; h.cancel_t = h.t + .12)
	h.after(1.18, func(): h.float_ = false; h.lunge_t = 0.0)
func _near_ground() -> bool: return not h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(h.global_position + Vector3.UP * .5, h.global_position + Vector3.DOWN * .7, 1)).is_empty()
func plunge_hit() -> void: h.area(h.global_position + Vector3.UP * .5, 3.6, 1.1, 24.0, "hold"); Fx.element_burst(h.global_position, m.el, 3.8); Sfx.at("slam", h.global_position, -4.0); h.cam.shake(.35)
func counter_hit() -> void:
	# after a perfect dodge: always the finisher, twice as hard
	var a: Array = C[-1].duplicate(); a[3] *= 1.7; a[6] = 6.0; combo = 0; h.iframe = maxf(h.iframe, .4); swing(a, true, "hold", m.el); h.counter = 0.0
func entry() -> void: var a: Array = C[-1]; combo = 0; swing(a, true, "attack", m.el)
# --- hold / skill / ult
func hold_start() -> void: pass
func hold(_dt: float) -> void: pass
func hold_end() -> void: pass
func hold_cancel() -> void: pass
func use_skill() -> void: m.scd = DB.HEROES[id].cd; skill(); Game.inst.stat("skill", 1)
func skill() -> void: pass
func ult() -> void: pass
## Shared opening of every ultimate: name card, close-up, frozen world. `go` runs when the camera pulls back.
func ult_open(pose: String, total: float, go: Callable, at := .95, expr := "ofke") -> void:
	h.act("ult", "", .1, total); h.cancel_t = total; h.god_t = total + .25; Enemy.slow(at + .35, .0); h.vis.play(pose, .08, 1.0, -1.0, true); h.vis.face(expr); Game.inst.ult_show(id, DB.HEROES[id].ult); Sfx.play("ult"); Fx.tint = P()[1]; Fx.hold.focus = .85
	var b := h.bas(); var hd: Vector3 = h.global_position + Vector3.UP * (cv.height * .90); h.cam.set_cine(hd + b * Vector3(-.55, -.12, 1.15), hd + b * Vector3(.10, -.03, 0), 34.0); h.cam.track(func(): return cv.bone_pos("Head") + Vector3.UP * .07, hd); h.after(.03, func(): h.cam.set_cine(hd + b * Vector3(-.85, -.05, 1.45), hd + b * Vector3(.16, -.05, 0), 30.0, true))
	Fx.ps("motes", P(), h.mid(), 1.6); Fx.mark(h.global_position, col(), 1, 3.2, at + .6)
	h.after(at, func(): Fx.hold.focus = 0.0; h.cam.end_cine(); h.vis.face("kizgin"); Fx.pulse("flash", .5); Fx.pulse("lines", 1.0); Game.inst.stat("ult", 1); go.call())
	h.after(total - .05, func(): h.vis.face(""))

# ================================================================ LÂL — marks every wound, then collects the last breath
class KLal extends Kit:
	var bell: Node3D; var bell_t := 0.0; var echoes := 0
	func landed(L: Array, a: Array, last: bool) -> void:
		if bell_t > 0.0 and L.size(): var c := cv.cur; var b := h.bas(); var p := h.global_position; h.later(.42, func(): _echo(p, b, c, a, last))
	func on_hit(e: Enemy, kind: String, _a: float) -> void: if kind in ["attack", "skill"]: e.mark("nefes", 1, 5)
	func _echo(p: Vector3, b: Basis, c: String, a: Array, last: bool) -> void:
		if not is_instance_valid(bell): return
		bell.ring(); var q := DB.plane(c); Fx.sweep(p + Vector3.UP * 1.05 + b.z * .3, b * q[0], b * q[1], Color(1, .28, .10), a[4] * .9, 210.0, .34, last); Sfx.at("bell", bell.global_position, -14.0)
		for e in Enemy.all.duplicate(): if is_instance_valid(e) and e.alive() and ((e.global_position - p) * Vector3(1, .3, 1)).length() < a[4] + e.rad + .8: h.deal(e, "isima", a[3] * .5, 4.0, "echo"); e.mark("nefes", 1, 5)
	func tick(dt: float, _on: bool) -> void: combo_t -= dt; if bell_t > 0.0: bell_t -= dt; if bell_t <= 0.0 and is_instance_valid(bell): bell.fade(); bell = null
	func hold_start() -> void:
		h.act("hold", "", .05, .5); h.vis.play("cidle_lal", .08); h.vis.strike("s_st", .34, .10); Fx.ps("motes", P(), h.mid(), .8); Sfx.at("charge", h.global_position, -8.0); h.after(.20, func(): _last_breath()); h.armor = .5
	func _last_breath() -> void:
		h.holding = false; h.press_t = -1.0; var e := h.find_target(15.0); h.target = e; var a := h.mid(); var d := h.fwd()
		if e: h.face_to(e.global_position); d = ((e.global_position - h.global_position) * Vector3(1, 0, 1)).normalized()
		var L := (h.global_position.distance_to(e.global_position) + e.rad + 1.8) if e else 7.0; var from := h.global_position; h.iframe = .45; h.vis.ghost(P()[1], .5); h.blink_to(from + d * L); h.vis.ghost(P()[2], .35); h.vis.strike("s_c", .02, .02); h.t = .2; h.dur = .62; h.cancel_t = .42; Sfx.at("dash_cut", a, -1.0)
		var b := h.mid(); Fx.ribbon(a, b, [Color(.4, .02, 0), Color(1, .3, .08), Color(1, .95, .8)], .26, .30); Fx.ribbon(a + d * .5, b + d * 1.5, [P()[1], P()[2], Color.WHITE], .05, .5); Fx.pulse("lines", .8); Fx.pulse("split", .5)
		for o in Enemy.all.duplicate():
			if not is_instance_valid(o) or not o.alive() or Geometry3D.get_closest_point_to_segment(o.mid(), a, b).distance_to(o.mid()) > o.rad + 1.3: continue
			var n: int = o.marks_of("nefes"); h.deal(o, "isima", .9, 20.0, "hold", true); o.clear_marks(); if n >= 5: Enemy.slow(.55, .08); h.cam.shake(.3)
			for i in n: h.later(.16 + i * .07, func(): _sever(o, i == n - 1))
		h.stop(.06)
	func _sever(o: Enemy, last: bool) -> void:
		if not is_instance_valid(o): return
		var r := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-.4, .4)).normalized() * (1.7 + o.rad) * (1.5 if last else 1.0); Fx.ribbon(o.mid() - r, o.mid() + r, [Color(.5, .05, 0), Color(1, .45, .12), Color(1, 1, .92)], .12 if last else .07, .22); Fx.ps("sparks", P(), o.mid(), 1.2 if last else .8); Sfx.at("hit_h" if last else "hit", o.global_position, -5.0); var was := o.alive(); h.deal(o, "isima", 1.5 if last else .85, 26.0 if last else 6.0, "hold", last)
		if was and not o.alive(): h.heal(.10, m); m.en = minf(100.0, m.en + 12.0); Fx.ps("isima", P(), o.global_position + Vector3.UP, 1.4); Sfx.at("breath", o.global_position, -6.0)
	func skill() -> void:
		h.act("skill", "powerup", .20, .5); h.after(.18, func():
			if is_instance_valid(bell): bell.fade()
			bell = Prop.bell(); Game.inst.add_child(bell); bell.global_position = h.global_position + h.fwd() * .9; bell_t = 10.0; Sfx.at("bell", bell.global_position); h.area(bell.global_position, 5.0, 1.1, 24.0, "skill"); Fx.element_burst(bell.global_position, "isima", 5.0); Fx.mark(bell.global_position, col(), 1, 5.0, 1.6))
	func ult() -> void:
		if is_instance_valid(bell): bell.visible = false; h.later(2.6, func(): if is_instance_valid(bell): bell.visible = true) # out of the lens
		ult_open("cry", 3.35, _agit, 1.0, "agla")
	func _agit() -> void:
		h.vis.visible = false; Fx.hold.slow = .9; var c := h.global_position; var L := Enemy.all.filter(func(e): return e.alive() and e.global_position.distance_to(c) < 15.0 + e.rad); h.cam.set_cine(c + h.bas() * Vector3(-2.4, 1.5, -3.6), c + h.bas() * Vector3(.2, 1.25, 4.0), 56.0, false, h.bas() * Vector3(.5, .12, .35)); Enemy.slow(1.9, 0.0)
		for i in 11: h.after(1.0 + i * .085, func():
			var ang := randf() * TAU; var o := c + h.fwd() * 3.0 + Vector3.UP * randf_range(.6, 1.9); var d := Vector3(cos(ang), randf_range(-.28, .28), sin(ang)) * 9.0; Fx.ribbon(o - d, o + d, [Color(.4, .03, 0), Color(1, .35, .1), Color(1, .97, .85)], .22, .46); Fx.ribbon(o - d * .8, o + d * .8, [P()[2], Color.WHITE, Color.WHITE], .05, .7); Fx.ps("sparks", P(), o, 1.3); Sfx.play("swing_h", -7.0, randf_range(1.0, 1.4)); h.cam.shake(.10))
		h.after(2.05, func(): h.vis.visible = true; h.vis.play("kneel", 0.0); h.vis.face("kapali"); Sfx.play("sheath"); h.cam.set_cine(h.mid() + h.bas() * Vector3(1.1, .1, 1.9), h.mid() + Vector3.UP * .1, 36.0))
		h.after(2.5, func():
			h.cam.end_cine(); Fx.hold.slow = 0.0; Fx.pulse("flash", .9); Fx.pulse("split", 1.0); h.cam.shake(.9); Sfx.play("bell"); Fx.element_burst(c + h.fwd() * 3.0, "isima", 11.0)
			for e in L: if is_instance_valid(e) and e.alive(): var n: int = e.marks_of("nefes"); e.clear_marks(); h.deal(e, "isima", 7.5 + n * .9, 120.0, "ult", true))
	func gauge() -> Dictionary: var e := h.target; var n: int = e.marks_of("nefes") if e and is_instance_valid(e) else 0; return {"v": n / 5.0, "seg": 5, "c": Color(1, .5, .16), "txt": "%.0f" % bell_t if bell_t > 0.0 else ""}

# ================================================================ NİHAN — mirror selves repeat, trade places, shatter
class KNihan extends Kit:
	var mir: Array[Mirror] = []
	func _clean() -> void: mir = mir.filter(func(x): return is_instance_valid(x) and not x.dead)
	func add_mirror(p: Vector3, life := 9.0) -> void:
		_clean(); if mir.size() >= 2: mir.pop_front().shatter(false)
		var x := Mirror.new(); Game.inst.add_child(x); x.setup(self, p, h.yaw, life); mir.append(x)
	func tick(dt: float, _on: bool) -> void: combo_t -= dt; _clean()
	func landed(_L: Array, _a: Array, _last: bool) -> void: pass
	func swing(a: Array, last := false, kind := "attack", el := "fiz") -> void:
		super.swing(a, last, kind, el); _clean(); for i in mir.size(): mir[i].copy(a, last, .10 + i * .07)
	func on_perfect(_s: Node3D) -> void: add_mirror(h.global_position, 7.0)
	func skill_ready() -> bool: _clean(); return m.scd <= 0.0 or mir.size() >= 2
	func use_skill() -> void:
		_clean()
		if mir.size() >= 2: # trade places with the farther self
			var f: Mirror = mir[0] if mir[0].global_position.distance_to(h.global_position) > mir[1].global_position.distance_to(h.global_position) else mir[1]; var p := f.global_position; var q := h.global_position; var y := f.rotation.y
			h.act("skill", "", .02, .22); Fx.ps("bosluk", P(), h.mid(), 1.0); Fx.ps("bosluk", P(), p + Vector3.UP, 1.0); f.global_position = q; f.rotation.y = h.yaw; h.global_position = p; h.yaw = y; h.reset_physics_interpolation(); h.iframe = .4; Sfx.at("blink", p); h.area(q + Vector3.UP, 3.0, .9, 16.0, "skill"); h.area(p + Vector3.UP, 3.0, .9, 16.0, "skill"); Fx.pulse("split", .8); return
		m.scd = DB.HEROES[id].cd; Game.inst.stat("skill", 1); h.act("skill", "s_knife", .12, .34); add_mirror(h.global_position + h.bas() * Vector3(1.3 if mir.size() % 2 == 0 else -1.3, 0, .4)); Sfx.at("blink", h.global_position); Fx.ps("ringb", P(), h.mid(), 2.0); h.area(h.mid() + h.fwd(), 2.8, .7, 12.0, "skill")
	func hold_start() -> void:
		_clean(); h.holding = false; h.press_t = -1.0; var e := h.find_target(16.0); h.target = e
		if mir.is_empty(): # no selves left: a fan of thrown knives
			h.act("hold", "throw", .16, .46); h.after(.15, func(): Sfx.at("swing", h.global_position, -2.0); for i in 5: Shot.fire(h, h.mid() + h.fwd() * .5, h.fwd().rotated(Vector3.UP, (i - 2) * .13), 34.0, .34, 6.0, "bosluk", "hold", .16)); return
		h.act("hold", "s_cross", .20, .55); var n := mir.size(); var L := mir.duplicate(); mir.clear(); for x in L: x.launch(e, h.fwd())
		h.after(.24, func(): if e and is_instance_valid(e): h.area(e.mid(), 2.6, .5 * n, 18.0, "hold"))
	func ult() -> void: ult_open("victory", 3.0, _binyuz, 1.0, "alay")
	func _binyuz() -> void:
		var e := h.find_target(18.0); var c := e.global_position if e else h.global_position + h.fwd() * 4.0; h.vis.visible = false; Enemy.slow(1.55, .03); h.cam.set_cine(c + h.bas() * Vector3(-4.6, 3.4, -6.4), c + Vector3.UP * .9, 52.0); var L := []
		for i in 8: var a := TAU * i / 8.0; var x := Mirror.new(); Game.inst.add_child(x); var p := c + Vector3(cos(a), 0, sin(a)) * 4.8; x.setup(self, p, atan2(c.x - p.x, c.z - p.z), 3.2, true); x.visible = false; L.append(x); h.after(1.02 + i * .06, func(): if is_instance_valid(x): x.visible = true; Fx.ps("bosluk", P(), p + Vector3.UP, .8); Sfx.play("blink", -12.0, 1.0 + i * .06))
		for i in 8: h.after(1.62 + i * .07, func(): if is_instance_valid(L[i]): var x: Mirror = L[i]; var p: Vector3 = x.global_position; var q := c + (c - p) * .8; x.global_position = q; x.anim("s_cross_m" if i % 2 else "s_cross"); Fx.ribbon(p + Vector3.UP * 1.1, q + Vector3.UP * 1.1, P(), .22, .32); Sfx.play("swing_h", -8.0, 1.2); h.cam.shake(.14); h.area(c + Vector3.UP, 5.0, .75, 14.0, "ult"))
		h.after(2.35, func():
			for x in L: if is_instance_valid(x): x.shatter(false)
			h.vis.visible = true; h.blink_to(c - h.fwd() * 2.2); h.cam.end_cine(); h.vis.strike("s_cross", .10); Fx.element_burst(c, "bosluk", 9.0); h.area(c + Vector3.UP, 8.0, 3.6, 90.0, "ult"); Fx.pulse("flash", .5); Sfx.play("break"); add_mirror(h.global_position + h.bas() * Vector3(1.5, 0, 0)); add_mirror(h.global_position + h.bas() * Vector3(-1.5, 0, 0)))
	func leave() -> void: pass
	func gone() -> void: for x in mir: if is_instance_valid(x): x.queue_free()
	func gauge() -> Dictionary: return {"v": mir.size() / 2.0, "seg": 2, "c": Color(.95, .25, .6), "txt": "DEĞİŞ" if mir.size() >= 2 else ""}

# ================================================================ YAREN — magazine, perfect reload, run and gun, traps
class KYaren extends Kit:
	const MAG := 8; const RT := .95
	var ammo := 8; var rl := 0.0; var hot := 0; var side := 0; var idle := 0.0; var cool := 0.0
	func max_jumps() -> int: return 3
	func stride(spr: bool) -> float: return 7.2 if spr else 4.7
	func carry() -> Dictionary: return {"aim_r": 1.0, "aim_l": 1.0} if h.aim_t > 0.0 and h.st in ["move", "air"] else {}
	func tick(dt: float, on: bool) -> void:
		cool -= dt; idle += dt
		if on and h.st in ["move", "air"] and h.press_t > 0.0 and Inp.held("attack") and cool <= 0.0 and rl <= 0.0 and h.press_t < hold_after(): pass
		if rl > 0.0:
			rl -= dt * (1.0 if on else 2.0); if rl <= 0.0: ammo = MAG; if on: Sfx.play("reload_ok", -8.0)
		elif ammo < MAG and idle > 1.4: _reload()
		if h.aim_t > 0.0 and on and h.target and is_instance_valid(h.target) and h.target.alive() and h.st == "move" and h.wish().length() < .2: h.face_to(h.target.global_position, 1.0 - exp(-18.0 * dt))
	func _reload() -> void: if rl <= 0.0: rl = RT; hot = 0; Sfx.at("reload", h.global_position, -6.0)
	func on_press() -> bool:
		if rl > 0.0: # sweet spot between 45 % and 72 % of the reload
			var k := 1.0 - rl / RT
			if k > .45 and k < .72: rl = 0.0; ammo = MAG; hot = MAG; Sfx.play("perfect", -6.0); Fx.ps("ringb", P(), h.mid(), 1.6); Fx.number(h.mid() + Vector3.UP * .8, 0, DB.EL.akim.c, true, "TAM ŞARJ")
			elif k > .15: rl = minf(RT, rl + .25); Sfx.play("ui_back", -8.0)
			return true
		if h.st not in ["move", "air", "glide"] and not h.can_act(): return false
		if h.st in ["attack", "skill", "hold", "dodge"]: h.end_action()
		if cool > 0.0: return false
		_shot(); return true
	func _shot() -> void:
		if ammo <= 0: _reload(); return
		ammo -= 1; idle = 0.0; cool = .13; h.show_t = 6.0; h.aim_t = .9; h.vis.show_weapon(true); var e := h.find_target(28.0); h.target = e; side = 1 - side; var mv := h.wish().length() > .2 or h.st == "air"
		if e and not mv: h.face_to(e.global_position, .7); h.vis.play("cidle_yaren", .08)
		var from: Vector3 = cv.bone_pos("R_Hand" if side == 0 else "L_Hand") + h.fwd() * .25; var to := e.mid() if e else h.mid() + h.fwd() * 22.0; var boosted := hot > 0; if boosted: hot -= 1
		_ray(from, to, e, .62 if boosted else .40, 6.0, "akim" if boosted or ammo == 0 else "fiz", "attack", .11 if boosted else .06); Net.act("shoot", .03, "akim", false); h.cam.kick = 1.2; if ammo <= 0: _reload()
	func _ray(from: Vector3, to: Vector3, e: Enemy, mult: float, po: float, el: String, kind: String, w: float) -> void:
		var r := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(h.mid(), to, 1)); var ok := r.is_empty(); if not ok: to = r.position
		Fx.ribbon(from, to, P(), w, .12); Fx.ps("star", P(), from, .8); Fx.light(from, P()[1], 3.5, 5.0, .08); Sfx.at("shot", from, -7.0)
		if e and ok: h.deal(e, el, mult, po, kind)
		else: Fx.ps("sparks", P(), to, .6)
	func press() -> void: _shot()
	func air() -> void: _shot()
	func swing(_a: Array, _last := false, _k := "attack", _e := "fiz") -> void: _shot()
	func counter_hit() -> void: ammo = MAG; hot = MAG; rl = 0.0; h.counter = 0.0; h.act("skill", "shoot2", .06, .4); for i in 5: h.after(.06 + i * .055, func(): _shot())
	func entry() -> void: ammo = MAG; rl = 0.0; h.act("skill", "shoot2", .05, .35); for i in 3: h.after(.05 + i * .06, func(): _shot())
	func can_hold() -> bool: return rl <= 0.0
	func hold_start() -> void: h.act("hold", "aim", .10, 9.0); h.target = h.find_target(30.0); Sfx.at("charge", h.global_position, -8.0); Fx.ps("motes", P(), h.mid(), .7)
	func hold(dt: float) -> void: aim_(dt, 12.0); if h.t > .42: h.holding = false; h.press_t = -1.0; hold_end()
	func hold_end() -> void:
		# everything in line is pierced; three rounds become one
		var full := h.t > .38; var n := mini(ammo, 3); if n == 0: h.end_action(); _reload(); return
		ammo -= n; idle = 0.0; h.act("hold", "shoot2", .05, .42, -1.6); h.after(.05, func():
			var a := h.mid() + h.fwd() * .4; var b := a + h.fwd() * 32.0; if h.target and is_instance_valid(h.target): b = a + (h.target.mid() - a).normalized() * 32.0
			var r := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)); if r: b = r.position
			Fx.bolt(a, b, P(), .55, .30); Fx.ribbon(a, b, P(), .45 if full else .2, .30); Fx.ps("star", P(), a, 2.6); Sfx.at("rail", a, -2.0); h.cam.shake(.35); h.cam.punch(-h.fwd(), .2); var hit := false
			for e in Enemy.all.duplicate(): if is_instance_valid(e) and e.alive() and Geometry3D.get_closest_point_to_segment(e.mid(), a, b).distance_to(e.mid()) < e.rad + .5: h.deal(e, "akim", (.95 if full else .5) * n * (1.25 if hot > 0 else 1.0), 11.0 * n, "hold", true); hit = true
			if hit: h.stop(.05)
			if ammo <= 0: _reload())
	func hold_cancel() -> void: h.press_t = -1.0
	func skill() -> void:
		var p := h.global_position; h.act("skill", "flip", .10, .46); h.lunge = -h.fwd() * 9.0 + Vector3.UP * 4.5; h.lunge_t = .34; h.float_ = true; h.iframe = .35; h.after(.34, func(): h.float_ = false); h.after(.02, func(): var x := Trap.new(); Game.inst.add_child(x); x.setup(h, m, p); Sfx.at("trap", p)); ammo = MAG; rl = 0.0
	func ult() -> void: ult_open("yell", 3.2, _storm, .9, "gul")
	func _storm() -> void:
		h.vis.visible = false; Fx.hold.lines = .5; var c := h.global_position; var pts := []; h.cam.set_cine(c + h.bas() * Vector3(2.4, 2.3, -4.4), c + h.bas() * Vector3(-.2, 1.0, 4.0), 58.0, false, h.bas() * Vector3(-.7, .25, .3)); Fx.hold.slow = .55; var last := [h.mid()]
		for i in 13: h.after(.98 + i * .13, func():
			var L := Enemy.all.filter(func(e): return e.alive() and e.global_position.distance_to(c) < 17.0); var q: Vector3 = (L[i % L.size()] as Enemy).mid() if L.size() else c + h.fwd() * 5.0 + Vector3(randf_range(-6, 6), 1, randf_range(-6, 6)); var off := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 2.4; Fx.bolt(last[0], q + off, P(), .62, .34); Fx.ribbon(last[0], q + off, P(), .20, .42); Fx.ps("sparks", P(), q, 1.4); if i % 3 == 0: Fx.bolt(q + Vector3(randf_range(-2, 2), 16, randf_range(-1, 3)), Vector3(q.x, c.y, q.z), P(), .9, .3)
			last[0] = q + off; Sfx.play("shot2", -8.0, 1.0 + i * .04); h.cam.shake(.12); h.area(q, 2.8, .72, 12.0, "ult", "akim", i % 4 == 3))
		h.after(2.75, func():
			Fx.hold.lines = 0.0; Fx.hold.slow = 0.0; h.vis.visible = true; h.cam.end_cine(); h.vis.play("land", 0.0); var q := c + h.fwd() * 4.0; for i in 6: var a := i * TAU / 6.0; Fx.bolt(q + Vector3(cos(a) * 2, 15, sin(a) * 2), q + Vector3(cos(a), 0, sin(a)) * 5.0, P(), .8, .4, i * .03)
			Fx.element_burst(q, "akim", 9.0); h.area(q + Vector3.UP, 9.5, 3.8, 90.0, "ult", "akim"); Sfx.play("react"); Fx.pulse("flash", .7); ammo = MAG; hot = MAG; rl = 0.0)
	func gauge() -> Dictionary: return {"v": ammo / float(MAG), "seg": MAG, "c": Color(.6, .9, 1.0) if hot <= 0 else Color(1, .95, .5), "txt": "", "reload": 1.0 - rl / RT if rl > 0.0 else -1.0}

# ================================================================ TOMRİS — heat builds with every blow; the furnace burns her too
class KTomris extends Kit:
	var heat := 0.0; var over := 0.0; var lvl := 0; var cool := 0.0; var glow: OmniLight3D
	func stride(_s: bool) -> float: return 5.4
	func dash_clip() -> String: return "shdash"
	func carry() -> Dictionary: return {"shoulder": 1.0} if h.st == "move" and h.gspd > 2.0 else {}
	func power(_e: Enemy, _k: String) -> float: return 1.42 if over > 0.0 else 1.0 + heat * .0015
	func rate() -> float: return 1.18 if over > 0.0 else 1.0
	func landed(L: Array, a: Array, last: bool) -> void:
		if L.size(): add(7.0 + L.size() * 2.0 + (8.0 if last else 0.0))
		if over > 0.0: var p: Vector3 = h.global_position + h.fwd() * a[4] * .7; Fx.ps("kor", P(), p + Vector3.UP * .4, 1.4); h.area(p + Vector3.UP * .5, 2.4, .30, 6.0, "echo", "kor", false)
	func swing(a: Array, last := false, kind := "attack", el := "fiz") -> void: super.swing(a, last, kind, "kor" if over > 0.0 else el)
	func add(v: float) -> void:
		cool = 4.0; if over > 0.0: return
		heat = minf(100.0, heat + v); if heat >= 100.0: over = 9.0; Sfx.play("ignite"); Fx.element_burst(h.global_position, "kor", 5.0); Game.inst.callout("KOR KESİLDİ", "kor"); h.cam.shake(.4)
	func on_hurt(a: float, _f: Vector3, _s: Node3D) -> float: add(6.0); return a * (.75 if over > 0.0 or h.st == "hold" else 1.0)
	func tick(dt: float, on: bool) -> void:
		combo_t -= dt; cool -= dt
		if over > 0.0:
			over -= dt; heat = 100.0 * over / 9.0; if m.hp > m.mhp * .12: m.hp -= m.mhp * .012 * dt
			if on and randf() < dt * 14.0: Fx.ps("embers", P(), h.mid(), .5, Vector3.UP, 40.0, .3)
		elif cool <= 0.0: heat = maxf(0.0, heat - 14.0 * dt)
		if on: cv.tint(Color(1, .22, .02, .22 + sin(Time.get_ticks_msec() * .012) * .08) if over > 0.0 and on else Color(0, 0, 0, 0))
	func leave() -> void: cv.tint(Color(0, 0, 0, 0))
	func hold_start() -> void: h.act("hold", "s_to", 1.0, 9.0); h.vis.ap.speed_scale = .16; lvl = 0; h.armor = 9.0; Sfx.at("charge", h.global_position, -4.0)
	func hold(dt: float) -> void:
		h.armor = .4; var l := mini(3, int(h.t / .42)); if h.t > .22: h.vis.ap.speed_scale = .02
		if l > lvl: lvl = l; Fx.ring(h.global_position, col(), 1.6 + l * 1.1, .4); Fx.ps("embers", P(), h.mid(), .8 + l * .4); Sfx.at("charge", h.global_position, -6.0 + l * 2.0, .9 + l * .2); h.cam.shake(.08 * l); add(4.0)
		if h.t > 2.0: h.holding = false; h.press_t = -1.0; hold_end()
		elif h.target and is_instance_valid(h.target): h.face_to(h.target.global_position, 1.0 - exp(-6.0 * dt))
	func hold_end() -> void:
		var l := maxi(lvl, 0); h.act("hold", "s_to", .15, .66, 3.0 + l); h.armor = .5; h.after(.12, func(): h.swoosh("s_to", 4.6, true)); h.after(.15, func():
			var p := h.global_position + h.fwd() * 2.4; h.area(p + Vector3.UP * .5, 2.6 + l * .8, 1.2 + l * 1.05, 26.0 + l * 22.0, "hold", "kor"); Fx.element_burst(p, "kor", 3.0 + l * 1.4); Sfx.at("slam", p); h.cam.shake(.25 + l * .2); h.stop(.05 + l * .02)
			if l >= 3: for i in 4: h.later(.09 * (i + 1), func(): var q := p + h.fwd() * (2.6 + i * 2.6); Fx.element_burst(q, "kor", 3.2); h.area(q + Vector3.UP * .5, 2.8, .7, 18.0, "hold", "kor"); Sfx.at("slam", q, -6.0)))
	func hold_cancel() -> void: h.vis.ap.speed_scale = 1.0
	func skill() -> void:
		# dragon breath: spends the furnace
		var q := heat; if over > 0.0: q = 100.0
		h.act("skill", "roar", .22, 1.15); h.armor = 1.2; h.vis.face("ofke"); heat = 0.0; over = 0.0; Sfx.at("fire", h.global_position)
		for i in 7: h.after(.22 + i * .10, func():
			var o := cv.bone_pos("Head") + h.fwd() * .35; Fx.ps("kor", P(), o + h.fwd() * 1.2, 1.7, (h.fwd() - Vector3.UP * .10).normalized(), 20.0, 1.7); Fx.ps("embers", P(), o + h.fwd() * 3.0, 1.2); Fx.light(o + h.fwd() * 4.0, P()[1], 10.0, 14.0, .2); h.cam.shake(.10)
			for e in Enemy.all.duplicate(): if is_instance_valid(e) and e.alive(): var to: Vector3 = (e.global_position - h.global_position) * Vector3(1, 0, 1); if to.length() < 8.5 + e.rad and rad_to_deg(h.fwd().angle_to(to.normalized())) < 34.0: h.deal(e, "kor", .22 + q * .0065, 7.0, "skill"); e.effect("dot", 4.0, m.st.atk * (.10 + q * .002)))
		h.after(1.1, func(): h.vis.face(""))
	func ult() -> void: ult_open("roar", 3.3, _meteor, 1.0, "ofke")
	func _meteor() -> void:
		var e := h.find_target(20.0); var c := e.global_position if e else h.global_position + h.fwd() * 6.0; h.float_ = true; h.lunge = Vector3.UP * 26.0; h.lunge_t = .5; h.vis.play("fly_super", .05); Fx.ps("kor", P(), h.global_position, 2.4); Fx.ring(h.global_position, col(), 6.0, .5); h.cam.set_cine(c + h.bas() * Vector3(-5.5, 1.2, -9.0), c + Vector3.UP * 7.0, 60.0, true); Sfx.play("roar", -2.0); Fx.telegraph(c, 0.0, 7.0, 360.0, .95)
		h.after(1.55, func(): h.vis.visible = false; Fx.pulse("lines", 1.0))
		h.after(1.85, func(): var a := c + Vector3(-9, 30, -9); Fx.ribbon(a, c, P(), 1.7, .55); Fx.ribbon(a, c, [P()[1], P()[2], Color.WHITE], .45, .4))
		h.after(2.05, func(): h.float_ = false; h.lunge_t = 0.0; h.global_position = c - h.fwd() * 1.6 + Vector3.UP * .1; h.reset_physics_interpolation(); h.vis.visible = true; h.vis.strike("s_gp", .02, .0); Fx.element_burst(c, "kor", 12.0); Fx.mark(c, col(), 2, 9.0, 4.0); Fx.pulse("flash", .55); Fx.pulse("split", 1.0); h.cam.shake(1.1); Sfx.play("slam", 3.0); Sfx.play("react"); h.area(c + Vector3.UP, 9.0, 9.5, 140.0, "ult", "kor"); heat = 100.0; over = 9.0)
		h.after(2.7, func(): h.cam.end_cine())
	func gauge() -> Dictionary: return {"v": heat / 100.0, "seg": 1, "c": Color(1, .35, .06) if over <= 0.0 else Color(1, .85, .4), "txt": "KOR" if over > 0.0 else "", "lvl": lvl if h.st == "hold" else 0}

# ================================================================ SERA — seeds first, bloom later
class KSera extends Kit:
	var seeds: Array[Seed] = []; var ring: Node3D
	func dash_clip() -> String: return "dodge_l"
	func carry() -> Dictionary: return {"pole": 1.0} if h.st in ["move"] and h.show_t > 0.0 else {}
	func _clean() -> void: seeds = seeds.filter(func(x): return is_instance_valid(x) and not x.used)
	func plant(p: Vector3) -> void:
		_clean(); if seeds.size() >= 6: seeds.pop_front().wither()
		var g := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 5.0, 1)); if g: p = g.position
		var x := Seed.new(); Game.inst.add_child(x); x.global_position = p; seeds.append(x); Fx.ps("filiz", P(), p + Vector3.UP * .2, .5, Vector3.UP, 60.0, .4)
	func tick(dt: float, _on: bool) -> void: combo_t -= dt
	func swing(a: Array, last := false, kind := "attack", el := "fiz") -> void:
		if a[0] != "spell": super.swing(a, last, kind, el); return
		h.act("attack", "spell", a[2], a[1]); h.after(a[2], func():
			Sfx.at("magic", h.global_position, -9.0); var d := h.fwd(); var from := h.mid() + d * .6; if h.target and is_instance_valid(h.target): d = (h.target.mid() - from).normalized()
			Shot.fire(h, from, d, 30.0, a[3], a[7], "filiz" if combo % 3 == 0 else "fiz", "attack", .22, func(p): plant(p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))))
	func landed(L: Array, _a: Array, last: bool) -> void: if L.size(): plant((L[0] as Enemy).global_position + Vector3(randf_range(-1.4, 1.4), 0, randf_range(-1.4, 1.4))); if last: plant(h.global_position + h.fwd() * 2.0)
	func hold_start() -> void:
		_clean(); h.holding = false; h.press_t = -1.0; h.act("hold", "powerup", .18, .55); Sfx.at("bloom", h.global_position, -2.0); var L := seeds.duplicate(); seeds.clear(); if L.is_empty(): h.after(.18, func(): for i in 3: plant(h.global_position + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 2.2)); return
		for i in L.size(): h.after(.18 + i * .06, func(): if is_instance_valid(L[i]): _bloom(L[i]))
	func _bloom(x: Seed) -> void:
		var p := x.global_position; var ripe := x.ripe(); x.open(); h.area(p + Vector3.UP * .4, 3.2 if ripe else 2.0, 1.15 if ripe else .45, 20.0 if ripe else 8.0, "hold", "filiz", ripe); Fx.ps("filiz", P(), p + Vector3.UP * .3, 1.4 if ripe else .8, Vector3.UP, 70.0); Sfx.at("pop", p, -6.0)
		if ripe: Fx.ring(p, col(), 3.2, .4); Fx.ribbon(p + Vector3.UP * .4, h.mid(), P(), .10, .5); h.heal_all(.028)
	func skill() -> void:
		h.act("skill", "pray", .24, .62); h.after(.24, func():
			if is_instance_valid(ring): ring.queue_free()
			var r := Zone.new(); ring = r; Game.inst.add_child(r); r.setup(h, m, h.global_position, "root", 6.0, 8.0); Sfx.at("bloom", h.global_position); Fx.element_burst(h.global_position, "filiz", 6.0); h.area(h.global_position + Vector3.UP, 6.0, .9, 20.0, "skill"); for i in 4: plant(h.global_position + Vector3(cos(i * 1.57 + .7), 0, sin(i * 1.57 + .7)) * 3.6))
	func ult() -> void: ult_open("meditate", 3.6, _autumn, 1.05, "kapali")
	func _autumn() -> void:
		var c := h.global_position; h.vis.face("mutlu"); var tr := Prop.ghost_tree(); Game.inst.add_child(tr); tr.global_position = c - h.fwd() * 1.2; h.cam.set_cine(c + h.bas() * Vector3(-3.2, 1.0, 9.5), c + Vector3.UP * 4.2, 52.0, true); Sfx.play("bloom", 2.0); Fx.mark(c, col(), 1, 9.0, 3.0)
		for i in 5: h.after(1.2 + i * .28, func(): Fx.ps("filiz", P(), c + Vector3.UP * 5.0, 2.8, Vector3.DOWN, 90.0, 2.0); Fx.ps("motes", P(), c + Vector3.UP * 2.0, 2.4); h.area(c + Vector3.UP, 11.0, .95, 18.0, "ult", "filiz", false))
		h.after(2.7, func():
			h.cam.end_cine(); Fx.element_burst(c, "filiz", 11.0); Fx.pulse("flash", .4); h.area(c + Vector3.UP, 11.0, 2.6, 60.0, "ult", "filiz")
			for o in h.team: if o.hp <= 0.0: o.hp = o.mhp * .45; Game.inst.note(G.hero_name(o.id) + " ayağa kalktı")
			h.heal_all(.42); h.buff.atk = 14.0; h.buff.atkv = .18; Sfx.play("heal"))
		h.later(7.0, func(): if is_instance_valid(tr): tr.fade())
	func gauge() -> Dictionary: _clean(); return {"v": seeds.size() / 6.0, "seg": 6, "c": Color(.45, .85, .35), "txt": "", "ripe": seeds.filter(func(x): return x.ripe()).size()}
	func gone() -> void: for x in seeds: if is_instance_valid(x): x.queue_free()

# ================================================================ LEYL — hangs stars, then aligns them
class KLeyl extends Kit:
	var stars: Array[Node3D] = []; var a0 := 0.0; var bob := 0.0
	func dash_clip() -> String: return ""
	func stride(_s: bool) -> float: return 8.0
	func lean() -> Vector2: return Vector2(0, clampf(h.gspd / 9.0, 0.0, 1.0) * .30 if h.st == "move" else 0.0)
	func tick(dt: float, on: bool) -> void:
		combo_t -= dt; a0 += dt * 1.6; bob += dt; for i in stars.size(): var s := stars[i]; if is_instance_valid(s): var a := a0 + TAU * i / maxi(1, stars.size()); s.visible = on; s.global_position = s.global_position.lerp(h.mid() + Vector3(cos(a) * 1.15, .55 + sin(a * 2.0 + bob) * .16, sin(a) * 1.15), 1.0 - exp(-12.0 * dt))
	func anim(_dt: float) -> void:
		cv.position.y = lerpf(cv.position.y, .16 + sin(bob * 1.7) * .05, .2) if h.st != "dead" else 0.0
		if h.st == "move": cv.play("levit" if h.gspd < 7.5 else "fly", .30, 1.0)
	func on_dash(_d: Vector3) -> void: Fx.ps("ayaz", P(), h.mid(), .7); cv.play("levit", .05)
	func add_star() -> void:
		if stars.size() >= 6: return
		var s := Prop.star(); Game.inst.add_child(s); s.global_position = h.mid(); stars.append(s)
	func swing(a: Array, _last := false, _kind := "attack", _el := "fiz") -> void:
		h.act("attack", a[0], a[2], a[1]); h.after(a[2], func():
			Sfx.at("star", h.global_position, -11.0, 1.0 + stars.size() * .06); var from := h.mid() + h.bas() * Vector3(-.5 if combo % 2 else .5, .5, .3); var d := h.fwd(); if h.target and is_instance_valid(h.target): d = (h.target.mid() - from).normalized()
			Shot.fire(h, from, d, 38.0, a[3], a[7], "ayaz" if combo % 3 == 0 else "fiz", "attack", .20, func(_p): add_star()))
	func counter_hit() -> void: for i in 6: add_star(); h.counter = 0.0; hold_start()
	func entry() -> void: for i in 2: add_star(); press()
	func hold_start() -> void:
		h.holding = false; h.press_t = -1.0; if stars.is_empty(): press(); return
		var L := stars.duplicate(); stars.clear(); var full := L.size() >= 6; h.act("hold", "blast", .14, .30 + L.size() * .07); var e := h.find_target(26.0); h.target = e; var pts := []
		for i in L.size():
			h.after(.12 + i * .065, func():
				var s: Node3D = L[i]; if not is_instance_valid(s): return
				var tg := e if e and is_instance_valid(e) and e.alive() else h.find_target(26.0); var q := tg.mid() if tg else h.mid() + h.fwd() * 14.0; pts.append(s.global_position); Fx.ribbon(s.global_position, q, P(), .20, .26); Fx.ps("star", P(), s.global_position, 1.5); Fx.ps("ayaz", P(), q, .7); Sfx.at("beam", s.global_position, -8.0, 1.0 + i * .08); h.cam.shake(.06); s.queue_free(); if tg: h.deal(tg, "ayaz", .62 + (.12 if full else 0.0), 9.0, "hold", i == 5))
		if full: h.after(.60, func():
			# the constellation closes: lines between six points, everything inside freezes
			var c := e.global_position if e and is_instance_valid(e) else h.global_position + h.fwd() * 8.0; var Q := []; for i in 6: Q.append(c + Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * 5.2 + Vector3.UP * .3)
			for i in 6: Fx.ribbon(Q[i], Q[(i + 2) % 6], P(), .14, .8); Fx.ribbon(Q[i], Q[i] + Vector3.UP * 4.0, P(), .3, .6, true)
			Fx.mark(c, col(), 1, 5.4, 1.4); Fx.element_burst(c, "ayaz", 5.6); Sfx.at("react", c); for x in h.area(c + Vector3.UP, 5.6, 1.9, 45.0, "hold", "ayaz"): if is_instance_valid(x): x.effect("freeze", 1.6))
	func skill() -> void: h.act("skill", "powerup", .22, .55); h.after(.22, func(): var z := Zone.new(); Game.inst.add_child(z); var e := h.target; z.setup(h, m, e.global_position if e and is_instance_valid(e) else h.global_position + h.fwd() * 5.0, "time", 6.0, 6.5); Sfx.at("time", z.global_position); for i in 2: add_star())
	func ult() -> void: ult_open("levit", 4.0, _eclipse, 1.05, "kapali")
	func _eclipse() -> void:
		var e := h.find_target(24.0); var c := e.global_position if e else h.global_position + h.fwd() * 7.0; var s := Prop.black_sun(); Game.inst.add_child(s); s.global_position = c + Vector3.UP * 11.0; h.cam.set_cine(c + h.bas() * Vector3(-7.5, 1.3, -11.0), c + Vector3.UP * 6.0, 62.0, true); Fx.hold.slow = .6; Sfx.play("time", 2.0); Enemy.slow(1.7, .25)
		for i in 9: h.after(1.3 + i * .13, func(): Fx.ribbon(c + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), c + Vector3.UP * 11.0, P(), .12, .4); for x in Enemy.all: if x.alive() and not x.boss and x.global_position.distance_to(c) < 13.0: x.pull(c, 7.0))
		h.after(2.6, func(): Fx.hold.slow = 0.0; Fx.ribbon(c + Vector3.UP * 14.0, c, P(), 5.0, .8, true); Fx.ribbon(c + Vector3.UP * 14.0, c, [P()[1], Color.WHITE, Color.WHITE], 1.8, .6, true); Fx.element_burst(c, "ayaz", 12.0); Fx.pulse("flash", 1.0); h.cam.shake(1.0); Sfx.play("react", 3.0); for x in h.area(c + Vector3.UP, 10.0, 9.0, 120.0, "ult", "ayaz"): if is_instance_valid(x): x.effect("freeze", 2.5))
		h.after(3.4, func(): h.cam.end_cine(); if is_instance_valid(s): s.fade(); for i in 6: add_star())
	func leave() -> void: for s in stars: if is_instance_valid(s): s.visible = false
	func gone() -> void: for s in stars: if is_instance_valid(s): s.queue_free()
	func gauge() -> Dictionary: return {"v": stars.size() / 6.0, "seg": 6, "c": Color(.6, .8, 1.0), "txt": "HİZALI" if stars.size() >= 6 else ""}

# ================================================================ MİRSA — the faster she hits, the faster she is; death costs a life
class KMirsa extends Kit:
	var tempo := 0.0; var lives := 3; var rush := 0.0; var charges := 2; var chg_t := 0.0; var claws: Array = []
	func speed() -> float: return 1.0 + tempo * .0025
	func rate() -> float: return 1.0 + tempo * .0045
	func stride(_s: bool) -> float: return 5.2
	func power(_e: Enemy, _k: String) -> float: return 1.0 + tempo * .002
	func setup() -> void: super.setup(); claws = Prop.claws(cv)
	func on_hit(_e: Enemy, k: String, _a: float) -> void: if k != "echo" and h.st != "hold": tempo = minf(100.0, tempo + (3.6 if k == "attack" else 6.0))
	func on_hurt(a: float, _f: Vector3, _s: Node3D) -> float: tempo = maxf(0.0, tempo - 30.0); return a
	func on_perfect(_s: Node3D) -> void: tempo = minf(100.0, tempo + 30.0)
	func on_down() -> bool:
		if lives <= 0: return false
		lives -= 1; m.hp = m.mhp * .40; h.god_t = 1.6; tempo = 100.0; h.ev.clear(); h.st = "skill"; h.t = 0.0; h.dur = .7; h.cancel_t = .4; cv.play("rise", .05, 2.2, -1.0, true); Fx.element_burst(h.global_position, "bosluk", 6.0); h.area(h.mid(), 6.0, 1.6, 60.0, "skill"); Enemy.slow(1.0, .1); Game.inst.callout("Bir can gitti · %d kaldı" % lives, "bosluk"); Sfx.play("meow"); return true
	func rest() -> void: lives = 3
	func tick(dt: float, on: bool) -> void:
		combo_t -= dt; if h.in_combat <= 0.0 or not on: tempo = maxf(0.0, tempo - 12.0 * dt)
		elif h.chain_t < 1.2: tempo = maxf(0.0, tempo - 9.0 * dt)
		if charges < 2: chg_t -= dt; if chg_t <= 0.0: charges += 1; chg_t = 4.0
		for c in claws: c.visible = on and (h.show_t > 0.0 or h.in_combat > 0.0)
	func can_hold() -> bool: return tempo > 18.0
	func hold_moves() -> bool: return true
	func hold_speed() -> float: return .8
	func hold_start() -> void: h.act("hold", "s_a", .04, 9.0); rush = 0.0; Fx.hold.lines = .35; Sfx.at("meow", h.global_position, -8.0)
	func hold(dt: float) -> void:
		tempo -= 34.0 * dt; rush -= dt; h.armor = .2; if h.target == null or not is_instance_valid(h.target) or not h.target.alive(): h.target = h.find_target(8.0)
		if h.target and is_instance_valid(h.target): h.face_to(h.target.global_position, .4); var gap := h.global_position.distance_to(h.target.global_position) - h.target.rad; if gap > 1.4: h.lunge = h.fwd() * 11.0; h.lunge_t = .05
		if rush <= 0.0:
			rush = .085; combo += 1; var c: String = ["s_k", "s_a_m", "s_k_m", "s_a"][combo % 4]; h.vis.strike(c, .045, .03); h.swoosh(c, 2.7); h.cleave(.30, 3.0, 150.0, 5.0, "hold", "bosluk" if combo % 3 == 0 else "fiz")
		if tempo <= 0.0: tempo = 0.0; h.holding = false; h.press_t = -1.0; hold_end()
	func hold_end() -> void: Fx.hold.lines = 0.0; h.act("hold", "s_cross", .10, .42, 2.0); h.after(.09, func(): h.swoosh("s_cross", 3.6, true)); h.after(.10, func(): h.cleave(1.25, 3.6, 260.0, 26.0, "hold", "bosluk", true))
	func hold_cancel() -> void: Fx.hold.lines = 0.0
	func skill_ready() -> bool: return charges > 0
	func use_skill() -> void:
		charges -= 1; if chg_t <= 0.0: chg_t = 4.0
		m.scd = 0.0; Game.inst.stat("skill", 1); var e := h.find_target(19.0); h.act("skill", "jump_air", .20, .50); h.iframe = .35
		var p := (e.global_position - (e.global_position - h.global_position).normalized() * (e.rad + .7)) if e else h.global_position + h.fwd() * 8.0; var d := p - h.global_position; h.float_ = true; h.lunge = d / .20; h.lunge_t = .20; h.vis.ghost(P()[1], .35); Sfx.at("dodge", h.global_position); Fx.ribbon(h.mid(), p + Vector3.UP, P(), .18, .3)
		h.after(.20, func(): h.float_ = false; h.velocity = Vector3.ZERO; h.vis.strike("s_cross", .02, .02); h.swoosh("s_s", 3.2, true); h.cleave(1.35, 3.2, 200.0, 24.0, "skill", "bosluk", true); combo = 0; combo_t = .6)
	func ult() -> void: ult_open("yell", 3.0, _nine, .9, "ofke")
	func _nine() -> void:
		h.vis.visible = false; var e := h.find_target(18.0); h.target = e; var c := e.global_position if e else h.global_position + h.fwd() * 4.0; h.cam.set_cine(c + h.bas() * Vector3(2.2, 1.6, -5.0), c + Vector3.UP, 56.0); Enemy.slow(1.7, .04); Fx.hold.focus = .5
		for i in 9: h.after(1.0 + i * .15, func():
			var q: Vector3 = e.mid() if e and is_instance_valid(e) else c + Vector3.UP; var a := i * 2.4; for k in 3: var r := Vector3(cos(a), sin(a), .2).normalized() * 2.8; var s := Vector3(-sin(a), cos(a), 0) * (k - 1) * .34; Fx.ribbon(q - r + s, q + r + s, P(), .10, .30)
			Fx.ps("sparks", P(), q, 1.2); Sfx.play("swing", -4.0, .9 + i * .06); h.cam.shake(.16); h.area(q, 3.6, .70 + i * .06, 12.0, "ult", "bosluk", i == 8))
		h.after(2.45, func(): Fx.hold.focus = 0.0; h.vis.visible = true; h.blink_to(c + h.fwd() * 2.0); h.cam.end_cine(); h.vis.play("land_hard", 0.0); Fx.element_burst(c, "bosluk", 8.0); h.area(c + Vector3.UP, 6.0, 2.6, 70.0, "ult", "bosluk"); tempo = 100.0; Sfx.play("break"); Fx.pulse("flash", .6))
	func leave() -> void: Fx.hold.lines = 0.0; for c in claws: c.visible = false
	func gauge() -> Dictionary: return {"v": tempo / 100.0, "seg": 1, "c": Color(1, .3, .65), "txt": "♥".repeat(lives), "chg": charges}

# ================================================================ BORAN — holds the gate; what he blocks he pays back
class KBoran extends Kit:
	var rage := 0.0; var up := 0.0; var wall: Node3D
	func stride(_s: bool) -> float: return 4.4
	func speed() -> float: return .96
	func dash_clip() -> String: return "shdash"
	func hold_after() -> float: return .15
	func carry() -> Dictionary: return {"pole": 1.0, "shield": 1.0} if h.st == "hold" and h.holding else {"pole": 1.0, "side": 1.0} if h.st == "move" and h.show_t > 0.0 else {}
	func hold_moves() -> bool: return h.holding
	func hold_speed() -> float: return .36
	func hold_locks() -> bool: return true
	func tick(dt: float, _on: bool) -> void: combo_t -= dt; up += dt; if h.in_combat <= -6.0: rage = maxf(0.0, rage - 10.0 * dt)
	func hold_start() -> void: h.act("hold", "", .05, 9.0); up = 0.0; Sfx.at("guard", h.global_position, -6.0); Fx.ps("ringb", P(), h.mid() + h.fwd() * .6, 1.2)
	func hold(dt: float) -> void: h.vis.play("cidle_boran" if h.gspd < .4 else "walk", .12, 1.0); h.stam_cd = .5; h.stam -= 4.0 * dt; aim_(dt, 10.0); if h.stam <= 0.0: h.holding = false; h.press_t = -1.0; hold_end()
	func on_hurt(a: float, from: Vector3, src: Node3D) -> float:
		if not (h.holding and h.st == "hold"): return a
		var d := ((from - h.global_position) * Vector3(1, 0, 1)).normalized(); if d.length() > .1 and h.fwd().dot(d) < -.1: return a
		if up < .24: # perfect guard
			rage = minf(100.0, rage + 45.0); Enemy.slow(.8, .10); h.stop(.10); Fx.pulse("flash", .35); Fx.pulse("split", 1.0); Fx.ps("ringb", Fx.PAL.isima, h.mid() + h.fwd() * .8, 3.4); Fx.ps("sparks_big", P(), h.mid() + h.fwd() * .8, 1.2, h.fwd(), 60.0); Sfx.play("parry"); Fx.number(h.mid() + Vector3.UP, 0, UiKit.GOLD, true, "TAM SİPER"); m.en = minf(100.0, m.en + 10.0); Game.inst.stat("parry", 1); if src is Enemy: h.deal(src, "ayaz", .8, 85.0, "hold", true); src.interrupt()
			up = 0.0; return 0.0
		rage = minf(100.0, rage + 8.0 + a / m.mhp * 130.0); h.stam -= 9.0; Fx.ps("sparks", P(), h.mid() + h.fwd() * .8, 1.0, h.fwd(), 60.0); Sfx.at("block", h.global_position); h.cam.shake(.2); h.cam.punch(-h.fwd(), .12); h.knock = -h.fwd() * 2.0; return a * .06
	func hold_end() -> void:
		var q := rage; rage = 0.0; h.act("hold", "s_sh", .11, .52, 3.4 + q * .03); h.armor = .4; h.after(.11, func():
			h.cleave(.8 + q * .042, 3.6 + q * .02, 170.0, 30.0 + q * .6, "hold", "ayaz", true); var p := h.global_position + h.fwd() * 1.6; Fx.ring(p, col(), 3.0 + q * .04, .45); Sfx.at("slam" if q > 30.0 else "hit_h", p); if q > 45.0: Fx.element_burst(p, "ayaz", 3.0 + q * .035); h.cam.shake(.4))
	func skill() -> void:
		h.act("skill", "s_gp", .24, .66); h.armor = .7; h.after(.24, func():
			if is_instance_valid(wall): wall.fade()
			var p := h.global_position + h.fwd() * 3.2; for e in Enemy.all: if e.alive() and not e.boss and e.global_position.distance_to(p) < 9.0: e.pull(p + h.fwd() * 1.4, 9.0)
			wall = Prop.ice_wall(); Game.inst.add_child(wall); wall.global_position = p; wall.rotation.y = h.yaw; h.area(p + Vector3.UP, 4.4, 1.3, 40.0, "skill"); Sfx.at("ice", p); h.cam.shake(.4); h.shield = maxf(h.shield, m.mhp * .22); h.later(8.0, func(): if is_instance_valid(wall): wall.fade()))
	func ult() -> void: ult_open("guard", 2.6, _fort, 1.0, "kizgin")
	func _fort() -> void:
		var z := Zone.new(); Game.inst.add_child(z); z.setup(h, m, h.global_position, "fort", 7.0, 6.5); h.god_t = 7.0; h.vis.strike("s_gp", .2); h.cam.set_cine(h.global_position + h.bas() * Vector3(-4.0, 1.2, 8.0), h.global_position + Vector3.UP * 2.0, 56.0, true); h.after(1.2, func(): Fx.element_burst(h.global_position, "ayaz", 9.0); h.area(h.mid(), 9.0, 4.6, 110.0, "ult", "ayaz"); Sfx.play("ice", 3.0); h.cam.shake(.9); Fx.pulse("flash", .6)); rage = 100.0; h.after(2.1, func(): h.cam.end_cine())
		h.later(7.2, func(): if is_instance_valid(h): var p := h.global_position; Fx.element_burst(p, "ayaz", 8.0); h.area(p + Vector3.UP, 8.0, 3.2, 60.0, "ult", "ayaz"))
	func gauge() -> Dictionary: return {"v": rage / 100.0, "seg": 1, "c": Color(.5, .82, 1.0), "txt": "%d" % int(rage) if rage > 1.0 else ""}
