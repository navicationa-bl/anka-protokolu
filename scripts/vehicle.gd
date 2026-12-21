class_name Vehicle extends CharacterBody3D
## Arcade driving with drift, suspension tilt and collision damage.
const V := {"car": {"n": "Anka GT", "max": 42.0, "acc": 15.0, "grip": 7.0, "size": Vector3(2.2, 1.2, 4.3), "steer": 1.9}, "van": {"n": "Kurye Van", "max": 28.0, "acc": 9.0, "grip": 6.0, "size": Vector3(2.0, 2.2, 5.2), "steer": 1.5}, "bus": {"n": "Metrobüs 34A", "max": 22.0, "acc": 5.5, "grip": 5.0, "size": Vector3(2.6, 3.2, 11.0), "steer": .9}, "truck": {"n": "Kor Kamyonu", "max": 24.0, "acc": 6.0, "grip": 5.0, "size": Vector3(2.6, 3.3, 9.2), "steer": 1.0}}
const COLS := [Color(.55, .02, .03), Color(.02, .10, .30), Color(.75, .76, .78), Color(.02, .02, .025), Color(.60, .30, .02), Color(.03, .20, .16), Color(.32, .33, .36), Color(.85, .84, .80)]
var kind := "car"; var spec := {}; var sp := 0.0; var drift := 0.0; var driver := false; var body: Node3D; var wheels := []; var steer := 0.0; var vel := Vector3.ZERO; var hp := 100.0; var eng: AudioStreamPlayer3D; var up := Vector3.UP; var yaw := 0.0; var smoke_t := 0.0; var col := Color.RED; var lights: Array = []; var nitro := 100.0; var roll := 0.0
static var _sc := {}
static func visual(k: String, c: Color) -> Node3D:
	if not _sc.has(k): _sc[k] = load("res://assets/mach/%s.glb" % k)
	var s: Node3D = _sc[k].instantiate(); MatLib.bind(s)
	for m in s.find_children("*", "MeshInstance3D", true, false): m.set_instance_shader_parameter("paint", Color(c.r, c.g, c.b, 1.0)); m.visibility_range_end = 260.0
	return s
func setup(k: String, c: Color) -> Vehicle:
	kind = k; spec = V[k]; col = c; body = visual(k, c); add_child(body); collision_layer = 8; collision_mask = 1 | 8; floor_max_angle = deg_to_rad(50); floor_snap_length = .7; var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = spec.size - Vector3(.1, .35, .1); cs.shape = b; cs.position.y = b.size.y * .5 + .36; add_child(cs)
	var c2 := CollisionShape3D.new(); var sph := CapsuleShape3D.new(); sph.radius = .42; sph.height = spec.size.z - .3; c2.shape = sph; c2.rotation.x = PI * .5; c2.position.y = .43; add_child(c2) # rounded belly climbs kerbs
	for w in body.find_children("Wheel*", "MeshInstance3D", true, false): wheels.append(w)
	add_to_group("vehicle"); return self
func _ready() -> void: yaw = rotation.y
func seat() -> Vector3: return Vector3(.36, -.28, -.1) if kind == "car" else Vector3(.5, .4, 1.2)
func enter() -> void:
	driver = true; yaw = rotation.y; eng = Sfx.loop3("engine", self, -6.0); Sfx.at("door", global_position)
	if Fx.ok(): for x in [-.7, .7]: var l := SpotLight3D.new(); l.position = Vector3(x, .7, spec.size.z * .5); l.rotation = Vector3(-.08, PI, 0); l.spot_range = 42; l.spot_angle = 32; l.light_energy = 0.0; l.light_color = Color(1, .95, .85); l.shadow_enabled = G.set_.q >= 2; add_child(l); lights.append(l)
func leave() -> void:
	driver = false; if eng: eng.queue_free(); eng = null
	for l in lights: l.queue_free()
	lights.clear(); Sfx.at("door", global_position)
