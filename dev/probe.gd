extends Node
## -- play fresh dev=probe pts=x,z;x,z  : prints floor heights
func _ready() -> void:
	var g := Game.inst; while not g.ready_: await get_tree().process_frame
	for i in 5: await get_tree().physics_frame
	for p in g.args.pts.split(";"):
		var a: PackedStringArray = p.split(","); var v := Vector3(float(a[0]), 0, float(a[1])); var top := g.world.height(v.x, v.z)
		g.hero.global_position = Vector3(v.x, top + 2, v.z)
		for i in 3: await get_tree().physics_frame
		var fr := []
		for k in 12: var d := Vector3(sin(k * TAU / 12), 0, cos(k * TAU / 12)); var o := Vector3(v.x, g.world.floor_at(v, top) + 1.4, v.z); var r := g.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 30.0, 1)); fr.append(int(o.distance_to(r.position)) if r else 30)
		print(fr, "%s  land %.2f  floor %.2f" % [p, top, g.world.floor_at(v, top)])
	get_tree().quit()
