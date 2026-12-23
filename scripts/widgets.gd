class_name Widgets
## Custom drawn HUD controls of the Ash Age: thin lines, cut corners, ember light.
static func cut(r: Rect2, c := 10.0) -> PackedVector2Array: # plate with two cut corners
	return PackedVector2Array([r.position, Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c), r.end, Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.end.y - c)])
static func dia(ci: CanvasItem, p: Vector2, r: float, c: Color, line := false) -> void:
	if r < .5: return
	var q := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]); if line: q.append(q[0]); ci.draw_polyline(q, c, 1.6, true)
	else: ci.draw_colored_polygon(q, c)
static func txt(ci: CanvasItem, p: Vector2, s: String, sz: int, c := UiKit.TXT, f := "semi", al := 0, out := 5) -> float: # al 0 left 1 centre 2 right
	var fo := UiKit.font(f); var w := fo.get_string_size(s, 0, -1, sz).x; var q := p - Vector2(w * .5 * al, 0); if out > 0: ci.draw_string_outline(fo, q, s, 0, -1, sz, out, Color(0, 0, 0, .62 * c.a))
	ci.draw_string(fo, q, s, 0, -1, sz, c); return w

class Dial extends Control: ## skill button with cooldown sweep and energy ring
	var icon: Texture2D; var col := Color.WHITE; var cd := 0.0; var cdmax := 1.0; var ring := -1.0; var key := ""; var act := ""; var down := false; var rdy := false; var pop := 0.0; var sub := ""; var _sig := 0
	func _init(i: String, s: float, a := "", k := "") -> void: icon = load("res://assets/ui/i_%s.png" % i); custom_minimum_size = Vector2(s, s); size = custom_minimum_size; act = a; key = k; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void:
		var r := cd <= 0.0 and (ring < 0.0 or ring >= 1.0); if r and not rdy: pop = 1.0
		rdy = r; pop = maxf(0.0, pop - dt * 1.8); var s := hash([int(cd * 10.0), int(ring * 60.0), down, pop, rdy, key, col, sub, Inp.touch, Time.get_ticks_msec() / 60 if rdy and ring >= 1.0 else 0]); if s != _sig: _sig = s; queue_redraw()
	func _draw() -> void:
		var c := size * .5; var r := size.x * .5 * (.94 if down else 1.0); draw_circle(c, r, Color(.030, .028, .040, .66 if not down else .88), true, -1, true); draw_arc(c, r - 1, 0, TAU, 56, Color(1, 1, 1, .16), 1.4, true)
		if ring >= 0.0:
			draw_arc(c, r - 5, 0, TAU, 56, Color(1, 1, 1, .08), 4.0, true); draw_arc(c, r - 5, -PI * .5, -PI * .5 + TAU * clampf(ring, 0, 1), 56, col, 4.0, true)
			if ring >= 1.0: var a := Time.get_ticks_msec() * .0016; for i in 3: draw_arc(c, r + 5, a + i * TAU / 3, a + i * TAU / 3 + .9, 14, Color(col, .9), 2.4, true)
		else: draw_arc(c, r - 5, 0, TAU, 56, Color(col, .75 if rdy else .18), 2.0, true)
		if pop > 0.0: draw_arc(c, r + (1.0 - pop) * 26.0, 0, TAU, 56, Color(col, pop * .8), 3.0, true)
		var k := r * 1.12; draw_texture_rect(icon, Rect2(c - Vector2(k, k) * .5, Vector2(k, k)), false, col.lerp(Color.WHITE, .55) if rdy else Color(.55, .56, .62, .6))
		if cd > 0.0:
			var a := clampf(cd / cdmax, 0, 1) * TAU; var P := PackedVector2Array([c]); for i in 33: var t := -PI * .5 - a * i / 32.0; P.append(c + Vector2(cos(t), sin(t)) * (r - 1))
			if a > .06: draw_colored_polygon(P, Color(0, 0, 0, .58))
			Widgets.txt(self, c + Vector2(0, r * .22), "%.1f" % cd, int(r * .58), Color.WHITE, "bold", 1)
		if sub != "": Widgets.txt(self, Vector2(c.x, -6), sub, 18, col.lerp(Color.WHITE, .3), "semi", 1)
		if key != "" and not Inp.touch: var w := UiKit.font("bold").get_string_size(key, 0, -1, 17).x + 14; var o := Vector2(c.x - w * .5, size.y - 9); draw_colored_polygon(Widgets.cut(Rect2(o, Vector2(w, 21)), 5), Color(.02, .02, .03, .92)); draw_string(UiKit.font("bold"), o + Vector2(7, 16), key, 0, -1, 17, Color(.92, .9, .86))

