extends Node2D

@onready var animated_sprite = $AnimatedSprite2D
var _cleanup_timer: float = -1.0

func _ready():
	if animated_sprite and not animated_sprite.animation_finished.is_connected(_on_animation_finished):
		animated_sprite.animation_finished.connect(_on_animation_finished)
	reset_pool_state()

func _process(delta):
	# Fallback: guaranteed cleanup after 1.5s so explosions NEVER get stuck
	if _cleanup_timer >= 0.0:
		_cleanup_timer -= delta
		if _cleanup_timer <= 0.0:
			_cleanup_timer = -1.0
			_return_to_pool()

func reset_pool_state():
	show()
	modulate.a = 1.0
	_cleanup_timer = 0.8  # Guaranteed cleanup after 0.8 seconds
	
	# Randomize rotation for variety
	rotation = randf_range(0, TAU)
	
	# Scale pop effect
	scale = Vector2.ZERO
	var st = create_tween()
	st.tween_property(self, "scale", Vector2(1.2, 1.2), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	st.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# Start particles
	if has_node("Sparks"):
		$Sparks.emitting = true
	
	# Light flash
	if has_node("PointLight2D"):
		$PointLight2D.enabled = true
		$PointLight2D.energy = 1.0
		var lt = create_tween()
		lt.tween_property($PointLight2D, "energy", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	# Play the animation — try all possible names
	var asp = get_node_or_null("AnimatedSprite2D")
	if asp and asp.sprite_frames:
		asp.stop()
		asp.frame = 0
		# Find the first valid animation name
		var anim_found := ""
		for anim in asp.sprite_frames.get_animation_names():
			anim_found = anim
			break
		if anim_found != "":
			asp.play(anim_found)
		else:
			# No animation found — just auto-cleanup via timer
			pass

func _on_animation_finished():
	_return_to_pool()

func _return_to_pool():
	_cleanup_timer = -1.0
	hide()
	if not is_inside_tree(): return
	var tree = get_tree()
	if tree == null: return
	var game = tree.current_scene
	if game and "pool_manager" in game and is_instance_valid(game.pool_manager):
		game.pool_manager.return_to_pool(self, "res://scene/explode_animate.tscn")
	else:
		queue_free()
