class_name Stage extends Node3D
## Plays the scenes of assets/story/*.txt: actors, cuts, light and lines. `await run(id)`.
const FACE := {"sad": "uzgun", "happy": "mutlu", "angry": "kizgin", "surprised": "sasir", "": ""}
static var _s := {}
var g: Game; var act := {}; var org := Transform3D(); var on := false; var skip := false; var first := []; var key: SpotLight3D; var rimr: OmniLight3D; var foc := Vector3.ZERO; var sid := ""; var attrs: CameraAttributesPractical; var _fire: Node3D; var speaker := ""; var _k := 0; var log_ := []
static func scenes() -> Dictionary:
	if _s.size(): return _s
	for f in ["hikaye1", "hikaye2", "yan"]:
		var cur: Array = []
		for l in FileAccess.get_file_as_string("res://assets/story/%s.txt" % f).split("\n"):
			l = l.strip_edges(); if l == "" or l.begins_with("# "): continue
			if l.begins_with("== "): var h := l.substr(3).split(" ", false); cur = []; _s[h[0]] = {"h": h, "l": cur}
			else: cur.append(l)
	return _s
static func origin(id: String) -> Array: # [x, z, yaw, mood, set]
	var h: PackedStringArray = scenes()[id].h; var o := [float(h[1]), float(h[2]), float(h[3]), "", ""]
	for i in range(4, h.size()): if h[i].begins_with("@"): o[4] = h[i].substr(1)
	for i in range(4, h.size()): if not h[i].begins_with("@"): o[3] = h[i]
	return o
func _ready() -> void:
	g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS
	key = SpotLight3D.new(); key.light_cull_mask = 2; key.spot_range = 16.0; key.spot_angle = 34.0; key.light_energy = 0.0; key.light_color = Color(1, .86, .74); key.shadow_enabled = false; add_child(key)
	rimr = OmniLight3D.new(); rimr.light_cull_mask = 2; rimr.omni_range = 9.0; rimr.light_energy = 0.0; rimr.light_color = Color(.55, .68, 1.0); add_child(rimr); attrs = CameraAttributesPractical.new()
func w(x: float, y: float, z: float) -> Vector3: return org * Vector3(x, y, z)
func run(id: String) -> void:
	if g.ui == null: await get_tree().process_frame; return
	var o := origin(id); var L: Array = scenes()[id].l; on = true; skip = false; sid = id; first = []; speaker = ""; log_.clear(); Inp.blocked = true
	await g.ui.blackout(true, .35); g.hero.hide_for_scene(true); g.world.use_set(o[4]); g.world.mood_force = o[3]; g.world.snap_mood = true; g.ui.scene_mode(true)
	var p := Vector3(o[0], 0, o[1]) + g.world.set_org(); p.y = g.world.floor_at(p, g.world.set_org().y if o[4] != "" else g.world.height(p.x, p.z)); org = Transform3D(Basis(Vector3.UP, deg_to_rad(o[2])), p)
	g.hero.global_position = p; await get_tree().physics_frame; org.origin.y = g.world.floor_at(p + Vector3.UP * .5, p.y); g.clear_view(p, 60.0)
	for l in L: if l.begins_with("cast "): _cast(l)
	_wide(); g.cam.attributes = attrs if int(G.set_.q) >= 2 else null; await get_tree().process_frame; await get_tree().process_frame; if not "> black" in L: g.ui.blackout(false, .6)
	var i := 0; var pick := ""; var branch := ""
	while i < L.size():
		var l: String = L[i]; i += 1
		if l.begins_with("#"): branch = l.substr(1); continue
		if branch != "" and branch != "*" and branch != pick: continue
		if l.begins_with("cast "): continue
		if l.begins_with("> "): await _cmd(l.substr(2)); continue
		if l.begins_with("? "):
			var op := [l]; while i < L.size() and L[i].begins_with("? "): op.append(L[i]); i += 1
			skip = false; g.ui.blackout(false, .2); var tx := []; for x in op: tx.append(_t(x.substr(2).get_slice("->", 0).strip_edges()))
			var r: int = await g.ui.choose(tx); pick = op[r].get_slice("->", 1).strip_edges(); G.s.flags[pick] = true; continue
		if skip: continue
		var c := l.find(": "); if c < 0: continue
		var who := l.substr(0, c); var ex := ""; if who.contains("("): ex = who.get_slice("(", 1).trim_suffix(")"); who = who.get_slice("(", 0)
		await _line(who, ex, _t(l.substr(c + 2)))
	await g.ui.blackout(true, .45); _end(o)
