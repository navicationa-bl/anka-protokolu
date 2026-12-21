extends Node
func _ready() -> void:
	var bad := 0
	for d in ["res://scripts/", "res://dev/"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") and f != "check.gd":
				var s := load(d + f) as GDScript
				if s == null or not s.can_instantiate(): bad += 1; print("BAD ", d + f)
	print("CHECK bad=", bad); get_tree().quit(bad)
