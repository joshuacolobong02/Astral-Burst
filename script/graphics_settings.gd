extends Node
## Graphics quality manager (autoload: GraphicsSettings).
## Controls particles, shaders, screen-shake, parallax detail, and death-blur.
## Persists to user://graphics.cfg.

enum Quality { LOW, MEDIUM, HIGH }

const SAVE_PATH := "user://graphics.cfg"

var quality: Quality = Quality.HIGH

signal quality_changed(new_quality: Quality)

# ── Tuning tables ──
# Particle amount multiplier
const PARTICLE_MULT := { Quality.LOW: 0.2, Quality.MEDIUM: 0.5, Quality.HIGH: 1.0 }
# Whether ShaderMaterial effects (glow, rim, planet shaders) are enabled
const SHADERS_ENABLED := { Quality.LOW: false, Quality.MEDIUM: true, Quality.HIGH: true }
# Whether the DeathBlur post-process is shown
const BLUR_ENABLED := { Quality.LOW: false, Quality.MEDIUM: false, Quality.HIGH: true }
# Whether planet parallax bob-tween animation runs
const PLANET_BOB := { Quality.LOW: false, Quality.MEDIUM: true, Quality.HIGH: true }
# Whether screen-shake effects fire
const SCREEN_SHAKE := { Quality.LOW: false, Quality.MEDIUM: true, Quality.HIGH: true }
# Resolution scale (viewport stretch_shrink: 1 = native, 2 = half res)
const RES_SHRINK := { Quality.LOW: 2, Quality.MEDIUM: 1, Quality.HIGH: 1 }
# FPS cap (0 = unlimited)
const FPS_CAP := { Quality.LOW: 30, Quality.MEDIUM: 60, Quality.HIGH: 0 }

# ── Convenience getters for other scripts ──
var shaders_on: bool:
	get: return SHADERS_ENABLED.get(quality, true)
var blur_on: bool:
	get: return BLUR_ENABLED.get(quality, true)
var planet_bob_on: bool:
	get: return PLANET_BOB.get(quality, true)
var screen_shake_on: bool:
	get: return SCREEN_SHAKE.get(quality, true)

func _ready() -> void:
	_load()
	call_deferred("apply")

# ───────────────────────────── public API ─────────────────────────────

func set_quality(level: int) -> void:
	quality = level as Quality
	apply()
	_save()
	quality_changed.emit(quality)

## Walk the entire scene tree and apply quality settings to every node.
func apply() -> void:
	var root := get_tree().root if get_tree() else null
	if root == null: return

	# ── FPS cap ──
	Engine.max_fps = FPS_CAP.get(quality, 0)

	# ── Node-level effects ──
	var mult: float = PARTICLE_MULT.get(quality, 1.0)
	_apply_recursive(root, mult)

## Called by game.gd after spawning new nodes (enemies, explosions, etc.)
## to apply quality to a freshly instantiated subtree without walking the
## entire scene every time.
func apply_to(node: Node) -> void:
	var mult: float = PARTICLE_MULT.get(quality, 1.0)
	_apply_recursive(node, mult)

# ─────────────────────────── recursive walk ───────────────────────────

func _apply_recursive(node: Node, mult: float) -> void:
	# ── GPUParticles2D: scale down amount ──
	if node is GPUParticles2D:
		if not node.has_meta("_base_amount"):
			node.set_meta("_base_amount", node.amount)
		var base: int = node.get_meta("_base_amount")
		node.amount = max(1, int(base * mult))

	# ── ShaderMaterials (glow, rim, hit outlines): strip on LOW ──
	if node is CanvasItem and node.material is ShaderMaterial:
		# Store original the first time
		if not node.has_meta("_orig_mat"):
			node.set_meta("_orig_mat", node.material)
		if not shaders_on:
			node.material = null
		else:
			var orig = node.get_meta("_orig_mat", null)
			if orig: node.material = orig

	# ── DeathBlur / DeathFlash post-process rects ──
	if node.name == "DeathBlur":
		if not node.has_meta("_blur_script_vis"):
			node.set_meta("_blur_script_vis", true)
		# On LOW/MEDIUM the blur is disabled; game.gd shows it via code,
		# so we mark it to be skipped.
		node.set_meta("_blur_allowed", blur_on)

	for child in node.get_children():
		_apply_recursive(child, mult)

# ───────────────────────── persistence ─────────────────────────

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality", quality)
	cfg.save(SAVE_PATH)

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		quality = cfg.get_value("graphics", "quality", Quality.HIGH) as Quality
	else:
		quality = Quality.HIGH
