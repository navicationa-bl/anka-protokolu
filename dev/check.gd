extends Node
## Loads every script and reports parse errors.
func _ready() -> void:
	var bad := 0
	for d in ["res://scripts", "res://dev"]:
		for f in DirAccess.get_files_at(d): if f.ends_with(".gd"): var s = load(d + "/" + f); if s == null or not s.can_instantiate(): print("BAD ", f); bad += 1
	print("CHECK bad=", bad); get_tree().quit(1 if bad else 0)
