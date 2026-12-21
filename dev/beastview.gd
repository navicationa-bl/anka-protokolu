extends Node3D
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="): return a.substr(k.length() + 1)
	return d
func _ready() -> void:
	var e := Environment.new(); var we := WorldEnvironment.new(); we.environment = e; add_child(we); var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/hdri/day.hdr"); sky.sky_material = pm
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.glow_enabled = true; e.ssao_enabled = true
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 40, 0); l.light_energy = 1.8; l.shadow_enabled = true; add_child(l)
	var fl := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(120, 120); fl.mesh = pl; add_child(fl); fl.material_override = MatLib.get_mat("concrete")
	var ids := arg("ids", "spider,dragon,kaiju,anka").split(","); var an := arg("anim", "attack,fire-breath,roar,flap").split(","); var x := 0.0; var gap := [5.0, 14.0, 14.0, 14.0]
	for i in ids.size():
		var b := Beast.new(); add_child(b); b.setup(ids[i]); b.position.x = x; b.rotation.y = .5; x += gap[i % 4]; b.play(an[i % an.size()], 0.0); b.anim.seek(float(arg("t", ".5")), true); b.anim.pause(); print("INFO ", ids[i], " ", b.anim.get_animation_list(), " bones ", b.sk.get_bone_count())
		if ids[i] == "anka": b.position.y = 5.0
	var c := Camera3D.new(); add_child(c); c.fov = 40; c.position = Vector3(x * .42, 8, 30); c.look_at(Vector3(x * .40, 2.6, 0)); c.current = true
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(arg("out", "/tmp/o.png")); get_tree().quit()
