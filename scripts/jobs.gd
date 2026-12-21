class_name Jobs extends Node3D
## City jobs: street race, courier runs and the photo-free daily commissions.
const DROP := [["Neon Merkez", Vector3(34, 5.15, 34)], ["Liman", Vector3(-96, 5.15, 250)], ["Hangar 6", Vector3(262, 5.15, 0)], ["Kuzey Kapısı", Vector3(70, 5.15, -300)], ["Galata Meydanı", Vector3(-120, 5.15, 118)], ["Doğu Yakası", Vector3(246, 5.15, 246)], ["Batı Rıhtımı", Vector3(-300, 5.15, -60)]]
var job := ""; var t := 0.0; var idx := 0; var goal := Vector3.ZERO; var ring: MeshInstance3D; var pay := 0
func _ready() -> void:
	var g := Game.inst; var r: Array = World.inst.pts.race[0]; g.add_inter("race", Vector3(r[0], 5.1, r[1] + 7), 5.0, "Gece Yarışı'na katıl", race, "⛟"); g.add_inter("cour", Vector3(-166, 5.15, 131), 2.6, "Kurye panosu", courier, "✉"); g.model("CoffeeCart_01", Vector3(-164.6, 5.15, 129.6), -.4); World.inst.box(Vector3(-164.6, 6, 129.6), Vector3(1.4, 2, 1.4))
	if not Fx.ok(): return
	ring = MeshInstance3D.new(); var to := TorusMesh.new(); to.inner_radius = 6.2; to.outer_radius = 6.7; ring.mesh = to; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(3, 1.6, .4); ring.material_override = m; ring.rotation.x = PI * .5; ring.visible = false; add_child(ring)
func race() -> void: job = "race"; t = 82.0; idx = 1; _rp(); Game.inst.note("Yarış! Araca bin, halkalardan geç. 82 saniye."); Sfx.play("race")
func _rp() -> void: var r: Array = World.inst.pts.race; var a: Array = r[idx]; goal = Vector3(a[0], 6.5, a[1]); var b: Array = r[idx - 1]; if ring: ring.visible = true; ring.position = goal; var d := Vector3(a[0] - b[0], 0, a[1] - b[1]).normalized(); ring.basis = Basis.looking_at(d) * Basis(Vector3.RIGHT, PI * .5)
func courier() -> void: var d: Array = DROP.pick_random(); job = "cour"; goal = d[1]; var L := goal.distance_to(Game.inst.focus_pos()); t = 14.0 + L / 7.5; pay = int(L * 6.0) + 400; Game.inst.note("Paket: %s · %d saniye · %d Kredi" % [d[0], int(t), pay]); if ring: ring.visible = true; ring.position = goal + Vector3.UP * .4; ring.basis = Basis().scaled(Vector3.ONE * .4)
func _process(dt: float) -> void:
	if job == "": return
	t -= dt; var g := Game.inst; var p := g.focus_pos(); g.ui.bars.marker = goal; g.ui.bars.mk = job; g.ui.quest_t.text = "Gece Yarışı" if job == "race" else "Kurye"; g.ui.quest_d.text = "Kalan süre  [color=#ffcf7a]%d sn[/color]%s" % [int(t), "   Halka %d/%d" % [idx, World.inst.pts.race.size() - 1] if job == "race" else ""]
	if t < 0: g.callout("SÜRE DOLDU", "kor"); _end(); return
	if Vector2(p.x - goal.x, p.z - goal.z).length() < (9.0 if job == "race" else 5.0):
		Sfx.play("step_done"); Fx.ring(goal, Color(1, .7, .3), 8.0)
		if job == "race":
			idx += 1; if idx < World.inst.pts.race.size(): _rp(); return
			G.add("kredi", 3500); G.add("anka_isigi", 40); g.callout("YARIŞ KAZANILDI  ·  %d sn kaldı" % int(t)); g.stat("race", 1); _end()
		else: G.add("kredi", pay); G.add("xp_kitap", 2); G.gain_xp(80); g.callout("TESLİM EDİLDİ"); g.stat("deliver", 1); _end()
func _end() -> void: job = ""; if ring: ring.visible = false
