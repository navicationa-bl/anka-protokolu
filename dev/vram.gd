extends Node
## Lists what fills video memory: -- play fresh dev=vram
func _ready() -> void:
	var g := Game.inst; while not g.ready_: await get_tree().process_frame
	for i in 20: await get_tree().process_frame
	var R := RenderingServer; print("VRAM total %d tex %d buf %d MB" % [R.get_rendering_info(R.RENDERING_INFO_VIDEO_MEM_USED) >> 20, R.get_rendering_info(R.RENDERING_INFO_TEXTURE_MEM_USED) >> 20, R.get_rendering_info(R.RENDERING_INFO_BUFFER_MEM_USED) >> 20])
	get_tree().quit()
