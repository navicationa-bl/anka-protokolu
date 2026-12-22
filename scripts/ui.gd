class_name Ui extends CanvasLayer
## HUD, dialogue, title and overlays. Full-screen menus live in Menus.
var root: Control; var hud: Control; var bars: Widgets.Bars; var mini_: Widgets.MiniMap; var party_box: VBoxContainer; var hp: ProgressBar; var hp_lag: ProgressBar; var hp_l: Label; var name_l: Label; var shield_b: ProgressBar; var d_skill: Widgets.Dial; var d_ult: Widgets.Dial; var d_heal: Widgets.Dial; var pips: HBoxContainer; var stam: ProgressBar; var quest_t: Label; var quest_d: RichTextLabel; var quest_box: Control; var prompt_p: PanelContainer; var prompt_l: Label; var toasts: VBoxContainer; var boss_box: Control; var boss_hp: ProgressBar; var boss_po: ProgressBar; var boss_n: Label; var combo_l: Label; var combo_s: Label; var call_l: Label; var reg_box: Control; var reg_a: Label; var reg_b: Label; var clock_l: Label; var chat_box: VBoxContainer; var chat_in: LineEdit; var chat_p: Control; var fade_r: ColorRect; var load_c: Control; var load_b: ProgressBar; var load_l: Label; var dlg: Control; var dlg_n: Label; var dlg_t: RichTextLabel; var dlg_ch: VBoxContainer; var dlg_next: Label; var menus: Menus; var touch: TouchPad; var build_c: Control; var build_l: Label; var ult_c: Control; var speed_l: Label; var raid_b: ProgressBar; var title_c: Control; var fps_l: Label
var _pt := 0.0; var _region_t := 0.0; signal advance(i: int)
const TIPS := ["Halkada komşu iki elementi üst üste vurursan zincir tepkisi doğar.", "Düşman altın renginde parladığında karakter değiştir: Karşılama saldırısı dengesini kırar.", "Kusursuz kaçınma zamanı yavaşlatır ve sonraki vuruşunu güçlendirir.", "Döngü halkası dolu bir karakterden komşu elemente geçersen herkes tepkiye girer.", "Makineler direklerden 12 metre içinde olmalı; direkler birbirini 18 metreden görür.", "Sondaja konveyör bağlamazsan cevheri yarı hızda doğrudan depoya yollar.", "Boğaz Köprüsü'nün ötesinde Gümüş Saray, doğu otoyolunun sonunda Kor Üssü var.", "Havada bir kez daha zıpla, üçüncü basışta Anka kanatların açılır.", "Taretlere mühimmat taşıyan bir bant, baskınlarda en iyi dostundur.", "Park etmiş her aracı ödünç alabilirsin. Büro öder."]
const TOPL := Control.PRESET_TOP_LEFT; const TOPR := Control.PRESET_TOP_RIGHT; const BOTL := Control.PRESET_BOTTOM_LEFT; const BOTR := Control.PRESET_BOTTOM_RIGHT; const TOPC := Control.PRESET_CENTER_TOP; const BOTC := Control.PRESET_CENTER_BOTTOM

func pin(c: Control, preset: int, off: Vector2, s := Vector2.ZERO) -> Control: # anchor to a corner with an offset
	c.set_anchors_preset(preset); if s != Vector2.ZERO: c.custom_minimum_size = s
	c.offset_left = off.x; c.offset_top = off.y; c.offset_right = off.x + s.x; c.offset_bottom = off.y + s.y; return c
func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS; root = UiKit.full(Control.new()); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	hud = UiKit.full(Control.new()); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hud); hud.visible = false; _hud(); touch = TouchPad.new(); root.add_child(UiKit.full(touch)); touch.visible = false; _build_ui(); _dialog(); menus = Menus.new(); menus.ui = self; root.add_child(UiKit.full(menus)); menus.visible = false; _load(); fade_r = ColorRect.new(); fade_r.color = Color(0, 0, 0, 0); fade_r.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(UiKit.full(fade_r))
	G.toast.connect(toast); Net.chat.connect(chat_add); Net.status.connect(func(t): note(t))
func mode_panel() -> bool: return menus.visible or dlg.visible or chat_in.visible

