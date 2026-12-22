class_name Enemy extends CharacterBody3D
## Enemy with poise, element aura and telegraphed attacks. The host runs the AI, every peer evaluates hits on its own hero.
var type := ""; var d := {}; var lv := 1; var nid := 0; var hp := 1.0; var mhp := 1.0; var poise := 1.0; var mpoise := 1.0; var el := "fiz"; var aura := ""; var aura_t := 0.0; var rad := .5; var react_cd := 0.0; var parry_t := 0.0
var vis: Node3D; var st := "idle"; var t := 0.0; var dur := 0.0; var ev: Array = []; var home := Vector3.ZERO; var camp := ""; var cd := 1.5; var tgt: Node3D; var yaw := 0.0; var broken_t := 0.0; var fx_t := {"shred": 0.0, "freeze": 0.0, "dot": 0.0}; var dotv := 0.0; var dott := 0.0; var hitf := 0.0; var puppet := false; var npos := Vector3.ZERO; var nyaw := 0.0; var nspd := 0.0; var strafe := 1.0; var boss := false; var scale_k := 1.0; var raid := false; var phase := 0; var wander := 0.0; var warned := false; var flying := false; var fly_h := 0.0; var atk_i := 0; var hurt_by_me := false; var _hf := false; var tagn := 0; var think := 0.0
static var tempo := 1.0; static var _till := 0
var hs := 0.0; var kv := Vector3.ZERO; var shk := 0.0; var stg := 0.0; var armor := 0.0; var _tm := 1.0
## Everyone but the hero slows down (perfect dodge, assist, finisher). Shared worlds keep running at full speed.
static func slow(s: float, k := .12) -> void:
	if Net.online: return
	tempo = k; _till = Time.get_ticks_msec() + int(s * 1000.0); Fx.hold.slow = .85 if k > .01 else 0.0
static func slow_tick() -> void: if _till > 0 and Time.get_ticks_msec() > _till: _till = 0; tempo = 1.0; Fx.hold.slow = 0.0
## Reaction to a contact: short freeze, rattle and push along the blow.
func shove(dir: Vector3, po: float, stop: float) -> void:
	hs = maxf(hs, stop * (.5 if boss else 1.0)); shk = clampf(po * .004, .05, .16); if vis is CharVisual: vis.freeze(hs)
	if not boss: kv = dir * (2.0 + minf(po, 40.0) * .16) * (1.0 if rad < .7 else .35)
func alive() -> bool: return st != "dead" and is_inside_tree()
func broken() -> bool: return broken_t > 0.0
func mid() -> Vector3: return global_position + Vector3.UP * (1.1 * scale_k if d.vis != "beast" else rad * .9 + fly_h * .0) + Vector3.UP * (fly_h if flying else 0.0)
func setup(ty: String, level: int, id: int, pos: Vector3, yw := 0.0) -> Enemy:
	type = ty; d = DB.ENEMIES[ty]; lv = level; nid = id; boss = d.get("boss", false); scale_k = d.get("scale", 1.0); el = d.el; mhp = d.hp * (1.0 + .17 * (lv - 1)) * (1.0 + .5 * maxi(0, Net.count() - 1) if boss else 1.0); hp = mhp; mpoise = d.poise * (1.0 + .02 * lv); poise = mpoise; home = pos; yaw = yw; nyaw = yw; position = pos; npos = pos; rotation.y = yw; name = "E%d" % id
	collision_layer = 4; collision_mask = 1; floor_max_angle = deg_to_rad(56); floor_snap_length = .6; add_to_group("enemy"); var c := CollisionShape3D.new(); var s := CapsuleShape3D.new()
	match String(d.vis):
		"char": vis = CharVisual.new(); add_child(vis); vis.setup(ty); vis.equip(d.get("w", "")); rad = .5 if ty != "yanki_dev" else .8
		"beast": vis = Beast.new(); add_child(vis); vis.setup(ty); rad = {"spider": 1.5, "dragon": 3.6, "kaiju": 3.4, "anka": 3.0}[ty]
		_: vis = Mech.new(); add_child(vis); vis.setup(d.vis); vis.scale = Vector3.ONE * scale_k; rad = 1.1 * scale_k if ty != "drone" else .9
	flying = ty in ["drone", "anka"]; fly_h = 2.3 if ty == "drone" else 5.5 if ty == "anka" else 0.0
	if flying: vis.position.y = fly_h
	s.radius = minf(rad, 1.6) * .8; s.height = maxf(1.8 * scale_k, s.radius * 2.05); c.shape = s; c.position.y = s.height * .5; add_child(c)
	if d.vis == "char" and ty != "naip_muhafizi" and ty != "gumus_maske": _aura_fx()
	if d.vis == "char" and vis.anim.has_animation("idle_a"): vis.play("idle_a", 0.0)
	return self
