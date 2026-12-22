extends SceneTree
## Prints, for every hero move, the delay between the button and the hit, and when the next input is accepted.
func _init() -> void:
	var lib: AnimationLibrary = load("res://assets/chars/anims.glb"); var L := {}
	for n in lib.get_animation_list(): L[String(n)] = lib.get_animation(n).length
	var db = load("res://scripts/db.gd")
	for id in db.HEROES:
		var H: Dictionary = db.HEROES[id]; var s := ""
		for m in H.combo + [H.heavy, H.skill]:
			var real: float = L.get(m[0], 1.0) / m[1]; var multi: bool = "combo" in m[0]; var hits := [real * .22, real * .42] if multi else [m[2]]; var d: float = minf(real, hits[-1] + .42)
			s += "%s L%.2f hit%.2f dur%.2f next%.2f | " % [m[0], L.get(m[0], 1.0), hits[0], d, d * .62]
		print(id, ": ", s)
	var a := L.keys(); a.sort(); var o := ""
	for n in a: o += "%s:%.2f " % [n, L[n]]
	print(o); quit()
