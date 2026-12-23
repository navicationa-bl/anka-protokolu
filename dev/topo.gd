extends Node3D
## Top-down tiles of the finished world for the map screen
func _ready() -> void:
	var w := World.new(); add_child(w); await w.build(2); w.set_process(false); var e: Environment = w.env; e.fog_enabled = false; e.ambient_light_color = Color(.72, .70, .78); e.ambient_light_energy = 1.6; e.ssao_enabled = false; e.glow_enabled = false; e.tonemap_exposure = 1.5
	w.sun.light_color = Color(1, .95, .88); w.sun.light_energy = 1.6; w.sun.rotation_degrees = Vector3(-46, 40, 0); w.sun.shadow_enabled = false; RenderingServer.global_shader_parameter_set("mood", Vector4(.2, .19, .2, .1))
	for m in w.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 0.0
	var vp := SubViewport.new(); vp.size = Vector2i(1024, 1024); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var c := Camera3D.new(); vp.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 320.0; c.far = 700.0; c.rotation_degrees.x = -90; c.current = true
	for j in 4:
		for i in 4:
			c.position = Vector3(-480 + i * 320, 420, -480 + j * 320)
			for k in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("/tmp/claude-0/s/745991232482/scratchpad/m_%d%d.png" % [j, i]); print("tile ", j, i)
	get_tree().quit()
