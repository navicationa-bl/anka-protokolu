class_name Ote extends Node3D
## Endless descent in the black mirror: waves, gifts, a dead king every fourth floor.
const BOON := [["Kor Damarı", "Saldırı +%20", "atk", .20], ["Kemik Zırh", "Can +%25", "hp", .25], ["İnce Ayar", "Kritik şans +%12", "crit", .12], ["Kırık Saat", "Yetenek %25 daha çabuk dolar", "cdr", .25], ["Geri Dönen Nefes", "Ekip %40 iyileşir", "heal", .4], ["Yanık Tüy", "Hasar +%15", "dmg", .15]]
const POOL := ["yanki_er", "yanki_er", "yanki_dokuyan", "orumcek", "muhafiz", "fenerci", "yanki_dev"]; const BOSS := ["canbasi", "ejder", "aras", "mina", "suveyda", "anka"]
var on := false; var lvl := 0; var back := Vector3.ZERO; var st := ""; var t := 0.0; var boons := []
func _ready() -> void: if Game.inst.ui: Game.inst.add_inter.call_deferred("ote", _gate(), 5.0, "Aynanın öte yanına geç", ask, "◈")
func _gate() -> Vector3:
	var w := World.inst; if w.arena: return Vector3(0, -900, 0)
	return Vector3(22, w.height(22, -112), -112)
func ask() -> void:
	var g := Game.inst; if "b12" not in G.s.done: g.note("Kapının ardında su sesi var. Henüz açılmıyor."); return
	if g.story and (g.story.in_talk or g.world.set_ != ""): return
	g.ui.fade(enter)
func enter() -> void:
	var g := Game.inst; back = g.hero.global_position; on = true; lvl = 0; boons.clear(); g.world.use_set("ote"); _floor()
func _floor() -> void:
	st = "wave"; t = 0; var g := Game.inst; g.hero.teleport(g.world.set_org() + Vector3(0, .3, 15), PI); var lv := int(G.s.own[G.s.party[0]].lv) + lvl; g.ui._title("%d. KAT" % (lvl + 1), "ÖTE", 1.4); var L := []
	if lvl % 4 == 3: L = [BOSS[(lvl / 4) % BOSS.size()]]
	else: for i in mini(7, 3 + lvl / 2): L.append(POOL[randi() % mini(POOL.size(), 3 + lvl)])
	Net.request_wave(L, g.world.set_org() + Vector3(0, .3, -4), lv, "ote")
func _process(dt: float) -> void:
	if not on: return
	t += dt; var g := Game.inst; if g.hero == null: return
	if st == "wave" and t > 2.5 and g.count_tag("ote") == 0:
		st = "boon"; t = 0; g.callout("Kat sustu", "isima"); Sfx.play("quest"); G.add("anka_isigi", 30 + lvl * 5); G.add("yanki_tozu", 2 + lvl); if lvl % 2 == 1: G.new_gear(int(G.s.lv) + lvl / 2)
		if lvl % 4 == 3: G.add("cekirdek", 2); G.add("ekipman_kasa", 1)
		_boon.call_deferred()
func _boon() -> void:
	var g := Game.inst; await get_tree().create_timer(1.4).timeout; if not on: return
	var o := BOON.duplicate(); o.shuffle(); Inp.blocked = true; g.ui.dl_n.text = "ÖTE"; g.ui.dl_l.visible = false; g.ui.dl_t.text = "[center]Ayna sana bir parça geri veriyor. Birini seç.[/center]"; g.ui.dl_t.visible_characters = -1
	var tx := []; for i in 3: tx.append("%s   ·   %s" % [o[i][0], o[i][1]])
	tx.append("Yeter. Geri dön."); var r: int = await g.ui.choose(tx); g.ui.say_hide(); Inp.blocked = false; Inp.capture(true)
	G.s.flags["ote_best"] = maxi(int(G.s.flags.get("ote_best", 0)), lvl + 1)
	if r == 3: leave(); return
	boons.append(o[r]); _apply(o[r]); lvl += 1; st = "move"; g.ui.fade(_floor)
func _apply(b: Array) -> void:
	for m in Game.inst.hero.team:
		match b[2]:
			"atk": m.st.atk *= 1.0 + b[3]
			"hp": m.mhp *= 1.0 + b[3]; m.hp = minf(m.mhp, m.hp * (1.0 + b[3]))
			"crit": m.st.crit += b[3]
			"dmg": m.st.dmg += b[3]
			"heal": m.hp = minf(m.mhp, maxf(0.0, m.hp) + m.mhp * b[3])
			"cdr": m.st["cdr"] = minf(.6, m.st.get("cdr", 0.0) + b[3])
func fail() -> void: Game.inst.note("Öte seni geri verdi. %d kat." % lvl); leave()
func leave() -> void: if on: on = false; st = ""; Game.inst.ui.fade(_home)
func _home() -> void:
	var g := Game.inst; if Net.is_host(): g.clear_tag("ote")
	g.world.use_set(""); g.hero.refresh(); g.hero.teleport(back, 0.0); G.save()