# ---------------------------------------------------------------- HUD
func _hud() -> void:
	bars = Widgets.Bars.new(); bars.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(UiKit.full(bars))
	mini_ = Widgets.MiniMap.new(); hud.add_child(pin(mini_, TOPL, Vector2(34, 30), Vector2(196, 196))); mini_.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: open("map"))
	clock_l = UiKit.shadow(UiKit.label("", 21, UiKit.TXT, "semi")); hud.add_child(pin(clock_l, TOPL, Vector2(62, 236)))
	quest_box = UiKit.vbox(2); hud.add_child(pin(quest_box, TOPL, Vector2(34, 284), Vector2(380, 0))); var qh := UiKit.hbox(10); quest_box.add_child(qh); var qi := ColorRect.new(); qi.color = UiKit.GOLD; qi.custom_minimum_size = Vector2(4, 26); qh.add_child(qi); quest_t = UiKit.shadow(UiKit.label("", 25, UiKit.GOLD, "head")); qh.add_child(quest_t); quest_d = UiKit.rich("", 21, 380); quest_d.add_theme_constant_override("outline_size", 5); quest_d.add_theme_color_override("font_outline_color", Color(0, 0, 0, .7)); quest_box.add_child(quest_d)
	party_box = UiKit.vbox(10); hud.add_child(pin(party_box, Control.PRESET_CENTER_RIGHT, Vector2(-250, -230), Vector2(216, 0)))
	var c := UiKit.vbox(5); hud.add_child(pin(c, BOTC, Vector2(-230, -112), Vector2(460, 0))); var nh := UiKit.hbox(10); c.add_child(nh); name_l = UiKit.shadow(UiKit.label("", 24, UiKit.TXT, "head")); nh.add_child(name_l); nh.add_child(UiKit.grow()); hp_l = UiKit.shadow(UiKit.label("", 20, UiKit.TXT, "semi")); nh.add_child(hp_l)
	var st := Control.new(); st.custom_minimum_size = Vector2(460, 14); c.add_child(st); hp_lag = UiKit.bar(Color(1, .82, .6), 14); st.add_child(UiKit.full(hp_lag)); hp = UiKit.bar(Color(.45, .88, .5), 14, Color(0, 0, 0, 0)); st.add_child(UiKit.full(hp)); shield_b = UiKit.bar(Color(.5, .85, 1, .85), 5, Color(0, 0, 0, 0)); st.add_child(shield_b); shield_b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); stam = UiKit.bar(Color(1, .8, .35), 4, Color(0, 0, 0, .3)); c.add_child(stam)
	d_ult = Widgets.Dial.new("anka", 108, "ult", "Q"); hud.add_child(pin(d_ult, BOTR, Vector2(-160, -170), Vector2(108, 108))); d_skill = Widgets.Dial.new("el_isima", 84, "skill", "E"); hud.add_child(pin(d_skill, BOTR, Vector2(-262, -146), Vector2(84, 84))); d_heal = Widgets.Dial.new("heal", 62, "heal", "H"); hud.add_child(pin(d_heal, BOTR, Vector2(-340, -124), Vector2(62, 62)))
	pips = UiKit.hbox(6); hud.add_child(pin(pips, BOTC, Vector2(-32, -56))); for i in 2: var r := ColorRect.new(); r.custom_minimum_size = Vector2(28, 5); pips.add_child(r)
	prompt_p = UiKit.panel(Color(.03, .035, .045, .85), 24, 1, 10); hud.add_child(prompt_p); pin(prompt_p, Control.PRESET_CENTER, Vector2(150, 60)); var ph := UiKit.hbox(12); prompt_p.add_child(ph); var key := UiKit.panel(UiKit.GOLD, 6, 0, 4); ph.add_child(key); key.add_child(UiKit.label(" F ", 22, Color(.08, .06, .03), "bold")); prompt_l = UiKit.label("", 24, UiKit.TXT, "semi"); ph.add_child(prompt_l); ph.add_child(UiKit.spacer(6)); prompt_p.visible = false; prompt_p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: Inp.tap("interact"))
	toasts = UiKit.vbox(6); toasts.alignment = BoxContainer.ALIGNMENT_END; hud.add_child(pin(toasts, BOTL, Vector2(34, -430), Vector2(330, 200))); toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_box = UiKit.vbox(2); chat_box.alignment = BoxContainer.ALIGNMENT_END; hud.add_child(pin(chat_box, BOTL, Vector2(34, -210), Vector2(460, 140))); chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE; chat_in = LineEdit.new(); chat_in.placeholder_text = "Mesaj yaz…  (/dans, /selam, /otur)"; chat_in.max_length = 160; chat_in.add_theme_font_override("font", UiKit.font()); chat_in.add_theme_font_size_override("font_size", 22); chat_in.add_theme_stylebox_override("normal", UiKit.box(UiKit.BG, 4, 1)); hud.add_child(pin(chat_in, BOTL, Vector2(34, -64), Vector2(460, 40))); chat_in.visible = false; chat_in.text_submitted.connect(_chat_send); chat_in.focus_exited.connect(func(): if chat_in.visible: _chat_send(""))
	boss_box = UiKit.vbox(4); hud.add_child(pin(boss_box, TOPC, Vector2(-370, 44), Vector2(740, 0))); boss_n = UiKit.shadow(UiKit.label("", 30, UiKit.TXT, "title")); boss_n.horizontal_alignment = 1; boss_box.add_child(boss_n); boss_hp = UiKit.bar(Color(.95, .24, .16), 12); boss_box.add_child(boss_hp); boss_po = UiKit.bar(Color(1, .85, .5), 5); boss_box.add_child(boss_po); boss_box.visible = false
	raid_b = UiKit.bar(Color(.35, .75, 1), 12); hud.add_child(pin(raid_b, TOPC, Vector2(-250, 120), Vector2(500, 12))); raid_b.visible = false
	combo_l = UiKit.shadow(UiKit.label("", 64, UiKit.GOLD, "bold"), .7, 8); hud.add_child(pin(combo_l, Control.PRESET_CENTER_RIGHT, Vector2(-420, -160))); combo_s = UiKit.shadow(UiKit.label("VURUŞ", 20, UiKit.TXT, "head")); combo_l.add_child(combo_s); combo_s.position = Vector2(2, 66); combo_l.visible = false
	call_l = UiKit.shadow(UiKit.label("", 40, UiKit.TXT, "head"), .75, 9); call_l.horizontal_alignment = 1; hud.add_child(pin(call_l, TOPC, Vector2(-600, 210), Vector2(1200, 50))); call_l.modulate.a = 0
	reg_box = UiKit.vbox(-4); hud.add_child(pin(reg_box, TOPC, Vector2(-500, 120), Vector2(1000, 90))); reg_b = UiKit.shadow(UiKit.label("", 20, UiKit.GOLD, "head")); reg_a = UiKit.shadow(UiKit.label("", 54, UiKit.TXT, "title"), .6, 8); for l in [reg_b, reg_a]: l.horizontal_alignment = 1; reg_box.add_child(l)
	reg_box.modulate.a = 0; speed_l = UiKit.shadow(UiKit.label("", 66, UiKit.TXT, "head"), .6, 8); hud.add_child(pin(speed_l, BOTR, Vector2(-250, -150))); fps_l = UiKit.shadow(UiKit.label("", 16, UiKit.DIM)); hud.add_child(pin(fps_l, TOPR, Vector2(-120, 6)))
	var tr := UiKit.hbox(12); hud.add_child(pin(tr, TOPR, Vector2(-386, 32), Vector2(350, 52))); tr.alignment = BoxContainer.ALIGNMENT_END
	for a in [["quest", "quest", "J"], ["bag", "bag", "I"], ["party", "team", "C"], ["gacha", "star", "G"], ["build", "build", "B"], ["menu", "menu", "Esc"]]: var b := Widgets.Dial.new(a[1], 48, a[0], a[2]); b.mouse_filter = Control.MOUSE_FILTER_STOP; tr.add_child(b); b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == 1: _top(a[0]))
	_ult_ui()
