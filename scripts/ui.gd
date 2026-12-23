class_name Ui extends CanvasLayer
## HUD, scene subtitles, title and overlays. Menus live in Menus.
const AD := {"attack": "Sol tık", "dodge": "Shift", "jump": "Boşluk", "skill": "E", "ult": "Q", "interact": "F", "lock": "T", "heal": "H", "bike": "X", "build": "B", "map": "M", "menu": "Esc", "swap": "1-4", "chat": "Enter"}
var root: Control; var hud: Control; var menus: Menus; var touch: TouchPad; var bars: Widgets.Bars; var map: Widgets.MiniMap; var vital: Widgets.Vital; var d_skill: Widgets.Dial; var d_ult: Widgets.Dial; var d_dodge: Widgets.Dial
var dlg: Control; var dlg_ch: VBoxContainer; var dl_n: Label; var dl_l: ColorRect; var dl_t: RichTextLabel; var dl_a: Label; var dl_b: HBoxContainer; var lb: Array = []; var black: ColorRect; var fl: ColorRect; var lod: Control; var lod_b: ColorRect; var lod_l: Label; var lod_t: Label
var trk: VBoxContainer; var tr_c: Label; var tr_n: Label; var tr_d: Label; var pr: Control; var pr_l: Label; var pr_k: Label; var toasts: VBoxContainer; var reg: VBoxContainer; var reg_a: Label; var reg_b: Label; var boss_c: Control; var cmb: Label; var brk: Control; var br_t: RichTextLabel; var br_n: Label; var br_f: TextureRect; var tip_p: Control; var tip_l: RichTextLabel; var chat_v: VBoxContainer; var chat_in: LineEdit; var fps: Label
var auto := false; var scene := false; var _adv := false; var _pick := -1; var _barks := []; var _bt := 0.0; var _tipt := 0.0; var _boss_l := 1.0; var _tc := 0.0; var ttl: Control; var build_c: Control; var build_l: Label; var pw_l: RichTextLabel; var _just := false; var _hist := []
func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(UiKit.full(root)); _hud(); _over(); menus = Menus.new(); menus.ui = self; root.add_child(UiKit.full(menus)); menus.visible = false; _build_ui(); _scene_ui(); _load_ui(); var up := UpdUi.new(self); root.add_child(up); up.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); up.grow_horizontal = Control.GROW_DIRECTION_BEGIN; up.grow_vertical = Control.GROW_DIRECTION_BEGIN; up.offset_right = -40; up.offset_bottom = -64; up.offset_left = -40; up.offset_top = -64
	G.toast.connect(func(t, i): toast(t, i)); Net.chat.connect(chat_add); Net.status.connect(func(t): toast(t, "◈")); Inp.mode_changed.connect(_touch_layout); G.changed.connect(func(w): if w in ["quest", "", "items"]: _tracker())
func pin(c: Control, ax: float, ay: float, off: Rect2) -> Control: # anchor point and a rectangle around it
	c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = off.position.x; c.offset_top = off.position.y; c.offset_right = off.end.x; c.offset_bottom = off.end.y; return c
static var _tx := {}
func tex(p: String) -> Texture2D:
	if not _tx.has(p): _tx[p] = load(p) if ResourceLoader.exists(p) else null
	return _tx[p]
func face(id: String) -> Texture2D: return tex("res://assets/ui/face_%s.webp" % id)
func art(id: String) -> Texture2D: return tex("res://assets/ui/art_%s.webp" % id)
func pic(t: Texture2D, cover := true) -> TextureRect: var r := TextureRect.new(); r.texture = t; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func fade_tex(a: Color, b: Color, h := false) -> GradientTexture2D: var g := GradientTexture2D.new(); g.width = 64; g.height = 64; g.fill_to = Vector2(1, 0) if h else Vector2(0, 1); g.gradient = Gradient.new(); g.gradient.colors = PackedColorArray([a, b]); return g

