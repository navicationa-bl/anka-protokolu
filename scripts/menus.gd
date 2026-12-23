class_name Menus extends Control
## Full-screen menus of the Ash Age: companions, bag, map, missions, call, co-op, settings.
const TABS := [["party", "Yoldaşlar", "team"], ["bag", "Çanta", "bag"], ["map", "Harita", "map"], ["quest", "Hikâye", "quest"], ["gacha", "Çağrı", "star"], ["online", "Birlikte", "globe"], ["settings", "Ayarlar", "gear"]]
var ui: Ui; var body: Control; var head: Control; var tabs: HBoxContainer; var purse: HBoxContainer; var cur := ""; var sel := ""; var rcp := {}; var tab := "ozet"; var back: ColorRect; var stage: SubViewport; var mv: CharVisual; var turn := .3; var _shown := ""; var info: RichTextLabel; var pcam: Camera3D; var view_c: SubViewportContainer; var _lv := ""; var _fit := ""
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP; back = ColorRect.new(); add_child(UiKit.full(back)); var m := ShaderMaterial.new(); m.shader = load("res://shaders/menu_bg.gdshader"); back.material = m; back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view_c = SubViewportContainer.new(); view_c.stretch = true; add_child(UiKit.full(view_c)); view_c.visible = false; view_c.gui_input.connect(func(e): if e is InputEventMouseMotion and e.button_mask & 1: turn += e.relative.x * .008)
	body = Control.new(); body.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(UiKit.full(body)); body.offset_left = 80; body.offset_right = -80; body.offset_top = 112; body.offset_bottom = -50
	head = Control.new(); head.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(head); head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); head.offset_bottom = 92; head.draw.connect(func(): head.draw_rect(Rect2(0, 0, head.size.x, 84), Color(.02, .018, .026, .72)); head.draw_line(Vector2(0, 84), Vector2(head.size.x, 84), Color(1, .86, .66, .22), 1.4)); tabs = UiKit.hbox(2); head.add_child(tabs); tabs.position = Vector2(80, 14)
	for t in TABS: var b := UiKit.button(t[1], func(): open(t[0]), 25, "tab"); b.set_meta("t", t[0]); b.custom_minimum_size.y = 56; tabs.add_child(b)
	purse = UiKit.hbox(20); head.add_child(purse); purse.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); purse.offset_left = -560; purse.offset_right = -36; purse.alignment = BoxContainer.ALIGNMENT_END
func open(w: String) -> void:
	var g := Game.inst; if g.hero and (g.hero.st in ["ult", "dead", "zip"] or ui.scene): return
	if not visible: Sfx.play("open"); modulate.a = 0.0; create_tween().set_ignore_time_scale(true).tween_property(self, "modulate:a", 1.0, .16)
	cur = w; visible = true; if g.ready_: Inp.blocked = true; ui.hud.visible = false
	Inp.capture(false); if w == "online": Net.scan(true)
	else: Net.scan(false)
	for c in body.get_children(): body.remove_child(c); c.queue_free()
	view_c.visible = w == "party"; if w != "party" and stage: stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tabs.visible = g.ready_; for b in tabs.get_children(): var on: bool = b.get_meta("t") == w; b.add_theme_color_override("font_color", UiKit.GOLD if on else UiKit.DIM); b.add_theme_stylebox_override("normal", _und(on))
	_purse(); call("_" + w)
func _und(on: bool) -> StyleBoxFlat: var s := UiKit.box(Color(1, .74, .38, .07 if on else 0.0), 0, 0, UiKit.GOLD, 10); s.content_margin_left = 20; s.content_margin_right = 20; s.border_width_bottom = 3 if on else 0; return s
func close() -> void:
	visible = false; Net.scan(false); cur = ""; if stage: stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var g := Game.inst; if g.ready_: Inp.blocked = false; ui.hud.visible = true; Inp.capture(true); G.save_settings()
	Sfx.play("close")
func machine(m: Dictionary) -> void: rcp = m; open("machine")
func _purse() -> void:
	for c in purse.get_children(): purse.remove_child(c); c.queue_free()
	if Game.inst.ready_: for k in ["anka_isigi", "kredi"]: purse.add_child(UiKit.label("%s  %s" % [DB.ITEMS[k].i, UiKit.fmt(G.count(k))], 25, UiKit.RAR[DB.ITEMS[k].r].lerp(UiKit.TXT, .4), "semi"))
	purse.add_child(ui._icon_btn("menu", func(): open("pause")) if cur != "pause" and Game.inst.ready_ else UiKit.spacer()); purse.add_child(UiKit.button("✕", close, 24, "ghost", 54))
	for c in purse.get_children():
		if c is Button: c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; c.custom_minimum_size = Vector2(54, 54)
func _h(t: String, s := 46) -> Label: return UiKit.label(t, s, UiKit.TXT, "title")
func _sub(t: String) -> Label: return UiKit.label(t.to_upper(), 19, UiKit.GOLD, "semi")
func _line() -> Control: var c := ColorRect.new(); c.color = UiKit.LINE; c.custom_minimum_size.y = 1; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
func _plate(p := 16, a := .55) -> PanelContainer: return UiKit.panel(Color(.03, .026, .038, a), 2, 1, p)
func _left(b: Control) -> Control: b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; return b
func _side(l: float, r: float) -> VBoxContainer: # column between two anchors of the page
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body.add_child(UiKit.full(s)); s.anchor_left = l; s.anchor_right = r; var v := UiKit.vbox(12); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.add_child(v); return v

# ---------------------------------------------------------------- companions
func _stage() -> void:
	if stage == null:
		stage = SubViewport.new(); stage.own_world_3d = true; stage.transparent_bg = true; stage.msaa_3d = Viewport.MSAA_4X; view_c.add_child(stage); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.62, .56, .72); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; we.environment = e; stage.add_child(we)
		pcam = Camera3D.new(); pcam.fov = 24; stage.add_child(pcam)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS; if _shown == sel: return
	_shown = sel; if mv: mv.queue_free()
	for l in stage.find_children("*", "Light3D", false, false): l.queue_free()
	var c: Color = DB.EL[DB.HEROES[sel].el].c
	for l in [[Vector3(-28, 32, 0), Color(1, .95, .9), 1.15], [Vector3(-18, 215, 0), c, 1.5], [Vector3(-10, 140, 0), Color(.6, .65, 1), .5]]: var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_color = l[1]; d.light_energy = l[2]; d.shadow_enabled = l[0].y < 40.0; stage.add_child(d)
	mv = CharVisual.new(); stage.add_child(mv); mv.setup(sel); mv.equip(DB.HEROES[sel].w); mv.show_weapon(false); mv.play(DB.HEROES[sel].idle, 0.0); turn = .22; mv.rotation.y = turn
	pcam.position = Vector3(.10, 1.02, 5.0); pcam.look_at_from_position(pcam.position, Vector3(.10, .93, 0))
