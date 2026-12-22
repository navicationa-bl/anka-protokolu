extends Node
## Online co-op. The host (or a dedicated server) owns enemies, time and weather; each player owns their own hero.
signal status(text: String)
signal roster()
signal chat(who: String, text: String)
signal lan(list: Array)
const PORT := 24760; const DISC := 24761; const VER := 2; const MAXP := 16
var online := false; var peers := {}; var puppets := {}; var code := ""; var ext_ip := ""; var dedicated := false; var _ws := false
var _t := 0.0; var _te := 0.0; var _tw := 0.0; var _udp: PacketPeerUDP; var _tl := 0.0; var _lan := {}; var _seen := {}; var _upnp: Thread; var _flood := {}
const EK := ["yanki_avci", "yanki_buyucu", "yanki_dev", "naip_muhafizi", "drone", "sentinel", "spider", "kolos", "dragon", "gumus_maske", "kaiju", "anka"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 60
	multiplayer.peer_connected.connect(func(id): if is_host(): status.emit("Bağlantı geldi"); rpc_id(id, "c_hello", VER))
	multiplayer.peer_disconnected.connect(_gone); multiplayer.connected_to_server.connect(func(): status.emit("Bağlandı")); multiplayer.connection_failed.connect(func(): leave(); status.emit("Bağlantı kurulamadı")); multiplayer.server_disconnected.connect(func(): leave(); status.emit("Sunucu kapandı"))
func is_host() -> bool: return not online or multiplayer.is_server()
func count() -> int: return 1 if not online else maxi(1, peers.size() + (0 if dedicated else 1) - (0 if is_host() else 1) + (0 if is_host() else 1))
func my_id() -> int: return multiplayer.get_unique_id() if online else 1

# ---------------------------------------------------------------- session
func host(port := PORT, ws := false) -> bool:
	leave(); var p: MultiplayerPeer; var e := OK
	if ws: var w := WebSocketMultiplayerPeer.new(); e = w.create_server(port); p = w
	else: var n := ENetMultiplayerPeer.new(); e = n.create_server(port, MAXP); p = n
	if e != OK: status.emit("Oda açılamadı (port %d meşgul olabilir)" % port); return false
	multiplayer.multiplayer_peer = p; online = true; _ws = ws; var ip := lan_ip(); code = encode(ip, port); status.emit("Oda açık — kod: " + code); roster.emit()
	if not dedicated and not ws: _start_map(port)
	return true
var _router: UPNP; var _rport := 0; var _renew := 0.0
func _start_map(port: int) -> void:
	if _upnp:
		if _upnp.is_alive(): return
		_upnp.wait_to_finish()
	_renew = 5400.0; _upnp = Thread.new(); _upnp.start(_map_port.bind(port))
func _map_port(port: int) -> void: # ask the home router for a forward so friends outside the LAN can join
	var u := UPNP.new()
	if u.discover(2000, 2) == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		u.add_port_mapping(port, port, "Anka Protokolu", "UDP", 7200); _router = u; _rport = port; var ip := u.query_external_address()
		if ip != "": call_deferred("_mapped", ip, port)
func _mapped(ip: String, port: int) -> void: ext_ip = ip; code = encode(ip, port); status.emit("İnternet kodu hazır: " + code); roster.emit()
func join(addr: String) -> bool:
	leave(); addr = addr.strip_edges(); var p: MultiplayerPeer; var e := OK
	if addr.begins_with("ws://") or addr.begins_with("wss://"): var w := WebSocketMultiplayerPeer.new(); e = w.create_client(addr); p = w
	else:
		var ip := addr; var port := PORT
		if not addr.contains("."):
			var q := decode(addr)
			if q.is_empty(): status.emit("Kod geçersiz"); return false
			else: ip = q[0]; port = q[1]
		elif addr.contains(":"): ip = addr.get_slice(":", 0); port = int(addr.get_slice(":", 1))
		var n := ENetMultiplayerPeer.new(); e = n.create_client(ip, port); p = n
	if e != OK: status.emit("Adres geçersiz"); return false
	multiplayer.multiplayer_peer = p; online = true; status.emit("Bağlanılıyor…"); return true
func leave() -> void:
	if _upnp and not _upnp.is_alive(): _upnp.wait_to_finish(); _upnp = null
	if _router and _upnp == null: var r := _router; var q := _rport; _router = null; _upnp = Thread.new(); _upnp.start(func(): r.delete_port_mapping(q, "UDP"))
	if online: multiplayer.multiplayer_peer.close(); multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false; peers.clear(); code = ""; ext_ip = ""
	for k in puppets: if is_instance_valid(puppets[k]): puppets[k].queue_free()
	puppets.clear(); _seen.clear()
	if Game.inst: Game.inst.clear_puppet_enemies()
	roster.emit()
func _exit_tree() -> void:
	if _upnp: _upnp.wait_to_finish()
	if _router: _router.delete_port_mapping(_rport, "UDP")
func _gone(id: int) -> void:
	if peers.has(id): chat.emit("", "%s ayrıldı" % peers[id].n); peers.erase(id)
	if puppets.has(id): puppets[id].queue_free(); puppets.erase(id)
	if online and multiplayer.is_server(): rpc("c_left", id)
	roster.emit()
func lan_ip() -> String:
	for a in IP.get_local_addresses(): if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."): return a
	return "127.0.0.1"
const AB := "0123456789ABCDEFGHJKLMNPQRSTUVWXYZ"
static func encode(ip: String, port: int) -> String:
	var v := 0; for x in ip.split("."): v = v * 256 + int(x)
	v = v * 65536 + port; var s := ""
	while v > 0: s = AB[v % 34] + s; v = int(v / 34)
	return s
static func decode(c: String) -> Array:
	var v := 0
	for ch in c.to_upper().strip_edges():
		var i := AB.find(ch)
		if i < 0: return []
		else: v = v * 34 + i
	var port := v % 65536; v = int(v / 65536); return ["%d.%d.%d.%d" % [(v >> 24) & 255, (v >> 16) & 255, (v >> 8) & 255, v & 255], port] if port > 0 else []

# ---------------------------------------------------------------- LAN discovery
func scan(on: bool) -> void:
	if _udp: _udp.close(); _udp = null
	_lan.clear()
	if on: _udp = PacketPeerUDP.new(); if _udp.bind(DISC) != OK: _udp = null
func _lan_tick(dt: float) -> void:
	_tl -= dt
	if _tl > 0: return
	_tl = 1.0
	if online and is_host() and not _ws: var u := PacketPeerUDP.new(); u.set_broadcast_enabled(true); u.set_dest_address("255.255.255.255", DISC); u.put_packet(JSON.stringify({"anka": VER, "n": G.s.name, "c": count(), "p": PORT}).to_utf8_buffer()); u.close()
	if _udp:
		while _udp.get_available_packet_count() > 0: var b := _udp.get_packet(); var ip := _udp.get_packet_ip(); var j = JSON.parse_string(b.get_string_from_utf8()) if b.size() < 400 else null; if j is Dictionary and j.get("anka", 0) == VER: _lan[ip] = {"ip": ip, "n": str(j.get("n", "?")).left(20), "c": int(j.get("c", 1)), "p": int(j.get("p", PORT))}
		lan.emit(_lan.values())

# ---------------------------------------------------------------- tick
func _process(dt: float) -> void:
	_lan_tick(dt)
	if not online or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return
	_t -= dt; _te -= dt; _tw -= dt; var g := Game.inst
	if _router: _renew -= dt; if _renew < 0.0: _start_map(_rport)
	if g == null or not g.ready_: return
	if _t < 0.0 and g.hero: _t = .066; rpc("p_state", g.hero_state())
	if is_host():
		if _te < 0.0: _te = .1; _send_enemies(g)
		if _tw < 0.0: _tw = 4.0; rpc("c_world", World.inst.hour, World.inst.weather)
	else:
		for id in _seen.keys(): _seen[id] += dt; if _seen[id] > 1.6: _seen.erase(id); var e: Node3D = g.enemy_by_id(id); if e and e.alive(): e.queue_free()
func _send_enemies(g: Node) -> void:
	for pid in peers:
		if not puppets.has(pid): continue
		var c: Vector3 = puppets[pid].global_position; var a := PackedFloat32Array()
		for e in g.get_tree().get_nodes_in_group("enemy"):
			if e.alive() and e.global_position.distance_to(c) < 150.0 and a.size() < 400: a.append_array([e.nid, EK.find(e.type), e.lv, e.global_position.x, e.global_position.y, e.global_position.z, e.rotation.y, e.nspd, e.hp, e.mhp, e.poise, e.tagn])
		rpc_id(pid, "c_enemies", a)
@rpc("authority", "unreliable_ordered", "call_remote", 1) func c_enemies(a: PackedFloat32Array) -> void:
	var g := Game.inst
	if g == null or not g.ready_ or a.size() % 12 != 0: return
	for i in range(0, a.size(), 12):
		var id := int(a[i]); var k := int(a[i + 1]); if k < 0 or k >= EK.size(): continue
		_seen[id] = 0.0; var p := Vector3(a[i + 3], a[i + 4], a[i + 5]); var e: Node3D = g.enemy_by_id(id)
		if e == null: e = g.make_enemy(EK[k], int(a[i + 2]), id, p, a[i + 6]); e.puppet = true; e.tagn = int(a[i + 11])
		if e.st == "dead": continue
		e.npos = p; e.nyaw = a[i + 6]; e.nspd = a[i + 7]; e.mhp = a[i + 9]; e.hp = a[i + 8]; e.poise = a[i + 10]
@rpc("authority", "reliable") func c_world(h: float, w: String) -> void: if World.inst: World.inst.hour = h; World.inst.weather = w; World.inst.weather_timer = 999.0

# ---------------------------------------------------------------- players
@rpc("authority", "reliable") func c_hello(v: int) -> void:
	if v != VER: status.emit("Sunucu sürümü farklı"); leave(); return
	rpc_id(1, "s_join", G.s.name); status.emit("Çevrimiçi")
@rpc("any_peer", "reliable") func s_join(n: String) -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id(); n = clean(n, 20); peers[id] = {"n": n if n != "" else "Yolcu"}; for k in peers: rpc_id(id, "c_joined", k, peers[k].n)
	if not dedicated: rpc_id(id, "c_joined", 1, G.s.name)
	rpc("c_joined", id, peers[id].n); chat.emit("", "%s katıldı" % peers[id].n); roster.emit()
@rpc("authority", "reliable") func c_joined(id: int, n: String) -> void: if id != my_id() and not peers.has(id): peers[id] = {"n": n}; chat.emit("", "%s bölgede" % n); roster.emit()
@rpc("authority", "reliable") func c_left(id: int) -> void: _gone(id)
@rpc("any_peer", "unreliable_ordered", "call_remote", 2) func p_state(s: Array) -> void:
	var id := multiplayer.get_remote_sender_id(); var g := Game.inst
	if g == null or not g.ready_ or not peers.has(id) or s.size() != 9 or not s[0] is Vector3 or not (s[0] as Vector3).is_finite(): return
	if not puppets.has(id): var p := Remote.new(); p.pname = peers[id].n; g.add_child(p); p.global_position = s[0]; puppets[id] = p
	puppets[id].apply(s)
func slash(id: String, k: String, th: float) -> void: if online: rpc("p_slash", id, k, th)
@rpc("any_peer", "unreliable") func p_slash(id: String, k: String, th: float) -> void: var w := multiplayer.get_remote_sender_id(); if puppets.has(w) and DB.HEROES.has(id) and DB.STRIKE.has(k): puppets[w].slash(id, k, clampf(th, .02, 1.0))

# ---------------------------------------------------------------- combat replication
func enemy_attack(e: Node3D, i: int, tp: Vector3) -> void: e.begin_attack(i, tp); if online: rpc("c_attack", e.nid, i, tp)
@rpc("authority", "reliable") func c_attack(id: int, i: int, tp: Vector3) -> void: var e: Node3D = Game.inst.enemy_by_id(id) if Game.inst else null; if e: e.begin_attack(i, tp)
func enemy_state(e: Node3D, s: String) -> void: e.on_state(s); if online: rpc("c_estate", e.nid, s)
@rpc("authority", "reliable") func c_estate(id: int, s: String) -> void: var e: Node3D = Game.inst.enemy_by_id(id) if Game.inst else null; if e: e.on_state(s)
func hit(id: int, a: float, po: float) -> void: rpc_id(1, "s_hit", id, a, po)
@rpc("any_peer", "reliable") func s_hit(id: int, a: float, po: float) -> void:
	if not multiplayer.is_server() or not is_finite(a) or not is_finite(po): return
	var e: Node3D = Game.inst.enemy_by_id(id) if Game.inst else null; var p: int = multiplayer.get_remote_sender_id()
	if e and puppets.has(p) and puppets[p].global_position.distance_to(e.global_position) < 60.0: e.apply(clampf(a, 0, 250000), clampf(po, 0, 250))
func effect(id: int, k: String, s: float, v: float) -> void: rpc_id(1, "s_effect", id, k, s, v)
@rpc("any_peer", "reliable") func s_effect(id: int, k: String, s: float, v: float) -> void: if multiplayer.is_server() and k in ["shred", "freeze", "dot"]: var e: Node3D = Game.inst.enemy_by_id(id); if e: e.effect(k, clampf(s, 0, 10), clampf(v, 0, 60000))
func request_wave(types: Array, p: Vector3, lv: int, tag: String) -> void:
	if is_host(): Game.inst.spawn_wave(types, p, lv, tag)
	else: rpc_id(1, "s_wave", types, p, lv, tag)
@rpc("any_peer", "reliable") func s_wave(types: Array, p: Vector3, lv: int, tag: String) -> void:
	if multiplayer.is_server() and types.size() <= 8 and get_tree().get_nodes_in_group("enemy").size() < 90 and types.all(func(x): return DB.ENEMIES.has(x)): Game.inst.spawn_wave(types, p, clampi(lv, 1, 60), tag.left(24))

# ---------------------------------------------------------------- chat
static func clean(s: String, n: int) -> String: return s.replace("[", "(").replace("]", ")").replace("\n", " ").strip_edges().left(n)
func say(t: String) -> void:
	t = clean(t, 160); if t == "": return
	if online:
		if multiplayer.is_server(): chat.emit(G.s.name, t); rpc("c_chat", G.s.name, t)
		else: rpc_id(1, "s_chat", t)
	else: chat.emit(G.s.name, t)
@rpc("any_peer", "reliable") func s_chat(t: String) -> void:
	var id := multiplayer.get_remote_sender_id(); var now := Time.get_ticks_msec()
	if not multiplayer.is_server() or not peers.has(id) or now - int(_flood.get(id, 0)) < 500: return
	_flood[id] = now; t = clean(t, 160); chat.emit(peers[id].n, t); rpc("c_chat", peers[id].n, t)
@rpc("authority", "reliable") func c_chat(n: String, t: String) -> void: chat.emit(n, t)
