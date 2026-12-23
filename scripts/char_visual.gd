class_name CharVisual extends Node3D
## Animated character: shared clip library, toon materials, spring bones, face, weapons.
static var _lib: AnimationLibrary; static var _mats := {}; static var _info := {}; static var _noise: Texture2D; static var clips := {}
var id := ""; var sk: Skeleton3D; var ap: AnimationPlayer; var root: Node3D; var info := {}; var meshes: Array[MeshInstance3D] = []; var head: MeshInstance3D; var spring: SpringBoneSimulator3D; var weap: Array[Node3D] = []; var cur := ""
var morphs := {}; var expr := {}; var _ew := {}; var _blink := 2.0; var _talk := 0.0; var _tv := 0.0; var mod: CharMod; var look_at = null; var aim_at = null; var lean := Vector2.ZERO; var hold := 0.0; var carry := {}; var ride := false; var crouch := 0.0; var rise := 0.0; var tempo := 1.0: set = _set_tempo; var _spd := 1.0; var height := 1.7
const EXPR := {"": {}, "mutlu": {"smile": .8, "soft": .25}, "gul": {"joy": .85}, "uzgun": {"brow_sad": .9, "frown": .5}, "agla": {"sad": .8}, "kizgin": {"brow_angry": 1.0, "frown": .35}, "ofke": {"angry": .9}, "sasir": {"surprised": .7}, "aci": {"brow_sad": .8, "blink": .55, "E": .35}, "kapali": {"blink": 1.0}, "alay": {"smile": .55, "brow_angry": .35, "blink": .15}, "yorgun": {"blink": .35, "brow_sad": .4}}

static func lib() -> AnimationLibrary:
	if _lib == null:
		var n: Node = load("res://assets/chars/anims.glb").instantiate(); var a: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]; _lib = a.get_animation_library(a.get_animation_library_list()[0]).duplicate(true); n.free()
		clips = JSON.parse_string(FileAccess.get_file_as_string("res://assets/chars/anims.json"))
		for k in _lib.get_animation_list():
			var an := _lib.get_animation(k)
			for t in an.get_track_count(): an.track_set_path(t, NodePath("Skeleton3D:" + String(an.track_get_path(t).get_concatenated_subnames())))
		for k in clips: if _lib.has_animation(k): _lib.get_animation(k).loop_mode = Animation.LOOP_LINEAR if clips[k].get("loop", false) else Animation.LOOP_NONE
	return _lib
static var _ps := {}
static func scene(p: String) -> PackedScene: # keeps scenes in memory: reading them again for every enemy caused visible hitches
	if not _ps.has(p): _ps[p] = load(p)
	return _ps[p]
static func noise() -> Texture2D:
	if _noise == null: _noise = load("res://assets/fx/fur.png") if ResourceLoader.exists("res://assets/fx/fur.png") else null
	return _noise
static func mat(who: String, part: String) -> ShaderMaterial:
	var k := who + part
	if _mats.has(k): return _mats[k]
	var m := ShaderMaterial.new(); var t := "o" if part == "outfit" else "h"; m.shader = load("res://shaders/%s.gdshader" % ("fur" if part == "fur" else "toon")); m.set_shader_parameter("alb", load("res://assets/chars/%s_%s.webp" % [who, t]))
	if part == "fur": m.set_shader_parameter("noise_t", noise())
	else:
		m.set_shader_parameter("mask", load("res://assets/chars/%s_%sm.webp" % [who, t])); m.set_shader_parameter("hair_amt", 1.0 if part == "head" else 0.0)
		if int(G.set_.q) > 0: var o := ShaderMaterial.new(); o.shader = load("res://shaders/outline.gdshader"); o.set_shader_parameter("alb", load("res://assets/chars/%s_%s.webp" % [who, t])); m.next_pass = o
	_mats[k] = m; return m