func _t(s: String) -> String: return s.replace("{ad}", G.s.name)
func _end(o: Array) -> void:
	g.ui.say_hide(); g.ui.scene_mode(false); for a in act.values(): a.v.queue_free()
	act.clear(); if _fire: _fire.queue_free(); _fire = null
	key.light_energy = 0.0; rimr.light_energy = 0.0; g.cam.attributes = null; g.cam.end_cine(); if o[4] == "": g.world.mood_force = ""
	g.hero.hide_for_scene(false); var y := deg_to_rad(o[2]); var p := org.origin; if _lalp != Vector3.INF: p = _lalp
	if o[4] == "" and g.world.set_ == "" or o[4] == g.world.set_: g.hero.teleport(p + Vector3.UP * .15, y)
	on = false; Inp.blocked = false; if g.story: g.story.music = ""
var _lalp := Vector3.INF
func _cast(l: String) -> void:
	var a := l.split(" ", false); var v := CharVisual.new(); add_child(v); v.setup(a[2]); v.position = w(float(a[3]), 0, float(a[4])); v.position.y = g.world.floor_at(v.position + Vector3.UP * 2.2, org.origin.y); v.rotation.y = deg_to_rad(float(a[5])) + org.basis.get_euler().y
	var sc := float(a[8]) if a.size() > 8 else 1.0; v.scale = Vector3.ONE * sc; if v.has(a[6]): v.play(a[6], 0.0, randf_range(.94, 1.05), randf() * v.clen(a[6]) if a[6].begins_with("idle") or a[6].begins_with("cidle") else -1.0)
	if a.size() > 7 and a[7] != "-": v.equip(a[7]); v.show_weapon(true)
	if a[1] == "lal": _lalp = v.position
	act[a[1]] = {"v": v, "clip": a[6], "sc": sc}
	if a[1] == "mina" and sid != "b12_ote" and sid != "b12_sonra": v.dissolve(.0)
func head(n: String) -> Vector3: return act[n].v.bone_pos("Head") + Vector3.UP * .07 * act[n].sc
func _line(who: String, ex: String, t: String) -> void:
	speaker = who; var on_stage := act.has(who); var dur := clampf(t.length() * .045, .8, 7.0); log_.append([Quests.name_of(who), t])
	for n in act: act[n].v.look_at = (head(who) if who != n else _listener(who)) if on_stage and act[n].v.visible else null
	if on_stage:
		var a: Dictionary = act[who]; a.v.face(FACE.get(ex, "")); a.v.talk(dur * .9)
		if a.clip.begins_with("idle") and randf() < .6 and t.length() > 40: a.v.play(["talk", "talk", "listen"].pick_random() if ex != "angry" else "yell" if t.contains("!") else "talk", .3); a["back"] = true
	await g.ui.say(who, t, self)
	if on_stage and act.has(who): act[who].v.talk(0.0); if act[who].get("back", false): act[who].back = false; act[who].v.play(act[who].clip, .4)
func _listener(who: String) -> Variant:
	for n in ["lal", "mina"]: if n != who and act.has(n) and act[n].v.visible: return head(n)
	for n in act: if n != who and act[n].v.visible: return head(n)
	return null
func wait(s: float) -> void:
	var t := 0.0; while t < s and not skip: await get_tree().process_frame; t += get_process_delta_time()
