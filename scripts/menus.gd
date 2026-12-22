class_name Menus extends Control
## Full-screen screens: team, bag, quests, map, banner, online, settings, depot, machine and shop.
var ui: Ui; var bg: ColorRect; var body: Control; var nav: HBoxContainer; var cur := ""; var sel := ""; var stage: SubViewport; var turn := 0.0; var model_n: CharVisual; var rcp: Dictionary = {}
const TABS := [["party", "EKİP"], ["bag", "ÇANTA"], ["quest", "GÖREVLER"], ["map", "HARİTA"], ["gacha", "ÇAĞRI"], ["online", "ÇEVRİMİÇİ"], ["settings", "AYARLAR"]]
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP; bg = ColorRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/blur.gdshader"); bg.material = m; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(UiKit.full(bg)); body = Control.new(); body.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(UiKit.full(body)); body.offset_top = 104; body.offset_left = 70; body.offset_right = -70; body.offset_bottom = -44
	var top := PanelContainer.new(); top.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, .35), 0, 0, UiKit.LINE, 14)); add_child(top); top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); top.offset_bottom = 78; var h := UiKit.hbox(6); top.add_child(h); nav = UiKit.hbox(4); h.add_child(nav); h.add_child(UiKit.grow()); cur_l = UiKit.label("", 24, UiKit.TXT, "semi"); h.add_child(cur_l); h.add_child(UiKit.spacer(18)); h.add_child(UiKit.button("✕", close, 24, "ghost")); G.changed.connect(func(w): if visible and w == "items": _purse())
var cur_l: Label
func _purse() -> void: cur_l.text = "✦ %s     ₺ %s" % [UiKit.fmt(G.count("anka_isigi")), UiKit.fmt(G.count("kredi"))]
func close() -> void:
	visible = false; cur = ""; stage = null; model_n = null; for c in body.get_children(): c.queue_free()
	Net.scan(false); G.save_settings(); Sfx.play("ui_back"); if Game.inst.ready_: Inp.blocked = false; Inp.capture(true); G.save()
func open(w: String) -> void:
	var g := Game.inst; if g.ready_ and g.hero and g.hero.st in ["dead", "ult", "talk", "zip"]: return
	visible = true; cur = w; Inp.blocked = true; Inp.capture(false); Sfx.play("ui_open"); for c in body.get_children(): c.queue_free()
	for c in nav.get_children(): c.queue_free()
	stage = null; model_n = null; Net.scan(w == "online"); _purse(); var in_game := g.ready_
	if in_game and w not in ["pause"]:
		for t in TABS: var b := UiKit.button(t[1], func(): open(t[0]), 22, "tab"); nav.add_child(b); if t[0] == w or t[0] == "bag" and w in ["depot", "shop", "machine"]: b.add_theme_color_override("font_color", UiKit.GOLD)
	else: nav.add_child(UiKit.label("  ANKA PROTOKOLÜ", 26, UiKit.GOLD, "title"))
	match w:
		"party": _party()
		"bag": _bag()
		"quest": _quest()
		"map": _map()
		"gacha": _gacha()
		"online": _online()
		"settings": _settings()
		"pause": _pause()
		"credits": _credits()
		"depot": _depot()
		"shop": _shop()
		"machine": _machine()
func machine(m: Dictionary) -> void: rcp = m; open("machine")
func _row() -> HBoxContainer: var h := UiKit.hbox(26); body.add_child(UiKit.full(h)); return h
func _col(w := 0.0) -> VBoxContainer:
	var v := UiKit.vbox(12)
	if w > 0: v.custom_minimum_size.x = w
	else: v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

# ---------------------------------------------------------------- team
func _hero_view(id: String) -> SubViewportContainer:
	var c := SubViewportContainer.new(); c.stretch = true; c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.mouse_filter = Control.MOUSE_FILTER_PASS; stage = SubViewport.new(); stage.own_world_3d = true; stage.transparent_bg = true; stage.msaa_3d = Viewport.MSAA_4X; c.add_child(stage); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); var sk := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/hdri/dusk.hdr"); sk.sky_material = pm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = .45; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.0; we.environment = e; stage.add_child(we)
	var col: Color = DB.EL[DB.HEROES[id].el].c; for l in [[Vector3(-35, 30, 0), Color(1, .95, .88), 1.05], [Vector3(-15, 205, 0), col, 1.1]]: var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_color = l[1]; d.light_energy = l[2]; d.shadow_enabled = l[0].x < -30.0; stage.add_child(d)
	model_n = CharVisual.new(); stage.add_child(model_n); model_n.setup(G.model(id)); model_n.equip(DB.HEROES[id].w); model_n.play("idle_a" if DB.HEROES[id].w != "pistol" else "pistol_idle", 0.0); var cam := Camera3D.new(); cam.fov = 27; cam.position = Vector3(0, 1.05, 4.6); stage.add_child(cam); cam.look_at_from_position(cam.position, Vector3(0, .93, 0)); turn = .25; c.gui_input.connect(func(ev): if ev is InputEventMouseMotion and ev.button_mask & 1: turn += ev.relative.x * .01); return c
