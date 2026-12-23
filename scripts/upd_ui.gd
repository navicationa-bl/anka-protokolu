class_name UpdUi extends PanelContainer
## Update card on the title screen; during play it only leaves a short note.
var ui: Node; var l: Label; var d: Label; var b: ProgressBar; var h: HBoxContainer; var _s := ""; var _cd := 6.0; var _later := false; var _said := ""
static func text() -> String:
	var v: String = "v" + str(Upd.info.get("v", "")); var mb := func(x: int) -> String: return "%.1f GB" % (x / 1e9) if x >= 1000000000 else "%d MB" % maxi(1, roundi(x / 1e6))
	match Upd.st:
		"bakiyor": return "Güncelleme aranıyor"
		"guncel": return "Oyun güncel"
		"var": return "%s hazır   ·   %s indirilecek" % [v, mb.call(Upd.size)]
		"iniyor": return "%s indiriliyor   ·   %s / %s" % [v, mb.call(Upd.got), mb.call(Upd.size)] if Upd.got < Upd.size else "%s hazırlanıyor" % v
		"hazir": return "%s indirildi" % v
		"kuruyor": return "Oyun yeniden açılacak"
		"elle": return "%s çıktı   ·   Bu kurulum kendini güncelleyemiyor" % v
		"hata": return Upd.err
	return ""
func _init(u: Node) -> void:
	ui = u; add_theme_stylebox_override("panel", UiKit.box(UiKit.BG, 2, 1, UiKit.LINE, 18)); var v := UiKit.vbox(10); add_child(v); l = UiKit.label("Güncelleme", 24, UiKit.GOLD, "semi"); v.add_child(l); d = UiKit.label("", 21); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.custom_minimum_size.x = 470; v.add_child(d)
	b = UiKit.bar(UiKit.GOLD, 5, Color(1, 1, 1, .12)); v.add_child(b); h = UiKit.hbox(10); v.add_child(h); visible = false; process_mode = Node.PROCESS_MODE_ALWAYS
func _process(dt: float) -> void:
	var t: bool = is_instance_valid(ui.ttl) and ui.ttl.is_visible_in_tree(); visible = t and not _later and (Upd.st in ["var", "iniyor", "hazir", "kuruyor", "elle"] or Upd.st == "hata" and Upd.asked)
	if Upd.st != _s: _s = Upd.st; _cd = 6.0; _later = false; _buttons(); if not t: _note()
	if not visible: return
	d.text = text(); b.visible = Upd.st == "iniyor"; b.value = float(Upd.got) / maxi(1, Upd.size)
	if Upd.st == "hazir" and not Upd.phone():
		if not ui.menus.visible: _cd -= dt
		d.text += "   ·   %d saniye sonra kurulacak" % ceili(maxf(_cd, 0.0))
		if _cd <= 0.0: Upd.install()
func _buttons() -> void:
	for c in h.get_children(): c.queue_free()
	var mk := func(x: String, cb: Callable, st := "norm") -> void: h.add_child(UiKit.button(x, cb, 21, st, 200))
	match Upd.st:
		"var": mk.call("Güncelle", Upd.start, "gold"); mk.call("Sonra", func(): _later = true)
		"hazir":
			mk.call("Şimdi kur", Upd.install, "gold"); mk.call("Sonra", func(): _later = true)
			if Upd.phone(): Upd.install()
		"elle": mk.call("İndirme sayfası", Upd.page, "gold"); mk.call("Sonra", func(): _later = true)
	h.visible = h.get_child_count() > 0 and Upd.st in ["var", "hazir", "elle"]
func _note() -> void:
	var m: String = {"var": "Yeni sürüm var. Ayarlar'dan indirebilirsin.", "hazir": "Güncelleme indirildi. Oyunu yeniden açınca kurulacak.", "elle": "Yeni sürüm var. İndirme sayfası Ayarlar'da."}.get(Upd.st, "")
	if m != "" and m != _said and Game.inst.ready_: _said = m; ui.toast(m)
## Rows for the settings page.
static func rows(v: VBoxContainer) -> void:
	var r := UiKit.hbox(16); v.add_child(r); var q := UiKit.vbox(-2); q.custom_minimum_size.x = 360; r.add_child(q); q.add_child(UiKit.label("Sürüm %s" % Upd.ver(), 25)); var s := UiKit.label("", 18, UiKit.DIM); q.add_child(s)
	var a := UiKit.button("Denetle", func(): _act(), 22, "norm", 260); r.add_child(a); var tm := Timer.new(); tm.wait_time = .25; tm.autostart = true; r.add_child(tm)
	var up := func() -> void: s.text = text(); a.text = {"var": "İndir", "hazir": "Şimdi kur", "elle": "İndirme sayfası"}.get(Upd.st, "Denetle"); a.disabled = Upd.st in ["iniyor", "bakiyor", "kuruyor"] or not OS.has_feature("template")
	tm.timeout.connect(up); up.call()
static func _act() -> void:
	match Upd.st:
		"var": Upd.start()
		"hazir": Upd.install()
		"elle": Upd.page()
		_: Upd.check(true)