func _process(dt: float) -> void:
	if not visible or mv == null or not is_instance_valid(mv) or cur != "party": return
	mv.rotation.y = lerp_angle(mv.rotation.y, turn, 1.0 - exp(-10.0 * dt))
	var ex := maxf(mv.bone_pos("Head").y + (.52 if _shown == "leyl" else .36) - 1.78, 0.0); var pz := Vector3(.10, 1.02 + ex * .62, 5.0 + ex * 2.2); pcam.position = pz if _fit != _shown else pcam.position.lerp(pz, 1.0 - exp(-3.0 * dt)); _fit = _shown # tall or floating heroes stay in frame
func _party() -> void:
	if sel == "" or not DB.HEROES.has(sel): sel = Game.inst.hero.me.id
	_stage(); var H: Dictionary = DB.HEROES[sel]; var E: Dictionary = DB.EL[H.el]; (back.material as ShaderMaterial).set_shader_parameter("col", E.c)
	var strip := UiKit.vbox(8); body.add_child(strip); strip.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); strip.offset_right = 270
	for id in DB.HEROES:
		var own := G.own(id); var b := UiKit.button("", func(): sel = id; open("party"), 20, "ghost"); b.custom_minimum_size = Vector2(262, 84); strip.add_child(b); var on: bool = id == sel; var sb := UiKit.box(Color(DB.EL[DB.HEROES[id].el].c, .20) if on else Color(.03, .026, .038, .55), 2, 1, UiKit.GOLD if on else UiKit.LINE, 0); b.add_theme_stylebox_override("normal", sb)
		var f := ui.pic(ui.face(id)); f.position = Vector2(4, 4); f.size = Vector2(76, 76); f.modulate = Color.WHITE if own else Color(.05, .05, .07); b.add_child(f); var n := UiKit.label(G.hero_name(id) if own else "???", 26, UiKit.TXT if own else UiKit.DIM, "title"); n.position = Vector2(94, 10); b.add_child(n); var s := UiKit.label(("Sv.%d" % int(G.s.own[id].lv) + ("   ◆ ekipte" if id in G.s.party else "")) if own else "henüz yolda değil", 19, UiKit.GOLD if id in G.s.party else UiKit.DIM); s.position = Vector2(94, 46); b.add_child(s)
	var v := _side(.60, 1.0); v.add_child(UiKit.label("%s    %s" % ["★".repeat(H.star), H.t], 24, E.c.lerp(Color.WHITE, .4), "semi")); v.add_child(_h(G.hero_name(sel) if G.own(sel) else H.n, 78)); v.add_child(UiKit.label("%s   ·   %d yaşında   ·   %s   ·   %s" % [H.race, H.age, E.n, H.role], 23, UiKit.DIM, "semi"))
	if not G.own(sel): v.add_child(_line()); v.add_child(UiKit.rich(H.bio, 25)); v.add_child(UiKit.label("Hikâyede yola katılır.", 24, UiKit.GOLD)); return
	var tb := UiKit.hbox(6); v.add_child(tb); for t in [["ozet", "Özet"], ["savas", "Savaş"], ["ekipman", "Ekipman"], ["gecmis", "Geçmiş"]]: tb.add_child(UiKit.button(t[1], func(): tab = t[0]; open("party"), 23, "gold" if tab == t[0] else "ghost"))
	v.add_child(_line()); call("_p_" + tab, v, H, E)
func _p_ozet(v: VBoxContainer, _H: Dictionary, _E: Dictionary) -> void:
	var o: Dictionary = G.s.own[sel]; var s := G.stats(sel); var g := UiKit.grid(3, 10); v.add_child(g)
	for x in [["Güç", UiKit.fmt(G.power(sel))], ["Can", UiKit.fmt(int(s.hp))], ["Saldırı", UiKit.fmt(int(s.atk))], ["Savunma", str(int(s.def))], ["Kritik", "%%%d" % int(s.crit * 100)], ["Kritik hasar", "%%%d" % int(s.cd * 100)]]: var p := _plate(12); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(p); var q := UiKit.vbox(-2); p.add_child(q); q.add_child(UiKit.label(x[0], 18, UiKit.DIM)); q.add_child(UiKit.label(x[1], 32, UiKit.TXT, "bold"))
	v.add_child(UiKit.label("Seviye %d      %d / %d" % [int(o.lv), int(o.xp), G.need(int(o.lv))], 22, UiKit.TXT, "semi")); var xb := UiKit.bar(UiKit.GOLD, 5, Color(1, 1, 1, .1)); xb.value = float(o.xp) / G.need(int(o.lv)); v.add_child(xb)
	_up(v, "Yarım Kalmış Mektup oku", "Deneyim +%d" % (G.BOOK), {"xp_kitap": 1}, int(o.lv) < 60, func(): G.hero_xp(sel, G.BOOK)); _up(v, "Silahı bile", "Silah %d → %d   ·   saldırı +%%6" % [int(o.wlv), int(o.wlv) + 1], G.up_cost(sel, "w"), int(o.wlv) < 20, func(): o.wlv += 1)
	_up(v, "Yeteneği derinleştir", "Yetenek %d → %d   ·   hasar +%%7" % [int(o.sk), int(o.sk) + 1], G.up_cost(sel, "sk"), int(o.sk) < 10, func(): o.sk += 1); v.add_child(UiKit.label("Bağ %d / 6   ·   çağrıda tekrar gelen yoldaş hasarı %%5 artırır" % int(o.dup), 20, UiKit.DIM))
	v.add_child(_sub("Ekip")); var ph := UiKit.hbox(8); v.add_child(ph)
	if sel in G.s.party: if G.s.party.size() > 1 and sel != "lal": ph.add_child(UiKit.button("Ekipten çıkar", func(): if _calm(): G.s.party.erase(sel); G.touch_("party"); open("party"), 22))
	for i in range(1, 4):
		if i > G.s.party.size() or sel == "lal": continue
		if i < G.s.party.size() and G.s.party[i] == sel: continue
		ph.add_child(UiKit.button("%d. sıra%s" % [i + 1, "   (%s)" % G.hero_name(G.s.party[i]) if i < G.s.party.size() else ""], func():
			if not _calm(): return
			var at: int = G.s.party.find(sel)
			if i < G.s.party.size():
				if at >= 0: G.s.party[at] = G.s.party[i]
				G.s.party[i] = sel
			elif at < 0: G.s.party.append(sel)
			G.touch_("party"); open("party")
		, 22))