func _process(_d: float) -> void: if model_n and is_instance_valid(model_n): model_n.rotation.y = lerp_angle(model_n.rotation.y, turn, .2)
func _party() -> void:
	if sel == "" or not DB.HEROES.has(sel): sel = Game.inst.hero.me.id
	var h := _row(); var l := _col(250); l.add_theme_constant_override("separation", 7); h.add_child(l)
	for id in DB.HEROES:
		var own := G.own(id); var b := UiKit.button("", func(): sel = id; open("party"), 21, "gold" if false else "norm"); b.custom_minimum_size = Vector2(250, 82); l.add_child(b); var hb := UiKit.hbox(10); hb.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(UiKit.full(hb)); hb.offset_left = 7; hb.offset_top = 6; hb.offset_bottom = -6; var t := TextureRect.new(); t.texture = ui.portrait(id); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.custom_minimum_size = Vector2(62, 62); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.modulate = Color.WHITE if own else Color(.2, .2, .22); hb.add_child(t); var v := UiKit.vbox(0); v.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_child(v); v.add_child(UiKit.label(G.hero_name(id), 24, UiKit.GOLD if id == sel else UiKit.TXT, "semi")); v.add_child(UiKit.label(("Sv.%d%s" % [int(G.s.own[id].lv), "  ·  ekipte %d" % (G.s.party.find(id) + 1) if id in G.s.party else ""]) if own else "henüz tanışmadın", 18, UiKit.DIM))
	h.add_child(_hero_view(sel)); var r := UiKit.vbox(11); var sc := UiKit.scroll(r); sc.custom_minimum_size.x = 600; sc.size_flags_horizontal = Control.SIZE_SHRINK_END; h.add_child(sc); var H: Dictionary = DB.HEROES[sel]; var E: Dictionary = DB.EL[H.el]
	r.add_child(UiKit.label(G.hero_name(sel), 58, UiKit.TXT, "title")); r.add_child(UiKit.label("%s   ·   %s   ·   %s   ·   %s" % ["★".repeat(H.star), H.t, E.n, H.role], 23, E.c.lightened(.3), "semi")); r.add_child(UiKit.rich("[color=#a9b0b8]%s[/color]" % H.bio, 22, 580))
	if not G.own(sel): r.add_child(UiKit.label("Hikâyede ya da Çağrı'da ekibe katılır.", 22, UiKit.DIM)); return
	var o: Dictionary = G.s.own[sel]; var s := G.stats(sel); var g := UiKit.grid(3, 10); r.add_child(g)
	for x in [["GÜÇ", UiKit.fmt(G.power(sel))], ["CAN", UiKit.fmt(int(s.hp))], ["SALDIRI", UiKit.fmt(int(s.atk))], ["SAVUNMA", str(int(s.def))], ["KRİTİK", "%%%d" % int(s.crit * 100)], ["KRİTİK HASAR", "%%%d" % int(s.cd * 100)]]: var p := UiKit.panel(Color(1, 1, 1, .05), 6, 0, 10); p.custom_minimum_size.x = 187; g.add_child(p); var v := UiKit.vbox(-2); p.add_child(v); v.add_child(UiKit.label(x[0], 17, UiKit.DIM, "semi")); v.add_child(UiKit.label(x[1], 30, UiKit.TXT, "bold"))
	var xb := UiKit.bar(UiKit.GOLD, 8, Color(1, 1, 1, .1)); xb.value = float(o.xp) / G.need(int(o.lv)); r.add_child(UiKit.label("Seviye %d   ·   %d / %d TP" % [int(o.lv), int(o.xp), G.need(int(o.lv))], 21, UiKit.TXT, "semi")); r.add_child(xb)
	var hb2 := UiKit.hbox(10); r.add_child(hb2)
	hb2.add_child(UiKit.button("Saha Kaydı kullan (%d)" % G.count("xp_kitap"), func():
		if G.pay({"xp_kitap": 1}): G.hero_xp(sel, 400 + 60 * int(o.lv)); Sfx.play("levelup"); open("party")
		else: ui.note("Saha Kaydı yok")
	, 21, "gold"))
	var wc := {"yanki_tozu": 4 + int(o.wlv) * 2, "kredi": 800 * int(o.wlv)}
	hb2.add_child(UiKit.button("Silah +%d → +%d  (❖%d ₺%d)" % [int(o.wlv) - 1, int(o.wlv), wc.yanki_tozu, wc.kredi], func():
		if int(o.wlv) >= 20: ui.note("En üst seviyede")
		elif G.pay(wc): o.wlv += 1; Sfx.play("levelup"); G.touch_("heroes"); open("party")
		else: ui.note("Malzeme yetersiz")
	, 21))
	var kc := {"cekirdek": int(o.sk), "gumus_parca": 2 * int(o.sk)}
	r.add_child(UiKit.button("Yetenekler Sv.%d → %d  (Çekirdek %d · Gümüş %d)" % [int(o.sk), int(o.sk) + 1, kc.cekirdek, kc.gumus_parca], func():
		if int(o.sk) >= 10: ui.note("En üst seviyede")
		elif G.pay(kc): o.sk += 1; Sfx.play("levelup"); G.touch_("heroes"); open("party")
		else: ui.note("Malzeme yetersiz")
	, 21))
	for x in [["YETENEK", H.skill[9], "%d sn bekleme · %s hasarı" % [int(H.skill[8]), E.n]], ["NİHAİ", H.ult[8], "Enerji 100 · geniş alan"], ["TEKRAR", "Kademe %d / 6" % int(o.dup), "Aynı karakteri çağırınca hasar +%5"]]: r.add_child(UiKit.rich("[color=#%s][b]%s[/b][/color]  [b]%s[/b]  [color=#9aa2ab]%s[/color]" % [E.c.lightened(.25).to_html(false), x[0], x[1], x[2]], 21, 580))
	r.add_child(UiKit.label("EKİPMAN", 22, UiKit.GOLD, "head")); var gg := UiKit.grid(2, 10); r.add_child(gg)
	for sl in DB.SLOTS:
		var it: Dictionary = {}; for q in G.s.gear: if o.gear.has(sl) and int(o.gear[sl]) == int(q.id): it = q
		var b := UiKit.button("%s\n%s" % [sl, "boş" if it.is_empty() else "%s %s  +%s" % ["★".repeat(int(it.r)), it.set, _st(it)]], func(): _pick_gear(sl), 20); b.custom_minimum_size = Vector2(285, 70); gg.add_child(b)
	var ph := UiKit.hbox(8); r.add_child(ph); var inp: bool = sel in G.s.party
	if inp and G.s.party.size() > 1 and sel != "deniz": ph.add_child(UiKit.button("Ekipten çıkar", func(): G.s.party.erase(sel); G.touch_("party"); open("party"), 22))
	elif not inp:
		for i in 4:
			if i < G.s.party.size() and G.s.party[i] == "deniz": continue
			ph.add_child(UiKit.button("%d. sıraya al" % (i + 1), func():
				if i < G.s.party.size(): G.s.party[i] = sel
				else: G.s.party.append(sel)
				G.touch_("party"); open("party")
			, 22, "gold"))