# ---------------------------------------------------------------- HUD
func _hud() -> void:
	hud = Control.new(); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(UiKit.full(hud)); hud.visible = false; bars = Widgets.Bars.new(); bars.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(UiKit.full(bars))
	map = Widgets.MiniMap.new(); map.mouse_filter = Control.MOUSE_FILTER_STOP; hud.add_child(pin(map, 0, 0, Rect2(36, 32, 196, 196))); map.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: open("map"))
	trk = UiKit.vbox(0); hud.add_child(pin(trk, 0, 0, Rect2(36, 252, 420, 120))); tr_c = UiKit.shadow(UiKit.label("", 17, UiKit.GOLD, "semi")); tr_n = UiKit.shadow(UiKit.label("", 25, UiKit.TXT, "title")); tr_d = UiKit.shadow(UiKit.label("", 21, Color(.92, .9, .86))); tr_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tr_d.custom_minimum_size.x = 400; for l in [tr_c, tr_n, tr_d]: trk.add_child(l)
	var cards := Control.new(); cards.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(pin(cards, 1, .5, Rect2(-276, -190, 240, 330))); for i in 4: var k := Widgets.Card.new(i); k.position.y = i * 82; cards.add_child(k)
	vital = Widgets.Vital.new(); vital.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(pin(vital, .5, 1, Rect2(-260, -118, 520, 90)))
	d_dodge = Widgets.Dial.new("dodge", 66, "dodge", "Shift"); d_skill = Widgets.Dial.new("el_kor", 88, "skill", "E"); d_ult = Widgets.Dial.new("anka", 104, "ult", "Q"); hud.add_child(pin(d_ult, 1, 1, Rect2(-160, -168, 104, 104))); hud.add_child(pin(d_skill, 1, 1, Rect2(-272, -148, 88, 88))); hud.add_child(pin(d_dodge, 1, 1, Rect2(-360, -126, 66, 66)))
	pr = PanelContainer.new(); pr.add_theme_stylebox_override("panel", UiKit.box(Color(.03, .028, .04, .84), 2, 1, UiKit.LINE, 8)); hud.add_child(pin(pr, .5, .5, Rect2(150, 60, 10, 10))); var h := UiKit.hbox(12); pr.add_child(h); pr_k = UiKit.label("F", 21, Color(.06, .05, .05), "bold"); var kb := PanelContainer.new(); kb.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD, 2, 0, UiKit.GOLD, 0)); kb.custom_minimum_size = Vector2(30, 30); pr_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; pr_k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; kb.add_child(pr_k); h.add_child(kb); pr_l = UiKit.label("", 24, UiKit.TXT, "semi"); h.add_child(pr_l); h.add_child(UiKit.spacer(6)); pr.mouse_filter = Control.MOUSE_FILTER_STOP; pr.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: Inp.tap("interact")); pr.visible = false
	boss_c = Control.new(); boss_c.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(pin(boss_c, .5, 0, Rect2(-400, 40, 800, 80))); boss_c.draw.connect(_draw_boss); boss_c.visible = false
	cmb = UiKit.shadow(UiKit.label("", 60, UiKit.TXT, "bold")); cmb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; hud.add_child(pin(cmb, 1, .5, Rect2(-560, -150, 230, 80))); cmb.modulate.a = 0.0
	toasts = UiKit.vbox(6); toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(pin(toasts, 1, 0, Rect2(-420, 90, 384, 300)))
	brk = Control.new(); brk.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(pin(brk, .5, 1, Rect2(-430, -262, 860, 110))); var bg := TextureRect.new(); bg.texture = fade_tex(Color(.02, .018, .03, .82), Color(.02, .018, .03, 0), true); bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; brk.add_child(UiKit.full(bg)); br_f = pic(null); br_f.position = Vector2(10, 8); br_f.size = Vector2(94, 94); br_f.clip_contents = true; brk.add_child(br_f); br_n = UiKit.label("", 21, UiKit.GOLD, "semi"); br_n.position = Vector2(124, 10); brk.add_child(br_n); br_t = UiKit.rich("", 25, 700); br_t.position = Vector2(124, 38); br_t.size = Vector2(700, 70); brk.add_child(br_t); brk.visible = false
	tip_p = UiKit.panel(Color(.03, .028, .04, .86), 2, 1, 16); hud.add_child(pin(tip_p, 0, .5, Rect2(36, 10, 400, 10))); tip_l = UiKit.rich("", 23, 380); tip_p.add_child(tip_l); tip_p.visible = false
	chat_v = UiKit.vbox(2); chat_v.alignment = BoxContainer.ALIGNMENT_END; chat_v.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(pin(chat_v, 0, 1, Rect2(36, -330, 460, 200))); chat_in = LineEdit.new(); chat_in.placeholder_text = "Mesaj yaz, Enter ile gönder"; chat_in.max_length = 120; chat_in.add_theme_font_override("font", UiKit.font()); chat_in.add_theme_font_size_override("font_size", 22); chat_in.add_theme_stylebox_override("normal", UiKit.box(UiKit.BG2, 2, 1, UiKit.LINE, 8)); hud.add_child(pin(chat_in, 0, 1, Rect2(36, -120, 460, 44))); chat_in.visible = false; chat_in.text_submitted.connect(_chat_send)
	fps = UiKit.shadow(UiKit.label("", 17, UiKit.DIM)); hud.add_child(pin(fps, 1, 1, Rect2(-120, -30, 110, 24))); fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ride_c = Control.new(); ride_c.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(pin(ride_c, .5, 1, Rect2(-150, -236, 300, 110))); ride_c.draw.connect(_draw_ride)
	touch = TouchPad.new(); hud.add_child(UiKit.full(touch)); touch.visible = false
	var tb := UiKit.hbox(8); tb.alignment = BoxContainer.ALIGNMENT_END; tb.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(pin(tb, 1, 0, Rect2(-500, 28, 464, 48))); for a in [["globe", "online"], ["star", "gacha"], ["quest", "quest"], ["bag", "bag"], ["team", "party"], ["menu", "pause"]]: tb.add_child(_icon_btn(a[0], func(): open(a[1])))
func _icon_btn(i: String, cb: Callable, s := 46.0) -> Button:
	var b := Button.new(); b.icon = tex("res://assets/ui/i_%s.png" % i); b.expand_icon = true; b.custom_minimum_size = Vector2(s, s); b.focus_mode = Control.FOCUS_NONE; for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, UiKit.box(Color(.03, .028, .04, .55 if st == "normal" else .9), 2, 1, UiKit.LINE if st == "normal" else UiKit.GOLD, 9))
	b.pressed.connect(func(): Sfx.play("ui_click"); cb.call()); return b
func _draw_boss() -> void:
	var e := Game.inst.boss; if e == null or not is_instance_valid(e): return
	var w := 800.0; var k := clampf(e.hp / e.mhp, 0, 1); _boss_l = move_toward(_boss_l, k, .004) if _boss_l > k else k
	Widgets.txt(boss_c, Vector2(400, 20), e.d.n, 29, UiKit.TXT, "title", 1); if e.d.has("sub"): Widgets.txt(boss_c, Vector2(400, 70), e.d.sub, 18, UiKit.DIM, "reg", 1)
	boss_c.draw_rect(Rect2(0, 32, w, 12), Color(0, 0, 0, .6)); boss_c.draw_rect(Rect2(0, 32, w * _boss_l, 12), Color(1, .8, .5, .8)); boss_c.draw_rect(Rect2(0, 32, w * k, 12), Color(.92, .16, .08)); boss_c.draw_rect(Rect2(0, 32, w * k, 4), Color(1, .5, .3, .5)); for i in [.33, .66]: boss_c.draw_rect(Rect2(w * i - 1, 32, 2, 12), Color(0, 0, 0, .7))
	boss_c.draw_rect(Rect2(150, 48, 500, 4), Color(0, 0, 0, .6)); boss_c.draw_rect(Rect2(150, 48, 500 * clampf(e.poise / e.mpoise, 0, 1), 4), Color(1, .86, .5) if not e.broken() else Color(.45, .85, 1)); Widgets.dia(boss_c, Vector2(-14, 38), 9, Color(.92, .16, .08)); Widgets.dia(boss_c, Vector2(814, 38), 9, Color(.92, .16, .08)); if e.aura != "": Widgets.dia(boss_c, Vector2(400, 88), 7, DB.EL[e.aura].c)
