extends Node3D
## every hero in one row per state: idle, combat idle, run, first strikes. out=path [heroes=a,b] [spring]
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.2, .2, .27); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.55, .6, .8); e.ambient_light_energy = .4; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.glow_enabled = true; we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 30, 0); sun.light_energy = 1.25; add_child(sun)
	var hs: Array = Array(a.get("heroes", ",".join(DB.HEROES.keys())).split(",")); var R := 5; var sx := 2.3; var sy := 2.5
	for i in hs.size():
		var H: Dictionary = DB.HEROES[hs[i]]; var c0: Array = H.combo[0]; var c1: Array = H.combo[-1]; var P := [[H.idle if hs[i] != "leyl" else "levit", .3], [H.cidle, .3], [H.run, .25], [c0[0], .4], [c1[0], .5]]
		for r in R:
			var v := CharVisual.new(); add_child(v); v.setup(hs[i], a.has("spring")); v.equip(H.w); v.show_weapon(true); v.position = Vector3((i - (hs.size() - 1) * .5) * sx, -(r - (R - 1) * .5) * sy - .95, 0); v.rotation_degrees.y = 30; v.play(P[r][0], 0.0); v.ap.seek(v.clen(P[r][0]) * P[r][1], true); v.ap.speed_scale = 0.0; v.carry = {"lal": {}, "sera": {"pole": 1.0}, "boran": {"pole": 1.0, "shield": 1.0} if r != 2 else {"pole": 1.0, "side": 1.0}, "tomris": {"shoulder": 1.0} if r == 2 else {}}.get(hs[i], {}) if r in [1, 2] else {}
			var lb := Label3D.new(); lb.text = P[r][0]; lb.position = v.position + Vector3(-.6, 2.15, .5); lb.pixel_size = .005; lb.no_depth_test = true; add_child(lb)
	var c := Camera3D.new(); add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = R * sy + .1; c.position = Vector3(0, 0, 20)
	for i in (30 if a.has("spring") else 14): await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(a.out, .93); get_tree().quit()