func _st(it: Dictionary) -> String: return "%s %%%.1f" % [{"atk": "Saldırı", "hp": "Can", "def": "Savunma", "crit": "Kritik"}[it.st], it.val * 100]
func _pick_gear(sl: String) -> void:
	var p := UiKit.panel(UiKit.BG, 10, 1, 20); p.custom_minimum_size = Vector2(620, 660); var cc := CenterContainer.new(); body.add_child(UiKit.full(cc)); cc.add_child(p); var v := UiKit.vbox(10); p.add_child(v); var hh := UiKit.hbox(); v.add_child(hh); hh.add_child(UiKit.label(sl + " seç", 30, UiKit.TXT, "head")); hh.add_child(UiKit.grow()); hh.add_child(UiKit.button("✕", cc.queue_free, 20, "ghost")); var l := UiKit.vbox(6); v.add_child(UiKit.scroll(l)); var L: Array = G.s.gear.filter(func(q): return q.slot == sl); L.sort_custom(func(a, b): return a.val > b.val)
	if L.is_empty(): l.add_child(UiKit.label("Bu yuva için ekipman yok. Patronlardan ve sandıklardan düşer.", 21, UiKit.DIM))
	for it in L:
		var who := ""; for k in G.s.own: if G.s.own[k].gear.has(sl) and int(G.s.own[k].gear[sl]) == int(it.id): who = k
		l.add_child(UiKit.button("%s  %s (%s)   %s%s" % ["★".repeat(int(it.r)), it.set, DB.SETS[it.set][0], _st(it), "   — " + G.hero_name(who) if who != "" else ""], func():
			if who != "": G.s.own[who].gear.erase(sl)
			G.s.own[sel].gear[sl] = it.id; G.touch_("gear"); Sfx.play("equip"); open("party")
		, 21))

# ---------------------------------------------------------------- bag, depot, machine, shop
func _items_grid(cb := Callable(), only := []) -> Control:
	var g := UiKit.grid(11, 10)
	for id in DB.ITEMS:
		if G.count(id) > 0 and (only.is_empty() or id in only):
			var s := Widgets.Slot.new(id, G.count(id), 96, cb.is_valid() and str(G.s.fac.get("out", "")) == id); var cell := UiKit.vbox(3); g.add_child(cell); cell.add_child(s); var nl := UiKit.label(DB.ITEMS[id].n, 16, UiKit.DIM); nl.custom_minimum_size.x = 118; nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; nl.clip_text = true; nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; cell.add_child(nl)
			s.gui_input.connect(func(e):
				if e is InputEventMouseButton and e.pressed:
					if cb.is_valid(): cb.call(id)
					else: info_l.text = "[b]%s[/b]   ×%s" % [DB.ITEMS[id].n, UiKit.fmt(G.count(id))]
			)
	return UiKit.scroll(g)
var info_l: RichTextLabel
func _bag() -> void:
	var v := UiKit.vbox(14); body.add_child(UiKit.full(v)); v.add_child(UiKit.label("Çanta", 44, UiKit.TXT, "title")); info_l = UiKit.rich("Bir eşyaya dokun.", 23); v.add_child(info_l); v.add_child(_items_grid()); v.add_child(UiKit.label("Ekipman (%d)" % G.s.gear.size(), 28, UiKit.GOLD, "head")); var g := UiKit.grid(4, 8); var L: Array = G.s.gear.duplicate(); L.sort_custom(func(a, b): return a.r * 10 + a.val > b.r * 10 + b.val)
	for it in L.slice(0, 60): var p := UiKit.panel(Color(1, 1, 1, .05), 5, 0, 9); p.custom_minimum_size.x = 420; g.add_child(p); p.add_child(UiKit.label("%s  %s %s  ·  %s" % ["★".repeat(int(it.r)), it.set, it.slot, _st(it)], 20, UiKit.RAR[int(it.r)].lightened(.25), "semi"))
	v.add_child(UiKit.scroll(g))