class Card extends Control: ## one companion in the party column
	var i := 0; var _s := 0; var tex: Texture2D; var id := ""; var hurt := 1.0
	func _init(n: int) -> void: i = n; custom_minimum_size = Vector2(236, 74); size = custom_minimum_size; mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed: Inp.tap("swap%d" % (i + 1)); accept_event()
	func _process(dt: float) -> void:
		var h := Game.inst.hero if Game.inst else null; visible = h != null and i < h.team.size(); if not visible: return
		var m: Dictionary = h.team[i]; if m.id != id: id = m.id; tex = Game.inst.ui.face(id)
		hurt = move_toward(hurt, m.hp / m.mhp, dt * .45) if hurt > m.hp / m.mhp else m.hp / m.mhp
		var on := h.cur == i; var t := 0.0 if on else 26.0; if absf(position.x - t) > .4: position.x = lerpf(position.x, t, 1.0 - exp(-14.0 * dt))
		var s := hash([int(m.hp), int(hurt * 200), int(m.en), int(m.cyc), on, int(m.scd), id, h.swap_cd > 0.0, Time.get_ticks_msec() / 80 if m.cyc >= 100.0 else 0]); if s != _s: _s = s; queue_redraw()
	func _draw() -> void:
		var h := Game.inst.hero; if i >= h.team.size(): return
		var m: Dictionary = h.team[i]; var on := h.cur == i; var c: Color = DB.EL[m.el].c; var dead: bool = m.hp <= 0.0
		draw_colored_polygon(Widgets.cut(Rect2(0, 0, 236, 70), 14), Color(.03, .028, .04, .82 if on else .55)); if on: draw_rect(Rect2(230, 0, 6, 70), c)
		var P := PackedVector2Array([Vector2(12, 3), Vector2(86, 3), Vector2(74, 67), Vector2(0, 67)])
		if tex: draw_polygon(P, PackedColorArray([Color(.35, .32, .36) if dead else Color.WHITE]), PackedVector2Array([Vector2(.16, .05), Vector2(.98, .05), Vector2(.84, .77), Vector2(.02, .77)]), tex)
		if m.cyc >= 100.0 and not on and not dead: var a := .55 + .45 * sin(Time.get_ticks_msec() * .008); P.append(P[0]); draw_polyline(P, Color(1, .9, .6, a), 3.0, true); Widgets.txt(self, Vector2(222, 26), "ZİNCİR", 17, Color(1, .88, .55, a), "bold", 2)
		Widgets.txt(self, Vector2(94, 27), G.hero_name(m.id), 22, UiKit.TXT if not dead else UiKit.DIM, "semi"); var w := 126.0; draw_rect(Rect2(94, 37, w, 5), Color(1, 1, 1, .13)); draw_rect(Rect2(94, 37, w * hurt, 5), Color(1, .9, .7, .7)); draw_rect(Rect2(94, 37, w * m.hp / m.mhp, 5), Color(.93, .9, .86) if m.hp / m.mhp > .3 else UiKit.RED); draw_rect(Rect2(94, 46, w * clampf(m.en / 100.0, 0, 1), 3), c)
		if m.en >= 100.0: Widgets.dia(self, Vector2(224, 56), 6, c)
		if not Inp.touch: Widgets.txt(self, Vector2(-8, 42), str(i + 1), 20, UiKit.TXT if on else UiKit.DIM, "bold", 2)

