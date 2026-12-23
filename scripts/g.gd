extends Node
## Player profile: heroes, inventory, progress, settings, persistence.
signal changed(what: String)
signal toast(text: String, icon: String)
const PATH := "user://kayit2.json" # version 1 saves stay untouched in kayit.json
var s := {}
var set_ := {"q": 2, "vol": .8, "mus": .55, "sens": 1.0, "invert": false, "fps": 60, "scale": 1.0, "vsync": true, "shake": true, "touch_scale": 1.0, "flash": true, "auto": true, "upd": true, "gv": 2}
var play_time := 0.0
var no_save := false
var dirty := false; var _t := 0.0

func fresh() -> Dictionary:
	return {"v": 2, "name": "Lâl", "created": false, "party": ["lal"], "own": {"lal": hero_new()}, "items": {"kredi": 2000, "anka_isigi": 480, "cay": 3, "simit": 3, "xp_kitap": 4, "demir_cevher": 20, "demir_kulce": 40, "celik_parca": 0}, "gear": [], "gid": 1, "quest": "b1", "step": 0, "done": [], "side": "", "sstep": 0, "pin": "q", "time": 0.0, "flags": {}, "chests": [], "feathers": [], "lamps": [], "camps": {}, "fac": {"m": [], "t": 0}, "pity": 0, "pity4": 0, "pulls": 0, "lv": 1, "xp": 0, "pos": [], "hour": 9.0, "kills": 0, "bike": false, "daily": {}, "seen": [], "codex": []}
func hero_new() -> Dictionary: return {"lv": 1, "xp": 0, "dup": 0, "wlv": 1, "gear": {}, "sk": 1}

var _shaders: Array = []  # compiled at start so no material waits for a shader mid-frame
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; s = fresh(); load_all()
	if DisplayServer.get_name() != "headless":
		for f in ResourceLoader.list_directory("res://shaders"):
			if f.ends_with(".gdshader"): _shaders.append(load("res://shaders/" + f))
func load_all() -> void:
	if FileAccess.file_exists("user://ayar.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://ayar.json"))
		if d is Dictionary:
			if int(d.get("gv", 1)) < 2: d.erase("q"); d.erase("scale"); d.erase("gv"); detect()
			set_.merge(d, true)
	else: detect()
	for p in [PATH, PATH + ".bak"]:
		if not FileAccess.file_exists(p): continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary and int(d.get("v", 0)) == 2 and d.has("own") and d.has("party"):
			var f := fresh(); f.merge(d, true); s = f; return
## First start: a quality level the graphics chip should carry; Game._pace then fine-tunes the resolution.
func detect() -> void:
	if OS.has_feature("mobile"): set_.q = 1; set_.scale = .8; return
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: set_.q = 2
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: set_.q = 1; set_.scale = .85
		RenderingDevice.DEVICE_TYPE_CPU: set_.q = 0; set_.scale = .7
func save() -> void:
	if no_save: return
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(s)); f.close()
	var d := DirAccess.open("user://")
	if FileAccess.file_exists(PATH): d.copy(PATH, PATH + ".bak")
	d.rename(PATH + ".tmp", PATH); dirty = false
