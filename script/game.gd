extends Node2D

@export var enemy_scenes: Array[PackedScene] = []

@onready var timer = $EnemySpawnTimer
@onready var enemy_container = $EnemyContainer
@onready var powerup_container = $PowerupContainer
@onready var laser_container = $LaserContainer
@onready var hud = $UILayer/HUD
@onready var gos = $UILayer/GameOverScreen
@onready var player = $Player
@onready var pb = $ParallaxBackground
@onready var nebula_layer = $ParallaxBackground/NebulaLayer
@onready var deep_star_layer = $ParallaxBackground/DeepStarLayer
@onready var mid_star_layer = $ParallaxBackground/MidStarLayer
@onready var star_layer = $ParallaxBackground/StarLayer
@onready var start_menu = $UILayer/StartMenu
@onready var intro_earth = $IntroEarth
@onready var camera = $Camera2D

@onready var music_manager = $MusicManager
@onready var hit_sound = $SFX/HitSound
@onready var explode_sound = $SFX/ExplodeSound
@onready var music_player = $SFX/MusicPlayer
@onready var game_over_sound = $SFX/GameOverSound

var pool_manager: PoolManager
var sfx_manager: SoundManager
var pm: ParallaxManager

# Backgrounds
@onready var moon_layer = $ParallaxBackground/MoonLayer
@onready var moon_sprite = $ParallaxBackground/MoonLayer/Moon
@onready var earth_layer = $ParallaxBackground/EarthLayer
@onready var earth_sprite = $ParallaxBackground/EarthLayer/Earth
@onready var mars_layer = $ParallaxBackground/MarsLayer
@onready var mars_sprite = $ParallaxBackground/MarsLayer/Mars


@onready var jupiter_layer = $ParallaxBackground/JupiterLayer
@onready var jupiter_sprite = $ParallaxBackground/JupiterLayer/Jupiter
@onready var saturn_layer = $ParallaxBackground/SaturnLayer
@onready var saturn_sprite = $ParallaxBackground/SaturnLayer/Saturn
@onready var uranus_layer = $ParallaxBackground/UranusLayer
@onready var uranus_sprite = $ParallaxBackground/UranusLayer/Uranus
@onready var neptune_layer = $ParallaxBackground/NeptuneLayer
@onready var neptune_sprite = $ParallaxBackground/NeptuneLayer/Neptune
@onready var scattered_layer = $ParallaxBackground/ScatteredLayer
@onready var scattered_sprite = $ParallaxBackground/ScatteredLayer/Scattered
@onready var ice_planet_layer = $ParallaxBackground/IcePlanetLayer
@onready var ice_planet_sprite = $ParallaxBackground/IcePlanetLayer/IcePlanet

var explosion_scene = preload("res://scene/explode_animate.tscn")
var laser_scene = preload("res://scene/laser.tscn")
var player_scene = preload("res://scene/player.tscn")

# Bosses
var moon_boss_scene = preload("res://scene/moon_boss.tscn")
var moon_guardian_scene = preload("res://scene/moon_guardian.tscn")
var mars_guardian_scene = preload("res://scene/earth_guardian.tscn")
var meteor_boss_scene = preload("res://scene/meteor_boss.tscn")
var guardian_red_scene = preload("res://scene/guardian_red.tscn")

var saturn_boss_scene = preload("res://scene/saturn_boss.tscn")
var uranus_boss_scene = preload("res://scene/uranus_boss.tscn")
var neptune_boss_scene = preload("res://scene/neptune_boss.tscn")
var scattered_boss_scene = preload("res://scene/scattered_boss.tscn")
var oort_boss_scene = preload("res://scene/oort_boss.tscn")

# Enemies
var basic_enemy_scene = preload("res://scene/enemy.tscn")
var diver_enemy_scene = preload("res://scene/diver_enemy.tscn")
var large_enemy_scene = preload("res://scene/large_enemy.tscn")

var moon_enemy_1 = preload("res://scene/enemy_1.tscn")
var moon_enemy_2 = preload("res://scene/enemy_2.tscn")
var enemy_ship_scene = preload("res://scene/enemy_ship_1.tscn")
var enemy_ship_2_scene = preload("res://scene/enemy_ship_2.tscn")
var enemy_ship_3_scene = preload("res://scene/enemy_ship_3.tscn")
var enemy_ship_4_scene = preload("res://scene/enemy_ship_4.tscn")
var kamikaze_child_scene = preload("res://scene/kamikaze_child.tscn")
var enemy_laser_scene = preload("res://scene/enemy_laser.tscn")
var enemy_ship_1_laser_scene = preload("res://scene/enemy_ship_1_laser.tscn")
var enemy_ship_2_laser_scene = preload("res://scene/enemy_ship_2_laser.tscn")
var enemy_ship_4_laser_scene = preload("res://scene/enemy_ship_4_laser.tscn")
var meteor_projectile_scene = preload("res://scene/meteor_projectile.tscn")

# Stage-specific meteor textures
var _meteor_textures_red := [
	preload("res://asset/PNG/Meteors/MeteorRed1.png"),
	preload("res://asset/PNG/Meteors/MeteorRed2.png"),
	preload("res://asset/PNG/Meteors/MeteorRed3.png"),
	preload("res://asset/PNG/Meteors/MeteorRed4.png"),
	preload("res://asset/PNG/Meteors/MeteorRed5.png"),
]
var _meteor_textures_silver := [
	preload("res://asset/PNG/Meteors/MeteorSilver1.png"),
	preload("res://asset/PNG/Meteors/MeteorSilver2.png"),
	preload("res://asset/PNG/Meteors/MeteorSilver3.png"),
	preload("res://asset/PNG/Meteors/MeteorSilver4.png"),
	preload("res://asset/PNG/Meteors/MeteorSilver5.png"),
]
var _meteor_textures_yellow := [
	preload("res://asset/PNG/Meteors/MeteorYellow1.png"),
	preload("res://asset/PNG/Meteors/MeteorYellow2.png"),
	preload("res://asset/PNG/Meteors/MeteorYellow3.png"),
	preload("res://asset/PNG/Meteors/MeteorYellow4.png"),
	preload("res://asset/PNG/Meteors/MeteorYellow5.png"),
]

# Powerups (loaded at runtime to avoid preload/parse-time failures)
var laser_boost_scene: PackedScene
var missile_boost_scene: PackedScene
var shield_boost_scene: PackedScene
var coin_boost_scene: PackedScene
var speed_boost_scene: PackedScene
var boost_bag_scene: PackedScene
var combo_gift_scene: PackedScene

var fleet_controller: Node2D = null
var boost_manager: BoostManager = null

enum Stage { SPACE, MOON, MARS, JUPITER, SATURN, URANUS, NEPTUNE, SCATTERED, ICE_PLANET }
var current_stage = Stage.SPACE
var _planet_tweens: Dictionary = {}  # Stage -> Array[Tween] for bob/rotation tweens
var time_elapsed = 0.0
var boss_spawned = false
var current_formation_index = 0
var formation_stage = 0 
var formation_counter = 0

var score := 0:
	set(value):
		score = value
		if hud:
			hud.score = score
		if score > high_score:
			high_score = score
		check_stage_transition()

var lives := 3:
	set(value):
		lives = value
		if hud:
			hud.update_lives(lives)
		
var high_score
var game_started = false

var _wave_active = false
var _is_waiting_for_next_wave = false
var _is_transitioning = false
var _jupiter_boss_defeated := false
var _saturn_ship4: BaseEnemy = null
var _boost_drop_timer := 0.0
var _meteor_wave_active := false    # True while a meteor wave burst is in progress
var _meteor_wave_timer := 8.0      # Countdown to next meteor wave (first after 8s)
var _ship3_wave_count := 0          # Tracks Ship_3 swarm waves (max 2, then back to meteors)

## True when post-Jupiter cycle is in its "meteor" phase (waves 3-4).
func _is_ship3_meteor_phase() -> bool:
	return _jupiter_boss_defeated and _ship3_wave_count >= 2
var _boosts_paused := false  # True after Jupiter boss defeat, cleared at Saturn

# ── Rapid-Kill Combo ──
var _rapid_kill_count := 0
var _rapid_kill_timer := 0.0
const RAPID_KILL_WINDOW := 1.5  # seconds between kills to keep combo alive

# ── Intro Sequence ──
var intro_active := false
var _intro_elapsed := 0.0
var _intro_meteor_cooldown := 0.0
var _intro_ship: Node = null  # ref to track HP for HUD bar
var _moon_transition_triggered := false  # prevents double-triggering Moon transition
var _coin_shower_cooldown := 0.0  # teaser coin drops during 7k-8k window
var formations_enabled := false  # Set to true to re-enable wave formations
var _player_has_permanent_laser := false  # Persists laser_level across player respawns

var scroll_speed = 600
var drift_speed = 5
var _last_meteor_patterns: Array[String] = []
var _planet_layers_config: Array[Dictionary] = []

@onready var death_blur = $DeathBlur
@onready var death_flash = $DeathFlash

var _launch_tween: Tween

const WAVE_SEQUENCE = [
	"V", "DIAMOND", "SQUAD", "X_PATTERN", "CIRCLE", 
	"DOUBLE_V", "HEXAGON", "GRID", "WAVE", "CROSS",
	"SCATTER", "WALL", "PINCER", "DIAGONAL", "SPIRAL", "SQUAD"
]

var _total_enemy_count := 0

func _spawn_init(node: Node):
	if not node.despawned.is_connected(_on_enemy_despawned):
		node.despawned.connect(_on_enemy_despawned)
	# Only count non-ambient nodes for wave clearing
	if not node.has_meta("is_ambient"):
		node.set_meta("is_counted", true)
		_total_enemy_count += 1

func _on_enemy_despawned(node: Node):
	if node.has_meta("is_counted"):
		_total_enemy_count = max(0, _total_enemy_count - 1)
		node.remove_meta("is_counted")

func _ready():
	# Instantiate Managers
	pool_manager = PoolManager.new()
	pool_manager.name = "PoolManager"
	add_child(pool_manager)
	
	sfx_manager = SoundManager.new()
	sfx_manager.name = "SoundManager"
	add_child(sfx_manager)
	
	pb.set_script(load("res://script/parallax_manager.gd"))
	pm = pb as ParallaxManager
	
	reset_game_state()
	process_mode = PROCESS_MODE_ALWAYS 
	
	_planet_layers_config = [
		{"layer": earth_layer, "sprite": earth_sprite, "rot": 0.02, "depth": 0.12},
		{"layer": moon_layer, "sprite": moon_sprite, "rot": 0.04, "depth": 0.1},
		{"layer": mars_layer, "sprite": mars_sprite, "rot": 0.03, "depth": 0.06},
		{"layer": jupiter_layer, "sprite": jupiter_sprite, "rot": 0.02, "depth": 0.08},
		{"layer": saturn_layer, "sprite": saturn_sprite, "rot": 0.03, "depth": 0.09},
		{"layer": uranus_layer, "sprite": uranus_sprite, "rot": 0.07, "depth": 0.08},
		{"layer": neptune_layer, "sprite": neptune_sprite, "rot": 0.04, "depth": 0.07},
		{"layer": scattered_layer, "sprite": scattered_sprite, "rot": 0.02, "depth": 0.06},
		{"layer": ice_planet_layer, "sprite": ice_planet_sprite, "rot": 0.03, "depth": 0.05},
	]
	if ice_planet_layer == null:
		push_warning("IcePlanetLayer not found in scene – ice planet stage will be skipped")
		_planet_layers_config = _planet_layers_config.filter(func(p): return p.layer != null)
	
	pm.setup(_planet_layers_config)
	
	# ── Apply graphics quality settings (particles, shaders) ──
	GraphicsSettings.apply()
	GraphicsSettings.quality_changed.connect(_on_graphics_quality_changed)
	
	# Register all star/background layers for direct motion_offset scrolling
	pm.setup_star_layers([
		{"layer": nebula_layer, "speed_mult": 0.05},       # slowest — deep nebula
		{"layer": deep_star_layer, "speed_mult": 0.12},     # distant stars
		{"layer": mid_star_layer, "speed_mult": 0.25},      # mid-depth stars
		{"layer": star_layer, "speed_mult": 0.45},          # foreground stars — fastest
	])
	
	# Preload BoostManager so power_up.gd can resolve BoostManager.BoostType
	var _bm = load("res://script/boost_manager.gd") as GDScript
	laser_boost_scene = _load_boost_scene("res://scene/laser_upgrade.tscn")
	missile_boost_scene = _load_boost_scene("res://scene/missile_boost.tscn")
	shield_boost_scene = _load_boost_scene("res://scene/shield_boost.tscn")
	coin_boost_scene = _load_boost_scene("res://scene/coin_boost.tscn")
	speed_boost_scene = _load_boost_scene("res://scene/laser_speed.tscn")
	boost_bag_scene = _load_boost_scene("res://scene/combo_gift.tscn")
	combo_gift_scene = _load_boost_scene("res://scene/combo_gift.tscn")
	
	_warm_up_resources_async()
	
	# ── Subtle star particles for extra depth ──
	var star_tex = _make_glow_texture()
	var vw = get_viewport_rect().size
	
	var near_stars = CPUParticles2D.new()
	near_stars.name = "NearStarfield"
	near_stars.z_index = -1
	near_stars.emitting = true
	near_stars.amount = 25
	near_stars.lifetime = 4.0
	near_stars.texture = star_tex
	near_stars.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	near_stars.emission_rect_extents = Vector2(vw.x / 2.0, 5)
	near_stars.direction = Vector2(0, 1)
	near_stars.spread = 5.0
	near_stars.gravity = Vector2.ZERO
	near_stars.initial_velocity_min = 200.0
	near_stars.initial_velocity_max = 400.0
	near_stars.scale_amount_min = 0.2
	near_stars.scale_amount_max = 0.5
	near_stars.color = Color(1.0, 1.0, 1.0, 0.8)
	near_stars.global_position = Vector2(vw.x / 2.0, -20)
	add_child(near_stars)
	
	var save_file = FileAccess.open("user://save.data", FileAccess.READ)
	if save_file!=null: high_score = save_file.get_32()
	else: high_score = 0; save_game()
	
	self.score = 0
	self.lives = 3
	hud.visible = false
	timer.stop()
	player.set_process(false)
	player.set_physics_process(false)
	
	moon_layer.visible = false; earth_layer.visible = false; mars_layer.visible = false
	jupiter_layer.visible = false; saturn_layer.visible = false
	uranus_layer.visible = false; neptune_layer.visible = false; scattered_layer.visible = false
	ice_planet_layer.visible = false
	
	if player:
		player.killed.connect(_on_player_killed)
		player.laser_shot.connect(_on_player_laser_shot)
		player.hit.connect(_on_player_hit)
	if hud:

		hud.missile_fire_pressed.connect(_on_missile_fire_pressed)
	if start_menu:
		start_menu.start_game.connect(_on_start_game)
		start_menu.countdown_started.connect(_on_countdown_started)
		if start_menu.has_signal("start_tutorial"):
			start_menu.start_tutorial.connect(_on_start_tutorial)
	if gos:
		gos.restart.connect(_on_restart_requested)
		gos.quit_pressed.connect(func(): get_tree().quit())
	
	if intro_earth: intro_earth.position = Vector2(201, 874); intro_earth.visible = true; intro_earth.modulate.a = 1.0
	# Ship fly-in: start below screen and fly up to start position
	player.global_position = Vector2(201, 950); camera.zoom = Vector2(1.2, 1.2)
	player.visible = true
	var fly_in = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fly_in.tween_property(player, "global_position:y", 700.0, 1.2)
	
	fleet_controller = Node2D.new(); fleet_controller.set_script(load("res://script/fleet_controller.gd"))
	fleet_controller.name = "FleetController"; add_child(fleet_controller)
	
	# INITIALIZE BOOST MANAGER
	boost_manager = BoostManager.new()
	boost_manager.name = "BoostManager"
	boost_manager.laser_boost_scene = laser_boost_scene
	boost_manager.missile_boost_scene = missile_boost_scene
	boost_manager.shield_boost_scene = shield_boost_scene
	boost_manager.speed_boost_scene = speed_boost_scene
	boost_manager.boost_bag_scene = boost_bag_scene
	boost_manager.combo_gift_scene = combo_gift_scene
	boost_manager.combo_gift_spawned.connect(_on_combo_gift_spawned)
	add_child(boost_manager)
	
	if laser_container:
		laser_container.z_index = 100
		laser_container.z_as_relative = false
	
	timer.one_shot = true

func _warm_up_resources_async():
	var scenes_to_warm = [
		laser_scene, basic_enemy_scene, diver_enemy_scene, large_enemy_scene, moon_enemy_1, moon_enemy_2,
		meteor_projectile_scene, explosion_scene, player_scene
	]
	for scene in scenes_to_warm:
		if scene:
			var instance = scene.instantiate()
			instance.process_mode = PROCESS_MODE_DISABLED
			add_child(instance)
			instance.visible = false
			# Give the engine 1 frame to process this instance before freeing
			await get_tree().process_frame
			instance.queue_free()

## Procedural replacement for missing star effect textures (star1.png etc.)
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

