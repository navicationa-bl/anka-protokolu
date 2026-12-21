class_name Ote extends Node3D
## "Öte": floating rift arenas. A roguelite climb with waves, boons and a boss every fourth floor; the finale happens here too.
const BASE := Vector3(0, 2600, 0); const BOON := [["Kor Damarı", "Saldırı +%20", "atk", .20], ["Gümüş Deri", "Can +%25", "hp", .25], ["İnce Ayar", "Kritik şans +%12", "crit", .12], ["Kırık Saat", "Yetenek süresi −%25", "cd", .25], ["Geri Dönen Nefes", "Ekip %40 iyileşir", "heal", .4], ["Anka Kıvılcımı", "Hasar +%15", "dmg", .15]]
var on := false; var lvl := 0; var goal := 0; var back := Vector3.ZERO; var st := ""; var t := 0.0; var boons := []; var built := false; var story_run := false; var gate: Node3D; var pend := false
func _ready() -> void: if Game.inst.ui: Game.inst.add_inter("ote", Vector3(1318, 40, -388), 7.0, "Yarık Kapısı'ndan Öte'ye geç", ask, "✇")
func center() -> Vector3: return BASE + Vector3(0, 0, lvl * -90.0)
func ask() -> void:
	var g := Game.inst; var s := g.story.step(); var sr: bool = s.size() > 0 and s[0] == "ote" or s.size() > 2 and s[0] == "boss" and s[2] == "final"
	if not sr and "m14" not in G.s.done: g.note("Kapı mühürlü. Hikâyede ilerle."); return
	g.ui.fade(func(): enter(sr))
func _platform(i: int) -> void:
	var w := World.inst; var c := BASE + Vector3(0, 0, i * -90.0)
	for m in w.mesh_of("ote_platform"): var mi := MeshInstance3D.new(); mi.mesh = m[0]; mi.transform = Transform3D(Basis(), c) * m[1]; add_child(mi); mi.visibility_range_end = 500; var sh: Shape3D = m[0].create_trimesh_shape(); sh.backface_collision = true; w._static(sh, mi.transform)
	w.box(c + Vector3(0, -.5, 0), Vector3(30, 1.0, 30)); var r := RandomNumberGenerator.new(); r.seed = i + 7
	for k in 16: var a := r.randf() * TAU; var d := r.randf_range(34, 90); var id: String = ["rock_moss_set_01#0", "boulder_01", "namaqualand_boulder_03", "bench", "streetlight", "container", "Chandelier_01", "vintage_grandfather_clock_01", "covered_car"][r.randi() % 9]; var n := Game.inst.model(id, c + Vector3(cos(a) * d, r.randf_range(-16, 26), sin(a) * d), r.randf() * TAU, r.randf_range(1.2, 3.2)); n.rotation.x = r.randf_range(-.8, .8); n.rotation.z = r.randf_range(-.8, .8)
func enter(sr: bool) -> void:
	var g := Game.inst; story_run = sr; var s := g.story.step(); goal = int(s[1]) if sr and s[0] == "ote" else 999; back = g.hero.global_position; on = true; lvl = 0; boons.clear(); World.inst.ote_env = true; World.inst.update_sky(true); _reach(0)
	g.hero.teleport(center() + Vector3(0, .6, 10), PI)
	if sr and s[0] == "boss": _final()
	else: _floor()
var made := {}
func _reach(i: int) -> void: if not made.has(i): made[i] = true; _platform(i)
func _floor() -> void:
	st = "wave"; t = 0; var g := Game.inst; var lv := int(G.s.own[G.s.party[0]].lv) + lvl; g.ui.region("%d. Kat" % (lvl + 1), "ÖTE"); var pool := ["yanki_avci", "yanki_avci", "yanki_buyucu", "spider", "drone", "sentinel", "yanki_dev", "naip_muhafizi"]; var L := []
	if lvl % 4 == 3: L = [["kolos", "gumus_maske"][(lvl / 4) % 2]]
	else: for i in mini(6, 3 + lvl / 2): L.append(pool[randi() % mini(pool.size(), 3 + lvl)])
	Net.request_wave(L, center() + Vector3(0, .3, -4), lv, "ote")