class Vital extends Control: ## health, stamina and the hero's own gauge at the bottom centre
	var lag := 1.0; var gv := 0.0; var pulse := 0.0
	func _process(dt: float) -> void: queue_redraw(); pulse = maxf(0, pulse - dt * 2.5); var h := Game.inst.hero if Game.inst else null; if h and h.team.size(): var k: float = h.me.hp / h.me.mhp; lag = move_toward(lag, k, dt * .5) if lag > k else k
	func _draw() -> void:
		var h := Game.inst.hero if Game.inst else null; if h == null or h.team.is_empty(): return
		var m := h.me; var c: Color = DB.EL[m.el].c; var w := size.x; var k: float = m.hp / m.mhp; var y := 52.0
		draw_rect(Rect2(0, y, w, 9), Color(0, 0, 0, .55)); draw_rect(Rect2(0, y, w * lag, 9), Color(1, .82, .55, .75)); draw_rect(Rect2(0, y, w * k, 9), Color(.95, .92, .88) if k > .3 else Color(1, .30 + .15 * sin(Time.get_ticks_msec() * .01), .22)); for i in range(1, 4): draw_rect(Rect2(w * i * .25 - 1, y, 2, 9), Color(0, 0, 0, .55))
		Widgets.txt(self, Vector2(0, y - 9), "%s   Sv.%d" % [G.hero_name(m.id), int(G.s.own[m.id].lv)], 22, UiKit.TXT, "semi"); Widgets.txt(self, Vector2(w, y - 9), "%d / %d" % [int(m.hp), int(m.mhp)], 20, Color(.9, .88, .85, .85), "semi", 2)
		if h.stam < 99.5: var s := h.stam / 100.0; draw_rect(Rect2(w * .5 - w * .3, y + 15, w * .6, 3), Color(0, 0, 0, .5)); draw_rect(Rect2(w * .5 - w * .3 * s, y + 15, w * .6 * s, 3), Color(1, .82, .35) if s > .25 else UiKit.RED)
		if h.in_combat <= 0.0 and h.show_t <= 0.0: return
		var g: Dictionary = h.kit.gauge(); if g.is_empty(): return
		var gc: Color = g.c; var n: int = g.seg; var gw := 300.0; var x0 := w * .5 - gw * .5; var yy := 8.0; gv = lerpf(gv, g.v, .3); var full: bool = g.v >= .999
		if n <= 1:
			draw_colored_polygon(Widgets.cut(Rect2(x0, yy, gw, 10), 5), Color(0, 0, 0, .55)); if gv > .02: draw_colored_polygon(Widgets.cut(Rect2(x0, yy, maxf(12.0, gw * gv), 10), 5), gc if not full else gc.lerp(Color.WHITE, .35 + .3 * sin(Time.get_ticks_msec() * .012)))
			if g.has("lvl"): for i in 3: Widgets.dia(self, Vector2(x0 + gw + 20 + i * 18, yy + 5), 6, gc.lerp(Color.WHITE, .4) if i < int(g.lvl) else Color(1, 1, 1, .15))
			if g.has("chg"): for i in 2: Widgets.dia(self, Vector2(x0 - 38 + i * 18, yy + 5), 6, gc if i < int(g.chg) else Color(1, 1, 1, .15))
		elif float(g.get("reload", -1.0)) >= 0.0: # timing window of the perfect reload
			var q: float = g.reload; draw_rect(Rect2(x0, yy, gw, 10), Color(0, 0, 0, .6)); draw_rect(Rect2(x0 + gw * .52, yy, gw * .18, 10), Color(1, .95, .6, .85)); draw_rect(Rect2(x0 + gw * q - 2, yy - 4, 4, 18), Color.WHITE); Widgets.txt(self, Vector2(w * .5, yy - 6), "TAM ANINDA VUR", 16, Color(1, .95, .7), "bold", 1)
		else:
			var st := gw / n
			for i in n:
				var p := Vector2(x0 + st * (i + .5), yy + 5); var on := i < roundi(g.v * n); var ripe: bool = i < int(g.get("ripe", 0)); Widgets.dia(self, p, 9, Color(0, 0, 0, .55)); if on: Widgets.dia(self, p, 7.0 if not ripe else 8.5, gc if not ripe else gc.lerp(Color.WHITE, .5))
				Widgets.dia(self, p, 9, Color(gc, .8 if on else .25), true)
		if String(g.get("txt", "")) != "": Widgets.txt(self, Vector2(x0 + gw + 14, yy + 13) if n != 1 or not g.has("lvl") else Vector2(x0 - 14, yy + 13), g.txt, 20, gc.lerp(Color.WHITE, .4), "bold", 0 if n != 1 or not g.has("lvl") else 2)

