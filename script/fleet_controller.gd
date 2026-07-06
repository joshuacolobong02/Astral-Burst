extends Node2D
class_name FleetController

@export var rows := 4
@export var cols := 6
@export var spacing := Vector2(60, 50)
@export var base_speed := 150.0
@export var drop_distance := 30.0

var direction := 1.0
var current_speed := 150.0
var dive_timer := 0.0
var total_initial_meteors := 0

var _left_extent := 0.0
var _right_extent := 0.0
var _extent_dirty := true

@onready var enemy_container = $"../EnemyContainer"
@onready var player = $"../Player"

func setup_grid(r: int, c: int, s: Vector2, p_speed: float):
	rows = r
	cols = c
	spacing = s
	base_speed = p_speed * 1.2 # Boost speed slightly for difficulty
	
	# Clear existing
	for child in get_children():
		child.queue_free()
		
	var view_width = 402
	var start_x = (view_width - (cols * spacing.x)) / 2.0
	
	for row in rows:
		for col in cols:
			var slot_pos = Vector2(start_x + (col * spacing.x), 100 + (row * spacing.y))
			spawn_unit(slot_pos)
	
	total_initial_meteors = get_child_count()
	current_speed = base_speed
	_extent_dirty = true

func spawn_unit(slot_pos: Vector2):
	# Dedicated Ship Fleet (No meteors)
	var game = get_tree().current_scene
	var unit_scene = preload("res://scene/enemy_ship.tscn")
	var unit: Node
	
	if game and "pool_manager" in game and is_instance_valid(game.pool_manager):
		unit = game.pool_manager.get_node_from_pool(unit_scene)
	else:
		unit = unit_scene.instantiate()
		
	add_child(unit)
	unit.position = slot_pos
	
	# Use FleetMovement strategy
	unit.movement_strategy = FleetMovement.new()
	
	if game:
		if unit.has_signal("killed") and game.has_method("_on_enemy_killed"):
			if not unit.killed.is_connected(game._on_enemy_killed):
				unit.killed.connect(game._on_enemy_killed)
		if unit.has_signal("hit") and game.has_method("_on_enemy_hit"):
			if not unit.hit.is_connected(game._on_enemy_hit):
				unit.hit.connect(game._on_enemy_hit)
		if unit.has_signal("laser_shot") and game.has_method("_on_enemy_laser_shot"):
			if not unit.laser_shot.is_connected(game._on_enemy_laser_shot):
				unit.laser_shot.connect(game._on_enemy_laser_shot)
	
	if unit.has_method("reset_pool_state"):
		unit.reset_pool_state()
	
	_extent_dirty = true

func _physics_process(delta: float):
	if get_child_count() == 0: return

	# 1. Update Speed based on count (Classic arcade scaling)
	var count = get_child_count()
	var remaining_perc = float(count) / max(1, total_initial_meteors)
	current_speed = base_speed * (2.8 - remaining_perc) # More aggressive scaling

	# 2. Horizontal Movement
	position.x += direction * current_speed * delta
	
	# 3. Edge Detection (Optimized)
	if _extent_dirty:
		_update_extents()
		
	var global_left = position.x + _left_extent
	var global_right = position.x + _right_extent
	
	if (direction > 0 and global_right > 382) or (direction < 0 and global_left < 20):
		direction *= -1
		# Smooth vertical drop
		var drop_tween = create_tween()
		drop_tween.tween_property(self, "position:y", position.y + drop_distance, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		
		# Tighten formation slightly on drop
		spacing *= 0.98 

	# 4. Random Dive Logic
	dive_timer += delta
	# Faster dives: 1.0 to 3.5s interval
	if dive_timer > randf_range(1.0, 3.5):
		trigger_random_dive()
		dive_timer = 0.0

func _update_extents():
	var children = get_children()
	if children.is_empty():
		_left_extent = 0
		_right_extent = 0
		return
		
	_left_extent = INF
	_right_extent = -INF
	for child in children:
		var x = child.position.x
		if x < _left_extent: _left_extent = x
		if x > _right_extent: _right_extent = x
	_extent_dirty = false

func trigger_random_dive():
	var children = get_children()
	if children.is_empty(): return
	
	var unit = children.pick_random()
	var global_start = unit.global_position
	
	# Detach from fleet
	remove_child(unit)
	enemy_container.add_child(unit)
	unit.global_position = global_start
	
	var game = get_tree().current_scene
	if game and game.has_method("_spawn_init"):
		game._spawn_init(unit)
	
	# Switch to Seeker/Dive logic
	if unit is BaseEnemy:
		unit.type = BaseEnemy.Type.SEEKER
		unit.speed *= 1.8
	else:
		# Meteors use DiveMovement strategy
		var strategy = DiveMovement.new()
		if is_instance_valid(player):
			strategy.target_player = player
		strategy.velocity = Vector2(0, 250)
		unit.movement_strategy = strategy
	
	_extent_dirty = true