static var _claw: Mesh
## Crooked energy blade, tapered to a point and wider in the middle.
static func claw_mesh() -> Mesh:
	if _claw: return _claw
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 10; var R := []
	for i in N + 1: var u := float(i) / N; var w := sin(pow(u, .6) * PI) * .055 + .004; var c := Vector3(0, u * .78, u * u * .20); R.append([c + Vector3(0, 0, w), c + Vector3(w * .28, 0, 0), c - Vector3(0, 0, w * .7), c - Vector3(w * .28, 0, 0)])
	for i in N: for k in 4: var j := (k + 1) % 4; for v: Vector3 in [R[i][k], R[i + 1][k], R[i + 1][j], R[i][k], R[i + 1][j], R[i][j]]: st.add_vertex(v)
	st.generate_normals(); _claw = st.commit(); return _claw
func _aura_fx() -> void: # smoke, burning cracks and claws of the Echoes
	if DisplayServer.get_name() == "headless": return
	var P: Array = Fx.PAL[el]; var ov := ShaderMaterial.new(); ov.shader = load("res://shaders/veins.gdshader"); ov.set_shader_parameter("tint", P[1]); ov.set_shader_parameter("core", P[2]); ov.set_shader_parameter("scale", 7.0 if type == "yanki_dev" else 9.0)
	for m in vis.meshes: m.material_overlay = ov
	if type != "yanki_buyucu":
		var cm := StandardMaterial3D.new(); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cm.albedo_color = Color(P[1].r * 1.5, P[1].g * 1.5, P[1].b * 1.5).lerp(Color(P[2].r * 1.5, P[2].g * 1.5, P[2].b * 1.5), .25)
		for side in ["r", "l"]:
			var ba := BoneAttachment3D.new(); vis.skel.add_child(ba); ba.bone_name = "hand_" + side; var g3 := CharVisual.grip(vis.skel, side)
			for k in 3: var mi := MeshInstance3D.new(); mi.mesh = claw_mesh(); mi.material_override = cm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.transform = g3 * Transform3D(Basis(Vector3.RIGHT, (k - 1) * .20).scaled(Vector3.ONE * .72 * (1.0 - absf(k - 1) * .18) * (1.35 if type == "yanki_dev" else 1.0)), Vector3(0, .02, (k - 1) * .035)); ba.add_child(mi)
			vis.weapons.append(ba)
	if not Fx.ok(): return
	var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(.35, .8, .3); m.gravity = Vector3(0, .8, 0); m.scale_min = .5; m.scale_max = 1.2; var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, .5), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0, .3, 1]); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt
	var q := QuadMesh.new(); q.size = Vector2(.6, .6); var c: Color = DB.EL[el].c; q.material = Fx.pmat(Color(c.r * .3 + .03, c.g * .3 + .03, c.b * .3 + .04, .5), false, "m"); p.process_material = m; p.draw_pass_1 = q; p.amount = 14; p.lifetime = 1.4; p.position.y = .9; p.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 5, 4)); add_child(p)

