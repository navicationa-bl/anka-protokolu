class_name Mirror extends Node3D
## One of Nihan's other selves: copies her attacks, draws enemies, shatters.
var k: Kit; var cv: CharVisual; var life := 9.0; var dead := false; var show := false; var hp := 3
func setup(kit: Kit, p: Vector3, yaw: float, l := 9.0, staged := false) -> void:
	k = kit; life = l; show = staged; add_to_group("target"); cv = CharVisual.new(); add_child(cv); cv.setup(kit.id, false); cv.lod(1); cv.equip(DB.HEROES[kit.id].w); cv.show_weapon(true); cv.play(DB.HEROES[kit.id].cidle, 0.0); global_position = p; rotation.y = yaw; reset_physics_interpolation(); cv.tint(Color(.92, .20, .62, -1.0)); Fx.ps("bosluk", kit.P(), p + Vector3.UP, .9)
func targetable() -> bool: return not dead and not show
func hurt(_a: float, _f: Vector3, _kb := 0.0, _raw := false, _s: Node3D = null) -> void: hp -= 1; if hp <= 0: shatter(true)
func anim(c: String) -> void: cv.strike(c, .05, .02)
func _near() -> Enemy:
	var b: Enemy = null; var d := 12.0; for e in Enemy.all: if e.alive(): var q := e.global_position.distance_to(global_position) - e.rad; if q < d: d = q; b = e
	return b
func copy(a: Array, last: bool, delay: float) -> void:
	k.h.later(delay, func():
		if dead or not is_instance_valid(self): return
		var e := _near(); if e: var to := (e.global_position - global_position) * Vector3(1, 0, 1); rotation.y = atan2(to.x, to.z); var gap := to.length() - e.rad - 1.2; if gap > .2: var tw := create_tween(); tw.tween_property(self, "global_position", global_position + to.normalized() * minf(gap, 7.0), .07)
		cv.strike(a[0], a[2], .03); k.h.later(a[2], func():
			if dead or not is_instance_valid(self): return
			var b := global_basis; var q := DB.plane(a[0]); Fx.sweep(global_position + Vector3.UP * 1.05 + b.z * .25, b * q[0], b * q[1], k.col(), a[4] * .85, 200.0, .24, last)
			for o in Enemy.all.duplicate(): if is_instance_valid(o) and o.alive() and (o.global_position - global_position).length() < a[4] + o.rad: k.h.deal(o, "bosluk" if last else "fiz", a[3] * .45, a[7] * .5, "echo")))
func launch(e: Enemy, dir: Vector3) -> void:
	dead = true; remove_from_group("target"); var p := e.global_position if e and is_instance_valid(e) else global_position + dir * 8.0; rotation.y = atan2(p.x - global_position.x, p.z - global_position.z); cv.play("s_knife", .03); Fx.ribbon(global_position + Vector3.UP, p + Vector3.UP, k.P(), .18, .3); var tw := create_tween(); tw.tween_property(self, "global_position", p, .16); tw.tween_callback(func(): k.h.area(p + Vector3.UP, 3.4, 2.0, 26.0, "hold", "bosluk"); _break())
func shatter(boom: bool) -> void:
	if dead: return
	dead = true
	if boom: k.h.area(global_position + Vector3.UP, 2.8, .6, 14.0, "echo", "bosluk", false)
	_break()
func _break() -> void: dead = true; Fx.ps("ayaz", k.P(), global_position + Vector3.UP, 1.3); Fx.ps("bosluk", k.P(), global_position + Vector3.UP, 1.0); Sfx.at("break", global_position, -9.0, 1.4); queue_free()
func _physics_process(dt: float) -> void:
	if dead: return
	life -= dt
	if life <= 0.0: _break()
