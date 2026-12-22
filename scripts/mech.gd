class_name Mech extends Node3D
## Drones and walkers: parts are animated procedurally.
var parts := {}; var kind := ""; var spd := 0.0; var act := ""; var at := 0.0; var ph := 0.0; var body: Node3D; var dead := false
func setup(id: String) -> Mech:
	kind = id
	var s: Node3D = load("res://assets/mach/%s.glb" % id).instantiate(); add_child(s); MatLib.bind(s); body = s
	for mi in s.find_children("*", "MeshInstance3D", true, false): parts[String(mi.name)] = [mi, mi.position]
	s.position.y = 1.4 if id == "sentinel" else 0.0; return self
func play(n: String, _b := .1, _s := 1.0, _r := false) -> void: act = n; at = 0.0
func length(n: String) -> float: return {"shoot": 1.1, "stomp": 1.5, "charge": 1.4, "death": 1.2}.get(n, 1.0)
func fx(_p: String, _v: Variant) -> void: pass
var tempo := 1.0
func _process(dt: float) -> void:
	dt *= tempo
	at += dt; ph += dt * (2.0 + spd * 1.6)
	if kind == "drone":
		for i in 4: parts["rotor%d" % i][0].rotation.y += dt * (44.0 if not dead else 6.0) * (1 if i % 2 == 0 else -1)
		body.rotation.x = lerpf(body.rotation.x, clampf(spd * .06, 0, .4) - (.35 * exp(-at * 6.0) if act == "shoot" else 0.0), .15); body.position.y = sin(ph) * .08; body.rotation.z = sin(ph * .7) * .06
		if dead: body.rotation.z += at * 3.0; body.position.y -= at * 1.5
	else:
		var lift := 0.0
		if act == "stomp" and at < 1.3: lift = sin(clampf(at / .55, 0, 1) * PI * .5) * .8 if at < .55 else maxf(0.0, .8 - (at - .55) * 12.0)
		body.position.y = 1.4 + lift * .5 + sin(ph * 2.0) * .03 * minf(spd, 1.0) - (1.0 * minf(at, 1.0) if dead else 0.0); body.rotation.x = -lift * .35 - (.12 * exp(-at * 7.0) if act == "shoot" else 0.0) + (.2 if act == "charge" and at < 1.2 else 0.0); body.rotation.z = (.4 * minf(at, 1.0) if dead else 0.0)
		for i in 4:
			var p: Array = parts["leg%d" % i]; var f := ph * 1.5 + (0.0 if i in [0, 3] else PI); var a := minf(spd * .16, .5) * (0.0 if dead else 1.0); p[0].rotation.x = sin(f) * a; p[0].position = p[1] + Vector3(0, maxf(0.0, cos(f)) * a * .35 - lift * .3, 0)