func _final() -> void: st = "final"; t = 0; Net.request_wave(["anka"], center() + Vector3(0, .3, -6), mini(28, int(G.s.own[G.s.party[0]].lv) + 2), "ote_final"); Game.inst.ui.region("ANKA", "KÜL VE HATIRA")
func _process(dt: float) -> void:
	if not on: return
	t += dt; var g := Game.inst; if g.hero == null: return
	if g.hero.global_position.y < center().y - 14 and g.hero.st != "dead": g.hero.teleport(center() + Vector3(0, .8, 8), PI); g.hero.hurt(g.hero.me.mhp * .15, center(), 0, true)
	if st == "wave" and t > 2.5 and g.count_tag("ote") == 0:
		st = "boon"; t = 0; g.callout("KAT TEMİZLENDİ"); Sfx.play("quest"); G.add("anka_isigi", 30 + lvl * 5); G.add("yanki_tozu", 2 + lvl); if lvl % 2 == 1: G.new_gear(int(G.s.lv) + lvl / 2)
		_boon.call_deferred()
	elif st == "final" and t > 3 and g.count_tag("ote_final") == 0:
		st = "done"; t = 0; g.slowmo(.2, 1.5); await get_tree().create_timer(2.5).timeout; g.stat("final", 1); await get_tree().create_timer(1.0).timeout; while g.story.in_talk: await get_tree().process_frame
		g.ui.fade(leave)
func _boon() -> void:
	var g := Game.inst; var o := BOON.duplicate(); o.shuffle(); g.ui.dlg_open(true); g.hero.st = "talk"; var r: int = await g.ui.say("Öte", "Boşluk sana bir parça geri veriyor. Birini seç.", [o[0][0] + " — " + o[0][1], o[1][0] + " — " + o[1][1], o[2][0] + " — " + o[2][1]] + (["Yeter, geri dön."] if not story_run else [])); g.ui.dlg_open(false); g.hero.st = "move"
	if r == 3: g.ui.fade(leave); return
	var b: Array = o[clampi(r, 0, 2)]; boons.append(b); _apply(b); lvl += 1
	if lvl >= goal:
		st = "done"; g.stat("ote", 1); await get_tree().create_timer(1.0).timeout; while g.story.in_talk: await get_tree().process_frame
		_reach(lvl); g.hero.teleport(center() + Vector3(0, .6, 10), PI); _final(); return
	_reach(lvl); g.ui.fade(func(): g.hero.teleport(center() + Vector3(0, .6, 10), PI); _floor()); st = "move"
func _apply(b: Array) -> void:
	for m in Game.inst.hero.team: match b[2]:
		"atk": m.st.atk *= 1.0 + b[3]
		"hp": m.mhp *= 1.0 + b[3]; m.hp = m.mhp if m.hp > 0 else 0.0
		"crit": m.st.crit += b[3]
		"dmg": m.st.dmg += b[3]
		"heal": m.hp = minf(m.mhp, m.hp + m.mhp * b[3])
		"cd": m.st["cdr"] = m.st.get("cdr", 0.0) + b[3]
func fail() -> void: Game.inst.note("Öte seni geri verdi — %d kat" % lvl); G.s.flags.ote_best = maxi(int(G.s.flags.get("ote_best", 0)), lvl); leave()
func leave() -> void:
	if not on: return
	var g := Game.inst; on = false; st = ""; if Net.is_host(): g.clear_tag("ote"); g.clear_tag("ote_final")
	World.inst.ote_env = false; World.inst.update_sky(true); g.hero.refresh(false); G.s.flags.ote_best = maxi(int(G.s.flags.get("ote_best", 0)), lvl); g.hero.teleport(Vector3(1312, 40.4, -378), PI); g.story.wave = ""
