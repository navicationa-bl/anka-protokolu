class_name CharVisual extends Node3D
## Loads a rigged realistic character, builds its materials and plays the shared clip library.
static var _lib: AnimationLibrary
static var _lib2: AnimationLibrary
static var _mats := {}
static var _info := {}
const LOOPS := ["idle","walk","run","jog","sprint","dance","swim","fly","talk","sit_","sitting","zombie_idle","zombie_walk","zombie_run","crouch","polearm_idle","polearm_run","levitate_idle","pistol_idle","pistol_walk","strafe","glide","freefall","fighting_idle","one_hand_weapon_idle","rifle_idle","rifle_run","rifle_walk","driving","sleeping","singing","tightrope","spell_simple_idle","staff_spin","ninjajump_idle","dizzy","climb_ladder","ladder_idle","fixing","hammering","mining","kneel","meditate","texting","guitar","wall_run"]
var id := ""
var info := {}
var model: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var face: MeshInstance3D
var outfit: MeshInstance3D
var meshes: Array[GeometryInstance3D] = []
var _blink := 0.0
var _next_blink := 2.0
var _talk := 0.0
var talking := false
var mood := ""
var _cur := ""

static func lib() -> AnimationLibrary:
	if _lib == null:
		_lib = load("res://assets/chars/anims.glb")
		for n in _lib.get_animation_list():
			var a := _lib.get_animation(n)
			for l in LOOPS:
				if String(n).begins_with(l) and not String(n).ends_with("_start") and not String(n).ends_with("exit") and not String(n).ends_with("enter"):
					a.loop_mode = Animation.LOOP_LINEAR
					break
		var extra: AnimationLibrary = load("res://assets/chars/anims2.res") # mirrored combat clips
		for n in extra.get_animation_list(): _lib.add_animation(n, extra.get_animation(n))
		_lib2 = AnimationLibrary.new()
		for n in _lib.get_animation_list(): _lib2.add_animation(n, _lib.get_animation(n))
	return _lib

static func tex(p, base := "chars") -> Texture2D:
	if p == null or p == "": return null
	return load("res://assets/%s/tex/%s" % [base, p]) as Texture2D

static func npc_material(m: Dictionary) -> Material:
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/npc.gdshader")
	s.set_shader_parameter("albedo_tex", tex(m.get("color"), "npc"))
	if m.get("normal") != null: s.set_shader_parameter("normal_tex", tex(m.normal, "npc"))
	if m.get("specular") != null: s.set_shader_parameter("spec_tex", tex(m.specular, "npc"))
	s.set_shader_parameter("cutout", m.kind == "npc_opacity"); s.set_shader_parameter("sss", 0.0)
	return s

static func make_material(m: Dictionary, key: String) -> Material:
	if _mats.has(key): return _mats[key]
	if String(m.kind).begins_with("npc_"): _mats[key] = npc_material(m); return _mats[key]
	var s := ShaderMaterial.new()
	var t: Array = m.get("tint", [1, 1, 1])
	var c := Vector3(t[0], t[1], t[2])
	match String(m.kind):
		"skin":
			s.shader = load("res://shaders/skin.gdshader")
			s.set_shader_parameter("albedo_tex", tex(m.albedo)); s.set_shader_parameter("normal_tex", tex(m.normal)); s.set_shader_parameter("rough_tex", tex(m.rough_tex))
			s.set_shader_parameter("tint", Color(c.x, c.y, c.z))
		"eye":
			s.shader = load("res://shaders/eye.gdshader"); s.set_shader_parameter("albedo_tex", tex(m.albedo))
		"hair", "brow", "lash":
			s.shader = load("res://shaders/hair.gdshader"); s.set_shader_parameter("albedo_tex", tex(m.albedo)); s.set_shader_parameter("tint", Color(c.x, c.y, c.z))
			if m.kind != "hair": s.set_shader_parameter("strand", 0.0); s.set_shader_parameter("rough", 1.0); s.render_priority = 1
		_:
			s.shader = load("res://shaders/cloth.gdshader")
			if m.get("albedo") != null: s.set_shader_parameter("albedo_tex", tex(m.albedo))
			if m.get("normal") != null: s.set_shader_parameter("normal_tex", tex(m.normal))
			s.set_shader_parameter("tint", c * float(m.get("bright", 1.0))); s.set_shader_parameter("desat", float(m.get("desat", 0.0)))
			s.set_shader_parameter("rough", float(m.get("rough", 0.4 if m.kind == "teeth" else 0.74))); s.set_shader_parameter("metal", float(m.get("metal", 0.0)))
			s.set_shader_parameter("cutout", bool(m.get("trans", false)))
			if m.has("detail"):
				s.set_shader_parameter("detail_normal", load("res://assets/detail/%s_n.jpg" % m.detail)); s.set_shader_parameter("detail_rough", load("res://assets/detail/%s_r.jpg" % m.detail))
				s.set_shader_parameter("detail_strength", 0.7); s.set_shader_parameter("detail_scale", float(m.get("detail_scale", 9.0)))
	_mats[key] = s
	return s