class Bars extends Control: ## enemy bars, lock, quest marker, damage numbers' frame
	var hurt := 0.0
	func _process(dt: float) -> void: hurt = maxf(0, hurt - dt * 1.6); queue_redraw()
	func _draw() -> void:
		var g := Game.inst; if g == null or g.cam == null or not g.ready_ or g.hero == null or g.cam.cine: return
		var cam := g.cam; var hp := g.focus_pos()
		for e in Enemy.all:
			if not e.alive() or e.boss or e.st in ["idle", "return"] or e.global_position.distance_to(hp) > 36.0: continue
			var p: Vector3 = e.mid() + Vector3.UP * (.95 * e.scale_k + (.6 if e.rad > .7 else .1)); if cam.is_position_behind(p): continue
			var s := cam.unproject_position(p); var w := 86.0; var o := (s - Vector2(w * .5, 0)).round(); draw_rect(Rect2(o - Vector2(1, 1), Vector2(w + 2, 6)), Color(0, 0, 0, .62)); draw_rect(Rect2(o, Vector2(w * clampf(e.hp / e.mhp, 0, 1), 4)), Color(1, .34, .20)); draw_rect(Rect2(o + Vector2(0, 7), Vector2(w * clampf(e.poise / e.mpoise, 0, 1), 2)), Color(1, .86, .5) if not e.broken() else Color(.45, .85, 1)); if e.aura != "": Widgets.dia(self, o + Vector2(-11, 3), 6, DB.EL[e.aura].c)
			if e.has_method("marks_of"): var n: int = e.marks_of("nefes"); for i in n: Widgets.dia(self, o + Vector2(w * .5 + (i - (n - 1) * .5) * 13, -9), 5, Color(1, .6, .22))
		if cam.lock and is_instance_valid(cam.lock) and not cam.is_position_behind(cam.lock.mid()): var s := cam.unproject_position(cam.lock.mid()); var a := Time.get_ticks_msec() * .0018; for i in 4: draw_arc(s, 21, a + i * PI * .5, a + i * PI * .5 + .8, 8, Color(1, .78, .42), 2.4, true)
		for id in Net.puppets: var r: Node3D = Net.puppets[id]; if is_instance_valid(r) and r.global_position.distance_to(hp) > 40.0: _mark(r.global_position + Vector3.UP * 2.0, Color(.5, .85, 1), r.pname, cam, hp)
		var mk = g.story.marker() if g.story else null; if mk is Vector3 and (mk as Vector3).distance_to(hp) > 6.0: _mark(mk + Vector3.UP * 2.2, UiKit.GOLD, "", cam, hp)
		var h := g.hero; var low := 1.0 - smoothstep(.12, .34, float(h.me.hp / h.me.mhp)) if h.me.hp > 0.0 else 0.0; var v := maxf(hurt * .6, low * (.28 + .12 * sin(Time.get_ticks_msec() * .006)))
		if v > .01: for i in 12: var k := i * 9.0; draw_rect(Rect2(Vector2(k, k), size - Vector2(k, k) * 2), Color(.75, .05, .02, v * pow(1.0 - i / 12.0, 2.0) * .5), false, 10)
	func _mark(p: Vector3, c: Color, t: String, cam: Camera3D, hp: Vector3) -> void:
		var s := cam.unproject_position(p); var bh := cam.is_position_behind(p); var m := Rect2(Vector2(330, 120), size - Vector2(680, 330)); var off := bh or not Rect2(Vector2(60, 70), size - Vector2(330, 260)).has_point(s) or s.x < 330 and s.y < 420
		if off:
			var c0 := size * .5; var d := (s - c0) * (-1.0 if bh else 1.0); if d.length() < 1.0: d = Vector2(0, 1)
			var k := minf(m.size.x * .5 / maxf(absf(d.x), .01), m.size.y * .5 / maxf(absf(d.y), .01)); s = m.get_center() + d * k; var a := d.angle(); var q := s + d.normalized() * 24.0; draw_colored_polygon(PackedVector2Array([q + Vector2(9, 0).rotated(a), q + Vector2(-5, 7).rotated(a), q + Vector2(-5, -7).rotated(a)]), c)
		Widgets.dia(self, s, 14, Color(0, 0, 0, .5)); Widgets.dia(self, s, 11, c, true); Widgets.dia(self, s, 5.5, c); Widgets.txt(self, s + Vector2(0, 36), "%d m" % int(p.distance_to(hp)), 19, UiKit.TXT, "semi", 1); if t != "": Widgets.txt(self, s + Vector2(0, -22), t, 18, c, "semi", 1)

