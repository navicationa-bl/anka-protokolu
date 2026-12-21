class_name Core extends Node3D
## The base core enemies attack during a raid.
var hp := 4000.0; var mhp := 4000.0; var on := false
func _ready() -> void: add_to_group("target")
func targetable() -> bool: return on and hp > 0.0
func hurt(a: float, _p: Vector3, _k := 0.0, _r := false, _s: Node3D = null) -> void:
	if not on or not Net.is_host(): return
	hp = maxf(0.0, hp - a); Fx.burst(global_position + Vector3.UP * 3, Color(1, .5, .1), 16, 6.0, .2, .5); if hp <= 0.0: on = false; Game.inst.raid_end(false)