func setup(char_id: String) -> CharVisual:
	id = char_id
	var base := "chars" if ResourceLoader.exists("res://assets/chars/%s.glb" % id) else "npc"
	if not _info.has(id): _info[id] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s/%s.json" % [base, id]))
	info = _info[id]
	model = (load("res://assets/%s/%s.glb" % [base, id]) as PackedScene).instantiate()
	add_child(model)
	skel = model.find_child("Skeleton3D", true, false)
	skel.motion_scale = info.hip_ratio
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		meshes.append(mi); mi.layers = 3
		if mi.name.begins_with("Face"): face = mi
		else: outfit = mi
		for i in mi.mesh.get_surface_count():
			var mn: String = mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) else "m0_x"
			var k := int(mn.substr(1).split("_")[0])
			mi.set_surface_override_material(i, make_material(info.materials[k], id + str(k)))
		mi.extra_cull_margin = 1.0
	anim = AnimationPlayer.new(); model.add_child(anim)
	anim.root_node = anim.get_path_to(model)
	anim.add_animation_library("", lib()); anim.add_animation_library("b", _lib2)
	anim.playback_default_blend_time = 0.15
	return self

## The library is mounted twice ("" and "b") so a clip can blend into a fresh copy of itself.
var _alt := false; var _spd := 1.0; var _sk: Array = []; var _st := 0.0; var _frz := 0.0; var tempo := 1.0
func play(n: String, blend := 0.15, speed := 1.0, restart := false) -> void:
	n = n.trim_prefix("b/")
	if not anim.has_animation(n): push_warning("no anim " + n); return
	_spd = speed
	if _cur == n and _sk.is_empty() and anim.is_playing() and not restart: return
	_sk = []
	if restart: _alt = not _alt
	_cur = n; anim.play("b/" + n if _alt else n, blend); anim.speed_scale = speed * tempo
	if restart: anim.seek(0.0)
## Plays S = [clip, start, contact, end] so that the contact pose lands exactly at `th` seconds: a coiled wind-up, a snap through the hit, then a settling follow-through.
func strike(S: Array, th: float, dur: float, blend := .05) -> void:
	if not anim.has_animation(S[0]): push_warning("no anim " + str(S[0])); return
	_alt = not _alt; _cur = S[0]; _sk = [S[1], S[2], S[3], maxf(th, .02), maxf(dur, th + .05)]; _st = 0.0; _frz = 0.0
	anim.play_section("b/" + _cur if _alt else _cur, S[1], minf(S[3] + .02, length(_cur)), blend); anim.speed_scale = 1.0
func _clip_t(x: float) -> float:
	if x < _sk[3]: return lerpf(_sk[0], _sk[1], pow(x / _sk[3], 1.7))
	var u := clampf((x - _sk[3]) / (_sk[4] - _sk[3]), 0.0, 1.0); return lerpf(_sk[1], _sk[2], 1.0 - pow(1.0 - u, 2.6))
func freeze(s: float) -> void: _frz = maxf(_frz, s)
func _drive(dt: float) -> void:
	if anim == null or dt <= 0.0: return
	if _frz > 0.0: _frz -= dt; anim.speed_scale = 0.0; return
	if _sk.is_empty(): anim.speed_scale = _spd * tempo; return
	_st += dt * tempo; anim.speed_scale = maxf(0.0, (_clip_t(_st) - anim.current_animation_position) / dt) if anim.is_playing() else 0.0