func damage(a: float) -> void: hp -= a * .02; Fx.burst(global_position + Vector3.UP, Color(1, .6, .2), 14, 6.0, .1, .4); Sfx.at("crash", global_position, -6.0); if hp <= 0.0 and driver: Game.inst.exit_vehicle(true); Fx.element_burst(global_position, "kor", 6.0); hp = 100.0
func _physics_process(dt: float) -> void:
	if not driver and absf(sp) < .05 and is_on_floor() and velocity.length() < .3: return
	var th := 0.0; var st := 0.0; var hb := false; var boost := false
	if driver and not Inp.blocked:
		var m := Inp.move(); th = -m.y; st = -m.x; hb = Inp.held("jump"); boost = Inp.held("dodge") and nitro > 0.0 and th > 0; if Inp.touch and Inp.held("attack"): th = 1.0
		if Inp.just("horn"): Sfx.at("horn", global_position)
	nitro = clampf(nitro + (-30.0 if boost else 9.0) * dt, 0, 100); var f := Vector3(sin(yaw), 0, cos(yaw)); var on := is_on_floor(); var v2 := vel * Vector3(1, 0, 1); sp = v2.dot(f); var lat := v2 - f * sp
	if on:
		var mx: float = spec.max * (1.35 if boost else 1.0); var a := 0.0
		if th > .05: a = spec.acc * (1.0 - clampf(sp / mx, 0, 1)) * (1.7 if boost else 1.0) if sp >= -1 else 22.0
		elif th < -.05: a = -24.0 if sp > 1.0 else -spec.acc * .6 * (1.0 - clampf(-sp / 10.0, 0, 1))
		else: a = -signf(sp) * minf(absf(sp) / dt, 3.2)
		if hb: a -= signf(sp) * minf(absf(sp) / dt, 9.0)
		sp += a * dt; steer = lerpf(steer, st, 1.0 - exp(-7.0 * dt)); var sf := clampf(absf(sp) / 7.0, 0, 1) * lerpf(1.0, .42, clampf(absf(sp) / 42.0, 0, 1)); yaw += steer * spec.steer * sf * (1.35 if hb else 1.0) * signf(sp + .001) * dt; f = Vector3(sin(yaw), 0, cos(yaw))
		lat = lat.lerp(Vector3.ZERO, 1.0 - exp(-(1.5 if hb else spec.grip) * dt)); drift = lat.length()
	vel = f * sp + lat; velocity = Vector3(vel.x, velocity.y - 24.0 * dt if not on else -2.0, vel.z); var pre := velocity; move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i); var n := c.get_normal()
		if absf(n.y) < .5: var im := -pre.dot(n); if im > 5.0: vel = vel.slide(n) * .6; Sfx.at("crash", c.get_position(), clampf(im * .6 - 14, -14, 4)); Fx.burst(c.get_position(), Color(1, .7, .3), int(clampf(im * 1.5, 6, 50)), im * .4, .06, .5, -9.0); if driver: Game.inst.cam.shake(clampf(im * .03, .1, .8)); damage(im * 6.0) if im > 14 else null
	if get_slide_collision_count() > 0: var rv := get_real_velocity(); vel = vel.lerp(Vector3(rv.x, 0, rv.z), .25)
	var tn := get_floor_normal() if on else Vector3.UP; up = up.slerp(tn, 1.0 - exp(-9.0 * dt)).normalized(); var x := up.cross(f).normalized(); global_basis = Basis(x, up, x.cross(up)).orthonormalized()
	roll = lerpf(roll, clampf(-steer * sp * .0022, -.07, .07), .1); body.rotation.z = roll; body.rotation.x = lerpf(body.rotation.x, -th * .012, .08)
	for w in wheels: var fr: bool = "Front" in String(w.name); w.rotation = Vector3(w.rotation.x + sp * dt / .38, steer * .45 if fr else 0.0, 0)
	if drift > 3.0 and on: smoke_t -= dt; if smoke_t < 0: smoke_t = .06; Fx.burst(global_position - f * 1.4, Color(.8, .8, .82, .22), 3, 1.5, 1.8, 1.1, .6, false, "m"); if randf() < .25: Sfx.at("skid", global_position, -10.0)
	if boost and on and randf() < .5: Fx.burst(global_position - f * spec.size.z * .5 + Vector3.UP * .4, Color(.3, .6, 1), 5, 3.0, .2, .2, 0)
	if eng: eng.pitch_scale = .6 + absf(sp) / 24.0 + (.25 if boost else 0.0); eng.volume_db = -9.0 + clampf(absf(sp) * .12, 0, 5)
	for l in lights: l.light_energy = 6.0 * World.inst.night if World.inst else 0.0
	if driver and absf(sp) > 8.0: # running into enemies
		for e in get_tree().get_nodes_in_group("enemy"): if e.alive() and e.global_position.distance_to(global_position + f * 1.5) < e.rad + 1.7 and e.react_cd <= 0.0: e.react_cd = .8; e.take(absf(sp) * 9.0 * (1 + .1 * G.s.lv), "fiz", 40, false, global_position); vel *= .7
	if global_position.y < -1.2: if driver: Game.inst.exit_vehicle(true); vel = Vector3.ZERO; global_position.y = -30; set_physics_process(false); visible = false
