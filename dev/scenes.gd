extends Node
## Plays story scenes one after another. Headless: finds script errors. With a screen: one still for every line.
## -- play fresh dev=scenes ids=acilis,b1_fener [shots=1] [all]
const SP := "/tmp/claude-0/s/745991232482/scratchpad/"
var n := 0; var vis := DisplayServer.get_name() != "headless"; var hitsn := 0; var every := 1; var k := 0
func _ready() -> void:
	var g := Game.inst; while not g.ready_: await get_tree().process_frame
	for h in DB.HEROES: if not G.own(h): G.s.own[h] = G.hero_new()
	every = int(g.args.get("every", "1")); G.s.quest = "none"; var ids: Array = Array(g.args.get("ids", "").split(",", false)); if ids.is_empty(): ids = Stage.scenes().keys()
	g.story.set_process(false); await get_tree().create_timer(.3).timeout
	for id in ids:
		var t := Time.get_ticks_msec(); k = 0; print("SCENE ", id); g.world.use_set(Stage.origin(id)[4]); await g.story.stage.run(id); print("  done ", Time.get_ticks_msec() - t, " ms, stills ", k)
	print("SCENES OK"); get_tree().quit()
func line(who: String, t: String) -> void:
	k += 1; if not vis or k % every != 0: return
	for i in 7: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(SP + "sc_%s_%02d.jpg" % [Game.inst.story.stage.sid, k], .88)
