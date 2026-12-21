class_name Peds extends Node3D
## Citizens strolling the sidewalks; they chat, use phones and run from Echoes.
const IDS := ["business_female_01", "business_female_03", "business_male_01", "business_male_04", "business_male_06", "female_adult_01", "female_adult_03", "female_adult_05", "female_adult_08", "female_adult_11", "female_adult_14", "female_party_01", "male_adult_02", "male_adult_04", "male_adult_07", "male_adult_10", "male_adult_13", "male_adult_16", "male_adult_20", "chef_female_01", "medical_male_02", "police_male_01", "construction_male_01"]
const SAY := ["Kırılma'dan beri tramvay hiç vaktinde gelmedi.", "Nermin'in çayı olmasa bu şehir çoktan dağılırdı.", "Dün gece kendi sesimi duydum. Ama konuşan ben değildim.", "Galata Kulesi'nin saati yine geri gidiyor, gördün mü?", "Saray ışıkları sabaha kadar yandı. Yine bir şey saklıyorlar.", "Çorak Hat'ta iş varmış, maaş iyi diyorlar. Dönen yok ama.", "Ufuk Bürosu mu? Siz gelince ortalık daha çok karışıyor.", "Kedim bir Yankı'ya tısladı. Yankı özür diledi.", "Metrobüs yine duvarın içinden geçti. Biletimi iade etmediler.", "Gümüş Maske bir masal. Değil mi? Lütfen masal de.", "Yağmur mor yağarsa sakın şemsiyeni açma.", "Annem Kırılma'da kayboldu. Bazen mutfakta terlik sesi duyuyorum.", "Hızlı sürme, kaldırım da bizim.", "Bugün hava güzel. Şüpheli derecede güzel."]
var P := []; var _t := 0.0; var gulls := []; var rng := RandomNumberGenerator.new()
func _process(dt: float) -> void:
	var g := Game.inst
	if g == null or g.hero == null: return
	var c: Vector3 = g.focus_pos(); _t -= dt
	if _t < 0.0: _t = .4; _stream(c)
	for k in P: _walk(k, dt, c)
	for i in gulls.size(): var b: Node3D = gulls[i]; var a := Time.get_ticks_msec() * .0002 * (1.0 + i * .07) + i * 1.3; var r := 26.0 + i * 7.0; var p := Vector3(30 + cos(a) * r, 26 + i * 2.2 + sin(a * 3.0) * 2, 330 + sin(a) * r * .7); b.look_at_from_position(p, p - (p - b.position if p.distance_to(b.position) > .001 else Vector3.FORWARD)); b.position = p
func _pos(k: Dictionary) -> Vector3:
	var h := 37.6; var L := h * 2.0; var s := fposmod(k.s, L * 4.0); var e := int(s / L); var u := s - e * L - h; var o := Vector3(-288 + 96 * k.i, 5.15, -288 + 96 * k.j); return o + [Vector3(u, 0, -h), Vector3(h, 0, u), Vector3(-u, 0, h), Vector3(-h, 0, -u)][e]
func _stream(c: Vector3) -> void:
	var city := absf(c.x) < 440 and absf(c.z) < 440 and not World.inst.ote_env; var want: int = [7, 13, 22, 34][G.set_.q] if city else 0; if World.inst.night > .7: want = int(want * .55)
	if gulls.is_empty(): for i in 6: var b := Beast.new(); add_child(b); b.setup("gull"); b.play("glide" if i % 3 else "flap"); b.position = Vector3(0, 30, 330); gulls.append(b); for m in b.meshes: m.visibility_range_end = 260.0; m.material_override = _gm()
	for k in P.duplicate(): if k.n.global_position.distance_to(c) > 95.0 or P.size() > want + 3: k.n.queue_free(); P.erase(k)
	var tries := 0
	while P.size() < want and tries < 6:
		tries += 1; var k := {"i": clampi(roundi((c.x + 288) / 96.0) + rng.randi_range(-1, 1), 0, 6), "j": clampi(roundi((c.z + 288) / 96.0) + rng.randi_range(-1, 1), 0, 6), "s": rng.randf() * 300.0, "dir": 1 if rng.randf() < .5 else -1, "v": rng.randf_range(1.1, 1.6), "st": "walk", "t": rng.randf_range(4, 20), "off": rng.randf_range(-1.0, 1.0)}
		var p := _pos(k); if p.distance_to(c) > 85 or p.distance_to(c) < 18 and P.size() > 5: continue
		var n := CharVisual.new(); add_child(n); n.setup(IDS[rng.randi() % IDS.size()]); n.position = p; k.n = n; k.fem = "female" in n.id; for m in n.meshes: m.visibility_range_end = 90.0; m.lod_bias = .6
		P.append(k)
static var _g: StandardMaterial3D
static func _gm() -> Material:
	if _g == null: _g = StandardMaterial3D.new(); _g.albedo_color = Color(.86, .87, .88); _g.roughness = .8
	return _g
func _walk(k: Dictionary, dt: float, c: Vector3) -> void:
	var n: CharVisual = k.n; k.t -= dt; var danger := false
	for e in get_tree().get_nodes_in_group("enemy"): if e.alive() and e.global_position.distance_to(n.global_position) < 15.0: danger = true; break
	if danger and k.st != "run": k.st = "run"; k.t = 6.0; k.dir = -k.dir if rng.randf() < .5 else k.dir
	if k.t < 0.0:
		if k.st == "walk" and rng.randf() < .4: k.st = "idle"; k.t = rng.randf_range(5, 14); n.play(["idle_talkingphone", "idle_foldarms", "idle_talking", "idle_a", "idle_listening"][rng.randi() % 5], .3)
		else: k.st = "walk"; k.t = rng.randf_range(12, 40)
	if k.st == "talk": var to := c - n.global_position; n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), .1); return
	if k.st == "idle": return
	var v: float = k.v if k.st == "walk" else 4.6; k.s += v * k.dir * dt; var p := _pos(k); var d := p - n.position; var tn := Vector3(d.x, 0, d.z); var side := Vector3(-tn.z, 0, tn.x).normalized() * 0.0; n.position = p + side
	if tn.length() > .001: n.rotation.y = lerp_angle(n.rotation.y, atan2(tn.x, tn.z), 1.0 - exp(-8.0 * dt))
	n.play("walk_female" if k.st == "walk" and k.fem else "walk" if k.st == "walk" else "jog", .3, v / (1.45 if k.st == "walk" else 4.4))
func near(p: Vector3) -> Variant:
	for k in P: if k.st != "run" and k.n.global_position.distance_to(p) < 2.2: return k
	return null
func talk(k: Dictionary) -> void: k.st = "talk"; k.t = 5.0; k.n.play("idle_talking", .3); Game.inst.ui.bubble(k.n, SAY[rng.randi() % SAY.size()])