# ---------------------------------------------------------------- brain
func _physics_process(dt: float) -> void:
	if shk > 0.0: shk = maxf(0.0, shk - dt * .7); var a := shk if hs > 0.0 else 0.0; vis.position = Vector3(randf_range(-a, a), fly_h if flying else 0.0, randf_range(-a, a))
	if hs > 0.0: hs -= dt; hitf = maxf(0.0, hitf - dt * 9.0); vis.fx("flash", hitf); _hf = true; if hs > 0.0: return
	if _tm != tempo: _tm = tempo; if "tempo" in vis: vis.tempo = tempo
	dt *= tempo; stg = maxf(0.0, stg - dt * .35); armor -= dt
	t += dt; react_cd -= dt; parry_t -= dt; aura_t -= dt; hitf = maxf(0.0, hitf - dt * 9.0)
	if aura_t < 0.0 and aura != "": aura = ""
	if hitf > 0.0 or _hf: vis.fx("flash", hitf); _hf = hitf > 0.0
	while ev.size() > 0 and t >= ev[0][0]: var e: Array = ev.pop_front(); e[1].call()
	if st == "dead":
		if t > .7: vis.fx("dissolve", clampf((t - .7) * 1.1, 0, 1)); if randf() < dt * 16.0: Fx.ps("motes", Fx.PAL[el], global_position + Vector3(randf_range(-.6, .6), .3, randf_range(-.6, .6)), .7, Vector3.UP, 30.0, .4)
		if t > 1.75: queue_free()
		return
	for k in fx_t: fx_t[k] = maxf(0.0, fx_t[k] - dt)
	if "tempo" in vis: vis.tempo = .02 if fx_t.freeze > 0.0 or broken_t > 0.0 and d.vis == "beast" else tempo
	if broken_t > 0.0: broken_t -= dt; if broken_t <= 0.0: poise = mpoise; st = "chase"; t = 0; cd = .8; _loco(0.0)
	if fx_t.dot > 0.0: dott -= dt; if dott < 0.0: dott = .5; if not puppet: apply(dotv * .5, 2.0); Fx.number(mid(), int(dotv * .5), DB.EL.filiz.c)
	if puppet: _puppet(dt); return
	think -= dt
	if think < 0.0: think = .3; tgt = _pick()
	var near := tgt.global_position.distance_to(global_position) if tgt else 999.0
	if near > 110.0 and st in ["idle", "return"] and not raid: return
	if not flying: velocity.y = -1.0 if is_on_floor() else velocity.y - 22.0 * dt
	else: var g := World.inst.ground(global_position.x, global_position.z) if World.inst else 0.0; velocity.y = (g - global_position.y) * 3.0
	var want := Vector3.ZERO
	if fx_t.freeze > 0.0 or broken_t > 0.0: pass
	elif st == "idle": want = _idle(dt, near)
	elif st == "chase": want = _chase(dt, near)
	elif st == "return":
		var to := (home - global_position) * Vector3(1, 0, 1); want = to.normalized() * d.spd; hp = minf(mhp, hp + mhp * .15 * dt)
		if to.length() < 2.0: st = "idle"; hp = mhp; poise = mpoise; warned = false
	elif st == "attack":
		want = _lunge if t < _lt1 and t > _lt0 else Vector3.ZERO
		if t >= dur: st = "chase"; t = 0; cd = randf_range(.5, 1.5) * (.65 if boss else 1.0) * (.75 if phase > 0 else 1.0); _loco(0.0)
	elif st == "hurt" and t > dur: st = "chase"
	velocity.x = lerpf(velocity.x, want.x, 1.0 - exp(-10.0 * dt)); velocity.z = lerpf(velocity.z, want.z, 1.0 - exp(-10.0 * dt)); kv = kv.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * dt))
	if tempo > .02: var ov := velocity; velocity = velocity * tempo + kv; move_and_slide(); velocity = Vector3(ov.x, ov.y if tempo < .9 else velocity.y, ov.z)
	if global_position.y < (home.y - 12.0 if home.y > 2000.0 else -40.0): global_position = home + Vector3.UP * .5; velocity = Vector3.ZERO # knocked off a rift platform: climb back
	if st in ["chase", "return", "idle"]: var v := Vector2(velocity.x, velocity.z).length(); if v > .4: yaw = atan2(velocity.x, velocity.z) if not (st == "chase" and near < d.range * 1.6 and tgt) else _to_yaw(tgt.global_position)
	if st != "attack" or t < _lt0 * .8: rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-7.0 * dt))
	if st in ["chase", "return", "idle"] and broken_t <= 0.0 and fx_t.freeze <= 0.0: _loco(Vector2(velocity.x, velocity.z).length())