## Attach a weapon model; grip frame is derived from the rest pose of the hand so every body fits.
var weapons: Array[Node3D] = []
static var _wmesh := {}
static func grip(sk: Skeleton3D, side: String) -> Transform3D:
	var h := sk.get_bone_global_rest(sk.find_bone("hand_" + side)); var i := sk.get_bone_global_rest(sk.find_bone("index_01_" + side)).origin; var p := sk.get_bone_global_rest(sk.find_bone("pinky_01_" + side)).origin; var m := sk.get_bone_global_rest(sk.find_bone("middle_01_" + side)).origin
	var up := (i - p).normalized(); var fwd := (m - h.origin).normalized(); fwd = (fwd - up * fwd.dot(up)).normalized(); var pal := up.cross(fwd) * (1.0 if side == "r" else -1.0)
	var o := h.origin.lerp(m, .82) - pal * -.032
	return h.affine_inverse() * Transform3D(Basis(fwd.cross(up).normalized() * -1.0, up, fwd), o)
func equip(w: String) -> void:
	for x in weapons: x.queue_free()
	weapons.clear()
	if w == "" or not DB.WEAPON.has(w): return
	for side in (["r", "l"] if w in DB.DUAL else ["r"]):
		var ba := BoneAttachment3D.new(); skel.add_child(ba); ba.bone_name = "hand_" + side
		var n := Node3D.new(); ba.add_child(n); n.transform = grip(skel, side)
		var id: String = DB.WEAPON[w][0]
		if not _wmesh.has(id):
			var env := id.begins_with("env:"); var nm := id.trim_prefix("env:"); var sc: PackedScene = load("res://assets/env/%s/%s.gltf" % [nm, nm] if env else "res://assets/mach/%s.glb" % id); var r := sc.instantiate(); var l := []
			for mi in r.find_children("*", "MeshInstance3D", true, false):
				if not env: MatLib.bind_mesh(mi.mesh)
				l.append([mi.mesh, mi.transform])
			r.free(); _wmesh[id] = l
		for e in _wmesh[id]:
			var mi := MeshInstance3D.new(); mi.mesh = e[0]; mi.transform = e[1]; n.add_child(mi)
			if w in ["halberd", "scythe"]: mi.transform = Transform3D(Basis(Vector3.UP, -PI * .5), Vector3.ZERO) * mi.transform
			if id.begins_with("env:"): mi.transform = Transform3D(Basis(), Vector3(0, -.14, 0)) * mi.transform
		weapons.append(ba)
func tip(k := 0) -> Vector3: return weapons[k].get_child(0).global_transform * Vector3(0, .8, 0) if k < weapons.size() else global_position + Vector3.UP * 1.2
func show_weapon(on: bool) -> void:
	for x in weapons: x.visible = on

func length(n: String) -> float: return anim.get_animation(n).length if anim.has_animation(n) else 1.0
func morph(n: String, v: float) -> void:
	if face == null: return
	var i := face.find_blend_shape_by_name(n)
	if i >= 0: face.set_blend_shape_value(i, v)
func fx(param: String, v: Variant) -> void:
	for m in meshes: m.set_instance_shader_parameter(param, v)

func _process(dt: float) -> void:
	_drive(dt)
	if face == null: return
	_next_blink -= dt
	if _next_blink < 0.0: _blink = 1.0; _next_blink = randf_range(1.8, 5.0)
	if _blink > 0.0:
		_blink = maxf(0.0, _blink - dt * 6.5)
		morph("blink", sin(_blink * PI))
	if talking:
		_talk += dt * 9.0
		morph("open", clampf(0.2 + 0.28 * sin(_talk) * sin(_talk * 0.37 + 1.0), 0.0, 0.5)); morph("ee", clampf(sin(_talk * 0.61) * 0.16, 0.0, 0.16))
	elif _talk != 0.0:
		_talk = 0.0; morph("open", 0.0); morph("ee", 0.0)
