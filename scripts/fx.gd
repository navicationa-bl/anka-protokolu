class_name Fx
## Combat and ambience effects. Everything is pooled by lifetime tweens.
static var root: Node3D
static var _tex := {}
static var _mm := {}
static func ok() -> bool: return root != null and is_instance_valid(root) and DisplayServer.get_name() != "headless"
static func spark_tex() -> Texture2D:
	if not _tex.has("s"): var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, .5), Color(1, 1, 1, .1), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0, .1, .42, 1]); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(.5, 0); t.width = 64; t.height = 64; _tex["s"] = t
	return _tex["s"]
static func smoke_tex() -> Texture2D:
	if not _tex.has("m"):
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8); var n := FastNoiseLite.new(); n.frequency = .035; n.fractal_octaves = 4
		for y in 128:
			for x in 128: var d := Vector2(x - 64, y - 64).length() / 64.0; im.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 1.6 * (.5 + n.get_noise_2d(x, y)), 0, 1)))
		im.generate_mipmaps(); _tex["m"] = ImageTexture.create_from_image(im)
	return _tex["m"]
static func pmat(c: Color, add := true, tex := "s", e := 3.0, streak := false) -> StandardMaterial3D:
	var k := "%s%s%s%s%s" % [c.to_html(), add, tex, e, streak]
	if _mm.has(k): return _mm[k]
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX; m.vertex_color_use_as_albedo = true
	m.albedo_texture = spark_tex() if tex == "s" else smoke_tex(); m.albedo_color = Color(c.r * e, c.g * e, c.b * e, c.a) if add else c; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.no_depth_test = false; m.disable_fog = add; m.proximity_fade_enabled = tex == "m"; m.proximity_fade_distance = .6
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = .6; m.distance_fade_max_distance = 3.2
	if streak: m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mm[k] = m; return m
static func burst(pos: Vector3, c: Color, n := 18, speed := 6.0, size := .16, life := .5, grav := -6.0, add := true, tex := "s", dir := Vector3.UP, spread := 180.0) -> void:
	if not ok(): return
	var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.direction = dir; m.spread = spread; m.initial_velocity_min = speed * .4; m.initial_velocity_max = speed; m.gravity = Vector3(0, grav, 0); m.damping_min = speed * .6; m.damping_max = speed * 1.4; m.scale_min = .5; m.scale_max = 1.4; m.angle_max = 360.0
	var cv := CurveTexture.new(); var cu := Curve.new(); cu.add_point(Vector2(0, 1)); cu.add_point(Vector2(1, 0 if add else 1.6)); cv.curve = cu; m.scale_curve = cv
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1.0 if add else .3), Color(1, 1, 1, 0)]); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt
	var streak := add and tex == "s" and speed >= 3.0; var q := QuadMesh.new(); q.size = Vector2(size * .34, size * (1.0 + minf(speed * .16, 2.6))) if streak else Vector2(size, size); q.material = pmat(c, add, tex, 3.0, streak)
	if streak: p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY; m.angle_max = 0.0
	p.process_material = m; p.draw_pass_1 = q; p.amount = n; p.lifetime = life; p.one_shot = true; p.explosiveness = .95; p.emitting = true; root.add_child(p); p.global_position = pos; _free(p, life + .3)
static func _free(n: Node, t: float) -> void:
	var tw := n.create_tween(); tw.tween_interval(t); tw.tween_callback(n.queue_free)
static func arc_mesh(r0: float, r1: float, deg: float) -> ArrayMesh:
	var k := "a%.1f_%.1f_%.0f" % [r0, r1, deg]
	if _mm.has(k): return _mm[k]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := maxi(24, int(deg / 3.0))
	for i in n:
		var P := []
		for q in 2: var t := float(i + q) / n; var a := deg_to_rad(-deg * .5 + deg * t); var d := Vector3(sin(a), 0, -cos(a)); P.append([d * r0, Vector2(t, 0)]); P.append([d * r1, Vector2(t, 1)])
		for j in [0, 1, 3, 0, 3, 2]: st.set_uv(P[j][1]); st.set_normal(Vector3.UP); st.add_vertex(P[j][0])
	_mm[k] = st.commit(); return _mm[k]
static func slash(t: Transform3D, c: Color, r := 2.6, deg := 160.0, dur := .24, tilt := 0.0, flip := false) -> void:
	if not ok(): return
	var m := MeshInstance3D.new(); m.mesh = arc_mesh(r * .35, r, deg); var s := ShaderMaterial.new(); s.shader = load("res://shaders/slash.gdshader"); s.set_shader_parameter("col", c); s.set_shader_parameter("dir", -1.0 if flip else 1.0); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(m); m.global_transform = t.rotated_local(Vector3.FORWARD, tilt)
	var tw := m.create_tween(); tw.tween_method(func(v): s.set_shader_parameter("k", v), 0.0, 1.0, dur); tw.tween_callback(m.queue_free)
