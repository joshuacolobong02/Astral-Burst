# enemy_exhaust.gd
# Attach to a GPUParticles2D child of EnemyShip named "Exhaust".
# Position it at the ship's engine outlet (e.g., Vector2(0, 30) local space).
extends GPUParticles2D

func _ready() -> void:
    # Configure all particle properties via script so no .tres asset needed
    amount = 20
    lifetime = 0.45
    explosiveness = 0.0
    randomness = 0.3
    one_shot = false
    emitting = true
    
    # Local transform – point exhaust DOWN (ship faces up by default)
    position = Vector2(0.0, 30.0)  # adjust to your engine nozzle position
    
    var mat := ParticleProcessMaterial.new()
    
    # Emit direction: downward in local space (away from ship nose)
    mat.direction          = Vector3(0.0, 1.0, 0.0)
    mat.spread             = 12.0          # ±12° spread
    mat.initial_velocity_min = 120.0
    mat.initial_velocity_max = 200.0
    mat.gravity            = Vector3.ZERO  # space – no gravity
    
    # Size: starts chunky, fades to nothing
    mat.scale_min          = 0.6
    mat.scale_max          = 1.2
    
    # Color over lifetime: bright orange → dim red → transparent
    var gradient := Gradient.new()
    gradient.set_color(0, Color(1.0, 0.9, 0.3, 1.0))  # hot white-orange
    gradient.add_point(0.3, Color(1.0, 0.45, 0.05, 0.8))
    gradient.add_point(0.7, Color(0.8, 0.1,  0.0,  0.3))
    gradient.add_point(1.0, Color(0.2, 0.05, 0.0,  0.0))
    var color_tex := GradientTexture1D.new()
    color_tex.gradient = gradient
    mat.color_ramp = color_tex
    
    # Draw additive so it glows over dark background
    process_material = mat
    draw_order = GPUParticles2D.DRAW_ORDER_LIFETIME
    
    # Use a tiny circle quad mesh for each particle
    var quad := QuadMesh.new()
    quad.size = Vector2(6.0, 6.0)
    texture = null  # plain quad is fine; assign a soft circle PNG for extra polish


# Call this when the ship dies so particles fade without hard-cut
func stop_with_fade() -> void:
    emitting = false
    # Existing particles play out naturally over 'lifetime' seconds
