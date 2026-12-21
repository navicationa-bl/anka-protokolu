class_name Traffic extends Node3D
## Lane traffic on the 8x8 road grid with signals, plus drivable parked cars streamed around the player.
const N := 8; const OFF := 2.1; const D := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
var cars := []; var parked := {}; var _t := 0.0; var phase := 0.0; var rng := RandomNumberGenerator.new()
static func node(i: int, j: int) -> Vector3: return Vector3(-336 + 96 * i, 5.05, -336 + 96 * j)
static func right(d: Vector3) -> Vector3: return Vector3(-d.z, 0, d.x)
func green(axis: int) -> bool: var p := fmod(phase, 26.0); return p < 10.5 if axis == 0 else p > 13.0 and p < 23.5
func _physics_process(dt: float) -> void:
	phase += dt; _t -= dt; var g := Game.inst
	if g == null or g.hero == null: return
	var c: Vector3 = g.focus_pos()
	if _t < 0.0: _t = .5; _stream(c); _parked(c)
	for k in cars: _drive(k, dt, c)
func _stream(c: Vector3) -> void:
	var want: int = [9, 16, 26, 36][G.set_.q] if absf(c.x) < 520 and absf(c.z) < 520 and not World.inst.ote_env else 0
	for k in cars.duplicate(): if k.b.global_position.distance_to(c) > 230.0 or want == 0: k.b.queue_free(); cars.erase(k)
	var tries := 0
	while cars.size() < want and tries < 12:
		tries += 1; var i := rng.randi_range(0, 7); var j := rng.randi_range(0, 7); var d := rng.randi_range(0, 3); var i2 := i + int(D[d].x); var j2 := j + int(D[d].z)
		if i2 < 0 or j2 < 0 or i2 > 7 or j2 > 7: continue
		var s := rng.randf_range(12, 80); var p: Vector3 = node(i, j) + D[d] * s + right(D[d]) * OFF; var q := p.distance_to(c)
		if q > 200.0 or q < 70.0 and cars.size() > 3 or q < 25.0 or cars.any(func(o): return o.b.global_position.distance_to(p) < 13.0): continue
		var kind: String = ["car", "car", "car", "car", "van", "van", "truck", "bus"][rng.randi() % 8]; var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 8; b.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vehicle.V[kind].size; cs.shape = bx; cs.position.y = bx.size.y * .5 + .2; b.add_child(cs); b.add_child(Vehicle.visual(kind, Vehicle.COLS[rng.randi() % 8] if kind != "bus" else Color(.6, .03, .04)))
		add_child(b); b.global_position = p; b.rotation.y = atan2(D[d].x, D[d].z); b.reset_physics_interpolation(); cars.append({"b": b, "i": i, "j": j, "d": d, "s": s, "v": 8.0, "L": bx.size.z, "crv": [], "u": 0.0, "honk": 0.0, "kind": kind})
func _drive(k: Dictionary, dt: float, c: Vector3) -> void:
	var b: Node3D = k.b; var d: Vector3 = D[k.d]; var p := b.global_position; var f := b.global_basis.z; var tv := 12.5 if k.kind in ["car", "van"] else 9.0; var room := 60.0
	for o in cars:
		if o == k: continue
		var to: Vector3 = o.b.global_position - p; var a := to.dot(f)
		if a > 0 and a < 28 and absf(to.dot(right(f))) < 1.9: room = minf(room, a - (o.L + k.L) * .5 - 1.6)
	var hp := c - p; var ha := hp.dot(f)
	if ha > 0 and ha < 24 and absf(hp.dot(right(f))) < 2.0 and absf(hp.y) < 3: room = minf(room, ha - k.L * .5 - 2.2); if room < 3.0: k.honk += dt; if k.honk > 2.5: k.honk = -4.0; Sfx.at("horn", p, -4.0)
	for v in parked: var n: Node3D = parked[v]; if is_instance_valid(n): var to := n.global_position - p; var a := to.dot(f); if a > 0 and a < 20 and absf(to.dot(right(f))) < 1.9: room = minf(room, a - 5.5)
	if k.crv.is_empty() and k.s > 60.0 and not green(0 if k.d % 2 == 0 else 1): room = minf(room, 96.0 - 11.0 - k.L * .5 - k.s)
	tv = minf(tv, maxf(0.0, room) * 1.1); k.v = move_toward(k.v, tv, (4.0 if tv > k.v else 13.0) * dt)
	if k.crv.is_empty():
		k.s += k.v * dt
		if k.s >= 96.0 - 7.0: _turn(k)
		b.global_position = node(k.i, k.j) + D[k.d] * k.s + right(D[k.d]) * OFF if k.crv.is_empty() else p
	else:
		var A: Array = k.crv; k.u += k.v * dt / A[3]
		if k.u >= 1.0: k.crv = []; k.s = 7.0 + (k.u - 1.0) * A[3]
		else: var q: Vector3 = A[0].bezier_interpolate(A[0].lerp(A[1], .75), A[2].lerp(A[1], .75), A[2], k.u); var t := q - p; b.global_position = q; if t.length() > .005: b.rotation.y = lerp_angle(b.rotation.y, atan2(t.x, t.z), 1.0 - exp(-14.0 * dt))
	if k.crv.is_empty(): b.rotation.y = lerp_angle(b.rotation.y, atan2(D[k.d].x, D[k.d].z), 1.0 - exp(-10.0 * dt))
	if k.kind == "car": for w in b.get_child(1).get_children(): if String(w.name).begins_with("Wheel"): w.rotation.x += k.v * dt / .38
func _turn(k: Dictionary) -> void:
	var i: int = k.i + int(D[k.d].x); var j: int = k.j + int(D[k.d].z); var opt := []
	for t in [0, 0, 1, 3]: var d: int = (k.d + t) % 4; var i2 := i + int(D[d].x); var j2 := j + int(D[d].z); if i2 >= 0 and j2 >= 0 and i2 < N and j2 < N: opt.append(d)
	if opt.is_empty(): opt = [(k.d + 2) % 4]
	var nd: int = opt[rng.randi() % opt.size()]; var a: Vector3 = k.b.global_position; var o := node(i, j); var e: Vector3 = o + D[nd] * 7.0 + right(D[nd]) * OFF; var m: Vector3 = o + right(D[k.d]) * OFF + right(D[nd]) * OFF if nd != k.d else a.lerp(e, .5)
	k.crv = [a, m, e, maxf(4.0, a.distance_to(m) * .55 + m.distance_to(e) * .55)]; k.u = 0.0; k.i = i; k.j = j; k.d = nd; k.s = 7.0
func _parked(c: Vector3) -> void:
	var L: Array = World.inst.layout.cars; var lim: float = [60.0, 85.0, 115.0, 150.0][G.set_.q]
	for i in L.size():
		var a: Array = L[i]; var p := Vector3(a[0], a[1], a[2]); var d := p.distance_to(c)
		if d < lim and not parked.has(i): var v := Vehicle.new(); add_child(v); v.setup("van" if int(a[4]) == 5 else "car", Vehicle.COLS[int(a[4]) % 8]); v.global_position = p; v.rotation.y = deg_to_rad(a[3]); v.yaw = v.rotation.y; v.reset_physics_interpolation(); parked[i] = v
		elif d > lim + 35.0 and parked.has(i) and (not is_instance_valid(parked[i]) or not parked[i].driver and parked[i].global_position.distance_to(c) > lim + 30.0): if is_instance_valid(parked[i]): parked[i].queue_free(); parked.erase(i)
