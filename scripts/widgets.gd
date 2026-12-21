class_name Widgets
## Custom drawn HUD controls.
class Dial extends Control: ## round skill button with cooldown pie and energy ring
	var icon: Texture2D; var col := Color.WHITE; var cd := 0.0; var cdmax := 1.0; var fill := 1.0; var ring := -1.0; var key := ""; var act := ""; var pulse := 0.0; var down := false
	func _init(i: String, s: float, a := "", k := "") -> void: icon = load("res://assets/ui/i_%s.png" % i); custom_minimum_size = Vector2(s, s); size = custom_minimum_size; act = a; key = k; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void: pulse += dt; queue_redraw()
	func _draw() -> void:
		var c := size * .5; var r := size.x * .5; var rdy := cd <= 0.0 and (ring < 0.0 or ring >= 1.0); draw_circle(c, r, Color(.04, .05, .065, .72 if not down else .9), true, -1, true); if rdy and ring >= 1.0: draw_circle(c, r * (1.06 + .04 * sin(pulse * 5)), Color(col.r, col.g, col.b, .22), true, -1, true)
		draw_arc(c, r - 1.5, 0, TAU, 64, Color(1, 1, 1, .20), 2.0, true); if ring >= 0.0: draw_arc(c, r - 4, -PI * .5, -PI * .5 + TAU * clampf(ring, 0, 1), 64, col, 5.0, true)
		var k := r * 1.06 * (.92 if down else 1.0); draw_texture_rect(icon, Rect2(c - Vector2(k, k) * .5, Vector2(k, k)), false, (col.lightened(.35) if rdy else Color(.55, .58, .62, .75)))
		if cd > 0.0:
			var a := clampf(cd / cdmax, 0, 1) * TAU; var P := PackedVector2Array([c]); for i in 33: var t := -PI * .5 - a * i / 32.0; P.append(c + Vector2(cos(t), sin(t)) * (r - 2))
			if a > .05: draw_colored_polygon(P, Color(0, 0, 0, .55))
			var f := UiKit.font("bold"); var s := "%.1f" % cd; var fs := int(r * .62); var w := f.get_string_size(s, 0, -1, fs).x; draw_string(f, c + Vector2(-w * .5, fs * .35), s, 0, -1, fs)
		if key != "" and not Inp.touch: var f := UiKit.font("semi"); var w := f.get_string_size(key, 0, -1, 18).x + 12; var o := Vector2(c.x - w * .5, size.y - 10); draw_rect(Rect2(o, Vector2(w, 21)), Color(0, 0, 0, .75)); draw_string(f, o + Vector2(6, 16), key, 0, -1, 18, Color(.9, .92, .95))