func _over() -> void:
	reg = UiKit.vbox(2); reg.alignment = BoxContainer.ALIGNMENT_CENTER; reg.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(pin(reg, .5, .24, Rect2(-600, -70, 1200, 150))); reg_b = UiKit.shadow(UiKit.label("", 25, UiKit.GOLD, "semi")); reg_a = UiKit.shadow(UiKit.label("", 74, UiKit.TXT, "title"), .6, 10); for l in [reg_a, reg_b]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; reg.add_child(l)
	reg.modulate.a = 0.0; reg.draw.connect(func(): var y := 104.0; reg.draw_line(Vector2(300, y), Vector2(560, y), Color(1, .86, .66, .5), 1.4, true); reg.draw_line(Vector2(640, y), Vector2(900, y), Color(1, .86, .66, .5), 1.4, true); Widgets.dia(reg, Vector2(600, y), 6, UiKit.GOLD))
func play_hud() -> void:
	hud.visible = not scene; _touch_layout(); _tracker()
	if ttl: ttl.queue_free(); ttl = null
var ride_c: Control
func _draw_ride() -> void: # speed and boost while riding
	var h: Hero = Game.inst.hero
	if h == null or h.bike == null: return
	var b: Bike = h.bike; var v := "%d" % int(absf(b.spd) * 3.6); var f := UiKit.font("bold"); var w := f.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x; var hot := b.boost_t > 0.0; var c := Color(1, .55, .22) if hot else Color(1, .97, .92)
	ride_c.draw_string_outline(f, Vector2(150 - w * .5, 62), v, HORIZONTAL_ALIGNMENT_LEFT, -1, 62, 8, Color(0, 0, 0, .55)); ride_c.draw_string(f, Vector2(150 - w * .5, 62), v, HORIZONTAL_ALIGNMENT_LEFT, -1, 62, c); ride_c.draw_string(UiKit.font("semi"), Vector2(156 + w * .5, 60), "km/s", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, .86, .66, .85))
	ride_c.draw_rect(Rect2(40, 80, 220, 5), Color(0, 0, 0, .5)); ride_c.draw_rect(Rect2(40, 80, 220 * clampf(b.fuel, 0, 1), 5), Color(1, .48, .14))
	if b.drifting: ride_c.draw_rect(Rect2(40, 89, 220 * clampf(b.charge, 0, 1), 4), Color(.55, .8, 1) if b.charge < .98 else Color(.8, .6, 1))
func _touch_layout() -> void:
	var t := Inp.touch; touch.visible = t; for d in [d_skill, d_ult, d_dodge]: d.visible = not t
	vital.scale = Vector2.ONE * (.86 if t else 1.0); pr_k.text = "F" if not t else "☝"
func _busy() -> bool: return menus.visible or scene or chat_in.visible or (Game.inst.fac != null and Game.inst.fac.mode)
func _process(dt: float) -> void:
	var g := Game.inst; if g == null or not g.ready_ or g.hero == null or g.hero.team.is_empty(): return
	var m := g.hero.me; var c: Color = DB.EL[m.el].c; for a in [[d_skill, d_ult], [touch.skill, touch.ult]]: if a[0]: a[0].cd = m.scd; a[0].cdmax = DB.HEROES[m.id].cd; a[0].col = c; a[0].icon = tex("res://assets/ui/i_el_%s.png" % m.el); a[1].ring = m.en / 100.0; a[1].col = c
	if g.boss != null and is_instance_valid(g.boss) and g.boss.alive() and g.boss.global_position.distance_to(g.focus_pos()) < 90.0: boss_c.visible = true; boss_c.queue_redraw()
	else: boss_c.visible = false
	_tc -= dt; if _tc < 0.0: _tc = .4; _tracker(); fps.text = "%d fps" % Engine.get_frames_per_second() if G.set_.get("fps_show", false) else ""
	var ck: bool = g.cam.cine and g.hero.st == "ult"; var ha := move_toward(hud.modulate.a, 0.0 if ck else 1.0, dt * (9.0 if ck else 5.0)); if ha != hud.modulate.a: hud.modulate.a = ha
	if g.hero.bike or ride_c.visible: ride_c.visible = g.hero.bike != null; ride_c.queue_redraw()
	_bark_tick(dt); if _tipt > 0.0: _tipt -= dt; if _tipt <= 0.0: var tw := create_tween(); tw.tween_property(tip_p, "modulate:a", 0.0, .4); tw.tween_callback(func(): tip_p.visible = _tipt > 0.0)
	_keys(g)
const HK := [["menu", "pause"], ["map", "map"], ["party", "party"], ["bag", "bag"], ["quest", "quest"], ["gacha", "gacha"]]
func _keys(g: Game) -> void:
	if _just: _just = false; return
	if scene or chat_in.visible or menus.visible or g.fac and g.fac.mode or Inp.blocked: return
	for a in HK: if InputMap.has_action(a[0]) and Inp.just(a[0]): open(a[1]); return
	if Inp.just("photo"): root.visible = not root.visible # hides the interface for screenshots
	if Inp.just("chat"): if Net.online: chat_in.visible = true; chat_in.grab_focus(); Inp.blocked = true; Inp.capture(false)
	if g.fac and InputMap.has_action("build") and Inp.just("build"): g.fac.toggle(); _just = true
func _tracker() -> void:
	var g := Game.inst; if g == null or g.story == null: trk.visible = false; return
	var t: Array = g.story.track(); trk.visible = t.size() > 0; if t.size(): tr_c.text = String(t[2]).to_upper(); tr_n.text = t[0]; tr_d.text = "◆  " + t[1]
