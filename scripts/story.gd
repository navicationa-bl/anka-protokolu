class_name Story extends Node3D
## Runs the missions of Quests, plays scenes through Stage and keeps the player pointed at the next thing.
var g: Game: get = _g
func _g() -> Game: return Game.inst
var stage: Stage; var music := ""; var in_talk := false; var wave := {"q": "", "s": ""}; var wt := {"q": 0.0, "s": 0.0}; var timer := {"q": 0.0, "s": 0.0}; var _t := 0.0; var _busy := false
func _ready() -> void: stage = Stage.new(); add_child(stage)
# k is "q" for the main story and "s" for a companion's story
func quest(k := "q") -> Dictionary: return Quests.Q.get(G.s.quest, {}) if k == "q" else Quests.SIDE.get(G.s.get("side", ""), {})
func idx(k := "q") -> int: return int(G.s.get("step" if k == "q" else "sstep", 0))
func step(k := "q") -> Array: var a := quest(k); return a.s[idx(k)] if a.size() and idx(k) < a.s.size() else []
func pinned() -> String: return "s" if G.s.get("pin", "") == "s" and G.s.get("side", "") != "" else "q"
func begin() -> void:
	G.touch_("quest"); _restore(); _enter("q"); if G.s.get("side", "") != "": _enter("s")
func _restore() -> void: # a save made inside a story set goes back to that set
	for i in range(idx() - 1, -1, -1):
		var s: Array = quest().s[i] if quest().size() else []; if s.is_empty() or s[0] == "home": return
		if s[0] == "set": _to_set(s); return
func done(id: String) -> bool: return id in G.s.done

# ---------------------------------------------------------------- stepping
func _enter(k: String) -> void:
	var s := step(k); if s.is_empty(): return
	timer[k] = 0.0; wave[k] = ""
	match s[0]:
		"cut": _cut.call_deferred(s[1], k)
		"say": if g.ui: g.ui.bark(s[1], s[2].replace("{ad}", G.s.name))
	match s[0]:
		"say": _next(k, true)
		"bike": G.s.bike = true; g.callout("Kor motoru senin  ·  [X]", "kor"); _next(k, true)
		"give": G.add(s[1], int(s[2])); _next(k, true)
		"set": _to_set(s); _next(k, true)
		"home": _home(s); _next(k, true)
		"stat": G.s.flags["st_" + k] = 0
		"go": if s.size() > 5: timer[k] = float(s[5])
func _to_set(s: Array) -> void: g.world.use_set(s[1]); g.world.mood_force = s[1]; g.hero.teleport(g.world.set_org() + Vector3(s[2], .3, s[3]), deg_to_rad(s[4]))
func _home(s: Array) -> void: g.world.use_set(""); g.world.mood_force = ""; var p := Vector3(s[1], 0, s[2]); p.y = g.world.floor_at(p, g.world.height(p.x, p.z)) + .2; g.hero.teleport(p, deg_to_rad(s[3]))
func _next(k: String, quiet := false) -> void:
	if k == "q": G.s.step = idx(k) + 1
	else: G.s.sstep = idx(k) + 1
	wave[k] = ""; if not quiet: Sfx.play("step_done", -6.0)
	if step(k).is_empty(): _complete(k)
	else: _enter(k)
	G.touch_("quest"); G.save()
func _complete(k: String) -> void:
	var a := quest(k); if a.is_empty(): return
	var id: String = G.s.quest if k == "q" else G.s.side; if not id in G.s.done: G.s.done.append(id)
	for r in a.rew: G.add(r, int(a.rew[r]))
	G.gain_xp(int(G.need(int(G.s.own[G.s.party[0]].lv)) * (.62 if k == "q" else .5))); Sfx.play("quest"); g.hero.revive_all(); if g.ui: g.ui.quest_done(a.n, k == "q")
	if k == "s": G.s.side = ""; G.s.sstep = 0; G.s.pin = "q"
	else:
		G.s.quest = a.next; G.s.step = 0
		if a.next != "": var nq: String = a.next; get_tree().create_timer(3.8).timeout.connect(func(): if G.s.quest == nq and G.s.step == 0: if g.ui: g.ui.chapter(quest().ch, quest().n); _enter("q"))
	if g.npcs: g.npcs.refresh()