func _recipe_txt(r: Dictionary) -> String:
	var a := []; var b := []; for k in r["in"]: a.append("%d %s" % [int(r["in"][k]), DB.ITEMS[k].n])
	for k2 in r.out: b.append("%d %s" % [int(r.out[k2]), DB.ITEMS[k2].n])
	return " + ".join(a) + "  →  " + " + ".join(b)
func _depot() -> void:
	var v := UiKit.vbox(12); body.add_child(UiKit.full(v)); v.add_child(UiKit.label("Merkez Depo", 44, UiKit.TXT, "title")); var out: String = str(G.s.fac.get("out", "")); v.add_child(UiKit.label("Bant çıkışı: %s   —   Bir eşyaya dokunursan depodan çıkan bantlara o eşya yüklenir (tekrar dokun: durdur)." % (DB.ITEMS[out].n if DB.ITEMS.has(out) else "kapalı"), 22, UiKit.DIM)); v.add_child(_items_grid(func(id): G.s.fac.out = "" if str(G.s.fac.get("out", "")) == id else id; open("depot"), ["demir_cevher", "kor_cevher", "akim_tasi", "kristal", "demir_kulce", "kor_kulce", "cam_lif", "celik_parca", "pil", "muhimmat"])); var fl: Dictionary = G.s.fac.get("flow", {}); var t := []; for k in fl: t.append("%s %d/dk" % [DB.ITEMS[k].n, int(fl[k])])
	v.add_child(UiKit.label("Üretim hızı: " + (", ".join(t) if t.size() else "ölçülüyor"), 21, UiKit.GREEN)); v.add_child(UiKit.label("El işi (makinesiz, bir buçuk kat malzeme)", 27, UiKit.GOLD, "head")); var g := UiKit.grid(2, 8)
	for mk in DB.RECIPES: for r in DB.RECIPES[mk]:
		var c := {}
		for k in r["in"]: c[k] = ceili(r["in"][k] * 1.5)
		g.add_child(UiKit.button(_recipe_txt({"in": c, "out": r.out}), func():
			if G.pay(c): for k in r.out: G.add(k, int(r.out[k]))
			else: ui.note("Malzeme yetersiz")
			open("depot")
		, 20, "norm", 700))
	v.add_child(UiKit.scroll(g))
	v.add_child(UiKit.button("Ekipman Kasası aç (%d)" % G.count("ekipman_kasa"), func():
		if G.pay({"ekipman_kasa": 1}): G.new_gear(int(G.s.lv) + 2); open("depot")
		else: ui.note("Kasa yok — Montaj Hücresi üretir")
	, 22, "gold", 420))
func _machine() -> void:
	var m := rcp; var cc := CenterContainer.new(); body.add_child(UiKit.full(cc)); var p := UiKit.panel(UiKit.BG, 10, 1, 28); p.custom_minimum_size = Vector2(760, 0); cc.add_child(p); var v := UiKit.vbox(12); p.add_child(v); v.add_child(UiKit.label(DB.MACH[m.k].n, 42, UiKit.TXT, "title")); v.add_child(UiKit.label(DB.MACH[m.k].d, 22, UiKit.DIM)); v.add_child(UiKit.label("Elektrik: %%%d    Durum: %s" % [int(m.pw * 100), m.s], 24, UiKit.GREEN if m.pw > .9 else UiKit.RED, "semi")); var L: Array = DB.RECIPES.get(m.k, [])
	for i in L.size():
		v.add_child(UiKit.button("%s   (%d sn)" % [_recipe_txt(L[i]), int(L[i].t)], func():
			for k in m.i: G.add(k, int(m.i[k]), false)
			m.i = {}; m.rc = i; m.run = false; m.t = 0.0; G.touch_("fac"); open("machine")
		, 22, "gold" if i == m.rc else "norm"))
	var a := []; for k in m.i: a.append("%s ×%d" % [DB.ITEMS[k].n, int(m.i[k])])
	var b := []; for k in m.o: b.append("%s ×%d" % [DB.ITEMS[k].n, int(m.o[k])])
	v.add_child(UiKit.label("Girdi: %s\nÇıktı: %s" % [", ".join(a) if a.size() else "—", ", ".join(b) if b.size() else "—"], 22)); if m.k in ["generator", "turret"] or L.size(): v.add_child(UiKit.button("Depodan elle doldur", func(): _fill(m); open("machine"), 22))
	v.add_child(UiKit.button("Kapat", close, 22))
func _fill(m: Dictionary) -> void:
	var w := {"generator": ["pil", "kor_kulce"], "turret": ["muhimmat"]}.get(m.k, []) as Array; if DB.RECIPES.has(m.k): w = Game.inst.fac.recipe(m)["in"].keys()
	for k in w: for i in 12: if G.has(k) and Game.inst.fac.accept(m, k): G.add(k, -1, false)
