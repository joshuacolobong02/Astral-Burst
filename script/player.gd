class_name Player extends CharacterBody2D

signal laser_shot(laser_scene: PackedScene, position: Vector2, speed_mult: float, direction: Vector2)
signal killed
signal hit(current_hp: int)  # Emitted on each damage, carries remaining HP
signal boost_collected(boost_type: BoostManager.BoostType)
signal boost_expired(boost_type: BoostManager.BoostType)

@onready var player_spawn_pos = $"../PlayerSpawnPos"
@onready var muzzle = $Muzzle
@onready var muzzle_flash = $MuzzleFlash
@onready var laser_sound = $"../SFX/LaserSound"
@onready var sprite = $Sprite2D
@onready var engine_exhaust = get_node_or_null("EngineExhaust")

@export var SPEED = 400.0
@export var ACCELERATION = 2500.0
@export var FRICTION = 2000.0
@export var fire_rate = 0.22 # Base fire rate

var laser_scene = preload("res://scene/laser.tscn")
var missile_scene = preload("res://scene/missile.tscn")

# Effect States
var _active_boosts: Dictionary = {}
var _laser_speed_mult = 1.0
var touch_active := false
var is_dying := false

var max_hp := 1
var hp := 1

var has_shield := false
var laser_level := 1  # 1 = 2 barrels (default), 2 = 4 barrels (after EnemyShip_1)
var shield_sprite: AnimatedSprite2D
var _shield_node: Node2D  # the shield_animation.tscn scene root

@export var is_invincible = false
@export var god_mode = true
var _invincible_timer := 0.0
var _flash_timer := 0.0

var missile_charges := 0  
var _wing_missile_left: Sprite2D
var _wing_missile_right: Sprite2D

var _last_drag_relative := Vector2.ZERO
const TOUCH_DELTA_CLAMP := 800.0  

var _shoot_cooldown := 0.0
var _thruster_left: CPUParticles2D
var _thruster_right: CPUParticles2D

func _ready():
	add_to_group("player")
	if player_spawn_pos:
		global_position = player_spawn_pos.global_position
	
	_setup_shield_visual()
	_setup_wing_missiles()
	_setup_thrusters()

## Clean glowing engine thruster trails (Space Shooter style)
func _setup_thrusters() -> void:
	var star_tex = _make_glow_texture()
	
	# Color gradient: white-hot core → cyan → transparent
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),    # white core
		Color(0.4, 0.8, 1.0, 0.9),    # bright cyan
		Color(0.2, 0.5, 1.0, 0.5),    # blue
		Color(0.1, 0.3, 0.8, 0.0),    # fade out
	])
	
	_thruster_left = _create_thruster(Vector2(-19, 42), star_tex, gradient)
	_thruster_right = _create_thruster(Vector2(19, 42), star_tex, gradient)
	add_child(_thruster_left)
	add_child(_thruster_right)

func _create_thruster(pos: Vector2, tex: Texture2D, grad: Gradient) -> CPUParticles2D:
	var p = CPUParticles2D.new()
	p.position = pos
	p.z_index = -1
	p.emitting = true
	p.amount = 20
	p.lifetime = 0.35
	p.texture = tex
	p.direction = Vector2(0, 1)
	p.spread = 8.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 200.0
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.6
	p.color_ramp = grad
	return p

func _setup_wing_missiles():
	var missile_tex = preload("res://asset/PNG/Boost/Missile.png")
	_wing_missile_left = Sprite2D.new()
	_wing_missile_left.texture = missile_tex
	_wing_missile_left.scale = Vector2(0.08, 0.08)
	_wing_missile_left.position = Vector2(-45, 25)
	_wing_missile_left.visible = false
	add_child(_wing_missile_left)
	_wing_missile_right = Sprite2D.new()
	_wing_missile_right.texture = missile_tex
	_wing_missile_right.scale = Vector2(0.08, 0.08)
	_wing_missile_right.position = Vector2(45, 25)
	_wing_missile_right.visible = false
	add_child(_wing_missile_right)

func _update_wing_missiles():
	var should_show = missile_charges > 0
	if _wing_missile_left: _wing_missile_left.visible = should_show
	if _wing_missile_right: _wing_missile_right.visible = should_show