func _top(a: String) -> void:
	if a == "build": Game.inst.fac.toggle()
	else: open("pause" if a == "menu" else a)
func _ult_ui() -> void:
	ult_c = Control.new(); ult_c.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(UiKit.full(ult_c)); ult_c.visible = false
func portrait(id: String) -> Texture2D: var p := "res://assets/ui/face_%s.webp" % G.model(id); return load(p) if ResourceLoader.exists(p) else null
func art(id: String) -> Texture2D: var p := "res://assets/ui/art_%s.webp" % G.model(id); return load(p) if ResourceLoader.exists(p) else null
var _cards := []
func party() -> void:
	for c in party_box.get_children(): c.queue_free()
	_cards.clear(); var h := Game.inst.hero
	for i in h.team.size():
		var id: String = h.team[i].id; var p := UiKit.panel(Color(.03, .035, .045, .72), 8, 1, 6); p.custom_minimum_size = Vector2(216, 74); party_box.add_child(p); var hb := UiKit.hbox(9); p.add_child(hb); var t := TextureRect.new(); t.texture = portrait(id); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.custom_minimum_size = Vector2(60, 60); t.clip_contents = true; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; hb.add_child(t)
		var v := UiKit.vbox(3); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_child(v); var nh := UiKit.hbox(6); v.add_child(nh); var ic := TextureRect.new(); ic.texture = load("res://assets/ui/i_el_%s.png" % DB.HEROES[id].el); ic.modulate = DB.EL[DB.HEROES[id].el].c; ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.custom_minimum_size = Vector2(18, 18); ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER; nh.add_child(ic); nh.add_child(UiKit.label(G.hero_name(id), 20, UiKit.TXT, "semi")); nh.add_child(UiKit.grow()); nh.add_child(UiKit.label(str(i + 1), 18, UiKit.DIM, "bold")); var b := UiKit.bar(Color(.45, .88, .5), 6); v.add_child(b); var cy := UiKit.bar(DB.EL[DB.HEROES[id].el].c, 4); v.add_child(cy); p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: Inp.tap("swap%d" % (i + 1))); _cards.append([p, b, cy, t])
func play_hud() -> void:
	hud.visible = true; party(); Game.inst.hero.swapped.connect(func(_i): _swapped()); G.changed.connect(func(w): if w == "party": party(); _swapped()); _swapped(); touch.visible = Inp.touch
	_touch_layout(); if not Inp.mode_changed.is_connected(_touch_layout): Inp.mode_changed.connect(_touch_layout)
func _touch_layout() -> void:
	var on := Inp.touch; for c in [d_ult, d_skill, d_heal]: c.visible = not on; c.queue_redraw()
	party_box.offset_left = -236 if on else -250; party_box.offset_top = -330 if on else -230; party_box.scale = Vector2.ONE * (.82 if on else 1.0); toasts.offset_top = -590 if on else -430; toasts.offset_bottom = toasts.offset_top + 200
	pin(chat_box, BOTL, Vector2(430, -230) if on else Vector2(34, -210), Vector2(460, 140))
	if on: pin(chat_in, Control.PRESET_CENTER_TOP, Vector2(-330, 24), Vector2(660, 54))
	else: pin(chat_in, BOTL, Vector2(34, -64), Vector2(460, 40))
func open_chat() -> void: chat_in.visible = true; chat_in.grab_focus(); Inp.blocked = true; Inp.capture(false)
## Android's back gesture behaves like Esc: closes a page or opens the pause menu.
func _notification(w: int) -> void:
	if w != NOTIFICATION_WM_GO_BACK_REQUEST: return
	if chat_in.visible: _chat_send("")
	elif Game.inst and Game.inst.ready_: Input.action_press("menu"); await get_tree().process_frame; await get_tree().process_frame; Input.action_release("menu")
	elif menus.visible: menus.close()
	else: get_tree().quit()
