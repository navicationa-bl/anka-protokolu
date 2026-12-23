class_name Core extends StaticBody3D
## Heart of the foundry; Echoes go for it during a raid.
var on := false; var hp := 3000.0; var mhp := 3000.0
func _ready() -> void: collision_layer = 0; collision_mask = 0; add_to_group("target")
func targetable() -> bool: return on
func mid() -> Vector3: return global_position + Vector3.UP * 1.5
func hurt(a: float, _from: Vector3, _kb := 0.0, _raw := false, _src: Node3D = null) -> void:
	if not on: return
	hp -= a; Fx.number(mid(), int(a), UiKit.RED); Fx.ring(global_position, DB.EL.kor.c, 4.0, .4); Sfx.at("hit_h", global_position); if hp <= 0.0: Game.inst.raid_end(false)
