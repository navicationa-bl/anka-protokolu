class_name Story extends Node3D
## Runs quest steps, stages conversations with camera cuts and places the residents of the world.
var npcs := {}; var music := ""; var busy := false; var wave := ""; var wave_t := 0.0; var guests := {}; var _t := 0.0; var timer := 0.0; var in_talk := false; var lp := Vector3.ZERO
var g: Game:
	get: return Game.inst
func _ready() -> void:
	for id in Quests.NPC:
		var d: Array = Quests.NPC[id]; var v := CharVisual.new(); add_child(v); v.setup(d[0]); v.position = d[1]; v.rotation_degrees.y = d[2]; v.play(d[4], 0.0); npcs[id] = v; for m in v.meshes: m.visibility_range_end = 120.0
		g.add_inter("n:" + id, d[1], 3.0, "%s ile konuş" % d[3], func(): talk(id), "✉")
		var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .35; s.height = 1.7; c.shape = s; c.position.y = .85; b.add_child(c); v.add_child(b)
func q() -> Dictionary: return Quests.Q.get(G.s.quest, {})
func side() -> Dictionary: return Quests.SIDE.get(G.s.get("side", ""), {})
func step() -> Array: var a := q(); return a.s[int(G.s.step)] if a.size() and int(G.s.step) < a.s.size() else []
func sstep() -> Array: var a := side(); var i := int(G.s.get("sstep", 0)); return a.s[i] if a.size() and i < a.s.size() else []
func begin() -> void: G.touch_("quest"); _enter(step(), false); _enter(sstep(), true)
func active() -> Array: return [[step(), false], [sstep(), true]].filter(func(x): return x[0].size() > 0)

# ---------------------------------------------------------------- stepping
func _enter(s: Array, sd: bool) -> void:
	if s.is_empty(): return
	timer = 0.0
	match s[0]:
		"cut": _cut.call_deferred(s[1], sd)
		"join": _join(s[1], sd)
		"time": World.inst.hour = float(s[1]); _next(sd)
		"stat": G.s.flags["st_" + str(int(sd))] = 0
		"feather": if G.s.feathers.size() >= int(s[1]): _next(sd)
		"beacon": if s[1] in G.s.beacons: _next(sd)
		"go": if s.size() > 4: timer = float(s[4])
func _next(sd: bool) -> void:
	if sd: G.s.sstep = int(G.s.get("sstep", 0)) + 1
	else: G.s.step = int(G.s.step) + 1
	wave = ""; Sfx.play("step_done", -6.0); var s := sstep() if sd else step()
	if s.is_empty(): _complete(sd)
	else: _enter(s, sd)
	G.touch_("quest"); G.save()
func _complete(sd: bool) -> void:
	var a := side() if sd else q(); if a.is_empty(): return
	var id: String = G.s.side if sd else G.s.quest; G.s.done.append(id)
	for k in a.rew: G.add(k, int(a.rew[k]))
	G.gain_xp(int(G.need(int(G.s.own[G.s.party[0]].lv)) * (1.7 if not sd else 1.0))); Sfx.play("quest"); g.ui.region(a.n, "GÖREV TAMAMLANDI"); g.hero.revive_all()
	if sd: G.s.side = ""; G.s.sstep = 0
	else: G.s.quest = a.next; G.s.step = 0; if a.next != "": get_tree().create_timer(3.5).timeout.connect(func(): var n := q(); if n.size(): g.ui.region(n.n, n.ch.to_upper()); _enter(step(), false))
func _join(id: String, sd: bool) -> void:
	if not G.own(id): G.unlock(id); G.s.own[id].lv = maxi(1, int(G.s.own[G.s.party[0]].lv)); g.ui.callout("%s ekibe katıldı!" % DB.HEROES[id].n, DB.HEROES[id].el); Sfx.play("join"); G.touch_("party")
	_next(sd)
func boss_open(id: String) -> bool: return {"b_kolos": "m8", "b_ejder": "m12", "b_maske": "m13", "b_dev": "m14"}.get(id, "") in G.s.done
func track() -> Array:
	var s := step(); var a := q(); if G.s.get("side", "") != "" and G.s.get("pin", "") == "side": s = sstep(); a = side()
	if a.is_empty() or s.is_empty(): return []
	return [a.n, desc(s, G.s.get("pin", "") == "side")]
