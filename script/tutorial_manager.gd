class_name TutorialManager extends Node

## Auto-play tutorial that runs the ACTUAL game with an AI-controlled player.
## Shows phase-by-phase instructions synced to what's happening on screen:
##   Phase 0: "Drag to move" + gesture animation
##   Phase 1: "Auto-fire" — when player starts shooting
##   Phase 2: "Destroy enemies" — when enemies first appear
##   Phase 3: "Collect power-ups" — when a power-up/coin drops
##   Phase 4: "Score to advance" — at milestone score
##   Phase 5: "Boss battle" — when boss spawns
##   Phase 6: "Victory" — when boss is defeated, end tutorial

signal tutorial_finished

var _player: Player
var _game: Node
var _overlay: CanvasLayer
var _label: Label
var _sub_label: Label          # Smaller instruction text below the tip
var _skip_button: Button
var _gesture_layer: CanvasLayer
var _gesture_container: Control   # Root control inside gesture layer (modulatable)
var _overlay_root: Control        # Root control inside overlay layer (modulatable)
var _gesture_finger: Control
var _gesture_trail: Line2D
var _gesture_drag_label: Label
var _active := false
var _view_size := Vector2.ZERO
var _elapsed := 0.0
var _gesture_elapsed := 0.0
var _gesture_visible := false

var _phase := -1  # Current tutorial phase
var _phase_timer := 0.0
var _phase_min_time := 0.0  # Minimum time before auto-advancing
var _boss_defeated := false

# Phase definitions: [tip_text, sub_text, min_duration]
var _phases := [
	["Drag to Move", "Slide your finger anywhere\nto move your ship", 5.0],
	["Auto-Fire", "Your ship fires automatically!\nJust focus on dodging", 4.5],
	["Destroy Enemies", "Shoot down enemies to\nearn score points", 4.5],
	["Collect Power-Ups", "Grab items for shields,\nlaser boosts and missiles", 4.0],
	["Score to Advance", "Reach score milestones to\nunlock new stages", 4.0],
	["BOSS BATTLE!", "Dodge attacks and aim\nfor the hull!", 5.0],
	["You're Ready!", "Now it's your turn!\nPress SKIP when done", 999.0],
]

func start(game_node: Node, player_node: Player) -> void:
	_game = game_node
	_player = player_node
	_view_size = _game.get_viewport_rect().size
	_active = true
	_elapsed = 0.0
	_gesture_elapsed = 0.0
	_gesture_visible = false
	_boss_defeated = false
	_phase = -1
	
	# Make player invincible for the demo
	_player.god_mode = true
	_player.is_invincible = true
	
	_create_overlay()
	_create_gesture_animation()
	
	# Start Phase 0 immediately
	_advance_phase()

