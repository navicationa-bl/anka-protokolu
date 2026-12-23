extends Node
## Stills of the riding pose for given heroes: -- play fresh dev=ridet who=lal,tomris
var g: Game
func _ready() -> void: g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func ph(n: int) -> void: for i in n: await get_tree().physics_frame
func _run() -> void:
	while not g.ready_: await fr(1)
	for i in 900:
		if g.hero.st == "move" and i > 30: break
		g.story.stage.skip = true; Inp.tap("jump"); await fr(2)
	var kc := Camera3D.new(); add_child(kc); kc.fov = 42.0; kc.near = .05
	g.story.in_talk = false; g.hero.god = true; g.story.set_process(false); for id in DB.HEROES: G.unlock(id)
	G.s.bike = true; g.ui.visible = false; g.world.apply_quality(1)
	for w in g.args.who.split(","):
		G.s.party.assign([w]); g.hero.build_team(); var p := Vector3(-20, 0, 300); p.y = g.world.height(p.x, p.z) + .3; g.hero.teleport(p, deg_to_rad(200)); await ph(10); Inp.tap("bike"); await ph(12); Inp.bot_move = Vector2(0, -1); await ph(50)
		var b := g.hero.global_transform.basis; var o := g.hero.global_position; g.process_mode = Node.PROCESS_MODE_DISABLED
		for v in [["a", Vector3(2.7, .9, .3)], ["b", Vector3(1.5, 1.4, 2.3)], ["c", Vector3(-1.2, 1.4, -2.4)]]:
			kc.look_at_from_position(o + b * v[1], o + b * Vector3(0, .75, .1)); kc.make_current(); await fr(2); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/claude-0/s/745991232482/scratchpad/rd_%s_%s.jpg" % [w, v[0]], .92)
		g.process_mode = Node.PROCESS_MODE_ALWAYS; g.cam.make_current()
		Inp.bot_move = Vector2.ZERO; g.cam.end_cine(); g.hero.bike.dismount(false); await ph(40)
	print("RIDE ok"); get_tree().quit()