func start_side(id: String) -> void: G.s.side = id; G.s.sstep = 0; G.s.pin = "s"; if g.ui: g.ui.chapter("Yoldaş Hikâyesi", Quests.SIDE[id].n); _enter("s"); G.touch_("quest")
func side_open(id: String) -> bool: var a: Dictionary = Quests.SIDE[id]; return a.req in G.s.done and not id in G.s.done and G.s.get("side", "") == "" and not in_talk
func _cut(id: String, k: String) -> void:
	while in_talk or g.hero.st in ["dead", "zip"] or not g.ready_: await get_tree().create_timer(.2).timeout
	if step(k).size() < 2 or step(k)[1] != id: return
	in_talk = true; g.clear_tag("*"); await stage.run(id); in_talk = false; _next(k, true); if step(k).is_empty() or step(k)[0] != "cut": if g.ui: g.ui.blackout(false, .7)

# ---------------------------------------------------------------- where and what
func pos_of(s: Array) -> Variant:
	if s.is_empty(): return null
	match s[0]:
		"cut": var o := Stage.origin(s[1]); return null if o[4] != "" else _gp(o[0], o[1])
		"go": return _gp(s[1], s[2])
		"kill", "boss": var n := 3 if s[0] == "kill" else 2; return _gp(s[n], s[n + 1])
		"lamp": for l in g.lamps: if l.id == s[1]: return l.p
		"raid": return g.world.pt("factory")
		"stat", "have": return g.world.pt("factory") if g.focus_pos().distance_to(g.world.pt("factory")) > 70.0 else null
	return null
func _gp(x: float, z: float) -> Vector3: return Vector3(x, 0, z) + g.world.set_org() if g.world.set_ != "" else Vector3(x, g.world.height(x, z), z)
func marker() -> Variant: return null if in_talk else pos_of(step(pinned()))
func desc(k: String) -> String:
	var s := step(k); if s.is_empty(): return ""
	match s[0]:
		"go": return s[4] + ("   %d sn" % ceili(timer[k]) if s.size() > 5 and timer[k] > 0.0 else "")
		"kill": var n := g.count_tag("q:" + s[1]); return s[5] + ("   (%d kaldı)" % n if n > 0 else "")
		"boss": return s[4]
		"lamp": return s[2]
		"stat": return "%s   (%d/%d)" % [s[3], mini(int(G.s.flags.get("st_" + k, 0)), s[2]), s[2]]
		"have": return "%s   (%d/%d)" % [s[3], mini(G.count(s[1]), s[2]), s[2]]
		"raid": return s[2] + ("" if g.core.on else "   (ocağa yaklaş)")
	return "…"
func track() -> Array: var k := pinned(); var a := quest(k); return [] if a.is_empty() else [a.n, desc(k), a.get("ch", "Yoldaş Hikâyesi")]
func camp_open(id: String) -> bool: # free camps stay quiet around a story fight
	for c in g.world.pts.camps:
		if c.id != id: continue
		for k in ["q", "s"]: var p = pos_of(step(k)); if p is Vector3 and Vector2(p.x - c.p[0], p.z - c.p[2]).length() < 60.0: return false
	return not in_talk
func can_save() -> bool: return not in_talk and not step().is_empty() or G.s.quest == ""

# ---------------------------------------------------------------- watching
func _process(dt: float) -> void:
	if not g.ready_ or in_talk or g.hero == null: return
	for k in ["q", "s"]:
		wt[k] += dt; if timer[k] > 0.0: timer[k] -= dt; if timer[k] <= 0.0: _late(k)
	_t -= dt; if _t > 0.0: return
	_t = .2; var p := g.focus_pos(); if g.hero.st == "dead": return
	for k in ["q", "s"]:
		var s := step(k); if s.is_empty(): continue
		match s[0]:
			"go":
				if timer[k] < 0.0: continue
				var t: Vector3 = pos_of(s); if Vector2(p.x - t.x, p.z - t.z).length() < float(s[3]) + (4.0 if g.bike else 0.0) and absf(p.y - t.y) < 26.0: _next(k); return
			"lamp": if s[1] in G.s.lamps: _next(k); return
			"have": if G.has(s[1], int(s[2])): G.add(s[1], -int(s[2]), false); _next(k); return
			"stat": if int(G.s.flags.get("st_" + k, 0)) >= int(s[2]): _next(k); return
			"kill": if _fight(k, "q:" + s[1], s[2], pos_of(s), 34.0, p): _next(k); return
			"boss": if _fight(k, "q:" + s[1], [s[1]], pos_of(s), 46.0, p): _next(k); return
			"raid":
				if not g.core.on and p.distance_to(g.core.position) < 48.0 and g.raid.is_empty() and wt[k] > 6.0:
					wt[k] = 0.0; if Net.is_host(): g.start_raid(int(s[1]), level(k))
					else: g.note("Baskını oda sahibi başlatabilir")