func _swapped() -> void: var id: String = Game.inst.hero.me.id; var c: Color = DB.EL[DB.HEROES[id].el].c; for d in [d_skill, touch.skill]: d.icon = load("res://assets/ui/i_el_%s.png" % DB.HEROES[id].el); d.col = c; d_ult.col = c; touch.ult.col = c; if _cards.size() != Game.inst.hero.team.size(): party()
func _process(dt: float) -> void:
	var g := Game.inst; if g == null or not g.ready_ or g.hero == null: return
	var h := g.hero; var m: Dictionary = h.me; hud.visible = not g.fac.mode and not g.cam.cine and not menus.visible and not dlg.visible; touch.visible = Inp.touch and hud.visible and not Inp.blocked
	hp.value = m.hp / m.mhp; hp_lag.value = lerpf(hp_lag.value, hp.value, 1.0 - exp(-3.0 * dt)) if hp_lag.value > hp.value else hp.value; hp_l.text = "%d / %d" % [int(m.hp), int(m.mhp)]; name_l.text = "%s   Sv.%d" % [G.hero_name(m.id), int(G.s.own[m.id].lv)]; shield_b.visible = h.shield > 0; shield_b.value = h.shield / m.mhp / .45; stam.value = h.stam / 100.0; stam.modulate.a = 0.0 if h.stam > 99 else 1.0; bars.low = 1.0 if hp.value < .28 and h.st != "dead" else 0.0
	(hp.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(.45, .88, .5) if hp.value > .3 else Color(1, .35, .25)
	for d in [d_skill, touch.skill]: d.cd = m.cd; d.cdmax = DB.HEROES[m.id].skill[8]
	for d in [d_ult, touch.ult]: d.ring = m.en / 100.0
	for i in 2: pips.get_child(i).color = Color(1, 1, 1, .9) if i < h.dodges else Color(1, 1, 1, .2)
	for i in mini(_cards.size(), h.team.size()): var k: Array = _cards[i]; var t: Dictionary = h.team[i]; k[1].value = t.hp / t.mhp; k[2].value = t.cyc / 100.0; k[0].position.x = lerpf(k[0].position.x, -18.0 if i == h.cur else 0.0, .2); k[3].modulate = Color(1, 1, 1) if t.hp > 0 else Color(.35, .3, .3); k[2].modulate = Color(1.6, 1.6, 1.6) if t.cyc >= 100 and fmod(Time.get_ticks_msec() * .004, 2) < 1 else Color.WHITE
	var hr: float = World.inst.hour; clock_l.text = "%02d:%02d   %s" % [int(hr), int(fmod(hr, 1.0) * 60), "Yağmurlu" if World.inst.rain > .4 else "Gece" if World.inst.night > .5 else "Açık"]
	_pt -= dt
	if _pt < 0:
		_pt = .25; if g.jobs.job == "": _tracker()
		fps_l.text = "%d FPS" % Engine.get_frames_per_second() if G.set_.get("fps_show", false) else ""
	var b: Enemy = g.boss if g.boss and is_instance_valid(g.boss) and g.boss.alive() and g.boss.global_position.distance_to(h.global_position) < 85 else null; boss_box.visible = b != null
	if b: boss_n.text = "%s   Sv.%d" % [b.d.n, b.lv]; boss_hp.value = lerpf(boss_hp.value, b.hp / b.mhp, .2); boss_po.value = clampf(b.poise / b.mpoise, 0, 1); boss_po.modulate = Color(.4, .8, 1) if b.broken() else Color.WHITE
	raid_b.visible = g.core.on; if g.core.on: raid_b.value = g.core.hp / g.core.mhp
	var v: Vehicle = h.vehicle; speed_l.visible = v != null; for d in [d_ult, d_skill, d_heal]: d.visible = v == null and not Inp.touch
	if v: speed_l.text = "%d km/s  " % int(absf(v.sp) * 3.6); stam.value = v.nitro / 100.0; stam.modulate.a = 1.0
	if not Inp.blocked: _keys(g)
	elif Input.is_action_just_pressed("menu") and not _just:
		if g.fac.mode: g.fac.close()
		elif chat_in.visible: _chat_send("")
		elif menus.visible: menus.close()
	_just = false
var _just := false
func _keys(g: Game) -> void:
	for a in ["map", "bag", "quest", "party", "gacha"]: if Inp.just(a): open(a); return
	if Inp.just("menu"): open("pause")
	elif Inp.just("build"): g.fac.toggle()
	elif Inp.just("chat"): open_chat()
	elif Inp.just("photo"): photo()
func photo() -> void:
	hud.visible = false; await get_tree().process_frame; await RenderingServer.frame_post_draw; var d := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) if not OS.has_feature("mobile") else "user://"; var p := d.path_join("anka_%d.png" % int(Time.get_unix_time_from_system())); get_viewport().get_texture().get_image().save_png(p); hud.visible = true; note("Fotoğraf kaydedildi: " + p); Sfx.play("photo")
func _tracker() -> void:
	var g := Game.inst; var q := g.story.track(); quest_box.visible = q.size() > 0 and not g.fac.mode
	if q.size(): quest_t.text = q[0]; quest_d.text = q[1]
	var mk = g.story.marker(); bars.marker = mk if not World.inst.ote_env else null; bars.mk = q[0] if q.size() else ""