func _calm() -> bool:
	if Game.inst.hero.in_combat > 0.0: ui.note("Dövüşte ekip değişmez"); return false
	return true
func _up(v: Control, n: String, d: String, cost: Dictionary, can: bool, cb: Callable) -> void:
	var p := _plate(12); v.add_child(p); var h := UiKit.hbox(12); p.add_child(h); var l := UiKit.vbox(0); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); l.add_child(UiKit.label(n, 24, UiKit.TXT, "semi")); l.add_child(UiKit.label(d, 20, UiKit.DIM)); var c := []; for k in cost: c.append("[color=#%s]%s %s/%d[/color]" % [("9fe0a2" if G.has(k, cost[k]) else "ff8a6a"), DB.ITEMS[k].i, UiKit.fmt(G.count(k)), cost[k]])
	var r := UiKit.rich("  ".join(c), 21, 170); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(r); var b := UiKit.button("Yükselt" if can else "Tamam", func():
		if G.pay(cost): cb.call(); Sfx.play("levelup"); G.touch_("heroes"); open("party")
		else: ui.note("Malzeme yetersiz"); Sfx.play("ui_bad")
	, 21, "gold"); b.disabled = not can; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
func _p_savas(v: VBoxContainer, H: Dictionary, E: Dictionary) -> void:
	for x in [["Tutku", H.mech, H.tip], ["Basılı tut", H.hold, H.holdd], ["Yetenek   %d sn" % int(H.cd), H.skill, H.skilld], ["Nihai   100 enerji", H.ult, H.ultd]]: var p := _plate(16); v.add_child(p); var q := UiKit.vbox(2); p.add_child(q); q.add_child(UiKit.label(x[0], 19, E.c.lerp(Color.WHITE, .35), "semi")); q.add_child(UiKit.label(x[1], 30, UiKit.TXT, "title")); q.add_child(UiKit.rich("[color=#d8d0c6]%s[/color]" % x[2], 23, 600))
	v.add_child(UiKit.rich("[color=#9a938c]Düşman parladığı anda kaçarsan zaman yavaşlar. Parladığı anda yoldaş değiştirirsen gelen kişi saldırıyı karşılar. Portre [b]ZİNCİR[/b] yazınca değiştir: gelen yoldaş özel girişle dalar.[/color]", 21, 600))
func _p_ekipman(v: VBoxContainer, _H: Dictionary, _E: Dictionary) -> void:
	var o: Dictionary = G.s.own[sel]; var cnt := {}
	for sl in DB.SLOTS:
		var it: Dictionary = {}; for q in G.s.gear: if o.gear.has(sl) and int(o.gear[sl]) == int(q.id): it = q
		if it.size(): cnt[it.set] = int(cnt.get(it.set, 0)) + 1
		var b := UiKit.button("", func(): _pick(sl), 22, "ghost"); b.custom_minimum_size.y = 82; v.add_child(b); var c: Color = UiKit.RAR[int(it.r)] if it.size() else UiKit.DIM; var a := UiKit.label(sl, 20, UiKit.DIM); a.position = Vector2(20, 10); b.add_child(a); var n := UiKit.label("%s %s   %s" % [it.set, sl, "★".repeat(int(it.r))] if it.size() else "boş", 26, c.lerp(Color.WHITE, .25), "semi"); n.position = Vector2(20, 36); b.add_child(n); if it.size(): var t := UiKit.label(_st(it), 24, UiKit.TXT, "semi"); t.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); t.offset_left = -210; t.offset_right = -20; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.add_child(t)
	v.add_child(_sub("Takım etkileri")); for k in DB.SETS: var n: int = cnt.get(k, 0); v.add_child(UiKit.label("%s   %d/4   ·   2 parça: %s +%%12   ·   4 parça: hasar +%%18" % [k, n, DB.SETS[k][0]], 21, UiKit.TXT if n >= 2 else UiKit.DIM))
	v.add_child(UiKit.button("En iyisini kuşan", func():
		for sl in DB.SLOTS:
			var bi: Dictionary = {}; for q in G.s.gear: if q.slot == sl and (bi.is_empty() or q.val * (1.5 if q.st == "atk" else 2.2 if q.st == "crit" else 1.0) > bi.val * (1.5 if bi.st == "atk" else 2.2 if bi.st == "crit" else 1.0)) and _who(q, sl) in ["", sel]: bi = q
			if bi.size(): o.gear[sl] = bi.id
		G.touch_("gear"); Sfx.play("equip"); open("party")
	, 23, "gold"))
func _p_gecmis(v: VBoxContainer, H: Dictionary, _E: Dictionary) -> void:
	v.add_child(UiKit.rich(H.bio, 26, 600)); v.add_child(_sub("Kişisel hikâye")); var st := Game.inst.story; for k in Quests.SIDE:
		if Quests.SIDE[k].who != sel: continue
		var d: Dictionary = Quests.SIDE[k]; var tx := "Tamamlandı" if st.done(k) else "Sürüyor" if G.s.side == k else "Kandilkale'de seninle konuşmak istiyor" if st.side_open(k) else "Hikâye ilerledikçe açılır"; v.add_child(UiKit.label(d.n, 34, UiKit.TXT, "title")); v.add_child(UiKit.label(tx, 23, UiKit.GREEN if st.done(k) else UiKit.GOLD if G.s.side == k or st.side_open(k) else UiKit.DIM))
func _who(it: Dictionary, sl: String) -> String:
	for k in G.s.own: if G.s.own[k].gear.has(sl) and int(G.s.own[k].gear[sl]) == int(it.id): return k
	return ""