func _to_yaw(p: Vector3) -> float: return atan2(p.x - global_position.x, p.z - global_position.z)
func _loco(v: float) -> void:
	nspd = v
	match String(d.vis):
		"char":
			var z := type in ["yanki_dev"]
			if v > 3.6: vis.play("run_anime" if type == "yanki_avci" else "jog", .15, v / (6.0 if type == "yanki_avci" else 4.4))
			elif v > .4: vis.play("walk_large" if z else "zombie_walk" if type == "yanki_buyucu" else "walk", .2, clampf(v / 1.6, .6, 1.6))
			else: vis.play("fighting_idle" if type == "yanki_avci" else "idle_sword" if type in ["naip_muhafizi", "gumus_maske"] else "levitate_idle" if type == "yanki_buyucu" else "zombie_idle", .25)
		"beast":
			if type == "anka": vis.play("flap" if v > 1 or fmod(t, 4.0) < 2 else "glide", .3)
			else: vis.play("walk" if v > .4 else "idle", .25, clampf(v / (3.0 if type != "spider" else 3.6), .7, 1.7) if v > .4 else 1.0)
		_: vis.spd = v
func _pick() -> Node3D:
	var b: Node3D = null; var bd := 1e9
	for h in get_tree().get_nodes_in_group("target"):
		if h.has_method("targetable") and not h.targetable(): continue
		var q: float = h.global_position.distance_to(global_position) * (.55 if raid and h is Core else 1.0); if q < bd: bd = q; b = h
	return b
func _idle(dt: float, near: float) -> Vector3:
	wander -= dt
	if near < (30.0 if boss else 17.0) or raid or hp < mhp:
		st = "chase"; t = 0; cd = .8
		if not warned:
			warned = true; Sfx.at("alert" if d.vis != "beast" else "roar", global_position); if d.vis == "beast" and boss and type != "anka": _start_roar()
			Game.inst.engaged(self)
	if wander < 0.0: wander = randf_range(3, 7); _wp = home + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	var to := (_wp - global_position) * Vector3(1, 0, 1); return to.normalized() * 1.3 if to.length() > 1.0 and not boss and wander > 1.5 else Vector3.ZERO
var _wp := Vector3.ZERO; var _lunge := Vector3.ZERO; var _lt0 := 0.0; var _lt1 := 0.0
func _start_roar() -> void: st = "attack"; ev.clear(); t = 0; vis.play("roar", .2, 1.0, true); dur = minf(vis.length("roar"), 3.0); _lt0 = 99; _lt1 = 0
func _chase(dt: float, near: float) -> Vector3:
	if tgt == null or near > (46.0 if not boss else 70.0) and not raid or not raid and global_position.distance_to(home) > (60.0 if not boss else 80.0): st = "return"; return Vector3.ZERO
	cd -= dt; var to := (tgt.global_position - global_position) * Vector3(1, 0, 1); var gap := to.length() - rad - .35; var dir := to.normalized(); var L: Array = d.atks
	if cd <= 0.0 and (Game.inst.attack_token(self) or boss):
		var opts := []
		for i in L.size(): if gap <= L[i][4] * (.85 if L[i][4] > 6 else .8) + (12.0 if L[i][0] in ["blink", "charge", "dive"] else 0.0): opts.append(i)
		if L.size() > 1 and L[0][4] > 12 and gap < 5.0 and 1 in opts: opts = [1]
		if opts.size(): Net.enemy_attack(self, opts.pick_random(), tgt.global_position); return Vector3.ZERO
	if randf() < dt * .4: strafe = -strafe
	var side := Vector3(-dir.z, 0, dir.x) * strafe; var sep := Vector3.ZERO
	for o in get_tree().get_nodes_in_group("enemy"): if o != self and o.alive(): var q: Vector3 = (global_position - o.global_position) * Vector3(1, 0, 1); var m: float = rad + o.rad + .7; if q.length() < m: sep += q.normalized() * 2.0
	var r: float = d.range
	if gap > r: return dir * d.spd * (1.15 if phase > 0 else 1.0) + sep
	if r > 6.0 and gap < r * .45: return -dir * d.spd * .6 + side * 1.0 + sep
	return side * (1.6 if not boss else .8) + sep

