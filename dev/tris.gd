extends Node
## Hides one group after another and prints what each costs. -- play fresh dev=tris at=x:z:yaw
var g: Game; var hid: Array = []
func _ready() -> void: g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 4096; _run()
func _process(_d: float) -> void: for x in hid: if is_instance_valid(x): x.visible = false
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func m() -> Vector2i: await fr(4); await RenderingServer.frame_post_draw; var v := get_viewport().get_viewport_rid(); return Vector2i(RenderingServer.viewport_get_render_info(v, 0, 2), RenderingServer.viewport_get_render_info(v, 0, 1))
func _run() -> void:
	while not g.ready_: await fr(1)
	for i in 900:
		if g.hero.st == "move" and i > 30: break
		g.story.stage.skip = true; Inp.tap("jump"); await fr(2)
	g.story.in_talk = false; g.story.set_process(false); g.hero.god = true
	for q: String in g.args.at.split(","):
		var a: PackedStringArray = q.split(":"); var p := Vector3(float(a[0]), 0, float(a[1])); p.y = g.world.floor_at(Vector3(p.x, g.world.height(p.x, p.z) + 1.0, p.z), g.world.height(p.x, p.z)) + .1; var yaw := deg_to_rad(float(a[2])); g.hero.teleport(p, yaw); g.cam.yaw = yaw + PI; g.cam.pitch = -.12; hid = []; await fr(20)
		var G_ := {"karakter": [], "sis": [g.world.mist], "cimen": g.world.grass.map(func(x): return x[0]), "kucuk": g.world.small.duplicate()}
		for x in g.find_children("*", "", true, false): if x is CharVisual: G_.karakter.append(x)
		for x in g.world.land.get_children():
			if x in g.world.small or not x is MeshInstance3D: continue
			var k: String = "zemin" if x.material_override == g.world.tmat else "sehir" if x.material_override == g.world.mat else "folia" if x.material_override == g.world.fmat else "diger"; if not G_.has(k): G_[k] = []
			G_[k].append(x)
		var all := await m(); print("TRIS --- ", q, "  toplam ", all)
		for k in G_: hid = G_[k]; var n := await m(); print("TRIS %-10s cagri %4d ucgen %4dk (%d nesne)" % [k, all.x - n.x, (all.y - n.y) / 1000, hid.size()]); for x in hid: x.visible = true
		hid = []
	get_tree().quit()
