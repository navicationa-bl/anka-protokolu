extends Node
func _ready() -> void: _run()
func _run() -> void:
	var g := Game.inst; while not g.ready_: await get_tree().process_frame
	for r in 2: for ty in DB.ENEMIES: var t := Time.get_ticks_usec(); var e := g.spawn(ty, 5, g.hero.global_position + Vector3(3, 0, 3), "x"); var t2 := Time.get_ticks_usec(); await get_tree().process_frame; print("SPAWN %d %-14s %.1f ms" % [r, ty, (t2 - t) / 1000.0]); g.clear_tag("x"); await get_tree().process_frame
	get_tree().quit()