func _create_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 100
	_game.add_child(_overlay)
	
	# Root control to hold all overlay children (CanvasLayer can't be modulated)
	_overlay_root = Control.new()
	_overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_overlay_root)
	
	# Text background bar at top
	var bg = ColorRect.new()
	bg.name = "TextBG"
	bg.color = Color(0.0, 0.0, 0.05, 0.7)
	bg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bg.offset_top = 75.0
	bg.offset_bottom = 180.0
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_root.add_child(bg)
	
	# Tutorial badge
	var badge = Label.new()
	badge.text = "▶ AUTO TUTORIAL"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	badge.offset_top = 82.0
	badge.offset_bottom = 98.0
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color(0.4, 0.8, 1.0, 0.9))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_root.add_child(badge)
	
	# Main phase tip text (large)
	_label = Label.new()
	_label.name = "PhaseTip"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_label.offset_top = 100.0
	_label.offset_bottom = 128.0
	_label.offset_left = 20.0
	_label.offset_right = -20.0
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))  # warm gold
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_root.add_child(_label)
	
	# Sub instruction text (smaller, below main)
	_sub_label = Label.new()
	_sub_label.name = "PhaseSubText"
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_sub_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_sub_label.offset_top = 130.0
	_sub_label.offset_bottom = 175.0
	_sub_label.offset_left = 30.0
	_sub_label.offset_right = -30.0
	_sub_label.add_theme_font_size_override("font_size", 13)
	_sub_label.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95, 0.85))
	_sub_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_sub_label.add_theme_constant_override("shadow_offset_x", 1)
	_sub_label.add_theme_constant_override("shadow_offset_y", 1)
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_root.add_child(_sub_label)
	
	# Skip button
	_skip_button = Button.new()
	_skip_button.text = "SKIP ▶"
	_skip_button.anchor_left = 1.0
	_skip_button.anchor_right = 1.0
	_skip_button.anchor_top = 0.0
	_skip_button.anchor_bottom = 0.0
	_skip_button.offset_left = -90.0
	_skip_button.offset_top = 183.0
	_skip_button.offset_right = -10.0
	_skip_button.offset_bottom = 216.0
	_skip_button.add_theme_font_size_override("font_size", 14)
	
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.8, 0.2, 0.2, 0.7)
	btn_style.set_corner_radius_all(8)
	btn_style.set_content_margin_all(4)
	_skip_button.add_theme_stylebox_override("normal", btn_style)
	var btn_hover = btn_style.duplicate()
	btn_hover.bg_color = Color(1.0, 0.3, 0.3, 0.9)
	_skip_button.add_theme_stylebox_override("hover", btn_hover)
	_skip_button.add_theme_color_override("font_color", Color.WHITE)
	_skip_button.pressed.connect(_end_tutorial)
	_overlay_root.add_child(_skip_button)

## Creates the drag gesture animation overlay.
func _create_gesture_animation() -> void:
	_gesture_layer = CanvasLayer.new()
	_gesture_layer.layer = 99
	_gesture_layer.visible = false  # Hidden until Phase 0
	_game.add_child(_gesture_layer)
	
	_gesture_container = Control.new()
	_gesture_container.name = "GestureContainer"
	_gesture_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gesture_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gesture_layer.add_child(_gesture_container)
	
	# Trail line
	_gesture_trail = Line2D.new()
	_gesture_trail.width = 4.0
	_gesture_trail.default_color = Color(0.4, 0.7, 1.0, 0.5)
	_gesture_trail.joint_mode = Line2D.LINE_JOINT_ROUND
	_gesture_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_gesture_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	_gesture_container.add_child(_gesture_trail)
	
	# Finger circle
	_gesture_finger = Control.new()
	_gesture_finger.name = "GestureFinger"
	_gesture_finger.custom_minimum_size = Vector2(50, 50)
	_gesture_finger.size = Vector2(50, 50)
	_gesture_finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gesture_finger.position = Vector2(_view_size.x / 2.0 - 25, _view_size.y * 0.55)
	_gesture_container.add_child(_gesture_finger)
	
	# Inner filled circle
	var inner_style = StyleBoxFlat.new()
	inner_style.bg_color = Color(0.3, 0.6, 1.0, 0.6)
	inner_style.set_corner_radius_all(20)
	var inner_panel = Panel.new()
	inner_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_panel.add_theme_stylebox_override("panel", inner_style)
	inner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gesture_finger.add_child(inner_panel)
	
	# Outer ring
	var outer_style = StyleBoxFlat.new()
	outer_style.bg_color = Color(0, 0, 0, 0)
	outer_style.border_color = Color(0.5, 0.8, 1.0, 0.35)
	outer_style.set_border_width_all(2)
	outer_style.set_corner_radius_all(28)
	var outer = Control.new()
	outer.custom_minimum_size = Vector2(56, 56)
	outer.size = Vector2(56, 56)
	outer.position = Vector2(-3, -3)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer_panel = Panel.new()
	outer_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_panel.add_theme_stylebox_override("panel", outer_style)
	outer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(outer_panel)
	_gesture_finger.add_child(outer)
	
	# "Drag to move" label
	_gesture_drag_label = Label.new()
	_gesture_drag_label.name = "DragLabel"
	_gesture_drag_label.text = "☝ Drag to move"
	_gesture_drag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gesture_drag_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_gesture_drag_label.offset_top = -180.0
	_gesture_drag_label.offset_bottom = -155.0
	_gesture_drag_label.offset_left = -100.0
	_gesture_drag_label.offset_right = 100.0
	_gesture_drag_label.add_theme_font_size_override("font_size", 15)
	_gesture_drag_label.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0, 0.9))
	_gesture_drag_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_gesture_drag_label.add_theme_constant_override("shadow_offset_x", 1)
	_gesture_drag_label.add_theme_constant_override("shadow_offset_y", 1)
	_gesture_drag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gesture_container.add_child(_gesture_drag_label)