# ---------------------------------------------------------------- attacks (run on every peer)
static var STR := _strikes()
static func _strikes() -> Dictionary:
	var o := {}; for k in DB.STRIKE: o[DB.STRIKE[k][0]] = DB.STRIKE[k]
	o["dual_wield_cross_slash"] = ["dual_wield_cross_slash", .12, .50, .95]; o["sword_regular_a"] = ["sword_regular_a", .05, .245, .42]; o["sword_regular_c"] = ["sword_regular_c", .10, .655, 1.2]; o["kick_spin"] = ["kick_spin", .12, .55, 1.0]; return o
func begin_attack(i: int, tp: Vector3) -> void:
	if st == "dead": return
	atk_i = i; var A: Array = d.atks[i]; var n: String = A[0]; var spd: float = A[1] * (1.12 if phase > 0 else 1.0); st = "attack"; t = 0; ev.clear(); yaw = _to_yaw(tp); _lt0 = 99.0; _lt1 = 0.0; var wind := .28 if not boss else .22; var dir := (tp - global_position) * Vector3(1, 0, 1); var dist := dir.length(); dir = dir.normalized(); var an := {"charge": "charge", "blink": "sword_regular_c", "dive": "glide", "rain": "flap"}.get(n, n) as String
	if type == "kaiju" and n == "stomp": an = "tail-attack"
	var hit: float = A[2] / spd + wind; var full: float = vis.length(an) / spd
	if full < hit + .3: full = hit + .55
	if type in ["dragon", "kaiju"]: hit = full * .48
	dur = minf(full + .1, hit + 1.1); var sk: Array = STR.get(an, []) if d.vis == "char" else []
	ev.append([wind * .4, func():
		if sk.size(): vis.strike(sk, hit - wind * .4, maxf(hit + .55, dur) - wind * .4, .12)
		else: vis.play(an, .12, spd, true)])
	if n in ["blink"]: ev.append([.18, func(): _blink(tp, dir)]); hit = .72; dur = 1.3
	if n in ["charge", "dive"]: _lt0 = .5; _lt1 = .5 + clampf((dist - rad) / 17.0, .25, 1.3); hit = _lt1; dur = hit + .6; _lunge = dir * 17.0; Fx.telegraph(global_position, yaw + PI, minf(dist + 3, 24), 26, .5)
	elif A[4] < 13.0:
		var sz: float = A[4] + rad; if A[5] >= 100 or A[4] > 5: Fx.telegraph(global_position, yaw + PI, sz, A[5], hit)
		if d.vis == "char" and dist > A[4] * .7: _lt0 = hit - .2; _lt1 = hit; _lunge = dir * minf((dist - A[4] * .5) / .2, 14.0)
	elif n == "fire-breath": Fx.telegraph(global_position, yaw + PI, A[4] + rad, A[5], hit)
	ev.append([maxf(.05, hit - .42), func(): parry_t = .5; _flash()])
	if n == "rain":
		for k in 8: ev.append([.5 + k * .22, func(): _drop()])
		dur = 2.8
	elif A[4] >= 13.0 and n != "fire-breath":
		var c := 3 if boss else 1
		for k in c: ev.append([hit + k * .16, func(): _bolt(A, k - (c - 1) * .5)])
	elif n == "fire-breath":
		for k in 6: ev.append([hit + k * .2, func(): _breath(A, k)])
		dur = hit + 1.7
	else: ev.append([hit, func(): _strike(A, 1.0)])
	if n == "sword_regular_combo": ev.append([hit + .55, func(): _strike(A, .8)]); ev.append([hit + 1.1, func(): _strike(A, 1.2)]); dur = hit + 1.7
	ev.sort_custom(func(a, b): return a[0] < b[0])