func _st(it: Dictionary) -> String: return "%s +%%%.1f" % [{"atk": "Saldırı", "hp": "Can", "def": "Savunma", "crit": "Kritik"}[it.st], it.val * 100]
func _pick(sl: String) -> void:
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, .6); body.add_child(UiKit.full(dim)); var p := _plate(22, .97); p.custom_minimum_size = Vector2(700, 700); var cc := CenterContainer.new(); dim.add_child(UiKit.full(cc)); cc.add_child(p); var v := UiKit.vbox(12); p.add_child(v); var hh := UiKit.hbox(); v.add_child(hh); hh.add_child(_h(sl, 36)); hh.add_child(UiKit.grow()); hh.add_child(UiKit.button("✕", dim.queue_free, 22, "ghost")); var l := UiKit.vbox(6); v.add_child(UiKit.scroll(l)); var L: Array = G.s.gear.filter(func(q): return q.slot == sl); L.sort_custom(func(a, b): return a.val > b.val)
	if L.is_empty(): l.add_child(UiKit.label("Bu yuva için ekipman yok. Patronlardan, sandıklardan ve Öte'den düşer.", 22, UiKit.DIM))
	for it in L:
		var who := _who(it, sl); l.add_child(UiKit.button("%s   %s   %s%s" % ["★".repeat(int(it.r)), it.set, _st(it), "    ·  " + G.hero_name(who) if who != "" else ""], func():
			if who != "": G.s.own[who].gear.erase(sl)
			G.s.own[sel].gear[sl] = it.id; G.touch_("gear"); Sfx.play("equip"); open("party")
		, 22))

# ---------------------------------------------------------------- bag, depot, machine, shop
func _items(cb := Callable(), only := []) -> Control:
	var g := UiKit.grid(8, 14)
	for id in DB.ITEMS:
		if G.count(id) <= 0 or only.size() and id not in only: continue
		var s := Widgets.Slot.new(id, G.count(id), 96, cb.is_valid() and str(G.s.fac.get("out", "")) == id); var c := UiKit.vbox(4); g.add_child(c); c.add_child(s); var nl := UiKit.label(DB.ITEMS[id].n, 17, UiKit.DIM); nl.custom_minimum_size.x = 122; nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; nl.clip_text = true; nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; c.add_child(nl)
		s.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == 1:
				Sfx.play("ui_click")
				if cb.is_valid(): cb.call(id)
				elif info: info.text = "[font_size=38][b]%s[/b][/font_size]\n[color=#9a938c]Elinde %s tane[/color]\n\n%s" % [DB.ITEMS[id].n, UiKit.fmt(G.count(id)), USE.get(id, "Üretimde ve yükseltmelerde kullanılır.")]
		)
	return UiKit.scroll(g)
const USE := {"kredi": "Kandilkale'de her şeyin fiyatı mumla ölçülür. Işık parçası demek.", "anka_isigi": "Çağrıda kullanılır. Yalnızca oynayarak kazanılır.", "xp_kitap": "Mezar Ovası'ndan toplanmış, hiç ulaşmamış mektuplar. Okuyan yoldaş deneyim kazanır.", "yanki_tozu": "Susturulan yankıdan kalan. Silah bilemede kullanılır.", "cekirdek": "Bir yankının hatırladığı son şey. Yetenekleri derinleştirir.", "gumus_parca": "Muhafaza üniformalarından sökülmüş. Yetenek yükseltmesinde kullanılır.", "anka_tuyu": "Hâlâ sıcak. Saklamakta fayda var.", "ilac": "Köz ağrısını bir gece susturur. H ile içilir, canın %60'ını geri verir.", "cay": "Kekik ve biraz bal. H ile içilir, canın %40'ını geri verir.", "simit": "İçinde ne kadar un olduğunu sorma. H ile yenir, canın %25'ini geri verir.", "ekipman_kasa": "Ocak'taki Merkez Depo'da açılır.", "muhimmat": "Savunma taretlerini besler.", "pil": "Jeneratörleri bir dakika çalıştırır."}
func _bag() -> void:
	var l := UiKit.vbox(16); body.add_child(UiKit.full(l)); l.anchor_right = .66; l.add_child(_h("Çanta")); info = UiKit.rich("Bir eşyaya dokun.", 25, 480); l.add_child(_items()); var r := _side(.70, 1.0); var p := _plate(24); p.custom_minimum_size.y = 300; r.add_child(p); p.add_child(info); r.add_child(_sub("Ekipman   %d" % G.s.gear.size())); var L: Array = G.s.gear.duplicate(); L.sort_custom(func(a, b): return a.r * 10 + a.val > b.r * 10 + b.val)
	for it in L.slice(0, 40): r.add_child(UiKit.label("%s   %s %s   %s" % ["★".repeat(int(it.r)), it.set, it.slot, _st(it)], 21, UiKit.RAR[int(it.r)].lerp(Color.WHITE, .3)))
func _rtxt(r: Dictionary) -> String:
	var a := []; var b := []; for k in r["in"]: a.append("%d %s" % [int(r["in"][k]), DB.ITEMS[k].n])
	for k in r.out: b.append("%d %s" % [int(r.out[k]), DB.ITEMS[k].n])
	return " + ".join(a) + "   →   " + " + ".join(b)
func _depot() -> void:
	var v := UiKit.vbox(12); body.add_child(UiKit.full(v)); v.anchor_right = .60; var out: String = str(G.s.fac.get("out", "")); v.add_child(_h("Merkez Depo")); v.add_child(UiKit.label("Bant çıkışı: %s.  Bir malzemeye dokun, depodan çıkan bantlar onu taşısın." % (DB.ITEMS[out].n if DB.ITEMS.has(out) else "kapalı"), 22, UiKit.DIM)); v.add_child(_items(func(id): G.s.fac.out = "" if str(G.s.fac.get("out", "")) == id else id; open("depot"), ["demir_cevher", "kor_cevher", "akim_tasi", "kristal", "demir_kulce", "kor_kulce", "cam_lif", "celik_parca", "pil", "muhimmat"]))
	var fl: Dictionary = G.s.fac.get("flow", {}); var t := []; for k in fl: t.append("%s %d/dk" % [DB.ITEMS[k].n, int(fl[k])])
	v.add_child(UiKit.label("Üretim:  " + (",  ".join(t) if t.size() else "ölçülüyor"), 22, UiKit.GREEN)); var r := _side(.63, 1.0); r.add_child(_sub("El işi   ·   makinesiz, bir buçuk kat malzeme"))
	for mk in DB.RECIPES: for x in DB.RECIPES[mk]:
		var c := {}; for k in x["in"]: c[k] = ceili(x["in"][k] * 1.5)
		var b := UiKit.button(_rtxt({"in": c, "out": x.out}), func():
			if G.pay(c): for k in x.out: G.add(k, int(x.out[k])); Game.inst.stat("make_" + k, int(x.out[k]))
			else: ui.note("Malzeme yetersiz")
			open("depot")
		, 20); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; r.add_child(b)
	r.add_child(UiKit.button("Ekipman Kasası aç   (%d)" % G.count("ekipman_kasa"), func():
		if G.pay({"ekipman_kasa": 1}): G.new_gear(int(G.s.lv) + 2); Sfx.play("chest"); open("depot")
		else: ui.note("Kasa yok. Montaj Hücresi üretir.")
	, 23, "gold"))
