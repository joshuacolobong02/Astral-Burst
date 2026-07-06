# enemy_indicator.gd
# Attach to a Label or TextureRect child of the HUD's CanvasLayer.
# Tracks an enemy's X position and shows a warning chevron/arrow at the
# bottom of the viewport to give players a secondary tracking cue.
#
# Scene setup:
#   UILayer/HUD
#   └── EnemyIndicator (Label)          ← attach this script
#       • Text: "▼"  (or use a TextureRect with an arrow PNG)
#       • Horizontal Alignment: Center
#       • Custom font size: 20
#       • Modulate: Color(1, 0.3, 0.1, 1)   [bright orange]
extends Label   # swap to TextureRect if you prefer an arrow sprite

## The enemy node to track. Assign from game.gd or the enemy itself.
@export var target: Node2D = null

## Y position (in viewport px) of the indicator row — near bottom of HUD
@export var indicator_y: float = 820.0

## Left/right margin so the icon doesn't clip off-screen
const MARGIN := 24.0

var _pulse_tween: Tween

func _ready() -> void:
    visible = false
    # Pulsing scale loop for urgency feel
    _pulse_tween = create_tween().set_loops()
    _pulse_tween.tween_property(self, "scale", Vector2(1.25, 1.25), 0.35).set_trans(Tween.TRANS_SINE)
    _pulse_tween.tween_property(self, "scale", Vector2(0.85, 0.85), 0.35).set_trans(Tween.TRANS_SINE)

func _process(_delta: float) -> void:
    if not is_instance_valid(target) or not target.visible:
        visible = false
        return
    
    visible = true
    
    var view_w := get_viewport_rect().size.x
    var clamped_x := clamp(target.global_position.x, MARGIN, view_w - MARGIN)
    position = Vector2(clamped_x - size.x * 0.5, indicator_y)

## Call from game.gd when a new EnemyShip enters the field.
## Example: $UILayer/HUD/EnemyIndicator.track(enemy_node)
func track(enemy: Node2D) -> void:
    target = enemy
    visible = is_instance_valid(target)
