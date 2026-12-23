class_name Npcs extends Node3D
## People of Kandilkale: keepers of shops, companions who wait for you, and a crowd that only exists near the player.
const KEEP := [ # id, model, name, x, z, yaw, clip, prompt, what
	["hacer", "halk3", "Hacer Ana", -9.5, 52.0, 130.0, "idle_sera", "Hacer Ana'nın tezgâhına bak", "shop"], ["falci", "halk2", "Kül Falcısı", 10.5, 53.0, 235.0, "idle_nihan", "Kül Falcısı'na danış", "gacha"], ["azra", "azra", "Doktor Azra", -34.0, -14.0, 20.0, "write", "Doktor Azra ile konuş", "talk"], ["ferhun", "ferhun", "Ferhun Usta", -240.0, 109.0, 60.0, "arms", "Ferhun Usta ile konuş", "talk"]]
const SPOT := [[-6, 40, 60, "idle_leyl"], [-4.4, 41.4, 215, "talk"], [7.5, 38.5, 300, "listen"], [9, 37.2, 110, "sit_g"], [13, 48, 260, "pray"], [-13, 44, 90, "shiver"], [-12, 57.5, 160, "sit_g"], [2.6, 59.5, 185, "idle_yaren"], [3.9, 58.6, 260, "talk"], [-5, 100, 80, "idle_mirsa"], [5.4, 118, 270, "sit_g"], [-5.4, 137, 95, "cry"], [5.2, 152, 250, "idle_sera"], [36, -8, 200, "shiver"], [-52, -20, 40, "sit_g"], [48, -4, 180, "listen"], [47, -5.6, 10, "talk"], [-60, -8, 90, "pray"]]
const WALK := [[Vector2(-3, 78), Vector2(-3, 166)], [Vector2(3.4, 164), Vector2(3.4, 80)], [Vector2(-42, -24), Vector2(-42, 0)], [Vector2(-10, 62), Vector2(11, 62)], [Vector2(60, -24), Vector2(34, -24)]]
const TALK := {"": ["Akşam çanından sonra sokakta kalma. Muhafaza sayım yapıyor.", "Bu hafta ekmekteki kül yarıyı geçti. Yarısı undur diye umuyoruz.", "Lamba dün gece titredi. Kimse söylemiyor ama herkes gördü.", "Oğlum Alt Mahzen'de işe alındı. Üç haftadır mektup gelmedi. İş yoğun herhalde.", "Kurtsoylar uğur getirir derdi ninem. Sonra ninemi götürdüler.", "Sen o defterlisin. Adımı yazma, olur mu? Daha değil.", "Sıcak, değil mi? Lamba'nın dibi hep sıcak. Neyle yandığını sormayız."],
	"b7": ["Mahzen'den biri çıkmış diyorlar. Doğruysa neden kimse kapıya koşmuyor?", "Boran nöbetini bırakmış. On yedi yıldır ilk kez kapı üşüyor.", "Kızımın adı on bir numaradaymış. On bir. Ben hâlâ sofraya tabağını koyuyorum.", "Artık lambaya bakamıyorum. Sen bakabiliyor musun?", "Sessiz ol. Duvarlar Naibe'ye çalışıyor.", "Eskiden ısınmak için ona yaklaşırdık. Şimdi uzak duruyoruz. Üşüyoruz."],
	"b14": ["Lamba söndü. Dün gece ilk defa yıldız gördüm. Ağladım, sebebini bilmiyorum.", "Odun topluyoruz. Kapıları yakıyoruz. Kimseyi yakmıyoruz.", "Naibe'yi gömdük. Yarısı tükürdü, yarısı çiçek koydu. Ben ikisini de yaptım.", "Komşum kapımı çaldı. Yirmi yıldır ilk kez. Ateşini paylaşmaya gelmiş.", "Çocuklar karanlıktan korkmuyor. Biz korkuyoruz."],
	"b16": ["Bugün gölgem vardı. Kendi gölgem! Kızım ona basıp güldü.", "Ovada bir şey yeşermiş. Gidip baktım. Yalan değil.", "Defterini okudun mu bize? Bir akşam oku. Adları duymak istiyoruz.", "Ne olacağını bilmiyorum. Yüz yirmi yıldır ilk kez bilmiyorum. Güzel şeymiş."]}