func prompt(x: Variant) -> void: prompt_p.visible = x != null; if x != null: prompt_l.text = x.t
func toast(t: String, icon := "") -> void:
	if toasts == null or not hud.is_inside_tree(): return
	if toasts.get_child_count() > 4: var old := toasts.get_child(0); toasts.remove_child(old); old.queue_free()
	var p := UiKit.panel(Color(.03, .035, .045, .78), 6, 0, 8); p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; var h := UiKit.hbox(10); p.add_child(h); if icon != "": h.add_child(UiKit.label(icon, 22, UiKit.GOLD, "bold"))
	h.add_child(UiKit.label(t, 21, UiKit.TXT, "semi")); toasts.add_child(p); p.modulate.a = 0; var tw := p.create_tween(); tw.tween_property(p, "modulate:a", 1.0, .15); tw.tween_interval(3.4); tw.tween_property(p, "modulate:a", 0.0, .5); tw.tween_callback(p.queue_free)
func note(t: String) -> void: toast(t, "")
func callout(t: String, el := "isima") -> void:
	call_l.text = t; call_l.add_theme_color_override("font_color", DB.EL.get(el, DB.EL.isima).c.lightened(.35)); call_l.pivot_offset = call_l.size * .5; var tw := call_l.create_tween().set_parallel(); call_l.modulate.a = 1; call_l.scale = Vector2(1.3, 1.3); tw.tween_property(call_l, "scale", Vector2.ONE, .18).set_ease(Tween.EASE_OUT); tw.chain().tween_property(call_l, "modulate:a", 0.0, .5).set_delay(1.3)
func region(a: String, b: String) -> void: if reg_a.text == a: return; reg_a.text = a; reg_b.text = b; var tw := reg_box.create_tween(); tw.tween_property(reg_box, "modulate:a", 1.0, .6); tw.tween_interval(2.2); tw.tween_property(reg_box, "modulate:a", 0.0, .8)
func combo(n: int) -> void:
	combo_l.visible = n > 2; combo_l.text = str(n); if n > 2: combo_l.scale = Vector2(1.25, 1.25); combo_l.create_tween().tween_property(combo_l, "scale", Vector2.ONE, .12)
