extends Node3D
# usage: cam=x,y,z look=x,y,z hour= rain= q= out=   (several shots separated by ;)
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="): return a.substr(k.length() + 1)
	return d
func v3(s: String) -> Vector3: var p := s.split(","); return Vector3(float(p[0]), float(p[1]), float(p[2]))
func _ready() -> void:
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720)
	var t0 := Time.get_ticks_msec(); var w := World.new(); add_child(w); var cam := Camera3D.new(); add_child(cam); cam.fov = 60; cam.far = 4000; cam.current = true
	w.progress.connect(func(p, s): print("INFO ", Time.get_ticks_msec() - t0, " ", p, " ", s))
	await w.build(int(arg("q", "2"))); print("INFO build ms ", Time.get_ticks_msec() - t0); w.day_speed = 0.0; w.set_process(true)
	var cs := arg("cam", "0,30,60").split(";"); var ls := arg("look", "0,10,0").split(";"); var hs := arg("hour", "11").split(";"); var rs := arg("rain", "0").split(";"); var os := arg("out", "/tmp/o.png")
	for i in cs.size():
		cam.position = v3(cs[i]); cam.look_at(v3(ls[mini(i, ls.size() - 1)])); w.hour = float(hs[mini(i, hs.size() - 1)]); w.rain = float(rs[mini(i, rs.size() - 1)]); w.weather = "yagmur" if w.rain > .5 else "acik"; w.weather_timer = 999; w.update_sky(true); w._lamp_t = -1
		for k in int(arg("fr", "9")): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(os.replace(".png", "%d.png" % i)); print("INFO shot ", i, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