func desc(s: Array, sd := false) -> String:
	match s[0]:
		"cut": return "…"
		"talk": return s[2]
		"kill": var n := g.count_tag("q:" + s[1]); return s[2] + ("  [color=#ffcf7a](%d kaldı)[/color]" % n if n > 0 else "")
		"go": return s[3] + ("  [color=#ffcf7a]%d sn[/color]" % int(timer) if s.size() > 4 else "")
		"beacon": return s[2]
		"stat": return "%s  [color=#ffcf7a](%d/%d)[/color]" % [s[3], mini(int(G.s.flags.get("st_" + str(int(sd)), 0)), s[2]), s[2]]
		"have": return "%s  [color=#ffcf7a](%d/%d)[/color]" % [s[3], mini(G.count(s[1]), s[2]), s[2]]
		"feather": return "%s  [color=#ffcf7a](%d/%d)[/color]" % [s[2], G.s.feathers.size(), s[1]]
		"raid": return s[3] + ("" if g.core.on else "  [color=#ffcf7a](depoya yaklaş)[/color]")
		"boss": return s[5]
		"ote": return s[2] + ("  [color=#ffcf7a](Yarık Kapısı'ndan gir)[/color]" if not World.inst.ote_env else "")
	return ""
func pos_of(s: Array) -> Variant:
	if s.is_empty(): return null
	match s[0]:
		"talk": return Quests.NPC[s[1]][1]
		"kill": return Vector3(s[4][0], s[4][1], s[4][2])
		"go": return Vector3(s[1][0], s[1][1], s[1][2])
		"boss": return Vector3(s[3][0], s[3][1], s[3][2]) if s[3].size() else null
		"beacon": for b in g.beacons: if b.n == s[1]: return b.p
		"raid": return g.core.position + Vector3(0, 0, 9)
		"ote": return Vector3(1322, 40, -392)
		"stat":
			if s[1] == "race": return Vector3(-140, 5, 48)
			elif String(s[1]).begins_with("build") or String(s[1]).begins_with("make"): return g.core.position + Vector3(0, 0, 9) if g.focus_pos().distance_to(g.core.position) > 90 else null
	return null
func marker() -> Variant: return pos_of(sstep()) if G.s.get("pin", "") == "side" and G.s.get("side", "") != "" else pos_of(step())

func _process(dt: float) -> void:
	if not g.ready_ or in_talk: return
	_t -= dt; wave_t += dt
	for x in active(): if x[0][0] == "go" and x[0].size() > 4 and timer > 0: timer -= dt; if timer <= 0: g.note("Süre doldu, tekrar dene"); G.s.sstep = maxi(0, int(G.s.sstep) - 1); _enter(sstep(), true)
	if _t > 0: return
	_t = .25; var p := g.focus_pos()
	for x in active():
		var s: Array = x[0]; var sd: bool = x[1]
		match s[0]:
			"go": var t: Vector3 = pos_of(s); if Vector2(p.x - t.x, p.z - t.z).length() < s[2] and absf(p.y - t.y) < 25: _next(sd); return
			"beacon": if s[1] in G.s.beacons: _next(sd); return
			"have": if G.has(s[1], s[2]): G.add(s[1], -int(s[2]), false); _next(sd); return
			"feather": if G.s.feathers.size() >= int(s[1]): _next(sd); return
			"stat": if int(G.s.flags.get("st_" + str(int(sd)), 0)) >= int(s[2]): _next(sd); return
			"kill": if _fight("q:" + s[1], s[3], pos_of(s), s[5], 38.0, p): _next(sd); return
			"boss": if s[3].size() and _fight("q:" + s[2], [s[1]], pos_of(s), s[4], 55.0, p): _next(sd); return
			"raid": if not g.core.on and p.distance_to(g.core.position) < 45 and g.raid.is_empty() and wave_t > 8.0:
				wave_t = 0
				if Net.is_host(): g.start_raid(s[1], mini(s[2], int(G.s.own[G.s.party[0]].lv) + 2))
				else: g.note("Baskını oda sahibi başlatabilir")