class MiniMap extends Control: ## round radar on the HUD, or the whole land in the map menu
	const S := 1280.0
	var tex: Texture2D = load("res://assets/ui/harita.webp") if ResourceLoader.exists("res://assets/ui/harita.webp") else null; var full := false; var zoom := 1.0; var pan := Vector2.ZERO; var hot := ""; var _tt := 0.0
	func w2u(p: Vector3) -> Vector2: return Vector2(p.x / S + .5, p.z / S + .5)
	func _process(d: float) -> void: _tt -= d; if _tt <= 0.0: _tt = 0.0 if full else .033; queue_redraw()
	func _draw() -> void:
		var g := Game.inst; if g == null or not g.ready_ or g.hero == null: return
		if size.x < 8.0: return
		if full: _full(g); return
		var c := size * .5; var r := size.x * .5; var hp := g.focus_pos(); var sc := r / (72.0 if g.bike == null else 130.0); var yaw := g.cam.yaw; var P := PackedVector2Array(); var U := PackedVector2Array(); var u0 := w2u(hp)
		for i in 56: var a := TAU * i / 56; var d := Vector2(cos(a), sin(a)) * r; P.append(c + d); U.append(u0 + d.rotated(-yaw) / sc / S)
		draw_circle(c, r + 3, Color(0, 0, 0, .55), true, -1, true)
		if g.world.ote_env or tex == null: draw_circle(c, r, Color(.10, .05, .09), true, -1, true)
		else: draw_colored_polygon(P, Color(.95, .95, .95), U, tex)
		var pt := func(p: Vector3) -> Vector2: return Vector2(p.x - hp.x, p.z - hp.z).rotated(yaw) * sc
		if not g.world.ote_env:
			for b in g.lamps: var d: Vector2 = pt.call(b.p); if d.length() < r - 8: Widgets.dia(self, c + d, 7, Color(1, .72, .32) if b.id in G.s.lamps else Color(.6, .6, .65))
			for x in g.inter: if String(x.id).begins_with("c:"): var d: Vector2 = pt.call(x.p); if d.length() < r * .62: draw_rect(Rect2(c + d - Vector2(4, 3), Vector2(8, 6)), Color(.95, .85, .6))
		for e in Enemy.all: if e.alive(): var d: Vector2 = pt.call(e.global_position); if d.length() < r - 6: draw_circle(c + d, 4.0 if not e.boss else 7.0, UiKit.RED, true, -1, true)
		for id in Net.puppets: draw_circle(c + (pt.call(Net.puppets[id].global_position) as Vector2).limit_length(r - 6), 5, Color(.45, .85, 1), true, -1, true)
		var mk = g.story.marker() if g.story else null; if mk is Vector3: Widgets.dia(self, c + (pt.call(mk) as Vector2).limit_length(r - 3), 9, UiKit.GOLD)
		_arrow(c, -(g.bike.rotation.y if g.bike else g.hero.rotation.y) + yaw + PI, 9); draw_arc(c, r, 0, TAU, 72, Color(1, .86, .66, .45), 1.6, true); draw_arc(c, r + 6, -.5, .5, 16, Color(1, .86, .66, .25), 1.4, true); draw_arc(c, r + 6, PI - .5, PI + .5, 16, Color(1, .86, .66, .25), 1.4, true); var nd := Vector2(0, -1).rotated(yaw) * r; Widgets.dia(self, c + nd, 11, Color(.05, .04, .05, .95)); Widgets.txt(self, c + nd + Vector2(0, 6), "K", 15, UiKit.GOLD, "bold", 1, 0)
	func _arrow(p: Vector2, a: float, r: float) -> void:
		var q := PackedVector2Array([Vector2(0, -r * 1.4), Vector2(r * .85, r), Vector2(0, r * .45), Vector2(-r * .85, r)]); for i in 4: q[i] = p + q[i].rotated(a)
		draw_colored_polygon(q, Color(1, .97, .92)); q.append(q[0]); draw_polyline(q, Color(0, 0, 0, .7), 1.6, true)
	func rect() -> Rect2: var s := minf(size.x, size.y) * zoom; return Rect2(size * .5 - Vector2(s, s) * .5 + pan, Vector2(s, s))
	func at(p: Vector3) -> Vector2: var r := rect(); return r.position + w2u(p) * r.size
	func _full(g: Game) -> void:
		if tex: draw_texture_rect(tex, rect(), false)
		for r in World.REG: var p := at(Vector3(r[2], 0, r[3])); Widgets.txt(self, p, r[0], int(20 + 5 * zoom), Color(.95, .88, .78, .8), "title", 1, 7)
		for b in g.lamps: var p := at(b.p); var on: bool = b.id in G.s.lamps; Widgets.dia(self, p, 15 if hot == b.id else 12, Color(0, 0, 0, .65)); Widgets.dia(self, p, 12 if hot == b.id else 9, Color(1, .72, .32) if on else Color(.5, .5, .55)); if on or hot == b.id: Widgets.txt(self, p + Vector2(0, 32), b.n if on else "?", 19, UiKit.TXT if on else UiKit.DIM, "semi", 1)
		if g.world.pts.has("factory"): Widgets.txt(self, at(g.world.pt("factory")) + Vector2(0, -14), "✇", 24, Color(1, .6, .3), "bold", 1)
		for id in Net.puppets: draw_circle(at(Net.puppets[id].global_position), 7, Color(.45, .85, 1), true, -1, true)
		var mk = g.story.marker(); if mk is Vector3: var a := 13.0 + 3.0 * sin(Time.get_ticks_msec() * .005); Widgets.dia(self, at(mk), a, UiKit.GOLD, true); Widgets.dia(self, at(mk), 7, UiKit.GOLD)
		if not g.world.ote_env: _arrow(at(g.focus_pos()), -(g.hero.rotation.y) + PI, 11)

