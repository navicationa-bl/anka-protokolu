class_name Bike extends CharacterBody3D
## "Kor motoru": a hovering bike. Arcade model: heading + velocity vector, grip bends the velocity towards the heading, drifting loosens it and charges a boost.
const SEAT := Vector3(0, -.02, -.22); const TOP := 27.0; const BOOST := 41.0; const HOVER := .32
var heading := 0.0; var spd := 0.0; var hv := Vector3.ZERO; var vy := 0.0; var steer := 0.0; var fuel := 1.0; var boost_t := 0.0; var charge := 0.0; var drifting := false; var drift_dir := 0.0; var airborne := 0.0; var up := Vector3.UP; var hero: Hero; var body: Node3D; var lean := 0.0; var pitch_ := 0.0; var bob := 0.0; var hum: AudioStreamPlayer3D; var _fx := 0.0; var _trail := 0.0; var _bump := 0.0; var _wt := 0.0; var glow: ShaderMaterial; var _lv := 0.0; var _hop := 0.0
static func visual() -> Node3D:
	var n: Node3D = load("res://assets/weap/w_bike.glb").instantiate()
	for m in n.find_children("*", "MeshInstance3D", true, false): m.material_override = CharVisual.weapon_mat(); m.extra_cull_margin = 1.0; m.visibility_range_end = 160.0
	return n
func _ready() -> void:
	collision_layer = 2; collision_mask = 1; floor_snap_length = 0.0; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; wall_min_slide_angle = 0.0; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .42; s.height = 1.9; c.shape = s; c.rotation.x = PI / 2; c.position.y = .62; add_child(c); body = Node3D.new(); add_child(body); body.add_child(visual())
	hum = Sfx.loop3("hum", self, -16.0)
func mount(h: Hero) -> void:
	hero = h; heading = h.yaw; rotation.y = heading; hv = Vector3(h.velocity.x, 0, h.velocity.z); global_position = h.global_position + Vector3.UP * .3; reset_physics_interpolation(); h.st = "ride"; h.bike = self; h.show_t = 0.0; h.vis.show_weapon(false); h.vis.play("drive", .12); h.vis.ride = true; h.collision_layer = 0; h.collision_mask = 0; h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; h.vis.carry = {}; if h._wing: h._wing.show_w(false)
	Sfx.at("ignite", global_position, -4.0); Fx.ring(global_position, DB.EL.kor.c, 3.0, .4); Fx.ps("ringb", Fx.PAL.kor, global_position + Vector3.UP * .5, 2.4); boost_t = .35
func dismount(jump := true) -> void:
	Game.inst.bike_cd = Time.get_ticks_msec() + 300 # the same key press must not call it back
	var h := hero; hero = null; h.bike = null; h.vis.ride = false; h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT; h.collision_layer = 2; h.collision_mask = 1 | 8; h.vis.position = Vector3.ZERO; h.vis.rotation = Vector3.ZERO; h.yaw = heading; h.global_position = global_position + Vector3.UP * .25; h.rotation = Vector3(0, heading, 0); h.reset_physics_interpolation(); h.velocity = hv.limit_length(13.0) + Vector3.UP * (5.5 if jump else 0.0); h.st = "air"; h.t = 0.0; h.jumps = 1; h.vis.play("flip" if jump and spd > 8.0 else "fall", .1, 1.3, -1.0, true); h.vis.reset_springs(); Fx.ps("kor", Fx.PAL.kor, global_position + Vector3.UP * .5, 1.2); Sfx.at("swap", global_position, -8.0); queue_free()
func hit(dmg: float, from: Vector3) -> void:
	if hero == null: return
	Fx.pulse("hurt", .4); var h := hero
	if dmg > h.me.mhp * .12: dismount(true); h.hurt(dmg, from) # a heavy blow throws the rider off
	else: h.me.hp = maxf(1.0, h.me.hp - dmg * 120.0 / (120.0 + float(h.me.st.def))); Game.inst.damaged(dmg); hv += (global_position - from).normalized() * Vector3(4, 0, 4)
