extends Node
## Unified input: keyboard+mouse, gamepad and touch feed the same action names.
const KEYS := {"fwd": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE], "dodge": [KEY_SHIFT], "skill": [KEY_E], "ult": [KEY_Q], "interact": [KEY_F], "swap1": [KEY_1], "swap2": [KEY_2], "swap3": [KEY_3], "swap4": [KEY_4], "map": [KEY_M], "menu": [KEY_ESCAPE], "build": [KEY_B], "bag": [KEY_I, KEY_TAB], "lock": [KEY_T], "chat": [KEY_ENTER], "heal": [KEY_H], "rotate": [KEY_R], "quest": [KEY_J], "party": [KEY_C], "gacha": [KEY_G], "photo": [KEY_P], "bike": [KEY_X], "drop": [KEY_Z]}
const MOUSE := {"attack": MOUSE_BUTTON_LEFT, "dodge": MOUSE_BUTTON_RIGHT, "lock": MOUSE_BUTTON_MIDDLE}
const PAD := {"jump": JOY_BUTTON_A, "dodge": JOY_BUTTON_B, "attack": JOY_BUTTON_X, "skill": JOY_BUTTON_Y, "interact": JOY_BUTTON_RIGHT_STICK, "lock": JOY_BUTTON_LEFT_STICK, "ult": JOY_BUTTON_RIGHT_SHOULDER, "heal": JOY_BUTTON_LEFT_SHOULDER, "swap1": JOY_BUTTON_DPAD_UP, "swap2": JOY_BUTTON_DPAD_RIGHT, "swap3": JOY_BUTTON_DPAD_DOWN, "swap4": JOY_BUTTON_DPAD_LEFT, "menu": JOY_BUTTON_START, "map": JOY_BUTTON_BACK}
signal mode_changed()
var touch := false
var _phone := false # phones stay in touch mode; a PC with a touch screen follows the device in use
var vmove := Vector2.ZERO
var look := Vector2.ZERO
var _tap := {}
var _hold := {}
var blocked := false # a menu or dialogue owns the input
var bot_move := Vector2.ZERO
var bot := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 100
	_phone = OS.has_feature("mobile") or OS.get_cmdline_user_args().has("touch"); touch = _phone
	for a in KEYS:
		if not InputMap.has_action(a): InputMap.add_action(a, .4)
		for k in KEYS[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for a in ["attack"]:
		if not InputMap.has_action(a): InputMap.add_action(a)
	for a in MOUSE: var e := InputEventMouseButton.new(); e.button_index = MOUSE[a]; InputMap.action_add_event(a, e)
	for a in PAD: var e := InputEventJoypadButton.new(); e.button_index = PAD[a]; InputMap.action_add_event(a, e)

func _input(e: InputEvent) -> void:
	if not _phone:
		if e is InputEventScreenTouch and e.pressed and not touch: _set_touch(true)
		elif touch and (e is InputEventKey or e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION): _set_touch(false)
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: look += e.relative * .0026
func _set_touch(on: bool) -> void:
	touch = on; mode_changed.emit()
	if Game.inst and Game.inst.ready_ and not blocked: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
func _process(_dt: float) -> void:
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if j.length() > .18: look += j * _dt * 2.8
	_pad_cursor(_dt)
## In menus the left stick moves the pointer and A clicks, so a gamepad reaches everything.
var _pad_a := false
func _pad_cursor(dt: float) -> void:
	if touch or bot or Input.get_connected_joypads().is_empty(): return
	var on := blocked or Game.inst == null or not Game.inst.ready_
	if not on and not _pad_a: return
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); var p := get_window().get_mouse_position()
	if on and v.length() > .2: p += v * v.length() * dt * get_window().get_visible_rect().size.x * .55; get_viewport().warp_mouse(p)
	var talk: bool = Game.inst != null and Game.inst.ui != null and Game.inst.ui.dlg.visible and Game.inst.ui.dlg_ch.get_child_count() == 0 # plain lines advance on A by themselves
	var a := on and not talk and Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	if a != _pad_a: _pad_a = a; var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = a; e.position = get_viewport().get_screen_transform() * p; e.global_position = e.position; Input.parse_input_event(e)
func capture(on: bool) -> void:
	if touch or bot or DisplayServer.get_name() == "headless": return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
## A tap is visible for exactly one physics tick and one rendered frame, whichever rate they run at.
func tap(a: String) -> void: _tap[a] = Vector2i(Engine.get_physics_frames() + 1, Engine.get_process_frames() + (1 if bot else 0))
func _tapped(a: String) -> bool:
	var v: Vector2i = _tap.get(a, Vector2i(-9, -9)); return Engine.get_physics_frames() == v.x if Engine.is_in_physics_frame() else Engine.get_process_frames() == v.y
func hold(a: String, on: bool) -> void:
	if on and not _hold.get(a, false): tap(a)
	_hold[a] = on
func just(a: String) -> bool:
	if blocked: return false
	if _tapped(a): return true
	if touch and a in ["attack", "dodge", "lock"]: return false # emulated mouse must not fire
	return Input.is_action_just_pressed(a)
func held(a: String) -> bool:
	if blocked: return false
	if _hold.get(a, false): return true
	if touch and a in ["attack", "dodge"]: return false
	return Input.is_action_pressed(a)
func move() -> Vector2: return Vector2.ZERO if blocked else raw_move()
func raw_move() -> Vector2:
	if bot: return bot_move
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if v.length() < .2: v = Vector2.ZERO
	v += Input.get_vector("left", "right", "fwd", "back") + vmove
	return v.limit_length(1.0)
func take_look() -> Vector2: var l := look; look = Vector2.ZERO; return Vector2.ZERO if blocked else l