func _machine() -> void:
	var m := rcp; var cc := CenterContainer.new(); body.add_child(UiKit.full(cc)); var p := _plate(30, .95); p.custom_minimum_size = Vector2(800, 0); cc.add_child(p); var v := UiKit.vbox(12); p.add_child(v); v.add_child(_h(DB.MACH[m.k].n, 42)); v.add_child(UiKit.label(DB.MACH[m.k].d, 23, UiKit.DIM)); v.add_child(UiKit.label("Güç %%%d     %s" % [int(m.pw * 100), m.s], 24, UiKit.GREEN if m.pw > .9 else UiKit.RED, "semi")); var L: Array = DB.RECIPES.get(m.k, [])
	for i in L.size():
		v.add_child(UiKit.button("%s      %d sn" % [_rtxt(L[i]), int(L[i].t)], func():
			for k in m.i: G.add(k, int(m.i[k]), false)
			m.i = {}; m.rc = i; m.run = false; m.t = 0.0; G.touch_("fac"); open("machine")
		, 23, "gold" if i == m.rc else "norm"))
	v.add_child(UiKit.label("Girdi:  %s\nÇıktı:  %s" % [_lst(m.i), _lst(m.o)], 23)); if m.k in ["generator", "turret"] or L.size(): v.add_child(UiKit.button("Depodan doldur", func(): _fill(m); open("machine"), 23))
	v.add_child(UiKit.button("Kapat", close, 23, "ghost"))
func _lst(d: Dictionary) -> String:
	var a := []; for k in d: a.append("%s ×%d" % [DB.ITEMS[k].n, int(d[k])])
	return ", ".join(a) if a.size() else "boş"
func _fill(m: Dictionary) -> void:
	var w := {"generator": ["pil", "kor_kulce"], "turret": ["muhimmat"]}.get(m.k, []) as Array; if DB.RECIPES.has(m.k): w = Game.inst.fac.recipe(m)["in"].keys()
	for k in w: for i in 12: if G.has(k) and Game.inst.fac.accept(m, k): G.add(k, -1, false)
func _shop() -> void:
	var v := UiKit.vbox(16); body.add_child(UiKit.full(v)); v.add_child(_h("Mum Pazarı")); v.add_child(UiKit.label("\"Para değil evlat, mum. Para ısıtmaz.\"", 25, UiKit.DIM)); var g := UiKit.grid(3, 14); v.add_child(UiKit.scroll(g))
	for x in [["simit", 1, 120], ["cay", 1, 300], ["ilac", 1, 900], ["xp_kitap", 1, 600], ["demir_kulce", 10, 500], ["celik_parca", 5, 900], ["devre", 3, 700], ["yanki_tozu", 3, 800], ["ekipman_kasa", 1, 6000]]:
		var p := _plate(16, .75); p.custom_minimum_size.x = 540; g.add_child(p); var h := UiKit.hbox(16); p.add_child(h); h.add_child(Widgets.Slot.new(x[0], x[1], 76)); var q := UiKit.vbox(0); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(q); q.add_child(UiKit.label(DB.ITEMS[x[0]].n, 25, UiKit.TXT, "semi")); q.add_child(UiKit.label("Elinde %d" % G.count(x[0]), 20, UiKit.DIM)); var b := UiKit.button("%s mum" % UiKit.fmt(x[2]), func():
			if G.pay({"kredi": x[2]}): G.add(x[0], x[1]); Sfx.play("coin"); open("shop")
			else: ui.note("Mum yetersiz"); Sfx.play("ui_bad")
		, 22, "gold", 150); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)

# ---------------------------------------------------------------- missions, map
func _quest() -> void:
	var st := Game.inst.story; var l := _side(0, .60); l.add_child(_h("Hikâye")); if st == null: return
	var q: Dictionary = st.quest("q"); if q.size(): l.add_child(_qc(q.ch, q.n, st.desc("q"), "q"))
	else: l.add_child(UiKit.label("Hikâye bitti. Kandilkale'nin geceleri sana emanet.", 25, UiKit.GOLD))
	var s: Dictionary = st.quest("s"); if s.size(): l.add_child(_qc("Yoldaş hikâyesi   ·   " + Quests.name_of(s.who), s.n, st.desc("s"), "s"))
	l.add_child(_sub("Yoldaşlar"))
	for k in Quests.SIDE:
		var d: Dictionary = Quests.SIDE[k]; if k == G.s.side: continue
		var dn: bool = st.done(k); var op: bool = st.side_open(k); var h := UiKit.hbox(14); l.add_child(h); var f := ui.pic(ui.face(d.who)); f.custom_minimum_size = Vector2(56, 56); f.modulate = Color.WHITE if dn or op else Color(.1, .1, .12); h.add_child(f); h.add_child(UiKit.label("%s   ·   %s" % [d.n if dn or op else "Kilitli", "tamamlandı" if dn else "%s seni bekliyor" % Quests.name_of(d.who) if op else "hikâye ilerledikçe açılır"], 24, UiKit.GREEN if dn else UiKit.TXT if op else UiKit.DIM)); if op and s.is_empty(): h.add_child(UiKit.grow()); h.add_child(UiKit.button("Başla", func(): st.start_side(k); open("quest"), 21, "gold"))
	var r := _side(.66, 1.0); r.add_child(_sub("Keşif")); var P: Dictionary = Game.inst.world.pts
	for x in [["Fener", G.s.lamps.size(), P.lamps.size()], ["Anka tüyü", G.s.feathers.size(), P.feathers.size()], ["Sandık", G.s.chests.size(), P.chests.size()], ["Bölüm", G.s.done.filter(func(i): return Quests.Q.has(i)).size(), Quests.Q.size()]]: var h := UiKit.hbox(14); r.add_child(h); var n := UiKit.label(x[0], 24); n.custom_minimum_size.x = 130; h.add_child(n); var b := UiKit.bar(UiKit.GOLD, 5, Color(1, 1, 1, .1)); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.value = float(x[1]) / maxf(1, x[2]); h.add_child(b); h.add_child(UiKit.label("%d / %d" % [x[1], x[2]], 22, UiKit.DIM))
	r.add_child(UiKit.label("Susturulan yankı   %s" % UiKit.fmt(int(G.s.kills)), 23, UiKit.DIM)); r.add_child(UiKit.label("Öte'de en derin kat   %d" % int(G.s.flags.get("ote_best", 0)), 23, UiKit.DIM)); r.add_child(UiKit.spacer(0, 14)); r.add_child(_sub("Son konuşmalar")); for b in ui._hist.slice(-14): r.add_child(UiKit.rich("[color=#%s]%s[/color]   %s" % [Quests.col_of(b[0]).lerp(Color.WHITE, .3).to_html(false), Quests.name_of(b[0]), b[1]], 20, 420))
