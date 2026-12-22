class_name Remote extends CharacterBody3D
## Another player seen over the network.
var pname := ""; var vis: CharVisual; var hid := ""; var np := Vector3.ZERO; var ny := 0.0; var veh := ""; var car: Node3D; var hpf := 1.0; var lab: Label3D; var wings: AnkaWings
func _ready() -> void:
	collision_layer = 0; collision_mask = 0; add_to_group("target")
	if not Fx.ok(): return
	lab = Label3D.new(); lab.text = pname; lab.font = UiKit.font("semi"); lab.font_size = 44; lab.outline_size = 12; lab.pixel_size = .0045; lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lab.modulate = Color(.65, .88, 1); lab.position.y = 2.15; add_child(lab)
func targetable() -> bool: return hpf > 0.0
func hurt(_a: float, _b: Vector3, _c := 0.0, _d := false, _e: Node3D = null) -> void: pass
func apply(s: Array) -> void: # [pos, yaw, hero, anim, speed, weapon, vehicle, hp, glide]
	np = s[0]; ny = float(s[1]); hpf = clampf(float(s[7]), 0, 1); var h := str(s[2])
	if DisplayServer.get_name() == "headless": return
	if h != hid and ResourceLoader.exists("res://assets/chars/%s.glb" % h.validate_filename()):
		hid = h; if vis: vis.queue_free()
		vis = CharVisual.new(); add_child(vis); vis.setup(h); vis.equip(DB.HEROES["deniz" if h.begins_with("deniz") else h].w if DB.HEROES.has("deniz" if h.begins_with("deniz") else h) else "")
	if vis and _busy <= 0.0: vis.play(str(s[3]), .15, clampf(float(s[4]), .05, 4.0))
	if vis: vis.show_weapon(bool(s[5]))
	if str(s[6]) != veh:
		veh = str(s[6]); if car: car.queue_free(); car = null
		if veh in ["car", "van", "bus", "truck"]: car = Vehicle.visual(veh, Color(.05, .22, .5)); add_child(car)
	if vis: vis.visible = veh == "" or veh == "car"; vis.position = Vector3(.36, -.28, -.1) if veh == "car" else Vector3.ZERO
	if bool(s[8]) and wings == null: wings = AnkaWings.new(); add_child(wings); wings.position = Vector3(0, 1.32, -.14)
	if wings: wings.show_w(bool(s[8]))
func slash(id: String, k: String, th: float) -> void:
	if vis: vis.strike(DB.STRIKE[k], th, th + .32); _busy = th + .28
	Sfx.at("swing", global_position, -8.0); var tw := create_tween(); tw.tween_interval(maxf(.01, th - .04)); tw.tween_callback(func(): Hero.Fx_strike(global_position, Basis(Vector3.UP, rotation.y), k, DB.HEROES[id].el, 3.4, false))
var _busy := 0.0
func _physics_process(dt: float) -> void: _busy -= dt; global_position = global_position.lerp(np, 1.0 - exp(-12.0 * dt)) if global_position.distance_to(np) < 25 else np; rotation.y = lerp_angle(rotation.y, ny, 1.0 - exp(-12.0 * dt))