func prompt(x: Variant) -> void: pr.visible = x != null and not scene; if x != null: pr_l.text = x.t
func toast(t: String, icon := "") -> void:
	if toasts.get_child_count() > 4: toasts.get_child(0).queue_free()
	var p := PanelContainer.new(); var s := UiKit.box(Color(.03, .028, .04, .80), 0, 0, UiKit.LINE, 8); s.border_width_right = 3; s.border_color = UiKit.GOLD; p.add_theme_stylebox_override("panel", s); p.size_flags_horizontal = Control.SIZE_SHRINK_END; p.add_child(UiKit.label(("%s  " % icon if icon != "" else "") + t, 21)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; toasts.add_child(p); p.modulate.a = 0.0; var tw := p.create_tween().set_ignore_time_scale(true); tw.tween_property(p, "modulate:a", 1.0, .15); tw.tween_interval(3.0); tw.tween_property(p, "modulate:a", 0.0, .4); tw.tween_callback(p.queue_free)
func note(t: String) -> void: toast(t)
func callout(t: String, el := "isima") -> void:
	var l := UiKit.shadow(UiKit.label(t, 38, DB.EL[el].c.lerp(Color.WHITE, .45), "title"), .7, 8); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(pin(l, .5, .32, Rect2(-600, 60, 1200, 60))); l.modulate.a = 0.0; var tw := l.create_tween().set_ignore_time_scale(true); tw.tween_property(l, "modulate:a", 1.0, .18); tw.tween_interval(1.7); tw.tween_property(l, "modulate:a", 0.0, .5); tw.tween_callback(l.queue_free)
var _rt: Tween
func _title(a: String, b: String, hold := 2.4) -> void:
	reg_a.text = a; reg_b.text = b; reg.queue_redraw(); if _rt: _rt.kill()
	reg.modulate.a = 0.0; reg.scale = Vector2(1.06, 1.06); reg.pivot_offset = Vector2(600, 75); _rt = create_tween().set_ignore_time_scale(true); _rt.tween_property(reg, "modulate:a", 1.0, .6); _rt.parallel().tween_property(reg, "scale", Vector2.ONE, 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); _rt.tween_interval(hold); _rt.tween_property(reg, "modulate:a", 0.0, .8)
func region(a: String, b: String) -> void: if not scene and (_rt == null or not _rt.is_running()): _title(a, b, 1.8)
func chapter(ch: String, n: String) -> void: Sfx.play("quest", -4.0); _title(n, ch.to_upper(), 3.0)
func quest_done(n: String, main: bool) -> void: _title(n, "BÖLÜM TAMAMLANDI" if main else "HİKÂYE TAMAMLANDI", 1.9)
func combo(n: int) -> void:
	if n < 3:
		if cmb.modulate.a > 0.0: create_tween().tween_property(cmb, "modulate:a", 0.0, .25)
	else: cmb.text = "%d" % n; cmb.modulate = Color(1, 1, 1, 1).lerp(Color(1, .6, .25), clampf(n / 60.0, 0, 1)); cmb.pivot_offset = Vector2(230, 40); cmb.scale = Vector2(1.22, 1.22); create_tween().set_ignore_time_scale(true).tween_property(cmb, "scale", Vector2.ONE, .16)
func damaged(_a: float) -> void: bars.hurt = 1.0; Fx.pulse("hurt", .7)
func on_kill(e: Enemy) -> void: if e.boss: _title(e.d.n, "SUSTU", 2.0); Sfx.play("quest")
func boss_intro(e: Enemy) -> void: _boss_l = 1.0; if not scene: _title(e.d.n, String(e.d.get("sub", "")), 1.9)
func ult_show(id: String, n: String) -> void:
	var c: Color = DB.EL[DB.HEROES[id].el].c; var k := Control.new(); k.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(UiKit.full(k)); var sz := root.size
	var st := {"t": 0.0}; var a := art(id); k.draw.connect(func():
		var t: float = st.t; var e := 1.0 - pow(1.0 - clampf(t / .22, 0, 1), 3.0); var o := clampf((1.05 - t) / .25, 0, 1); var y := sz.y * .5; var hh := 190.0 * e * o + 2.0; var sk := 130.0
		k.draw_colored_polygon(PackedVector2Array([Vector2(-20, y - hh + sk * .5), Vector2(sz.x + 20, y - hh - sk * .5), Vector2(sz.x + 20, y + hh - sk * .5), Vector2(-20, y + hh + sk * .5)]), Color(c.r * .10, c.g * .08, c.b * .12, .86 * o))
		for s in [-1.0, 1.0]: k.draw_line(Vector2(-20, y + s * hh + sk * .5), Vector2(sz.x + 20, y + s * hh - sk * .5), Color(c, o), 5.0, true)
		if a and hh > 6.0: var x := sz.x * .30 + 70.0 * (1.0 - e) - t * 40.0; var q := PackedVector2Array(); var u := PackedVector2Array(); for v in [[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]]: var px: float = x - 330.0 + 660.0 * v[0]; q.append(Vector2(px, y + (-hh if v[1] == 0.0 else hh) + sk * .5 - sk * (px / sz.x))); u.append(Vector2(v[0], .30 + (v[1] - .5) * .40 * hh / 190.0 - (sk * (v[0] - .5) * 660.0 / sz.x) / 950.0)); if v[1] == 1.0 and v[0] == 0.0: k.draw_polygon(q, PackedColorArray([Color(1, 1, 1, o)]), u, a)
		Widgets.txt(k, Vector2(sz.x * .66 - 60.0 * t, y + 6), n, 92, Color(1, 1, 1, o), "title", 1, 12); Widgets.txt(k, Vector2(sz.x * .66 - 60.0 * t, y + 52), "%s  ·  %s" % [G.hero_name(id), DB.HEROES[id].t], 25, Color(c.lerp(Color.WHITE, .4), o), "semi", 1))
	var tw := k.create_tween().set_ignore_time_scale(true); tw.tween_method(func(v: float): st.t = v; k.queue_redraw(), 0.0, 1.05, 1.05); tw.tween_callback(k.queue_free)
## A line spoken while the player keeps control.
func bark(who: String, t: String) -> void: _barks.append([who, t])
func _bark_tick(dt: float) -> void:
	if _bt > 0.0:
		_bt -= dt; if _bt < .3: brk.modulate.a = maxf(0.0, _bt / .3)
		if _bt <= 0.0: brk.visible = false
	elif _barks.size() and not scene and not menus.visible: var b: Array = _barks.pop_front(); br_n.text = Quests.name_of(b[0]); br_n.add_theme_color_override("font_color", Quests.col_of(b[0]).lerp(Color.WHITE, .25)); br_t.text = b[1]; br_f.texture = face(b[0]); br_f.visible = br_f.texture != null; brk.visible = true; brk.modulate.a = 1.0; _bt = 2.4 + String(b[1]).length() * .055; _hist.append(b)
	if scene: brk.visible = false; _bt = minf(_bt, 0.0)
func tip(t: String) -> void:
	for a in AD: t = t.replace("{%s}" % a, "[color=#ffcf86][b]%s[/b][/color]" % (AD[a] if not Inp.touch else {"attack": "Kılıç", "dodge": "Kaçış", "jump": "Zıpla", "skill": "Yetenek", "ult": "Nihai", "interact": "El", "swap": "Sağdaki portreler", "bike": "Motor", "build": "İnşa"}.get(a, a)))
	tip_l.text = t; tip_p.visible = true; tip_p.modulate.a = 1.0; tip_p.size = Vector2.ZERO; _tipt = 11.0
func joined(id: String) -> void:
	var c := ColorRect.new(); c.color = Color(.015, .012, .02, .94); root.add_child(UiKit.full(c)); var d: Dictionary = DB.HEROES[id]; var col: Color = d.col; var a := pic(art(id), false); c.add_child(a); a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); a.anchor_left = .04; a.anchor_right = .52; a.offset_top = 20
	var v := UiKit.vbox(6); c.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.anchor_left = .54; v.anchor_right = .94; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(UiKit.label("YOLA KATILDI", 26, UiKit.GOLD, "semi")); v.add_child(UiKit.label(d.n, 120, UiKit.TXT, "title")); v.add_child(UiKit.label("%s   ·   %s   ·   %s" % [d.t, d.race, DB.EL[d.el].n], 28, col.lerp(Color.WHITE, .35), "semi")); v.add_child(UiKit.spacer(0, 18)); v.add_child(UiKit.rich("[b]%s[/b]   %s" % [d.mech, d.tip], 26, 680)); v.add_child(UiKit.rich("[b]%s[/b]   %s" % [d.hold, d.holdd], 23, 680)); v.add_child(UiKit.rich("[b]%s[/b]   %s" % [d.skill, d.skilld], 23, 680))
	Sfx.play("join"); c.modulate.a = 0.0; var tw := c.create_tween().set_ignore_time_scale(true); tw.tween_property(c, "modulate:a", 1.0, .3); tw.tween_interval(4.2 if not Inp.bot else .1); tw.tween_property(c, "modulate:a", 0.0, .5); tw.tween_callback(c.queue_free); c.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: c.queue_free())

