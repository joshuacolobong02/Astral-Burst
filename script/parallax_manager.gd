extends ParallaxBackground
class_name ParallaxManager

@export var scroll_speed: float = 600.0
@export var drift_speed: float = 5.0

var _planet_layers_config: Array[Dictionary] = []
var _star_layers_config: Array[Dictionary] = []
var _target_scroll_speed: float = 600.0

func setup(config: Array[Dictionary]):
	_planet_layers_config = config
	for p in _planet_layers_config:
		p.layer.motion_scale = Vector2.ZERO

func update_parallax(delta: float, current_stage_idx: int, player_pos: Vector2):
	var stage_speed_mult = 1.0 + (float(current_stage_idx) * 0.1)
	scroll_speed = move_toward(scroll_speed, _target_scroll_speed, delta * 100.0)
	var current_scroll_speed = scroll_speed * stage_speed_mult

	# ── Star layers: scroll downward via motion_offset ──
	for s in _star_layers_config:
		s.layer.motion_offset.y += current_scroll_speed * delta * s.speed_mult

	# ── Planet layers: slow independent scroll + rotation ──
	for p in _planet_layers_config:
		if p.layer.visible:
			p.layer.motion_offset.y += current_scroll_speed * delta * p.depth
			p.sprite.rotation += delta * p.rot

func set_target_speed(p_speed: float):
	_target_scroll_speed = p_speed

func reset_offset():
	for s in _star_layers_config:
		s.layer.motion_offset = Vector2.ZERO
	scroll_offset = Vector2.ZERO

## Register star/background layers for direct motion_offset scrolling.
func setup_star_layers(layers: Array) -> void:
	_star_layers_config = []
	for l in layers:
		if l.layer:
			l.layer.motion_scale = Vector2.ZERO  # freeze — only motion_offset drives scroll
			_star_layers_config.append(l)
