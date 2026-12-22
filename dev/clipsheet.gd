extends Node3D
## Pose contact sheet. rows=clip:t0:t1;clip:t0:t1  n=columns  id=hero  w=weapon
func _ready() -> void:
	var A := {}; for a in OS.get_cmdline_user_args(): A[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var e := Environment.new(); var we := WorldEnvironment.new(); we.environment = e; add_child(we); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.30, .33, .38); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.7, .75, .85); e.ambient_light_energy = .8
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 30, 0); l.light_energy = 1.5; add_child(l)
	var rows := String(A.rows).split(";"); var n := int(A.get("n", "12")); var sx := 2.3; var sy := 2.35
	for r in rows.size():
		var q := rows[r].split(":")
		for i in n:
			var c := CharVisual.new(); add_child(c); c.setup(A.get("id", "deniz_f")); c.equip(q[3] if q.size() > 3 else A.get("w", "")); c.position = Vector3((i - (n - 1) * .5) * sx, -r * sy, 0); c.rotation_degrees.y = float(A.get("yaw", "35")); c.set_process(false)
			var t := lerpf(float(q[1]), float(q[2]), float(i) / (n - 1)); c.play(q[0], 0.0); c.anim.seek(t, true); c.anim.pause()
			var lb := Label3D.new(); lb.text = "%s %.2f" % [q[0] if i == 0 else "", t]; lb.font_size = 40; lb.pixel_size = .006; lb.position = c.position + Vector3(0, 2.0, .6); add_child(lb)
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.keep_aspect = Camera3D.KEEP_WIDTH; cam.size = n * sx + .2; cam.position = Vector3(0, -(rows.size() - 1) * sy * .5 + 1.05, 20); cam.current = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(A.out + "/" + A.get("name", "sheet") + ".jpg", .85); get_tree().quit()