func damaged(_a: float) -> void: bars.hurt = 1.0; Fx.pulse("hurt", .8)
func on_kill(e: Enemy) -> void: if e.boss: callout(e.d.n + " YENİLDİ", "isima"); Sfx.play("quest")
func boss_intro(e: Enemy) -> void: boss_hp.value = 0; region(e.d.n, "TEHLİKE")
func ult_show(id: String, n: String) -> void: # diagonal cut-in
	for c in ult_c.get_children(): c.queue_free()
	ult_c.visible = true; var c: Color = DB.EL[DB.HEROES[id].el].c; var vs := ult_c.get_viewport_rect().size; var pg := Polygon2D.new(); pg.color = Color(c.r * .25, c.g * .25, c.b * .25, .75); pg.polygon = PackedVector2Array([Vector2(-900, vs.y * .60), Vector2(vs.x * .62, vs.y * .60), Vector2(vs.x * .55, vs.y * .80), Vector2(-900, vs.y * .80)]); ult_c.add_child(pg); var ln := Polygon2D.new(); ln.color = c; ln.polygon = PackedVector2Array([Vector2(-900, vs.y * .795), Vector2(vs.x * .60, vs.y * .795), Vector2(vs.x * .597, vs.y * .805), Vector2(-900, vs.y * .805)]); ult_c.add_child(ln)
	var l := UiKit.shadow(UiKit.label(n, 68, Color(1, 1, 1), "head"), .6, 10); l.position = Vector2(vs.x * .06, vs.y * .665); ult_c.add_child(l); var s := UiKit.label("%s  ·  %s" % [G.hero_name(id).to_upper(), DB.HEROES[id].t.to_upper()], 26, c.lightened(.4), "head"); s.position = Vector2(vs.x * .062, vs.y * .625); ult_c.add_child(s)
	ult_c.position.x = -vs.x * .5; ult_c.modulate.a = 1; var tw := ult_c.create_tween().set_ignore_time_scale(true); tw.tween_property(ult_c, "position:x", 0.0, .18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_interval(.75); tw.tween_property(ult_c, "modulate:a", 0.0, .2); tw.tween_callback(func(): ult_c.visible = false)
var _bub: Label3D
func bubble(n: Node3D, t: String) -> void:
	if _bub and is_instance_valid(_bub): _bub.queue_free()
	_bub = Label3D.new(); _bub.text = t; _bub.font = UiKit.font("semi"); _bub.font_size = 40; _bub.width = 520; _bub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _bub.outline_size = 14; _bub.pixel_size = .0036; _bub.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _bub.position.y = 2.25; n.add_child(_bub); var tw := _bub.create_tween(); tw.tween_interval(4.6); tw.tween_property(_bub, "modulate:a", 0.0, .4); tw.tween_callback(_bub.queue_free)

# ---------------------------------------------------------------- chat, fades, loading
func chat_add(who: String, t: String) -> void:
	if chat_box.get_child_count() > 5: chat_box.get_child(0).queue_free()
	var l := UiKit.shadow(UiKit.label(("%s: %s" % [who, t]) if who != "" else "— %s —" % t, 20, UiKit.TXT if who != "" else UiKit.DIM)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 460; chat_box.add_child(l); var tw := l.create_tween(); tw.tween_interval(12); tw.tween_property(l, "modulate:a", 0.0, .8); tw.tween_callback(l.queue_free)
func _chat_send(t: String) -> void:
	chat_in.visible = false; chat_in.text = ""; Inp.blocked = false; Inp.capture(true); _just = true; var em := {"/dans": "dance_body_roll", "/selam": "greeting", "/otur": "sit_ground_idle", "/alkış": "clapping", "/şarkı": "singing", "/şınav": "pushup"}
	if em.has(t):
		var h := Game.inst.hero; if h.st == "move": h.vis.show_weapon(false); h.st = "emote"; h.t = 0; h.dur = 12.0; h.ev.clear(); h.vis.show_weapon(false); h.vis.play(em[t], .25)
	elif t != "": Net.say(t)
func fade(cb: Callable) -> void: var tw := create_tween().set_ignore_time_scale(true); tw.tween_property(fade_r, "color:a", 1.0, .3); tw.tween_callback(cb); tw.tween_interval(.35); tw.tween_property(fade_r, "color:a", 0.0, .45)
func fade_text(t: String, d: float) -> void: var l := UiKit.label(t, 70, UiKit.RED, "title"); l.horizontal_alignment = 1; l.vertical_alignment = 1; root.add_child(UiKit.full(l)); l.modulate.a = 0; var tw := l.create_tween(); tw.tween_property(l, "modulate:a", 1.0, .5); tw.tween_interval(d - 1.0); tw.tween_property(l, "modulate:a", 0.0, .5); tw.tween_callback(l.queue_free)
func _bgimg(p: String) -> TextureRect:
	var t := TextureRect.new(); if ResourceLoader.exists(p): t.texture = load(p)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t
func _load() -> void:
	load_c = Control.new(); root.add_child(UiKit.full(load_c)); load_c.visible = false; var bg := ColorRect.new(); bg.color = Color(.02, .025, .032); load_c.add_child(UiKit.full(bg)); load_c.add_child(UiKit.full(_bgimg("res://assets/ui/load.webp"))); var gr := TextureRect.new(); var g := GradientTexture2D.new(); var gg := Gradient.new(); gg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, .9)]); g.gradient = gg; g.fill_from = Vector2(0, .5); g.fill_to = Vector2(0, 1); gr.texture = g; gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; load_c.add_child(UiKit.full(gr))
	var v := UiKit.vbox(12); load_c.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); v.offset_left = 90; v.offset_right = -90; v.offset_top = -170; load_l = UiKit.label("", 22, UiKit.DIM, "semi"); var tip := UiKit.label("", 27, UiKit.TXT); tip.name = "tip"; v.add_child(tip); v.add_child(load_l); load_b = UiKit.bar(UiKit.GOLD, 6, Color(1, 1, 1, .12)); v.add_child(load_b)
func loading(on: bool) -> void:
	if on:
		load_c.find_child("tip", true, false).text = TIPS.pick_random() if load_c.find_child("tip", true, false) else ""; load_c.visible = true; load_c.modulate.a = 1; if title_c: title_c.queue_free(); title_c = null
	else: var tw := create_tween(); tw.tween_property(load_c, "modulate:a", 0.0, .8); tw.tween_callback(func(): load_c.visible = false)
func load_p(p: float, w: String) -> void: load_b.value = p; load_l.text = "%s…  %%%d" % [w, int(p * 100)]

# ---------------------------------------------------------------- title and character creation
func title() -> void:
	Sfx.music("tema"); title_c = Control.new(); root.add_child(UiKit.full(title_c)); root.move_child(title_c, load_c.get_index()); var bg := _bgimg("res://assets/ui/title.webp"); title_c.add_child(UiKit.full(bg)); var gr := TextureRect.new(); var g := GradientTexture2D.new(); var gg := Gradient.new(); gg.colors = PackedColorArray([Color(.01, .012, .02, .88), Color(.01, .012, .02, 0)]); g.gradient = gg; g.fill_to = Vector2(.75, 0); gr.texture = g; gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; title_c.add_child(UiKit.full(gr))
	var v := UiKit.vbox(14); title_c.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); v.offset_left = 120; v.offset_right = 760; v.offset_top = 150; v.offset_bottom = -90; var a := UiKit.label("ANKA", 150, Color(1, .93, .84), "title"); a.add_theme_constant_override("line_spacing", -30); v.add_child(a); var b := UiKit.label("P R O T O K O L Ü", 46, UiKit.GOLD, "head"); v.add_child(b); v.add_child(UiKit.label("Şehir yanmayı hatırlıyor. Sen de hatırlayacaksın.", 26, Color(.85, .87, .9, .85))); v.add_child(UiKit.grow())
	if G.s.created: v.add_child(UiKit.button("DEVAM ET  ·  %s  Sv.%d" % [G.s.name, int(G.s.lv)], func(): Game.inst.start(), 30, "gold", 460))
	v.add_child(UiKit.button("YENİ OYUN" if G.s.created else "BAŞLA", func(): creator(), 28 if G.s.created else 32, "norm" if G.s.created else "gold", 460)); v.add_child(UiKit.button("AYARLAR", func(): open("settings"), 24, "norm", 460)); if not OS.has_feature("mobile"): v.add_child(UiKit.button("ÇIKIŞ", func(): get_tree().quit(), 24, "norm", 460))
	for c in v.get_children(): c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if c is Button else Control.SIZE_FILL
	var ver := UiKit.label("Sürüm %s" % ProjectSettings.get_setting("application/config/version"), 18, UiKit.DIM); title_c.add_child(pin(ver, BOTR, Vector2(-150, -44)))