func _shop() -> void:
	var v := UiKit.vbox(12); body.add_child(UiKit.full(v)); v.add_child(UiKit.label("Nermin'in Tezgâhı", 44, UiKit.TXT, "title")); var g := UiKit.grid(3, 12); v.add_child(UiKit.scroll(g))
	for x in [["simit", 1, 120], ["cay", 1, 300], ["ilac", 1, 900], ["xp_kitap", 1, 600], ["demir_kulce", 10, 500], ["celik_parca", 5, 900], ["devre", 3, 700], ["yanki_tozu", 3, 800], ["ekipman_kasa", 1, 6000]]:
		g.add_child(UiKit.button("%s  %s ×%d     ₺%s" % [DB.ITEMS[x[0]].i, DB.ITEMS[x[0]].n, x[1], UiKit.fmt(x[2])], func():
			if G.pay({"kredi": x[2]}): G.add(x[0], x[1]); Sfx.play("coin")
			else: ui.note("Kredi yetersiz")
		, 24, "norm", 540))

# ---------------------------------------------------------------- quests, map
func _quest() -> void:
	var g := Game.inst; var h := _row(); var l := _col(); h.add_child(l); l.add_child(UiKit.label("Görevler", 44, UiKit.TXT, "title")); var v := UiKit.vbox(12); l.add_child(UiKit.scroll(v)); var q := g.story.q()
	if q.size(): v.add_child(_qcard(q.ch, q.n, g.story.desc(g.story.step()), "" , "main"))
	else: v.add_child(UiKit.label("Ana hikâye tamamlandı. Şehir sana emanet.", 24, UiKit.GOLD))
	var s := g.story.side(); if s.size(): v.add_child(_qcard("Yan görev", s.n, g.story.desc(g.story.sstep(), true), "", "side"))
	for k in Quests.SIDE: var d: Dictionary = Quests.SIDE[k]; if k not in G.s.done and k != G.s.get("side", "") and d.need in G.s.done: v.add_child(UiKit.label("○  %s — %s seni bekliyor" % [d.n, Quests.NPC[d.from][3]], 23, UiKit.DIM))
	v.add_child(UiKit.label("Keşif", 28, UiKit.GOLD, "head")); var P := World.inst.pts; for x in [["Anka tüyleri", G.s.feathers.size(), P.feathers.size()], ["Sandıklar", G.s.chests.size(), P.chests.size()], ["İşaret kuleleri", G.s.beacons.size(), P.beacons.size()], ["Ana görevler", G.s.done.filter(func(i): return String(i).begins_with("m")).size(), Quests.Q.size()]]: var r := UiKit.hbox(14); v.add_child(r); var n := UiKit.label(x[0], 22); n.custom_minimum_size.x = 220; r.add_child(n); var b := UiKit.bar(UiKit.GOLD, 10, Color(1, 1, 1, .1)); b.custom_minimum_size.x = 420; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.value = float(x[1]) / x[2]; r.add_child(b); r.add_child(UiKit.label("%d / %d" % [x[1], x[2]], 22, UiKit.DIM))
	v.add_child(UiKit.label("Öte rekoru: %d kat      Yenilen düşman: %s" % [int(G.s.flags.get("ote_best", 0)), UiKit.fmt(int(G.s.kills))], 22, UiKit.DIM))
func _qcard(ch: String, n: String, d: String, _x: String, pin: String) -> Control:
	var p := UiKit.panel(Color(1, 1, 1, .05), 8, 1, 18); var v := UiKit.vbox(4); p.add_child(v); v.add_child(UiKit.label(ch, 19, UiKit.GOLD, "semi")); v.add_child(UiKit.label(n, 34, UiKit.TXT, "head")); v.add_child(UiKit.rich(d, 24, 900)); var on: bool = G.s.get("pin", "main") == pin or pin == "main" and G.s.get("pin", "") == ""; v.add_child(UiKit.button("Takip ediliyor" if on else "Takip et", func(): G.s.pin = pin; open("quest"), 20, "ghost", 200)); return p
func _map() -> void:
	var m := Widgets.MiniMap.new(); m.full = true; m.clip_contents = true; body.add_child(UiKit.full(m)); m.mouse_filter = Control.MOUSE_FILTER_STOP; m.zoom = 2.1; m.pan = Vector2.ZERO; (func(): m.pan = -(m.at(Game.inst.focus_pos()) - m.size * .5)).call_deferred(); var drag := [false, Vector2.ZERO]
	m.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == 1:
			if e.pressed: drag[0] = true; drag[1] = e.position
			else:
				drag[0] = false
				if e.position.distance_to(drag[1]) < 8:
					for b in Game.inst.beacons:
						if m.at(b.p).distance_to(e.position) < 24:
							if b.n in G.s.beacons: _travel(b.n)
							else: ui.note("Bu işaret henüz bağlı değil")
		elif e is InputEventMouseButton and e.pressed and e.button_index in [4, 5]: var z: float = 1.15 if e.button_index == 4 else 1.0 / 1.15; var nz := clampf(m.zoom * z, .9, 6.0); m.pan = (m.pan - (e.position - m.size * .5)) * (nz / m.zoom) + (e.position - m.size * .5); m.zoom = nz
		elif e is InputEventMouseMotion and drag[0]: m.pan += e.relative)
	var hb := UiKit.hbox(8); m.add_child(hb); hb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); hb.offset_left = -300; hb.offset_top = -66; hb.offset_bottom = -14; hb.offset_right = -16; hb.alignment = BoxContainer.ALIGNMENT_END; for z in [["−", 1.0 / 1.4], ["+", 1.4]]: hb.add_child(UiKit.button(z[0], func(): m.zoom = clampf(m.zoom * z[1], .9, 6.0); m.pan *= z[1], 30))
	var tl := UiKit.shadow(UiKit.label("Bağlı bir işarete dokun: seyahat et", 22)); m.add_child(tl); tl.position = Vector2(20, 14)