func level(k: String) -> int: var a := quest(k); return clampi(int(G.s.own[G.s.party[0]].lv), int(a.get("lv", 1)), int(a.get("lv", 1)) + 3)
## Spawns the group once somebody is near; true when it has been beaten. Only a kill made here counts.
func _fight(k: String, tag: String, types: Array, c: Vector3, r: float, p: Vector3) -> bool:
	var d := Vector2(p.x - c.x, p.z - c.z).length()
	if wave[k] != tag:
		if d < r and (g.world.set_ == "" or absf(p.y - c.y) < 60.0): wave[k] = tag; wt[k] = 0.0; if g.count_tag(tag) == 0: Net.request_wave(types, c + Vector3(0, .3, 0), level(k), tag)
		return false
	if wt[k] < 1.6: return false
	var n := g.count_tag(tag)
	if n > 0 and d > 110.0 and Net.is_host(): g.clear_tag(tag); wave[k] = ""; return false
	return n == 0
func _late(k: String) -> void: # the chase got away: back to its start
	timer[k] = 0.0; g.note("İzini kaybettin. Baştan dene."); var i := idx(k); while i > 0 and quest(k).s[i - 1][0] == "go" and quest(k).s[i - 1].size() > 5: i -= 1
	if k == "q": G.s.step = i
	else: G.s.sstep = i
	_enter(k); G.touch_("quest")
func on_stat(n: String, c: int) -> void:
	for k in ["q", "s"]:
		var s := step(k); if s.is_empty(): continue
		if s[0] == "raid" and n == "raid": _next(k); return
		if s[0] == "stat" and s[1] == n: G.s.flags["st_" + k] = int(G.s.flags.get("st_" + k, 0)) + c; G.touch_("quest")
func on_kill(_e: Enemy) -> void: G.touch_("quest")
func boss_phase(e: Enemy, n: int) -> void:
	var L: Dictionary = {"canbasi": ["canbasi", "Çan çaldım, sen geldin! Çan çaldım, SEN YAKTIN!"], "ejder": ["tomris", "Gözlerine bak! Hâlâ beni arıyor!"], "aras": ["aras", "Kızım boşuna yanmadı! BOŞUNA OLAMAZ!"], "mina": ["mina", "Abla, sağımdan gel. Orayı korumuyorum. Bilerek."], "suveyda": ["suveyda", "Kırk bin iki yüz altı! Yenisini sen say!"], "anka": ["anka", "HATIRLA. SEN DE ÜŞÜYORDUN."]}
	if L.has(e.type) and g.ui and n == 2: g.ui.bark(L[e.type][0], L[e.type][1])
## Every fall in the same story fight makes the next try a little kinder.
var falls := {}
func mercy() -> float:
	for k in wave: if wave[k] != "" and falls.has(wave[k]): return minf(4.0, falls[wave[k]]) * .12
	return 0.0
func respawn() -> bool: # fall in a story fight: get up right next to it
	for k in ["q", "s"]:
		var s := step(k); if s.is_empty() or not s[0] in ["kill", "boss"]: continue
		var c: Vector3 = pos_of(s); if Vector2(g.hero.global_position.x - c.x, g.hero.global_position.z - c.z).length() > 90.0: continue
		if Net.is_host() and Net.count() == 1: g.clear_tag("q:" + s[1])
		var tg: String = "q:" + s[1]; falls[tg] = int(falls.get(tg, 0)) + 1; var pc := mini(4, falls[tg]) * 12; g.note.call_deferred("Mina'nın nefesi seninle: verdiğin hasar +%%%d, aldığın hasar −%%%d" % [pc, pc])
		wave[k] = ""; wt[k] = 0.0; var q := c
		for a in 16: # a free spot around the fight, outside the first swing
			var b := a * TAU / 16.0 + (PI if g.world.set_ == "mahzen" else 0.0); var t := c + Vector3(sin(b), 0, cos(b)) * 15.0; if g.world.set_ == "mahzen": t = c + Vector3(0, 0, 13.0)
			t.y = g.world.floor_at(t, c.y); if absf(t.y - c.y) < 3.0 and g.free_at(t): q = t; break
		g.hero.teleport(q + Vector3.UP * .2, atan2(c.x - q.x, c.z - q.z)); return true
	return false