func _fight(tag: String, types: Array, c: Vector3, lv: int, r: float, p: Vector3) -> bool:
	var n := g.count_tag(tag); var near := p.distance_to(c) < r and g.hero.st != "drive" or p.distance_to(c) < r * .5
	if wave == tag and wave_t > 2.5 and n == 0: wave = ""; return true
	if wave == tag and n > 0 and p.distance_to(c) > 150: g.clear_tag(tag); wave = ""
	if wave != tag and near:
		var cid := tag.substr(2); if cid.begins_with("c_") or cid.begins_with("b_"): g.clear_tag(cid); g.camps[cid] = {"on": false, "cd": Time.get_ticks_msec() / 1000.0 + 400.0}
		wave = tag; wave_t = 0.0; Net.request_wave(types, c, clampi(lv, 1, int(G.s.own[G.s.party[0]].lv) + 2), tag)
	return false
func on_stat(k: String, n: int) -> void:
	for x in active(): var s: Array = x[0]; if s[0] == "stat" and s[1] == k: var f := "st_" + str(int(x[1])); G.s.flags[f] = int(G.s.flags.get(f, 0)) + n
	if k == "raid": var s := step(); if s.size() and s[0] == "raid": _next(false)
	if k == "ote": var s := step(); if s.size() and s[0] == "ote": _next(false)
	if k == "final": var s := step(); if s.size() and s[0] == "boss" and s[2] == "final": _next(false)
func on_kill(_e: Enemy) -> void: pass

# ---------------------------------------------------------------- residents
const IDLE := {"nermin": ["Çay hazır. Dünya da hazır olsa keşke.", "Üstüne bir şey al, Boğaz esiyor.", "Selin'e söyle, çatıda sigara içmesin. Görüyorum."], "orhan": ["Saat kaç diye sorma. Kaç kaldı diye sor.", "Bugün iki saniye çaldım. Kimseye söyleme.", "Tik. …Tak nerede? Hah. Tak."], "rauf": ["Bant dönüyorsa keyfim yerinde.", "Baretini tak. Baretin yoksa fikrin olsun bari.", "Kor'a dokunma, el sıkışmayı sevmez."], "selvihan": ["Gümüş kararır. O yüzden her gün parlatırız. Şehri de.", "Işığına iyi bak. Yakında lazım olacak."]}
func talk(id: String) -> void:
	for x in active(): var s: Array = x[0]; if s[0] == "talk" and s[1] == id: await _cut(s[3], x[1]); return
	if G.s.get("side", "") == "":
		for k in Quests.SIDE: var d: Dictionary = Quests.SIDE[k]; if d.from == id and k not in G.s.done and d.need in G.s.done:
			var r := await g_say(id, "Bir işim var sana, vaktin varsa.  «%s»" % d.n, ["Anlat.", "Şimdi olmaz."]); if r == 0: G.s.side = k; G.s.sstep = 0; G.s.pin = "side"; G.touch_("quest"); _enter(sstep(), true)
			return
	if id == "nermin":
		var r := await g_say(id, IDLE.nermin.pick_random(), ["Bir çay içeyim. (iyileş)", "Dükkâna bakayım.", "Kolay gelsin."])
		if r == 0: g.hero.revive_all(); g.hero.buff.atk = 180.0; g.note("Demli çay: 3 dk boyunca +%25 saldırı"); Sfx.play("heal")
		elif r == 1: g.ui.open("shop"); return
	if id == "rauf":
		var r := await g_say(id, IDLE.rauf.pick_random(), ["Baskın tatbikatı başlat.", "Kolay gelsin."])
		if r == 0:
			if Net.is_host(): g.start_raid(4, int(G.s.own[G.s.party[0]].lv), "drill")
			else: g.note("Baskını oda sahibi başlatabilir")
	if id in ["nermin", "rauf"]: return
	await _cut([[id, IDLE[id].pick_random()]], false, true)
func g_say(id: String, t: String, ch: Array) -> int: _open([id]); _shot(id); var r: int = await g.ui.say(Quests.NAMES[id], t, ch); _close(); return r