func _input(event):
	if not game_started: return
	var pos: Vector2
	var pressed := false
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT: return
		pos = event.position
		pressed = event.pressed
	elif event is InputEventScreenTouch:
		pos = event.position
		pressed = event.pressed
	else: return
	if not pressed: return

	# ── Missile Button fallback (fires all charges at nearest enemy) ──
	var mb = hud.get_node_or_null("MissileButton")
	if mb and mb.visible and mb.get_global_rect().has_point(pos):
		if player and is_instance_valid(player) and player.get_missile_charges() > 0:
			player.shoot_missiles()
			hud.show_missile_button(player.get_missile_charges())
			get_viewport().set_input_as_handled()
		return

	# ── Tap-to-Target: tap anywhere on an enemy to fire one homing missile ──
	if not (player and is_instance_valid(player) and player.get_missile_charges() > 0): return

	# Convert screen pos → world pos
	var world_pos = get_canvas_transform().affine_inverse() * pos

	# Physics point query to detect if an enemy was tapped
	var space = get_world_2d().direct_space_state
	var params = PhysicsPointQueryParameters2D.new()
	params.position = world_pos
	params.collide_with_areas = true
	params.collide_with_bodies = true
	params.collision_mask = 0b1111111111  # broad mask — catches all layers

	var results = space.intersect_point(params, 8)

	var tapped_enemy: Node2D = null
	for result in results:
		var col = result.collider
		if col == null or not is_instance_valid(col): continue
		# Accept any enemy-like node (enemy, boss, guardian, meteor)
		if col is BaseEnemy or col is MeteorProjectile or col.has_method("take_damage"):
			if not col.is_in_group("player") and not col.is_in_group("powerup"):
				tapped_enemy = col
				break

	if tapped_enemy:
		_show_target_lock(tapped_enemy)
		# Brief 0.2s delay so the lock animation is visible before the missile fires
		await get_tree().create_timer(0.2).timeout
		if is_instance_valid(tapped_enemy) and player and is_instance_valid(player):
			player.shoot_missile_targeted(tapped_enemy)
		hud.show_missile_button(player.get_missile_charges())
		get_viewport().set_input_as_handled()

