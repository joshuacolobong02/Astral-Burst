class_name BaseEnemy extends Area2D

signal killed(points, pos)
signal hit
signal laser_shot(pos, direction)
signal meteor_shot(pos, direction, scale)
signal despawned(node)

enum Type { LINEAR, ORBITAL, ELITE, INFINITY, SEEKER, STRATEGY, STRIKER, STATIONARY, ROLLER, DIVER }
@export var type: Type = Type.STATIONARY

enum ProjectileType { LASER, METEOR }
@export var projectile_type: ProjectileType = ProjectileType.LASER

@export var speed = 150
@export var hp = 1
@export var points = 100
var _max_hp := 1           # Recorded at spawn for critical-HP effects
var _is_critical := false   # True when HP < 20% — triggers red tint + smoke
var _critical_smoke: CPUParticles2D = null

var movement_strategy: MovementStrategy

@onready var hp_label = $HPLabel
@onready var sprite: CanvasItem = _find_sprite()
@onready var gun_muzzle_l: Marker2D = find_child("GunMuzzleL")
@onready var gun_muzzle_r: Marker2D = find_child("GunMuzzleR")

## Returns the left gun barrel global position, or global_position if no marker.
var muzzle_pos_l: Vector2:
	get:
		if gun_muzzle_l and is_instance_valid(gun_muzzle_l):
			return gun_muzzle_l.global_position
		return global_position

## Returns the right gun barrel global position, or global_position if no marker.
var muzzle_pos_r: Vector2:
	get:
		if gun_muzzle_r and is_instance_valid(gun_muzzle_r):
			return gun_muzzle_r.global_position
		return global_position

func _find_sprite() -> CanvasItem:
	if has_node("Sprite2D"):
		return $Sprite2D
	for child in get_children():
		if child is AnimatedSprite2D or child is Sprite2D:
			return child
	return null

var is_dead = false
var is_spawning = false
var flash_modulate = Color.WHITE

static var hit_shader_res = preload("res://script/hit_outline.gdshader")
static var shared_hit_mat: ShaderMaterial
var current_hit_tween: Tween
var _base_scale: Vector2
var _sprite_base_pos: Vector2

# Seeker & Shooting logic
var velocity: Vector2 = Vector2.ZERO
var player: Node2D
var ai_shoot_timer := 0.0
@export var ai_shoot_interval := 1.5

# Ship attack pattern state (AnimatedSprite2D enemies only)
var _ship_shot_count := 0
var _burst_remaining := 0
var _burst_barrel_toggle := false  # alternates L/R barrel during burst
var _burst_dir := Vector2.DOWN
var _burst_timer := 0.0
@export var ship_fire_frame := 0  ## Animation frame when the gun barrels are visible (triggers laser)

# DIVER state machine
enum DiverState { HOLD, DIVING, RETURNING }
var _diver_state := DiverState.HOLD
var _dive_timer := 0.0
var _formation_pos := Vector2.ZERO  # assigned formation position
var _dive_tween: Tween = null

static var _cached_viewport_rect: Rect2
static var _last_rect_update := -1

func _ready():
	add_to_group("enemy")
	if hp_label:
		hp_label.visible = false
	
	if sprite:
		_base_scale = sprite.scale
		_sprite_base_pos = sprite.position
	
	_apply_hit_shader()
	_max_hp = hp  # snapshot starting HP for critical-state ratio
	
	# Initial player search
	player = get_tree().get_first_node_in_group("player")
	
	# Ship enemies fire on animation frame; others use timer
	if sprite is AnimatedSprite2D:
		sprite.frame_changed.connect(_on_ship_frame_changed)
	else:
		ai_shoot_timer = randf_range(0.5, ai_shoot_interval)
	
	reset_pool_state()

func reset_pool_state():
	is_dead = false
	is_spawning = false
	visible = true
	set_process(true)
	set_physics_process(true)
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	if hp_label: hp_label.visible = false
	if sprite:
		sprite.scale = _base_scale
		sprite.position = _sprite_base_pos
		sprite.modulate = Color.WHITE
		sprite.set_instance_shader_parameter("hit_strength", 0.0)
		sprite.set_instance_shader_parameter("outline_width", 0.0)
	_ship_shot_count = 0
	_burst_remaining = 0
	_burst_timer = 0.0
	_diver_state = DiverState.HOLD
	_dive_timer = randf_range(2.0, 5.0)
	if _dive_tween and _dive_tween.is_valid(): _dive_tween.kill()
	# Brief white flash on every spawn / pool re-entry
	flash_spawn()

