extends Node3D
## Stills of the finished world: tour.tscn -- shots=name:x,y,z:tx,ty,tz:fov;... q=2 ; y relative to the ground when written as +n
var a := {}
func _ready() -> void:
	for q in OS.get_cmdline_user_args(): a[q.get_slice("=", 0)] = q.get_slice("=", 1)
	var w := World.new(); add_child(w); var t0 := Time.get_ticks_msec(); await w.build(int(a.get("q", "2"))); print("build ", Time.get_ticks_msec() - t0, " ms"); var c := Camera3D.new(); add_child(c); c.far = 2200.0; c.near = .1
	var P := func(s: String) -> Vector3: var v := s.split(","); var x := float(v[0]); var z := float(v[2]); return Vector3(x, w.height(x, z) + float(v[1].substr(1)) if v[1].begins_with("+") else float(v[1]), z)
	for s in a.shots.split(";"):
		var f: PackedStringArray = s.split(":"); c.fov = float(f[3]) if f.size() > 3 else 60.0; c.look_at_from_position(P.call(f[1]), P.call(f[2])); w.mood_now = SkyKit.MOODS[w.reg(c.position)[5]].duplicate(); for i in 5: await get_tree().process_frame
		var tt := Time.get_ticks_usec(); for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/claude-0/s/745991232482/scratchpad/t_%s.jpg" % f[0], .9)
		print(f[0], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k  vram ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), " MB  frame ", (Time.get_ticks_usec() - tt) / 3000, " ms")
	get_tree().quit()