func _travel(n: String) -> void:
	if Game.inst.hero.in_combat > 0 and Game.inst.combat_t > 0: ui.note("Dövüşte seyahat edilemez"); return
	close(); Sfx.play("beacon"); Game.inst.travel(n)

# ---------------------------------------------------------------- banner
func _gacha() -> void:
	var h := _row(); var ar := ui._bgimg("res://assets/ui/art_teo.webp"); var ids := ["teo", "selin", "mira"]; var pick: String = ids[int(Time.get_unix_time_from_system() / 604800) % 3]; ar.texture = ui.art(pick); ar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ar.size_flags_stretch_ratio = .9; h.add_child(ar); var v := _col(); v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); v.add_child(UiKit.label("Küller Arasında", 60, UiKit.TXT, "title")); v.add_child(UiKit.label("Öne çıkan: %s · %s" % [DB.HEROES[pick].n, DB.HEROES[pick].t], 28, UiKit.GOLD, "head"))
	v.add_child(UiKit.rich("Çağrı yalnızca oynayarak kazanılan [b]Anka Işığı[/b] ile yapılır. Gerçek para yoktur.\n\n5★ olasılığı [b]%%0,8[/b]; 60. çağrıdan sonra hızla artar, 80'de garanti. 4★ olasılığı %%6, her 10 çağrıda bir garanti.\nHikâyedeki bütün kahramanlar zaten ücretsiz katılır; çağrı onları güçlendirir.\n\n5★ garantisine kalan: [b]%d[/b]" % (80 - int(G.s.pity)), 24, 700)); var hb := UiKit.hbox(14); v.add_child(hb); hb.add_child(UiKit.button("Çağır ×1   ✦160", func(): _pull(1), 28, "norm", 280)); hb.add_child(UiKit.button("Çağır ×10   ✦1.600", func(): _pull(10), 28, "gold", 320))
func _pull(n: int) -> void:
	if not G.has("anka_isigi", 160 * n): ui.note("Anka Işığı yetersiz"); return
	var R := []; for i in n: R.append(G.pull())
	G.save(); _purse(); Sfx.play("gacha"); var best: int = R.map(func(x): return x.r).max(); var ov := ColorRect.new(); ov.color = Color(0, 0, 0, .96); add_child(UiKit.full(ov)); var c := UiKit.RAR[best] as Color; var l := UiKit.label("✦", 260, c, "bold"); l.horizontal_alignment = 1; l.vertical_alignment = 1; ov.add_child(UiKit.full(l)); l.pivot_offset = get_viewport_rect().size * .5; l.scale = Vector2(.05, .05); var tw := l.create_tween(); tw.tween_property(l, "scale", Vector2(1.6, 1.6), 1.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN); tw.parallel().tween_property(l, "rotation", TAU, 1.3); tw.tween_property(ov, "color", Color(c.r, c.g, c.b, 1), .08); tw.tween_callback(func(): Sfx.play("reveal" if best >= 5 else "levelup"); l.queue_free(); ov.color = Color(.03, .035, .05, .97); _show_pull(ov, R))
func _show_pull(ov: Control, R: Array) -> void:
	var cc := CenterContainer.new(); ov.add_child(UiKit.full(cc)); var v := UiKit.vbox(26); cc.add_child(v); var g := UiKit.grid(5, 16); v.add_child(g); R.sort_custom(func(a, b): return a.r > b.r); var i := 0
	for x in R:
		var c: Color = UiKit.RAR[x.r]; var p := UiKit.panel(Color(c.r * .2, c.g * .2, c.b * .24, 1), 8, 2, 8); (p.get_theme_stylebox("panel") as StyleBoxFlat).border_color = c; p.custom_minimum_size = Vector2(230, 300); g.add_child(p); var b := UiKit.vbox(4); b.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(b)
		if x.has("hero"): var t := TextureRect.new(); t.texture = ui.art(x.hero); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.custom_minimum_size = Vector2(212, 215); b.add_child(t)
		else: var q := UiKit.label(DB.ITEMS[x.item].i if x.has("item") else "▣", 90, c.lightened(.2), "bold"); q.horizontal_alignment = 1; b.add_child(q)
		var n: String = DB.HEROES[x.hero].n + ("  YENİ" if x.new else "  kademe+") if x.has("hero") else "%s ×%d" % [DB.ITEMS[x.item].n, x.n] if x.has("item") else "%s %s" % [x.gear.set, x.gear.slot]; for tx in [["★".repeat(x.r), 24, c], [n, 24, UiKit.TXT]]: var q := UiKit.label(tx[0], tx[1], tx[2], "semi"); q.horizontal_alignment = 1; b.add_child(q)
		p.modulate.a = 0; p.create_tween().tween_property(p, "modulate:a", 1.0, .25).set_delay(i * .08); i += 1
	var bt := UiKit.button("Tamam", func(): ov.queue_free(); open("gacha"), 28, "gold", 240); bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(bt)

