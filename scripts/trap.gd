class_name Trap extends Node3D
## Yaren's lightning snare: arms after a moment, jolts everything that steps in, four pulses.
var h: Hero; var own: Dictionary; var n := 4; var cd := .35; var life := 9.0
func setup(hero: Hero, m: Dictionary, p: Vector3) -> void:
	h = hero; own = m; global_position = p; Fx.mark(p, DB.EL.akim.c, 1, 2.6, 9.0); var o := Prop.star(); add_child(o); o.position.y = .5; o.scale = Vector3.ONE * 1.8
func _physics_process(dt: float) -> void:
	cd -= dt; life -= dt; if life < 0.0 or n <= 0 or not is_instance_valid(h): queue_free(); return
	if cd > 0.0: return
	for e in Enemy.all: if e.alive() and e.global_position.distance_to(global_position) < 3.2 + e.rad:
		cd = .55; n -= 1; Fx.element_burst(global_position, "akim", 3.4); Sfx.at("shot2", global_position, -3.0)
		for o in h.area(global_position + Vector3.UP * .5, 3.4, .62, 18.0, "skill", "akim", false): if is_instance_valid(o): o.effect("stun", .7)
		return
