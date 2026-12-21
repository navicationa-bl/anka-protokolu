class_name AnkaWings extends Node3D
## Glowing feather wings used while gliding.
var k := 0.0; var on := false; var W := []
func _ready() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/wings.gdshader")
	for s in [-1.0, 1.0]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 11
		for i in n: # layered feathers fanned from the shoulder
			var u := float(i) / (n - 1); var a := lerpf(-.95, .75, u); var L := lerpf(.9, 2.3, sin(u * PI * .62 + .35)); var d := Vector3(cos(a) * s, sin(a), -.12 * u); var q := Vector3(-sin(a) * s, cos(a), 0) * (.17 + .05 * u); var o := Vector3(.10 * s + .25 * u * s, .18 * u, 0); var z := Vector3(0, 0, -.012 * i)
			var P := [[o - q * .35 + z, Vector2(0, 0)], [o + d * L * .7 - q + z, Vector2(0, .7)], [o + d * L + z, Vector2(.5, 1)], [o + d * L * .7 + q + z, Vector2(1, .7)], [o + q * .35 + z, Vector2(1, 0)]]
			for j in [0, 1, 4, 1, 3, 4, 1, 2, 3]: st.set_uv(P[j][1]); st.set_normal(Vector3.BACK); st.add_vertex(P[j][0])
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); W.append(mi)
	var l := OmniLight3D.new(); l.light_color = Color(1, .5, .15); l.light_energy = 1.4; l.omni_range = 5.0; add_child(l); visible = false
func show_w(v: bool) -> void: on = v; if v: visible = true
func _process(dt: float) -> void:
	k = move_toward(k, 1.0 if on else 0.0, dt * 4.0); visible = k > 0.01; var f := sin(Time.get_ticks_msec() * .005) * .12
	for i in 2: W[i].rotation.y = (1 if i == 0 else -1) * (.25 + f + (1.0 - k) * 1.2); W[i].scale = Vector3.ONE * maxf(.01, k)
