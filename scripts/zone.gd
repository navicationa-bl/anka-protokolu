class_name Zone extends Node3D
## Lasting fields: "root" heals allies and holds enemies, "time" slows, "fort" shields everyone inside.
var h: Hero; var own: Dictionary; var kind := ""; var r := 6.0; var life := 6.0; var tk := 0.0; var dome: MeshInstance3D
func setup(hero: Hero, m: Dictionary, p: Vector3, k: String, rad: float, l: float) -> void:
	h = hero; own = m; kind = k; r = rad; life = l; global_position = p; var c: Color = DB.EL[own.el].c; Fx.mark(p, c, 1, rad, l + .4)
	if kind != "root" and Fx.ok(): dome = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = rad; s.height = rad * 2.0; s.radial_segments = 40; s.rings = 20; dome.mesh = s; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/dome.gdshader"); sm.set_shader_parameter("tint", c); dome.material_override = sm; dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(dome); dome.scale = Vector3.ONE * .05; create_tween().tween_property(dome, "scale", Vector3.ONE, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _physics_process(dt: float) -> void:
	life -= dt; tk -= dt
	if life <= 0.0 or not is_instance_valid(h):
		if dome: Fx.ring(global_position, DB.EL[own.el].c, r, .5)
		queue_free(); return
	if tk > 0.0: return
	tk = .5; var inside := h.global_position.distance_to(global_position) < r
	match kind:
		"root":
			if inside: h.heal_all(.014); Fx.ps("filiz", Fx.PAL.filiz, h.global_position + Vector3.UP * .3, .6, Vector3.UP, 50.0, .4)
			for e in Enemy.all.duplicate(): if is_instance_valid(e) and e.alive() and e.global_position.distance_to(global_position) < r + e.rad: e.effect("slow", .7, .35); e.take(own.st.atk * .14, "filiz", 3.0, false, global_position)
		"time": for e in Enemy.all: if e.alive() and e.global_position.distance_to(global_position) < r + e.rad: e.effect("slow", .7, .5 if e.boss else .16)
		"fort":
			if inside: h.god_t = maxf(h.god_t, .7)
			for e in Enemy.all: if e.alive() and not e.boss and e.global_position.distance_to(global_position) < r: e.effect("slow", .7, .45)