func _flash() -> void: var p := mid() + global_basis.z * rad * .6 + Vector3.UP * .5; Fx.ps("star", Fx.PAL.isima, p, 4.0); Fx.ps("ringb", Fx.PAL.isima, p, 1.4); Fx.light(p, Color(1, .7, .2), 5.0, 6.0, .25); Sfx.at("flash", p, -8.0)
func _blink(tp: Vector3, dir: Vector3) -> void: Fx.burst(mid(), DB.EL[el].c, 30, 3.0, .2, .5, 0); if not puppet: global_position = tp + dir * 1.8; reset_physics_interpolation(); yaw = _to_yaw(tp); rotation.y = yaw; Fx.burst(mid(), DB.EL[el].c, 30, 3.0, .2, .5, 0); Sfx.at("blink", global_position)
func dmg() -> float: return d.atk * (1.0 + .10 * (lv - 1)) * (1.15 if phase > 0 else 1.0)
func _strike(A: Array, k: float) -> void:
	if broken() or fx_t.freeze > 0.0: return
	var c := global_position; var r: float = A[4] + rad; Sfx.at("swing_h" if rad > .7 else "swing", c, -4.0)
	if A[5] >= 300 or rad > 2.0: Fx.ring(c, DB.EL[el].c, r, .4); Fx.burst(c + Vector3.UP * .3, Color(.4, .36, .32, .5), 22, r * 1.2, 1.6, .9, .5, false, "m"); Game.inst.shake_at(c, .7); Sfx.at("slam", c)
	elif d.vis != "beast": Fx.slash(Transform3D(Basis(Vector3.UP, rotation.y + PI), mid()), DB.EL[el].c, A[4] * .9, clampf(A[5], 80, 300), .24, randf_range(-.5, .5))
	for h in Game.inst.local_targets():
		var to: Vector3 = h.global_position - c; var dy := absf(to.y); to.y = 0
		if to.length() < r + .3 and dy < 3.2 + rad and (A[5] >= 300 or to.length() < rad + .6 or rad_to_deg(global_basis.z.angle_to(to.normalized())) < A[5] * .5 + 10.0): h.hurt(dmg() * A[3] * k, c, 6.0 + rad * 2.0, false, self)
func _bolt(A: Array, off: float) -> void:
	if broken() or fx_t.freeze > 0.0 or tgt == null and not puppet: return
	var from := mid() + global_basis.z * rad * .8; var h: Node3D = tgt if tgt else Game.inst.nearest_target(global_position); if h == null: return
	var dir := (h.global_position + Vector3.UP * 1.0 - from).normalized().rotated(Vector3.UP, off * .16); Bolt.fire(from, dir, 21.0 if not boss else 25.0, dmg() * A[3], DB.EL[el].c, self); Sfx.at("magic" if d.vis == "char" else "shot2", from, -4.0)
func _breath(A: Array, k: int) -> void:
	if broken(): return
	var o := mid() + global_basis.z * rad * .8; Fx.burst(o, DB.EL[el].c, 46, 24.0, 1.7, .75, 1.0, true, "m", (global_basis.z - Vector3.UP * .14).normalized(), 15.0); Fx.light(o + global_basis.z * 5, DB.EL[el].c, 10, 16, .3); if k == 0: Sfx.at("fire", o)
	for h in Game.inst.local_targets(): var to: Vector3 = (h.global_position - global_position) * Vector3(1, 0, 1); if to.length() < A[4] + rad and rad_to_deg(global_basis.z.angle_to(to.normalized())) < A[5] * .5: h.hurt(dmg() * A[3] * .3, global_position, 2.0, false, self)
func _drop() -> void:
	var h := Game.inst.nearest_target(global_position); if h == null: return
	var p := h.global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)); Fx.telegraph(p, 0, 3.0, 360, .75); var tw := create_tween(); tw.tween_interval(.75); tw.tween_callback(func():
		Fx.beam(p + Vector3.UP * 26, p, DB.EL[el].c, .35, .25); Fx.element_burst(p, el, 3.4); Sfx.at("slam", p, -4.0)
		for q in Game.inst.local_targets(): if q.global_position.distance_to(p) < 3.1: q.hurt(dmg() * .8, p, 6.0, false, self))