func creator() -> void:
	var ov := ColorRect.new(); ov.color = Color(.01, .013, .02, .82); title_c.add_child(UiKit.full(ov)); var c := CenterContainer.new(); ov.add_child(UiKit.full(c)); var p := UiKit.panel(UiKit.BG, 10, 1, 34); c.add_child(p); var v := UiKit.vbox(18); p.add_child(v); v.add_child(UiKit.label("Kimsin?", 48, UiKit.TXT, "title")); if G.s.created: v.add_child(UiKit.label("Dikkat: yeni oyun mevcut kaydın üzerine yazar.", 22, UiKit.RED))
	var h := UiKit.hbox(18); v.add_child(h); var pick := {"m": false}; var bs := []
	for i in 2:
		var b := Button.new(); b.custom_minimum_size = Vector2(230, 300); b.focus_mode = Control.FOCUS_NONE; var t := TextureRect.new(); var pp := "res://assets/ui/art_%s.webp" % ["deniz_f", "deniz_m"][i]; if ResourceLoader.exists(pp): t.texture = load(pp)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(UiKit.full(t)); t.offset_left = 6; t.offset_top = 6; t.offset_right = -6; t.offset_bottom = -6; h.add_child(b); bs.append(b)
		b.pressed.connect(func(): pick.m = i == 1; for k in 2: for s in ["normal", "hover", "pressed"]: bs[k].add_theme_stylebox_override(s, UiKit.box(UiKit.BG2, 6, 3 if k == i else 1, UiKit.GOLD if k == i else UiKit.LINE)); Sfx.play("ui_click"))
	bs[0].pressed.emit(); var le := LineEdit.new(); le.text = "Deniz"; le.max_length = 16; le.placeholder_text = "Adın"; le.add_theme_font_override("font", UiKit.font("semi")); le.add_theme_font_size_override("font_size", 30); le.add_theme_stylebox_override("normal", UiKit.box(UiKit.BG2, 6, 1)); v.add_child(le); var hb := UiKit.hbox(14); v.add_child(hb); hb.add_child(UiKit.button("Geri", func(): ov.queue_free(), 24)); hb.add_child(UiKit.grow()); hb.add_child(UiKit.button("Hatırlamaya başla", func(): var n := Net.clean(le.text, 16); G.s = G.fresh(); G.s.name = n if n != "" else "Deniz"; G.s.male = pick.m; G.s.created = true; G.save(); Game.inst.start(), 26, "gold"))

# ---------------------------------------------------------------- dialogue
func _dialog() -> void:
	dlg = Control.new(); root.add_child(UiKit.full(dlg)); dlg.visible = false; dlg.mouse_filter = Control.MOUSE_FILTER_STOP
	for top in [true, false]:
		var r := ColorRect.new(); r.color = Color.BLACK; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; dlg.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top: r.offset_bottom = 78
		else: r.offset_top = -78
	var gr := TextureRect.new(); var g := GradientTexture2D.new(); var gg := Gradient.new(); gg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, .78)]); g.gradient = gg; g.fill_to = Vector2(0, 1); gr.texture = g; gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; gr.mouse_filter = Control.MOUSE_FILTER_IGNORE; dlg.add_child(gr); gr.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); gr.offset_top = -380; gr.offset_bottom = -78
	var v := UiKit.vbox(8); dlg.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); v.offset_left = 380; v.offset_right = -380; v.offset_top = -282; v.offset_bottom = -92; dlg_n = UiKit.shadow(UiKit.label("", 34, UiKit.GOLD, "head")); v.add_child(dlg_n); dlg_t = UiKit.rich("", 30); dlg_t.custom_minimum_size.y = 96; dlg_t.add_theme_constant_override("outline_size", 6); dlg_t.add_theme_color_override("font_outline_color", Color(0, 0, 0, .7)); v.add_child(dlg_t); dlg_next = UiKit.label("▼", 24, UiKit.GOLD, "bold"); dlg_next.size_flags_horizontal = Control.SIZE_SHRINK_END; v.add_child(dlg_next)
	dlg_ch = UiKit.vbox(10); dlg.add_child(dlg_ch); dlg_ch.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); dlg_ch.offset_left = -640; dlg_ch.offset_right = -120; dlg_ch.offset_top = -60; dlg_ch.alignment = BoxContainer.ALIGNMENT_END; dlg_ch.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sk := UiKit.button("Atla  »", func(): _skip = true; advance.emit(-1), 22, "ghost"); dlg.add_child(sk); sk.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); sk.offset_left = -170; sk.offset_right = -40; sk.offset_top = 92; dlg.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == 1: _adv())
var _skip := false; var _typing := false
func _adv() -> void:
	if _typing: _typing = false
	elif dlg_ch.get_child_count() == 0: advance.emit(-1)