# ---------------------------------------------------------------- scenes
func _scene_ui() -> void:
	for i in 2: var r := ColorRect.new(); r.color = Color.BLACK; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE); lb.append(r)
	dlg = Control.new(); dlg.mouse_filter = Control.MOUSE_FILTER_IGNORE; var g := TextureRect.new(); g.texture = fade_tex(Color(0, 0, 0, 0), Color(0, 0, 0, .82)); g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.mouse_filter = Control.MOUSE_FILTER_IGNORE; dlg.add_child(g); g.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); g.offset_top = -430
	black = ColorRect.new(); black.color = Color(0, 0, 0, 0); black.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(UiKit.full(black)); root.add_child(UiKit.full(dlg)); fl = ColorRect.new(); fl.color = Color(1, .9, .75, 0); fl.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(UiKit.full(fl))
	dl_n = UiKit.shadow(UiKit.label("", 32, UiKit.TXT, "title")); dl_n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; dlg.add_child(pin(dl_n, .5, 1, Rect2(-500, -246, 1000, 44))); dl_l = ColorRect.new(); dl_l.mouse_filter = Control.MOUSE_FILTER_IGNORE; dlg.add_child(pin(dl_l, .5, 1, Rect2(-60, -198, 120, 2)))
	dl_t = UiKit.rich("", 31, 1180); dl_t.fit_content = false; dl_t.add_theme_constant_override("outline_size", 6); dl_t.add_theme_color_override("font_outline_color", Color(0, 0, 0, .6)); dlg.add_child(pin(dl_t, .5, 1, Rect2(-590, -182, 1180, 120))); dl_a = UiKit.label("▼", 20, UiKit.GOLD, "bold"); dlg.add_child(pin(dl_a, .5, 1, Rect2(-10, -58, 20, 26)))
	dlg_ch = UiKit.vbox(12); dlg.add_child(pin(dlg_ch, .5, .5, Rect2(-420, -60, 840, 260))); dlg.visible = false
	dl_b = UiKit.hbox(10); dl_b.alignment = BoxContainer.ALIGNMENT_END; root.add_child(pin(dl_b, 1, 0, Rect2(-560, 24, 520, 44))); dl_b.visible = false; var ab: Button = UiKit.button("Otomatik", func(): pass, 20, "ghost"); ab.pressed.connect(func(): auto = not auto; ab.text = "Otomatik ▸" if auto else "Otomatik"); dl_b.add_child(ab); dl_b.add_child(UiKit.button("Atla ▸▸", func(): if Game.inst.story: Game.inst.story.stage.skip = true; _adv = true, 20, "ghost"))
func scene_mode(on: bool) -> void:
	scene = on; hud.visible = not on; dl_b.visible = on; prompt(null)
	if on: menus.visible = false; lod.visible = false
	Inp.capture(not on); var h := 92.0 if on else 0.0; var tw := create_tween().set_parallel().set_ignore_time_scale(true); tw.tween_property(lb[0], "offset_bottom", h, .5); tw.tween_property(lb[1], "offset_top", -h, .5)
	if on: _title("", "", 0.0); reg.modulate.a = 0.0
func blackout(on: bool, t := .4) -> void:
	if Inp.bot: t = minf(t, .02)
	black.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE; black.color = Color(0, 0, 0, black.color.a); var tw := create_tween().set_ignore_time_scale(true); tw.tween_property(black, "color:a", 1.0 if on else 0.0, maxf(t, .01)); await tw.finished
func flash() -> void: fl.color.a = .9 if G.set_.get("flash", true) else .3; create_tween().set_ignore_time_scale(true).tween_property(fl, "color:a", 0.0, .9)
func say(who: String, t: String, st: Stage) -> void:
	dlg.visible = true; var nar := who == "N"; dl_n.text = Quests.name_of(who); var c := Quests.col_of(who); dl_n.add_theme_color_override("font_color", c.lerp(Color.WHITE, .35)); dl_l.visible = not nar; dl_l.color = Color(c, .9); dl_t.text = "[center]%s[/center]" % (t if not nar else "[i][color=#d9cdbb]%s[/color][/i]" % t); dl_t.visible_characters = 0; dl_a.visible = false; _adv = false; _hist.append([who, t]); if _hist.size() > 80: _hist.pop_front()
	var n := dl_t.get_total_character_count(); var k := 0.0; var fast := Inp.bot and not Game.inst.args.has("watch")
	while k < n and not _adv and not st.skip and not fast: await get_tree().process_frame; k += get_process_delta_time() / maxf(Engine.time_scale, .01) * 46.0; dl_t.visible_characters = int(k)
	dl_t.visible_characters = -1; dl_a.visible = true; _adv = false; var w := 0.0; var au := 1.3 + t.length() * .042
	while not _adv and not st.skip and not fast: await get_tree().process_frame; w += get_process_delta_time(); dl_a.modulate.a = .55 + .45 * sin(w * 5.0); if (auto or Game.inst.args.has("watch")) and w > au: break
	if fast:
		if Game.inst.bot and Game.inst.bot.has_method("line"): await Game.inst.bot.line(who, t)
		else: await get_tree().process_frame
	dl_a.visible = false
