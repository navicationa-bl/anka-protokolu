extends Node
## Co-op check: joins, walks, chats, asks for a wave and fights it. args: net=<addr:port> name=<n>
var g: Game; var t := 0.0; var sent := false; var bt := 0; var said := {}; var k0 := -1
func P(x: float, z: float) -> Vector3: return Vector3(x, g.world.height(x, z) + .3, z)
func say(s: String) -> void: print("NET %s %5.1f %s" % [G.s.name, t, s])
func once(k: String, s: String) -> void: if not said.has(k): said[k] = 1; say(s)
func _ready() -> void:
	g = Game.inst; process_mode = Node.PROCESS_MODE_ALWAYS; G.s.name = g.args.get("name", "A"); Net.status.connect(func(x): say("status: " + x)); Net.chat.connect(func(w, x): say("chat %s: %s" % [w, x]))
func _process(dt: float) -> void:
	if not g.ready_ or g.hero == null: return
	t += dt; Inp.bot = true; g.hero.god = true; g.story.in_talk = false
	if t > 1.0 and not said.has("join"): once("join", "joining"); Net.join(g.args.net) if g.args.net != "host" else Net.host(int(g.args.get("port", "24790")))
	if t > 5.0 and not said.has("go"): once("go", "peers=%s puppets=%d id=%d" % [Net.peers, Net.puppets.size(), Net.my_id()]); Net.say("selam ben " + G.s.name); g.hero.teleport(P(-60 + (3 if G.s.name == "B" else 0), 330))
	if t > 7.0 and G.s.name == "B" and not said.has("w"): once("w", "wave"); Net.request_wave(DB.ENEMIES.keys().slice(0, 6), P(-50, 326), 4, "nt"); Net.request_wave(DB.ENEMIES.keys().slice(6, 12), P(-40, 332), 4, "nt")
	var E := Enemy.all.filter(func(e): return e.alive()); if t > 9.0 and E.size(): once("see", "sees %s" % [E.map(func(e): return "%d:%s hp=%d puppet=%s" % [e.nid, e.type, e.hp, e.puppet])])
	if t > 9.0 and E.size():
		var e: Node3D = E[0]; var to: Vector3 = (e.global_position - g.hero.global_position) * Vector3(1, 0, 1); g.hero.cam.lock = e; g.hero.cam.yaw = atan2(-to.x, -to.z); Inp.bot_move = Vector2(0, -1) if to.length() > 2.2 else Vector2.ZERO; bt += 1; if bt % 12 == 0: Inp.tap("attack")
		if to.length() > 40: g.hero.teleport(e.global_position + Vector3(3, .4, 0))
	else: Inp.bot_move = Vector2.ZERO
	if int(t) % 10 == 0 and int(t - dt) != int(t): say("enemies=%s puppets=%s" % [E.map(func(e): return "%d hp=%d st=%s" % [e.nid, e.hp, e.st]), Net.puppets.keys().map(func(k): return "%s@%s hero=%s" % [k, Net.puppets[k].global_position.round(), Net.puppets[k].get("cur") if "cur" in Net.puppets[k] else "?"])])
	if t > float(g.args.get("limit", "45")): say("END peers=%d" % [Net.peers.size()]); Net.leave(); get_tree().quit()
