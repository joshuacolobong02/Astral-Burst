class_name MeteorProjectile extends Area2D

signal killed(points, pos)
signal despawned(node)
@export var speed: float = 120.0
@export var damage: int = 1
@export var points: int = 50
@export var direction: Vector2 = Vector2.DOWN
@export var rotation_speed: float = 0.0

# Wave movement properties (supported by SimpleMovement strategy)
@export var wave_amplitude: float = 0.0
@export var wave_frequency: float = 0.0
@export var phase_offset: float = 0.0
var time_passed: float = 0.0

var movement_strategy: MovementStrategy = SimpleMovement.new()

var explosion_scene = preload("res://scene/explode_animate.tscn")
@onready var sprite = $Sprite2D
@onready var trail = $Trail
@onready var glow = $PointLight2D
var _glow_pulse_time := 0.0
var _smoke_trail: CPUParticles2D
var _heat_aura: Sprite2D
static var _last_shake_time := 0.0  # Shared cooldown for meteor screen shake

var _is_exploding = false

func _ready():
	add_to_group("enemy")
	if has_meta("custom_texture"):
		sprite.texture = get_meta("custom_texture")
	_setup_smoke_trail()
	_setup_heat_aura()
	reset_pool_state()

## Smoke trail — wider, slower particles behind the fire for atmospheric depth
func _setup_smoke_trail() -> void:
	_smoke_trail = CPUParticles2D.new()
	_smoke_trail.amount = 15
	_smoke_trail.lifetime = 0.6
	_smoke_trail.emitting = true
	_smoke_trail.z_index = -2
	_smoke_trail.direction = Vector2(0, 1)
	_smoke_trail.spread = 25.0
	_smoke_trail.gravity = Vector2.ZERO
	_smoke_trail.initial_velocity_min = 30.0
	_smoke_trail.initial_velocity_max = 70.0
	_smoke_trail.scale_amount_min = 3.0
	_smoke_trail.scale_amount_max = 6.0
	var smoke_grad = Gradient.new()
	smoke_grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	smoke_grad.colors = PackedColorArray([
		Color(0.4, 0.35, 0.3, 0.3),
		Color(0.3, 0.25, 0.2, 0.15),
		Color(0.2, 0.15, 0.1, 0.0),
	])
	_smoke_trail.color_ramp = smoke_grad
	add_child(_smoke_trail)

## Heat shimmer aura — subtle pulsing glow ring around the meteor
func _setup_heat_aura() -> void:
	# Procedural radial gradient — tiny warm glow, not the rock texture
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.6, 0.2, 0.5), Color(1.0, 0.4, 0.1, 0.2), Color(1, 1, 1, 0)])
	var tex = GradientTexture2D.new()
	tex.gradient = g; tex.width = 32; tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5); tex.fill_to = Vector2(0.5, 0.0)
	_heat_aura = Sprite2D.new()
	_heat_aura.texture = tex
	_heat_aura.scale = Vector2(0.5, 0.5)
	_heat_aura.modulate = Color(1.0, 0.5, 0.1, 0.25)
	_heat_aura.z_index = -1
	add_child(_heat_aura)