## Spawn flash: ramp self_modulate WHITE → normal over 0.4 s
func flash_spawn() -> void:
	self_modulate = Color(2.0, 2.0, 2.0, 1.0)  # over-bright white
	var t := create_tween()
	t.tween_property(self, "self_modulate", Color.WHITE, 0.4).set_trans(Tween.TRANS_SINE)

## Hit flash: pulse self_modulate pure white → normal over 0.15 s.
## Call this from take_damage() INSTEAD of or in ADDITION to the shader pulse.
func flash_hit_white() -> void:
	self_modulate = Color(3.0, 3.0, 3.0, 1.0)  # extreme white pop
	var t := create_tween()
	t.tween_property(self, "self_modulate", Color.WHITE, 0.15).set_trans(Tween.TRANS_QUAD)

func _apply_hit_shader():
	if sprite:
		if shared_hit_mat == null:
			shared_hit_mat = ShaderMaterial.new()
			shared_hit_mat.shader = hit_shader_res
		
		sprite.material = shared_hit_mat
		sprite.set_instance_shader_parameter("outline_color", Color.WHITE)
		sprite.set_instance_shader_parameter("outline_width", 0.0)
		sprite.set_instance_shader_parameter("hit_strength", 0.0)

func play_fly_in(target_pos: Vector2, duration: float = 1.0):
	is_spawning = true
	var start_pos = global_position
	
	# ARC PATH SETUP
	var mid_point = (start_pos + target_pos) / 2.0
	var dist = start_pos.distance_to(target_pos)
	var offset_dir = (target_pos - start_pos).rotated(PI/2).normalized()
	var control_point = mid_point + offset_dir * (dist * 0.3) * (1 if randf() > 0.5 else -1)
	
	rotation = (control_point - start_pos).angle() + PI/2
	
	# GHOST TRAIL (Simplified for performance)
	var flight_trail = Line2D.new()
	flight_trail.width = 8.0
	flight_trail.default_color = Color(0.2, 0.5, 1.0, 0.3)
	get_tree().current_scene.add_child.call_deferred(flight_trail)
	
	var tween = create_tween().set_parallel(true)
	
	tween.tween_method(func(t):
		var q0 = start_pos.lerp(control_point, t)
		var q1 = control_point.lerp(target_pos, t)
		var next_pos = q0.lerp(q1, t)
		
		var move_dir = (next_pos - global_position).normalized()
		if move_dir.length() > 0.01:
			var target_rot = move_dir.angle() + PI/2
			rotation = lerp_angle(rotation, target_rot, 0.15)
			
		global_position = next_pos
		flight_trail.add_point(next_pos)
		if flight_trail.get_point_count() > 15:
			flight_trail.remove_point(0)
			
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	
	tween.set_parallel(false)
	tween.tween_callback(func():
		is_spawning = false
		_fade_trail(flight_trail)
		_trigger_soft_landing(target_pos)
	)

func _fade_trail(trail: Line2D):
	var ft = create_tween()
	ft.tween_property(trail, "modulate:a", 0.0, 0.3)
	ft.tween_callback(trail.queue_free)

func _trigger_soft_landing(target_pos: Vector2):
	var final_rot = 0.0
	if is_instance_valid(player):
		var p_dir = (player.global_position - target_pos).normalized()
		final_rot = p_dir.angle() + PI/2
		
	var st = create_tween().set_parallel(true)
	st.tween_property(self, "rotation", final_rot, 0.5).set_trans(Tween.TRANS_SINE)
	st.tween_property(sprite, "scale", _base_scale, 0.4).from(_base_scale * 0.9)

func _physics_process(delta):
	if is_dead or is_spawning: return
	
	# Efficient player tracking
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	
	if movement_strategy:
		movement_strategy.update(self, delta)
	else:
		_apply_default_movement(delta)
				
	# Non-ship enemies use timer-based firing
	if type != Type.LINEAR and not (sprite is AnimatedSprite2D):
		ai_shoot_timer -= delta
		if ai_shoot_timer <= 0:
			shoot()
			ai_shoot_timer = ai_shoot_interval

	# Burst fire follow-up shots (Pattern C)
	if _burst_remaining > 0:
		_burst_timer -= delta
		if _burst_timer <= 0:
			# Alternate between left and right barrel for burst shots
			var burst_pos = muzzle_pos_l if _burst_barrel_toggle else muzzle_pos_r
			_burst_barrel_toggle = !_burst_barrel_toggle
			laser_shot.emit(burst_pos, _burst_dir)
			_burst_remaining -= 1
			_burst_timer = 0.12  # rapid interval between burst shots
			
	if type == Type.STATIONARY and !is_dead and sprite:
		var bob_offset = sin(Time.get_ticks_msec() * 0.003) * 2.0
		sprite.position.y = _sprite_base_pos.y + bob_offset
	
	# Critical HP pulsing red tint
	if _is_critical and not is_dead:
		var pulse = 0.6 + sin(Time.get_ticks_msec() * 0.008) * 0.4  # throb 0.2 ↔ 1.0
		modulate = Color(1.0, pulse * 0.4, pulse * 0.3, 1.0)
	
	_clamp_to_screen()

func _clamp_to_screen():
	if is_dead or is_spawning: return
	
	# FleetController handles its own bounds; ROLLER/DIVER wrap instead of clamping
	var parent = get_parent()
	if parent is FleetController or type == Type.ROLLER or type == Type.DIVER:
		return
		
	# Viewport is 402px wide. Boundaries are 20 and 382.
	global_position.x = clamp(global_position.x, 20.0, 382.0)

func _apply_default_movement(delta):
	match type:
		Type.STATIONARY:
			if is_instance_valid(player):
				var target_dir = (player.global_position - global_position).normalized()
				rotation = lerp_angle(rotation, target_dir.angle() + PI/2, delta * 5.0)
		Type.LINEAR:
			global_position.y += speed * delta
		Type.SEEKER:
			if is_instance_valid(player):
				var target_dir = (player.global_position - global_position).normalized()
				velocity = velocity.lerp(target_dir * speed, delta * 3.0)
				global_position += velocity * delta
				rotation = velocity.angle() + PI/2
			else:
				global_position.y += speed * delta
		Type.STRIKER:
			if is_instance_valid(player):
				var target_y = 180.0 + (get_index() % 4) * 35.0
				if global_position.y < target_y:
					global_position.y += speed * delta * 0.5
				var dx = player.global_position.x - global_position.x
				velocity.x = lerp(velocity.x, clamp(dx * 0.05, -1.0, 1.0) * speed, delta * 2.0)
				global_position.x += velocity.x * delta
				rotation = lerp_angle(rotation, velocity.x * 0.005, delta * 5.0)
			else:
				global_position.y += speed * delta
		Type.ROLLER:
			# Move continuously left; wrap right when off-screen left
			global_position.x -= speed * delta
			var view_w = get_viewport_rect().size.x
			if global_position.x < -80:
				global_position.x = view_w + 80
		Type.DIVER:
			_update_diver(delta)

## DIVER state machine: HOLD → DIVING → RETURNING → HOLD (loop)
func _update_diver(delta: float) -> void:
	match _diver_state:
		DiverState.HOLD:
			# Gently bob at formation position
			var bob = sin(Time.get_ticks_msec() * 0.003 + float(get_index()) * 1.5) * 3.0
			global_position = global_position.lerp(_formation_pos + Vector2(0, bob), delta * 4.0)
			# Count down to next dive
			_dive_timer -= delta
			if _dive_timer <= 0:
				_start_dive()
		DiverState.DIVING:
			pass  # Tween handles movement
		DiverState.RETURNING:
			pass  # Tween handles movement

func _start_dive() -> void:
	_diver_state = DiverState.DIVING
	if _dive_tween and _dive_tween.is_valid(): _dive_tween.kill()
	
	var view_size = get_viewport_rect().size
	# Pick a target near the player or center-bottom if no player
	var dive_target := Vector2(view_size.x / 2.0, view_size.y + 60)
	if is_instance_valid(player):
		dive_target = Vector2(player.global_position.x, view_size.y + 60)
	
	# Curve control point — swoop sideways then down
	var side = 1.0 if global_position.x < view_size.x / 2.0 else -1.0
	var control = Vector2(
		global_position.x + side * randf_range(80, 160),
		(global_position.y + dive_target.y) / 2.0
	)
	
	var start_pos = global_position
	_dive_tween = create_tween()
	_dive_tween.tween_method(func(t: float):
		if is_dead: return
		# Quadratic Bezier: start → control → target
		var a = start_pos.lerp(control, t)
		var b = control.lerp(dive_target, t)
		var pos = a.lerp(b, t)
		global_position = pos
		# Face movement direction
		var next_t = minf(t + 0.02, 1.0)
		var na = start_pos.lerp(control, next_t)
		var nb = control.lerp(dive_target, next_t)
		var next_pos = na.lerp(nb, next_t)
		var dir = (next_pos - pos).normalized()
		if dir.length() > 0.01:
			rotation = dir.angle() + PI/2
	, 0.0, 1.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	
	_dive_tween.tween_callback(_start_return)

func _start_return() -> void:
	_diver_state = DiverState.RETURNING
	if _dive_tween and _dive_tween.is_valid(): _dive_tween.kill()
	
	var view_size = get_viewport_rect().size
	# Re-enter from top, offset horizontally
	global_position = Vector2(_formation_pos.x + randf_range(-60, 60), -60)
	
	var start_pos = global_position
	var target = _formation_pos
	# Curve control — swoop in from the side
	var side = 1.0 if randf() > 0.5 else -1.0
	var control = Vector2(
		start_pos.x + side * randf_range(60, 120),
		(start_pos.y + target.y) / 2.0
	)
	
	_dive_tween = create_tween()
	_dive_tween.tween_method(func(t: float):
		if is_dead: return
		var a = start_pos.lerp(control, t)
		var b = control.lerp(target, t)
		var pos = a.lerp(b, t)
		global_position = pos
		var next_t = minf(t + 0.02, 1.0)
		var na = start_pos.lerp(control, next_t)
		var nb = control.lerp(target, next_t)
		var next_pos = na.lerp(nb, next_t)
		var dir = (next_pos - pos).normalized()
		if dir.length() > 0.01:
			rotation = dir.angle() + PI/2
	, 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	_dive_tween.tween_callback(func():
		_diver_state = DiverState.HOLD
		_dive_timer = randf_range(3.0, 6.0)  # Staggered cooldown before next dive
		rotation = 0.0
	)

## Called by AnimatedSprite2D.frame_changed — fires laser on the gun-visible frame.
func _on_ship_frame_changed():
	if is_dead or is_spawning: return
	var anim_sprite = sprite as AnimatedSprite2D
	if anim_sprite and anim_sprite.frame == ship_fire_frame:
		shoot()

func shoot():
	if is_dead or is_spawning: return
	
	# Static Viewport Cache
	var ticks = Engine.get_process_frames()
	if _last_rect_update != ticks:
		_cached_viewport_rect = get_viewport_rect().grow(100.0)
		_last_rect_update = ticks
		
	if !_cached_viewport_rect.has_point(global_position): return
	
	var dir = Vector2.DOWN
	if is_instance_valid(player):
		dir = (player.global_position - global_position).normalized()
	
	if projectile_type == ProjectileType.METEOR:
		meteor_shot.emit(global_position, dir, Vector2.ONE)
	else:
		# Enemy ship (AnimatedSprite2D): fire one shot from each gun barrel
		if sprite is AnimatedSprite2D:
			laser_shot.emit(muzzle_pos_l, dir)
			laser_shot.emit(muzzle_pos_r, dir)
		elif has_meta("use_spread_fan") and get_meta("use_spread_fan"):
			# 1945-style 3-bullet fan: center + ±15°
			laser_shot.emit(muzzle_pos_l, dir)
			laser_shot.emit(muzzle_pos_l, dir.rotated(deg_to_rad(15.0)))
			laser_shot.emit(muzzle_pos_l, dir.rotated(deg_to_rad(-15.0)))
		else:
			laser_shot.emit(muzzle_pos_l, dir)
	
	# ── Shooting recoil + flash ──
	if sprite and not is_dead:
		var recoil_tween = create_tween()
		sprite.modulate = Color(3.0, 3.0, 3.0, 1.0)  # bright white flash
		recoil_tween.tween_property(sprite, "scale", _base_scale * 1.15, 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		recoil_tween.tween_property(sprite, "scale", _base_scale, 0.1).set_trans(Tween.TRANS_SINE)
		recoil_tween.parallel().tween_property(sprite, "modulate", Color.WHITE, 0.1).set_trans(Tween.TRANS_QUAD)

func die():
	if current_hit_tween: current_hit_tween.kill()
	is_dead = true
	set_physics_process(false)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	
	# Quick fade-out — explosion is handled by game.gd _on_enemy_killed
	var death_tween = create_tween()
	death_tween.tween_property(self, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_QUAD)
	death_tween.tween_callback(func():
		despawned.emit(self)
		hide()
		scale = Vector2.ONE
		modulate.a = 1.0
		set_process(false)
		var game = get_tree().current_scene
		if game and "pool_manager" in game and is_instance_valid(game.pool_manager):
			game.pool_manager.return_to_pool(self, scene_file_path)
		else:
			queue_free()
	)

func _on_visible_on_screen_notifier_2d_screen_exited():
	if type == Type.ROLLER or type == Type.DIVER: return  # These wrap, don't die off-screen
	die()

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("take_hit"):
			body.take_hit()
		else:
			body.die()
		if !is_dead:
			is_dead = true
			killed.emit(points, global_position)
		die()

func take_damage(amount):
	if is_dead or is_spawning: return
	hp -= amount
	flash_hit_white()  # self_modulate white pop for maximum visibility
	if hp_label:
		hp_label.visible = false  # never show HP number on enemy
	
	if sprite:
		if current_hit_tween: current_hit_tween.kill()
		current_hit_tween = create_tween()
		current_hit_tween.set_parallel(true)
		sprite.set_instance_shader_parameter("hit_strength", 1.0)
		sprite.set_instance_shader_parameter("outline_width", 2.0)
		current_hit_tween.tween_method(func(v): sprite.set_instance_shader_parameter("hit_strength", v), 1.0, 0.0, 0.2)
		current_hit_tween.tween_method(func(v): sprite.set_instance_shader_parameter("outline_width", v), 2.0, 0.0, 0.2)
		current_hit_tween.tween_property(sprite, "scale", _base_scale * 1.2, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		current_hit_tween.set_parallel(false)
		current_hit_tween.tween_property(sprite, "scale", _base_scale, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Critical HP state: red tint + smoke when below 20%
	if not _is_critical and _max_hp > 1 and hp > 0 and hp <= int(_max_hp * 0.2):
		_enter_critical_state()

	if hp <= 0:
		is_dead = true
		_cleanup_critical()
		killed.emit(points, global_position)
		die()
	else:
		hit.emit()

## Activates critical-HP visuals: continuous smoke + red pulse (handled in _process).
func _enter_critical_state() -> void:
	_is_critical = true
	# Smoke trail particles
	_critical_smoke = CPUParticles2D.new()
	_critical_smoke.emitting = true
	_critical_smoke.amount = 8
	_critical_smoke.lifetime = 0.6
	_critical_smoke.explosiveness = 0.0  # continuous
	_critical_smoke.direction = Vector2(0, -1)
	_critical_smoke.spread = 30.0
	_critical_smoke.gravity = Vector2(0, -80)
	_critical_smoke.initial_velocity_min = 20.0
	_critical_smoke.initial_velocity_max = 50.0
	_critical_smoke.scale_amount_min = 2.0
	_critical_smoke.scale_amount_max = 4.0
	_critical_smoke.color = Color(0.3, 0.3, 0.3, 0.6)  # dark smoke
	_critical_smoke.z_index = 5
	add_child(_critical_smoke)

## Cleans up critical-state visuals on death.
func _cleanup_critical() -> void:
	_is_critical = false
	modulate = Color.WHITE
	if _critical_smoke and is_instance_valid(_critical_smoke):
		_critical_smoke.emitting = false
		# Let remaining particles fade, then remove
		get_tree().create_timer(0.8).timeout.connect(_critical_smoke.queue_free, CONNECT_ONE_SHOT)
		_critical_smoke = null
