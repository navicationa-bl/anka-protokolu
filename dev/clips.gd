extends Node3D
## contact sheet: who=lal clips=a,b,c n=6 out=path [w=katana] [yaw=30]
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.2, .2, .27); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.55, .6, .8); e.ambient_light_energy = .4; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.glow_enabled = true; we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 30, 0); sun.light_energy = 1.25; add_child(sun)
	var cl: PackedStringArray = a.clips.split(","); var n := int(a.get("n", "6")); var sx := float(a.get("sx", "1.5")); var sy := 2.3; var k := 0; var vis := []; var who: PackedStringArray = a.who.split(",")
	for r in cl.size():
		for i in n:
			var v := CharVisual.new(); add_child(v); var h: String = who[r % who.size()]; v.setup(h, a.has("spring")); if a.has("w"): v.equip(a.w); v.show_weapon(true)
			if a.has("g"): var q: PackedStringArray = a.g.split("/"); for wa in v.weap: wa.get_child(0).rotation_degrees = Vector3(float(q[0]), float(q[1]), float(q[2]))
			v.position = Vector3((i - (n - 1) * .5) * sx, -(r - (cl.size() - 1) * .5) * sy - .9, 0); v.rotation_degrees.y = float(a.get("yaw", "35")); var L := v.clen(cl[r]); v.play(cl[r], 0.0); v.ap.seek(L * i / maxf(1, n - 1) * .999, true); v.ap.speed_scale = 0.0; vis.append(v)
		var lb := Label3D.new(); lb.text = "%s %.2f" % [cl[r], CharVisual.clips.get(cl[r], {"len": 0}).len]; lb.position = Vector3(-(n * .5) * sx + .1, -(r - (cl.size() - 1) * .5) * sy + .95, .5); lb.pixel_size = .006; lb.no_depth_test = true; add_child(lb)
	var c := Camera3D.new(); add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = cl.size() * sy + .1; c.position = Vector3(0, 0, 20); c.keep_aspect = Camera3D.KEEP_HEIGHT
	for i in (30 if a.has("spring") else 4): await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(a.out, .92); get_tree().quit()