var age := 0.0
func _physics_process(dt: float) -> void:
	age += dt
	if hero == null: return
	var m := Inp.move(); var gas := -m.y; var st_in := m.x
	if Inp.touch or absf(m.x) + absf(m.y) > .01 and Input.get_joy_axis(0, JOY_AXIS_LEFT_X) != 0.0: gas = clampf(m.length() * 1.15, 0.0, 1.0) if m.y < .6 else -1.0; st_in = clampf(m.x * 1.35, -1.0, 1.0) # one stick: up/sideways is gas, down is brake
	var fwd := Vector3(sin(heading), 0, cos(heading)); var right := Vector3(-fwd.z, 0, fwd.x); spd = hv.dot(fwd); var sp := hv.length()
	steer = lerpf(steer, st_in, 1.0 - exp(-(9.0 if absf(st_in) > absf(steer) else 13.0) * dt))
	# --- drift: hold jump while turning; releasing it fires the stored boost
	var want := Inp.held("jump") and sp > 9.0 and airborne < .15
	if want and not drifting and absf(st_in) > .25: drifting = true; drift_dir = signf(st_in); charge = 0.0; Sfx.at("dodge", global_position, -10.0)
	elif Inp.just("jump") and airborne < .12 and absf(st_in) <= .25: vy = 8.6; airborne = .2; _hop = .3; Sfx.at("jump", global_position, -6.0); Fx.ring(global_position, DB.EL.kor.c, 2.0, .3)
	if drifting:
		charge = minf(1.0, charge + dt * (.55 + .45 * absf(steer)))
		if not want: drifting = false; if charge > .25: boost_t = maxf(boost_t, .5 + charge * 1.1); Sfx.at("dash_cut", global_position, -6.0); Fx.pulse("lines", .5); hero.cam.kick = 6.0
	var bo := boost_t > 0.0 or Inp.held("dodge") and fuel > .02 and gas > -.2
	if boost_t <= 0.0 and bo: fuel = maxf(0.0, fuel - dt * .26)
	elif not Inp.held("dodge"): fuel = minf(1.0, fuel + dt * .22)
	boost_t -= dt; var top := BOOST if bo else TOP; var grounded := airborne < .15
	# --- heading and velocity
	var rate := lerpf(2.9, 1.55, clampf(sp / BOOST, 0.0, 1.0)) * (1.55 if drifting else 1.0) * (clampf(sp / 5.0, .35, 1.0)) * (1.0 if grounded else .55); var tn := steer
	if drifting: tn = clampf(steer * .75 + drift_dir * .55, -1.25, 1.25)
	heading = wrapf(heading - tn * rate * dt * (1.0 if spd > -.5 else -1.0), -PI, PI); fwd = Vector3(sin(heading), 0, cos(heading)); right = Vector3(-fwd.z, 0, fwd.x)
	var f := hv.dot(fwd); var s := hv.dot(right); var grip := (1.9 if drifting else 7.5) * (1.0 if grounded else .15); s *= exp(-grip * dt)
	if gas > .05 or boost_t > 0.0: f = move_toward(f, top * maxf(gas, .6 if bo else 0.0), (30.0 if bo else 19.0) * dt * (1.0 if f < top else .35))
	elif gas < -.05: f = move_toward(f, -7.0, (44.0 if f > 0.0 else 12.0) * dt)
	else: f = move_toward(f, 0.0, (5.0 + absf(f) * .18) * dt)
	hv = fwd * f + right * s
	# --- hover: four feelers, spring towards the average ground plane
	var sp3 := get_world_3d().direct_space_state; var n := Vector3.ZERO; var g := -1e9; var hitc := 0
	for o in [Vector3(0, 0, 1.0), Vector3(0, 0, -.8), Vector3(.45, 0, 0), Vector3(-.45, 0, 0)]:
		var a: Vector3 = global_position + Basis(Vector3.UP, heading) * o + Vector3.UP * 1.3; var q := PhysicsRayQueryParameters3D.create(a, a + Vector3.DOWN * 3.4, 1); q.exclude = [get_rid()]; var r := sp3.intersect_ray(q); if r: hitc += 1; n += r.normal; g = maxf(g, r.position.y - (0.0 if o.z == 0.0 else o.z * tan(pitch_) * 0.0))
	_hop -= dt
	if hitc > 0 and global_position.y - g < HOVER + .75 and vy < 3.0 and _hop <= 0.0:
		if airborne > .5: Sfx.at("land", global_position, -4.0); Fx.ps("dust", Fx.PAL.fiz, global_position, 1.0); hero.cam.punch(Vector3.DOWN, .2); vy = maxf(vy, -7.0)
		airborne = 0.0; vy += ((g + HOVER - global_position.y) * 190.0 - vy * 19.0) * dt; up = up.lerp((n / hitc).normalized(), 1.0 - exp(-9.0 * dt)).normalized()
	else: airborne += dt; vy = maxf(vy - 21.0 * dt, -40.0); up = up.lerp(Vector3.UP, 1.0 - exp(-1.5 * dt)).normalized()
	var before := hv; velocity = hv + Vector3.UP * vy; rotation.y = heading; move_and_slide(); _bump -= dt
	for i in get_slide_collision_count():
		var c := get_slide_collision(i); var cn := c.get_normal()
		if cn.y > .62: vy = maxf(vy, 1.0 + hv.length() * .05); continue
		var into := -before.dot(cn); var flat := (cn * Vector3(1, 0, 1)).normalized(); hv = before - flat * minf(before.dot(flat), 0.0) * 1.25; hv *= clampf(1.0 - into * .014, .45, 1.0)
		if into > 6.0 and _bump < 0.0: _bump = .4; hero.cam.shake(clampf(into * .02, .1, .6)); Sfx.at("hit_h", global_position, -8.0); Fx.ps("sparks", Fx.PAL.kor, c.get_position(), 1.2); drifting = false
		if into > 3.0: var a2 := atan2(hv.x, hv.z); if hv.length() > 3.0 and hv.dot(fwd) > 0.0: heading = lerp_angle(heading, a2, .35) # glance off instead of grinding to a halt
	for e in Enemy.all.duplicate(): # ride them down
		if is_instance_valid(e) and e.alive() and sp > 13.0 and e.global_position.distance_to(global_position) < 1.5 + e.rad and e.react_cd <= 0.0: e.react_cd = .8; e.take(hero.me.st.atk * (.8 + sp * .05), "fiz", 40.0, false, global_position); e.shove(fwd, 40.0, .06); hero.cam.shake(.3); Sfx.at("hit_h", e.global_position); if e.rad > 1.0: hv *= .4
	if hero and (hero.bounds.is_valid() and not hero.bounds.call(global_position) or global_position.y < -60.0): var h := hero; dismount(false); h.teleport(h.safe + Vector3.UP * .2, h.yaw); Fx.pulse("flash", .6); Game.inst.note("Kül Denizi geri verdi"); return
	_wt -= dt; if hero and grounded and _wt < 0.0: _wt = .5; if hero.bounds.is_null() or hero.bounds.call(global_position): hero.safe = global_position
	if age > .25 and (Inp.just("interact") or Inp.just("bike")): dismount() # above 60 fps the key that mounted is still "just pressed" here
