class_name Beast extends Node3D
## Non-humanoid creature: displaced mesh, shared clip library, "echo" shader with glowing fissures.
const SPEC := {"spider": ["spider", "spider", 1.2, Color(1, .30, .06), Color(.10, .085, .09), 3.0], "dragon": ["dragon", "dragon", 2.3, Color(1, .26, .04), Color(.115, .09, .09), 4.4], "anka": ["eagle", "bird", 3.6, Color(1, .40, .08), Color(.24, .07, .03), 7.0]}
static var _libs := {}; static var _mats := {}
var anim: AnimationPlayer; var meshes: Array[GeometryInstance3D] = []; var cur := ""; var sk: Skeleton3D; var tempo := 1.0: set = _set_tempo; var _spd := 1.0; var mod: Object = null
func _set_tempo(v: float) -> void: tempo = v; if anim: anim.speed_scale = _spd * v
static func lib(k: String) -> AnimationLibrary:
	if _libs.has(k): return _libs[k]
	var L := AnimationLibrary.new(); var dir := "res://assets/beast/%s/" % k
	for f in ResourceLoader.list_directory(dir):
		if not f.ends_with(".glb"): continue
		var s: Node = (load(dir + f) as PackedScene).instantiate(); var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]; var c := f.get_basename(); var a: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(); if c in ["idle", "walk", "fly-flap", "fly-glide", "flap", "glide"]: a.loop_mode = Animation.LOOP_LINEAR
		L.add_animation(c, a); s.free()
	_libs[k] = L; return L
func setup(id: String) -> Beast:
	var S: Array = SPEC[id]; var m: Node3D = CharVisual.scene("res://assets/beast/%s.glb" % S[0]).instantiate(); add_child(m); m.scale = Vector3.ONE * S[2]
	if not _mats.has(id): var s := ShaderMaterial.new(); s.shader = load("res://shaders/echo.gdshader"); s.set_shader_parameter("alb", load("res://assets/tex/g_rock_d.jpg")); s.set_shader_parameter("nrm", load("res://assets/tex/g_rock_n.jpg")); s.set_shader_parameter("glow", S[3]); s.set_shader_parameter("base", S[4] * 2.2); s.set_shader_parameter("power", S[5]); s.set_shader_parameter("feather", 1.0 if id == "anka" else 0.0); _mats[id] = s
	for mi in m.find_children("*", "MeshInstance3D", true, false): mi.material_override = _mats[id]; mi.extra_cull_margin = 6.0; meshes.append(mi)
	sk = m.find_child("Skeleton3D", true, false); anim = AnimationPlayer.new(); m.add_child(anim); anim.root_node = NodePath(".."); anim.add_animation_library("", lib(S[1])); anim.playback_default_blend_time = .2; play("idle"); return self
func has(n: String) -> bool: return anim.has_animation(n)
func play(n: String, blend := .2, speed := 1.0, _from := -1.0, restart := false) -> void:
	if not anim.has_animation(n): return
	_spd = speed; anim.speed_scale = speed * tempo
	if cur == n and anim.is_playing() and not restart: return
	cur = n; if restart: anim.stop(true)
	anim.play(n, blend)
func clen(n: String) -> float: return anim.get_animation(n).length if anim.has_animation(n) else 1.0
func tint(c: Color) -> void: for m in meshes: m.set_instance_shader_parameter("flash", c.a)
func dissolve(v: float) -> void: for m in meshes: m.set_instance_shader_parameter("dissolve", v)