func _cmd(c: String) -> void:
	var a := c.split(" ", false)
	match a[0]:
		"black": await g.ui.blackout(true, .3 if not skip else 0.0)
		"unblack": g.ui.blackout(false, .9)
		"music": if g.story: g.story.music = a[1] if a.size() > 1 else "none"
		"cam":
			var cf := float(a[7]) if a.size() > 7 else 42.0; _cut(w(float(a[1]), float(a[2]), float(a[3])), w(float(a[4]), float(a[5]), float(a[6])), cf)
			if first.is_empty(): first = a
			if sid.begins_with("y_"):
				for n in act: if n != "lal": _frame(n, cf); break
		"close": _close(a[1])
		"over": _over(a[1], a[2])
		"wide": _wide()
		"act": if act.has(a[1]): act[a[1]].v.play(a[2], .25, 1.0, -1.0, true); act[a[1]].clip = a[2]
		"wait": await wait(float(a[1]))
		"flash": if not skip: g.ui.flash(); Fx.element_burst(_lalp if _lalp != Vector3.INF else org.origin, "isima", 5.0)
		"shake": g.cam.shake(float(a[1])); if not skip: Sfx.play("quake", -4.0)
		"sfx": if not skip: Sfx.play(a[1])
		"mood": g.world.mood_force = a[1]
		"dissolve":
			if act.has(a[1]): var v: CharVisual = act[a[1]].v; Fx.element_burst(v.global_position + Vector3.UP, "kor", 3.0); v.create_tween().tween_method(v.dissolve, 0.0, 1.0, 1.4)
		"mist": if not act.has(a[1]): _cast("cast %s %s %s %s %s %s" % [a[1], a[1], a[2], a[3], a[4], a[5]]); var v2: CharVisual = act[a[1]].v; v2.dissolve(1.0); v2.create_tween().tween_method(v2.dissolve, 1.0, .12, 1.2)
		"hide": if act.has(a[1]): act[a[1]].v.visible = false
		"fire": _fire = Node3D.new(); add_child(_fire); _fire.position = w(float(a[1]), 0, float(a[2])); _campfire(_fire)
		"join": if not G.own(a[1]): G.unlock(a[1]); G.s.own[a[1]].lv = maxi(1, int(G.s.own[G.s.party[0]].lv)); if g.ui: g.ui.joined(a[1])
func _campfire(n: Node3D) -> void:
	var l := OmniLight3D.new(); l.position.y = .7; l.light_color = Color(1, .55, .22); l.light_energy = 3.4; l.omni_range = 9.0; n.add_child(l); if Fx.ok(): n.add_child(Fx.loop_fire())
	for i in 5: var m := MeshInstance3D.new(); m.mesh = CylinderMesh.new(); m.mesh.top_radius = .05; m.mesh.bottom_radius = .07; m.mesh.height = .75; m.rotation = Vector3(1.15, i * 1.256, 0); m.position = Vector3(sin(i * 1.256) * .2, .14, cos(i * 1.256) * .2); var sm := StandardMaterial3D.new(); sm.albedo_color = Color(.08, .05, .04); sm.emission_enabled = true; sm.emission = Color(.9, .18, .03); sm.emission_energy_multiplier = .5; m.material_override = sm; n.add_child(m)
# ---------------------------------------------------------------- camera
var trk := ""; var _h0 := Vector3.ZERO; var _ho := Vector3.ZERO; var _c0 := Vector3.ZERO
func _process(dt: float) -> void: # close shots follow the head while the pose is still settling
	if trk == "" or not act.has(trk) or not is_instance_valid(act[trk].v): return
	_c0 += g.cam.drift * dt; var d := head(trk) - _h0; if d.length() < .05: d = Vector3.ZERO
	_ho = _ho.lerp(d, 1.0 - exp(-dt * (9.0 if d.distance_to(_ho) > .25 else 2.6))); g.cam.ct.origin = _c0 + _ho; key.position = _kp + _ho; rimr.position = _rp + _ho