func _process(dt: float) -> void:
	if hero == null: return
	bob += dt; var sp := hv.length(); var k := 1.0 - exp(-9.0 * dt); lean = lerpf(lean, -steer * clampf(sp / 20.0, .1, 1.0) * (.62 if not drifting else .78), k); pitch_ = lerpf(pitch_, clampf(-vy * .02, -.35, .35) if airborne > .15 else (-.09 if boost_t > 0.0 else 0.0), 1.0 - exp(-6.0 * dt))
	var yaw_x := -drift_dir * .38 if drifting else 0.0; _lv = lerp_angle(_lv, yaw_x, 1.0 - exp(-7.0 * dt)); var lu := Basis(Vector3.UP, -heading) * up; var tilt := Quaternion(Vector3.UP, lu.normalized()) if lu.length() > .5 else Quaternion.IDENTITY
	body.basis = Basis(tilt) * Basis(Vector3.UP, _lv) * Basis(Vector3.RIGHT, pitch_) * Basis(Vector3.BACK, lean); body.position.y = sin(bob * 2.6) * .025
	hero.global_transform = get_global_transform_interpolated() * Transform3D(body.basis, body.position); hero.velocity = Vector3.ZERO; hero.vis.position = SEAT; hero.vis.rotation = Vector3.ZERO; hero.cam.roll = -lean * .10; hero.vis.lean = Vector2.ZERO; hero.vis.crouch = lerpf(hero.vis.crouch, clampf(sp / BOOST, 0, 1) + (.35 if boost_t > 0.0 else 0.0), 1.0 - exp(-5.0 * dt)); hero.vis.rise = lerpf(hero.vis.rise, 1.0 if airborne > .12 else 0.0, 1.0 - exp(-8.0 * dt)); hero.yaw = heading
	if hum: hum.pitch_scale = .7 + sp / 30.0 + (.25 if boost_t > 0.0 else 0.0); hum.volume_db = -17.0 + minf(sp, 30.0) * .25
	_fx -= dt; if _fx < 0.0 and Fx.ok():
		_fx = .035; var b := hero.global_transform.basis; var tail := global_position + b * Vector3(0, .45, -1.1); var hot := boost_t > 0.0 or Inp.held("dodge") and fuel > .02
		if sp > 6.0: Fx.ps("embers", Fx.PAL.kor, tail, .5 if not hot else 1.1, -hv.normalized(), 14.0, .35)
		if sp > 12.0 and airborne < .2: Fx.ps("dust", [Color(.10, .09, .10), Color(.26, .23, .24), Color(.44, .40, .40)], global_position + b * Vector3(0, -.2, -.6), .45 + sp * .012, -hv.normalized() + Vector3.UP * .4, 26.0, .5)
		if drifting: Fx.ps("sparks", Fx.PAL.kor if charge < .5 else Fx.PAL.isima if charge < .98 else Fx.PAL.akim, global_position + b * Vector3(0, -.1, -.8), .5 + charge, -hv.normalized(), 40.0, .25)
		if hot: Fx.pulse("lines", .16)
