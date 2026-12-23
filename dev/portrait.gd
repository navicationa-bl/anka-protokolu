extends Node3D
## Renders transparent hero art (1000x1400) and square faces (320) for the interface: godot res://dev/portrait.tscn -- ids=lal,...
const POSE := {"lal": ["cidle_lal", .35, -14.0, "", true], "nihan": ["cidle_nihan", .3, 12.0, "alay", true], "yaren": ["idle_yaren", .3, -10.0, "mutlu", false], "tomris": ["idle_tomris", .4, 10.0, "", false], "sera": ["idle_sera", .3, -8.0, "mutlu", true], "leyl": ["levit", .4, 8.0, "", true], "mirsa": ["cidle_mirsa", .3, -12.0, "alay", true], "boran": ["idle_boran", .3, 10.0, "", false]}
var a := {}
func _ready() -> void:
	for q in OS.get_cmdline_user_args(): a[q.get_slice("=", 0)] = q.get_slice("=", 1)
	G.set_.q = 3; var vp := SubViewport.new(); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_8X; vp.size = Vector2i(1000, 1400); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	RenderingServer.global_shader_parameter_set("char_amb", Vector3(.34, .31, .37)); RenderingServer.global_shader_parameter_set("rim_col", Vector3(1.0, .82, .66)); RenderingServer.global_shader_parameter_set("mood", Vector4(0, 0, 0, 0))
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.12; e.tonemap_white = 8.0; e.adjustment_enabled = true; e.adjustment_contrast = 1.10; e.adjustment_saturation = 1.16; we.environment = e; vp.add_child(we)
	var cam := Camera3D.new(); vp.add_child(cam); cam.fov = 20
	for id in a.get("ids", "lal,nihan,yaren,tomris,sera,leyl,mirsa,boran").split(","):
		var P: Array = POSE.get(id, ["idle_leyl", .3, -10.0, "", false]); var L := []; var c: Color = DB.EL[DB.HEROES[id].el].c if DB.HEROES.has(id) else Color(1, .7, .45)
		for l in [[Vector3(-26, 38, 0), Color(1, .93, .86), 1.12], [Vector3(-16, 212, 0), c, 1.5], [Vector3(-8, 138, 0), Color(.62, .68, 1), .5]]: var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_color = l[1]; d.light_energy = l[2]; d.shadow_enabled = l[0].y < 40.0; vp.add_child(d); L.append(d)
		var v := CharVisual.new(); vp.add_child(v); v.setup(id); v.rotation.y = deg_to_rad(P[2]); if DB.HEROES.has(id): v.equip(DB.HEROES[id].w); v.show_weapon(P[4])
		v.play(P[0] if v.has(P[0]) else "idle_leyl", 0.0, .02, v.clen(P[0]) * P[1]); v.face(P[3]); v._blink = 99.0
		for i in 26: await get_tree().process_frame
		var h := v.bone_pos("Head"); var y := h.y - .42; cam.look_at_from_position(Vector3(h.x * .5, y + .05, 5.3), Vector3(h.x * .5, y, 0)); v.look_at = cam.position
		for i in 14: await get_tree().process_frame
		await RenderingServer.frame_post_draw; if DB.HEROES.has(id): vp.get_texture().get_image().save_webp("res://assets/ui/art_%s.webp" % id, true, .92)
		v.show_weapon(false); h = v.bone_pos("Head"); var ff := h + Vector3(0, .085, 0); vp.size = Vector2i(512, 512); cam.fov = 13; cam.look_at_from_position(ff + Vector3(.18, .02, 2.55), ff); for i in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.resize(320, 320, Image.INTERPOLATE_LANCZOS); im.save_webp("res://assets/ui/face_%s.webp" % id, true, .92); vp.size = Vector2i(1000, 1400); cam.fov = 20
		v.queue_free(); for d in L: d.queue_free()
		print("ok ", id); await get_tree().process_frame
	get_tree().quit()
