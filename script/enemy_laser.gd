class_name EnemyLaser extends Area2D

@export var speed = 500
@export var damage = 1
@export var use_natural_color := false  # Skip self_modulate tint for specific laser textures
@export var indestructible := false  # If true, player lasers pass through without exploding

var direction := Vector2.DOWN
var _base_sprite_scale: Vector2
var _shoot_sfx = preload("res://asset/Bonus/sfx_laser1.ogg")
var explosion_scene = preload("res://scene/explode_animate.tscn")

func _ready():
	var sprite = get_node_or_null("Sprite2D")
	if not sprite:
		sprite = get_node_or_null("AnimatedSprite2D")
		if sprite and sprite is AnimatedSprite2D and sprite.sprite_frames:
			sprite.play()
	if sprite:
		_base_sprite_scale = sprite.scale
	else:
		_base_sprite_scale = Vector2.ONE
	z_as_relative = false
	z_index = 150 # Absolute top
	add_to_group("enemy")  # Allow player lasers to target this
	
	# Visual distinction: bright reddish-orange for enemy lasers (unless natural)
	if not use_natural_color:
		self_modulate = Color(2.0, 0.4, 0.2, 1.0)
	
	# Safe signal connections
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	
	var notifier = get_node_or_null("VisibleOnScreenNotifier2D")
	if notifier and not notifier.screen_exited.is_connected(_on_visible_on_screen_notifier_2d_screen_exited):
		notifier.screen_exited.connect(_on_visible_on_screen_notifier_2d_screen_exited)
	
	reset_pool_state()

func reset_pool_state():
	show()
	modulate.a = 1.0
	visible = true
	
	set_process(true)
	set_physics_process(true)
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	
	rotation = direction.angle() + PI/2
	
	# Deferred sound check to allow global_position to be set first in shoot()
	call_deferred("_check_play_sound")


func _check_play_sound():
	if not is_inside_tree(): return
	var vs = get_viewport_rect()
	if vs.has_point(global_position):
		var game = get_tree().current_scene
		if game and "sfx_manager" in game and is_instance_valid(game.sfx_manager):
			game.sfx_manager.play_sfx(_shoot_sfx, -28.0)

func _physics_process(delta):
	global_position += direction * speed * delta

func _on_visible_on_screen_notifier_2d_screen_exited():
	_destroy()

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("take_hit"):
			body.take_hit()
		else:
			body.die()
		_destroy()

func take_damage(_amount := 1):
	if indestructible: return
	# Explode when hit by player laser
	var game = get_tree().current_scene
	if explosion_scene and game:
		var explosion: Node
		if "pool_manager" in game and is_instance_valid(game.pool_manager):
			explosion = game.pool_manager.get_node_from_pool(explosion_scene)
		else:
			explosion = explosion_scene.instantiate()
		if not explosion.get_parent():
			game.add_child.call_deferred(explosion)
		explosion.global_position = global_position
		explosion.scale = Vector2(0.3, 0.3)
		if explosion.has_method("reset_pool_state"):
			explosion.reset_pool_state()
	_destroy()

func _destroy():
	hide()
	set_physics_process(false)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	
	var game = get_tree().current_scene
	if game and "pool_manager" in game and is_instance_valid(game.pool_manager):
		game.pool_manager.return_to_pool(self, scene_file_path)
	else:
		queue_free()
