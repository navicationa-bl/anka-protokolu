class_name Bolt extends Node3D
## Simple swept projectile fired by enemies (hits heroes) or turrets (hits enemies).
var v := Vector3.ZERO; var dm := 0.0; var life := 3.5; var src: Node3D; var col := Color.WHITE; var friendly := false
static func fire(p: Vector3, dir: Vector3, sp: float, dmg: float, c: Color, s: Node3D, fr := false) -> void:
	var b := Bolt.new(); b.v = dir * sp; b.dm = dmg; b.src = s; b.col = c; b.friendly = fr; Game.inst.add_child(b); b.global_position = p
func _ready() -> void:
	if not Fx.ok(): return
	var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .13; s.height = .26; s.radial_segments = 10; s.rings = 5; m.mesh = s; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(col.r * 3 + .6, col.g * 3 + .6, col.b * 3 + .6); m.material_override = mt; m.scale = Vector3(1, 1, 2.6); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	var h := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.1, 1.1); q.material = Fx.pmat(col, true, "s", 1.6); h.mesh = q; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(h); if v.length() > .1 and absf(v.normalized().y) < .99: m.look_at_from_position(Vector3.ZERO, v)
func _physics_process(dt: float) -> void:
	if not friendly: dt *= Enemy.tempo
	life -= dt; var a := global_position; var b := a + v * dt; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	if friendly:
		for e in Enemy.all.duplicate():
			if not is_instance_valid(e) or not e.alive() or Geometry3D.get_closest_point_to_segment(e.mid(), a, b).distance_to(e.mid()) > e.rad + .4: continue
			if not e.puppet: e.apply(dm, 6.0)
			_pop(b); return
	else:
		for h in Game.inst.local_targets(): var c: Vector3 = h.global_position + Vector3.UP; if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < .75: h.hurt(dm, a, 4.0, false, src if is_instance_valid(src) else null); _pop(b); return
	global_position = b
	if r or life < 0.0: _pop(r.position if r else b)
func _pop(p: Vector3) -> void: Fx.ps("star", Fx.pal(col), p, 1.7); Fx.ps("sparks", Fx.pal(col), p, .8); Sfx.at("pop", p, -10.0); queue_free()