# ---------------------------------------------------------------- online
func _online() -> void:
	var h := _row(); var l := _col(); h.add_child(l); l.add_child(UiKit.label("Çevrimiçi", 44, UiKit.TXT, "title")); l.add_child(UiKit.rich("16 oyuncuya kadar aynı şehirde: birlikte dövüş, araba sür, baskınları savun, patronları kes. İlerlemen kendi kaydında kalır.\nOda açtığında oyun, internetten katılım için modeminden geçici bir port yönlendirmesi ister; odadan ayrılınca kaldırır.", 23, 760)); var stt := UiKit.label("", 25, UiKit.GOLD, "semi"); l.add_child(stt)
	if Net.online:
		stt.text = ("Oda açık · kod: %s" % Net.code) if Net.is_host() else "Bağlı"; l.add_child(UiKit.label("Yerel ağ adresin: %s:%d%s" % [Net.lan_ip(), Net.PORT, "     İnternet: " + Net.ext_ip if Net.ext_ip != "" else ""], 22, UiKit.DIM)) if Net.is_host() else null; if Net.is_host(): l.add_child(UiKit.button("Kodu kopyala", func(): DisplayServer.clipboard_set(Net.code); ui.note("Kopyalandı"), 24, "gold", 320))
		l.add_child(UiKit.label("Oyuncular", 28, UiKit.GOLD, "head")); l.add_child(UiKit.label("•  %s (sen)" % G.s.name, 24)); for id in Net.peers: if id != Net.my_id(): l.add_child(UiKit.label("•  %s" % Net.peers[id].n, 24))
		l.add_child(UiKit.button("Odadan ayrıl", func(): Net.leave(); open("online"), 24, "norm", 320))
	else:
		l.add_child(_left(UiKit.button("Oda aç", func(): Net.host(); open("online"), 28, "gold", 420))); var hb := UiKit.hbox(12); l.add_child(hb); var le := LineEdit.new(); le.placeholder_text = "Oda kodu, IP ya da wss:// adresi"; le.text = str(G.set_.get("last_addr", "")); le.custom_minimum_size = Vector2(520, 54); le.add_theme_font_override("font", UiKit.font()); le.add_theme_font_size_override("font_size", 24); le.add_theme_stylebox_override("normal", UiKit.box(UiKit.BG2, 5, 1)); hb.add_child(le); hb.add_child(UiKit.button("Katıl", func(): G.set_.last_addr = le.text; if Net.join(le.text): close(), 26, "gold")); l.add_child(UiKit.label("Aynı ağdaki odalar", 28, UiKit.GOLD, "head")); var ll := UiKit.vbox(8); l.add_child(ll); ll.add_child(UiKit.label("Aranıyor…", 22, UiKit.DIM))
		var f := func(L: Array): if is_instance_valid(ll) and ll.is_inside_tree():
			for c in ll.get_children(): c.queue_free()
			if L.is_empty(): ll.add_child(UiKit.label("Şimdilik oda yok.", 22, UiKit.DIM))
			for x in L: ll.add_child(UiKit.button("%s   ·   %d oyuncu   ·   %s" % [Net.clean(x.n, 20), x.c, x.ip], func(): if Net.join("%s:%d" % [x.ip, x.p]): close(), 24, "norm", 640))
		Net.lan.connect(f); ll.tree_exiting.connect(func(): if Net.lan.is_connected(f): Net.lan.disconnect(f))

# ---------------------------------------------------------------- settings and pause
func _opt(v: VBoxContainer, n: String, names: Array, vals: Array, key: String) -> void:
	var r := UiKit.hbox(8); v.add_child(r); var l := UiKit.label(n, 24); l.custom_minimum_size.x = 330; r.add_child(l); for i in names.size(): var on: bool = str(G.set_[key]) == str(vals[i]) or vals[i] is float and absf(float(G.set_[key]) - vals[i]) < .01; r.add_child(UiKit.button(names[i], func(): G.set_[key] = vals[i]; Game.inst.apply_settings(); G.save_settings(); open("settings"), 21, "gold" if on else "norm"))
func _sl(v: VBoxContainer, n: String, key: String, a: float, b: float) -> void:
	var r := UiKit.hbox(16); v.add_child(r); var l := UiKit.label(n, 24); l.custom_minimum_size.x = 330; r.add_child(l); var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = .01; s.value = G.set_[key]; s.custom_minimum_size = Vector2(460, 30); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(s); _slim(s); var q := UiKit.label("%%%d" % roundi(s.value * 100), 22, UiKit.DIM); r.add_child(q); s.value_changed.connect(func(x): G.set_[key] = x; q.text = "%%%d" % roundi(x * 100); Sfx.apply())
