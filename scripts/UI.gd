class_name UI
extends RefCounted

static func bg(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func vbox(top: float = 140.0, bottom: float = 80.0) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 50
	v.offset_right = -50
	v.offset_top = top
	v.offset_bottom = -bottom
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	return v

static func style(bg_color: Color, border: Color = Color(0.4, 0.8, 1)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg_color
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(20)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	return s

static func button(text: String, cb: Callable, w: int = 560, h: int = 110) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", 36)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", style(Color(0.10, 0.14, 0.26, 0.96)))
	b.add_theme_stylebox_override("hover", style(Color(0.18, 0.28, 0.48, 1), Color(0.7, 0.95, 1)))
	b.add_theme_stylebox_override("pressed", style(Color(0.30, 0.48, 0.78, 1), Color.WHITE))
	b.pressed.connect(cb)
	return b

static func label(text: String, size: int = 38, color: Color = Color.WHITE, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.custom_minimum_size = Vector2(0, size * 1.5)
	return l

static func panel(color: Color = Color(0.04, 0.05, 0.11, 0.94)) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(26)
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = 24
	s.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", s)
	return p

static func top_bar(title: String, gems: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_TOP_WIDE)
	h.offset_left = 30
	h.offset_right = -30
	h.offset_top = 20
	h.offset_bottom = 130
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 20)
	var back := button(Game.txt("رجوع", "Back"), Callable(Game, "goto").bind("main"), 180, 90)
	h.add_child(back)
	var t := label(title, 44)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var g := label("💎 %d" % gems, 40, Color(1, 0.85, 0.3))
	h.add_child(g)
	return h