class Bars extends Control: ## health bars above enemies, quest marker, damage vignette and crosshair lock
	var marker: Variant = null; var hurt := 0.0; var mk := ""; var low := 0.0
	func _process(dt: float) -> void: hurt = maxf(0, hurt - dt * 1.6); queue_redraw()
	func _draw() -> void:
		var g := Game.inst; if g == null or g.cam == null or not g.ready_ or g.cam.cine and not g.fac.mode: return
		var cam := g.cam; var hp := g.focus_pos(); var f := UiKit.font("semi")
		for e in get_tree().get_nodes_in_group("enemy"):
			if not e.alive() or e.boss or e.st in ["idle", "return"] or e.global_position.distance_to(hp) > 38: continue
			var p: Vector3 = e.mid() + Vector3.UP * (1.25 * e.scale_k + (.6 if e.rad > .7 else 0.0)); if cam.is_position_behind(p): continue
			var s := cam.unproject_position(p); var w := 92.0; var o := s - Vector2(w * .5, 0); draw_rect(Rect2(o - Vector2(1, 1), Vector2(w + 2, 7)), Color(0, 0, 0, .6)); draw_rect(Rect2(o, Vector2(w * e.hp / e.mhp, 5)), Color(1, .30, .22)); draw_rect(Rect2(o + Vector2(0, 7), Vector2(w * clampf(e.poise / e.mpoise, 0, 1), 2.5)), Color(1, .86, .5) if not e.broken() else Color(.4, .8, 1)); draw_string(f, o + Vector2(0, -5), "Sv.%d  %s" % [e.lv, e.d.n], 0, -1, 17, Color(1, 1, 1, .85)); if e.aura != "": draw_circle(o + Vector2(-10, 4), 6, DB.EL[e.aura].c, true, -1, true)
		if cam.lock and is_instance_valid(cam.lock) and not cam.is_position_behind(cam.lock.mid()): var s := cam.unproject_position(cam.lock.mid()); var a := Time.get_ticks_msec() * .002; for i in 4: draw_arc(s, 24, a + i * PI * .5, a + i * PI * .5 + .7, 8, Color(1, .75, .3), 3, true)
		for id in Net.puppets: var r: Node3D = Net.puppets[id]; if is_instance_valid(r) and r.global_position.distance_to(hp) > 45: _mark(r.global_position + Vector3.UP * 2, Color(.5, .85, 1), r.pname, cam, hp)
		if marker is Vector3: _mark(marker + Vector3.UP * 1.9, UiKit.GOLD, mk, cam, hp)
		if hurt > 0 or low > 0: var a := maxf(hurt * .6, low * (.25 + .12 * sin(Time.get_ticks_msec() * .006))); for i in 14: var k := i * 9.0; draw_rect(Rect2(Vector2(k, k), size - Vector2(k, k) * 2), Color(.85, .04, .02, a * pow(1.0 - i / 14.0, 2.0) * .55), false, 10)
	func _mark(p: Vector3, c: Color, t: String, cam: Camera3D, hp: Vector3) -> void:
		var s := cam.unproject_position(p); var bh := cam.is_position_behind(p); var m := Rect2(Vector2(290, 110), size - Vector2(610, 270)); var off := bh or not Rect2(Vector2(70, 90), size - Vector2(140, 210)).has_point(s) or s.x > size.x - 300 and s.y > 280 and s.y < 660 # edge markers stay clear of the map and team cards
		if off:
			var c0 := size * .5; var d := (s - c0) * (-1.0 if bh else 1.0); if d.length() < 1: d = Vector2(0, 1)
			var k := minf(m.size.x * .5 / maxf(absf(d.x), .01), m.size.y * .5 / maxf(absf(d.y), .01)); s = m.get_center() + d * k
		var r := 11.0; draw_colored_polygon(PackedVector2Array([s + Vector2(0, -r - 2), s + Vector2(r + 2, 0), s + Vector2(0, r + 2), s + Vector2(-r - 2, 0)]), Color(0, 0, 0, .6)); draw_colored_polygon(PackedVector2Array([s + Vector2(0, -r), s + Vector2(r, 0), s + Vector2(0, r), s + Vector2(-r, 0)]), c); draw_circle(s, 3.5, Color(.1, .08, .05)); var f := UiKit.font("semi"); var q := "%d m" % int(p.distance_to(hp)); var w := f.get_string_size(q, 0, -1, 20).x; draw_string_outline(f, s + Vector2(-w * .5, 34), q, 0, -1, 20, 6, Color(0, 0, 0, .7)); draw_string(f, s + Vector2(-w * .5, 34), q, 0, -1, 20)