var _kp := Vector3.ZERO; var _rp := Vector3.ZERO
func _follow(n: String) -> void: trk = n; _h0 = head(n); _ho = Vector3.ZERO; _c0 = g.cam.ct.origin; _kp = key.position; _rp = rimr.position
func _cut(p: Vector3, l: Vector3, f: float) -> void:
	trk = ""
	var q := _clear(l, p) if p.distance_to(l) < 14.0 else p; _k += 1; var sd := (l - q).cross(Vector3.UP).normalized(); g.cam.set_cine(q, l, f, false, sd * (.045 if _k % 2 else -.045) + (l - q).normalized() * .03); foc = l; _light(q, l)
	var d := q.distance_to(l); attrs.dof_blur_far_enabled = d < 7.0; attrs.dof_blur_far_distance = d + 1.4; attrs.dof_blur_far_transition = 5.0; attrs.dof_blur_amount = .07 if f > 34.0 else .11; attrs.dof_blur_near_enabled = false
func _clear(from: Vector3, to: Vector3) -> Vector3: # keep the lens out of walls: slide in, or walk around the subject when that would be too close
	var best := to; var bd := -1.0; var full := from.distance_to(to)
	for an in [0.0, -.5, .5, -1.0, 1.0, -1.7, 1.7]:
		var q := from + (to - from).rotated(Vector3.UP, an); var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * .1, q, 1)); if r.is_empty(): return q if an != 0.0 else to
		var e := from.lerp(r.position, .88); var d := from.distance_to(e)
		if an == 0.0 and d > full * .62: return e
		if d > bd: bd = d; best = e
	return best
func _frame(n: String, f: float) -> void: # companion scenes: whoever is speaking sits or kneels, the head stays on the upper third
	var q := g.cam.ct.origin; var hd := head(n); var d := q.distance_to(hd); var l := hd - Vector3.UP * d * tan(deg_to_rad(f * .5)) * .34; q.y = maxf(q.y - (foc.y - l.y) * .8, org.origin.y + .45); g.cam.set_cine(q, l, f, false, g.cam.drift); foc = l; _light(q, l); _follow(n)
func _light(p: Vector3, l: Vector3) -> void:
	var d := (l - p).normalized(); var s := d.cross(Vector3.UP).normalized(); var near := p.distance_to(l) < 9.0; key.position = l - d * 2.6 + s * 2.4 + Vector3.UP * 1.7; key.look_at(l); key.light_energy = 2.0 if near else 1.0; key.spot_range = 9.0 if near else 20.0; rimr.position = l + d * 1.7 - s * 1.5 + Vector3.UP * 1.1; rimr.light_energy = 1.7 if near else .6
func _wide() -> void:
	if first.size(): _cut(w(float(first[1]), float(first[2]), float(first[3])), w(float(first[4]), float(first[5]), float(first[6])), float(first[7]) if first.size() > 7 else 42.0)
	else: _cut(w(2.8, 1.5, -2.6), w(0, 1.2, 1), 42.0)
func _close(n: String) -> void:
	if not act.has(n): return
	var a: Dictionary = act[n]; var v: CharVisual = a.v; var h := head(n); var f := v.global_basis.z.normalized(); var hf: Vector3 = v.sk.global_basis * v.sk.get_bone_global_pose(v.sk.find_bone("Head")).basis.z; hf.y *= .3; if hf.length() > .3: f = f.lerp(hf.normalized(), .6).normalized()
	var li = _listener(n); var s := f.cross(Vector3.UP).normalized(); var sg := 1.0
	if li != null: sg = -1.0 if s.dot(li - h) > 0.0 else 1.0
	var k: float = a.sc; _cut(h + (f * 1.12 - s * sg * -.42 + Vector3.UP * .02) * k * 1.12, h - Vector3.UP * .055 * k, 27.0); _follow(n)
func _over(n: String, o: String) -> void:
	if not act.has(n) or not act.has(o): return
	var h := head(n); var b := head(o); var d := (h - b).normalized(); var s := d.cross(Vector3.UP).normalized(); _cut(b - d * .85 + s * .48 + Vector3.UP * .14, h - Vector3.UP * .1, 34.0); _follow(n)