func _qc(ch: String, n: String, d: String, pin: String) -> Control:
	var p := _plate(22, .75); var v := UiKit.vbox(4); p.add_child(v); v.add_child(UiKit.label(ch, 20, UiKit.GOLD, "semi")); v.add_child(UiKit.label(n, 38, UiKit.TXT, "title")); v.add_child(UiKit.rich("◆  " + d, 25, 800)); var on: bool = Game.inst.story.pinned() == pin; v.add_child(_left(UiKit.button("Takip ediliyor" if on else "Takip et", func(): G.s.pin = pin; G.touch_("quest"); open("quest"), 21, "ghost" if on else "gold", 200))); return p
var _mm: Widgets.MiniMap
func _map() -> void:
	var m := Widgets.MiniMap.new(); m.full = true; m.clip_contents = true; body.add_child(UiKit.full(m)); m.offset_left = -80; m.offset_right = 80; m.offset_top = -26; m.offset_bottom = 50; m.mouse_filter = Control.MOUSE_FILTER_STOP; m.zoom = 1.7; _mm = m; var g := Game.inst; var dr := [false, Vector2.ZERO]; (func(): if not g.world.ote_env: m.pan = -(m.at(g.focus_pos()) - m.size * .5); _clamp(m)).call_deferred()
	m.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == 1:
			if e.pressed: dr[0] = true; dr[1] = e.position
			else:
				dr[0] = false; if e.position.distance_to(dr[1]) < 9.0 and m.hot != "": _travel(m.hot)
		elif e is InputEventMouseButton and e.pressed and e.button_index in [4, 5]: _zoom(m, 1.15 if e.button_index == 4 else 1.0 / 1.15, e.position)
		elif e is InputEventMouseMotion:
			if dr[0]: m.pan += e.relative; _clamp(m)
			m.hot = ""; for b in g.lamps: if m.at(b.p).distance_to(e.position) < 26.0: m.hot = b.id
		elif e is InputEventMagnifyGesture: _zoom(m, e.factor, m.size * .5))
	var hb := UiKit.hbox(8); m.add_child(hb); hb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); hb.offset_left = -240; hb.offset_top = -86; hb.offset_bottom = -30; hb.offset_right = -36; hb.alignment = BoxContainer.ALIGNMENT_END; for z in [["−", 1.0 / 1.4], ["+", 1.4]]: hb.add_child(UiKit.button(z[0], func(): _zoom(m, z[1], m.size * .5), 30))
	var tl := UiKit.shadow(UiKit.label("Yanan bir fenere dokun, oraya git.", 24)); m.add_child(tl); tl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); tl.offset_left = 40; tl.offset_top = -70
func _zoom(m: Widgets.MiniMap, k: float, at: Vector2) -> void: var nz := clampf(m.zoom * k, 1.0, 5.0); var o := at - m.size * .5; m.pan = (m.pan - o) * (nz / m.zoom) + o; m.zoom = nz; _clamp(m)
func _clamp(m: Widgets.MiniMap) -> void: var s := minf(m.size.x, m.size.y) * m.zoom; m.pan = m.pan.clamp(-Vector2(s, s) * .5, Vector2(s, s) * .5)
func _travel(id: String) -> void:
	var g := Game.inst; if id not in G.s.lamps: ui.note("Bu fener henüz yanmıyor"); return
	if g.hero.in_combat > 0.0 or g.hero.st not in ["move", "ride"]: ui.note("Dövüşürken gidemezsin"); return
	if g.world.ote_env: ui.note("Buradan gidilmez"); return
	close(); Sfx.play("beacon"); g.travel(id)

# ---------------------------------------------------------------- call
func _gacha() -> void:
	var ids := DB.HEROES.keys().filter(func(k): return DB.HEROES[k].star == 5 and k != "lal"); var pk: String = ids[int(Time.get_unix_time_from_system() / 604800) % ids.size()]; (back.material as ShaderMaterial).set_shader_parameter("col", DB.EL[DB.HEROES[pk].el].c); var a := ui.pic(ui.art(pk), false); body.add_child(UiKit.full(a)); a.anchor_right = .52; a.offset_top = -30; a.offset_bottom = 50; var v := _side(.54, 1.0); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_sub("Çağrı")); v.add_child(_h("Küllerin Çağrısı", 64)); v.add_child(UiKit.label("Öne çıkan   ·   %s, %s" % [DB.HEROES[pk].n, DB.HEROES[pk].t], 28, DB.EL[DB.HEROES[pk].el].c.lerp(Color.WHITE, .4), "semi")); v.add_child(UiKit.rich("Çağrı yalnızca oynayarak kazanılan [b]Anka Işığı[/b] ile yapılır. Gerçek para yoktur.\n\nHikâyedeki bütün yoldaşlar ücretsiz katılır. Çağrı onların bağını güçlendirir, henüz tanışmadığın birini erkenden getirebilir ve malzeme verir.\n\n5★ olasılığı [b]%0,8[/b]. 60. çağrıdan sonra hızla artar, 80. çağrıda kesindir. 4★ olasılığı %6, her 10 çağrıda bir kesindir." + "\n\nKesin 5★ için kalan: [b]%d[/b]" % (80 - int(G.s.pity)), 24, 740)); v.add_child(UiKit.spacer(0, 12))
	var hb := UiKit.hbox(14); v.add_child(hb); hb.add_child(UiKit.button("Bir kez     ✦ 160", func(): _pull(1), 28, "norm", 280)); hb.add_child(UiKit.button("On kez     ✦ 1.600", func(): _pull(10), 28, "gold", 320))