func say_hide() -> void: dlg.visible = false
func choose(o: Array) -> int:
	dlg.visible = true; dl_a.visible = false; _pick = -1; dl_b.visible = false; Inp.capture(false)
	for i in o.size():
		var b := UiKit.button("%d    %s" % [i + 1, o[i]], func(): _pick = i, 27, "norm"); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 62; dlg_ch.add_child(b); b.modulate.a = 0.0; b.create_tween().tween_property(b, "modulate:a", 1.0, .3).set_delay(i * .1)
	if Inp.bot: await get_tree().create_timer(.05).timeout; _pick = int(Game.inst.args.get("pick", "0")) % o.size()
	while _pick < 0: await get_tree().process_frame
	for b in dlg_ch.get_children(): dlg_ch.remove_child(b); b.queue_free()
	if scene: dl_b.visible = true
	return _pick
func _input(e: InputEvent) -> void:
	if build_c and build_c.visible: _build_input(e); return
	if menus.visible and (e.is_action_pressed("menu") or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B): menus.close(); _just = true; get_viewport().set_input_as_handled(); return
	if menus.visible and Game.inst.ready_ and e is InputEventKey and e.pressed and not e.echo and not get_viewport().gui_get_focus_owner() is LineEdit: # the same key closes a page, another one jumps to it
		for h in HK:
			if h[0] == "menu" or not e.is_action_pressed(h[0]): continue
			if menus.cur == h[1]: menus.close()
			else: open(h[1])
			_just = true; get_viewport().set_input_as_handled(); return
	if chat_in.visible and e.is_action_pressed("menu"): _chat_send(""); get_viewport().set_input_as_handled(); return
	if not dlg.visible: return
	if dlg_ch.get_child_count():
		for i in dlg_ch.get_child_count(): if e.is_action_pressed("swap%d" % (i + 1)): _pick = i
	elif e.is_action_pressed("jump") or e.is_action_pressed("interact") or e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_KP_ENTER] or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A: _adv = true
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not dl_b.get_global_rect().has_point(e.position): _adv = true
	if scene and e.is_action_pressed("menu") and dlg_ch.get_child_count() == 0 and Game.inst.story: Game.inst.story.stage.skip = true; _adv = true; _just = true
func fade(cb: Callable) -> void: await blackout(true, .35); cb.call(); await get_tree().create_timer(.25).timeout; blackout(false, .5)
func fade_text(t: String, d: float) -> void:
	var c := ColorRect.new(); c.color = Color(.03, 0, .01, 0); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(UiKit.full(c)); var l := UiKit.shadow(UiKit.label(t, 84, Color(1, .36, .22), "title"), .8, 12); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; c.add_child(UiKit.full(l)); l.modulate.a = 0.0; var tw := c.create_tween().set_ignore_time_scale(true); tw.tween_property(c, "color:a", .72, d * .4); tw.parallel().tween_property(l, "modulate:a", 1.0, d * .35); tw.tween_interval(d * .35); tw.tween_property(c, "modulate:a", 0.0, .5); tw.tween_callback(c.queue_free)

# ---------------------------------------------------------------- chat
func chat_add(who: String, t: String) -> void:
	var l := UiKit.rich(("[color=#ffcf86][b]%s[/b][/color]  " % Net.clean(who, 18) if who != "" else "[color=#9a938c]") + Net.clean(t, 160), 21, 450); l.add_theme_constant_override("outline_size", 5); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .7)); chat_v.add_child(l); if chat_v.get_child_count() > 7: chat_v.get_child(0).queue_free()
	var tw := l.create_tween(); tw.tween_interval(14.0); tw.tween_property(l, "modulate:a", 0.0, 1.0); tw.tween_callback(l.queue_free)
func _chat_send(t: String) -> void: chat_in.visible = false; chat_in.text = ""; Inp.blocked = false; Inp.capture(true); _just = true; if t.strip_edges() != "": Net.say(t)
func open_chat() -> void: chat_in.visible = true; chat_in.grab_focus(); Inp.blocked = true; Inp.capture(false)

# ---------------------------------------------------------------- title, loading
func _load_ui() -> void:
	lod = Control.new(); root.add_child(UiKit.full(lod)); var b := ColorRect.new(); b.color = Color(.012, .010, .016); lod.add_child(UiKit.full(b)); var p := pic(tex("res://assets/ui/kapak.webp")); lod.add_child(UiKit.full(p)); p.modulate = Color(.62, .60, .66); var g := TextureRect.new(); g.texture = fade_tex(Color(0, 0, 0, 0), Color(0, 0, 0, .95)); g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; lod.add_child(g); g.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); g.offset_top = -520
	lod_t = UiKit.label("", 27, Color(.88, .84, .78)); lod_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lod.add_child(pin(lod_t, 0, 1, Rect2(70, -190, 1000, 90))); lod_l = UiKit.label("", 21, UiKit.GOLD, "semi"); lod.add_child(pin(lod_l, 0, 1, Rect2(70, -88, 900, 30))); lod_b = ColorRect.new(); lod_b.color = UiKit.GOLD; lod.add_child(lod_b); lod_b.anchor_top = 1; lod_b.anchor_bottom = 1; lod_b.offset_top = -4; lod_b.anchor_right = 0; lod.visible = false
