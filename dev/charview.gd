extends Node3D
# usage: godot res://dev/charview.tscn -- ids=a,b anim=idle_a t=0.5 out=/x.png cam=body|face hdri=day
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="): return a.substr(k.length() + 1)
	return d
func _ready() -> void:
	var ids := arg("ids", "deniz_f").split(","); var e := Environment.new(); var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/hdri/%s.hdr" % arg("hdri", "dusk")); sky.sky_material = pm
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; e.tonemap_exposure = float(arg("exp", "1.0"))
	e.sky_rotation = Vector3(0, deg_to_rad(float(arg("rot", "0"))), 0)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 35, 0); l.light_energy = 1.6; l.light_color = Color(1, .93, .85); l.shadow_enabled = true; add_child(l)
	var r := OmniLight3D.new(); r.position = Vector3(-2, 2.2, -1.5); r.light_energy = 2.0; r.light_color = Color(.5, .7, 1); r.omni_range = 8; add_child(r)
	var fl := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(30, 30); fl.mesh = pl; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.12, .12, .13); fm.roughness = .5; fl.material_override = fm; add_child(fl)
	var n := ids.size(); var sp := float(arg("sp", "0.9")); var hh := 1.7
	for i in n:
		var c := CharVisual.new(); add_child(c); c.setup(ids[i]); c.position.x = (i - (n - 1) * .5) * sp; c.rotation_degrees.y = float(arg("yaw", "0")); hh = c.info.height
		c.play(arg("anim", "idle_a"), 0.0); c.anim.seek(float(arg("t", "0.4")), true); c.anim.pause()
		if arg("mood", "") != "": c.morph(arg("mood", ""), 1.0)
		var ws := arg("weapon", "").split(","); c.equip(ws[i % ws.size()])
	var cam := Camera3D.new(); add_child(cam)
	if arg("cam", "body") == "face": cam.fov = 24; cam.position = Vector3(0, hh - .10, 1.0 + n * .55 * sp); cam.look_at(Vector3(0, hh - .13, 0))
	else: cam.fov = 32; cam.position = Vector3(0, 1.15, 2.6 + n * .95 * sp); cam.look_at(Vector3(0, .95, 0))
	cam.current = true
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(arg("out", "/tmp/o.png")); get_tree().quit()
