class_name UI
extends RefCounted

static func bg(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func style(bg_color: Color, border: Color = Color(0.35, 0.78, 1)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg_color
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(18)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

static func panel(color: Color = Color(0.03, 0.05, 0.11, 0.92)) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(22)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", s)
	return p

static func button(text: String, cb: Callable, w: int = 430, h: int = 86) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", style(Color(0.08, 0.13, 0.25, 0.96)))
	b.add_theme_stylebox_override("hover", style(Color(0.15, 0.28, 0.48, 1), Color(0.7, 0.95, 1)))
	b.add_theme_stylebox_override("pressed", style(Color(0.25, 0.45, 0.75, 1), Color.WHITE))
	b.add_theme_stylebox_override("disabled", style(Color(0.08, 0.09, 0.12, 0.9), Color(0.2, 0.2, 0.22)))
	b.pressed.connect(cb)
	return b

static func label(text: String, size: int = 30, color: Color = Color.WHITE, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.custom_minimum_size = Vector2(0, size * 1.5)
	return l

static func top(title: String, back_to: String = "main") -> HBoxContainer:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_TOP_WIDE)
	h.offset_left = 24
	h.offset_right = -24
	h.offset_top = 12
	h.offset_bottom = 92
	h.add_theme_constant_override("separation", 18)
	h.add_child(button(Game.txt("رجوع", "Back"), Callable(Game, "go").bind(back_to), 150, 72))
	var t := label(title, 34)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(label("💎 %d" % Save.gems(), 30, Color(1, 0.85, 0.3)))
	return h