# ---------------------------------------------------------------- damage
func set_aura(e: String) -> void: aura = e; aura_t = 9.0
func take(a: float, e: String, po: float, cr: bool, _from: Vector3) -> void:
	if not alive(): return
	if fx_t.shred > 0.0: a *= 1.3
	hurt_by_me = true; hitf = 1.0; vis.fx("fx_color", Color(1, .97, .92)); Fx.number(mid() + Vector3.UP * minf(rad, 1.6) * .5, int(a), DB.EL[e].c.lightened(.35) if e != "fiz" else Color(1, 1, 1), cr); Game.inst.combo_hit(self, a)
	if puppet: Net.hit(nid, a, po); return
	apply(a, po)
func apply(a: float, po: float) -> void:
	if not alive(): return
	hp -= a
	if st in ["idle", "return"]: st = "chase"
	if broken_t <= 0.0: poise -= po; if poise <= 0.0: Net.enemy_state(self, "break")
	if boss and phase == 0 and hp < mhp * .5 and hp > 0: Net.enemy_state(self, "rage")
	if hp <= 0.0: hp = 0.0; Net.enemy_state(self, "die")
	elif not boss and d.vis == "char" and type != "yanki_dev" and armor <= 0.0 and broken_t <= 0.0 and fx_t.freeze <= 0.0 and (st in ["chase", "hurt"] or st == "attack" and po >= 14.0):
		st = "hurt"; t = 0; ev.clear(); dur = .40; stg += .30; vis.play("hit_knockback" if po >= 16.0 else ["hit_chest", "hit_head"][randi() % 2], .04, 1.45, true)
		if stg > 2.4: stg = 0.0; armor = 2.2
func on_state(s: String) -> void: # break / rage / die on every peer
	match s:
		"break":
			broken_t = 5.0 if boss else 4.0; poise = 0.0; st = "broken"; ev.clear(); t = 0; Fx.element_burst(mid(), "fiz", 4.0 + rad); Fx.number(mid() + Vector3.UP, 0, UiKit.GOLD, true, "KIRILDI"); Sfx.at("break", global_position, 2.0); Game.inst.slowmo(.3, .16); shk = .2; Fx.pulse("split", .8); Fx.pulse("flash", .25)
			if d.vis == "char": vis.play("dizzy" if type != "yanki_dev" else "tired_kneeling", .1)
		"rage": phase = 1; Fx.element_burst(mid(), el, 10.0); Sfx.at("roar", global_position); cd = .5; Game.inst.callout(d.n + " öfkelendi", el)
		"die":
			if st == "dead": return
			st = "dead"; t = 0; hp = 0; ev.clear(); collision_layer = 0; remove_from_group("enemy"); Fx.element_burst(mid(), el, 4.0 + rad * 2.0); Sfx.at("die", global_position)
			if d.vis == "char": vis.play(["death_b", "death_c", "death_d"].pick_random(), .08, 1.45)
			elif d.vis == "beast": vis.play("death", .2, 1.4)
			else: vis.dead = true; vis.at = 0.0
			Game.inst.on_kill(self)
func interrupt() -> void: if st == "attack" and not boss: ev.clear(); st = "hurt"; t = 0; dur = 1.0; if d.vis == "char": vis.play("hit_knockback", .04, 1.2, true)
func effect(k: String, s: float, v := 0.0) -> void:
	if puppet: Net.effect(nid, k, s, v)
	if k == "freeze" and boss: s *= .35
	fx_t[k] = maxf(fx_t[k], s); if k == "dot": dotv = v; dott = .5
func _puppet(dt: float) -> void:
	var o := global_position; global_position = o.lerp(npos, 1.0 - exp(-10.0 * dt)) if o.distance_to(npos) < 12 else npos; rotation.y = lerp_angle(rotation.y, nyaw, 1.0 - exp(-10.0 * dt))
	if st == "attack" and t >= dur: st = "chase"
	if st != "attack" and broken_t <= 0.0 and fx_t.freeze <= 0.0: _loco(nspd)