# ---------------------------------------------------------------- staging
func _name(id: String) -> String: return G.s.name if id == "deniz" else Quests.NAMES.get(id, DB.HEROES[id].n if DB.HEROES.has(id) else id)
func _actor(id: String) -> Node3D: return g.hero.vis if id == "deniz" else guests[id] if guests.has(id) else npcs.get(id)
func _open(ids: Array) -> void:
	in_talk = true; if g.hero.vehicle: g.exit_vehicle(true)
	var h := g.hero; h.st = "talk"; h.velocity = Vector3.ZERO; h.cam.lock = null
	for i in h.team.size(): if h.team[i].id == "deniz" and h.cur != i: h.vis.visible = false; h.cur = i; h.vis.visible = true; h.swapped.emit(i)
	h.vis.show_weapon(false); h.vis.play("idle_subtle", .2); g.ui.dlg_open(true); var near: Node3D = null; var L := []
	for id in ids:
		if id not in ["deniz", "", "tel"]:
			if npcs.has(id) and npcs[id].global_position.distance_to(h.global_position) < 9: near = npcs[id]
			else: L.append(id)
	var f := h.fwd(); if near: f = (near.global_position - h.global_position) * Vector3(1, 0, 1); f = f.normalized(); h.yaw = atan2(f.x, f.z); near.rotation.y = h.yaw + PI
	h.rotation.y = h.yaw; var sp = h.get_world_3d().direct_space_state
	for i in L.size(): # guests stand in a loose arc in front of the hero
		var a: float = ([0.0, .62, -.62, 1.15, -1.15][i % 5]) if near == null else [.75, -.75, 1.3, -1.3, 1.7][i % 5]; var d := f.rotated(Vector3.UP, a); var p := h.global_position + d * 2.1; var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(h.global_position + Vector3.UP, p + Vector3.UP, 1)); if r: p = h.global_position - d * 1.8
		var dn := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p - Vector3.UP * 4, 1)); if dn: p.y = dn.position.y
		var id: String = L[i]; var v := CharVisual.new(); add_child(v); v.setup("yanki_avci" if id == "yanki" else G.model(id) if DB.HEROES.has(id) else id); v.position = p; var to := h.global_position - p; v.rotation.y = atan2(to.x, to.z); v.play("zombie_idle" if id == "yanki" else ["idle_a", "idle_foldarms", "idle_subtle"][i % 3], 0.0); v.anim.advance(randf()); guests[id] = v
func _close() -> void:
	for k in guests: guests[k].queue_free()
	guests.clear(); in_talk = false; g.cam.end_cine(); g.ui.dlg_open(false); g.hero.st = "move"; for id in npcs: npcs[id].talking = false; npcs[id].rotation_degrees.y = Quests.NPC[id][2]
	g.hero.vis.talking = false
var _side := 1.0
func _shot(id: String) -> void:
	var a := _actor(id); var h := g.hero; _side = -_side
	for k in guests: guests[k].talking = k == id
	for k in npcs: npcs[k].talking = k == id
	h.vis.talking = id == "deniz"
	if a == null: var c := h.global_position + Vector3.UP * 1.3; var o := h.fwd().rotated(Vector3.UP, .7 * _side); _cam(c + o * 3.4 + Vector3.UP * .5, c, 42.0); return
	var ht: float = a.info.get("height", 1.75); var head := a.global_position + Vector3.UP * (ht - .13); var fw := a.global_basis.z; var sd := fw.cross(Vector3.UP); var wide := randf() < .28
	_cam(head + fw * (2.6 if wide else 1.25) + sd * _side * (1.2 if wide else .48) + Vector3.UP * (.1 if wide else .0), head - Vector3.UP * (.25 if wide else .06), 36.0 if wide else 30.0)
func _cam(p: Vector3, l: Vector3, f: float) -> void:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(l, p, 1)); if r: p = r.position + (l - p).normalized() * .15
	if p.distance_to(l) < .5: p = l + (p - l).normalized() * .5 + Vector3.UP * .3
	g.cam.set_cine(p, l, f)
func _cut(lines: Array, sd: bool, idle := false) -> void:
	if in_talk: return
	while g.hero.st not in ["move", "drive"] and not idle: await get_tree().process_frame
	var ids := []
	for l in lines:
		for m in ([l] if l[0] != "?" else l[2].reduce(func(a, b): return a + b, [])): if m[0] not in ids and m[0] != "?": ids.append(m[0])
	_open(ids); await _lines(lines); _close()
	if not idle: _next(sd)
func _lines(L: Array) -> void:
	for l in L:
		if l[0] == "?":
			_shot("deniz"); var o := []; for x in l[1]: o.append(String(x).replace("{ad}", G.s.name))
			var r: int = await g.ui.say(G.s.name, "", o); r = clampi(r, 0, l[1].size() - 1); if l.size() > 3: G.s.flags[l[3]] = r
			if l[2].size() > r: await _lines(l[2][r])
		else:
			_shot(l[0]); if g.ui._skip: continue
			await g.ui.say(_name(l[0]), String(l[1]).replace("{ad}", G.s.name))