## Shock rings hug the ground even when the hit happened at chest height.
static func _floor(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * .4, p + Vector3.DOWN * 7.0, 1); var h := (root as Node3D).get_world_3d().direct_space_state.intersect_ray(q)
	return h.position if h else p
static func ring(pos: Vector3, c: Color, r := 5.0, dur := .45) -> void:
	if not ok(): return
	var m := MeshInstance3D.new(); m.mesh = arc_mesh(.01, 1.0, 360); var s := ShaderMaterial.new(); s.shader = load("res://shaders/ring.gdshader"); s.set_shader_parameter("col", c); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(m); m.global_position = _floor(pos) + Vector3.UP * .08; m.scale = Vector3.ONE * .2
	var tw := m.create_tween().set_parallel(); tw.tween_property(m, "scale", Vector3(r, 1, r), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_method(func(v): s.set_shader_parameter("k", v), 0.0, 1.0, dur); tw.chain().tween_callback(m.queue_free)
static func telegraph(pos: Vector3, yaw: float, r: float, deg: float, dur: float) -> void:
	if not ok(): return
	var m := MeshInstance3D.new(); m.mesh = arc_mesh(.01, r, minf(deg, 360)); var s := ShaderMaterial.new(); s.shader = load("res://shaders/telegraph.gdshader"); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(m); m.global_position = pos + Vector3.UP * .1; m.rotation.y = yaw
	var tw := m.create_tween(); tw.tween_method(func(v): s.set_shader_parameter("k", v), 0.0, 1.0, dur); tw.tween_interval(.08); tw.tween_callback(m.queue_free)
static func light(pos: Vector3, c: Color, e := 6.0, r := 9.0, dur := .3) -> void:
	if not ok(): return
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = r; root.add_child(l); l.global_position = pos; var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, dur); tw.tween_callback(l.queue_free)
static func number(pos: Vector3, v: int, c: Color, crit := false, txt := "") -> void:
	if not ok(): return
	var l := Label3D.new(); l.text = txt if txt != "" else str(v); l.font = UiKit.font("bold"); l.font_size = 92 if crit else 64; l.outline_size = 14; l.modulate = c; l.outline_modulate = Color(0, 0, 0, .75); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.fixed_size = true; l.pixel_size = .00052; l.render_priority = 10; l.outline_render_priority = 9; root.add_child(l); l.global_position = pos + Vector3(randf_range(-.4, .4), randf_range(0, .4), randf_range(-.4, .4))
	l.scale = Vector3.ONE * (1.8 if crit else 1.3); var tw := l.create_tween().set_parallel(); tw.tween_property(l, "scale", Vector3.ONE, .14); tw.tween_property(l, "global_position:y", l.global_position.y + .9, .75).set_ease(Tween.EASE_OUT); tw.tween_property(l, "modulate:a", 0.0, .3).set_delay(.5); tw.tween_property(l, "outline_modulate:a", 0.0, .3).set_delay(.5); tw.chain().tween_callback(l.queue_free)
static func beam(a: Vector3, b: Vector3, c: Color, w := .05, dur := .12) -> void:
	if not ok(): return
	var d := b - a; var L := d.length()
	if L < .05: return
	var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = w; cy.bottom_radius = w; cy.height = L; cy.radial_segments = 6; cy.rings = 1; m.mesh = cy; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(c.r * 4, c.g * 4, c.b * 4, 1); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(m)
	var y := d / L; var x := y.cross(Vector3.UP if absf(y.y) < .95 else Vector3.RIGHT).normalized(); m.global_transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * .5); var tw := m.create_tween(); tw.tween_property(s, "albedo_color:a", 0.0, dur); tw.tween_callback(m.queue_free)
static func hit(pos: Vector3, el: String, big := false) -> void:
	var c: Color = DB.EL[el].c; burst(pos, c, 26 if big else 14, 9.0 if big else 6.0, .13, .38, -8.0); burst(pos, Color(1, .95, .85), 6, 2.0, .7 if big else .45, .12, 0.0); light(pos, c, 7.0 if big else 3.5, 7.0, .18)
static func element_burst(pos: Vector3, el: String, r := 6.0) -> void:
	var c: Color = DB.EL[el].c; ring(pos, c, r, .55); ring(pos, c.lerp(Color.WHITE, .5) * .55, r * .7, .35); burst(pos + Vector3.UP, c, 70, r * 2.4, .28, .8, -3.0); burst(pos + Vector3.UP * .5, c.lerp(Color(.55, .52, .5), .6) * .8, 14, r * .7, 2.4, 1.2, .6, false, "m"); light(pos + Vector3.UP * 2, c, 16.0, r * 2.6, .6)
