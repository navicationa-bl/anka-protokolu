extends Node3D
## Preview of generated geometry: godot res://dev/wview.tscn -- f=pv_houses,pv_cath cam=x,y,z at=x,y,z fov=50 out=name
var a := {}
func v(k: String, d: Vector3) -> Vector3:
	if not a.has(k): return d
	var p: PackedStringArray = a[k].split(","); return Vector3(float(p[0]), float(p[1]), float(p[2]))
func _ready() -> void:
	for q in OS.get_cmdline_user_args(): a[q.get_slice("=", 0)] = q.get_slice("=", 1)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/world.gdshader"); m.set_shader_parameter("ta", load("res://assets/world/arr_a.png")); m.set_shader_parameter("tn", load("res://assets/world/arr_n.png")); var x := 0.0
	var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/folia.gdshader"); fm.set_shader_parameter("ta", load("res://assets/world/folia.png")); fm.set_shader_parameter("tg", load("res://assets/world/folia_g.png"))
	for f in a.get("f", "pv_houses").split(","): var fo: bool = f.ends_with("f"); var mi := MeshInstance3D.new(); mi.mesh = MeshBin.mesh("/home/user/lab/w/%s.bin" % f, fm if fo else m, not fo); mi.position.x = x; add_child(mi); print(f, " tris ", mi.mesh.surface_get_array_index_len(0) / 3, " aabb ", mi.mesh.get_aabb()); x += float(a.get("dx", "0"))
	var g := MeshInstance3D.new(); g.mesh = PlaneMesh.new(); g.mesh.size = Vector2(600, 600); var gm := StandardMaterial3D.new(); gm.albedo_color = Color(.10, .10, .11); g.material_override = gm; add_child(g)
	var s := DirectionalLight3D.new(); s.light_color = Color(.62, .66, 1.0); s.light_energy = 1.1; s.shadow_enabled = true; s.rotation_degrees = Vector3(-38, float(a.get("sun", "35")), 0); s.directional_shadow_max_distance = 120; add_child(s)
	add_child(SkyKit.make(2)); var c := Camera3D.new(); add_child(c); c.fov = float(a.get("fov", "55")); c.look_at_from_position(v("cam", Vector3(20, 6, 26)), v("at", Vector3(24, 6, 0))); c.far = 3000
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/claude-0/s/745991232482/scratchpad/%s.jpg" % a.get("out", "wv"), .92); get_tree().quit()