static func weapon_mat() -> ShaderMaterial:
	if not _mats.has("weap"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/toon.gdshader"); m.set_shader_parameter("alb", load("res://assets/weap/weap.webp")); m.set_shader_parameter("mask", load("res://assets/weap/weap_m.webp")); _mats.weap = m
	return _mats.weap
static func weapon(n: String) -> Node3D:
	var w: Node3D = scene("res://assets/weap/w_%s.glb" % n).instantiate()
	for m in w.find_children("*", "MeshInstance3D", true, false): m.material_override = weapon_mat(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return w

func setup(who: String, springs := true) -> void:
	id = who; root = scene("res://assets/chars/%s.glb" % who).instantiate(); add_child(root); sk = root.find_children("*", "Skeleton3D", true, false)[0]
	if not _info.has(who): _info[who] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/chars/%s.json" % who))
	info = _info[who]; height = info.height
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var p := "outfit" if m.name.begins_with("outfit") else "fur" if m.name.begins_with("fur") else "head"; m.material_override = mat(who, p); meshes.append(m); m.extra_cull_margin = .6
		if p == "fur": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if p == "head": head = m; for i in m.mesh.get_blend_shape_count(): morphs[String(m.mesh.get_blend_shape_name(i))] = i
	sk.motion_scale = sk.get_bone_rest(sk.find_bone("Hips")).origin.y; sk.name = "Skeleton3D"; ap = AnimationPlayer.new(); root.add_child(ap); ap.add_animation_library("", lib()); ap.root_node = ap.get_path_to(sk.get_parent()); ap.playback_default_blend_time = .12; ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	mod = CharMod.new(); mod.cv = self; sk.add_child(mod)
	if springs: _springs()
const SK := {"hair": [.9, .45, .06, .03], "tail": [1.3, .35, .03, .05], "ear": [3.5, .5, 0.0, .01], "skirt": [1.2, .5, .08, .03], "coat": [.8, .45, .12, .03]}
func _springs() -> void:
	spring = SpringBoneSimulator3D.new(); sk.add_child(spring); var n := 0
	for c in info.springs: if sk.find_bone(c.j[0]) >= 0 and sk.find_bone(c.j[-1]) >= 0: n += 1
	spring.setting_count = n; var i := 0; var hs: float = sk.motion_scale
	for c in info.springs:
		if sk.find_bone(c.j[0]) < 0 or sk.find_bone(c.j[-1]) < 0: continue
		spring.set_root_bone_name(i, c.j[0]); spring.set_end_bone_name(i, c.j[-1]); var e := Vector3(c.end[0], c.end[1], c.end[2]); spring.set_extend_end_bone(i, true); spring.set_end_bone_length(i, maxf(.02, e.length())); spring.set_end_bone_direction(i, SpringBoneSimulator3D.BONE_DIRECTION_FROM_PARENT)
		var k: Array = SK.get(c.get("k", "hair"), SK.hair); spring.set_stiffness(i, k[0] * float(c.get("st", 1.0))); spring.set_drag(i, k[1]); spring.set_gravity(i, float(c.get("g", k[2])) * 2.0); spring.set_radius(i, float(c.get("r", k[3]))); spring.set_enable_all_child_collisions(i, true); i += 1
	for b in [["Head", "Neck", .098, Vector3(0, .09, -.005)], ["Chest", "", .105, Vector3(0, .04, 0)], ["Hips", "", .115, Vector3(0, 0, 0)]]:
		var s := SpringBoneCollisionSphere3D.new(); s.radius = b[2] * hs; s.bone_name = b[0]; s.position_offset = b[3] * hs; spring.add_child(s)
	for s in ["L_", "R_"]:
		for q in [["UpperLeg", .072, -.22], ["LowerLeg", .055, -.2]]: var c := SpringBoneCollisionCapsule3D.new(); c.radius = q[1] * hs; c.height = .46 * hs; c.bone_name = s + q[0]; c.position_offset = Vector3(0, q[2] * hs, 0); spring.add_child(c)
func reset_springs() -> void: if spring: spring.reset()
func lod(l: int) -> void:
	# 0 full, 1 no springs, 2 frozen face too
	if spring: spring.active = l == 0
	mod.active = l < 2

# ------------------------------------------------------------ animation
func has(c: String) -> bool: return lib().has_animation(c)
func clen(c: String) -> float: return float(clips[c].len) if clips.has(c) else .5
func play(c: String, blend := .14, speed := 1.0, from := -1.0, restart := false) -> void:
	if not lib().has_animation(c): return
	_spd = speed; ap.speed_scale = speed * tempo
	if cur == c and not restart: return
	cur = c
	if restart and ap.current_animation == c: ap.stop(true)
	ap.play(c, blend)
	if from >= 0.0: ap.seek(from, false)
func _set_tempo(v: float) -> void: tempo = v; if ap: ap.speed_scale = _spd * v
func playing() -> bool: return ap.is_playing()
## plays a baked strike clip so its contact frame lands exactly after tc seconds
func strike(c: String, tc: float, blend := .05) -> void: var m: float = clips[c].get("tc", .1) if clips.has(c) else .1; play(c, blend, m / maxf(tc, .02), -1.0, true)

# ------------------------------------------------------------ face
func face(e: String) -> void: expr = EXPR.get(e, {})
func talk(t: float) -> void: _talk = t
func _process(dt: float) -> void:
	if head == null or mod == null or not mod.active: return
	_blink -= dt; var b := 0.0
	if _blink < .16: b = 1.0 - absf(_blink - .08) / .08
	if _blink <= 0.0: _blink = randf_range(1.6, 5.0)
	_talk -= dt; _tv = lerpf(_tv, (absf(sin(Time.get_ticks_msec() * .0125)) * .55 + absf(sin(Time.get_ticks_msec() * .021)) * .4) if _talk > 0.0 else 0.0, 1.0 - exp(-22.0 * dt))
	for k in morphs:
		var v: float = expr.get(k, 0.0)
		if k == "blink": v = maxf(v, b)
		elif k == "A": v += _tv
		var o: float = _ew.get(k, 0.0)
		if absf(o - v) > .004: o = v if k == "blink" or k == "A" else lerpf(o, v, 1.0 - exp(-14.0 * dt)); _ew[k] = o; head.set_blend_shape_value(morphs[k], o)

# ------------------------------------------------------------ equipment and tint
## slots: [weapon, bone, position, tilt]; blade (+Y) leaves the fist on the thumb side, edge / barrel (+Z) points along the hand
const GRIP := {"katana": [["katana", "R_Hand", Vector3(-.075, -.022, .012), 12.0]], "daggers": [["dagger", "R_Hand", Vector3(-.075, -.022, .010), 16.0], ["dagger", "L_Hand", Vector3(.075, -.022, .010), 16.0]], "pistols": [["pistol", "R_Hand", Vector3(-.085, -.028, .02), 0.0], ["pistol", "L_Hand", Vector3(.085, -.028, .02), 0.0]], "greatsword": [["greatsword", "R_Hand", Vector3(-.075, -.022, .012), 8.0]], "staff": [["staff", "R_Hand", Vector3(-.075, -.022, .012), 0.0]], "astrolabe": [], "claws": [], "halberd": [["halberd", "R_Hand", Vector3(-.075, -.022, .012), 0.0], ["shield", "L_LowerArm", Vector3(.16, -.01, .07), 999.0]],
	"blade": [["katana", "R_Hand", Vector3(-.075, -.022, .012), 12.0]], "spear": [["halberd", "R_Hand", Vector3(-.075, -.022, .012), 0.0]], "club": [["greatsword", "R_Hand", Vector3(-.075, -.022, .012), 8.0]], "scepter": [["staff", "R_Hand", Vector3(-.075, -.022, .012), 0.0]], "lamp": [["lamp", "R_Hand", Vector3(-.075, -.022, .012), 0.0]], "bellhammer": [["bellhammer", "R_Hand", Vector3(-.075, -.022, .012), 0.0]]}
static func grip(s: Array) -> Transform3D:
	if s[3] > 900.0: return Transform3D(Basis.from_euler(Vector3(0, 0, -PI * .5)), s[2])
	var r: bool = s[1].begins_with("R"); return Transform3D((Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)) if r else Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))) * Basis(Vector3.RIGHT, deg_to_rad(s[3])), s[2])