func _unhandled_input(e: InputEvent) -> void:
	if dlg.visible and e.is_pressed() and not e.is_echo() and (e.is_action("interact") or e.is_action("jump") or e is InputEventKey and e.physical_keycode == KEY_ENTER): _adv()
	if Game.inst and Game.inst.fac and Game.inst.fac.mode: _build_input(e)
func say(who: String, t: String, ch := []) -> int: # types a line, returns the chosen option
	dlg_n.text = who; dlg_t.text = t; dlg_t.visible_ratio = 0; dlg_next.visible = false; _typing = true; var n := maxi(1, t.length()); var k := 0.0
	for c in dlg_ch.get_children(): dlg_ch.remove_child(c); c.queue_free()
	while _typing and k < n and not _skip:
		k += get_process_delta_time() * 52.0; dlg_t.visible_ratio = k / n; if int(k) % 3 == 0 and who != "": Sfx.play("type", -26.0)
		await get_tree().process_frame
	_typing = false; dlg_t.visible_ratio = 1; dlg_next.visible = ch.is_empty()
	if ch.size():
		_skip = false; for i in ch.size(): var b := UiKit.button(ch[i], func(): advance.emit(i), 26, "norm", 500); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; dlg_ch.add_child(b)
		if Inp.bot: return randi() % ch.size()
		var r: int = await advance; while r < 0: r = await advance
		for c in dlg_ch.get_children(): dlg_ch.remove_child(c); c.queue_free()
		return r
	if _skip: return -1
	if Inp.bot: await get_tree().process_frame; return -1
	await advance; return -1
func dlg_open(on: bool) -> void:
	dlg.visible = on; _skip = false
	if on: Inp.blocked = true; Inp.capture(false)
	else: Inp.blocked = false; Inp.capture(true)

# ---------------------------------------------------------------- build palette
func _build_ui() -> void:
	build_c = Control.new(); build_c.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(UiKit.full(build_c)); build_c.visible = false; var p := UiKit.panel(UiKit.BG, 10, 1, 12); build_c.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); p.offset_left = 40; p.offset_right = -40; p.offset_top = -178; p.offset_bottom = -22; var v := UiKit.vbox(8); p.add_child(v); build_l = UiKit.label("", 21, UiKit.TXT); v.add_child(build_l); var sc := ScrollContainer.new(); sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.custom_minimum_size.y = 104; v.add_child(sc); var h := UiKit.hbox(8); sc.add_child(h)
	for k in DB.MACH:
		var c: Array = []; for it in DB.MACH[k].cost: c.append("%s %d" % [DB.ITEMS[it].n, DB.MACH[k].cost[it]])
		var b := UiKit.button("%s\n%s" % [DB.MACH[k].n, ", ".join(c)], func(): Game.inst.fac.select(k); _bsel(k), 19); b.custom_minimum_size = Vector2(150, 76); h.add_child(b); b.set_meta("k", k)
	var t := UiKit.hbox(10); build_c.add_child(pin(t, TOPR, Vector2(-640, 34), Vector2(600, 50))); t.alignment = BoxContainer.ALIGNMENT_END; t.add_child(UiKit.button("Döndür (R)", func(): Game.inst.fac.rot = (Game.inst.fac.rot + 1) % 4, 22)); var dl := UiKit.button("Sök (Z)", func(): Game.inst.fac.del = not Game.inst.fac.del, 22); t.add_child(dl); t.add_child(UiKit.button("Bitir (B)", func(): Game.inst.fac.close(), 22, "gold"))
	var pw := UiKit.panel(UiKit.BG, 8, 1, 12); build_c.add_child(pin(pw, TOPL, Vector2(40, 34))); var pl := UiKit.rich("", 23, 330); pl.name = "pw"; pw.add_child(pl)
func _bsel(k: String) -> void: build_l.text = "%s — %s" % [DB.MACH[k].n, DB.MACH[k].d]
func build(on: bool) -> void:
	build_c.visible = on; hud.visible = not on
	if on: _bsel(Game.inst.fac.kind); build_hint("")
func build_hint(e: String) -> void:
	var f := Game.inst.fac; var l: RichTextLabel = build_c.find_child("pw", true, false); if l == null: return
	l.text = "[b]Elektrik[/b]  %d / %d kW\n%s%s" % [int(f.stats.dem), int(f.stats.sup), "[color=#ff8877]%s[/color]" % e if e != "" else "[color=#8fe39a]Yerleştirilebilir[/color]", "\n[color=#ffbb66]Sökme modu[/color]" if f.del else ""]
func _build_input(e: InputEvent) -> void:
	var f := Game.inst.fac
	if e is InputEventMouseMotion: f.ptr = e.position
	elif e is InputEventMouseButton:
		f.ptr = e.position
		if e.button_index == 1: f.press(e.pressed)
		elif e.button_index == 2 and e.pressed: f.remove(f.cur)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: f.zoom = maxf(12, f.zoom - 2)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: f.zoom = minf(48, f.zoom + 2)
	elif e.is_action_pressed("rotate"): f.rot = (f.rot + 1) % 4
	elif e.is_action_pressed("drop"): f.del = not f.del
	elif e.is_action_pressed("build"): f.close(); _just = true

# ---------------------------------------------------------------- menus
func open(what: String) -> void: menus.open(what)
func machine(m: Dictionary) -> void: menus.machine(m)
