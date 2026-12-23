class_name Shot extends Node3D
## Projectile of a hero. Bends slightly towards its target; `landed` receives the impact point.
var h: Hero; var v := Vector3.ZERO; var mult := 1.0; var po := 5.0; var el := "fiz"; var kind := "attack"; var life := 1.1; var tgt: Enemy; var landed := Callable(); var own: Dictionary
static func fire(hero: Hero, p: Vector3, dir: Vector3, sp: float, ml: float, poise: float, e: String, k := "attack", size := .2, cb := Callable()) -> void:
	var s := Shot.new(); s.h = hero; s.v = dir * sp; s.mult = ml; s.po = poise; s.el = e; s.kind = k; s.landed = cb; s.tgt = hero.target; s.own = hero.me; Game.inst.add_child(s); s.global_position = p; s.reset_physics_interpolation(); s._look(size)
func _look(size: float) -> void:
	if not Fx.ok(): return
	var P: Array = Fx.PAL[own.el]; var q := QuadMesh.new(); q.size = Vector2(1, 1) * size * 5.0; q.material = Fx.pmat(P[1], true, "s", 2.2); var m := MeshInstance3D.new(); m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); var s := SphereMesh.new(); s.radius = size * .42; s.height = size * .84; s.radial_segments = 8; s.rings = 4; var c := MeshInstance3D.new(); c.mesh = s; c.material_override = Prop.glow_mat(P[2], 2.0); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(c)
var _tr := 0.0
func _physics_process(dt: float) -> void:
	life -= dt; if not is_instance_valid(h): queue_free(); return
	if tgt and is_instance_valid(tgt) and tgt.alive(): v = v.lerp((tgt.mid() - global_position).normalized() * v.length(), 1.0 - exp(-9.0 * dt))
	var a := global_position; var b := a + v * dt; _tr -= dt; if _tr < 0.0: _tr = .03; Fx.ribbon(a - v * .02, b, Fx.PAL[own.el], .10, .16)
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	for e in Enemy.all: if e.alive() and Geometry3D.get_closest_point_to_segment(e.mid(), a, b).distance_to(e.mid()) < e.rad + .45: h.deal(e, el, mult, po, kind); _pop(e.mid()); return
	global_position = b; if r: _pop(r.position)
	elif life < 0.0: _pop(b)
func _pop(p: Vector3) -> void: Fx.ps("star", Fx.PAL[own.el], p, 1.2); if landed.is_valid(): landed.call(p); queue_free()
