extends Node
## Key art rendered by the game itself: -- play fresh dev=cover out=/path.png [n=0..]
var g: Game
func _ready() -> void: g = Game.inst; _run()
func fr(n: int) -> void: for i in n: await get_tree().process_frame
const SET := { # hero, x, z (towards camera), yaw deg, clip, time, expression, weapon out
	"kapak": {"at": Vector2(-8, 306), "cam": [Vector3(-.80, .98, 7.3), Vector3(-.74, 1.52, 0), 30.0], "c": [["lal", .42, 2.2, -12, "cidle_lal", .6, "kizgin", true], ["nihan", -.82, 1.05, 16, "cidle_nihan", .3, "alay", true], ["tomris", 1.42, .75, -20, "cidle_tomris", .2, "kizgin", true], ["leyl", .90, -.9, -4, "levit", .5, "", true], ["sera", -.26, -.75, 10, "idle_sera", .5, "", true], ["mirsa", 1.92, 1.25, -28, "cidle_mirsa", .4, "alay", true], ["yaren", 2.25, -.55, -22, "cidle_yaren", .4, "kizgin", true]]},
	"ikon": {"at": Vector2(-8, 306), "cam": [Vector3(.22, 1.60, 1.05), Vector3(.0, 1.585, 0), 27.0], "c": [["lal", 0, 0, 8, "idle_lal", .5, "kizgin", false]]}}
func _run() -> void:
	while not g.ready_: await fr(1)
	g.story.in_talk = true; g.ui.visible = false; for id in DB.HEROES: G.unlock(id)
	var S: Dictionary = SET[g.args.get("set", "kapak")]; var o := Vector3(S.at.x, 0, S.at.y); o.y = g.world.floor_at(Vector3(o.x, g.world.height(o.x, o.z), o.z), g.world.height(o.x, o.z)); g.hero.teleport(o + Vector3(0, 0, 6), 0.0); g.hero.vis.visible = false; g.hero.set_physics_process(false); g.world.snap_mood = true; G.set_.q = 3; g.world.apply_quality(3); g.world.env.volumetric_fog_enabled = false
	for c in S.c:
		var v := CharVisual.new(); g.add_child(v); v.setup(c[0], false); v.equip(DB.HEROES[c[0]].w); v.show_weapon(c[7]); var p := o + Vector3(c[1], 0, c[2]); p.y = g.world.floor_at(Vector3(p.x, g.world.height(p.x, p.z) + .5, p.z), g.world.height(p.x, p.z)); v.position = p + (Vector3.UP * .35 if c[4] == "levit" else Vector3.ZERO); v.rotation.y = deg_to_rad(c[3])
		var clip: String = c[4] if v.has(c[4]) else "cidle_" + c[0]; v.play(clip, 0.0); v.ap.seek(c[5], true); v.face(c[6])
	var L := [[Vector3(-4.5, 3.4, 5.5), Color(1.0, .84, .74), 2.1, 14.0], [Vector3(4.5, 3.0, -4.5), Color(1.0, .40, .14), 5.0, 12.0], [Vector3(-4.0, 3.5, -4.5), Color(.45, .45, 1.0), 4.0, 12.0]]
	for l in L: var q := OmniLight3D.new(); q.light_color = l[1]; q.light_energy = l[2]; q.omni_range = l[3]; g.add_child(q); q.global_position = o + l[0]
	g.cam.set_cine(o + S.cam[0], o + S.cam[1], S.cam[2]); await fr(int(g.args.get("n", "50")))
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(g.args.out); print("COVER ok"); get_tree().quit()