func reset_pool_state():
	_is_exploding = false
	time_passed = 0.0
	_glow_pulse_time = 0.0
	show()
	set_physics_process(true)
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	# Randomized tumble rotation per spawn
	rotation_speed = randf_range(-3.0, 3.0)
	# Spawn scale-in animation
	if sprite:
		sprite.scale = Vector2.ZERO
		var target_scale = Vector2(0.25, 0.25)
		var t = create_tween()
		t.tween_property(sprite, "scale", target_scale * 1.15, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(sprite, "scale", target_scale, 0.1).set_trans(Tween.TRANS_SINE)
	if _smoke_trail:
		_smoke_trail.emitting = true
	if _heat_aura:
		_heat_aura.visible = true

func _physics_process(delta):
	if movement_strategy:
		movement_strategy.update(self, delta)
	
	# Speed-reactive trail
	if trail:
		var speed_t = clamp(speed / 400.0, 0.3, 1.0)
		trail.scale_amount_min = lerp(0.03, 0.12, speed_t)
		trail.scale_amount_max = lerp(0.08, 0.2, speed_t)
		trail.initial_velocity_max = lerp(60.0, 150.0, speed_t)
	
	# Glow pulse + heat aura pulse (subtle)
	if glow:
		_glow_pulse_time += delta * 4.0
		glow.energy = 1.0 + sin(_glow_pulse_time) * 0.4
	if _heat_aura:
		var pulse = 0.5 + sin(_glow_pulse_time * 1.5) * 0.1
		_heat_aura.scale = Vector2(pulse, pulse)
		_heat_aura.modulate.a = 0.15 + sin(_glow_pulse_time * 2.0) * 0.05

func update_movement(delta):
	if movement_strategy:
		movement_strategy.update(self, delta)

func _on_visible_on_screen_notifier_2d_screen_exited():
	_destroy()

func _on_body_entered(body):
	if _is_exploding: return
	if body is Player:
		if body.has_method("take_hit"):
			body.take_hit()
		else:
			body.die()
		explode()

func take_damage(_amount):
	if _is_exploding: return
	killed.emit(points, global_position)
	explode()

func explode():
	if _is_exploding: return
	_is_exploding = true
	
	# Stop trails
	if _smoke_trail: _smoke_trail.emitting = false
	if _heat_aura: _heat_aura.visible = false
	
	var game = get_tree().current_scene
	
	# ── Debris fragments — small rock chunks fly outward ──
	var debris = CPUParticles2D.new()
	debris.emitting = true
	debris.one_shot = true
	debris.amount = 4
	debris.lifetime = 0.5
	debris.explosiveness = 1.0
	debris.direction = Vector2(0, 0)
	debris.spread = 180.0
	debris.gravity = Vector2(0, 300)
	debris.initial_velocity_min = 80.0
	debris.initial_velocity_max = 200.0
	debris.angular_velocity_min = -400.0
	debris.angular_velocity_max = 400.0
	debris.scale_amount_min = 1.5
	debris.scale_amount_max = 3.0
	var debris_grad = Gradient.new()
	debris_grad.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	debris_grad.colors = PackedColorArray([
		Color(1.0, 0.7, 0.3, 1.0),
		Color(0.6, 0.3, 0.1, 0.7),
		Color(0.3, 0.15, 0.05, 0.0),
	])
	debris.color_ramp = debris_grad
	debris.global_position = global_position
	game.add_child.call_deferred(debris)
	# Auto-cleanup debris after particles finish
	get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(debris): debris.queue_free())
	
	# ── Camera shake on impact (cooldown to avoid spam during storms) ──
	var current_time = Time.get_ticks_msec() / 1000.0
	if game.has_method("shake_camera") and (current_time - _last_shake_time) > 0.3:
		game.shake_camera(2.0, 0.1)
		_last_shake_time = current_time
	
	# ── Main explosion ──
	if explosion_scene:
		var explosion: Node
		if game and "pool_manager" in game and is_instance_valid(game.pool_manager):
			explosion = game.pool_manager.get_node_from_pool(explosion_scene)
		else:
			explosion = explosion_scene.instantiate()
			
		if not explosion.get_parent():
			game.add_child.call_deferred(explosion)
		explosion.global_position = global_position
		explosion.scale = Vector2(0.5, 0.5)
		if explosion.has_method("reset_pool_state"):
			explosion.reset_pool_state()
	
	if has_node("ExplosionSound"):
		var sound = $ExplosionSound
		if game and "sfx_manager" in game and is_instance_valid(game.sfx_manager):
			game.sfx_manager.play_sfx(sound.stream, sound.volume_db)
		else:
			var temp_sfx = AudioStreamPlayer.new()
			temp_sfx.stream = sound.stream
			temp_sfx.volume_db = sound.volume_db
			temp_sfx.bus = &"SFX"
			game.add_child.call_deferred(temp_sfx)
			temp_sfx.play()
			temp_sfx.finished.connect(temp_sfx.queue_free)
	
	_destroy()

func _destroy():
	despawned.emit(self)
	hide()
	set_physics_process(false)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	
	var game = get_tree().current_scene
	if game and "pool_manager" in game and is_instance_valid(game.pool_manager):
		game.pool_manager.return_to_pool(self, "res://scene/meteor_projectile.tscn")
	else:
		queue_free()

func set_texture(tex):
	set_meta("custom_texture", tex)
	if sprite:
		sprite.texture = tex
