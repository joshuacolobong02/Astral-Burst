extends Node2D

func _ready():
	reset_pool_state()

func reset_pool_state():
	if has_node("AnimationPlayer"):
		$AnimationPlayer.play("explode")
		if not $AnimationPlayer.animation_finished.is_connected(_on_animation_finished):
			$AnimationPlayer.animation_finished.connect(_on_animation_finished)
	# Defer so the node is in the tree before we call get_tree()
	call_deferred("_spawn_fire_sparks")

func _spawn_fire_sparks() -> void:
	var fire_tex = load("res://asset/PNG/Effects/fire00.png") as Texture2D
	if not fire_tex: return
	
	var sparks = GPUParticles2D.new()
	sparks.amount = 16
	sparks.lifetime = 0.4
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.texture = fire_tex
	sparks.z_index = 10
	
	var mat = ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 60.0
	mat.initial_velocity_max = 180.0
	mat.gravity = Vector3(0, 40, 0)
	mat.damping_min = 30.0
	mat.damping_max = 60.0
	mat.scale_min = 0.08
	mat.scale_max = 0.2
	
	# Orange → red → transparent
	var grad = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.8, 0.2, 1.0),
		Color(1.0, 0.3, 0.1, 0.8),
		Color(0.6, 0.1, 0.0, 0.0)
	])
	var grad_tex = GradientTexture1D.new()
	grad_tex.gradient = grad
	mat.color_ramp = grad_tex
	
	sparks.process_material = mat
	add_child(sparks)
	# Auto-cleanup after particles finish
	get_tree().create_timer(0.6).timeout.connect(sparks.queue_free)

func _on_animation_finished(_anim_name):
	var game = get_tree().current_scene
	if game and "pool_manager" in game and is_instance_valid(game.pool_manager):
		game.pool_manager.return_to_pool(self, "res://scene/explosion.tscn")
	else:
		queue_free()