const AZ := {"": "Revirde kırk yatak, yetmiş hasta var. Otuz kişi ayakta ölmeyi bekliyor. Bir şey lazımsa çabuk söyle.", "b7": "Artık on ikinci geceyi saymıyorum. Artık kimse gelip on iki kişi istemiyor. Uyuyabiliyorum. Ne garip.", "b14": "Köz yavaşladı. Durmadı, yavaşladı. Bir hekim için bu, mucizenin kibar hâlidir."}
const FE := {"": "Ocak yandıkça ben de yanarım evlat. Sondajı damarın üstüne kur, bandı fırına ver, gerisini demir bilir.", "b13": "Yüzüme öyle bakma. Yedi kere affettin beni. Sekizinciyi istemeye yüzüm yok."}
var L := []; var _t := 0.0; var _tb := 0.0; var g: Game
func _ready() -> void:
	g = Game.inst
	for k in KEEP: L.append({"id": k[0], "m": k[1], "n": k[2], "x": k[3], "z": k[4], "yaw": deg_to_rad(k[5]), "c": k[6], "t": k[7], "w": k[8], "v": null, "y": NAN})
	var r := RandomNumberGenerator.new(); r.seed = 7
	for i in SPOT.size(): var s: Array = SPOT[i]; L.append({"id": "h%d" % i, "m": "halk%d" % (1 + i % 4), "n": "", "x": float(s[0]), "z": float(s[1]), "yaw": deg_to_rad(s[2]), "c": s[3], "t": "Konuş", "w": "small", "v": null, "y": NAN})
	for i in WALK.size(): var a: Vector2 = WALK[i][0]; L.append({"id": "w%d" % i, "m": "halk%d" % (1 + (i + 2) % 4), "n": "", "x": a.x, "z": a.y, "yaw": 0.0, "c": "walk_relax", "t": "Konuş", "w": "small", "v": null, "y": NAN, "path": WALK[i], "at": r.randf(), "sp": r.randf_range(1.0, 1.35), "dir": 1.0, "stop": 0.0})
	refresh()
func _chap(D: Dictionary) -> Variant:
	var b = D[""]; for k in D: if k != "" and k in G.s.done: b = D[k]
	return b
## Companions with something on their mind wait where their story starts.
func refresh() -> void:
	for n in L: if n.w == "side" and n.v: n.v.queue_free()
	L = L.filter(func(n): return n.w != "side")
	if g.story == null: return
	for id in Quests.SIDE: if g.story.side_open(id): var d: Dictionary = Quests.SIDE[id]; var o := Stage.origin(d.s[0][1]); if o[4] == "": L.append({"id": "s:" + id, "m": d.who, "n": Quests.name_of(d.who), "x": o[0], "z": o[1] , "yaw": deg_to_rad(o[2] + 180.0), "c": DB.HEROES[d.who].idle, "t": "%s ile konuş   ·   %s" % [Quests.name_of(d.who), d.n], "w": "side", "q": id, "v": null, "y": NAN})
func near(p: Vector3) -> Variant:
	if g.world.ote_env: return null
	for n in L: if n.v != null and Vector2(n.x - p.x, n.z - p.z).length() < 2.6 and absf(n.v.position.y - p.y) < 3.0: return {"id": "n:" + n.id, "p": n.v.position, "r": 2.6, "t": n.t, "cb": talk.bind(n), "i": ""}
	return null
func talk(n: Dictionary) -> void:
	var v: CharVisual = n.v; if v == null: return
	var p := g.focus_pos(); n["face"] = atan2(p.x - n.x, p.z - n.z); n["ft"] = 7.0; n["stop"] = 6.0
	match n.w:
		"shop": g.ui.open("shop"); if randf() < .5: g.ui.bark("hacer", ["Al evlat, soğumadan. Parası sonra.", "Zencefilli yok. Zencefil bitti. Dünya da biter, çay bitmez."].pick_random())
		"gacha": g.ui.open("gacha")
		"side": g.story.start_side(n.q); refresh()
		"talk": v.talk(4.0); g.ui.bark(n.id, _chap(AZ if n.id == "azra" else FE)); if n.id == "azra" and G.count("ilac") == 0 and "b6" in G.s.done and not G.s.flags.get("azra_day", 0) == Time.get_date_dict_from_system().day: G.s.flags["azra_day"] = Time.get_date_dict_from_system().day; G.add("ilac", 2)
		_: v.talk(3.0); var a: Array = _chap(TALK); n["k"] = (int(n.get("k", hash(n.id))) + 1) % a.size(); g.ui.bark("halk", a[n.k])
