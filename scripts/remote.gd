class_name Remote extends CharacterBody3D
## Another player seen over the network.
var pname := ""; var vis: CharVisual; var hid := ""; var np := Vector3.ZERO; var ny := 0.0; var bike: Node3D; var hpf := 1.0; var lab: Label3D; var wings: AnkaWings; var _busy := 0.0
func _ready() -> void:
	collision_layer = 0; collision_mask = 0; add_to_group("target")
	if not Fx.ok(): return
	lab = Label3D.new(); lab.text = pname; lab.font = UiKit.font("semi"); lab.font_size = 44; lab.outline_size = 12; lab.pixel_size = .0045; lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lab.modulate = Color(.95, .80, .62); lab.position.y = 2.2; add_child(lab)
func targetable() -> bool: return hpf > 0.0
func hurt(_a: float, _b: Vector3, _c := 0.0, _d := false, _e: Node3D = null) -> void: pass
func apply(s: Array) -> void:
	# [pos, yaw, hero, anim, speed, weapon, riding, hp, glide]
	np = s[0]; ny = float(s[1]); hpf = clampf(float(s[7]), 0, 1); var h := str(s[2])
	if DisplayServer.get_name() == "headless": return
	if h != hid and DB.HEROES.has(h): hid = h; if vis: vis.queue_free()
	if hid != "" and (vis == null or vis.is_queued_for_deletion()): vis = CharVisual.new(); add_child(vis); vis.setup(hid); vis.equip(DB.HEROES[hid].w)
	if vis == null: return
	if _busy <= 0.0: vis.play(str(s[3]), .15, clampf(float(s[4]), .05, 4.0))
	vis.show_weapon(bool(s[5])); var on := bool(s[6])
	if on and bike == null: bike = Bike.visual(); add_child(bike)
	if bike: bike.visible = on
	vis.position = Bike.SEAT if on else Vector3.ZERO; vis.ride = on; vis.crouch = .5 if on else 0.0
	if bool(s[8]) and wings == null: wings = AnkaWings.new(); add_child(wings); wings.position = Vector3(0, 1.28, -.12)
	if wings: wings.show_w(bool(s[8]))
func act(clip: String, tc: float, el: String, big: bool) -> void:
	if vis == null or not vis.has(clip) and not vis.has(clip + "_m"): return
	vis.strike(clip, tc, .05); _busy = tc + .28; var pl := DB.plane(clip); var b := Basis(Vector3.UP, rotation.y); var c: Color = DB.EL[el].c; var tw := create_tween(); tw.tween_interval(maxf(.01, tc - .04))
	tw.tween_callback(func(): Sfx.at("swing", global_position, -8.0); if (pl[0] as Vector3).length() > .5: Fx.sweep(global_position + Vector3.UP * 1.05, b * pl[0], b * pl[1], c, 2.6, 210.0, .26, big))
func _physics_process(dt: float) -> void: _busy -= dt; global_position = global_position.lerp(np, 1.0 - exp(-12.0 * dt)) if global_position.distance_to(np) < 25 else np; rotation.y = lerp_angle(rotation.y, ny, 1.0 - exp(-12.0 * dt))
