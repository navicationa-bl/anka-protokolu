class_name Post extends CanvasLayer
## Full-screen grade and combat accents; sits under the HUD.
var r := ColorRect.new(); var m := ShaderMaterial.new(); var centre := Vector2(.5, .5)
func _ready() -> void:
	layer = 1; process_mode = Node.PROCESS_MODE_ALWAYS; m.shader = load("res://shaders/post.gdshader"); r.material = m; r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(r)
var _last := 0
func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec(); var dt := clampf((now - _last) / 1e6, 0.0, .1); _last = now; var on := false; var P := Fx.post; var fxk: float = 1.0 if G.set_.get("flash", true) else .35
	for k in P: P[k] = maxf(Fx.hold.get(k, 0.0), P[k] - dt * Fx.FADE[k] * maxf(.12, P[k])) if P[k] > Fx.hold.get(k, 0.0) else minf(Fx.hold.get(k, 0.0), P[k] + dt * 9.0); on = on or P[k] > .01
	var q: int = G.set_.q; r.visible = q > 0 or on
	if not r.visible: return
	m.set_shader_parameter("blur", P.blur * .30); m.set_shader_parameter("split", P.split * .022); m.set_shader_parameter("flash", P.flash * .8 * fxk)
	for k in ["lines", "focus", "slow", "hurt"]: m.set_shader_parameter(k, P[k])
	m.set_shader_parameter("tint", Vector3(Fx.tint.r, Fx.tint.g, Fx.tint.b)); m.set_shader_parameter("grade", 1.0 if q > 0 else 0.0); m.set_shader_parameter("sharp", [0.0, .15, .28, .32][q]); m.set_shader_parameter("night", World.inst.night if World.inst else 0.0); m.set_shader_parameter("centre", centre)
