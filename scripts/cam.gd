class_name CamRig extends Camera3D
## Third person orbit camera with collision, lock-on, shake and cinematic override.
var yaw := 0.0; var pitch := -.18; var dist := 3.9; var _d := 3.9; var focus: Node3D; var _f := Vector3.ZERO; var _shake := 0.0; var lock: Node3D
var cine := false; var ct := Transform3D(); var cfov := 40.0; var _cb := 0.0; var vehicle := false; var off := Vector3(.0, 1.55, 0); var idle_t := 0.0; var _n := FastNoiseLite.new(); var _t := 0.0; var kick := 0.0
func _ready() -> void: fov = 60; near = .08; far = 5000.0; top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _n.frequency = 1.0; process_priority = 50
var _key: OmniLight3D; var _back: OmniLight3D
## Film-style key and back light that touch characters only (layer 2), so heroes stand out in any weather.
func _studio(p: Vector3) -> void:
	if _key == null:
		if World.inst == null or World.inst.headless: return
		_key = OmniLight3D.new(); _back = OmniLight3D.new()
		for l: OmniLight3D in [_key, _back]: l.light_cull_mask = 2; l.shadow_enabled = false; l.top_level = true; l.omni_range = 9.0; l.omni_attenuation = .8; l.light_specular = .6; add_child(l)
	var b := global_basis; var f := (b.z * Vector3(1, 0, 1)).normalized(); var r := (b.x * Vector3(1, 0, 1)).normalized(); var n: float = World.inst.night
	_key.global_position = p + f * 2.6 - r * 2.2 + Vector3.UP * 1.3; _back.global_position = p - f * 2.6 + r * 1.9 + Vector3.UP * 1.6
	_key.light_color = Color(1, .93, .84).lerp(Color(1, .80, .66), n); _key.light_energy = lerpf(.16, .60, n); _back.light_color = Color(1, .86, .70).lerp(Color(.62, .62, 1.0), n); _back.light_energy = lerpf(.75, 2.2, n)
func shake(a: float) -> void: if G.set_.shake: _shake = minf(1.2, _shake + a)
var _pn := Vector3.ZERO; var _pv := Vector3.ZERO; var _fv := 0.0; var _wide := 0.0
## Springy shove of the whole frame in a world direction; reads as impact, unlike random shake.
func punch(d: Vector3, a: float) -> void: if G.set_.shake: _pv += d.normalized() * a * 14.0
func snap() -> void: if focus: _f = _fp()
func _fp() -> Vector3: return (focus.get_global_transform_interpolated().origin if focus.is_inside_tree() else focus.position) + off
func set_cine(p: Vector3, look: Vector3, f := 38.0, blend := false) -> void: cine = true; ct = Transform3D(Basis(), p).looking_at(look, Vector3.UP) if p.distance_to(look) > .01 else Transform3D(Basis(), p); cfov = f; _cb = 1.0 if not blend else 0.0
func end_cine() -> void: cine = false; snap()
func flat_fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func aim_dir() -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
func _process(dt: float) -> void:
	_t += dt; var rdt := dt / maxf(.05, Engine.time_scale)
	if cine:
		_cb = minf(1.0, _cb + rdt * 1.6); var k := smoothstep(0.0, 1.0, _cb); global_transform = global_transform.interpolate_with(ct, k if k < 1.0 else 1.0); fov = lerpf(fov, cfov, k); _apply_shake(rdt); _studio(global_position - global_basis.z * 3.6); return
	if focus == null: return
	var l := Inp.take_look() * float(G.set_.sens); idle_t = 0.0 if l.length() > .001 else idle_t + dt
	yaw -= l.x; pitch = clampf(pitch - l.y * (-1.0 if G.set_.invert else 1.0), -1.25, .75)
	if lock and is_instance_valid(lock) and not vehicle: # keep both fighters framed
		var to := lock.global_position - focus.global_position; var ty := atan2(-to.x, -to.z); yaw = lerp_angle(yaw, ty, 1.0 - exp(-4.0 * rdt)); pitch = lerpf(pitch, -.22, 1.0 - exp(-2.0 * rdt))
	elif vehicle and idle_t > 1.2: yaw = lerp_angle(yaw, focus.global_rotation.y + PI, 1.0 - exp(-2.6 * dt)); pitch = lerpf(pitch, -.2, 1.0 - exp(-2.0 * dt))
	var h: Hero = focus as Hero; var fight := h != null and h.in_combat > 0.0; var spr := h != null and h.sprint and h.st == "move"
	if fight and not lock and idle_t > .35 and h.assist > 0.0 and h.target and is_instance_valid(h.target): var to2: Vector3 = h.target.global_position - focus.global_position; yaw = lerp_angle(yaw, atan2(-to2.x, -to2.z), 1.0 - exp(-2.4 * rdt)) # drift towards the fight when the player is not steering
	_wide = lerpf(_wide, (.55 + (clampf(h.target.rad, 0.0, 3.6) * .9 if h.target and is_instance_valid(h.target) else 0.0)) if fight else .5 if spr else 0.0, 1.0 - exp(-3.0 * rdt)); _fv = lerpf(_fv, 9.0 if spr else 0.0, 1.0 - exp(-5.0 * rdt))
	var tgt := _fp()
	if _f.distance_to(tgt) < 14.0: _f.x = lerpf(_f.x, tgt.x, 1.0 - exp(-20.0 * rdt)); _f.z = lerpf(_f.z, tgt.z, 1.0 - exp(-20.0 * rdt)); _f.y = lerpf(_f.y, tgt.y, 1.0 - exp(-11.0 * rdt))
	else: _f = tgt
	var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var side := b.x * (.38 if not vehicle else 0.0); var want := dist + _wide; var o := _f + side
	var q := PhysicsRayQueryParameters3D.create(_f, _f + side + b.z * (want + .3), 1); var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r: want = clampf(_f.distance_to(r.position) - .35, .6, want)
	_d = want if want < _d else lerpf(_d, want, 1.0 - exp(-5.0 * rdt)); global_transform = Transform3D(b, o + b.z * _d)
	if World.inst: var g := World.inst.ground(global_position.x, global_position.z) + .25; if global_position.y < g and focus.global_position.y > g - 3.0: global_position.y = g
	for e in get_tree().get_nodes_in_group("enemy"): e.vis.visible = e.mid().distance_to(global_position) > e.rad * 1.05 + .55 # never film through a body
	kick = lerpf(kick, 0.0, 1.0 - exp(-6.0 * rdt)); fov = lerpf(fov, 56.0 + kick + _fv, 1.0 - exp(-12.0 * rdt)); _apply_shake(rdt); _studio(_f)
func _apply_shake(dt: float) -> void:
	_pv += (-_pn * 420.0 - _pv * 26.0) * minf(dt, .033); _pn += _pv * minf(dt, .033); global_position += _pn.limit_length(.6)
	if _shake <= .001: return
	_shake = maxf(0.0, _shake - dt * 2.4); var a := _shake * _shake; translate_object_local(Vector3(_n.get_noise_1d(_t * 40), _n.get_noise_1d(_t * 40 + 99), 0) * a * .55); rotate_object_local(Vector3.FORWARD, _n.get_noise_1d(_t * 34 + 50) * a * .07)
