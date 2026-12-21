extends Node3D
# ids=a,b,c  (env models) rowsize, out, hdri
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="): return a.substr(k.length() + 1)
	return d
func aabb_of(n: Node3D) -> AABB:
	var bb := AABB(); var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.global_transform * m.get_aabb()
		if first: bb = b; first = false
		else: bb = bb.merge(b)
	return bb
func _ready() -> void:
	var e := Environment.new(); var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/hdri/%s.hdr" % arg("hdri", "day")); sky.sky_material = pm
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42, 35, 0); l.light_energy = 1.8; l.shadow_enabled = true; add_child(l)
	var fl := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(400, 400); fl.mesh = pl; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.3, .3, .3); fl.material_override = fm; add_child(fl)
	RenderingServer.global_shader_parameter_set("night", float(arg("night", "0"))); RenderingServer.global_shader_parameter_set("wetness", float(arg("wet", "0")))
	if float(arg("night", "0")) > .5: l.light_energy = .15; e.glow_enabled = true; e.background_energy_multiplier = .5; fm.roughness = .15
	var ids := arg("ids", "").split(","); var cols := int(arg("cols", "8")); var cell := float(arg("cell", "3")); var i := 0
	for id in ids:
		var path := id if id.begins_with("res://") else "res://assets/city/%s.glb" % id if ResourceLoader.exists("res://assets/city/%s.glb" % id) else "res://assets/mach/%s.glb" % id if ResourceLoader.exists("res://assets/mach/%s.glb" % id) else "res://assets/env/%s/%s.gltf" % [id, id]
		if not ResourceLoader.exists(path): print("ERROR missing ", path); continue
		var n: Node3D = load(path).instantiate(); add_child(n)
		if path.contains("/city/") or path.contains("/mach/"): MatLib.bind(n)
		var bb := aabb_of(n); var s := 1.0 if arg("fit", "1") == "0" else cell * .86 / maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
		n.scale *= s; var c := bb.get_center() * s
		n.position = Vector3((i % cols - (cols - 1) * .5) * cell - c.x, -bb.position.y * s, (i / cols) * cell - c.z)
		var t := Label3D.new(); t.text = "%s %.1fm" % [id.get_file(), maxf(bb.size.x, maxf(bb.size.y, bb.size.z))]; t.pixel_size = cell * .0014; t.font_size = 40; t.position = Vector3((i % cols - (cols - 1) * .5) * cell, .05, (i / cols) * cell + cell * .5); t.rotation_degrees.x = -50; add_child(t); i += 1
	var rows := (i - 1) / cols + 1; var cam := Camera3D.new(); add_child(cam); cam.fov = 40
	var w := cols * cell; var tgt := Vector3(0, cell * .2, (rows - 1) * cell * .5); var pitch := deg_to_rad(float(arg("pitch", "35")))
	var dist := maxf(w * .82, rows * cell * 1.25) * float(arg("zoom", "1")); cam.position = tgt + Vector3(0, sin(pitch), cos(pitch)) * dist; cam.look_at(tgt); cam.current = true
	for k in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(arg("out", "/tmp/o.png")); get_tree().quit()
