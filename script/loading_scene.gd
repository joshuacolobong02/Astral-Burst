extends Control

# ── Target scene ──
var target_scene_path: String = "res://scene/game.tscn"
var _progress: Array = []
var _loading_status: int = 0
var _load_done: bool = false
var _packed_scene: PackedScene = null

# ── Minimum cover display time ──
const MIN_DISPLAY_TIME := 2.8
var _elapsed: float = 0.0

# ── Spinner draw state (updated in _process, consumed in _draw) ──
var _spin_angle: float = 0.0
var _fill_amount: float = 0.05
var _pulse: float = 0.0
const SPIN_SPEED  := 1.6
const PULSE_SPEED := 4.0

# ── Cover art palette ──
const C_BG          := Color(0.00, 0.00, 0.00, 0.45)   # dim vignette over cover
const C_TRACK       := Color(0.08, 0.28, 0.55, 0.35)
const C_ARC         := Color(0.28, 0.82, 1.00, 0.95)
const C_INNER       := Color(0.55, 0.90, 1.00, 0.65)
const C_DOT_HOT     := Color(1.00, 0.30, 0.12, 1.00)
const C_DOT_DIM     := Color(0.40, 0.10, 0.05, 0.05)
const C_SPARK       := Color(0.85, 0.95, 1.00, 0.90)

const R_OUTER   := 46.0
const R_INNER   := 28.0
const W_OUTER   := 7.5
const W_INNER   := 3.5
const DOT_N     := 8
const SPARK_N   := 6

func _ready() -> void:
	ResourceLoader.load_threaded_request(target_scene_path)

func _process(delta: float) -> void:
	_elapsed     += delta
	_spin_angle  += SPIN_SPEED * delta
	_pulse       += PULSE_SPEED * delta
	queue_redraw()   # triggers _draw() every frame

	if not _load_done:
		_loading_status = ResourceLoader.load_threaded_get_status(target_scene_path, _progress)
		if _progress.size() > 0:
			_fill_amount = maxf(float(_progress[0]), 0.05)
		if _loading_status == ResourceLoader.THREAD_LOAD_LOADED:
			_load_done = true
			_packed_scene = ResourceLoader.load_threaded_get(target_scene_path)
		elif _loading_status == ResourceLoader.THREAD_LOAD_FAILED:
			push_error("Loading failed: " + target_scene_path)
			set_process(false)
			return

	if _load_done and _elapsed >= MIN_DISPLAY_TIME:
		get_tree().change_scene_to_packed(_packed_scene)

func _draw() -> void:
	var sz    := get_viewport_rect().size
	var cx    := sz.x / 2.0
	var cy    := sz.y - 110.0
	var pulse := (sin(_pulse) * 0.5 + 0.5)

	# Spinner center
	var c := Vector2(cx, cy)

	# 1. Outer track ring
	_draw_ring(c, R_OUTER, W_OUTER, C_TRACK)

	# 2. Progress arc (rotates + fills)
	var arc_extent: float = lerp(0.18 * TAU, TAU, _fill_amount)
	var arc_start:  float = _spin_angle - TAU / 4.0
	_draw_arc(c, R_OUTER, arc_start, arc_start + arc_extent, C_ARC, W_OUTER)

	# 3. Inner counter-rotating ring
	_draw_ring_at_angle(c, R_INNER, W_INNER, C_INNER, -_spin_angle * 0.6)

	# 4. Red trailing thruster dots
	for i in range(DOT_N):
		var a: float = _spin_angle + i * (TAU / DOT_N)
		var dp := c + Vector2(cos(a), sin(a)) * R_OUTER
		var t:   float = 1.0 - float(i) / DOT_N
		var col := C_DOT_HOT.lerp(C_DOT_DIM, 1.0 - t)
		var r:   float = 5.0 * lerp(0.25, 1.0, t)
		draw_circle(dp, r, col)

	# 5. White spark dots
	for i in range(SPARK_N):
		var a: float = _spin_angle * 1.3 + (TAU / SPARK_N) * i
		var sp := c + Vector2(cos(a), sin(a)) * R_OUTER
		var sc := Color(C_SPARK.r, C_SPARK.g, C_SPARK.b, C_SPARK.a * pulse)
		draw_circle(sp, 2.5, sc)

	# 6. Pulsing center glow
	draw_circle(c, 6.0 + 3.0 * pulse, Color(C_ARC.r, C_ARC.g, C_ARC.b, 0.55 * pulse))

## ── Helpers drawn directly on this Control ──

func _draw_ring(center: Vector2, radius: float, width: float, color: Color) -> void:
	const SEG := 64
	var step: float = TAU / SEG
	for i in range(SEG):
		var a1 := step * i;  var a2 := step * (i + 1)
		draw_line(center + Vector2(cos(a1), sin(a1)) * radius,
		          center + Vector2(cos(a2), sin(a2)) * radius, color, width, true)

func _draw_ring_at_angle(center: Vector2, radius: float, width: float, color: Color, offset_angle: float) -> void:
	const SEG := 32
	var step: float = TAU / SEG
	for i in range(SEG):
		var a1 := step * i + offset_angle;  var a2 := step * (i + 1) + offset_angle
		draw_line(center + Vector2(cos(a1), sin(a1)) * radius,
		          center + Vector2(cos(a2), sin(a2)) * radius, color, width, true)

func _draw_arc(center: Vector2, radius: float, a_from: float, a_to: float, color: Color, width: float) -> void:
	const SEG := 64
	var step: float = (a_to - a_from) / SEG
	for i in range(SEG):
		var a1 := a_from + step * i;  var a2 := a_from + step * (i + 1)
		draw_line(center + Vector2(cos(a1), sin(a1)) * radius,
		          center + Vector2(cos(a2), sin(a2)) * radius, color, width, true)