## Advances to the next tutorial phase.
func _advance_phase() -> void:
	_phase += 1
	if _phase >= _phases.size():
		return
	
	var phase_data = _phases[_phase]
	var tip_text: String = phase_data[0]
	var sub_text: String = phase_data[1]
	_phase_min_time = phase_data[2]
	_phase_timer = 0.0
	
	_show_phase_text(tip_text, sub_text)
	
	# Phase-specific visuals
	match _phase:
		0:  # Drag to move — show gesture
			_gesture_visible = true
			_gesture_elapsed = 0.0
			_gesture_layer.visible = true
			_gesture_container.modulate = Color.WHITE
		1:  # Auto-fire — hide gesture
			_hide_gesture()
		5:  # Boss battle -- player takes control
			_player.god_mode = false
			_player.is_invincible = false
			_player.touch_active = true
		6:  # Victory -- player keeps control
			pass

## Pending text to apply after fade-out.
var _pending_tip := ""
var _pending_sub := ""

## Shows the phase text with a smooth transition.
func _show_phase_text(tip: String, sub: String) -> void:
	if not _label or not _sub_label or not _game: return
	_pending_tip = tip
	_pending_sub = sub
	var tw = _game.create_tween()
	tw.tween_property(_label, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(_sub_label, "modulate:a", 0.0, 0.25)
	tw.tween_callback(_apply_pending_text)
	tw.tween_property(_label, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_sub_label, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE)

func _apply_pending_text() -> void:
	if _label: _label.text = _pending_tip
	if _sub_label: _sub_label.text = _pending_sub

## Fades out the gesture animation.
func _hide_gesture() -> void:
	_gesture_visible = false
	if _gesture_layer and _game:
		var tw = _game.create_tween()
		tw.tween_property(_gesture_container, "modulate", Color(1, 1, 1, 0), 0.8)
		tw.tween_callback(_on_gesture_fade_done)

func _on_gesture_fade_done() -> void:
	if _gesture_layer: _gesture_layer.visible = false

func process(delta: float) -> void:
	if not _active or not is_instance_valid(_player): return
	
	_elapsed += delta
	_phase_timer += delta
	
	# Animate gesture during Phase 0
	if _gesture_visible:
		_update_gesture(delta)
	
	# Phase progression checks
	_check_phase_progression()
	
	# AUTO-PILOT only runs before Phase 5 (player takes over at boss)
	if _phase < 5:
		_auto_pilot(delta)

## Checks game state to determine when to advance to the next phase.
func _check_phase_progression() -> void:
	if not _game: return
	
	match _phase:
		0:  # Drag to move → advance after min time
			if _phase_timer >= _phase_min_time:
				_advance_phase()
		1:  # Auto-fire → advance after showing for min time
			if _phase_timer >= _phase_min_time:
				_advance_phase()
		2:  # Destroy enemies → advance when player scores
			if "score" in _game and _game.score >= 500 and _phase_timer >= _phase_min_time:
				_advance_phase()
		3:  # Collect power-ups → advance after time (power-ups appear naturally)
			if _phase_timer >= _phase_min_time:
				_advance_phase()
		4:  # Score to advance → advance when boss spawns or after time
			if "boss_spawned" in _game and _game.boss_spawned:
				_advance_phase()
			elif _phase_timer >= 8.0:  # Failsafe: advance after 8s
				_advance_phase()
		5:  # Boss battle → advance when boss is defeated
			if "boss_spawned" in _game and not _game.boss_spawned and _phase_timer >= 3.0:
				if not _boss_defeated:
					_boss_defeated = true
					_advance_phase()
		6:  # Victory -- handled by timer in _advance_phase
			pass

func _update_gesture(delta: float) -> void:
	_gesture_elapsed += delta
	if not _gesture_finger: return
	
	# Looping horizontal swipe (3s cycle)
	var cycle_t = fmod(_gesture_elapsed, 3.0) / 3.0
	var cx = _view_size.x / 2.0
	var cy = _view_size.y * 0.55
	var sweep = 80.0
	
	var x_offset = sin(cycle_t * TAU) * sweep
	var target_x = cx + x_offset - 25
	var target_y = cy + cos(cycle_t * TAU * 0.5) * 15.0
	
	_gesture_finger.position = Vector2(target_x, target_y)
	
	# Pulse finger opacity
	var pulse = 0.5 + sin(_gesture_elapsed * 3.0) * 0.3
	_gesture_finger.modulate.a = pulse + 0.3
	
	# Update trail
	if _gesture_trail:
		_gesture_trail.add_point(Vector2(target_x + 25, target_y + 25))
		while _gesture_trail.get_point_count() > 15:
			_gesture_trail.remove_point(0)

func _auto_pilot(delta: float) -> void:
	_player.touch_active = false
	_player.velocity = Vector2.ZERO
	
	var target := Vector2(_view_size.x / 2.0, _view_size.y - 120)
	
	var t = _elapsed
	target.x = _view_size.x / 2.0 + sin(t * 1.3) * 80.0
	target.y = _view_size.y - 120 + cos(t * 0.9) * 25.0
	
	var dodge_force := Vector2.ZERO
	var enemies_in_group = _game.get_tree().get_nodes_in_group("enemy") if _game else []
	
	var all_nodes = _game.get_tree().get_nodes_in_group("enemy_laser") if _game else []
	for node in all_nodes:
		if not is_instance_valid(node): continue
		var dist = _player.global_position.distance_to(node.global_position)
		if dist < 120 and node.global_position.y > _player.global_position.y - 150:
			var away = (_player.global_position - node.global_position).normalized()
			dodge_force += away * (120 - dist) * 3.0
	
	var meteors = _game.get_tree().get_nodes_in_group("meteor") if _game else []
	for m in meteors:
		if not is_instance_valid(m): continue
		var dist = _player.global_position.distance_to(m.global_position)
		if dist < 100:
			var away = (_player.global_position - m.global_position).normalized()
			dodge_force += away * (100 - dist) * 2.0
	
	var closest_enemy: Node = null
	var closest_dist := 99999.0
	for e in enemies_in_group:
		if not is_instance_valid(e): continue
		if e.global_position.y > _player.global_position.y: continue
		var d = _player.global_position.distance_to(e.global_position)
		if d < closest_dist:
			closest_dist = d
			closest_enemy = e
	
	if closest_enemy:
		var aim_x = closest_enemy.global_position.x
		target.x = lerp(target.x, aim_x, 0.4)
	
	target += dodge_force
	target.x = clampf(target.x, 40, _view_size.x - 40)
	target.y = clampf(target.y, _view_size.y * 0.5, _view_size.y - 60)
	
	_player.global_position = _player.global_position.lerp(target, delta * 4.5)

func _end_tutorial() -> void:
	if not _active: return
	_active = false
	
	if is_instance_valid(_player):
		_player.god_mode = false
		_player.is_invincible = false
	
	if _game:
		var tween = _game.create_tween().set_parallel(true)
		if _overlay_root:
			tween.tween_property(_overlay_root, "modulate", Color(1, 1, 1, 0), 0.5)
		if _gesture_container:
			tween.tween_property(_gesture_container, "modulate", Color(1, 1, 1, 0), 0.5)
		tween.set_parallel(false)
		tween.tween_callback(_cleanup)
	else:
		_cleanup()

func _cleanup() -> void:
	if _overlay and is_instance_valid(_overlay):
		_overlay.queue_free()
		_overlay = null
	if _gesture_layer and is_instance_valid(_gesture_layer):
		_gesture_layer.queue_free()
		_gesture_layer = null
	tutorial_finished.emit()

func is_active() -> bool:
	return _active