func save_settings() -> void:
	if no_save: return
	var f := FileAccess.open("user://ayar.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(set_))
func _process(dt: float) -> void:
	_t += dt; play_time += dt; if Game.inst and Game.inst.ready_: s.time = float(s.get("time", 0.0)) + dt
	if _t > 20.0: _t = 0.0; if dirty: save()
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_GO_BACK_REQUEST: if s.get("created", false): save()
func touch_(what := "") -> void: dirty = true; changed.emit(what)

# -- items
func has(id: String, n := 1) -> bool: return int(s.items.get(id, 0)) >= n
func count(id: String) -> int: return int(s.items.get(id, 0))
func add(id: String, n: int, note := true) -> void:
	s.items[id] = maxi(0, count(id) + n); touch_("items")
	if note and n > 0: toast.emit("%s  ×%d" % [DB.ITEMS[id].n, n], DB.ITEMS[id].i)
func pay(cost: Dictionary) -> bool:
	for k in cost: if not has(k, int(cost[k])): return false
	for k in cost: s.items[k] = count(k) - int(cost[k])
	touch_("items"); return true

# -- heroes
func model(id: String) -> String: return id
func own(id: String) -> bool: return s.own.has(id)
func hero_name(id: String) -> String: return s.name if id == "lal" else DB.HEROES[id].n
func stats(id: String) -> Dictionary:
	var h: Dictionary = DB.HEROES[id]; var o: Dictionary = s.own.get(id, hero_new()); var lv := int(o.lv); var g := 1.0 + (lv - 1) * .085; var d := {"hp": h.hp * g, "atk": (h.atk * g) * (1.0 + (int(o.wlv) - 1) * .06), "def": h.def * g, "crit": h.crit, "cd": 1.5 + int(o.dup) * .08, "dmg": 1.0 + int(o.dup) * .05 + (int(o.sk) - 1) * .07}
	var sets := {}
	for sl in o.gear:
		for it in s.gear:
			if int(it.id) == int(o.gear[sl]): d[it.st] += it.val * (h[it.st] if it.st != "crit" else 1.0); sets[it.set] = int(sets.get(it.set, 0)) + 1
	for k in sets:
		if sets[k] >= 2: var st: String = DB.SETS[k][1]; d[st] += .12 * (h[st] * g if st != "crit" else .6)
		if sets[k] >= 4: d.dmg += .18
	return d
const BOOK := 380
func up_cost(id: String, k: String) -> Dictionary: var o: Dictionary = s.own[id]; return {"xp_kitap": 1} if k == "xp" else {"yanki_tozu": 4 + int(o.wlv) * 2, "kredi": 800 * int(o.wlv)} if k == "w" else {"cekirdek": int(o.sk), "gumus_parca": 2 * int(o.sk)}
func can_pay(c: Dictionary) -> bool:
	for k in c: if not has(k, int(c[k])): return false
	return true
func can_up(id: String) -> bool: return int(s.own[id].wlv) < 20 and can_pay(up_cost(id, "w")) or int(s.own[id].sk) < 10 and can_pay(up_cost(id, "sk")) or int(s.own[id].lv) < 60 and has("xp_kitap")
func power(id: String) -> int: var d := stats(id); return int(d.atk * 5.0 + d.hp * .35 + d.def * 3.0 + d.crit * 900.0)
func need(lv: int) -> int: return int(190 * pow(lv, 1.22))
func hero_xp(id: String, x: int) -> void:
	var o: Dictionary = s.own[id]; o.xp += x
	while o.lv < 60 and o.xp >= need(int(o.lv)): o.xp -= need(int(o.lv)); o.lv += 1; toast.emit("%s  Sv. %d" % [hero_name(id), int(o.lv)], "▲")
	touch_("heroes")
func gain_xp(x: int) -> void:
	for id in s.party: hero_xp(id, x)
	s.xp += x
	while s.xp >= need(int(s.lv)) * 2: s.xp -= need(int(s.lv)) * 2; s.lv += 1; add("anka_isigi", 160); toast.emit("Ağıt Seviyesi %d" % int(s.lv), "★")
func unlock(id: String) -> bool:
	if own(id): s.own[id].dup = mini(6, int(s.own[id].dup) + 1); touch_("heroes"); return false
	s.own[id] = hero_new(); s.own[id].lv = maxi(1, int(s.own[s.party[0]].lv) - 1)
	if s.party.size() < 4: s.party.append(id)
	touch_("party"); return true
func new_gear(lv: int) -> Dictionary:
	var k: Array = DB.SETS.keys(); var st: String = ["atk", "hp", "def", "crit"].pick_random(); var r := 3 + int(randf() < .35) + int(randf() < .12); var g := {"id": s.gid, "slot": DB.SLOTS.pick_random(), "set": k.pick_random(), "st": st, "r": r, "lv": lv, "val": (.05 + .012 * lv + .03 * (r - 3)) * (.5 if st == "crit" else 1.0)}
	s.gid += 1; s.gear.append(g); touch_("gear"); toast.emit("%s · %s %s" % ["★".repeat(r), g.set, g.slot], "▣"); return g

# -- banner: 0.8% five star, guaranteed at 80, only earned currency
func pull() -> Dictionary:
	if not pay({"anka_isigi": 160}): return {}
	s.pity += 1; s.pity4 += 1; s.pulls += 1; var p5 := .008 + maxf(0.0, (s.pity - 60) * .05); var out := {}
	if randf() < p5 or s.pity >= 80: s.pity = 0; var l := DB.HEROES.keys().filter(func(h): return DB.HEROES[h].star == 5 and h != "lal"); var id: String = l.pick_random(); out = {"hero": id, "new": unlock(id), "r": 5}
	elif randf() < .06 or s.pity4 >= 10:
		s.pity4 = 0
		if randf() < .5: var l := DB.HEROES.keys().filter(func(h): return DB.HEROES[h].star == 4); var id: String = l.pick_random(); out = {"hero": id, "new": unlock(id), "r": 4}
		else: out = {"gear": new_gear(int(s.lv)), "r": 4}
	else: var it: String = ["xp_kitap", "devre", "yanki_tozu", "demir_kulce", "cay"].pick_random(); var n: int = {"xp_kitap": 2, "demir_kulce": 8}.get(it, 4); add(it, n, false); out = {"item": it, "n": n, "r": 3}
	touch_("items"); return out