func _setup_shield_visual():
	# Use the pre-built shield_animation.tscn scene as-is
	var shield_scene = preload("res://scene/shield_animation.tscn")
	_shield_node = shield_scene.instantiate()
	shield_sprite = _shield_node.get_node("AnimatedSprite2D")
	# Make ShieldAnimation (activate) non-looping so animation_finished fires
	shield_sprite.sprite_frames.set_animation_loop("AnimatedPlayerShield", false)
	_shield_node.scale = Vector2(0.55, 0.55)
	_shield_node.visible = false
	_shield_node.z_index = -1
	add_child(_shield_node)

var _shield_pulse_tween: Tween = null

func apply_boost(boost_type: BoostManager.BoostType, duration: float = 20.0):
	if boost_type == BoostManager.BoostType.MISSILE:
		missile_charges = mini(missile_charges + 2, 2)
		_update_wing_missiles()
		boost_collected.emit(boost_type)
		return
	if _active_boosts.has(boost_type):
		_active_boosts[boost_type] = duration
		return
	_active_boosts[boost_type] = duration
	boost_collected.emit(boost_type)
	match boost_type:
		BoostManager.BoostType.LASER_UPGRADE:
			sprite.modulate = Color(1.5, 1.5, 2.0)
		BoostManager.BoostType.LASER_SPEED:
			_laser_speed_mult = 2.5
		BoostManager.BoostType.SHIELD:
			has_shield = true
			if _shield_pulse_tween and _shield_pulse_tween.is_valid():
				_shield_pulse_tween.kill()
			_shield_node.visible = true
			_shield_node.scale = Vector2(0.05, 0.05)
			_shield_node.modulate = Color(0.3, 0.8, 1.0, 0.0)
			_shield_node.rotation = 0.0
			# Skip activation animation — go straight to static idle circle
			shield_sprite.play("ShieldIdle")
			# Smooth scale-up + fade-in
			var t = create_tween().set_parallel(true)
			t.tween_property(_shield_node, "scale", Vector2(0.55, 0.55), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(_shield_node, "modulate:a", 0.85, 0.3).set_trans(Tween.TRANS_SINE)
			t.chain().tween_callback(_start_shield_idle_pulse)

func _on_shield_activate_done() -> void:
	pass  # No longer used — shield goes straight to idle

func _start_shield_idle_pulse() -> void:
	if not is_instance_valid(shield_sprite) or not has_shield:
		return
	# Steady breathing scale — no blinking, no frame changes
	_shield_pulse_tween = create_tween().set_loops()
	_shield_pulse_tween.tween_property(_shield_node, "scale", Vector2(0.60, 0.60), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_shield_pulse_tween.tween_property(_shield_node, "scale", Vector2(0.50, 0.50), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Slow rotation as separate tween
	var rot_tween = create_tween().set_loops()
	rot_tween.tween_property(_shield_node, "rotation", TAU, 8.0).from(0.0)

func _remove_boost(boost_type: BoostManager.BoostType):
	if !_active_boosts.has(boost_type): return
	_active_boosts.erase(boost_type)
	boost_expired.emit(boost_type)
	
	match boost_type:
		BoostManager.BoostType.LASER_UPGRADE:
			sprite.modulate = Color.WHITE
		BoostManager.BoostType.LASER_SPEED:
			_laser_speed_mult = 1.0
		BoostManager.BoostType.SHIELD:
			has_shield = false
			if _shield_pulse_tween and _shield_pulse_tween.is_valid():
				_shield_pulse_tween.kill()
			var t = create_tween().set_parallel(true)
			t.tween_property(_shield_node, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
			t.tween_property(_shield_node, "scale", Vector2(0.1, 0.1), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			t.chain().tween_callback(func():
				shield_sprite.stop()
				_shield_node.visible = false
				_shield_node.rotation = 0.0
			)

func has_laser_boost_active() -> bool:
	return _active_boosts.has(BoostManager.BoostType.LASER_UPGRADE)

func restore_hp() -> void:
	hp = max_hp
	hit.emit(hp)

func get_laser_boost_remaining() -> float:
	var target_type = BoostManager.BoostType.LASER_UPGRADE
	if _active_boosts.has(BoostManager.BoostType.MISSILE):
		target_type = BoostManager.BoostType.MISSILE
	
	if !_active_boosts.has(target_type):
		return 0.0
	return _active_boosts[target_type]

func get_missile_charges() -> int:
	return missile_charges

func get_boost_remaining(boost_type: BoostManager.BoostType) -> float:
	if _active_boosts.has(boost_type):
		return _active_boosts[boost_type]
	return 0.0

func has_boost_active(boost_type: BoostManager.BoostType) -> bool:
	return _active_boosts.has(boost_type)

func make_invincible(duration: float):
	is_invincible = true
	_invincible_timer = duration
	_flash_timer = 0.0

func _process(delta):
	if not visible: return
	
	if is_invincible:
		_invincible_timer -= delta
		_flash_timer -= delta
		if _flash_timer <= 0:
			sprite.visible = !sprite.visible
			_flash_timer = 0.08
		if _invincible_timer <= 0:
			is_invincible = false
			sprite.visible = true
	
	for b_type in _active_boosts.keys():
		_active_boosts[b_type] -= delta
		if _active_boosts[b_type] <= 0:
			_remove_boost(b_type)
	
var shoot_locked := false  # Set by game.gd during cinematic moments

func shoot():
	if is_dying or !visible or shoot_locked: return
	
	var base_dir = Vector2.UP
	var spawn_pos = muzzle.global_position
	
	if laser_level >= 2:
		# Four-way: wing guns + inner barrels
		var offsets = [Vector2(-38, 0), Vector2(38, 0), Vector2(-19, 0), Vector2(19, 0)]
		for off in offsets:
			laser_shot.emit(laser_scene, spawn_pos + off, _laser_speed_mult, base_dir)
	else:
		# Default two-way: wing-tip guns only
		laser_shot.emit(laser_scene, spawn_pos + Vector2(-38, 0), _laser_speed_mult, base_dir)
		laser_shot.emit(laser_scene, spawn_pos + Vector2(38, 0), _laser_speed_mult, base_dir)
		
	if laser_sound:
		var game = get_tree().current_scene
		if game and "sfx_manager" in game and is_instance_valid(game.sfx_manager):
			game.sfx_manager.play_sfx(laser_sound.stream, -32.0)
		elif !laser_sound.playing:
			laser_sound.play()
	
	# 1945-style muzzle flash
	if muzzle_flash:
		muzzle_flash.visible = true
		muzzle_flash.energy = 3.0
		var ft = create_tween()
		ft.tween_property(muzzle_flash, "energy", 0.0, 0.08).set_trans(Tween.TRANS_QUAD)
		ft.tween_callback(func(): muzzle_flash.visible = false)

func shoot_missiles():
	if missile_charges <= 0: return
	missile_charges -= 1
	_update_wing_missiles()
	var offsets = [Vector2(-45, 25), Vector2(45, 25)]
	var game = get_tree().current_scene
	for off in offsets:
		var m: Node
		if game and "pool_manager" in game and is_instance_valid(game.pool_manager):
			m = game.pool_manager.get_node_from_pool(missile_scene)
		else:
			m = missile_scene.instantiate()
			
		m.global_position = global_position + off.rotated(rotation)
		if not m.get_parent():
			game.add_child.call_deferred(m)
		
		# Call reset_pool_state deferred so it happens after the node is in the tree
		if m.has_method("reset_pool_state"):
			m.call_deferred("reset_pool_state")

var _next_targeted_wing := 0  # alternates 0=left, 1=right per tap

## Fire a single missile pre-locked onto enemy. Called by tap-to-target in game.gd.
func shoot_missile_targeted(enemy: Node2D) -> void:
	if missile_charges <= 0: return
	missile_charges -= 1
	_update_wing_missiles()
	var offsets = [Vector2(-45, 25), Vector2(45, 25)]
	var off = offsets[_next_targeted_wing % 2]
	_next_targeted_wing += 1
	var game = get_tree().current_scene
	var m: Node
	if game and "pool_manager" in game and is_instance_valid(game.pool_manager):
		m = game.pool_manager.get_node_from_pool(missile_scene)
	else:
		m = missile_scene.instantiate()
	m.global_position = global_position + off.rotated(rotation)
	# Assign pre-assigned target so it survives the deferred reset_pool_state
	if "_pre_assigned_target" in m:
		m._pre_assigned_target = enemy
	elif "target" in m:
		m.target = enemy
	if not m.get_parent():
		game.add_child.call_deferred(m)
	if m.has_method("reset_pool_state"):
		m.call_deferred("reset_pool_state")


func take_hit():
	if is_invincible or is_dying or god_mode: return
	if has_shield:
		_remove_boost(BoostManager.BoostType.SHIELD)
		make_invincible(1.5)  # Brief immunity after shield breaks
		return
	hp -= 1
	hit.emit(hp)
	if hp <= 0:
		die()
		return
	# Damage feedback — brief invincibility + red flash
	make_invincible(1.0)
	_damage_flash()

func _damage_flash() -> void:
	# Quick red tint flash + scale punch to show damage
	var original_color = sprite.modulate
	sprite.modulate = Color(3.0, 0.3, 0.3)
	var t = create_tween()
	t.tween_property(sprite, "modulate", original_color, 0.2).set_trans(Tween.TRANS_QUAD)
	# Scale punch
	var orig_scale = sprite.scale
	sprite.scale = orig_scale * 1.3
	var st = create_tween()
	st.tween_property(sprite, "scale", orig_scale, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta):
	if is_dying: return
	
	# Movement Logic
	if touch_active:
		var drag_move = _last_drag_relative
		_last_drag_relative = Vector2.ZERO
		if delta > 0:
			velocity = (drag_move / delta).limit_length(TOUCH_DELTA_CLAMP)
		global_position += drag_move
	else:
		var direction = Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down")).normalized()
		if direction != Vector2.ZERO:
			velocity = velocity.move_toward(direction * SPEED, ACCELERATION * delta)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
		move_and_slide()
	
	rotation = lerp_angle(rotation, deg_to_rad(clamp(velocity.x / SPEED, -1.5, 1.5) * 20.0), delta * 10.0)
	
	# Clamp to design resolution 402x874 with margin
	var margin = 20.0
	global_position.x = clamp(global_position.x, margin, 402.0 - margin)
	global_position.y = clamp(global_position.y, margin, 874.0 - margin)
	
	# Physics-synced Shooting Cooldown with precision accumulation
	_shoot_cooldown -= delta
	if _shoot_cooldown <= 0:
		shoot()
		var interval = fire_rate
		if has_laser_boost_active():
			interval *= 0.4
		
		if _shoot_cooldown < -interval: # Handle initial state or huge hitch
			_shoot_cooldown = interval
		else:
			_shoot_cooldown += interval

func die():
	if is_dying or god_mode: return
	_active_boosts.clear()
	_laser_speed_mult = 1.0
	has_shield = false
	# laser_level intentionally preserved across deaths
	missile_charges = 0
	_update_wing_missiles()
	if _shield_node:
		if _shield_pulse_tween and _shield_pulse_tween.is_valid():
			_shield_pulse_tween.kill()
		_shield_node.modulate.a = 0.0
		shield_sprite.stop()
		_shield_node.visible = false
		_shield_node.rotation = 0.0
	
	is_dying = true
	if _thruster_left: _thruster_left.emitting = false
	if _thruster_right: _thruster_right.emitting = false
	if engine_exhaust: engine_exhaust.emitting = false
	set_process(false)
	set_physics_process(false)
	killed.emit()

## Respawn the player at the given position (or current pos) with full HP and invincibility.
func respawn(at_position: Vector2 = Vector2.ZERO) -> void:
	if at_position != Vector2.ZERO:
		global_position = at_position
	hp = max_hp
	is_dying = false
	is_invincible = false
	_invincible_timer = 0.0
	_flash_timer = 0.0
	sprite.visible = true
	sprite.modulate = Color.WHITE
	scale = Vector2.ONE
	modulate.a = 1.0
	rotation = 0.0
	velocity = Vector2.ZERO
	visible = true
	set_process(true)
	set_physics_process(true)
	if _thruster_left: _thruster_left.emitting = true
	if _thruster_right: _thruster_right.emitting = true
	if engine_exhaust: engine_exhaust.emitting = true
	make_invincible(2.0)
	hit.emit(hp)

func _input(event):
	if event is InputEventScreenTouch:
		touch_active = event.pressed
		if not touch_active: _last_drag_relative = Vector2.ZERO
	elif event is InputEventScreenDrag and touch_active:
		_last_drag_relative += event.relative
	if event.is_action_pressed("fire_missile") and missile_charges > 0:
		shoot_missiles()

func upgrade_fire_rate(): 
	fire_rate = max(0.1, fire_rate - 0.05)

static func _make_glow_texture() -> GradientTexture2D:
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	var t = GradientTexture2D.new()
	t.gradient = g
	t.width = 32; t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0)
	return t