func _process(dt: float) -> void:
	if not g.ready_ or g.hero == null: return
	_t -= dt; var p := g.focus_pos(); var off: bool = g.world.ote_env or g.story != null and g.story.in_talk
	if _t <= 0.0:
		_t = .4; var c := []; var far: float = [34.0, 42.0, 52.0, 62.0][int(G.set_.q)]
		for n in L:
			var d := Vector2(n.x - p.x, n.z - p.z).length() + (0.0 if n.w != "small" else 6.0); if d < far and not off and not (n.id == "azra" and g.raid.size() > 0): c.append([d, n])
		c.sort_custom(func(a, b): return a[0] < b[0]); c = c.slice(0, [5, 7, 10, 13][int(G.set_.q)]); var keep := []; for x in c: keep.append(x[1].id)
		for n in L: if n.v != null and n.id not in keep: n.v.queue_free(); n.v = null
		var made := false
		for x in c:
			var n: Dictionary = x[1]
			if n.v == null and not made and not Net.dedicated: made = true; _make(n) # one body per tick keeps the frame even
			if n.v != null: n.v.lod(0 if x[0] < 9.0 else 1 if x[0] < 20.0 else 2)
	for n in L:
		if n.v == null: continue
		var v: CharVisual = n.v
		if n.get("ft", 0.0) > 0.0:
			n.ft -= dt; v.rotation.y = lerp_angle(v.rotation.y, n.face, 1.0 - exp(-6.0 * dt)); v.look_at = p + Vector3.UP * 1.5
			if n.ft <= 0.0: v.look_at = null
		elif not n.has("path"): v.rotation.y = lerp_angle(v.rotation.y, n.yaw, 1.0 - exp(-4.0 * dt))
		if n.has("path"): _walk(n, v, dt)
	_tb -= dt
	if _tb <= 0.0 and not off and combat_quiet(): # overheard in passing
		_tb = randf_range(26, 48); for n in L: if n.v != null and n.w == "small" and Vector2(n.x - p.x, n.z - p.z).length() < 7.0: n.v.talk(2.5); g.ui.bark("halk", _chap(TALK).pick_random()); break
func combat_quiet() -> bool: return g.combat_t <= 0.0 and g.ui != null and g.ui._barks.is_empty()
func _make(n: Dictionary) -> void:
	var v := CharVisual.new(); add_child(v); v.setup(n.m); if is_nan(n.y): n.y = g.world.floor_at(Vector3(n.x, 0, n.z), g.world.height(n.x, n.z))
	v.position = Vector3(n.x, n.y, n.z); v.rotation.y = n.yaw; if not v.has(n.c): n.c = "idle_leyl"
	v.play(n.c, 0.0, randf_range(.92, 1.06), randf() * v.clen(n.c)); n.v = v
func _walk(n: Dictionary, v: CharVisual, dt: float) -> void:
	if n.stop > 0.0:
		n.stop -= dt; v.play("idle_leyl", .3); if n.stop <= 0.0: v.play("walk_relax", .3, n.sp)
		return
	var a: Vector2 = n.path[0]; var b: Vector2 = n.path[1]; var len := a.distance_to(b); n.at += n.dir * n.sp * dt / len
	if n.at >= 1.0 or n.at <= 0.0: n.at = clampf(n.at, 0, 1); n.dir = -n.dir; n.stop = randf_range(2, 6)
	var q := a.lerp(b, n.at); n.x = q.x; n.z = q.y; n["yt"] = float(n.get("yt", 0.0)) - dt
	if n.yt <= 0.0: n.yt = .25; n["ty"] = g.world.floor_at(Vector3(q.x, 0, q.y), v.position.y)
	var d: Vector2 = (b - a) * n.dir; v.position = Vector3(q.x, lerpf(v.position.y, n.get("ty", v.position.y), 1.0 - exp(-10.0 * dt)), q.y); v.rotation.y = lerp_angle(v.rotation.y, atan2(d.x, d.y), 1.0 - exp(-5.0 * dt)); if v.cur != "walk_relax": v.play("walk_relax", .3, n.sp)