const SAY := ["\"Güneş öldüğünde ilk kış kimse ağlamadı. Gözyaşı donuyordu.\"  — Tarikat kayıtları", "Köz Hastalığı ağrı yapmaz. Hastalar en çok sıcaklıktan şikâyet eder.", "Ağıtçılar adını sormadan kimsenin son nefesini almaz.", "Kandilkale'de her akşam lamba yanınca herkes gökyüzüne değil, birbirinin yüzüne bakar.", "Fısıltı Ormanı'nda adını duyarsan cevap verme. Cevap verenler hâlâ orada.", "\"Yankılar kötü değildir. Yalnızca geç kalmışlardır.\"  — Sera", "Kapının Ayısı on yedi yılda bir kez uyudu. O gece kar yağdı.", "Kor soğukken siyahtır. Siyah kor bulursan elini çek."]
func loading(on: bool) -> void:
	if on: lod.visible = true; lod.modulate.a = 1.0; lod_t.text = SAY.pick_random(); load_p(0.0, "Kül eleniyor")
	else: var tw := create_tween(); tw.tween_property(lod, "modulate:a", 0.0, .7); tw.tween_callback(func(): lod.visible = false)
func load_p(p: float, w: String) -> void: lod_b.anchor_right = p; lod_l.text = w + "…"
func warm() -> void: # draw every actor and effect once behind the loading screen, so nothing compiles mid-fight
	var g := Game.inst; load_p(.84, "Son dualar okunuyor"); if DisplayServer.get_name() == "headless": await get_tree().process_frame; return
	var L := []; var p := g.hero.global_position; g.cam.snap(); await get_tree().process_frame; var fw := -g.cam.global_basis.z
	for id in ["yanki_er", "yanki_dokuyan", "yanki_dev", "muhafiz", "fenerci"]: var v := CharVisual.new(); g.add_child(v); v.setup(id, false); v.global_position = p + fw * 6.0 + Vector3(L.size() * .8 - 1.6, 0, 0); L.append(v)
	var bs := Beast.new(); g.add_child(bs); bs.setup("spider"); bs.global_position = p + fw * 8.0; L.append(bs)
	for e in Fx.PAL: Fx.element_burst(p + fw * 5.0 + Vector3.UP, e, 1.0); Fx.ps(e, Fx.PAL[e], p + fw * 5.0 + Vector3.UP); await get_tree().process_frame
	load_p(.93, "Son dualar okunuyor"); for n in ["sparks", "sparks_big", "star", "ringb", "embers", "dust", "mist", "motes", "shards", "step"]: if Fx.SP.has(n): Fx.ps(n, Fx.PAL.kor, p + fw * 5.0 + Vector3.UP)
	for c in ["s_a", "s_c"]: g.hero.swoosh(c, 3.0); await get_tree().process_frame
	for i in 6: await get_tree().process_frame
	for v in L: v.queue_free()
	load_p(1.0, "Son dualar okunuyor"); await get_tree().process_frame
func title() -> void:
	Sfx.music("tema"); ttl = Control.new(); root.add_child(UiKit.full(ttl)); root.move_child(ttl, menus.get_index()); var b := ColorRect.new(); b.color = Color(.012, .010, .016); ttl.add_child(UiKit.full(b)); var p := pic(tex("res://assets/ui/kapak.webp")); ttl.add_child(UiKit.full(p)); p.pivot_offset = root.size * .5; var z := p.create_tween().set_loops(); z.tween_property(p, "scale", Vector2(1.05, 1.05), 16.0).set_trans(Tween.TRANS_SINE); z.tween_property(p, "scale", Vector2.ONE, 16.0).set_trans(Tween.TRANS_SINE)
	var e := CPUParticles2D.new(); ttl.add_child(e); e.amount = 70; e.lifetime = 9.0; e.preprocess = 9.0; e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; e.emission_rect_extents = Vector2(1000, 20); e.position = Vector2(root.size.x * .5, root.size.y + 20); e.direction = Vector2(.2, -1); e.spread = 25; e.gravity = Vector2(6, -10); e.initial_velocity_min = 40; e.initial_velocity_max = 130; e.scale_amount_min = 1.5; e.scale_amount_max = 4.5; e.color = Color(1, .52, .2, .85)
	var gr := TextureRect.new(); gr.texture = fade_tex(Color(0, 0, 0, .86), Color(0, 0, 0, 0), true); gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ttl.add_child(gr); gr.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); gr.offset_right = 980; var v := UiKit.vbox(6); ttl.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); v.offset_left = 110; v.offset_right = 860; v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UiKit.label("ANKA PROTOKOLÜ", 34, UiKit.GOLD, "title")); var t := UiKit.label("KÜL ÇAĞI", 128, UiKit.TXT, "title"); v.add_child(t); v.add_child(UiKit.label("Güneş öldü. Yakıt olarak insanlar kaldı.", 27, Color(.86, .82, .76))); v.add_child(UiKit.spacer(0, 46)); var has: bool = G.s.get("created", false)
	var mk := func(tx: String, cb: Callable, st := "norm") -> void: var bt := UiKit.button(tx, cb, 28, st, 420); bt.alignment = HORIZONTAL_ALIGNMENT_LEFT; bt.custom_minimum_size.y = 60; bt.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; v.add_child(bt)
	if has: mk.call("Devam et   ·   " + String(Quests.Q[G.s.quest].n if Quests.Q.has(G.s.quest) else "Kandilkale"), func(): Game.inst.start(), "gold")
	mk.call("Yeni hikâye", func(): _new_game(has), "gold" if not has else "norm"); mk.call("Ayarlar", func(): open("settings")); mk.call("Emeği geçenler", func(): open("credits")); mk.call("Çıkış", func(): get_tree().quit()); var vr := UiKit.label("v%s" % ProjectSettings.get_setting("application/config/version", "2.0.0"), 18, UiKit.DIM); ttl.add_child(pin(vr, 1, 1, Rect2(-110, -44, 100, 26)))
func _new_game(warn: bool) -> void:
	var c := ColorRect.new(); c.color = Color(.01, .008, .014, .93); root.add_child(UiKit.full(c)); var cc := CenterContainer.new(); c.add_child(UiKit.full(cc)); var v := UiKit.vbox(16); v.custom_minimum_size.x = 720; cc.add_child(v); v.add_child(UiKit.label("Ağıtçının adı", 48, UiKit.TXT, "title")); v.add_child(UiKit.rich("Ağıtçılar başkalarının adını taşır. Kendi adları son satıra yazılır.", 24, 720)); var le := LineEdit.new(); le.text = "Lâl"; le.max_length = 14; le.add_theme_font_override("font", UiKit.font("title")); le.add_theme_font_size_override("font_size", 38); le.add_theme_stylebox_override("normal", UiKit.box(UiKit.BG2, 2, 1, UiKit.GOLD, 14)); v.add_child(le); if warn: v.add_child(UiKit.label("Dikkat: mevcut kaydının üzerine yazılır.", 22, UiKit.RED))
	var h := UiKit.hbox(12); v.add_child(h); h.add_child(UiKit.button("Geri", func(): c.queue_free(), 26)); h.add_child(UiKit.button("Hikâyeye başla", func(): G.s = G.fresh(); G.s.created = true; var n := Net.clean(le.text, 14); G.s.name = n if n != "" else "Lâl"; G.save(); c.queue_free(); Game.inst.start(), 26, "gold", 320)); le.grab_focus(); le.select_all()

