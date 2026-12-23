class_name CamRig extends Camera3D
## Third person orbit camera with collision, lock-on, shake, speed feel and cinematic override.
var yaw := 0.0; var pitch := -.16; var dist := 3.7; var _d := 3.7; var focus: Node3D; var _f := Vector3.ZERO; var _shake := 0.0; var lock: Node3D
var cine := false; var ct := Transform3D(); var cfov := 40.0; var _cb := 0.0; var _cs := 1.6; var ride := false; var off := Vector3(0, 1.42, 0); var idle_t := 0.0; var _n := FastNoiseLite.new(); var _t := 0.0; var kick := 0.0; var roll := 0.0; var _rl := 0.0; var drift := Vector3.ZERO; var zoom := 1.0
var trk := Callable(); var trk0 := Vector3.ZERO; var _td := Vector3.ZERO # cinematic shots can follow a moving head
var _pn := Vector3.ZERO; var _pv := Vector3.ZERO; var _fv := 0.0; var _wide := 0.0
func _ready() -> void: fov = 58; near = .08; far = 3200.0; top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _n.frequency = 1.0; process_priority = 50
func shake(a: float) -> void: if G.set_.shake: _shake = minf(1.1, _shake + a)
## Springy shove of the whole frame in a world direction; reads as impact, unlike random shake.
func punch(d: Vector3, a: float) -> void: if G.set_.shake: _pv += d.normalized() * a * 14.0
func snap() -> void: if focus: _f = _fp(); _d = dist
func _fp() -> Vector3: return (focus.get_global_transform_interpolated().origin if focus.is_inside_tree() else focus.position) + off
## `move` drifts the shot slowly (metres per second) so no story frame is ever frozen.
func set_cine(p: Vector3, look: Vector3, f := 38.0, blend := false, move := Vector3.ZERO, sp := 1.6) -> void: cine = true; ct = Transform3D(Basis(), p).looking_at(look, Vector3.UP) if p.distance_to(look) > .01 else Transform3D(Basis(), p); cfov = f; _cb = 1.0 if not blend else 0.0; drift = move; _cs = sp
func track(f: Callable, from: Vector3) -> void: trk = f; trk0 = from; _td = Vector3.ZERO
func end_cine() -> void: cine = false; trk = Callable(); drift = Vector3.ZERO; snap()
func flat_fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func aim_dir() -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
func _process(dt: float) -> void:
	_t += dt; var rdt := dt / maxf(.05, Engine.time_scale)
	if cine:
		_cb = minf(1.0, _cb + rdt * _cs); ct.origin += drift * rdt; var k := smoothstep(0.0, 1.0, _cb); if trk.is_valid(): _td = _td.lerp((trk.call() as Vector3) - trk0, 1.0 - exp(-14.0 * rdt))
		var c2 := ct; if trk.is_valid(): c2.origin += _td
		global_transform = global_transform.interpolate_with(c2, k if k < 1.0 else 1.0); fov = lerpf(fov, cfov, k); _apply_shake(rdt); return
	if focus == null: return
	var l := Inp.take_look() * float(G.set_.sens); idle_t = 0.0 if l.length() > .001 else idle_t + dt
	yaw -= l.x; pitch = clampf(pitch - l.y * (-1.0 if G.set_.invert else 1.0), -1.25, .75); var h: Hero = focus as Hero
	if lock and (not is_instance_valid(lock) or not lock.alive() or focus.global_position.distance_to(lock.global_position) > 34.0): lock = null
	if lock and not ride: # keep both fighters framed
		var to := lock.global_position - focus.global_position; var ty := atan2(-to.x, -to.z); yaw = lerp_angle(yaw, ty, 1.0 - exp(-4.0 * rdt)); pitch = lerpf(pitch, -.20, 1.0 - exp(-2.0 * rdt))
	elif ride and idle_t > .9 and h and h.bike and h.bike.spd > 4.0: yaw = lerp_angle(yaw, h.bike.heading + PI, 1.0 - exp(-2.8 * dt)); pitch = lerpf(pitch, -.17, 1.0 - exp(-2.0 * dt))
	elif h and h.st == "move" and idle_t > 1.6 and h.gspd > 4.0 and h.in_combat <= 0.0: # ease behind a running hero; never while the player looks around
		var dy := wrapf(h.yaw + PI - yaw, -PI, PI); if absf(dy) < 2.2: yaw += dy * (1.0 - exp(-.7 * dt))
	var fight := h != null and h.in_combat > 0.0; var spr := h != null and h.sprint and h.st == "move"
	if fight and not lock and idle_t > .35 and h.assist > 0.0 and h.target and is_instance_valid(h.target): var to2: Vector3 = h.target.global_position - focus.global_position; yaw = lerp_angle(yaw, atan2(-to2.x, -to2.z), 1.0 - exp(-2.4 * rdt)) # drift towards the fight when the player is not steering
	var rs: float = clampf(h.bike.spd / 34.0, 0.0, 1.4) if ride and h and h.bike else 0.0
	_wide = lerpf(_wide, .55 + rs * .45 if ride else (.75 + (clampf(h.target.rad, 0.0, 3.6) * .9 if h.target and is_instance_valid(h.target) else 0.0)) if fight else .45 if spr else 0.0, 1.0 - exp(-3.0 * rdt)); _fv = lerpf(_fv, rs * 12.0 if ride else 8.0 if spr else 0.0, 1.0 - exp(-4.0 * rdt))
	var tgt := _fp()
	if _f.distance_to(tgt) < 14.0: var kf := 1.0 - exp(-(20.0 if not ride else 44.0) * rdt); _f.x = lerpf(_f.x, tgt.x, kf); _f.z = lerpf(_f.z, tgt.z, kf); _f.y = lerpf(_f.y, tgt.y, 1.0 - exp(-11.0 * rdt))
	else: _f = tgt
	_rl = lerpf(_rl, roll if ride else 0.0, 1.0 - exp(-6.0 * rdt)); var b := Basis.from_euler(Vector3(pitch, yaw, _rl)); var side := b.x * (.42 if not ride else 0.0); var want := dist * zoom + _wide; var o := _f + side
	var q := PhysicsRayQueryParameters3D.create(_f, _f + side + b.z * (want + .3), 1); var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r: want = clampf(_f.distance_to(r.position) - .35, .6, want)
	_d = want if want < _d else lerpf(_d, want, 1.0 - exp(-5.0 * rdt)); global_transform = Transform3D(b, o + b.z * _d)
	for e in Enemy.all: if e.vis: e.vis.visible = e.mid().distance_to(global_position) > e.rad * 1.05 + .55 # never film through a body
	if h and h.vis and h.st != "ride": h.vis.visible = _d > .95
	kick = lerpf(kick, 0.0, 1.0 - exp(-6.0 * rdt)); fov = lerpf(fov, 55.0 + kick + _fv, 1.0 - exp(-12.0 * rdt)); _apply_shake(rdt)
func _apply_shake(dt: float) -> void:
	_pv += (-_pn * 420.0 - _pv * 26.0) * minf(dt, .033); _pn += _pv * minf(dt, .033); global_position += _pn.limit_length(.6)
	if _shake <= .001: return
	_shake = maxf(0.0, _shake - dt * 2.4); var a := _shake * _shake; translate_object_local(Vector3(_n.get_noise_1d(_t * 40), _n.get_noise_1d(_t * 40 + 99), 0) * a * .5); rotate_object_local(Vector3.FORWARD, _n.get_noise_1d(_t * 34 + 50) * a * .06)
