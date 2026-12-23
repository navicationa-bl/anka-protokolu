class_name Seed extends Node3D
## Sera's seed: ripens in three seconds; the bud glows when ready.
var t := 0.0; var used := false; var bud: MeshInstance3D; static var _m: Mesh; static var _g: Mesh
func _ready() -> void:
	if not Fx.ok(): return
	if _m == null:
		_m = Prop.lathe([[0.0, .20], [.030, .16], [.062, .09], [.055, .03], [.018, 0.0]], 10); _g = Prop.lathe([[0.002, .22], [.010, .14], [.012, 0.0]], 6)
	var s := MeshInstance3D.new(); s.mesh = _g; s.material_override = Prop.glow_mat(Color(.12, .32, .10), 1.0); add_child(s); bud = MeshInstance3D.new(); bud.mesh = _m; bud.position.y = .20; bud.material_override = Prop.glow_mat(Color(.25, .5, .2), 1.0); add_child(bud); rotation = Vector3(randf_range(-.2, .2), randf() * TAU, randf_range(-.2, .2)); scale = Vector3.ONE * .2; create_tween().tween_property(self, "scale", Vector3.ONE * 1.6, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func ripe() -> bool: return t > 3.0
func _process(dt: float) -> void:
	var was := ripe(); t += dt; if ripe() and not was and bud: bud.material_override = Prop.glow_mat(Color(.75, 1.0, .45), 2.2); bud.scale = Vector3.ONE * 1.7; Fx.ps("motes", Fx.PAL.filiz, global_position + Vector3.UP * .4, .5, Vector3.UP, 40.0, .4); Sfx.at("pop", global_position, -16.0, 1.5)
	if t > 30.0 and not used: wither()
func open() -> void: used = true; queue_free()
func wither() -> void: used = true; var tw := create_tween(); tw.tween_property(self, "scale", Vector3.ONE * .01, .3); tw.tween_callback(queue_free)
