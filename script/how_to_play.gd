extends Control

## Procedural "How To Play" overlay panel.
## Builds all UI content in code to keep the .tscn minimal.

var _close_button: Button

func _ready() -> void:
	# Full-screen root
	anchors_preset = Control.PRESET_FULL_RECT
	anchor_right = 1.0; anchor_bottom = 1.0

	# ── Dim overlay ──
	var dim = ColorRect.new()
	dim.anchors_preset = Control.PRESET_FULL_RECT
	dim.anchor_right = 1.0; dim.anchor_bottom = 1.0
	dim.color = Color(0, 0, 0, 0.6)
	add_child(dim)

	# ── Centered panel ──
	var panel = PanelContainer.new()
	panel.anchors_preset = Control.PRESET_CENTER
	panel.anchor_left = 0.5; panel.anchor_top = 0.5
	panel.anchor_right = 0.5; panel.anchor_bottom = 0.5
	panel.offset_left = -175; panel.offset_top = -310
	panel.offset_right = 175; panel.offset_bottom = 310
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.04, 0.12, 0.95)
	style.border_color = UIConstants.ACCENT_DIM
	style.set_border_width_all(2)
	style.set_corner_radius_all(UIConstants.CORNER_RADIUS_LG)
	style.content_margin_left = 20; style.content_margin_right = 20
	style.content_margin_top = 24; style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	# ── Content ──
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	# Title
	var title = Label.new()
	title.text = "HOW TO PLAY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UIConstants.ACCENT)
	vbox.add_child(title)

	# Separator
	var sep = HSeparator.new()
	sep.add_theme_constant_override("separation", 8)
	sep.add_theme_stylebox_override("separator", _make_separator_style())
	vbox.add_child(sep)

	# Instructions
	_add_section(vbox, "✦  MOVEMENT", "Drag anywhere to move your ship.\nDesktop: WASD or Arrow Keys.")
	_add_section(vbox, "✦  SHOOTING", "Your ship fires automatically!\nDestroy enemies to score points.")
	_add_section(vbox, "✦  MISSILES", "Collect Missile power‑ups for\nhoming rockets. Tap 🚀 or press M.")
	_add_section(vbox, "✦  POWER‑UPS", "Catch falling boosts:")
	_add_boost_icons(vbox)
	_add_section(vbox, "✦  BOSSES", "Survive enemy waves and defeat\nbosses at each planetary stage!")

	# Spacer
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	# Close button
	_close_button = Button.new()
	_close_button.text = "GOT IT!"
	_close_button.custom_minimum_size = Vector2(140, 44)
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close_button.add_theme_font_size_override("font_size", 16)

	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = UIConstants.ACCENT
	btn_style.set_corner_radius_all(UIConstants.CORNER_RADIUS)
	btn_style.content_margin_left = 16; btn_style.content_margin_right = 16
	btn_style.content_margin_top = 8; btn_style.content_margin_bottom = 8
	_close_button.add_theme_stylebox_override("normal", btn_style)

	var btn_hover = btn_style.duplicate()
	btn_hover.bg_color = UIConstants.ACCENT.lightened(0.2)
	_close_button.add_theme_stylebox_override("hover", btn_hover)

	var btn_pressed = btn_style.duplicate()
	btn_pressed.bg_color = UIConstants.ACCENT.darkened(0.2)
	_close_button.add_theme_stylebox_override("pressed", btn_pressed)

	_close_button.add_theme_color_override("font_color", Color.WHITE)
	_close_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_close_button.add_theme_color_override("font_pressed_color", Color(0.9, 0.9, 1.0))
	_close_button.pressed.connect(_on_close_pressed)
	vbox.add_child(_close_button)

	# ── Entrance animation ──
	_animate_entrance()

func _add_section(parent: VBoxContainer, header: String, body: String) -> void:
	var h = Label.new()
	h.text = header
	h.add_theme_font_size_override("font_size", 14)
	h.add_theme_color_override("font_color", UIConstants.ACCENT_DIM)
	parent.add_child(h)

	var b = Label.new()
	b.text = body
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", UIConstants.TEXT_SECONDARY)
	parent.add_child(b)

func _add_boost_icons(parent: VBoxContainer) -> void:
	# All boost items with correct asset mapping
	var boosts = [
		{"texture": "res://asset/PNG/Boost/LaserUpgrade.png", "label": "Laser\nUpgrade"},
		{"texture": "res://asset/PNG/Boost/LaserSpeed.png", "label": "Laser\nSpeed"},
		{"texture": "res://asset/PNG/Boost/ShieldBoost.png", "label": "Shield"},
		{"texture": "res://asset/PNG/Boost/Missile.png", "label": "Missile"},
		{"texture": "res://asset/PNG/Boost/Coin.png", "label": "Coin"},
		{"texture": "res://asset/PNG/Boost/ComboGift.png", "label": "Combo\nGift"},
	]

	# Row 1: first 3 items
	var row1 = HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 18)
	parent.add_child(row1)

	# Row 2: last 3 items
	var row2 = HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 18)
	parent.add_child(row2)

	for i in range(boosts.size()):
		var boost = boosts[i]
		var target_row = row1 if i < 3 else row2

		var item = VBoxContainer.new()
		item.add_theme_constant_override("separation", 2)
		item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		item.custom_minimum_size = Vector2(80, 0)
		target_row.add_child(item)

		var tex_rect = TextureRect.new()
		tex_rect.texture = load(boost["texture"])
		tex_rect.custom_minimum_size = Vector2(40, 40)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		item.add_child(tex_rect)

		var lbl = Label.new()
		lbl.text = boost["label"]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.add_theme_color_override("font_color", UIConstants.TEXT_SECONDARY)
		item.add_child(lbl)

func _make_separator_style() -> StyleBoxLine:
	var s = StyleBoxLine.new()
	s.color = UIConstants.BORDER_SUBTLE
	s.thickness = 1
	return s

func _animate_entrance() -> void:
	modulate.a = 0.0
	scale = Vector2(0.92, 0.92)
	pivot_offset = size / 2.0
	var t = create_tween().set_parallel(true)
	t.tween_property(self, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_close_pressed() -> void:
	if _close_button: _close_button.disabled = true
	var t = create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
	await t.finished
	queue_free()