class MiniMap extends Control:
	var tex: Texture2D = load("res://assets/world/map.jpg"); var full := false; var zoom := 1.0; var pan := Vector2.ZERO; const X0 := -1536.0; const Z0 := -1024.0; const W := 3328.0; const H := 2048.0
	func w2u(p: Vector3) -> Vector2: return Vector2((p.x - X0) / W, (p.z - Z0) / H)
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		var g := Game.inst; if g == null or not g.ready_ or g.hero == null: return
		if full: _full(g); return
		var c := size * .5; var r := size.x * .5; var hp := g.focus_pos(); var sc := r / (95.0 if not g.hero.vehicle else 160.0); var yaw = g.cam.yaw; var P := PackedVector2Array(); var U := PackedVector2Array(); var u0 := w2u(hp)
		for i in 48: var a := TAU * i / 48; var d := Vector2(cos(a), sin(a)) * r; P.append(c + d); var w := d.rotated(-yaw) / sc; U.append(u0 + Vector2(w.x / W, w.y / H))
		draw_circle(c, r + 4, Color(0, 0, 0, .5), true, -1, true)
		if World.inst.ote_env: draw_circle(c, r, Color(.1, .05, .16), true, -1, true)
		else: draw_colored_polygon(P, Color(.92, .92, .92), U, tex)
		var pt := func(p: Vector3) -> Vector2: var d := Vector2(p.x - hp.x, p.z - hp.z).rotated(yaw) * sc; return d
		for b in g.beacons: var d: Vector2 = pt.call(b.p); if d.length() < r - 8: _dia(c + d, 7, Color(.4, .85, 1) if b.n in G.s.beacons else Color(.6, .6, .6))
		for x in g.inter: if String(x.id).begins_with("c:"): var d: Vector2 = pt.call(x.p); if d.length() < r * .55: draw_rect(Rect2(c + d - Vector2(4, 3), Vector2(8, 6)), UiKit.GOLD)
		for e in get_tree().get_nodes_in_group("enemy"): if e.alive(): var d: Vector2 = pt.call(e.global_position); if d.length() < r - 6: draw_circle(c + d, 4.5 if not e.boss else 8.0, UiKit.RED, true, -1, true)
		for id in Net.puppets: var d: Vector2 = pt.call(Net.puppets[id].global_position); draw_circle(c + d.limit_length(r - 6), 5, Color(.45, .85, 1), true, -1, true)
		var mk = g.story.marker() if g.story else null
		if mk is Vector3: _dia(c + (pt.call(mk) as Vector2).limit_length(r - 4), 9, UiKit.GOLD)
		_arrow(c, -(g.hero.vehicle.rotation.y if g.hero.vehicle else g.hero.rotation.y) + yaw + PI, 10); draw_arc(c, r, 0, TAU, 64, Color(1, 1, 1, .35), 2, true); var nd := Vector2(0, -1).rotated(yaw) * (r - 2); var f := UiKit.font("bold"); draw_circle(c + nd, 11, Color(0, 0, 0, .75), true, -1, true); draw_string(f, c + nd + Vector2(-5, 7), "K", 0, -1, 18, UiKit.GOLD)
	func _dia(p: Vector2, r: float, c: Color) -> void: draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 2), p + Vector2(r + 2, 0), p + Vector2(0, r + 2), p + Vector2(-r - 2, 0)]), Color(0, 0, 0, .7)); draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), c)
	func _arrow(p: Vector2, a: float, r: float) -> void:
		var q := PackedVector2Array([Vector2(0, -r * 1.3), Vector2(r * .85, r), Vector2(0, r * .5), Vector2(-r * .85, r)]); for i in 4: q[i] = p + q[i].rotated(a)
		draw_colored_polygon(q, Color(1, 1, 1)); q.append(q[0]); draw_polyline(q, Color(0, 0, 0, .7), 2, true)
	func rect() -> Rect2: var s := minf(size.x / W, size.y / H) * zoom; var z := Vector2(W, H) * s; return Rect2(size * .5 - z * .5 + pan, z)
	func at(p: Vector3) -> Vector2: var r := rect(); return r.position + w2u(p) * r.size
	func _full(g: Node) -> void:
		draw_texture_rect(tex, rect(), false); var f := UiKit.font("semi")
		for b in g.beacons: var p := at(b.p); var on: bool = b.n in G.s.beacons; _dia(p, 11 if on else 8, Color(.4, .85, 1) if on else Color(.55, .55, .55)); if on or zoom > 1.6: var w := f.get_string_size(b.n, 0, -1, 19).x; draw_string_outline(f, p + Vector2(-w * .5, 31), b.n, 0, -1, 19, 6, Color(0, 0, 0, .8)); draw_string(f, p + Vector2(-w * .5, 31), b.n, 0, -1, 19)
		for b in World.inst.pts.bosses: var p := at(Vector3(b.p[0], b.p[1], b.p[2])); draw_circle(p, 9, Color(0, 0, 0, .7), true, -1, true); draw_circle(p, 7, UiKit.RED, true, -1, true)
		for id in Net.puppets: draw_circle(at(Net.puppets[id].global_position), 7, Color(.45, .85, 1), true, -1, true)
		var mk = g.story.marker(); if mk is Vector3: _dia(at(mk), 12, UiKit.GOLD)
		_arrow(at(g.focus_pos()), -(g.hero.rotation.y) + PI, 12)
class Slot extends PanelContainer: ## item cell
	func _init(id: String, n: int, s := 92.0, sel := false) -> void:
		var it: Dictionary = DB.ITEMS[id]; var c: Color = UiKit.RAR[it.r]; var b := UiKit.box(Color(c.r * .22, c.g * .22, c.b * .24, .95), 6, 2 if sel else 1, UiKit.GOLD if sel else Color(c.r, c.g, c.b, .55), 4); b.border_width_bottom = 4; add_theme_stylebox_override("panel", b); custom_minimum_size = Vector2(s, s * 1.12); tooltip_text = it.n
		var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(v); var g := UiKit.label(it.i, int(s * .42), Color(it.get("c", c.lightened(.3).to_html())), "bold"); g.horizontal_alignment = 1; v.add_child(g); var q := UiKit.label(UiKit.fmt(n), int(s * .22), UiKit.TXT, "semi"); q.horizontal_alignment = 1; v.add_child(q)