func _slim(s: HSlider) -> void:
	for k in ["grabber_area", "grabber_area_highlight"]: var b := UiKit.box(UiKit.GOLD, 4, 0, UiKit.GOLD, 0); b.content_margin_top = 4; b.content_margin_bottom = 4; s.add_theme_stylebox_override(k, b)
	var bg := UiKit.box(Color(1, 1, 1, .16), 4, 0, UiKit.LINE, 0); bg.content_margin_top = 4; bg.content_margin_bottom = 4; s.add_theme_stylebox_override("slider", bg)
## Buttons at their own width instead of the whole page.
func _left(b: Button) -> Button: b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; return b
func _settings() -> void:
	var v := UiKit.vbox(14); body.add_child(UiKit.full(UiKit.scroll(v))); v.add_child(UiKit.label("Ayarlar", 44, UiKit.TXT, "title")); _opt(v, "Grafik kalitesi", ["Düşük", "Orta", "Yüksek", "Sinematik"], [0, 1, 2, 3], "q"); v.add_child(UiKit.label("Bitki, trafik ve ışık yoğunluğu oyunu yeniden açınca tamamen uygulanır.", 19, UiKit.DIM)); _opt(v, "Çözünürlük ölçeği", ["%50", "%67", "%77", "%100"], [.5, .67, .77, 1.0], "scale"); _opt(v, "Kare hızı sınırı", ["30", "60", "120", "Sınırsız"], [30, 60, 120, 0], "fps"); _opt(v, "Dikey eşitleme", ["Açık", "Kapalı"], [true, false], "vsync"); _opt(v, "Ekran sarsıntısı", ["Açık", "Kapalı"], [true, false], "shake"); _opt(v, "Dikey bakışı ters çevir", ["Kapalı", "Açık"], [false, true], "invert"); if not G.set_.has("fps_show"): G.set_.fps_show = false
	_opt(v, "Akıcılık koruması", ["Kapalı", "Açık"], [false, true], "auto"); _opt(v, "Parlama efektleri", ["Az", "Tam"], [false, true], "flash"); _opt(v, "Kare sayacı", ["Kapalı", "Açık"], [false, true], "fps_show"); _sl(v, "Ana ses", "vol", 0, 1); _sl(v, "Müzik", "mus", 0, 1); _sl(v, "Bakış hassasiyeti", "sens", .2, 3); v.add_child(_left(UiKit.button("Emeği geçenler", func(): open("credits"), 22, "norm", 360))); v.add_child(_left(UiKit.button("Pencere / Tam ekran", func(): var f := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if f else DisplayServer.WINDOW_MODE_FULLSCREEN), 22, "norm", 360))); v.add_child(UiKit.rich("[b]Tuşlar[/b]   WASD yürü · Shift kaç/koş · Boşluk zıpla (x3 süzül) · Sol tık saldır (basılı tut: ağır) · E yetenek · Q nihai · 1-4 değiştir · T kilitlen · F etkileşim · H iyileş · B üs planı · M harita · J görev · C ekip · I çanta · G çağrı · Enter sohbet · P fotoğraf", 21, 1200)); if not Game.inst.ready_: v.add_child(UiKit.button("Geri", close, 24, "gold", 200))
func _credits() -> void:
	var v := UiKit.vbox(14); body.add_child(UiKit.full(UiKit.scroll(v))); v.add_child(UiKit.label("Emeği geçenler", 44, UiKit.TXT, "title"))
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/credits.json")); v.add_child(UiKit.label(j.t if j is Dictionary else "", 22, UiKit.TXT)); v.add_child(UiKit.button("Geri", func(): open("settings"), 24, "norm", 300))
func _pause() -> void:
	var cc := CenterContainer.new(); body.add_child(UiKit.full(cc)); var h := UiKit.hbox(50); cc.add_child(h); var v := UiKit.vbox(10); h.add_child(v); v.add_child(UiKit.label("Mola", 56, UiKit.TXT, "title")); v.add_child(UiKit.button("Devam et", close, 28, "gold", 420)); for t in TABS: v.add_child(UiKit.button(t[1], func(): open(t[0]), 25, "norm", 420))
	if Game.inst.world and World.inst.ote_env: v.add_child(UiKit.button("ÖTE'DEN AYRIL", func(): close(); Game.inst.ote.leave(), 25, "norm", 420))
	v.add_child(UiKit.button("Kaydet ve çık", func(): G.save(); get_tree().quit(), 25, "norm", 420)); var p := UiKit.panel(Color(1, 1, 1, .05), 10, 1, 26); p.custom_minimum_size.x = 420; h.add_child(p); var r := UiKit.vbox(8); p.add_child(r); r.add_child(UiKit.label(G.s.name, 40, UiKit.TXT, "title")); r.add_child(UiKit.label("Ufuk Bürosu · Seviye %d" % int(G.s.lv), 24, UiKit.GOLD, "semi")); var x := UiKit.bar(UiKit.GOLD, 8, Color(1, 1, 1, .1)); x.value = float(G.s.xp) / (G.need(int(G.s.lv)) * 2); r.add_child(x); for id in G.s.party: r.add_child(UiKit.label("%s   Sv.%d   Güç %s" % [G.hero_name(id), int(G.s.own[id].lv), UiKit.fmt(G.power(id))], 23))
