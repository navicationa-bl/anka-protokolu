class_name TouchPad extends Control
## On-screen stick, camera drag and action buttons for phones and tablets.
var skill: Widgets.Dial; var ult: Widgets.Dial; var B := {}; var st_id := -1; var st_o := Vector2.ZERO; var st_p := Vector2.ZERO; var look_id := -1; var fing := {}
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for a in [["sword", 138, "attack", Vector2(-218, -206)], ["dodge", 88, "dodge", Vector2(-322, -128)], ["jump", 88, "jump", Vector2(-112, -296)], ["el_isima", 96, "skill", Vector2(-344, -240)], ["anka", 104, "ult", Vector2(-250, -330)], ["lock", 62, "lock", Vector2(-420, -110)], ["heal", 62, "heal", Vector2(-428, -190)], ["hand", 78, "interact", Vector2(-430, -290)], ["car", 66, "bike", Vector2(-512, -112)], ["build", 66, "build", Vector2(-512, -196)]]:
		var d := Widgets.Dial.new(a[0], a[1], a[2]); add_child(d); d.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); d.offset_left = a[3].x; d.offset_top = a[3].y; d.offset_right = a[3].x + a[1]; d.offset_bottom = a[3].y + a[1]; B[a[2]] = d
	var c := Widgets.Dial.new("chat", 58, "chat"); add_child(c); c.set_anchors_preset(Control.PRESET_TOP_LEFT); c.offset_left = 252; c.offset_top = 34; c.offset_right = 310; c.offset_bottom = 92; B.chat = c
	skill = B.skill; ult = B.ult
func _process(_d: float) -> void:
	var h: Hero = Game.inst.hero if Game.inst else null; var rd := h != null and h.st == "ride"
	B.bike.visible = h != null and G.s.bike and (rd or h.in_combat <= 0.0 and World.inst.set_ == "" and not World.inst.ote_env); B.build.visible = h != null and not rd and Game.inst.fac != null and h.in_combat <= 0.0 and World.inst.set_ == "" and h.global_position.distance_to(World.inst.pt("factory")) < 70.0
	for k in ["attack", "skill", "ult", "lock", "heal"]: B[k].visible = not rd
	queue_redraw(); B.chat.visible = Net.online; B.interact.visible = Game.inst.near_i != null or Game.inst.hero != null and Game.inst.bike != null if Game.inst else false
	if not is_visible_in_tree() and (st_id >= 0 or fing.size()):
		st_id = -1; look_id = -1; Inp.vmove = Vector2.ZERO; for k in fing: Inp.hold(fing[k].act, false); fing[k].down = false
		fing.clear()
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		if e.pressed:
			for k in B: var d: Widgets.Dial = B[k]; if d.visible and d.get_global_rect().get_center().distance_to(e.position) < d.size.x * .56: fing[e.index] = d; d.down = true; Inp.hold(k, true); get_viewport().set_input_as_handled(); return
			if e.position.x < size.x * .42 and e.position.y > size.y * .38 and st_id < 0: st_id = e.index; st_o = e.position; st_p = e.position; get_viewport().set_input_as_handled()
			elif e.position.x > size.x * .42 and e.position.y > 110 and e.position.x < size.x - 250 or e.position.x > size.x * .42 and e.position.y > size.y * .72: if look_id < 0: look_id = e.index
		else:
			if fing.has(e.index): var d: Widgets.Dial = fing[e.index]; d.down = false; Inp.hold(d.act, false); fing.erase(e.index)
			if e.index == st_id: st_id = -1; Inp.vmove = Vector2.ZERO
			if e.index == look_id: look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == st_id:
			st_p = e.position; var v := (st_p - st_o) / 92.0; Inp.vmove = v.limit_length(1.0); if v.length() > 1.6: st_o = st_p - v.normalized() * 92.0 * 1.6
		elif e.index == look_id or fing.has(e.index) and fing[e.index].act == "attack": Inp.look += e.relative * .0042
func _draw() -> void:
	var o := st_o if st_id >= 0 else Vector2(230, size.y - 220); draw_circle(o, 104, Color(1, 1, 1, .07), true, -1, true); draw_arc(o, 104, 0, TAU, 64, Color(1, 1, 1, .28), 2.5, true); draw_circle(o + (st_p - st_o).limit_length(92) if st_id >= 0 else o, 42, Color(1, 1, 1, .32), true, -1, true)