class Slot extends Control: ## item cell
	var id := ""; var n := 0; var sel := false; var hov := false
	func _init(i: String, c: int, s := 92.0, se := false) -> void: id = i; n = c; sel = se; custom_minimum_size = Vector2(s, s * 1.16); tooltip_text = DB.ITEMS[i].n; mouse_entered.connect(func(): hov = true; queue_redraw()); mouse_exited.connect(func(): hov = false; queue_redraw())
	func _draw() -> void:
		var it: Dictionary = DB.ITEMS[id]; var c: Color = UiKit.RAR[it.r]; var P := Widgets.cut(Rect2(Vector2.ZERO, size), 12); draw_colored_polygon(P, Color(c.r * .16, c.g * .16, c.b * .18, .95)); if hov or sel: P.append(P[0]); draw_polyline(P, UiKit.GOLD if sel else Color(c, .9), 2.0, true)
		draw_rect(Rect2(0, size.y - 3, size.x - 0, 3), c); var gc := Color(it.get("c", c.lightened(.35).to_html())); Widgets.txt(self, Vector2(size.x * .5, size.y * .58), it.i, int(size.x * .44), gc, "bold", 1, 0); Widgets.txt(self, Vector2(size.x - 7, size.y - 9), UiKit.fmt(n), int(size.x * .21), UiKit.TXT, "semi", 2, 4)
