extends Node
## Can a player leave a spot on foot? -- play fresh dev=spot at=x:z[,x:z]
var g: Game
func _ready() -> void: g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func ph(n: int) -> void: for i in n: await get_tree().physics_frame
func _run() -> void:
	while not g.ready_: await fr(1)
	for i in 900:
		if g.hero.st == "move" and i > 30: break
		g.story.stage.skip = true; Inp.tap("jump"); await fr(2)
	g.story.in_talk = false; g.story.set_process(false); g.hero.god = true
	for q in g.args.at.split(","):
		var x := float(q.get_slice(":", 0)); var z := float(q.get_slice(":", 1)); var o := ""
		for k in 12:
			var p := Vector3(x, 0, z); p.y = g.world.floor_at(Vector3(x, g.world.height(x, z) + 1.0, z), g.world.height(x, z)) + .1; g.hero.teleport(p, 0.0); g.cam.yaw = 0.0; await ph(6); var a := k * TAU / 12.0; Inp.bot_move = Vector2(sin(a), -cos(a)); await ph(70); o += "%3d°:%.1f  " % [k * 30, Vector2(g.hero.global_position.x - x, g.hero.global_position.z - z).length()]; Inp.bot_move = Vector2.ZERO
		print("SPOT ", q, " yer ", snappedf(g.world.height(x, z), .1), "  ", o)
		var sp := get_viewport().world_3d.direct_space_state
		for k in 12: var a := k * TAU / 12.0; var f := Vector3(x, g.hero.global_position.y + .9, z); var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(f, f + Vector3(sin(a), 0, -cos(a)) * 12.0, 1)); if r: print("   engel %3d° %.1f m %s" % [k * 30, f.distance_to(r.position), r.collider.name])
	get_tree().quit()