# ---------------------------------------------------------------- build mode
func _build_ui() -> void:
	build_c = Control.new(); build_c.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(UiKit.full(build_c)); build_c.visible = false; var p := UiKit.panel(UiKit.BG, 2, 1, 12); build_c.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); p.offset_left = 40; p.offset_right = -40; p.offset_top = -190; p.offset_bottom = -22; var v := UiKit.vbox(8); p.add_child(v); build_l = UiKit.label("", 22); v.add_child(build_l); var sc := ScrollContainer.new(); sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.custom_minimum_size.y = 108; v.add_child(sc); var h := UiKit.hbox(8); sc.add_child(h)
	for k in DB.MACH: var c: Array = []; for it in DB.MACH[k].cost: c.append("%s %d" % [DB.ITEMS[it].n, DB.MACH[k].cost[it]]); if it == DB.MACH[k].cost.keys()[-1]: var b := UiKit.button("%s\n%s" % [DB.MACH[k].n, ", ".join(c)], func(): Game.inst.fac.select(k); _bsel(k), 19); b.custom_minimum_size = Vector2(158, 80); h.add_child(b)
	var t := UiKit.hbox(10); t.alignment = BoxContainer.ALIGNMENT_END; build_c.add_child(pin(t, 1, 0, Rect2(-640, 34, 600, 50))); t.add_child(UiKit.button("Döndür (R)", func(): Game.inst.fac.rot = (Game.inst.fac.rot + 1) % 4, 22)); t.add_child(UiKit.button("Sök (Z)", func(): Game.inst.fac.del = not Game.inst.fac.del, 22)); t.add_child(UiKit.button("Bitir (B)", func(): Game.inst.fac.close(), 22, "gold")); var pw := UiKit.panel(UiKit.BG, 2, 1, 14); build_c.add_child(pin(pw, 0, 0, Rect2(40, 34, 360, 10))); pw_l = UiKit.rich("", 23, 330); pw.add_child(pw_l)
func _bsel(k: String) -> void: build_l.text = "%s   ·   %s%s" % [DB.MACH[k].n, DB.MACH[k].d, "     [ Dokun: kur · Sürükle: %s · İki parmak: kaydır, yakınlaştır ]" % ("döşe" if k == "conveyor" else "kaydır") if Inp.touch else ""]
func build(on: bool) -> void: _bf.clear(); build_c.visible = on; hud.visible = not on; if on: _bsel(Game.inst.fac.kind); build_hint("")
func build_hint(e: String) -> void: var f: Node = Game.inst.fac; pw_l.text = "[b]Güç[/b]   %d / %d\n%s%s%s" % [int(f.stats.dem), int(f.stats.sup), "[color=#ff8a6a]%s[/color]" % e if e != "" else "[color=#9fe0a2]Buraya kurulabilir[/color]", "\n[color=#ffbb66]Sökme kipi[/color]" if f.del else "", "\nGörev: " + Game.inst.story.desc(Game.inst.story.pinned()) if Game.inst.story else ""]
var _bf := {}; var _bm := false; var _b2 := false # fingers down, moved, second finger used
func _build_touch(e: InputEvent, f: Node) -> void: # tap places, one finger pans (or lays a belt), two fingers pan and pinch
	var off: Callable = func(p: Vector2) -> bool: return p.y > root.size.y - 196 or p.y < 96
	if e is InputEventScreenTouch:
		if e.pressed:
			if off.call(e.position): return
			_bf[e.index] = e.position; f.ptr = e.position
			if _bf.size() > 1: _b2 = true; f.press(false); return
			_bm = false; _b2 = false
			if f.kind == "conveyor" or f.del: f.press(true)
		elif _bf.has(e.index):
			_bf.erase(e.index); if _b2: return
			if f.held: f.press(false)
			elif not _bm: f.ptr = e.position; f.press(true); f.press(false)
	elif e is InputEventScreenDrag and _bf.has(e.index):
		var o: Vector2 = _bf[e.index]; _bf[e.index] = e.position; var w: float = f.zoom * 1.12 / root.size.y
		if _bf.size() >= 2:
			var q: Vector2 = o; for i in _bf: if i != e.index: q = _bf[i]; break
			f.zoom = clampf(f.zoom * maxf(o.distance_to(q), 20.0) / maxf(e.position.distance_to(q), 20.0), 12, 48); f.pan -= Vector3(e.relative.x, 0, e.relative.y * 1.2) * w * .5
		elif f.held: f.ptr = e.position
		elif not _b2:
			if e.position.distance_to(f.ptr) > 16.0: _bm = true
			if _bm: f.pan -= Vector3(e.relative.x, 0, e.relative.y * 1.2) * w
func _build_input(e: InputEvent) -> void:
	var f: Node = Game.inst.fac
	if e is InputEventScreenTouch or e is InputEventScreenDrag: _build_touch(e, f); return
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e is InputEventMouseMotion: f.ptr = e.position
	elif e is InputEventMouseButton:
		f.ptr = e.position; if e.pressed and (e.position.y > root.size.y - 196 or e.position.y < 96): return
		if e.button_index == 1: f.press(e.pressed)
		elif e.button_index == 2 and e.pressed: f.remove(f.cur)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: f.zoom = maxf(12, f.zoom - 2)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: f.zoom = minf(48, f.zoom + 2)
	elif e.is_action_pressed("rotate"): f.rot = (f.rot + 1) % 4
	elif e.is_action_pressed("drop"): f.del = not f.del
	elif e.is_action_pressed("build") or e.is_action_pressed("menu"): f.close(); _just = true

func open(what: String) -> void: if not scene: menus.open(what)
func machine(m: Dictionary) -> void: menus.machine(m)