func equip(w: String) -> void:
	for x in weap: x.queue_free()
	weap.clear()
	for s in GRIP.get(w, []):
		var a := BoneAttachment3D.new(); a.bone_name = s[1]; sk.add_child(a); var n := weapon(s[0]); a.add_child(n); n.transform = grip(s); weap.append(a)
func show_weapon(on: bool) -> void:
	hold = 1.0 if on else 0.0
	for x in weap: x.visible = on
func tint(c: Color) -> void: for m in meshes: m.set_instance_shader_parameter("flash", c)
func dissolve(v: float) -> void: for m in meshes: m.set_instance_shader_parameter("dissolve", v)
func bone_pos(b: String) -> Vector3: var i := sk.find_bone(b); return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else global_position + Vector3.UP
func ghost(col: Color, life := .35) -> void:
	if not Fx.ok(): return # afterimage: baked pose, one draw call
	var h := Node3D.new(); Game.inst.add_child(h)
	for m in meshes:
		if m.name.begins_with("fur"): continue
		var g := MeshInstance3D.new(); g.mesh = m.bake_mesh_from_current_skeleton_pose(); g.material_override = Fx.ghost_mat(); h.add_child(g); g.global_transform = m.global_transform; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.set_instance_shader_parameter("col", col); var tw := g.create_tween(); tw.tween_method(func(v: float): g.set_instance_shader_parameter("a", v), 1.0, 0.0, life)
	h.get_tree().create_timer(life).timeout.connect(h.queue_free)