## Draws a lock-on crosshair on the target enemy, animates it, then frees it.
func _show_target_lock(enemy: Node2D) -> void:
	if not is_instance_valid(enemy): return

	var reticle = Node2D.new()
	reticle.global_position = enemy.global_position
	add_child(reticle)

	# Four bracket corners
	var bracket_color := Color(1.0, 0.2, 0.1, 1.0)
	var r := 28.0  # radius of the reticle
	var blen := 10.0  # bracket arm length
	var corners = [
		[Vector2(-r, -r), Vector2(-r+blen, -r), Vector2(-r, -r+blen)],
		[Vector2( r, -r), Vector2( r-blen, -r), Vector2( r, -r+blen)],
		[Vector2(-r,  r), Vector2(-r+blen,  r), Vector2(-r,  r-blen)],
		[Vector2( r,  r), Vector2( r-blen,  r), Vector2( r,  r-blen)]
	]
	for corner in corners:
		var h = Line2D.new()
		h.points = PackedVector2Array([corner[0], corner[1]])
		h.width = 2.5; h.default_color = bracket_color
		reticle.add_child(h)
		var v = Line2D.new()
		v.points = PackedVector2Array([corner[0], corner[2]])
		v.width = 2.5; v.default_color = bracket_color
		reticle.add_child(v)

	# Center dot
	var dot = ColorRect.new()
	dot.size = Vector2(5, 5)
	dot.position = Vector2(-2.5, -2.5)
	dot.color = bracket_color
	reticle.add_child(dot)

	# Animate: scale in, flash, then fade out
	reticle.scale = Vector2(1.8, 1.8)
	reticle.modulate = Color(1, 1, 1, 0)
	var t = create_tween().set_parallel(true)
	t.tween_property(reticle, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(reticle, "modulate:a", 1.0, 0.1)
	await t.finished

	# Brief hold at full opacity
	await get_tree().create_timer(0.1).timeout

	# Fade out
	var out = create_tween()
	out.tween_property(reticle, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
	out.tween_callback(reticle.queue_free)

func _process(delta):
	if Input.is_action_just_pressed("quit"): get_tree().quit()
	elif Input.is_action_just_pressed("reset"): reset_game_state(); get_tree().reload_current_scene()

	
	var p_pos = player.global_position if is_instance_valid(player) else Vector2(201, 437)
	pm.update_parallax(delta, current_stage, p_pos)
	
	if intro_earth and intro_earth.visible: intro_earth.rotation += delta * 0.1
	
	if not game_started:
		# Process tutorial even before game_started flag
		if _tutorial_manager and _tutorial_manager.is_active():
			_tutorial_manager.process(delta)
		return
	
	# Process tutorial overlay during active gameplay
	if _tutorial_manager and _tutorial_manager.is_active():
		_tutorial_manager.process(delta)

	# ── Intro: score-driven meteor phase, suppress waves ──
	if intro_active:
		_intro_elapsed += delta
		_intro_meteor_cooldown -= delta

		# ── Progressive intensity: faster + denser as score climbs ──
		var score_t: float = clamp(float(score) / 4000.0, 0.0, 1.0)  # 0.0 at start → 1.0 at 4k
		var meteor_interval: float
		if score >= 4000:
			meteor_interval = randf_range(3.5, 5.0)   # pre-Moon tease: sparse
		elif score >= 2500:
			meteor_interval = lerp(0.9, 1.8, 1.0 - score_t)  # ramping pressure
		elif score >= 1500:
			meteor_interval = lerp(0.7, 1.2, 1.0 - score_t)  # getting spicy
		else:
			meteor_interval = randf_range(1.2, 1.8)           # intro pace

		# ── Coin teaser zone (4k–5k) ──
		if score >= 4000 and not _moon_transition_triggered:
			if _intro_meteor_cooldown <= 0.0:
				_spawn_ambient_meteor()
				_intro_meteor_cooldown = meteor_interval
			_coin_shower_cooldown -= delta
			if _coin_shower_cooldown <= 0.0:
				_drop_bonus_coin()
				_coin_shower_cooldown = 1.5
		elif not _moon_transition_triggered:
			if _intro_meteor_cooldown <= 0.0:
				_spawn_ambient_meteor()
				# Double-burst: at high intensity, occasionally spawn a 2nd pattern
				var burst_chance: float = score_t * 0.45  # up to 45% near 4k
				if randf() < burst_chance:
					_spawn_ambient_meteor()
				_intro_meteor_cooldown = meteor_interval

		# Score-based Moon transition trigger
		if score >= 5000 and not _moon_transition_triggered:
			_moon_transition_triggered = true
			_start_moon_transition()

		return  # skip all wave / ambient / timer logic below

	if not boss_spawned and formation_stage == 0 and not _is_transitioning:
		if not _jupiter_boss_defeated and not _meteor_wave_active:
			_meteor_wave_timer -= delta
			if _meteor_wave_timer <= 0:
				_run_meteor_wave()
	var min_wait = 1.8
	if timer.wait_time > min_wait: timer.wait_time -= delta * 0.01
	elif timer.wait_time < min_wait: timer.wait_time = min_wait
	if game_started and not boss_spawned and not _is_waiting_for_next_wave and not _is_transitioning:
		var enemy_count = _total_enemy_count
		if fleet_controller: enemy_count += fleet_controller.get_child_count()
		
		if _wave_active and enemy_count <= 0:
			formation_stage = 0 # Reset stage when cleared
			_start_wave_gap()
	
	if player and is_instance_valid(player):
		hud.show_missile_button(player.get_missile_charges())
	else:
		hud.show_missile_button(0)
	# Rapid-kill combo timer decay
	if _rapid_kill_timer > 0.0:
		_rapid_kill_timer -= delta
		if _rapid_kill_timer <= 0.0:
			_rapid_kill_count = 0
	time_elapsed += delta

func _spawn_ambient_meteor():
	if _jupiter_boss_defeated and not _is_ship3_meteor_phase(): return
	var view_size = get_viewport_rect().size
	var cx = view_size.x / 2.0
	var pattern_type = randi() % 18
	match pattern_type:
		# ── 0: Solo lone wolf – one big slow rock
		0:
			_create_ambient_meteor(Vector2(randf_range(40, view_size.x - 40), -60), 1.4, randf_range(130, 180))

		# ── 1: Triple cluster – tight group of 3
		1:
			var cx1 = randf_range(80, view_size.x - 80)
			for i in range(3):
				_create_ambient_meteor(Vector2(cx1 + randf_range(-55, 55), -50 - randf_range(0, 100)))

		# ── 2: Diagonal sweep – 5 rocks angled across screen
		2:
			var from_left = randf() < 0.5
			var sx = 30.0 if from_left else view_size.x - 30
			var dir = Vector2(0.35 * (1 if from_left else -1), 1).normalized()
			for i in range(5):
				var m = _create_ambient_meteor(Vector2(sx + dir.x * i * 60, -60 - i * 50))
				if m: m.direction = dir; m.rotation_speed = randf_range(2.0, 5.0) * (1 if from_left else -1)

		# ── 3: Horizontal spread – 4 rocks in a wide line
		3:
			var start_x = randf_range(20, 80)
			var spacing = (view_size.x - 100) / 3.0
			for i in range(4):
				_create_ambient_meteor(Vector2(start_x + i * spacing, -50 - randf_range(0, 25)))

		# ── 4: V formation – classic arrowhead
		4:
			var vcx = randf_range(100, view_size.x - 100)
			_create_ambient_meteor(Vector2(vcx, -50))
			_create_ambient_meteor(Vector2(vcx - 55, -110))
			_create_ambient_meteor(Vector2(vcx + 55, -110))
			_create_ambient_meteor(Vector2(vcx - 110, -170))
			_create_ambient_meteor(Vector2(vcx + 110, -170))

		# ── 5: Wave stream – 6 rocks in sine-wave path
		5:
			var sx = randf_range(60, view_size.x - 60)
			for i in range(6):
				var m = _create_ambient_meteor(Vector2(sx, -50 - i * 65))
				if m:
					m.wave_amplitude = randf_range(55.0, 90.0)
					m.wave_frequency = randf_range(1.5, 2.8)
					m.phase_offset = -i * 0.7 * (1 if randf() < 0.5 else -1)

		# ── 6: Diamond – 4 rocks in compass points
		6:
			var dcx = randf_range(100, view_size.x - 100)
			_create_ambient_meteor(Vector2(dcx, -50))
			_create_ambient_meteor(Vector2(dcx - 60, -110))
			_create_ambient_meteor(Vector2(dcx + 60, -110))
			_create_ambient_meteor(Vector2(dcx, -170))

		# ── 7: Zigzag – alternating left/right 4 rocks
		7:
			var zcx = randf_range(120, view_size.x - 120)
			for i in range(4):
				var side = 70 if i % 2 == 0 else -70
				_create_ambient_meteor(Vector2(zcx + side, -50 - i * 85))

		# ── 8: Comet – 1 big fast rock trailing 2 small ones
		8:
			var comx = randf_range(60, view_size.x - 60)
			_create_ambient_meteor(Vector2(comx, -50), randf_range(1.3, 1.6), randf_range(350, 480))
			_create_ambient_meteor(Vector2(comx + randf_range(-25, 25), -90), randf_range(0.55, 0.75), randf_range(300, 380))
			_create_ambient_meteor(Vector2(comx + randf_range(-25, 25), -130), randf_range(0.4, 0.6), randf_range(250, 320))

		# ── 9: Ring burst – 8 rocks in circle pattern
		9:
			var rcx = randf_range(120, view_size.x - 120)
			for i in range(8):
				var angle = i * (TAU / 8.0)
				_create_ambient_meteor(Vector2(rcx + cos(angle) * 90.0, -130 + sin(angle) * 90.0), randf_range(0.7, 1.1))

		# ── 10: Pincer – two diagonal streams converging center
		10:
			for i in range(3):
				var m1 = _create_ambient_meteor(Vector2(30 + i * 40, -60 - i * 70))
				var m2 = _create_ambient_meteor(Vector2(view_size.x - 30 - i * 40, -60 - i * 70))
				var dir1 = Vector2(0.3, 1).normalized(); var dir2 = Vector2(-0.3, 1).normalized()
				if m1: m1.direction = dir1
				if m2: m2.direction = dir2

		# ── 11: Scatter storm – 7 random-position rocks
		11:
			for _i in range(7):
				_create_ambient_meteor(
					Vector2(randf_range(30, view_size.x - 30), -randf_range(50, 300)),
					randf_range(0.6, 1.3),
					randf_range(160, 380)
				)

		# ── 12: Snake trail – angled line of 6 rocks
		12:
			var sx2 = randf_range(60, view_size.x - 160)
			for i in range(6):
				_create_ambient_meteor(Vector2(sx2 + i * 22, -55 - i * 55), randf_range(0.7, 1.0))

		# ── 13: Twin comets – two fast singles from opposite sides
		13:
			var m1 = _create_ambient_meteor(Vector2(randf_range(30, cx - 40), -60), randf_range(1.2, 1.5), randf_range(380, 500))
			var m2 = _create_ambient_meteor(Vector2(randf_range(cx + 40, view_size.x - 30), -60), randf_range(1.2, 1.5), randf_range(380, 500))
			if m1: m1.rotation_speed = randf_range(3.0, 6.0)
			if m2: m2.rotation_speed = randf_range(-6.0, -3.0)

		# ── 14: Spiral funnel – swirling inward spiral
		14:
			var scx = view_size.x / 2.0
			for i in range(8):
				var angle = i * 0.8
				var radius = 140.0 - i * 15.0
				var m = _create_ambient_meteor(Vector2(scx + cos(angle) * radius, -60 - i * 50), randf_range(0.7, 1.0))
				if m: m.speed = randf_range(180, 260); m.rotation_speed = randf_range(2.0, 5.0)

		# ── 15: Cross barrage – plus-sign pattern from above
		15:
			var ccx = view_size.x / 2.0
			# Vertical line
			for i in range(5):
				_create_ambient_meteor(Vector2(ccx, -50 - i * 60), randf_range(0.8, 1.1))
			# Horizontal line centered at the middle of the vertical
			for i in range(5):
				if i == 2: continue  # skip center (already placed)
				_create_ambient_meteor(Vector2(ccx + (i - 2) * 65, -170), randf_range(0.8, 1.1))

		# ── 16: Cascade staircase – L→R diagonal staircase
		16:
			var from_left2 = randf() < 0.5
			for i in range(6):
				var x = (50 + i * 65) if from_left2 else (view_size.x - 50 - i * 65)
				_create_ambient_meteor(Vector2(x, -50 - i * 45), randf_range(0.8, 1.1), randf_range(200, 280))

		# ── 17: Shotgun blast – tight cone from one point
		17:
			var origin_x = randf_range(100, view_size.x - 100)
			for i in range(7):
				var spread_angle = randf_range(-0.35, 0.35)
				var dir = Vector2(spread_angle, 1.0).normalized()
				var m = _create_ambient_meteor(Vector2(origin_x, -80), randf_range(0.6, 1.0), randf_range(250, 400))
				if m: m.direction = dir; m.rotation_speed = randf_range(-4.0, 4.0)
	
	# After Mars: also drop falling EnemyShip_2 laser projectiles (30% chance per spawn)
	# Stop after Jupiter boss is defeated
	if current_stage >= Stage.MARS and randf() < 0.3 and not _jupiter_boss_defeated:
		_spawn_ambient_enemy_lasers()

func _spawn_ambient_enemy_lasers() -> void:
	if _jupiter_boss_defeated: return
	var view_size = get_viewport_rect().size
	var count = randi_range(1, 3)
	for i in range(count):
		var laser = enemy_ship_2_laser_scene.instantiate()
		laser.direction = Vector2(randf_range(-0.15, 0.15), 1.0).normalized()
		laser.speed = randf_range(250, 400)
		laser.global_position = Vector2(randf_range(30, view_size.x - 30), -60 - i * 40)
		laser.scale = Vector2(1.8, 1.8)
		laser.z_index = 150
		enemy_container.add_child(laser)
## Returns size-based points for a meteor given its visual scale.
func _get_meteor_points_for_scale(s: float) -> int:
	if s >= 1.2: return 100   # Large meteor
	elif s < 0.8: return 25   # Small meteor
	return 50                  # Medium meteor

func _create_ambient_meteor(pos: Vector2, scale_mult: float = 1.0, speed_override: float = 0.0) -> MeteorProjectile:
	if _jupiter_boss_defeated: return null
	var base_scale = randf_range(0.9, 1.15) * scale_mult
	var target_scale = Vector2(base_scale, base_scale)
	var m = _spawn_single_meteor(pos, 0.0, target_scale)
	if m:
		m.points = _get_meteor_points_for_scale(base_scale)
		m.set_meta("is_ambient", true)
		m.speed = speed_override if speed_override > 0 else randf_range(180.0, 380.0)
		m.rotation_speed = randf_range(-4.0, 4.0)
		return m
	return null

## Clear all enemies, meteors, and enemy projectiles for a clean bonus round.
func _clear_enemies_for_bonus() -> void:
	for node in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(node) and node is not Player:
			if node.has_method("_destroy"): node._destroy()
			elif not node.is_queued_for_deletion(): node.queue_free()
	for c in enemy_container.get_children():
		if not c.is_queued_for_deletion(): c.queue_free()
	if fleet_controller:
		for c in fleet_controller.get_children():
			if not c.is_queued_for_deletion(): c.queue_free()
	for laser in laser_container.get_children():
		if laser.has_method("_destroy"): laser._destroy()
		elif not laser.is_queued_for_deletion(): laser.queue_free()
	for child in get_children():
		if child is MeteorProjectile and not child.is_queued_for_deletion():
			child.queue_free()
	timer.stop()

func _spawn_ambient_ships():
	if intro_active or boss_spawned or _is_transitioning or _jupiter_boss_defeated: return
	var view_size = get_viewport_rect().size
	var pattern = randi() % 6
	match pattern:
		# Solo scout
		0:
			var target = Vector2(randf_range(60, view_size.x - 60), randf_range(100, 250))
			_spawn_mini_ship(target, 0.8)
		# Pair patrol — two ships side by side
		1:
			var cx = randf_range(120, view_size.x - 120)
			for i in range(2):
				var target = Vector2(cx + (i * 2 - 1) * 50, randf_range(120, 200))
				_spawn_mini_ship(target, 0.7 + i * 0.2)
		# Diagonal flankers
		2:
			_spawn_mini_ship(Vector2(80, 130), 0.9)
			_spawn_mini_ship(Vector2(view_size.x - 80, 220), 1.1)
		# Top pair — two ships spaced across top
		3:
			for i in range(2):
				var target = Vector2(100 + i * 200, randf_range(100, 160))
				_spawn_mini_ship(target, 0.6 + i * 0.2)
		# Staggered pair
		4:
			_spawn_mini_ship(Vector2(randf_range(60, 180), 140), 0.7)
			_spawn_mini_ship(Vector2(randf_range(220, view_size.x - 60), 230), 1.0)
		# Lone sniper — dead center
		5:
			_spawn_mini_ship(Vector2(201, randf_range(130, 200)), 1.0)

## Spawns a single kamikaze child ship that flies toward the player to explode.
func _spawn_mini_ship(target: Vector2, _fly_in_time: float):
	var s = kamikaze_child_scene.instantiate() as BaseEnemy
	if not s: return
	s.global_position = Vector2(target.x, -60)  # Start above screen
	s.set_meta("is_ambient", true)
	_spawn_init(s)
	if not s.killed.is_connected(_on_enemy_killed):
		s.killed.connect(_on_enemy_killed)
	if not s.hit.is_connected(_on_enemy_hit):
		s.hit.connect(_on_enemy_hit)
	if not s.get_parent():
		enemy_container.add_child(s)
	if s.has_method("reset_pool_state"):
		s.reset_pool_state()

func _spawn_patterned_meteor_drop():
	if _jupiter_boss_defeated and not _is_ship3_meteor_phase(): return
	var view_size = get_viewport_rect().size
	var pattern = randi() % 10
	match pattern:
		# ── WALL: full-width row of meteors sweeping down
		0:
			var count = randi_range(5, 7)
			var spacing = (view_size.x - 60) / float(count - 1)
			for i in range(count):
				var m = _create_ambient_meteor(Vector2(30 + i * spacing, -60 - randf_range(0, 30)), randf_range(0.8, 1.2))
				if m: m.speed = randf_range(200, 280)
		# ── CHEVRON: arrowhead pointing down with staggered delays
		1:
			var cx = view_size.x / 2.0
			for i in range(7):
				var offset_x = (i - 3) * 50.0
				var offset_y = -abs(i - 3) * 60.0
				var m = _create_ambient_meteor(Vector2(cx + offset_x, -80 + offset_y), randf_range(0.9, 1.1))
				if m: m.speed = 240
		# ── HELIX: two intertwined sine-wave columns
		2:
			var cx = view_size.x / 2.0
			for i in range(8):
				var m1 = _create_ambient_meteor(Vector2(cx - 80, -60 - i * 70), randf_range(0.7, 1.0))
				var m2 = _create_ambient_meteor(Vector2(cx + 80, -60 - i * 70), randf_range(0.7, 1.0))
				if m1: m1.wave_amplitude = 70.0; m1.wave_frequency = 2.5; m1.phase_offset = i * 0.5
				if m2: m2.wave_amplitude = 70.0; m2.wave_frequency = 2.5; m2.phase_offset = i * 0.5 + PI
		# ── CURTAIN: dense wall falling in multiple staggered rows
		3:
			for row in range(3):
				var count = randi_range(4, 6)
				var spacing = (view_size.x - 40) / float(count - 1)
				for i in range(count):
					var m = _create_ambient_meteor(Vector2(20 + i * spacing + randf_range(-15, 15), -60 - row * 120), randf_range(0.7, 1.0))
					if m: m.speed = randf_range(180, 260)
		# ── PINWHEEL: meteors spawning in a circular burst with outward directions
		4:
			var cx = randf_range(120, view_size.x - 120)
			var count = randi_range(8, 12)
			for i in range(count):
				var angle = i * (TAU / float(count))
				var spawn_pos = Vector2(cx + cos(angle) * 40.0, -150 + sin(angle) * 40.0)
				var m = _create_ambient_meteor(spawn_pos, randf_range(0.7, 1.1), randf_range(200, 320))
				if m:
					var outward = Vector2(cos(angle) * 0.3, 1.0).normalized()
					m.direction = outward
					m.rotation_speed = randf_range(-3.0, 3.0)
		# ── ZIGZAG WALL: alternating offset rows
		5:
			for row in range(2):
				var offset = 40.0 if row % 2 == 0 else 70.0
				for i in range(5):
					var m = _create_ambient_meteor(Vector2(offset + i * 80, -60 - row * 100), randf_range(0.8, 1.1))
					if m: m.speed = randf_range(210, 290)
		# ── FUNNEL: converging V from screen edges
		6:
			for i in range(5):
				var m1 = _create_ambient_meteor(Vector2(20 + i * 25, -60 - i * 70), randf_range(0.8, 1.1))
				var m2 = _create_ambient_meteor(Vector2(view_size.x - 20 - i * 25, -60 - i * 70), randf_range(0.8, 1.1))
				if m1: m1.direction = Vector2(0.25, 1.0).normalized(); m1.speed = randf_range(220, 300)
				if m2: m2.direction = Vector2(-0.25, 1.0).normalized(); m2.speed = randf_range(220, 300)
		# ── DOUBLE HELIX: two mirror-image counter-rotating spirals
		7:
			var cx = view_size.x / 2.0
			for i in range(10):
				var angle = i * 0.6
				var r = 30.0 + i * 12.0
				var m1 = _create_ambient_meteor(Vector2(cx + cos(angle) * r, -60 - i * 55), randf_range(0.7, 1.0))
				var m2 = _create_ambient_meteor(Vector2(cx - cos(angle) * r, -60 - i * 55), randf_range(0.7, 1.0))
				if m1: m1.speed = randf_range(200, 270)
				if m2: m2.speed = randf_range(200, 270)
		# ── STAGGERED COLUMNS: 4 columns dropping at different speeds
		8:
			for col in range(4):
				var x = 60 + col * 100
				for row in range(3):
					var m = _create_ambient_meteor(Vector2(x + randf_range(-10, 10), -60 - row * 90), randf_range(0.7, 1.0))
					if m: m.speed = randf_range(180 + col * 30, 240 + col * 30)
		# ── BOWLING PINS: triangle formation
		9:
			var cx = view_size.x / 2.0
			var rows = [1, 2, 3, 4]
			var y_start = -60.0
			for row_i in range(rows.size()):
				var count = rows[row_i]
				var row_width = (count - 1) * 55.0
				for i in range(count):
					var x = cx - row_width / 2.0 + i * 55.0
					var m = _create_ambient_meteor(Vector2(x, y_start - row_i * 65), randf_range(0.8, 1.1))
					if m: m.speed = randf_range(190, 250)

## Returns the inter-wave gap in seconds.  Shrinks with stage depth (1945-style pacing).
func _get_wave_gap() -> float:
	var base_gap := 5.0
	var stage_reduction := float(current_stage) * 0.4  # 0.4s shorter per stage
	return maxf(base_gap - stage_reduction, 2.0)        # floor at 2.0s

## Meteor Wave Burst — spawns 3-5 patterns in rapid succession, then gap.
## Creates the 1945-style rhythm: intense burst → breathing room → next burst.
func _run_meteor_wave() -> void:
	if _meteor_wave_active or boss_spawned: return
	# Allow during meteor phase of post-Jupiter cycle
	if _jupiter_boss_defeated and not _is_ship3_meteor_phase(): return
	_meteor_wave_active = true
	
	var wave_count := randi_range(3, 5)  # patterns per wave
	var burst_interval := randf_range(0.4, 0.8)  # time between each pattern in the burst
	
	for i in range(wave_count):
		if not game_started or boss_spawned or _is_transitioning or _jupiter_boss_defeated:
			break
		# Alternate between ambient patterns and patterned drops for variety
		if i % 2 == 0:
			_spawn_ambient_meteor()
		else:
			_spawn_patterned_meteor_drop()
		await get_tree().create_timer(burst_interval).timeout
	
	_meteor_wave_active = false
	# Next wave gap: shorter as stages progress (1945-style escalation)
	var base_gap := randf_range(6.0, 10.0)
	var stage_reduction := float(current_stage) * 0.6
	_meteor_wave_timer = maxf(base_gap - stage_reduction, 3.0)

func _start_wave_gap():
	_is_waiting_for_next_wave = true
	
	# Wave-clear celebration for post-Jupiter swarms
	if _jupiter_boss_defeated and current_stage == Stage.JUPITER:
		hud.flash_warning(Color(1.0, 0.85, 0.2, 1.0))  # gold flash
		shake_camera(3.5, 0.3)
		# Bonus coin shower
		var view_size = get_viewport_rect().size
		for i in range(randi_range(4, 6)):
			_drop_bonus_coin_at(Vector2(randf_range(50, view_size.x - 50), randf_range(80, 200)))
	
	# Adaptive gap: shrinks per stage (1945-style escalation)
	var gap := _get_wave_gap()
	var filler_count := int(gap / 0.6)  # proportional filler meteors
	for i in range(filler_count):
		await get_tree().create_timer(gap / float(filler_count)).timeout
		if not _is_waiting_for_next_wave: return
		if not _jupiter_boss_defeated or _is_ship3_meteor_phase(): _spawn_ambient_meteor()
	
	_is_waiting_for_next_wave = false; _wave_active = false
	if game_started and not boss_spawned and formation_stage == 0 and not _is_transitioning: _on_enemy_spawn_timer_timeout()

func _drop_first_boost():
	var scene = laser_boost_scene
	if !scene: scene = speed_boost_scene
	if !scene: scene = shield_boost_scene
	if !scene:
		push_error("No boost scene loaded")
		return
	_spawn_boost_at_top(scene)

func _spawn_boost_at_top(scene):
	if _boosts_paused: return  # No boosts until Saturn
	if not scene or not powerup_container: return
	var pu = scene.instantiate()
	powerup_container.add_child(pu)
	pu.top_level = true
	pu.z_index = 150
	var view_size = get_viewport_rect().size
	pu.global_position = Vector2(randf_range(80, view_size.x - 80), -50)
	if "speed" in pu: pu.speed = 300.0
	if pu.has_signal("despawned") and boost_manager:
		pu.despawned.connect(boost_manager._on_boost_despawned)


func reset_game_state():
	Engine.time_scale = 1.0; get_tree().paused = false; formation_counter = 0; _is_transitioning = false; _boost_drop_timer = -1.0; seed(42)
	_wave_active = false; _is_waiting_for_next_wave = false; formation_stage = 0; time_elapsed = 0.0
	_rapid_kill_count = 0; _rapid_kill_timer = 0.0
	_meteor_wave_active = false; _meteor_wave_timer = 8.0
	_ship3_wave_count = 0
	_player_has_permanent_laser = false
	# Full intro cleanup
	intro_active = false; _intro_elapsed = 0.0; _intro_meteor_cooldown = 0.0
	_intro_ship = null; _moon_transition_triggered = false
	if hud: hud.hide_enemy_hp_bar()
	if death_blur: death_blur.visible = false
	if death_flash: death_flash.visible = false

func _load_boost_scene(path: String) -> PackedScene:
	var s = load(path) as PackedScene
	if !s:
		push_error("Failed to load boost scene: " + path)
	return s

func _warm_up_resources():
	var scenes_to_warm = [
		laser_scene, basic_enemy_scene, diver_enemy_scene, large_enemy_scene, moon_enemy_1, moon_enemy_2,
		meteor_projectile_scene, explosion_scene, player_scene
	]
	for scene in scenes_to_warm:
		if scene:
			var instance = scene.instantiate(); instance.process_mode = PROCESS_MODE_DISABLED; add_child(instance)
			instance.visible = false; instance.queue_free()

func _on_countdown_started():
	if _launch_tween: _launch_tween.kill()
	_launch_tween = create_tween().set_parallel(true)
	if intro_earth: _launch_tween.tween_property(intro_earth, "position:y", 1200.0, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_launch_tween.tween_callback(func(): if intro_earth: intro_earth.visible = false).set_delay(3.0)
	_launch_tween.tween_property(player, "global_position", $PlayerSpawnPos.global_position, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_launch_tween.tween_property(camera, "zoom", Vector2.ONE, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	shake_camera(2.0, 4.0)

func _on_restart_requested():
	# Safely disconnect intro ship signals BEFORE freeing to prevent stale callbacks
	if is_instance_valid(_intro_ship):
		if _intro_ship.despawned.is_connected(_on_intro_ship_destroyed):
			_intro_ship.despawned.disconnect(_on_intro_ship_destroyed)
		if _intro_ship.hit.is_connected(_on_intro_ship_hit):
			_intro_ship.hit.disconnect(_on_intro_ship_hit)
		if _intro_ship.has_signal("laser_shot") and _intro_ship.laser_shot.is_connected(_on_enemy_ship_laser_shot):
			_intro_ship.laser_shot.disconnect(_on_enemy_ship_laser_shot)
		if _intro_ship.killed.is_connected(_on_enemy_killed):
			_intro_ship.killed.disconnect(_on_enemy_killed)

	reset_game_state(); gos.visible = false;
	# Use self. to trigger setters
	self.score = 0
	self.lives = 3
	_total_enemy_count = 0
	music_manager.stop_music(); music_manager.set_intensity(0.0); current_stage = Stage.SPACE
	boss_spawned = false; current_formation_index = 0; _last_meteor_patterns.clear()
	
	moon_layer.visible = false; earth_layer.visible = false; mars_layer.visible = false
	jupiter_layer.visible = false; saturn_layer.visible = false
	uranus_layer.visible = false; neptune_layer.visible = false; scattered_layer.visible = false
	ice_planet_layer.visible = false
	
	# Clear all enemies, meteors, projectiles thoroughly
	for node in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(node): node.queue_free()
	for node in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(node): node.queue_free()
	for c in enemy_container.get_children():
		c.queue_free()
	if fleet_controller:
		for c in fleet_controller.get_children():
			c.queue_free()
	for pu in powerup_container.get_children():
		pu.queue_free()
	for laser in laser_container.get_children():
		if laser.has_method("_destroy"): laser._destroy()
		else: laser.queue_free()
	for child in get_children():
		if child is MeteorProjectile:
			child.queue_free()
	
	# Thoroughly clean up and re-instantiate player
	if is_instance_valid(player):
		player.queue_free()
	
	player = player_scene.instantiate()
	add_child(player)
	player.killed.connect(_on_player_killed)
	player.laser_shot.connect(_on_player_laser_shot)
	player.hit.connect(_on_player_hit)
	
	if intro_earth: intro_earth.position = Vector2(201, 874); intro_earth.visible = true; intro_earth.modulate.a = 1.0
	player.global_position = Vector2(201, 780); player.set_process(false); player.set_physics_process(false); player.visible = true
	timer.wait_time = 2.5; pm.set_target_speed(600); camera.zoom = Vector2(1.2, 1.2); start_menu.start_countdown()
	
var _tutorial_manager: TutorialManager

func _on_start_tutorial():
	# Start the actual game — runs real gameplay
	game_started = true
	hud.visible = true
	hud.show_player_hp_bar(lives)
	if music_manager: music_manager.play_music(); music_manager.set_intensity(0.0)
	
	if is_instance_valid(player):
		player.set_process(true)
		player.set_physics_process(true)
		player.visible = true
		# Player shoots automatically but is controlled by tutorial AI
		player.shoot_locked = false
	
	# Create the tutorial manager (auto-pilot + overlays)
	_tutorial_manager = TutorialManager.new()
	add_child(_tutorial_manager)
	_tutorial_manager.tutorial_finished.connect(_on_tutorial_finished)
	_tutorial_manager.start(self, player)
	
	# Launch the normal intro sequence — real enemies, real gameplay
	_hide_intro_earth()
	_run_intro_sequence()

func _on_tutorial_finished():
	if _tutorial_manager:
		_tutorial_manager.queue_free()
		_tutorial_manager = null
	reset_game_state()
	get_tree().reload_current_scene()

func _on_start_game():
	game_started = true; hud.visible = true
	hud.show_player_hp_bar(lives)  # Show player HP bar matching lives count
	if music_manager: music_manager.play_music(); music_manager.set_intensity(0.0)
	if is_instance_valid(player):
		player.set_process(true); player.set_physics_process(true)
		if boost_manager:
			boost_manager.setup(player, powerup_container)
			boost_manager.start_cycle()
	# Launch intro sequence instead of immediately starting waves
	_hide_intro_earth()
	_run_intro_sequence()

## Quickly fades out and hides the IntroEarth sprite.
func _hide_intro_earth() -> void:
	if not intro_earth or not intro_earth.visible: return
	var tw = create_tween()
	tw.tween_property(intro_earth, "modulate:a", 0.0, 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): intro_earth.visible = false)

# ═══════════════════════════════════════════════════════════════════════
# INTRO SEQUENCE
# ═══════════════════════════════════════════════════════════════════════

## Score-driven intro: ambient meteors until 10k → Moon transition → EnemyShip_1 entrance.
func _run_intro_sequence() -> void:
	intro_active = true
	_intro_elapsed = 0.0
	_intro_meteor_cooldown = 0.0
	_moon_transition_triggered = false
	# Meteors spawn via _process() intro block; transition triggered by score check there.

## Called when score reaches 5k — Moon glides smoothly to center, bonus round, then EnemyShip_1.
func _start_moon_transition() -> void:
	if not intro_active: return

	# ── Stage bookkeeping ──
	current_stage = Stage.MOON
	_is_transitioning = true

	# ── Freeze MoonLayer from parallax scrolling so only the tween drives movement ──
	# Without this, parallax (600 speed × 0.1 motion_scale = 60px/s) stacks on the tween
	# making the moon look like it's rushing uncontrolled.
	if moon_layer:
		moon_layer.motion_scale = Vector2.ZERO
		moon_layer.visible = true

	# Position moon_sprite just barely above the top of the screen
	if moon_sprite:
		moon_sprite.modulate.a = 0.0
		moon_sprite.position = Vector2(0, -100)

	# HUD label
	# Stage label intentionally removed

	# ── CONSTANT: how long the Moon takes to reach center ──
	const MOON_TRAVEL_DURATION := 7.0
	var center_y := get_viewport_rect().size.y / 2.0 - 180.0

	# ── Smooth glide: fade in + move to center simultaneously ──
	if moon_sprite:
		var arrival_tween = create_tween()
		# Fade in over first half of travel
		arrival_tween.tween_property(moon_sprite, "modulate:a", 1.0, MOON_TRAVEL_DURATION * 0.5)
		# Steady, balanced glide to center — SINE IN_OUT = gentle ease-in, smooth ease-out
		arrival_tween.parallel().tween_property(
			moon_sprite, "position", Vector2(0, center_y), MOON_TRAVEL_DURATION
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		# Slow continuous rotation — one full spin every 90 seconds
		var rot_tween = create_tween().set_loops()
		rot_tween.tween_property(moon_sprite, "rotation", TAU, 90.0)
		_store_planet_tween(Stage.MOON, rot_tween)

	# ── Wait the FULL travel duration before the next phase ──
	await get_tree().create_timer(MOON_TRAVEL_DURATION).timeout
	if not intro_active: return

	# Gentle idle float — gives the Moon life after it settles
	if moon_sprite:
		var bob_tween = create_tween().set_loops()
		bob_tween.tween_property(moon_sprite, "position:y", center_y + 10.0, 3.0)\
			.set_trans(Tween.TRANS_SINE)
		bob_tween.tween_property(moon_sprite, "position:y", center_y - 10.0, 3.0)\
			.set_trans(Tween.TRANS_SINE)
		_store_planet_tween(Stage.MOON, bob_tween)

	# 1-second dramatic beat — player sees the Moon in full
	await get_tree().create_timer(1.0).timeout
	if not intro_active: return

	# ── Bonus Round Coin Shower (pattern-based waves) ──
	# Lock player shooting — bonus round is coins only
	if is_instance_valid(player): player.shoot_locked = true
	if hud: hud.show_bonus_round_banner(); hud.show_shooting_locked()
	_clear_enemies_for_bonus()
	_intro_meteor_cooldown = 999.0

	var wave_interval: float = 0.8  # seconds between each pattern wave
	var total_waves: int = 7

	for wave_idx in range(total_waves):
		if not intro_active: return
		_spawn_coin_pattern(wave_idx % 7)
		await get_tree().create_timer(wave_interval).timeout

	_is_transitioning = false

	# ── Dramatic Pause — screen clears ──
	await get_tree().create_timer(1.0).timeout
	if not intro_active: return

	# ── Phase 2: Dramatic Vanguard Entrance ──

	# Lock player shooting
	if is_instance_valid(player):
		player.shoot_locked = true

	# Parallax slow down for tension
	var settle_tween = create_tween()
	settle_tween.tween_method(pm.set_target_speed, 900.0, 300.0, 1.0).set_trans(Tween.TRANS_SINE)

	# Warning flash
	hud.flash_warning(UIConstants.ACCENT)
	shake_camera(3.0, 0.4)

	# Brief pause before ship appears
	await get_tree().create_timer(0.8).timeout
	if not intro_active: return

	# (Stage label already set to "STAGE 1: MOON" above)

	# Camera zoom-in for dramatic effect
	var zoom_tween = create_tween()
	zoom_tween.tween_property(camera, "zoom", Vector2(1.05, 1.05), 1.5).set_trans(Tween.TRANS_SINE)

	# Spawn the vanguard enemy_ship from pool
	var target_pos = Vector2(201, 250)
	var ship = pool_manager.get_node_from_pool(enemy_ship_scene)
	if not ship:
		push_error("Intro: Failed to get enemy_ship from pool")
		if is_instance_valid(player): player.shoot_locked = false
		_end_intro()
		return

	ship.global_position = Vector2(201, -100)
	ship.type = BaseEnemy.Type.STATIONARY
	ship.hp = 210
	ship.points = 500
	ship.speed = 180
	_intro_ship = ship

	# Connect signals
	if not ship.killed.is_connected(_on_enemy_killed):
		ship.killed.connect(_on_enemy_killed)
	if not ship.hit.is_connected(_on_intro_ship_hit):
		ship.hit.connect(_on_intro_ship_hit)
	if ship.has_signal("laser_shot") and not ship.laser_shot.is_connected(_on_enemy_ship_laser_shot):
		ship.laser_shot.connect(_on_enemy_ship_laser_shot)
	if not ship.despawned.is_connected(_on_intro_ship_destroyed):
		ship.despawned.connect(_on_intro_ship_destroyed)

	ship.set_meta("is_ambient", true)
	_spawn_init(ship)

	if not ship.get_parent():
		enemy_container.add_child.call_deferred(ship)

	# ── Play entrance once, then switch to idle loop ──
	var anim_sprite: AnimatedSprite2D = ship.get_node_or_null("AnimatedEnemyShip_1")
	if anim_sprite:
		anim_sprite.stop()
		anim_sprite.play("EnemyShip1")       # entrance animation, loop=false
		anim_sprite.animation_finished.connect(
			func():
				if is_instance_valid(anim_sprite):
					anim_sprite.play("EnemyShip1_Idle")   # idle loop for the rest of battle
					anim_sprite.speed_scale = 1.8         # faster fire cadence
		, CONNECT_ONE_SHOT)

	if ship.has_method("reset_pool_state"):
		ship.call_deferred("reset_pool_state")

	# Slow dramatic fly-in (1.5s duration for cinematic feel)
	if ship.has_method("play_fly_in"):
		ship.call_deferred("play_fly_in", target_pos, 1.5)

	# Show HP bar
	hud.show_enemy_hp_bar(ship.hp, "")

	# Hold lock for remaining time (total ~3s from lock start)
	await get_tree().create_timer(2.0).timeout
	if not intro_active: return

	# Restore parallax and camera
	var restore_tween = create_tween().set_parallel(true)
	restore_tween.tween_method(pm.set_target_speed, 300.0, 600.0, 1.0).set_trans(Tween.TRANS_SINE)
	restore_tween.tween_property(camera, "zoom", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)

	# Second warning flash — fight is about to start
	hud.flash_warning(Color(1.0, 0.3, 0.1, 1.0))  # orange-red
	shake_camera(2.0, 0.2)

	# Unlock player shooting — fight begins!
	if is_instance_valid(player):
		player.shoot_locked = false

## Called when the intro vanguard ship is destroyed or exits screen.
func _on_intro_ship_destroyed(_node: Node) -> void:
	if not intro_active: return
	if not is_instance_valid(_intro_ship): return  # already cleaned up by restart
	# ── Reward: permanent laser upgrade (2 → 4 barrels) ──
	_player_has_permanent_laser = true
	if is_instance_valid(player):
		player.laser_level = 2
		player.sprite.modulate = Color(1.5, 1.5, 2.0)  # blue tint indicator
	
	# ── Victory celebration ──
	shake_camera(4.0, 0.5)
	hud.flash_warning(Color(1.0, 0.85, 0.2, 1.0))  # gold flash
	
	# Coin shower from the Vanguard's death position
	var death_pos = _intro_ship.global_position if is_instance_valid(_intro_ship) else Vector2(201, 250)
	for i in range(8):
		_drop_bonus_coin_at(Vector2(death_pos.x + randf_range(-80, 80), death_pos.y + randf_range(-40, 40)))
	
	# Drop a power-up reward
	var reward_scene = [laser_boost_scene, missile_boost_scene, shield_boost_scene, speed_boost_scene].pick_random()
	if reward_scene:
		var reward = reward_scene.instantiate()
		reward.position = Vector2(death_pos.x, death_pos.y - 30)
		if powerup_container:
			powerup_container.add_child.call_deferred(reward)
		else:
			add_child.call_deferred(reward)
	
	_end_intro()

## Called when the intro ship takes any hit — updates HUD health bar.
func _on_intro_ship_hit() -> void:
	sfx_manager.play_sfx(hit_sound.stream, -18.0)
	if is_instance_valid(_intro_ship):
		hud.update_enemy_hp_bar(_intro_ship.hp)

## Shared cleanup: transitions from intro to standard wave combat.
func _end_intro() -> void:
	intro_active = false
	_intro_elapsed = 0.0
	_intro_meteor_cooldown = 0.0
	_intro_ship = null
	hud.hide_enemy_hp_bar()
	hud.update_stage_label("")  # Clear "BONUS STAGE: MOON" label
	# Always unlock shooting in case ship dies during cinematic
	if is_instance_valid(player):
		player.shoot_locked = false
	if formations_enabled:
		timer.start()
		# Quick 3s gap after intro (instead of standard 10s) to keep momentum
		_is_waiting_for_next_wave = true
		await get_tree().create_timer(3.0).timeout
		_is_waiting_for_next_wave = false; _wave_active = false
		if game_started and not boss_spawned and formation_stage == 0 and not _is_transitioning:
			_on_enemy_spawn_timer_timeout()

## Spawns a coin pickup at a random X position at the top of the screen.
func _drop_bonus_coin_at(pos: Vector2) -> void:
	if not coin_boost_scene: return
	var coin = coin_boost_scene.instantiate()
	coin.position = pos
	if powerup_container:
		powerup_container.add_child.call_deferred(coin)
	else:
		add_child.call_deferred(coin)

func _drop_bonus_coin() -> void:
	_drop_bonus_coin_at(Vector2(randf_range(50, 352), -30))

func _spawn_coin_pattern(pattern: int) -> void:
	var vw: float = 402.0  # design viewport width
	var margin: float = 40.0

	match pattern:
		# ── V formation: 5 coins in a downward-pointing V ──
		0:
			var base_x = randf_range(100, vw - 100)
			for i in range(5):
				var off_x = (i - 2) * 40.0
				var off_y = -abs(i - 2) * 35.0
				_drop_bonus_coin_at(Vector2(base_x + off_x, -30 + off_y))

		# ── Horizontal line: 6 evenly spaced coins ──
		1:
			var spacing = (vw - margin * 2) / 5.0
			for i in range(6):
				_drop_bonus_coin_at(Vector2(margin + i * spacing, -30 - randf_range(0, 20)))

		# ── Diamond: 4 coins forming a diamond shape ──
		2:
			var dx = randf_range(100, vw - 100)
			_drop_bonus_coin_at(Vector2(dx, -30))        # top
			_drop_bonus_coin_at(Vector2(dx - 50, -80))    # left
			_drop_bonus_coin_at(Vector2(dx + 50, -80))    # right
			_drop_bonus_coin_at(Vector2(dx, -130))         # bottom

		# ── Zigzag: 6 coins alternating left-right ──
		3:
			var zx = randf_range(100, vw - 100)
			for i in range(6):
				var side = 50.0 if i % 2 == 0 else -50.0
				_drop_bonus_coin_at(Vector2(zx + side, -30 - i * 40))

		# ── Circle arc: 8 coins in a semicircle ──
		4:
			var acx = randf_range(120, vw - 120)
			var radius = 70.0
			for i in range(8):
				var angle = PI + i * (PI / 7.0)  # bottom semicircle
				_drop_bonus_coin_at(Vector2(acx + cos(angle) * radius, -80 + sin(angle) * radius))

		# ── Cross: 5 coins in a plus shape ──
		5:
			var ccx = randf_range(90, vw - 90)
			_drop_bonus_coin_at(Vector2(ccx, -30))        # center
			_drop_bonus_coin_at(Vector2(ccx - 50, -80))   # left
			_drop_bonus_coin_at(Vector2(ccx + 50, -80))   # right
			_drop_bonus_coin_at(Vector2(ccx, -80))         # mid
			_drop_bonus_coin_at(Vector2(ccx, -130))        # top

		# ── Cascade: 7 coins in a staircase pattern ──
		6:
			var from_left = randf() < 0.5
			var start_x = margin if from_left else vw - margin
			var step_x = 50.0 if from_left else -50.0
			for i in range(7):
				_drop_bonus_coin_at(Vector2(start_x + i * step_x, -30 - i * 30))

func _on_player_laser_shot(_scene: PackedScene, pos: Vector2, speed_mult: float = 1.0, dir: Vector2 = Vector2.UP):
	var laser = pool_manager.get_node_from_pool(laser_scene)
	if laser.get_parent() != laser_container:
		if laser.get_parent():
			laser.get_parent().remove_child(laser)
		laser_container.add_child(laser)
	laser.reset(pos, speed_mult, dir)

func _on_enemy_laser_shot(pos: Vector2, dir: Vector2):
	var laser = pool_manager.get_node_from_pool(enemy_laser_scene)
	if laser.get_parent() != laser_container:
		if laser.get_parent():
			laser.get_parent().remove_child(laser)
		laser_container.add_child(laser)
	
	# Explicitly set properties for pooled node
	laser.global_position = pos
	laser.direction = dir
	if laser.has_method("reset_pool_state"):
		laser.reset_pool_state()
	else:
		laser.rotation = dir.angle() + PI/2
	
	# Ensure it is visible and on top
	laser.z_index = 150
	laser.visible = true

## EnemyShip_1 specific laser handler — uses EnemyLaser1.png scene
func _on_enemy_ship_laser_shot(pos: Vector2, dir: Vector2):
	# Single laser per muzzle — shoot() emits twice (L + R) for 2 total
	var laser = pool_manager.get_node_from_pool(enemy_ship_1_laser_scene)
	if laser.get_parent() != laser_container:
		if laser.get_parent():
			laser.get_parent().remove_child(laser)
		laser_container.add_child(laser)
	
	laser.global_position = pos
	laser.direction = dir
	if laser.has_method("reset_pool_state"):
		laser.reset_pool_state()
	else:
		laser.rotation = dir.angle() + PI/2
	
	laser.z_index = 150
	laser.visible = true

func _on_enemy_ship_2_laser_shot(pos: Vector2, dir: Vector2):
	var laser = enemy_ship_2_laser_scene.instantiate()
	laser_container.add_child(laser)
	laser.global_position = pos
	laser.direction = dir
	if laser.has_method("reset_pool_state"):
		laser.reset_pool_state()
	else:
		laser.rotation = dir.angle() + PI/2
	laser.z_index = 150
	laser.visible = true

func _on_enemy_ship_4_laser_shot(pos: Vector2, dir: Vector2):
	var laser = enemy_ship_4_laser_scene.instantiate()
	laser_container.add_child(laser)
	laser.global_position = pos
	laser.direction = dir
	if laser.has_method("reset_pool_state"):
		laser.reset_pool_state()
	else:
		laser.rotation = dir.angle() + PI/2
	laser.z_index = 150
	laser.visible = true

func _on_enemy_meteor_shot(pos: Vector2, dir: Vector2, scale_mult: Vector2 = Vector2.ONE):
	var m = _spawn_single_meteor(pos, 0.0, scale_mult)
	if m:
		m.direction = dir
		m.speed = 400.0
		m.points = 0 # Projectiles don't give points
		if m.has_method("reset_pool_state"):
			m.reset_pool_state()

func check_stage_transition():
	if boss_spawned or _is_transitioning: return
	# During intro, Moon transition is handled by _start_moon_transition()
	if intro_active: return
	var next_stage = current_stage
	if score >= 272000: next_stage = Stage.ICE_PLANET      # gap 64k
	elif score >= 208000: next_stage = Stage.SCATTERED      # gap 56k
	elif score >= 152000: next_stage = Stage.NEPTUNE        # gap 48k
	elif score >= 104000: next_stage = Stage.URANUS         # gap 40k
	elif score >= 64000: next_stage = Stage.SATURN          # gap 32k
	elif score >= 32000: next_stage = Stage.JUPITER
	elif score >= 12000: next_stage = Stage.MARS
	elif score >= 5000: next_stage = Stage.MOON
	if next_stage > current_stage: transition_to_stage(next_stage)

## Helper to animate the previous planet exiting the screen.
func _exit_previous_planet(old_stage: Stage, new_stage: Stage) -> void:
	var previous_layer = null
	var previous_sprite = null
	
	match old_stage:
		Stage.MOON: previous_layer = moon_layer; previous_sprite = moon_sprite
		Stage.MARS: previous_layer = mars_layer; previous_sprite = mars_sprite
		Stage.JUPITER: previous_layer = jupiter_layer; previous_sprite = jupiter_sprite
		Stage.SATURN: previous_layer = saturn_layer; previous_sprite = saturn_sprite
		Stage.URANUS: previous_layer = uranus_layer; previous_sprite = uranus_sprite
		Stage.NEPTUNE: previous_layer = neptune_layer; previous_sprite = neptune_sprite
		Stage.SCATTERED: previous_layer = scattered_layer; previous_sprite = scattered_sprite
		Stage.ICE_PLANET: previous_layer = ice_planet_layer; previous_sprite = ice_planet_sprite
		_: return  # SPACE stage has no planet to exit
	
	# Kill any active bob/rotation tweens on this planet (#010, #011)
	if _planet_tweens.has(old_stage):
		for tw in _planet_tweens[old_stage]:
			if tw and tw.is_valid(): tw.kill()
		_planet_tweens.erase(old_stage)
	
	if previous_layer and previous_sprite:
		var exit_tween = create_tween()
		var view_size = get_viewport_rect().size
		var exit_pos := Vector2.ZERO
		
		match new_stage:
			Stage.MOON: exit_pos = Vector2(view_size.x + 300, -400)
			Stage.MARS: exit_pos = Vector2(view_size.x + 300, view_size.y + 400)
			Stage.JUPITER: exit_pos = Vector2(-300, view_size.y + 400)
			Stage.SATURN: exit_pos = Vector2(view_size.x + 300, -400)
			Stage.URANUS: exit_pos = Vector2(-300, -400)
			Stage.NEPTUNE: exit_pos = Vector2(view_size.x + 300, view_size.y + 400)
			Stage.SCATTERED: exit_pos = Vector2(-300, view_size.y + 400)
			Stage.ICE_PLANET: exit_pos = Vector2(view_size.x + 300, -400)
			_: exit_pos = Vector2(0, view_size.y + 400)
		
		exit_tween.tween_property(previous_sprite, "modulate:a", 0.0, 1.5).set_trans(Tween.TRANS_QUINT)
		exit_tween.parallel().tween_property(previous_sprite, "position", exit_pos, 2.5).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
		exit_tween.parallel().tween_property(previous_sprite, "scale", Vector2(0.3, 0.3), 2.5).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
		exit_tween.tween_callback(func():
			previous_layer.visible = false
			# Reset scale back to default for re-entry on replay
			previous_sprite.scale = Vector2(1.2, 1.2)
		)

## Store a tween associated with a planet stage so it can be killed on exit.
func _store_planet_tween(stage: Stage, tw: Tween) -> void:
	if not _planet_tweens.has(stage):
		_planet_tweens[stage] = []
	_planet_tweens[stage].append(tw)

func transition_to_stage(new_stage):
	_is_transitioning = true
	var previous_stage = current_stage  # Save before updating
	current_stage = new_stage
	var target_layer = null; var target_sprite = null
	match current_stage:
		Stage.MOON: target_layer = moon_layer; target_sprite = moon_sprite
		Stage.MARS: target_layer = mars_layer; target_sprite = mars_sprite
		Stage.JUPITER: target_layer = jupiter_layer; target_sprite = jupiter_sprite
		Stage.SATURN: target_layer = saturn_layer; target_sprite = saturn_sprite
		Stage.URANUS: target_layer = uranus_layer; target_sprite = uranus_sprite
		Stage.NEPTUNE: target_layer = neptune_layer; target_sprite = neptune_sprite
		Stage.SCATTERED: target_layer = scattered_layer; target_sprite = scattered_sprite
		Stage.ICE_PLANET: target_layer = ice_planet_layer; target_sprite = ice_planet_sprite
	
	# ── Exit the previous planet with animation ──
	_exit_previous_planet(previous_stage, new_stage)
	
	# ── Mars gets the full cinematic treatment (like Moon intro) ──
	if current_stage == Stage.MARS:
		_start_mars_cinematic(target_layer, target_sprite)
		return
	if current_stage == Stage.JUPITER:
		_start_jupiter_cinematic(target_layer, target_sprite)
		return
	if current_stage == Stage.SATURN:
		_start_saturn_cinematic(target_layer, target_sprite)
		return
	
	# ── Generic planet transition for all other stages ──
	await get_tree().create_timer(0.5).timeout
	if target_layer:
		target_layer.visible = true; target_layer.motion_offset = Vector2.ZERO
		target_layer.motion_scale = Vector2.ZERO  # freeze parallax, let tween drive
		if target_sprite:
			target_sprite.modulate.a = 0.0
			# Each planet enters from a unique direction
			var view_size = get_viewport_rect().size
			var center_y = view_size.y / 2.0 - 140.0
			var start_pos := Vector2.ZERO
			var end_pos := Vector2.ZERO
			match current_stage:
				Stage.MOON:
					start_pos = Vector2(0, -400)            # from far above
					end_pos = Vector2(0, center_y)
				Stage.JUPITER:
					start_pos = Vector2(400, -350)          # from far top-right
					end_pos = Vector2(60, center_y - 20)
				Stage.SATURN:
					start_pos = Vector2(-350, -300)         # from far top-left
					end_pos = Vector2(-40, center_y + 10)
				Stage.URANUS:
					start_pos = Vector2(400, center_y + 500) # from far bottom-right
					end_pos = Vector2(50, center_y)
				Stage.NEPTUNE:
					start_pos = Vector2(-350, center_y + 500) # from far bottom-left
					end_pos = Vector2(-30, center_y + 20)
				Stage.SCATTERED:
					start_pos = Vector2(400, -400)          # from far top-right high
					end_pos = Vector2(80, center_y - 30)
				Stage.ICE_PLANET:
					start_pos = Vector2(-350, -450)         # from far top-left high
					end_pos = Vector2(-50, center_y + 10)
				_:
					start_pos = Vector2(0, -400)
					end_pos = Vector2(0, center_y)
			target_sprite.position = start_pos
			# Start small (60%) and grow to full size for dramatic entrance
			var target_scale = target_sprite.scale
			target_sprite.scale = target_scale * 0.6
			var final_color = Color(0.6, 0.85, 1.0) if current_stage == Stage.ICE_PLANET else Color.WHITE
			var tween = create_tween()
			tween.tween_property(target_sprite, "modulate", final_color, 2.5).set_trans(Tween.TRANS_SINE)
			tween.parallel().tween_property(target_sprite, "position", end_pos, 4.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(target_sprite, "scale", target_scale, 4.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			# Slow rotation
			var rot_tween = create_tween().set_loops()
			rot_tween.tween_property(target_sprite, "rotation", TAU, 90.0)
			_store_planet_tween(current_stage, rot_tween)
	await get_tree().create_timer(5.0).timeout
	# Gentle idle bob (skipped on LOW graphics)
	if target_sprite and GraphicsSettings.planet_bob_on:
		var settle_y = target_sprite.position.y
		var bob = create_tween().set_loops()
		bob.tween_property(target_sprite, "position:y", settle_y + 15.0, 3.5).set_trans(Tween.TRANS_SINE)
		bob.tween_property(target_sprite, "position:y", settle_y - 15.0, 3.5).set_trans(Tween.TRANS_SINE)
		_store_planet_tween(current_stage, bob)
	_is_transitioning = false
	# Resume boosts at Saturn
	if current_stage >= Stage.SATURN:
		_boosts_paused = false
	# Only spawn boss for Moon and Mars; Jupiter+ have custom cinematics
	if current_stage <= Stage.MARS:
		spawn_boss()
	if player and is_instance_valid(player): player.upgrade_fire_rate()

## Mars cinematic: planet glide → bonus round → EnemyShip_2 entrance
func _start_mars_cinematic(layer, sprite) -> void:
	# Freeze parallax so only the tween drives Mars movement
	if layer:
		layer.motion_scale = Vector2.ZERO
		layer.visible = true
	
	# Start Mars off-screen top-left, glide diagonally to bottom-right
	var center_y := get_viewport_rect().size.y / 2.0 - 140.0
	const MARS_TRAVEL_DURATION := 7.0
	if sprite:
		sprite.modulate.a = 0.0
		sprite.position = Vector2(-400, -500)  # further off-screen for dramatic entrance
		# Start small and grow to full size
		var target_scale = sprite.scale
		sprite.scale = target_scale * 0.6
		var arrival_tween = create_tween()
		arrival_tween.tween_property(sprite, "modulate:a", 1.0, MARS_TRAVEL_DURATION * 0.4)
		arrival_tween.parallel().tween_property(
			sprite, "position", Vector2(120, center_y + 40), MARS_TRAVEL_DURATION
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		arrival_tween.parallel().tween_property(
			sprite, "scale", target_scale, MARS_TRAVEL_DURATION * 0.8
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# Slow rotation
		var rot_tween = create_tween().set_loops()
		rot_tween.tween_property(sprite, "rotation", TAU, 90.0)
		_store_planet_tween(Stage.MARS, rot_tween)
	
	# Exit Moon when Mars enters (#012)
	_exit_previous_planet(Stage.MOON, Stage.MARS)
	
	await get_tree().create_timer(MARS_TRAVEL_DURATION).timeout
	
	# Gentle idle bob
	if sprite:
		var bob_tween = create_tween().set_loops()
		var settle_y = center_y + 40
		bob_tween.tween_property(sprite, "position:y", settle_y + 10.0, 3.0)\
			.set_trans(Tween.TRANS_SINE)
		bob_tween.tween_property(sprite, "position:y", settle_y - 10.0, 3.0)\
			.set_trans(Tween.TRANS_SINE)
		_store_planet_tween(Stage.MARS, bob_tween)
	
	# 1-second dramatic beat — player sees Mars in full
	await get_tree().create_timer(1.0).timeout
	
	# ── Bonus Round: Coin Shower + Power-ups ──
	# Lock player shooting — bonus round is coins only
	if is_instance_valid(player): player.shoot_locked = true
	if hud: hud.show_bonus_round_banner(); hud.show_shooting_locked()
	_clear_enemies_for_bonus()
	var wave_interval: float = 0.8
	var total_waves: int = 7
	
	for wave_idx in range(total_waves):
		_spawn_coin_pattern(wave_idx % 7)
		await get_tree().create_timer(wave_interval).timeout
	
	# Drop 3 random power-ups as bonus
	var boost_scenes = [laser_boost_scene, missile_boost_scene, shield_boost_scene, speed_boost_scene]
	for i in range(3):
		var boost = boost_scenes.pick_random()
		if boost:
			var b = boost.instantiate()
			b.position = Vector2(randf_range(60, 340), -30 - (i * 40))
			if powerup_container: powerup_container.add_child(b)
			else: add_child(b)
	
	_is_transitioning = false
	
	# ── Dramatic Pause — screen clears before Ship 2 ──
	await get_tree().create_timer(1.0).timeout
	
	# ── EnemyShip_2 Entrance ──
	_start_mars_ship2_entrance()
	if player and is_instance_valid(player): player.upgrade_fire_rate()

func spawn_boss():
	boss_spawned = true; var target_speed = 600.0
	pm.set_target_speed(target_speed)
	if music_manager: music_manager.set_intensity(1.0)
	var boss
	match current_stage:
		Stage.MOON: boss = moon_boss_scene.instantiate()
		Stage.MARS: boss = enemy_ship_2_scene.instantiate()
		Stage.SATURN: boss = saturn_boss_scene.instantiate()
		Stage.URANUS: boss = uranus_boss_scene.instantiate()
		Stage.NEPTUNE: boss = neptune_boss_scene.instantiate()
		Stage.SCATTERED: boss = scattered_boss_scene.instantiate()
		Stage.ICE_PLANET: boss = oort_boss_scene.instantiate()
	if boss:
		_spawn_init(boss)
		boss.global_position = Vector2(201, -100)
		if "enter_speed" in boss: boss.enter_speed = 150; boss.settle_y = 250
		boss.killed.connect(_on_enemy_killed); boss.hit.connect(_on_enemy_hit)
		if current_stage == Stage.MARS:
			boss.hp = 250
			boss.points = 500
			boss.ai_shoot_interval = 2.5
			var anim_sprite = boss.find_child("AnimatedEnemyShip_2")
			if anim_sprite and anim_sprite is AnimatedSprite2D:
				anim_sprite.play("EnemyShip2")
				anim_sprite.animation_finished.connect(func(): anim_sprite.play("EnemyShip2_Idle"))
			if boss.has_signal("laser_shot"): boss.laser_shot.connect(_on_enemy_ship_2_laser_shot)
		else:
			if boss.has_signal("laser_shot"): boss.laser_shot.connect(_on_enemy_laser_shot)
		if boss.has_signal("meteor_shot"): boss.meteor_shot.connect(_on_enemy_meteor_shot)
		enemy_container.add_child(boss)

# ═══════════════════════════════════════════════════════════════════════
# MARS STAGE — EnemyShip_2 Dramatic Entrance (mirrors Moon → EnemyShip_1)
# ═══════════════════════════════════════════════════════════════════════

var _mars_ship2: BaseEnemy = null

func _start_mars_ship2_entrance() -> void:
	# Lock player shooting for dramatic effect
	if is_instance_valid(player):
		player.shoot_locked = true
	
	# Parallax slowdown for tension
	var settle_tween = create_tween()
	settle_tween.tween_method(pm.set_target_speed, 900.0, 300.0, 1.0).set_trans(Tween.TRANS_SINE)
	
	# Warning flash
	hud.flash_warning(Color(1.0, 0.2, 0.0, 1.0))  # deep red
	hud.show_shooting_locked()
	shake_camera(3.0, 0.4)
	
	await get_tree().create_timer(0.8).timeout
	
	# Camera zoom for dramatic effect
	var zoom_tween = create_tween()
	zoom_tween.tween_property(camera, "zoom", Vector2(1.05, 1.05), 1.5).set_trans(Tween.TRANS_SINE)
	
	# Spawn EnemyShip_2
	var ship = enemy_ship_2_scene.instantiate() as BaseEnemy
	if not ship:
		if is_instance_valid(player): player.shoot_locked = false
		return
	
	ship.global_position = Vector2(201, -120)
	ship.type = BaseEnemy.Type.STATIONARY
	ship.hp = 250
	ship.points = 500
	ship.speed = 180
	ship.ai_shoot_interval = 2.5
	_mars_ship2 = ship
	
	# Connect signals
	ship.killed.connect(_on_enemy_killed)
	ship.hit.connect(_on_mars_ship2_hit)
	if ship.has_signal("laser_shot"):
		ship.laser_shot.connect(_on_enemy_ship_2_laser_shot)
	ship.despawned.connect(_on_mars_ship2_destroyed)
	
	_spawn_init(ship)
	enemy_container.add_child(ship)
	
	# Play entrance animation → idle
	var anim_sprite = ship.find_child("AnimatedEnemyShip_2")
	if anim_sprite and anim_sprite is AnimatedSprite2D:
		anim_sprite.stop()
		anim_sprite.play("EnemyShip2")
		anim_sprite.animation_finished.connect(
			func():
				if is_instance_valid(anim_sprite):
					anim_sprite.play("EnemyShip2_Idle")
					anim_sprite.speed_scale = 1.8
		, CONNECT_ONE_SHOT)
	
	# Fly-in
	if ship.has_method("play_fly_in"):
		ship.play_fly_in(Vector2(201, 250), 1.5)
	
	# Show HP bar
	hud.show_enemy_hp_bar(ship.hp, "")
	
	# Hold shoot lock
	await get_tree().create_timer(2.0).timeout
	
	# Restore parallax and camera
	var restore_tween = create_tween().set_parallel(true)
	restore_tween.tween_method(pm.set_target_speed, 300.0, 600.0, 1.0).set_trans(Tween.TRANS_SINE)
	restore_tween.tween_property(camera, "zoom", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	
	# Second warning flash
	hud.flash_warning(Color(1.0, 0.3, 0.1, 1.0))
	shake_camera(2.0, 0.2)
	
	# Unlock shooting — fight!
	if is_instance_valid(player):
		player.shoot_locked = false

func _on_mars_ship2_hit() -> void:
	sfx_manager.play_sfx(hit_sound.stream, -18.0)
	if is_instance_valid(_mars_ship2):
		hud.update_enemy_hp_bar(_mars_ship2.hp)

func _on_mars_ship2_destroyed(_node: Node) -> void:
	if not is_instance_valid(_mars_ship2): return
	
	# Victory celebration
	shake_camera(4.0, 0.5)
	hud.flash_warning(Color(1.0, 0.85, 0.2, 1.0))  # gold flash
	
	var death_pos = _mars_ship2.global_position
	for i in range(10):
		_drop_bonus_coin_at(Vector2(death_pos.x + randf_range(-80, 80), death_pos.y + randf_range(-40, 40)))
	
	# Power-up reward
	var reward_scene = [laser_boost_scene, missile_boost_scene, shield_boost_scene, speed_boost_scene].pick_random()
	if reward_scene:
		var reward = reward_scene.instantiate()
		reward.position = Vector2(death_pos.x, death_pos.y - 30)
		if powerup_container: powerup_container.add_child.call_deferred(reward)
		else: add_child.call_deferred(reward)
	
	_mars_ship2 = null
	hud.hide_enemy_hp_bar()
	boss_spawned = false
	
	# Resume standard wave combat
	if formations_enabled:
		timer.start()
		_is_waiting_for_next_wave = true
		await get_tree().create_timer(3.0).timeout
		_is_waiting_for_next_wave = false; _wave_active = false
		if game_started and not boss_spawned and formation_stage == 0 and not _is_transitioning:
			_on_enemy_spawn_timer_timeout()

# ═══════════════════════════════════════════════════════════════════════
# JUPITER STAGE — EnemyShip_3 Cinematic (mirrors Mars → EnemyShip_2)
# ═══════════════════════════════════════════════════════════════════════

var _jupiter_ship3: BaseEnemy = null

## Jupiter cinematic: planet glide → bonus round → EnemyShip_3 entrance
func _start_jupiter_cinematic(layer, sprite) -> void:
	# Freeze parallax so only the tween drives Jupiter movement
	if layer:
		layer.motion_scale = Vector2.ZERO
		layer.visible = true
	
	# Start Jupiter off-screen right, glide to center-left
	var center_y := get_viewport_rect().size.y / 2.0 - 140.0
	const TRAVEL_DURATION := 7.0
	if sprite:
		sprite.modulate.a = 0.0
		sprite.position = Vector2(500, -200)  # off-screen top-right
		var arrival_tween = create_tween()
		arrival_tween.tween_property(sprite, "modulate:a", 1.0, TRAVEL_DURATION * 0.5)
		arrival_tween.parallel().tween_property(
			sprite, "position", Vector2(80, center_y + 30), TRAVEL_DURATION
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var rot_tween = create_tween().set_loops()
		rot_tween.tween_property(sprite, "rotation", TAU, 100.0)
		_store_planet_tween(Stage.JUPITER, rot_tween)
	
	# Exit Mars when Jupiter enters (#013)
	_exit_previous_planet(Stage.MARS, Stage.JUPITER)
	
	await get_tree().create_timer(TRAVEL_DURATION).timeout
	
	# Gentle idle bob
	if sprite:
		var bob_tween = create_tween().set_loops()
		var settle_y = center_y + 30
		bob_tween.tween_property(sprite, "position:y", settle_y + 10.0, 3.0)\
			.set_trans(Tween.TRANS_SINE)
		bob_tween.tween_property(sprite, "position:y", settle_y - 10.0, 3.0)\
			.set_trans(Tween.TRANS_SINE)
		_store_planet_tween(Stage.JUPITER, bob_tween)
	
	# 1-second dramatic beat
	await get_tree().create_timer(1.0).timeout
	
	# ── Bonus Round: Coin Shower + Power-ups ──
	# Lock player shooting — bonus round is coins only
	if is_instance_valid(player): player.shoot_locked = true
	if hud: hud.show_bonus_round_banner(); hud.show_shooting_locked()
	_clear_enemies_for_bonus()
	var wave_interval: float = 0.8
	var total_waves: int = 7
	
	for wave_idx in range(total_waves):
		_spawn_coin_pattern(wave_idx % 7)
		await get_tree().create_timer(wave_interval).timeout
	
	# Drop 3 random power-ups as bonus
	var boost_scenes = [laser_boost_scene, missile_boost_scene, shield_boost_scene, speed_boost_scene]
	for i in range(3):
		var boost = boost_scenes.pick_random()
		if boost:
			var b = boost.instantiate()
			b.position = Vector2(randf_range(60, 340), -30 - (i * 40))
			if powerup_container: powerup_container.add_child(b)
			else: add_child(b)
	
	_is_transitioning = false
	
	# ── Dramatic Pause — screen clears before Ship 3 ──
	await get_tree().create_timer(1.0).timeout
	
	# ── EnemyShip_3 Entrance ──
	_start_jupiter_ship3_entrance()
	if player and is_instance_valid(player): player.upgrade_fire_rate()

func _start_jupiter_ship3_entrance() -> void:
	# Lock player shooting for dramatic effect
	if is_instance_valid(player):
		player.shoot_locked = true
	
	# Parallax slowdown for tension
	var settle_tween = create_tween()
	settle_tween.tween_method(pm.set_target_speed, 900.0, 300.0, 1.0).set_trans(Tween.TRANS_SINE)
	
	# Warning flash
	hud.flash_warning(Color(0.2, 0.5, 1.0, 1.0))  # blue for Jupiter
	hud.show_shooting_locked()
	shake_camera(3.0, 0.4)
	
	await get_tree().create_timer(0.8).timeout
	
	# Camera zoom for dramatic effect
	var zoom_tween = create_tween()
	zoom_tween.tween_property(camera, "zoom", Vector2(1.05, 1.05), 1.5).set_trans(Tween.TRANS_SINE)
	
	# Spawn EnemyShip_3
	var ship = enemy_ship_3_scene.instantiate() as BaseEnemy
	if not ship:
		if is_instance_valid(player): player.shoot_locked = false
		return
	
	ship.global_position = Vector2(201, -120)
	ship.type = BaseEnemy.Type.STATIONARY  # Idle boss — stays in place
	ship.hp = 350
	ship.points = 799
	ship.speed = 120  # Rolling speed (left movement)
	ship.ai_shoot_interval = 9999.0  # Idle enemy — does not shoot
	_jupiter_ship3 = ship
	
	# Connect signals (no laser_shot — EnemyShip_3 is idle only)
	ship.killed.connect(_on_enemy_killed)
	ship.hit.connect(_on_jupiter_ship3_hit)
	ship.despawned.connect(_on_jupiter_ship3_destroyed)
	
	boss_spawned = true
	timer.stop()
	_spawn_init(ship)
	enemy_container.add_child(ship)
	
	# Play entrance animation
	var anim_sprite = ship.find_child("AnimatedEnemyShip_3")
	if anim_sprite and anim_sprite is AnimatedSprite2D:
		anim_sprite.stop()
		anim_sprite.play("default")
	
	# Fly-in
	ship._formation_pos = Vector2(201, 250)
	if ship.has_method("play_fly_in"):
		ship.play_fly_in(Vector2(201, 250), 1.5)
	
	# Show HP bar
	hud.show_enemy_hp_bar(ship.hp, "")
	
	# Hold shoot lock
	await get_tree().create_timer(2.0).timeout
	
	# Restore parallax and camera
	var restore_tween = create_tween().set_parallel(true)
	restore_tween.tween_method(pm.set_target_speed, 300.0, 600.0, 1.0).set_trans(Tween.TRANS_SINE)
	restore_tween.tween_property(camera, "zoom", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	
	# Second warning flash
	hud.flash_warning(Color(0.3, 0.5, 1.0, 1.0))
	shake_camera(2.0, 0.2)
	
	# Unlock shooting — fight!
	if is_instance_valid(player):
		player.shoot_locked = false

func _on_jupiter_ship3_hit() -> void:
	sfx_manager.play_sfx(hit_sound.stream, -18.0)
	if is_instance_valid(_jupiter_ship3):
		hud.update_enemy_hp_bar(_jupiter_ship3.hp)

func _on_jupiter_ship3_destroyed(_node: Node) -> void:
	if not is_instance_valid(_jupiter_ship3): return
	
	# Victory celebration
	shake_camera(4.0, 0.5)
	hud.flash_warning(Color(1.0, 0.85, 0.2, 1.0))  # gold flash
	
	var death_pos = _jupiter_ship3.global_position
	for i in range(12):
		_drop_bonus_coin_at(Vector2(death_pos.x + randf_range(-80, 80), death_pos.y + randf_range(-40, 40)))
	
	# Power-up reward
	var reward_scene = [laser_boost_scene, missile_boost_scene, shield_boost_scene, speed_boost_scene].pick_random()
	if reward_scene:
		var reward = reward_scene.instantiate()
		reward.position = Vector2(death_pos.x, death_pos.y - 30)
		if powerup_container: powerup_container.add_child.call_deferred(reward)
		else: add_child.call_deferred(reward)
	
	_jupiter_ship3 = null
	hud.hide_enemy_hp_bar()
	boss_spawned = false
	formation_stage = 0
	_wave_active = false
	
	# Stop ambient meteors and enemy lasers from respawning
	_jupiter_boss_defeated = true
	_boosts_paused = true  # No boosts until Saturn stage
	# Reset player to normal laser — no boosts carry over
	if is_instance_valid(player):
		player._active_boosts.clear()
		player.laser_level = 1
		player.has_shield = false
		player.missile_charges = 0
	
	# Resume wave combat with EnemyShip_3 formations (deferred to avoid await issues)
	get_tree().create_timer(3.0).timeout.connect(_restart_waves_after_jupiter, CONNECT_ONE_SHOT)

func _restart_waves_after_jupiter() -> void:
	formations_enabled = true
	if game_started and not boss_spawned and not _is_transitioning:
		formation_stage = 0
		_wave_active = false
		_is_waiting_for_next_wave = false
		timer.start()
		_on_enemy_spawn_timer_timeout()

# ═══════════════════════════════════════════════════════════════════════
# SATURN STAGE — EnemyShip_4 Cinematic + Entrance
# ═══════════════════════════════════════════════════════════════════════

## Saturn cinematic: planet glide → bonus round → EnemyShip_4 entrance
func _start_saturn_cinematic(layer, sprite) -> void:
	# Freeze parallax so only the tween drives Saturn movement
	if layer:
		layer.motion_scale = Vector2.ZERO
		layer.visible = true
	
	# Start Saturn off-screen top-left, glide to center
	var center_y := get_viewport_rect().size.y / 2.0 - 140.0
	const TRAVEL_DURATION := 7.0
	if sprite:
		sprite.modulate.a = 0.0
		sprite.position = Vector2(-350, -300)  # off-screen top-left
		var target_scale = sprite.scale
		sprite.scale = target_scale * 0.6
		var arrival_tween = create_tween()
		arrival_tween.tween_property(sprite, "modulate:a", 1.0, TRAVEL_DURATION * 0.4)
		arrival_tween.parallel().tween_property(
			sprite, "position", Vector2(-40, center_y + 10), TRAVEL_DURATION
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		arrival_tween.parallel().tween_property(
			sprite, "scale", target_scale, TRAVEL_DURATION * 0.8
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var rot_tween = create_tween().set_loops()
		rot_tween.tween_property(sprite, "rotation", TAU, 90.0)
		_store_planet_tween(Stage.SATURN, rot_tween)
	
	# Exit Jupiter when Saturn enters
	_exit_previous_planet(Stage.JUPITER, Stage.SATURN)
	
	await get_tree().create_timer(TRAVEL_DURATION).timeout
	
	# Gentle idle bob
	if sprite and GraphicsSettings.planet_bob_on:
		var settle_y = center_y + 10
		var bob_tween = create_tween().set_loops()
		bob_tween.tween_property(sprite, "position:y", settle_y + 15.0, 3.5)\
			.set_trans(Tween.TRANS_SINE)
		bob_tween.tween_property(sprite, "position:y", settle_y - 15.0, 3.5)\
			.set_trans(Tween.TRANS_SINE)
		_store_planet_tween(Stage.SATURN, bob_tween)
	
	# Resume boosts at Saturn and clear Jupiter post-boss flags
	_boosts_paused = false
	_jupiter_boss_defeated = false
	
	# 1-second dramatic beat
	await get_tree().create_timer(1.0).timeout
	
	# ── Bonus Round: Coin Shower + Power-ups ──
	if is_instance_valid(player): player.shoot_locked = true
	if hud: hud.show_bonus_round_banner(); hud.show_shooting_locked()
	_clear_enemies_for_bonus()
	var wave_interval: float = 0.8
	var total_waves: int = 7
	
	for wave_idx in range(total_waves):
		_spawn_coin_pattern(wave_idx % 7)
		await get_tree().create_timer(wave_interval).timeout
	
	# Drop 3 random power-ups as bonus
	var boost_scenes = [laser_boost_scene, missile_boost_scene, shield_boost_scene, speed_boost_scene]
	for i in range(3):
		var boost = boost_scenes.pick_random()
		if boost:
			var b = boost.instantiate()
			b.position = Vector2(randf_range(60, 340), -30 - (i * 40))
			if powerup_container: powerup_container.add_child(b)
			else: add_child(b)
	
	_is_transitioning = false
	
	# ── Dramatic Pause — screen clears before Ship 4 ──
	await get_tree().create_timer(1.0).timeout
	
	# ── EnemyShip_4 Entrance ──
	_start_saturn_ship4_entrance()
	if player and is_instance_valid(player): player.upgrade_fire_rate()

func _start_saturn_ship4_entrance() -> void:
	# Lock player shooting for dramatic effect
	if is_instance_valid(player):
		player.shoot_locked = true
	
	# Parallax slowdown for tension
	var settle_tween = create_tween()
	settle_tween.tween_method(pm.set_target_speed, 900.0, 300.0, 1.0).set_trans(Tween.TRANS_SINE)
	
	# Warning flash — Saturn gold
	hud.flash_warning(Color(1.0, 0.85, 0.2, 1.0))
	hud.show_shooting_locked()
	shake_camera(3.0, 0.4)
	
	await get_tree().create_timer(0.8).timeout
	
	# Camera zoom for dramatic effect
	var zoom_tween = create_tween()
	zoom_tween.tween_property(camera, "zoom", Vector2(1.05, 1.05), 1.5).set_trans(Tween.TRANS_SINE)
	
	# Spawn EnemyShip_4
	var ship = enemy_ship_4_scene.instantiate() as BaseEnemy
	if not ship:
		if is_instance_valid(player): player.shoot_locked = false
		return
	
	ship.global_position = Vector2(201, -120)
	ship.type = BaseEnemy.Type.STATIONARY
	ship.hp = 400
	ship.points = 999
	ship.speed = 180
	ship.ai_shoot_interval = 2.5
	_saturn_ship4 = ship
	
	# Connect signals — EnemyShip_4 shoots!
	ship.killed.connect(_on_enemy_killed)
	ship.hit.connect(_on_saturn_ship4_hit)
	ship.despawned.connect(_on_saturn_ship4_destroyed)
	if ship.has_signal("laser_shot"):
		ship.laser_shot.connect(_on_enemy_ship_4_laser_shot)
	if ship.has_signal("meteor_shot"):
		ship.meteor_shot.connect(_on_enemy_meteor_shot)
	
	boss_spawned = true
	timer.stop()
	_spawn_init(ship)
	enemy_container.add_child(ship)
	
	# Play entrance animation
	var anim_sprite = ship.find_child("AnimatedEnemyShip_4")
	if anim_sprite and anim_sprite is AnimatedSprite2D:
		anim_sprite.stop()
		anim_sprite.play("EnemyShip4")
	
	# Fly-in
	ship._formation_pos = Vector2(201, 250)
	if ship.has_method("play_fly_in"):
		ship.play_fly_in(Vector2(201, 250), 1.5)
	
	# Show HP bar
	hud.show_enemy_hp_bar(ship.hp, "")
	
	# Hold shoot lock
	await get_tree().create_timer(2.0).timeout
	
	# Restore parallax and camera
	var restore_tween = create_tween().set_parallel(true)
	restore_tween.tween_method(pm.set_target_speed, 300.0, 600.0, 1.0).set_trans(Tween.TRANS_SINE)
	restore_tween.tween_property(camera, "zoom", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	
	# Second warning flash
	hud.flash_warning(Color(1.0, 0.85, 0.2, 1.0))
	shake_camera(2.0, 0.2)
	
	# Unlock shooting — fight!
	if is_instance_valid(player):
		player.shoot_locked = false

func _on_saturn_ship4_hit() -> void:
	sfx_manager.play_sfx(hit_sound.stream, -18.0)
	if is_instance_valid(_saturn_ship4):
		hud.update_enemy_hp_bar(_saturn_ship4.hp)

func _on_saturn_ship4_destroyed(_node: Node) -> void:
	if not is_instance_valid(_saturn_ship4): return
	
	# Victory celebration
	shake_camera(4.0, 0.5)
	hud.flash_warning(Color(1.0, 0.85, 0.2, 1.0))  # gold flash
	
	var death_pos = _saturn_ship4.global_position
	for i in range(12):
		_drop_bonus_coin_at(Vector2(death_pos.x + randf_range(-80, 80), death_pos.y + randf_range(-40, 40)))
	
	# Power-up reward
	var reward_scene = [laser_boost_scene, missile_boost_scene, shield_boost_scene, speed_boost_scene].pick_random()
	if reward_scene:
		var reward = reward_scene.instantiate()
		reward.position = Vector2(death_pos.x, death_pos.y - 30)
		if powerup_container: powerup_container.add_child.call_deferred(reward)
		else: add_child.call_deferred(reward)
	
	_saturn_ship4 = null
	hud.hide_enemy_hp_bar()
	boss_spawned = false
	formation_stage = 0
	_wave_active = false
	
	# Resume wave combat (deferred to avoid await issues)
	get_tree().create_timer(3.0).timeout.connect(_restart_waves_after_saturn, CONNECT_ONE_SHOT)

func _restart_waves_after_saturn() -> void:
	formations_enabled = true
	if game_started and not boss_spawned and not _is_transitioning:
		formation_stage = 0
		_wave_active = false
		_is_waiting_for_next_wave = false
		timer.start()
		_on_enemy_spawn_timer_timeout()

func spawn_enemy(scene, pos, speed_override = -1.0, points_override = -1, scale_override = Vector2.ZERO, hp_override = -1):
	var e = scene.instantiate()
	e.global_position = pos
	
	if speed_override > 0: e.speed = speed_override
	if points_override >= 0: e.points = points_override
	if scale_override != Vector2.ZERO: e.scale = scale_override
	if hp_override > 0: e.hp = hp_override
	
	_spawn_init(e)
	e.killed.connect(_on_enemy_killed)
	e.hit.connect(_on_enemy_hit)
	if e.has_signal("laser_shot"):
		e.laser_shot.connect(_on_enemy_laser_shot)
	if e.has_signal("meteor_shot"):
		e.meteor_shot.connect(_on_enemy_meteor_shot)
	enemy_container.add_child(e)
	
	if e.has_method("play_fly_in"):
		e.play_fly_in(pos, randf_range(0.6, 1.0))
	return e

## Space Shooter-style swooping formation entrance.
## Enemies enter one-by-one from alternating off-screen sides, following Bezier curves
## to their formation positions. Creates a snake-trail cascade effect.
func _spawn_swoop_formation(scene: PackedScene, positions: Array[Vector2], ship_scale: Vector2, row_count: int) -> void:
	var view_w = get_viewport_rect().size.x
	var cols_per_row = maxi(int(positions.size() / float(maxi(row_count, 1))), 1)
	var idx := 0
	for pos in positions:
		var row = int(idx / cols_per_row)
		var from_left = (row % 2 == 0)
		# Start far off-screen for dramatic entrance
		var start_x = -120.0 if from_left else view_w + 120.0
		var start_y = -60.0
		var start_pos = Vector2(start_x, start_y)
		
		var e = scene.instantiate() as BaseEnemy
		if not e: idx += 1; continue
		e.global_position = start_pos
		e.scale = ship_scale
		e.hp = 3
		e.points = 65
		e.type = BaseEnemy.Type.STATIONARY
		e.ai_shoot_interval = 9999.0
		e._formation_pos = pos
		e.is_spawning = true
		
		_spawn_init(e)
		e.killed.connect(_on_enemy_killed)
		e.hit.connect(_on_enemy_hit)
		enemy_container.add_child(e)
		
		# Wide swooping Bezier curve for visible swoop
		var swoop_side = 1.0 if from_left else -1.0
		var mid_x = pos.x + swoop_side * randf_range(100, 180)
		var mid_y = lerp(start_y, pos.y, 0.4) + randf_range(-20, 40)
		var control1 = Vector2(mid_x, mid_y)
		
		var swoop_tween = create_tween()
		var sp = start_pos
		var tp = pos
		var c1 = control1
		var enemy_ref = e
		swoop_tween.tween_method(func(t: float):
			if not is_instance_valid(enemy_ref) or enemy_ref.is_dead: return
			var a = sp.lerp(c1, t)
			var b = c1.lerp(tp, t)
			var p = a.lerp(b, t)
			enemy_ref.global_position = p
			# Face movement direction
			var nt = minf(t + 0.02, 1.0)
			var na = sp.lerp(c1, nt)
			var nb = c1.lerp(tp, nt)
			var np = na.lerp(nb, nt)
			var dir = (np - p).normalized()
			if dir.length() > 0.01:
				enemy_ref.rotation = dir.angle() + PI/2
		, 0.0, 1.0, 1.5).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		swoop_tween.tween_callback(func():
			if is_instance_valid(enemy_ref):
				enemy_ref.is_spawning = false
				enemy_ref.rotation = 0.0
		)
		
		idx += 1
		# Visible stagger between each enemy for snake-trail effect
		await get_tree().create_timer(0.15).timeout

func spawn_formation():
	var pattern = current_formation_index % 3
	var center_x = [100, 200, 300, 400, 150, 350, 250].pick_random()
	var scene
	match current_stage:
		Stage.SPACE: scene = basic_enemy_scene
		Stage.MOON: scene = [moon_enemy_1, moon_enemy_2].pick_random()
		Stage.MARS: scene = large_enemy_scene
		Stage.JUPITER:
			scene = enemy_ship_3_scene if _jupiter_boss_defeated else [moon_enemy_2, large_enemy_scene].pick_random()
		Stage.SATURN: scene = [moon_enemy_1, diver_enemy_scene].pick_random()
		_: scene = large_enemy_scene
		
	# After EnemyShip_3 defeat: swarming formations with Space Shooter-style entrance
	# Stop Ship_3 formations when approaching Saturn (10k buffer) — use meteors instead
	var _near_saturn := score >= 54000
	if _jupiter_boss_defeated and current_stage == Stage.JUPITER and not _near_saturn:
		var ship3_scale = Vector2(0.25, 0.25)
		var rows = randi_range(6, 8)
		var cols = randi_range(7, 10)
		var start_x = 201 - (cols - 1) * 22
		# Collect formation positions
		var positions: Array[Vector2] = []
		for row in range(rows):
			# Alternate entry direction per row
			var col_range = range(cols) if row % 2 == 0 else range(cols - 1, -1, -1)
			for col in col_range:
				positions.append(Vector2(start_x + col * 45, 80 + row * 40))
		# Spawn with staggered swooping entrance
		_spawn_swoop_formation(scene, positions, ship3_scale, rows)
		current_formation_index += 1
		return
	
	match pattern:
		0: 
			for i in range(-1, 2): 
				spawn_enemy(scene, Vector2(center_x + i * 80, 150), -1.0, 65)
		1: 
			for i in range(-1, 2): 
				spawn_enemy(scene, Vector2(center_x + i * 70, 150 + abs(i) * 50), -1.0, 65)
		2: 
			for i in range(3): 
				spawn_enemy(scene, Vector2(center_x, 100 + i * 100), -1.0, 65)
	current_formation_index += 1

func spawn_minions(pos):
	for i in range(-1, 2): 
		spawn_enemy(basic_enemy_scene, pos + Vector2(i * 60, abs(i) * 40 + 150))
	timer.start()

func spawn_guardian_escorts(target: Node2D, count: int = 3):
	var view_size = get_viewport_rect().size
	for i in range(count):
		var angle: float = (i * (PI / (count - 1))) - PI/2 if count > 1 else 0.0
		var pos = target.global_position + Vector2(cos(angle), sin(angle)) * 80.0
		pos.x = clamp(pos.x, 50, view_size.x - 50)
		pos.y = clamp(pos.y, 100, 450)
		
		var s = _spawn_ship(pos, 0.0, moon_enemy_1)
		if s: 
			s.type = BaseEnemy.Type.STATIONARY
			s.hp = 3
			s.modulate = Color(1.2, 0.8, 0.8, 1.0) 
			if s.has_method("play_fly_in"):
				s.play_fly_in(pos, 0.6)

func save_game():
	var save_file = FileAccess.open("user://save.data", FileAccess.READ_WRITE)
	if save_file: save_file.store_32(high_score)

func add_score(amount: int): self.score += amount

func _on_enemy_spawn_timer_timeout() -> void:
	if not formations_enabled: return
	if boss_spawned or formation_stage > 0 or _is_transitioning: return
	# After Jupiter boss: alternate 2 Ship_3 swarm waves, then 2 normal meteor waves
	if _jupiter_boss_defeated and current_stage == Stage.JUPITER:
		if _ship3_wave_count < 2:
			# Ship_3 swarm wave
			spawn_formation()
			_ship3_wave_count += 1
		else:
			# Normal meteor formation wave (back to regular patterns)
			var inner_pattern = WAVE_SEQUENCE[formation_counter % WAVE_SEQUENCE.size()]
			formation_counter += 1
			spawn_meteor_formation(inner_pattern)
			_ship3_wave_count += 1
			# After 2 Ship_3 + 2 meteor waves, reset cycle
			if _ship3_wave_count >= 4:
				_ship3_wave_count = 0
		timer.stop()
		_wave_active = true
		return
	var pattern_name = WAVE_SEQUENCE[formation_counter % WAVE_SEQUENCE.size()]
	formation_counter += 1
	if pattern_name in ["V", "CIRCLE", "WAVE", "DIAGONAL", "SQUAD", "DIAMOND", "HEXAGON", "SCATTER", "X_PATTERN", "DOUBLE_V", "GRID", "CROSS", "WALL", "SPIRAL", "PINCER"]:
		spawn_meteor_formation(pattern_name)
	else:
		spawn_formation()
	timer.stop()
	_wave_active = true

## Mixed enemy type helper — 1945-style: leader gets a tougher type.
func _get_formation_scene(is_leader: bool = false) -> PackedScene:
	match current_stage:
		Stage.MOON:
			return moon_enemy_2 if is_leader else [moon_enemy_1, moon_enemy_2].pick_random()
		Stage.MARS:
			return large_enemy_scene if is_leader else [moon_enemy_1, moon_enemy_2].pick_random()
		Stage.JUPITER:
			if _jupiter_boss_defeated: return enemy_ship_3_scene
			return large_enemy_scene if is_leader else moon_enemy_2
		Stage.SATURN:
			return enemy_ship_4_scene if is_leader else [diver_enemy_scene, enemy_ship_4_scene].pick_random()
		_:
			return large_enemy_scene if is_leader else moon_enemy_1

func spawn_meteor_formation(type: String):
	# After Jupiter boss: redirect to Ship_3 swarm only during Ship_3 phase (count < 2)
	# Skip Ship_3 redirect when approaching Saturn — let meteors spawn instead
	if _jupiter_boss_defeated and _ship3_wave_count < 2 and score < 54000:
		spawn_formation()
		return
	var view_size = get_viewport_rect().size
	var formation_speed = 180.0 * (1.0 + (float(current_stage) * 0.12))
	# Mixed types: use _get_formation_scene() for ship-based patterns
	var generic_scene: PackedScene = _get_formation_scene(false)
	match type:
		"CROSS":
			var center = Vector2(201, 250)
			var cross_offsets = [Vector2(0,0), Vector2(0,-70), Vector2(0,70), Vector2(-70,0), Vector2(70,0),
				Vector2(0,-140), Vector2(0,140), Vector2(-140,0), Vector2(140,0)]
			if _jupiter_boss_defeated:
				cross_offsets.append_array([Vector2(-35,-35), Vector2(35,-35), Vector2(-35,35), Vector2(35,35)])
			var positions: Array[Vector2] = []
			for off in cross_offsets: positions.append(center + off)
			if _jupiter_boss_defeated:
				_spawn_swoop_formation(generic_scene, positions, Vector2(0.25, 0.25), 3)
				return
			for target_pos in positions:
				var s = _spawn_ship(target_pos, 0.0, generic_scene)
				if s: s.type = BaseEnemy.Type.STATIONARY; s.hp = 12; s.points = 65
		"X_PATTERN":
			var center = Vector2(201, 250)
			var x_offsets = [Vector2(-120,-120), Vector2(-60,-60), Vector2(0,0), Vector2(60,-60), Vector2(120,-120),
				Vector2(-60,60), Vector2(60,60), Vector2(-120,120), Vector2(120,120)]
			if _jupiter_boss_defeated:
				x_offsets.append_array([Vector2(-90,-90), Vector2(90,-90), Vector2(-90,90), Vector2(90,90)])
			var positions: Array[Vector2] = []
			for off in x_offsets: positions.append(center + off)
			if _jupiter_boss_defeated:
				_spawn_swoop_formation(generic_scene, positions, Vector2(0.25, 0.25), 3)
				return
			for target_pos in positions:
				var s = _spawn_ship(target_pos, 0.0, generic_scene)
				if s: s.type = BaseEnemy.Type.STATIONARY; s.hp = 12; s.points = 65
		"DOUBLE_V":
			var cx = 201
			var dv_count = 10 if _jupiter_boss_defeated else 5
			var dv_spread = 35 if _jupiter_boss_defeated else 60
			var positions: Array[Vector2] = []
			for i in range(dv_count):
				var half = int(dv_count / 2.0)
				positions.append(Vector2(cx + (i - half) * dv_spread, 120 + abs(i - half) * 40))
				positions.append(Vector2(cx + (i - half) * dv_spread, 300 + abs(i - half) * 40))
			if _jupiter_boss_defeated:
				_spawn_swoop_formation(generic_scene, positions, Vector2(0.25, 0.25), 4)
				return
			for i in range(dv_count):
				var half = int(dv_count / 2.0)
				var target1 = Vector2(cx + (i - half) * dv_spread, 120 + abs(i - half) * 40)
				var target2 = Vector2(cx + (i - half) * dv_spread, 300 + abs(i - half) * 40)
				var s1 = _spawn_ship(target1, 0.0, generic_scene)
				var s2 = _spawn_ship(target2, 0.0, generic_scene)
				if s1: s1.hp = 12; s1.type = BaseEnemy.Type.STATIONARY; s1.points = 65
				if s2: s2.hp = 12; s2.type = BaseEnemy.Type.STATIONARY; s2.points = 65
				if s1 and s1.has_method("play_fly_in"): s1.play_fly_in(target1, 0.9)
				if s2 and s2.has_method("play_fly_in"): s2.play_fly_in(target2, 1.1)
		"GRID":
			var cols = 9 if _jupiter_boss_defeated else 3
			var rows = 7 if _jupiter_boss_defeated else 3
			var spacing_x = 38 if _jupiter_boss_defeated else 100
			var spacing_y = 35 if _jupiter_boss_defeated else 80
			var grid_start_x = 201 - (cols - 1) * spacing_x / 2.0
			var positions: Array[Vector2] = []
			for x in range(cols):
				for y in range(rows):
					positions.append(Vector2(grid_start_x + x * spacing_x, 80 + y * spacing_y))
			if _jupiter_boss_defeated:
				_spawn_swoop_formation(generic_scene, positions, Vector2(0.25, 0.25), rows)
				return
			for target_pos in positions:
				var s = _spawn_ship(target_pos, 0.0, generic_scene)
				if s: s.type = BaseEnemy.Type.STATIONARY; s.hp = 12; s.points = 65
				if s and s.has_method("play_fly_in"): s.play_fly_in(target_pos, 0.6)
		"WALL":
			var wall_count = 12 if _jupiter_boss_defeated else 5
			var wall_rows = 4 if _jupiter_boss_defeated else 1
			var wall_spacing = 32 if _jupiter_boss_defeated else 50
			var positions: Array[Vector2] = []
			for row in range(wall_rows):
				for i in range(wall_count):
					positions.append(Vector2(30 + i * wall_spacing, 100 + row * 50))
			if _jupiter_boss_defeated:
				_spawn_swoop_formation(generic_scene, positions, Vector2(0.25, 0.25), wall_rows)
				return
			for target_pos in positions:
				var s = _spawn_ship(target_pos, 0.0, generic_scene)
				if s: s.type = BaseEnemy.Type.STATIONARY; s.hp = 12; s.points = 65
				if s and s.has_method("play_fly_in"): s.play_fly_in(target_pos, 0.5)
		"DIAMOND":
			var center = Vector2(201, -100)
			for i in range(4):
				var m = _spawn_single_meteor(center, formation_speed)
				if m: m.movement_strategy = DiamondStrategy.new(i)
		"HEXAGON":
			var center = Vector2(201, 240)
			var hex_count = 24 if _jupiter_boss_defeated else 6
			var hex_radius = 100.0 if _jupiter_boss_defeated else 120.0
			var positions: Array[Vector2] = []
			for i in range(hex_count):
				var angle = i * (TAU / float(hex_count))
				positions.append(center + Vector2(cos(angle), sin(angle)) * hex_radius)
			if _jupiter_boss_defeated:
				_spawn_swoop_formation(generic_scene, positions, Vector2(0.25, 0.25), 2)
				return
			for target_pos in positions:
				var s = _spawn_ship(target_pos, 0.0, generic_scene)
				if s: s.type = BaseEnemy.Type.STATIONARY; s.hp = 12; s.points = 65
				if s and s.has_method("play_fly_in"): s.play_fly_in(target_pos, 0.8)
		"SCATTER":
			var scatter_count = 30 if _jupiter_boss_defeated else 6
			var positions: Array[Vector2] = []
			for i in range(scatter_count):
				positions.append(Vector2(randf_range(40, view_size.x - 40), randf_range(60, 380)))
			if _jupiter_boss_defeated:
				_spawn_swoop_formation(generic_scene, positions, Vector2(0.25, 0.25), 4)
				return
			for target_pos in positions:
				var s = _spawn_ship(target_pos, 0.0, generic_scene)
				if s: s.type = BaseEnemy.Type.STATIONARY; s.hp = 12; s.points = 65
				if s and s.has_method("play_fly_in"): s.play_fly_in(target_pos, randf_range(0.4, 0.9))
		"SQUAD":
			var squad_cx = randf_range(100, view_size.x - 100)
			var squad_count = 25 if _jupiter_boss_defeated else 3
			var squad_cols = 6 if _jupiter_boss_defeated else 4
			var squad_spacing_x = 35 if _jupiter_boss_defeated else 60
			var squad_spacing_y = 38 if _jupiter_boss_defeated else 70
			var positions: Array[Vector2] = []
			for i in range(squad_count):
				var row = int(i / squad_cols)
				var col = i % squad_cols
				positions.append(Vector2(squad_cx - 80 + col * squad_spacing_x, 100 + row * squad_spacing_y))
			if _jupiter_boss_defeated:
				_spawn_swoop_formation(generic_scene, positions, Vector2(0.25, 0.25), int(squad_count / squad_cols) + 1)
				return
			for target_pos in positions:
				var s = _spawn_ship(target_pos, 0.0, generic_scene)
				if s: s.type = BaseEnemy.Type.STATIONARY; s.hp = 12; s.points = 65
				if s and s.has_method("play_fly_in"): s.play_fly_in(target_pos, 0.6)
		"V":
			var v_cx = randf_range(100, view_size.x - 100)
			var v_count = 17 if _jupiter_boss_defeated else 5
			var half = int(v_count / 2.0)
			var v_spread = 22 if _jupiter_boss_defeated else 45
			var positions: Array[Vector2] = []
			for i in range(v_count):
				positions.append(Vector2(v_cx + (i - half) * v_spread, 100 + abs(i - half) * 30))
			if _jupiter_boss_defeated:
				_spawn_swoop_formation(generic_scene, positions, Vector2(0.25, 0.25), 2)
				return
			for target_pos in positions:
				var s = _spawn_ship(target_pos, 0.0, generic_scene)
				if s: s.type = BaseEnemy.Type.STATIONARY; s.hp = 12; s.points = 65
				if s and s.has_method("play_fly_in"): s.play_fly_in(target_pos, 0.5)
		"CIRCLE":
			var center = Vector2(201, -180)
			for i in range(12):
				var angle = i * (TAU / 12); _spawn_single_meteor(center + Vector2(cos(angle), sin(angle)) * 120.0, formation_speed)
		"WAVE":
			var start_x = randf_range(80, view_size.x - 80)
			for i in range(10):
				var m = _spawn_single_meteor(Vector2(start_x, -150 - i * 60.0), formation_speed)
				if m: m.wave_amplitude = 80.0; m.wave_frequency = 3.0; m.phase_offset = -i * 0.5
		"DIAGONAL":
			var is_left = randf() < 0.5; var start_x = -80 if is_left else view_size.x + 80
			var dir = Vector2(1.2, 1).normalized() if is_left else Vector2(-1.2, 1).normalized()
			for i in range(12):
				var m = _spawn_single_meteor(Vector2(start_x - dir.x * i * 60.0, -120 - i * 60.0), formation_speed + 40)
				if m: m.direction = dir; m.rotation_speed = 4.0 * (1 if is_left else -1)
		"SPIRAL":
			var center_x = 201
			for i in range(15):
				var angle = i * 0.5; _spawn_single_meteor(Vector2(center_x + cos(angle) * 130.0, -120 - i * 45.0), formation_speed)
		"PINCER":
			# 1945-style converging formation — two groups from opposite edges
			_show_edge_warning("left")
			_show_edge_warning("right")
			var pincer_count = 5
			var center_y = 200.0
			var spread_y = 50.0
			for i in range(pincer_count):
				var y_pos = center_y + (i - pincer_count / 2.0) * spread_y
				# Left group — fly in from off-screen left
				var left_scene = _get_formation_scene(i == int(pincer_count / 2.0))
				var sl = _spawn_ship(Vector2(-80, y_pos - 60 * i), 0.0, left_scene)
				if sl:
					sl.type = BaseEnemy.Type.STATIONARY; sl.hp = 3; sl.points = 65
					var target_l = Vector2(100 + i * 15, y_pos)
					if sl.has_method("play_fly_in"): sl.play_fly_in(target_l, 1.0)
					if current_stage >= Stage.MARS: sl.set_meta("use_spread_fan", true)
				# Right group — fly in from off-screen right
				var right_scene = _get_formation_scene(i == int(pincer_count / 2.0))
				var sr = _spawn_ship(Vector2(view_size.x + 80, y_pos - 60 * i), 0.0, right_scene)
				if sr:
					sr.type = BaseEnemy.Type.STATIONARY; sr.hp = 3; sr.points = 65
					var target_r = Vector2(view_size.x - 100 - i * 15, y_pos)
					if sr.has_method("play_fly_in"): sr.play_fly_in(target_r, 1.0)
					if current_stage >= Stage.MARS: sr.set_meta("use_spread_fan", true)

func _spawn_ship(pos: Vector2, speed_override: float = 0.0, custom_scene: PackedScene = null) -> BaseEnemy:
	var scene_to_use = custom_scene if custom_scene != null else enemy_ship_scene
	if !scene_to_use: return null
	
	var s: Node
	if pool_manager and scene_to_use == enemy_ship_scene:
		s = pool_manager.get_node_from_pool(enemy_ship_scene)
	else:
		s = scene_to_use.instantiate()
		
	s.global_position = pos
	if speed_override > 0: s.speed = speed_override
	
	_spawn_init(s)
	if not s.killed.is_connected(_on_enemy_killed):
		s.killed.connect(_on_enemy_killed)
	if not s.hit.is_connected(_on_enemy_hit):
		s.hit.connect(_on_enemy_hit)
	# Ship laser handlers — route Ship 1, Ship 2, Ship 4 to their respective laser scenes
	if scene_to_use == enemy_ship_scene:
		if s.has_signal("laser_shot") and not s.laser_shot.is_connected(_on_enemy_ship_laser_shot):
			s.laser_shot.connect(_on_enemy_ship_laser_shot)
	elif scene_to_use == enemy_ship_2_scene:
		if s.has_signal("laser_shot") and not s.laser_shot.is_connected(_on_enemy_ship_2_laser_shot):
			s.laser_shot.connect(_on_enemy_ship_2_laser_shot)
	elif scene_to_use == enemy_ship_4_scene:
		if s.has_signal("laser_shot") and not s.laser_shot.is_connected(_on_enemy_ship_4_laser_shot):
			s.laser_shot.connect(_on_enemy_ship_4_laser_shot)
	else:
		if s.has_signal("laser_shot") and not s.laser_shot.is_connected(_on_enemy_laser_shot):
			s.laser_shot.connect(_on_enemy_laser_shot)
	if s.has_signal("meteor_shot") and not s.meteor_shot.is_connected(_on_enemy_meteor_shot):
		s.meteor_shot.connect(_on_enemy_meteor_shot)
	
	if not s.get_parent():
		enemy_container.add_child(s)
	
	if s.has_method("reset_pool_state"):
		s.reset_pool_state()
	
	return s

func _spawn_single_meteor(pos: Vector2, speed_override: float = 0.0, target_scale: Vector2 = Vector2.ONE) -> MeteorProjectile:
	# Block meteors only during Ship_3 swarm phase; allow during meteor-wave cycle
	if _jupiter_boss_defeated and _ship3_wave_count < 2: return null
	if !meteor_projectile_scene: return null
	
	var m: Node
	if pool_manager:
		m = pool_manager.get_node_from_pool(meteor_projectile_scene)
	else:
		m = meteor_projectile_scene.instantiate()
		
	m.global_position = pos
	m.scale = Vector2.ZERO
	var tween = create_tween()
	tween.tween_property(m, "scale", target_scale, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	m.set_meta("spawn_x", pos.x)
	if speed_override > 0: m.speed = speed_override
	m.movement_strategy = SimpleMovement.new()
	# Size-based meteor points
	m.points = _get_meteor_points_for_scale(target_scale.x)
	
	_spawn_init(m)
	if not m.killed.is_connected(_on_enemy_killed):
		m.killed.connect(_on_enemy_killed)
	
	if not m.get_parent():
		enemy_container.add_child(m)
		
	if m.has_method("reset_pool_state"):
		m.reset_pool_state()
	
	# Apply stage-specific meteor texture
	var tex = _get_stage_meteor_texture()
	if tex and m.has_method("set_texture"):
		m.set_texture(tex)
		
	return m

func _get_stage_meteor_texture() -> Texture2D:
	match current_stage:
		Stage.SPACE: return _meteor_textures_red.pick_random()
		Stage.MOON: return [_meteor_textures_red[0], _meteor_textures_red[1]].pick_random()
		Stage.MARS: return [_meteor_textures_red[2], _meteor_textures_red[3]].pick_random()
		Stage.JUPITER: return [_meteor_textures_red[4], _meteor_textures_yellow[0]].pick_random()
		Stage.SATURN: return [_meteor_textures_yellow[1], _meteor_textures_yellow[2]].pick_random()
		Stage.URANUS: return [_meteor_textures_yellow[3], _meteor_textures_yellow[4]].pick_random()
		Stage.NEPTUNE: return [_meteor_textures_silver[0], _meteor_textures_silver[1]].pick_random()
		Stage.SCATTERED: return [_meteor_textures_silver[2], _meteor_textures_silver[3]].pick_random()
		Stage.ICE_PLANET: return [_meteor_textures_silver[4], _meteor_textures_silver[0]].pick_random()
		_: return _meteor_textures_red.pick_random()

func shake_camera(intensity: float, duration: float):
	if !camera or not GraphicsSettings.screen_shake_on: return
	var damp_fn = func(v): 
		var damp = v / intensity if intensity > 0 else 0.0
		camera.offset = Vector2(randf_range(-v, v), randf_range(-v, v)) * damp
	var shake_tween = create_tween()
	shake_tween.tween_method(damp_fn, intensity, 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	shake_tween.tween_callback(func(): camera.offset = Vector2.ZERO)

# ── Live graphics quality update (called when player changes setting mid-game) ──
func _on_graphics_quality_changed(_new_quality) -> void:
	GraphicsSettings.apply()

# ── Combo Gift: Impossible Wave ──
func _on_combo_gift_spawned() -> void:
	_start_impossible_wave()

func _start_impossible_wave() -> void:
	if !game_started: return
	var view_size = get_viewport_rect().size
	# Dense meteor storm for 8 seconds (one cluster every 0.15s = ~53 clusters)
	var wave_duration := 8.0
	var spawn_interval := 0.15
	var elapsed := 0.0
	while elapsed < wave_duration:
		if !game_started: return
		# Spawn 2-4 meteors per burst from random positions
		var count = randi_range(2, 4)
		for i in range(count):
			var spawn_x = randf_range(20, view_size.x - 20)
			var spawn_y = -60 - randf_range(0, 80)
			var m = _create_ambient_meteor(Vector2(spawn_x, spawn_y), randf_range(0.6, 1.4), randf_range(350, 550))
			if m:
				# Random diagonal directions for chaos
				var angle = randf_range(-0.4, 0.4)
				m.direction = Vector2(angle, 1.0).normalized()
				m.rotation_speed = randf_range(-6.0, 6.0)
		elapsed += spawn_interval
		await get_tree().create_timer(spawn_interval).timeout

func _on_enemy_killed(points: int, pos: Vector2):
	# Defer scene changes to avoid "Can't change state while flushing queries"
	call_deferred("_apply_enemy_killed", points, pos)

func _apply_enemy_killed(points: int, pos: Vector2):
	# ── Rapid-Kill Combo Tracking ──
	if _rapid_kill_timer > 0.0:
		_rapid_kill_count += 1
	else:
		_rapid_kill_count = 1
	_rapid_kill_timer = RAPID_KILL_WINDOW
	
	var explosion: Node2D
	var explosion_s: PackedScene = explosion_scene
	explosion = pool_manager.get_node_from_pool(explosion_s)
	if points >= 500:
		explosion.scale = Vector2(1.5, 1.5)  # Boss — big explosion
		shake_camera(10.0, 0.5)
	elif _jupiter_boss_defeated and current_stage == Stage.JUPITER:
		# Mini-explosions for tiny ships
		explosion.scale = Vector2(0.4, 0.4)
		var combo_shake = min(1.0 + _rapid_kill_count * 0.2, 4.0)
		shake_camera(combo_shake, 0.06)
	elif points >= 200:
		explosion.scale = Vector2(0.8, 0.8)  # Medium enemy
		shake_camera(3.0, 0.15)
	else:
		explosion.scale = Vector2(0.6, 0.6)  # Small enemy / meteor
		shake_camera(2.0, 0.1)
	
	if not explosion.get_parent():
		add_child(explosion)
	explosion.global_position = pos
	if explosion.has_method("reset_pool_state"):
		explosion.reset_pool_state()
	
	# 1945-style death debris particles
	var debris_scale = 0.3 if (_jupiter_boss_defeated and current_stage == Stage.JUPITER) else 1.0
	_spawn_death_debris(pos, debris_scale)
	
	sfx_manager.play_sfx(explode_sound.stream, -22.0)
	
	self.score += points
	
	# 1945-style floating score popup
	_spawn_score_popup(pos, points)
	
	# ── Combo escalation ──
	
	if coin_boost_scene and randf() < 0.15 and not _boosts_paused:
		var pu = coin_boost_scene.instantiate()
		powerup_container.add_child(pu)
		pu.global_position = pos

	if points >= 500 and not _jupiter_boss_defeated:
		# BigBoss drops ComboGift (combination of all boosts)
		if boost_bag_scene:
			var combo = boost_bag_scene.instantiate()
			powerup_container.add_child(combo)
			combo.top_level = true
			combo.z_index = 150
			combo.global_position = pos
			if combo.has_signal("despawned") and boost_manager:
				combo.despawned.connect(boost_manager._on_boost_despawned)
		boss_spawned = false
		pm.set_target_speed(600.0)
		spawn_minions(pos)

func _on_enemy_hit():
	sfx_manager.play_sfx(hit_sound.stream, -18.0)

func _on_missile_fire_pressed():
	if player and is_instance_valid(player) and player.get_missile_charges() > 0:
		player.shoot_missiles()

func _on_player_hit(_current_hp: int) -> void:
	# HP bar shows lives remaining; damage feedback is visual only (flash + shake)
	shake_camera(5.0, 0.15)
	if death_flash and GraphicsSettings.shaders_on:
		death_flash.visible = true; death_flash.color = Color(1.0, 0.2, 0.2, 0.4)
		var ft = create_tween()
		ft.tween_property(death_flash, "color:a", 0.0, 0.15)
		ft.tween_callback(func(): death_flash.visible = false)

func _on_player_killed():
	var last_player_pos = Vector2(201, 700)  # fallback
	if is_instance_valid(player):
		last_player_pos = player.global_position

	# Decrement lives
	self.lives -= 1
	hud.update_player_hp_bar(lives)

	# ── Death effects (always play) ──
	Engine.time_scale = 0.05
	if death_flash and GraphicsSettings.shaders_on:
		death_flash.visible = true; death_flash.color.a = 0.8
		var ft = create_tween()
		ft.tween_property(death_flash, "color:a", 0.0, 0.1)
		ft.tween_callback(func(): death_flash.visible = false)
	shake_camera(8.0, 0.2)
	if death_blur and GraphicsSettings.blur_on:
		death_blur.visible = true
		var bt = create_tween()
		bt.tween_method(func(v): death_blur.material.set_shader_parameter("lod", v), 0.0, 2.0, 0.2)
	await get_tree().create_timer(0.15, true, false, true).timeout
	Engine.time_scale = 1.0

	# ── Dramatic player death explosion ──
	# Shrink + spin the player ship as it "breaks apart"
	if is_instance_valid(player):
		var death_tween = create_tween().set_parallel(true)
		death_tween.tween_property(player, "scale", Vector2(0.05, 0.05), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		death_tween.tween_property(player, "rotation", player.rotation + TAU * 2, 0.25).set_trans(Tween.TRANS_QUAD)
		death_tween.tween_property(player, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD)
		death_tween.set_parallel(false)
		death_tween.tween_callback(func():
			if is_instance_valid(player):
				player.visible = false
				player.scale = Vector2.ONE
				player.modulate.a = 1.0
		)

	# Main explosion — 3× bigger than normal
	var explosion = pool_manager.get_node_from_pool(explosion_scene)
	if not explosion.get_parent(): add_child(explosion)
	explosion.global_position = last_player_pos
	explosion.scale = Vector2(3.0, 3.0)
	if explosion.has_method("reset_pool_state"): explosion.reset_pool_state()
	sfx_manager.play_sfx(explode_sound.stream, -18.0)

	# Second delayed explosion for double-blast feel
	await get_tree().create_timer(0.15).timeout
	var explosion2 = pool_manager.get_node_from_pool(explosion_scene)
	if not explosion2.get_parent(): add_child(explosion2)
	explosion2.global_position = last_player_pos + Vector2(randf_range(-30, 30), randf_range(-20, 20))
	explosion2.scale = Vector2(2.0, 2.0)
	if explosion2.has_method("reset_pool_state"): explosion2.reset_pool_state()
	sfx_manager.play_sfx(explode_sound.stream, -20.0)

	if lives > 0:
		# ── Respawn: brief pause then bring player back at default spawn ──
		await get_tree().create_timer(1.5).timeout
		if death_blur and GraphicsSettings.blur_on:
			var blur_out = create_tween()
			blur_out.tween_method(func(v): death_blur.material.set_shader_parameter("lod", v), 2.0, 0.0, 0.3)
			blur_out.tween_callback(func(): death_blur.visible = false)
		if is_instance_valid(player):
			var spawn_pos = $PlayerSpawnPos.global_position if $PlayerSpawnPos else Vector2(201, 700)
			player.respawn(spawn_pos)
			hud.update_player_hp_bar(lives)
	else:
		# ── Game Over: existing full cleanup ──
		if intro_active: _end_intro()
		game_started = false; timer.stop()
		for enemy in enemy_container.get_children(): enemy.queue_free()
		for laser in laser_container.get_children():
			if laser.has_method("_destroy"): laser._destroy()
			else: laser.queue_free()
		if fleet_controller:
			for c in fleet_controller.get_children(): c.queue_free()
		if music_manager: music_manager.stop_music(); music_manager.set_intensity(0.0)
		if game_over_sound: game_over_sound.play()
		await get_tree().create_timer(1.5).timeout
		if death_blur and GraphicsSettings.blur_on:
			var blur_out = create_tween()
			blur_out.tween_method(func(v): death_blur.material.set_shader_parameter("lod", v), 2.0, 0.0, 0.3)
			blur_out.tween_callback(func(): death_blur.visible = false)
		if hud: hud.visible = false
		if gos: gos.set_score(score); gos.high_set_score(high_score); gos.show_screen()
		save_game()

# ═══════════════════════════════════════════════════════════════════════
# 1945-STYLE VISUAL POLISH HELPERS
# ═══════════════════════════════════════════════════════════════════════

## Spawns a short-lived debris particle burst at the given position.
## debris_scale controls the size: 0.3 for swarm kills, 1.0 for normal.
## 1945-style floating score popup at the enemy's death position.
func _spawn_score_popup(pos: Vector2, points: int) -> void:
	var label = Label.new()
	label.text = "+" + str(points)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = pos - Vector2(30, 10)
	label.z_index = 100
	
	# Style: gold, bold, outlined
	var settings = LabelSettings.new()
	var font = load("res://asset/Bonus/Font/Orbitron-ExtraBold-BF66babf320fac7.ttf")
	if font:
		settings.font = font
	settings.font_size = 14
	settings.font_color = Color(1.0, 0.85, 0.2, 1.0)  # gold
	settings.outline_size = 2
	settings.outline_color = Color(0.3, 0.15, 0.0, 0.8)
	label.label_settings = settings
	
	add_child(label)
	
	# Float up + fade out
	var tw = create_tween().set_parallel(true)
	tw.tween_property(label, "position:y", pos.y - 60, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(label.queue_free)

func _spawn_death_debris(pos: Vector2, debris_scale: float = 1.0) -> void:
	var particles = CPUParticles2D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = clampi(int(5 * debris_scale), 3, 8)
	particles.lifetime = 0.35
	particles.speed_scale = 1.5
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, 400)
	particles.initial_velocity_min = 80.0 * debris_scale
	particles.initial_velocity_max = 200.0 * debris_scale
	particles.scale_amount_min = 1.5 * debris_scale
	particles.scale_amount_max = 3.5 * debris_scale
	# Stage-coloured debris: warm near Mars, cold near Neptune
	match current_stage:
		Stage.SPACE, Stage.MOON: particles.color = Color(1.0, 0.7, 0.3, 0.9)
		Stage.MARS: particles.color = Color(1.0, 0.4, 0.2, 0.9)
		Stage.JUPITER: particles.color = Color(1.0, 0.85, 0.3, 0.9)
		Stage.SATURN, Stage.URANUS: particles.color = Color(0.8, 0.9, 1.0, 0.9)
		_: particles.color = Color(0.6, 0.8, 1.0, 0.9)
	particles.global_position = pos
	particles.z_index = 10
	add_child(particles)
	# Auto-cleanup after lifetime
	get_tree().create_timer(0.6).timeout.connect(particles.queue_free, CONNECT_ONE_SHOT)

## Flashes a brief red chevron indicator at the specified screen edge.
## side: "left" or "right". Warns the player that enemies are about to enter.
func _show_edge_warning(side: String) -> void:
	var vw = get_viewport_rect().size
	var indicator = ColorRect.new()
	indicator.size = Vector2(6, 60)
	indicator.color = Color(1.0, 0.2, 0.1, 0.8)
	if side == "left":
		indicator.position = Vector2(2, vw.y / 2.0 - 30)
	else:
		indicator.position = Vector2(vw.x - 8, vw.y / 2.0 - 30)
	indicator.z_index = 200
	indicator.modulate.a = 0.0
	add_child(indicator)
	# Flash in → hold → fade out
	var tw = create_tween()
	tw.tween_property(indicator, "modulate:a", 1.0, 0.15).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.5)
	tw.tween_property(indicator, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(indicator.queue_free)
