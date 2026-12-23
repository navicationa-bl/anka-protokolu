extends Node
## Where do draw calls go? -- play fresh dev=draws at=x:z:yaw q=1
var g: Game
func _ready() -> void: g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func m(n: String) -> void:
	await fr(4); await RenderingServer.frame_post_draw; var v := get_viewport().get_viewport_rid(); var R := RenderingServer
	print("DR %-26s gorunen %4d nesne %4d cagri %5dk ucgen | golge %4d cagri %5dk" % [n, R.viewport_get_render_info(v, 0, 0), R.viewport_get_render_info(v, 0, 2), R.viewport_get_render_info(v, 0, 1) / 1000, R.viewport_get_render_info(v, 1, 2), R.viewport_get_render_info(v, 1, 1) / 1000])
func _run() -> void:
	while not g.ready_: await fr(1)
	for i in 900:
		if g.hero.st == "move" and i > 30: break
		g.story.stage.skip = true; Inp.tap("jump"); await fr(2)
	g.story.in_talk = false; g.story.set_process(false); g.hero.god = true
	for q: String in g.args.at.split(","):
		var a: PackedStringArray = q.split(":"); var p := Vector3(float(a[0]), 0, float(a[1])); p.y = g.world.floor_at(Vector3(p.x, g.world.height(p.x, p.z) + 1.0, p.z), g.world.height(p.x, p.z)) + .1; var yaw := deg_to_rad(float(a[2])); g.hero.teleport(p, yaw); g.cam.yaw = yaw + PI; g.cam.pitch = -.12; await fr(20)
		print("--- ", q); await m("hepsi"); var by := {}; var cam := g.cam
		for x in g.find_children("*", "GeometryInstance3D", true, false):
			if not x.is_visible_in_tree(): continue
			var bb: AABB = x.global_transform * x.get_aabb(); var d: float = cam.global_position.distance_to(bb.get_center()); if x.visibility_range_end > 0.0 and d > x.visibility_range_end: continue
			if not cam.is_position_in_frustum(bb.get_center()) and d > bb.size.length() * .5 + 2.0: continue
			var o: Node = x; while o.get_parent() != g and o.get_parent() != g.world and o.get_parent() != null: o = o.get_parent()
			var k := "%s/%s" % [o.name.left(18), x.get_class()]; var s: int = x.mesh.get_surface_count() if x is MeshInstance3D and x.mesh else x.multimesh.mesh.get_surface_count() if x is MultiMeshInstance3D and x.multimesh and x.multimesh.mesh else 1
			if not by.has(k): by[k] = [0, 0]
			by[k][0] += 1; by[k][1] += s
		var K: Array = by.keys(); K.sort_custom(func(u, w): return by[u][1] > by[w][1]); for k in K.slice(0, 14): print("     %-44s %4d nesne %4d yuzey" % [k, by[k][0], by[k][1]])
		g.world.sun.shadow_enabled = false; await m("golgesiz"); g.world.sun.shadow_enabled = true
		var V := []; for x in g.find_children("*", "", true, false): if x is CharVisual and x.visible: V.append(x); x.visible = false
		await m("karaktersiz (%d)" % V.size()); for x in V: x.visible = true
		var S := []; for x in g.world.small: if x.visible: S.append(x); x.visible = false
		await m("kucuk nesnesiz (%d)" % S.size()); for x in S: x.visible = true
		for x in g.world.grass: x[0].visible = false
		await m("cimensiz"); for x in g.world.grass: x[0].visible = true
		var v0 := get_viewport().mesh_lod_threshold
		for th in [2.5, 4.0, 6.0]: get_viewport().mesh_lod_threshold = th; await m("lod %.1f" % th)
		get_viewport().mesh_lod_threshold = v0; for qq in [0, 2]: g.world.apply_quality(qq); await m("kalite %d" % qq)
		g.world.apply_quality(1)
	get_tree().quit()
