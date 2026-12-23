extends Node
## Script cost per frame at busy spots (headless): -- play fresh dev=perf
var g: Game
func _ready() -> void: g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; _run()
func meas(n: String) -> void:
	for i in 40: await get_tree().process_frame
	var a := []; var b := []; for i in 180: await get_tree().process_frame; a.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0); b.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	a.sort(); b.sort(); print("PERF %-14s process med %.2f p95 %.2f  physics med %.2f p95 %.2f ms  nodes %d enemies %d" % [n, a[90], a[171], b[90], b[171], Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Enemy.all.size()])
func put(x: float, z: float) -> void: g.hero.teleport(Vector3(x, g.world.floor_at(Vector3(x, g.world.height(x, z) + 1.0, z), g.world.height(x, z)) + .2, z), 0.0)
func _run() -> void:
	while not g.ready_: await get_tree().process_frame
	g.story.in_talk = false; g.hero.god = true; for id in DB.HEROES: G.unlock(id)
	G.s.party.assign(["lal", "nihan", "sera", "tomris"]); g.hero.build_team(); G.s.quest = "b8"
	for s in [["meydan", -6, 60], ["ova", -40, 350], ["orman", 340, -40], ["yarik", -330, 20]]: put(s[1], s[2]); await meas(s[0])
	put(-6, 300); g.spawn_wave(["yanki_er", "yanki_er", "orumcek", "yanki_er", "yanki_dokuyan", "muhafiz", "fenerci", "yanki_dev"], g.hero.global_position + Vector3(0, 0, -5), 20, "x"); var tm := get_tree().create_timer(6.0); _spam(tm); await meas("dovus8"); g.clear_tag("x"); get_tree().quit()
func _spam(tm: SceneTreeTimer) -> void: while tm.time_left > 0.0: Inp.tap("attack"); await get_tree().create_timer(.15).timeout