func _pull(n: int) -> void:
	if not G.has("anka_isigi", 160 * n): ui.note("Anka Işığı yetersiz"); Sfx.play("ui_bad"); return
	var R := []; for i in n: R.append(G.pull())
	G.save(); _purse(); Sfx.play("gacha"); var best := 3; for x in R: best = maxi(best, x.r)
	var ov := ColorRect.new(); ov.color = Color(.008, .006, .01, 1); add_child(UiKit.full(ov)); var c: Color = UiKit.RAR[best]; var st := {"t": 0.0}; var k := Control.new(); ov.add_child(UiKit.full(k)); k.draw.connect(func():
		var t: float = st.t; var o := k.size * .5
		for i in 46: var a := i * 2.399 + t * (1.0 + i % 5 * .3); var r := (1.0 - t) * (180.0 + i * 16.0) + 12.0; Widgets.dia(k, o + Vector2(cos(a), sin(a)) * r, 2.0 + i % 4 + t * 3.0, Color(c.lerp(Color.WHITE, .3), t))
		Widgets.dia(k, o, 8.0 + t * t * 130.0, Color(c, .9), true); Widgets.dia(k, o, t * t * t * 90.0 + 3.0, c.lerp(Color.WHITE, .6)))
	var tw := ov.create_tween(); tw.tween_method(func(q: float): st.t = q; k.queue_redraw(), 0.0, 1.0, 1.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); tw.tween_property(ov, "color", c.lerp(Color.WHITE, .5), .07); tw.tween_callback(func(): Sfx.play("reveal" if best >= 5 else "levelup"); k.queue_free(); _show(ov, R)); tw.tween_property(ov, "color", Color(.02, .016, .026, .98), .5)
func _show(ov: Control, R: Array) -> void:
	var cc := CenterContainer.new(); ov.add_child(UiKit.full(cc)); var v := UiKit.vbox(30); cc.add_child(v); var g := UiKit.grid(5, 16); v.add_child(g); R.sort_custom(func(a, b): return a.r > b.r); var i := 0
	for x in R:
		var c: Color = UiKit.RAR[x.r]; var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UiKit.box(Color(c.r * .16, c.g * .16, c.b * .2), 2, 2, c, 8)); p.custom_minimum_size = Vector2(236, 310); g.add_child(p); var b := UiKit.vbox(4); b.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(b)
		if x.has("hero"): var t := ui.pic(ui.face(x.hero)); t.custom_minimum_size = Vector2(218, 218); b.add_child(t)
		else: var q := UiKit.label(DB.ITEMS[x.item].i if x.has("item") else "▣", 90, c.lerp(Color.WHITE, .25), "bold"); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_child(q)
		var n: String = DB.HEROES[x.hero].n + ("   YENİ" if x.new else "   bağ +1") if x.has("hero") else "%s ×%d" % [DB.ITEMS[x.item].n, x.n] if x.has("item") else "%s %s" % [x.gear.set, x.gear.slot]; for tx in [["★".repeat(x.r), 24, c], [n, 24, UiKit.TXT]]: var q := UiKit.label(tx[0], tx[1], tx[2], "semi"); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_child(q)
		p.modulate.a = 0; p.create_tween().tween_property(p, "modulate:a", 1.0, .25).set_delay(i * .08); i += 1
	var bt := UiKit.button("Tamam", func(): ov.queue_free(); open("gacha"), 28, "gold", 240); bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(bt)

# ---------------------------------------------------------------- co-op
func _field(t: String, ph: String, w := 520.0) -> LineEdit: var le := LineEdit.new(); le.placeholder_text = ph; le.text = t; le.custom_minimum_size = Vector2(w, 56); le.add_theme_font_override("font", UiKit.font()); le.add_theme_font_size_override("font_size", 25); le.add_theme_stylebox_override("normal", UiKit.box(UiKit.BG2, 2, 1)); return le
func _online() -> void:
	var l := _side(0, .62); l.add_child(_h("Birlikte")); l.add_child(UiKit.rich("16 kişiye kadar aynı dünyada dolaşın, dövüşün, patronları birlikte indirin. Hikâyen ve eşyaların kendi kaydında kalır.\nOda açınca oyun, internetten katılabilmeleri için modemden geçici bir kapı ister. Odadan çıkınca kapatır.", 24, 960)); var s := UiKit.label("", 26, UiKit.GOLD, "semi"); l.add_child(s)
	if Net.online:
		s.text = ("Oda açık   ·   kod  %s" % Net.code) if Net.is_host() else "Bir odadasın"
		if Net.is_host(): l.add_child(UiKit.label("Aynı ağdakiler için:  %s:%d%s" % [Net.lan_ip(), Net.PORT, "      İnternet:  " + Net.ext_ip if Net.ext_ip != "" else ""], 22, UiKit.DIM)); l.add_child(_left(UiKit.button("Kodu kopyala", func(): DisplayServer.clipboard_set(Net.code); ui.note("Kopyalandı"), 24, "gold", 300)))
		l.add_child(_sub("Buradakiler")); l.add_child(UiKit.label("◆  %s  (sen)" % G.s.name, 25)); for id in Net.peers: if id != Net.my_id(): l.add_child(UiKit.label("◆  %s" % Net.peers[id].n, 25))
		l.add_child(_left(UiKit.button("Odadan ayrıl", func(): Net.leave(); open("online"), 24, "norm", 300)))
	else:
		l.add_child(_left(UiKit.button("Oda aç", func(): Net.host(); open("online"), 28, "gold", 420))); var hb := UiKit.hbox(12); l.add_child(hb); var le := _field(str(G.set_.get("last_addr", "")), "Oda kodu, IP ya da wss:// adresi"); hb.add_child(le); hb.add_child(UiKit.button("Katıl", func(): G.set_.last_addr = le.text; if Net.join(le.text): close(), 26, "gold")); l.add_child(_sub("Aynı ağdaki odalar")); var ll := UiKit.vbox(8); l.add_child(ll); ll.add_child(UiKit.label("Aranıyor…", 23, UiKit.DIM))
		var f := func(L: Array):
			if not is_instance_valid(ll) or not ll.is_inside_tree(): return
			for c in ll.get_children(): c.queue_free()
			if L.is_empty(): ll.add_child(UiKit.label("Şimdilik oda yok.", 23, UiKit.DIM))
			for x in L: ll.add_child(_left(UiKit.button("%s   ·   %d kişi   ·   %s" % [Net.clean(x.n, 20), x.c, x.ip], func(): if Net.join("%s:%d" % [x.ip, x.p]): close(), 24, "norm", 640)))
		Net.lan.connect(f); ll.tree_exiting.connect(func(): if Net.lan.is_connected(f): Net.lan.disconnect(f))

# ---------------------------------------------------------------- settings, pause, credits
func _opt(v: VBoxContainer, n: String, names: Array, vals: Array, key: String, d := "") -> void:
	var r := UiKit.hbox(8); v.add_child(r); var q := UiKit.vbox(-2); q.custom_minimum_size.x = 360; r.add_child(q); q.add_child(UiKit.label(n, 25)); if d != "": q.add_child(UiKit.label(d, 18, UiKit.DIM))
	for i in names.size(): var on: bool = str(G.set_.get(key)) == str(vals[i]) or vals[i] is float and absf(float(G.set_.get(key, 0)) - vals[i]) < .01; r.add_child(UiKit.button(names[i], func(): G.set_[key] = vals[i]; Game.inst.apply_settings(); G.save_settings(); open("settings"), 22, "gold" if on else "norm"))
