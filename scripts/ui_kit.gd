class_name UiKit
## Fonts, colours and widget factories shared by HUD and menus.
const BG := Color(.034, .030, .042, .90); const BG2 := Color(.075, .066, .085, .94); const LINE := Color(1, .9, .78, .13); const TXT := Color(.955, .935, .905); const DIM := Color(.66, .63, .63); const GOLD := Color(1.0, .74, .38); const ACC := Color(1.0, .42, .16); const RED := Color(1, .28, .22); const GREEN := Color(.42, .88, .5)
const RAR := [Color(.6, .64, .68), Color(.6, .64, .68), Color(.42, .78, .52), Color(.36, .62, 1.0), Color(.74, .46, 1.0), Color(1.0, .72, .28)]
static var _f := {}
static func font(k := "reg") -> Font:
	if _f.has(k): return _f[k]
	var p: String = {"reg": "BarlowCondensed-Medium", "semi": "BarlowCondensed-SemiBold", "bold": "BarlowCondensed-Bold", "head": "Rajdhani-Bold", "title": "Cinzel", "thin": "BarlowCondensed-Regular"}[k]
	var f := FontVariation.new(); f.base_font = load("res://assets/fonts/%s.ttf" % p); f.fallbacks = [load("res://assets/fonts/NotoSansSymbols2-Regular.ttf"), load("res://assets/fonts/BarlowCondensed-Medium.ttf")]
	if k == "title": f.variation_opentype = {"wght": 600}
	if k in ["head", "title"]: f.spacing_glyph = 1
	_f[k] = f; return f
static func box(c := BG, r := 6, bw := 0, bc := LINE, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(bw); s.border_color = bc; s.set_content_margin_all(pad); s.anti_aliasing = true; return s
static func label(t: String, size := 24, c := TXT, f := "reg") -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", font(f)); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func shadow(l: Label, a := .7, o := 5) -> Label: l.add_theme_constant_override("outline_size", o); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, a)); return l
static func rich(t: String, size := 24, w := 0.0) -> RichTextLabel:
	var l := RichTextLabel.new(); l.bbcode_enabled = true; l.fit_content = true; l.scroll_active = false; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_font_override("normal_font", font()); l.add_theme_font_override("bold_font", font("bold")); l.add_theme_font_size_override("normal_font_size", size); l.add_theme_font_size_override("bold_font_size", size); l.add_theme_color_override("default_color", TXT); l.text = t
	if w > 0: l.custom_minimum_size.x = w
	return l
static func button(t: String, cb: Callable, size := 24, style := "norm", w := 0.0) -> Button:
	var b := Button.new(); b.text = t; b.add_theme_font_override("font", font("semi")); b.add_theme_font_size_override("font_size", size); b.focus_mode = Control.FOCUS_NONE
	var a: Color = {"norm": Color(.12, .135, .16, .94), "gold": GOLD, "acc": ACC, "ghost": Color(1, 1, 1, .04), "tab": Color(1, 1, 1, .0)}[style]; var tc := Color(.06, .05, .04) if style in ["gold", "acc"] else TXT
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := box(a if st == "normal" else a.lightened(.12) if st == "hover" else a.darkened(.2) if st == "pressed" else Color(a.r, a.g, a.b, a.a * .35), 5, 1 if style in ["norm", "ghost"] else 0, LINE if st != "hover" else Color(1, .74, .32, .7), 10)
		s.content_margin_left = 20; s.content_margin_right = 20
		if style == "tab" and st == "hover": s.bg_color = Color(1, 1, 1, .06)
		b.add_theme_stylebox_override(st, s)
	for st in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(st, tc)
	b.add_theme_color_override("font_disabled_color", Color(tc.r, tc.g, tc.b, .4))
	if w > 0: b.custom_minimum_size.x = w
	b.pressed.connect(func(): Sfx.play("ui_click"); cb.call()); b.mouse_entered.connect(func(): Sfx.play("ui_hover", -10.0)); return b
static func panel(c := BG, r := 8, bw := 1, pad := 16) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", box(c, r, bw, LINE, pad)); return p
static func vbox(sep := 8) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func hbox(sep := 8) -> HBoxContainer: var v := HBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func grid(cols: int, sep := 10) -> GridContainer: var g := GridContainer.new(); g.columns = cols; g.add_theme_constant_override("h_separation", sep); g.add_theme_constant_override("v_separation", sep); return g
static func scroll(child: Control) -> ScrollContainer: var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; child.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(child); return s
static func spacer(w := 0.0, h := 0.0) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(w, h); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func grow() -> Control: var c := Control.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func full(c: Control) -> Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
static func bar(c: Color, h := 8.0, bg := Color(0, 0, 0, .55)) -> ProgressBar:
	var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 1.0; b.step = .0001; b.custom_minimum_size.y = h; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_theme_stylebox_override("background", box(bg, int(h * .35), 0, LINE, 0)); b.add_theme_stylebox_override("fill", box(c, int(h * .35), 0, LINE, 0)); return b
static func fmt(n: int) -> String:
	var s := str(absi(n)); var o := ""
	while s.length() > 3: o = "." + s.right(3) + o; s = s.left(-3)
	return ("-" if n < 0 else "") + s + o
