class_name CamRig extends Camera3D
## Third person orbit camera with collision, lock-on, shake and cinematic override.
var yaw := 0.0; var pitch := -.18; var dist := 4.4; var _d := 4.4; var focus: Node3D; var _f := Vector3.ZERO; var _shake := 0.0; var lock: Node3D
var cine := false; var ct := Transform3D(); var cfov := 40.0; var _cb := 0.0; var vehicle := false; var off := Vector3(.0, 1.55, 0); var idle_t := 0.0; var _n := FastNoiseLite.new(); var _t := 0.0; var kick := 0.0
func _ready() -> void: fov = 60; near = .08; far = 5000.0; top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _n.frequency = 1.0; process_priority = 50
func shake(a: float) -> void: if G.set_.shake: _shake = minf(1.2, _shake + a)
func snap() -> void: if focus: _f = _fp()
func _fp() -> Vector3: return (focus.get_global_transform_interpolated().origin if focus.is_inside_tree() else focus.position) + off
func set_cine(p: Vector3, look: Vector3, f := 38.0, blend := false) -> void: cine = true; ct = Transform3D(Basis(), p).looking_at(look, Vector3.UP) if p.distance_to(look) > .01 else Transform3D(Basis(), p); cfov = f; _cb = 1.0 if not blend else 0.0
func end_cine() -> void: cine = false; snap()
func flat_fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func aim_dir() -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
func _process(dt: float) -> void:
	_t += dt; var rdt := dt / maxf(.05, Engine.time_scale)
	if cine:
		_cb = minf(1.0, _cb + rdt * 1.6); var k := smoothstep(0.0, 1.0, _cb); global_transform = global_transform.interpolate_with(ct, k if k < 1.0 else 1.0); fov = lerpf(fov, cfov, k); _apply_shake(rdt); return
	if focus == null: return
	var l := Inp.take_look() * float(G.set_.sens); idle_t = 0.0 if l.length() > .001 else idle_t + dt
	yaw -= l.x; pitch = clampf(pitch - l.y * (-1.0 if G.set_.invert else 1.0), -1.25, .75)
	if lock and is_instance_valid(lock) and not vehicle: # keep both fighters framed
		var to := lock.global_position - focus.global_position; var ty := atan2(-to.x, -to.z); yaw = lerp_angle(yaw, ty, 1.0 - exp(-4.0 * rdt)); pitch = lerpf(pitch, -.22, 1.0 - exp(-2.0 * rdt))
	elif vehicle and idle_t > 1.2: yaw = lerp_angle(yaw, focus.global_rotation.y + PI, 1.0 - exp(-2.6 * dt)); pitch = lerpf(pitch, -.2, 1.0 - exp(-2.0 * dt))
	var tgt := _fp(); _f = _f.lerp(tgt, 1.0 - exp(-18.0 * rdt)) if _f.distance_to(tgt) < 14.0 else tgt
	var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var side := b.x * (.38 if not vehicle else 0.0); var want := dist; var o := _f + side
	var q := PhysicsRayQueryParameters3D.create(_f, _f + side + b.z * (want + .3), 1); var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r: want = clampf(_f.distance_to(r.position) - .35, .6, dist)
	_d = want if want < _d else lerpf(_d, want, 1.0 - exp(-5.0 * rdt)); global_transform = Transform3D(b, o + b.z * _d)
	if World.inst: var g := World.inst.ground(global_position.x, global_position.z) + .25; if global_position.y < g and focus.global_position.y > g - 3.0: global_position.y = g
	kick = lerpf(kick, 0.0, 1.0 - exp(-6.0 * rdt)); fov = lerpf(fov, 60.0 + kick, 1.0 - exp(-10.0 * rdt)); _apply_shake(rdt)
func _apply_shake(dt: float) -> void:
	if _shake <= .001: return
	_shake = maxf(0.0, _shake - dt * 2.4); var a := _shake * _shake; translate_object_local(Vector3(_n.get_noise_1d(_t * 40), _n.get_noise_1d(_t * 40 + 99), 0) * a * .55); rotate_object_local(Vector3.FORWARD, _n.get_noise_1d(_t * 34 + 50) * a * .07)