func _sl(v: VBoxContainer, n: String, key: String, a: float, b: float) -> void:
	var r := UiKit.hbox(16); v.add_child(r); var l := UiKit.label(n, 25); l.custom_minimum_size.x = 360; r.add_child(l); var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = .01; s.value = G.set_[key]; s.custom_minimum_size = Vector2(460, 30); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(s)
	for k in ["grabber_area", "grabber_area_highlight"]: var x := UiKit.box(UiKit.GOLD, 0, 0, UiKit.GOLD, 0); x.content_margin_top = 3; x.content_margin_bottom = 3; s.add_theme_stylebox_override(k, x)
	var bg := UiKit.box(Color(1, 1, 1, .16), 0, 0, UiKit.LINE, 0); bg.content_margin_top = 3; bg.content_margin_bottom = 3; s.add_theme_stylebox_override("slider", bg); var q := UiKit.label("%%%d" % roundi(s.value * 100), 23, UiKit.DIM); r.add_child(q); s.value_changed.connect(func(x): G.set_[key] = x; q.text = "%%%d" % roundi(x * 100); Sfx.apply())
func _settings() -> void:
	var v := _side(0, .82); v.add_child(_h("Ayarlar")); v.add_child(_sub("Görüntü")); _opt(v, "Grafik kalitesi", ["Düşük", "Orta", "Yüksek", "Sinematik"], [0, 1, 2, 3], "q"); _opt(v, "Çözünürlük ölçeği", ["%50", "%67", "%80", "%100"], [.5, .67, .8, 1.0], "scale"); _opt(v, "Kare hızı sınırı", ["30", "60", "120", "Sınırsız"], [30, 60, 120, 0], "fps"); _opt(v, "Akıcılık koruması", ["Kapalı", "Açık"], [false, true], "auto", "Kare hızı düşerse çözünürlüğü ayarlar"); _opt(v, "Dikey eşitleme", ["Kapalı", "Açık"], [false, true], "vsync"); _opt(v, "Kare sayacı", ["Kapalı", "Açık"], [false, true], "fps_show")
	v.add_child(_sub("His")); _opt(v, "Ekran sarsıntısı", ["Kapalı", "Açık"], [false, true], "shake"); _opt(v, "Parlama", ["Az", "Tam"], [false, true], "flash"); _opt(v, "Dikey bakışı ters çevir", ["Kapalı", "Açık"], [false, true], "invert"); _sl(v, "Bakış hassasiyeti", "sens", .2, 3); v.add_child(_sub("Ses")); _sl(v, "Ana ses", "vol", 0, 1); _sl(v, "Müzik", "mus", 0, 1); v.add_child(_sub("Güncelleme")); if not Upd.phone(): _opt(v, "Kendiliğinden güncelle", ["Kapalı", "Açık"], [false, true], "upd", "Yeni sürüm çıkınca indirir ve kurar")
	UpdUi.rows(v)
	if not OS.has_feature("mobile"): v.add_child(_left(UiKit.button("Pencere / Tam ekran", func(): var f := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if f else DisplayServer.WINDOW_MODE_FULLSCREEN), 23, "norm", 360)))
	v.add_child(_sub("Tuşlar")); v.add_child(UiKit.rich("WASD yürü   ·   Shift kaç, basılı tut koş   ·   Boşluk zıpla, havada basılı tut süzül\nSol tık saldır, basılı tut özel   ·   E yetenek   ·   Q nihai   ·   1-4 yoldaş   ·   T hedef kilitle   ·   H şifa\nF etkileşim   ·   X motor   ·   B inşa   ·   M harita   ·   C yoldaşlar   ·   I çanta   ·   J hikâye   ·   G çağrı   ·   P arayüzü gizle   ·   Enter sohbet", 23, 1200)); v.add_child(_left(UiKit.button("Emeği geçenler", func(): open("credits"), 23, "norm", 360)))
func _credits() -> void:
	var v := _side(0, .8); v.add_child(_h("Emeği geçenler")); var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/credits.json")); v.add_child(UiKit.rich(j.t if j is Dictionary else "", 23, 1300)); v.add_child(_left(UiKit.button("Geri", func(): if Game.inst.ready_: open("settings") else: close(), 24, "norm", 300)))
func _pause() -> void:
	var l := UiKit.vbox(10); body.add_child(UiKit.full(l)); l.anchor_right = .30; l.alignment = BoxContainer.ALIGNMENT_CENTER; var g := Game.inst; l.add_child(_h("Mola", 60)); l.add_child(UiKit.spacer(0, 14)); var B := [["Devam et", close, "gold"]]; for t in TABS: B.append([t[1], func(): open(t[0]), "ghost"])
	if g.ote and g.ote.on: B.append(["Öte'den ayrıl", func(): close(); g.ote.leave(), "norm"])
	B.append(["Kaydet ve çık", func(): G.save(); get_tree().quit(), "ghost"]); for b in B: var x := UiKit.button(b[0], b[1], 26, b[2], 400); x.alignment = HORIZONTAL_ALIGNMENT_LEFT; x.custom_minimum_size.y = 56; l.add_child(_left(x))
	var a := ui.pic(ui.art(g.hero.me.id), false); body.add_child(UiKit.full(a)); a.anchor_left = .34; a.anchor_right = .72; a.offset_bottom = 50; var r := _side(.74, 1.0); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_child(_h(G.s.name, 46)); r.add_child(UiKit.label("Ağıt Seviyesi %d" % int(G.s.lv), 25, UiKit.GOLD, "semi")); var x := UiKit.bar(UiKit.GOLD, 5, Color(1, 1, 1, .1)); x.value = float(G.s.xp) / (G.need(int(G.s.lv)) * 2); r.add_child(x); for id in G.s.party: r.add_child(UiKit.label("%s     Sv.%d     Güç %s" % [G.hero_name(id), int(G.s.own[id].lv), UiKit.fmt(G.power(id))], 24))
	r.add_child(UiKit.label("Oynama süresi   %d sa %d dk" % [int(float(G.s.get("time", 0.0)) / 3600), int(float(G.s.get("time", 0.0)) / 60) % 60], 21, UiKit.DIM))
