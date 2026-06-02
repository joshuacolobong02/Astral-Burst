# Astral Burst – Technical Documentation

**Version:** Godot 4.6 (Compatibility Renderer)  
**Last Updated:** 2026-06-02  
**Genre:** Vertical Scrolling Space Shooter (Shmup)  
**Target Platforms:** Web (HTML5) · Android (ARM64) · Desktop (Windows / macOS)  
**Base Resolution:** 402 × 874 px · Scaling Mode: `canvas_items` · Orientation: Portrait  

> **Astral Burst** is a high-performance, cross-platform vertical shooter. Players pilot a starship through 9 distinct celestial stages, engaging enemy formations and bosses while managing a power-up economy. This document is the single authoritative technical reference for the project's architecture, systems, and engineering rules.

---

## Table of Contents

1. [Architecture Overview](#1-architecture-overview)  
2. [Player System](#2-player-system)  
3. [Combat System](#3-combat-system)  
4. [Enemy System](#4-enemy-system)  
5. [Boss & Guardian System](#5-boss--guardian-system)  
6. [Formation & Wave System](#6-formation--wave-system)  
7. [Power-Up System](#7-power-up-system)  
8. [Scoring & Stage Progression](#8-scoring--stage-progression)  
9. [Visual Systems](#9-visual-systems)  
10. [Audio Architecture](#10-audio-architecture)  
11. [Object Pooling](#11-object-pooling)  
12. [Game State Machine](#12-game-state-machine)  
13. [UI Systems](#13-ui-systems)  
14. [Input & Controls](#14-input--controls)  
15. [Physics & Collision](#15-physics--collision)  
16. [Performance & Rendering](#16-performance--rendering)  
17. [Project Structure](#17-project-structure)  
18. [Critical Development Rules](#18-critical-development-rules)  
19. [Tutorial System](#19-tutorial-system)  
20. [Fleet Controller System](#20-fleet-controller-system)  
21. [GraphicsSettings Autoload](#21-graphicssettings-autoload)  
22. [How-To-Play System](#22-how-to-play-system)  

---

## 1. Architecture Overview

### 1.1 Core Design Pillars

| Pillar | Description |
| :--- | :--- |
| **Deterministic Physics** | All movement in `_physics_process` for frame-independent collision. |
| **Signal Up, Call Down** | Children emit signals; parents call children's public methods. Never reach up the tree to mutate parent state. |
| **Pool-First Resource Lifecycle** | All high-frequency entities (lasers, enemies, explosions) retrieved from `PoolManager`. Direct `.instantiate()` during gameplay is prohibited. |
| **Setter Authority** | `self.score` and `self.lives` must always use the `self.` prefix to trigger property setters and HUD sync. |
| **GameManager Authority** | All game-ending logic originates exclusively from `game.gd`. |

### 1.2 Scene Tree (game.tscn)

```
Game (Node2D)  ←  game.gd
├── ParallaxBackground              ←  parallax_manager.gd (set_script at runtime)
│   ├── StarLayer / NebulaLayer / DeepStarLayer / MidStarLayer
│   └── [PlanetaryLayers: Moon, Earth, Mars,
│          Jupiter, Saturn, Uranus, Neptune, Scattered, IcePlanet]
├── Camera2D
├── IntroEarth (Sprite2D)          ←  visible during start sequence, scrolls offscreen on launch
├── Player (CharacterBody2D)       ←  player.gd  (re-instantiated on respawn)
├── PlayerSpawnPos (Marker2D)
├── EnemyContainer (Node2D)        ←  all enemy/boss/meteor children placed here
├── LaserContainer (Node2D)        ←  z_index=100, z_as_relative=false
├── PowerupContainer (Node2D)      ←  all power-ups (top_level=true, z_index=150)
├── PoolManager (Node2D)           ←  runtime-instantiated in _ready()
├── SoundManager (Node)            ←  runtime-instantiated in _ready()
├── MusicManager (Node)            ←  music_manager.gd
├── FleetController (Node2D)       ←  fleet_controller.gd, runtime-instantiated
├── BoostManager (Node2D)          ←  boost_manager.gd, runtime-instantiated
├── TutorialManager (Node)         ←  tutorial_manager.gd, runtime-instantiated
├── DeathBlur (ColorRect)          ←  simple_blur.gdshader (death + pause overlay)
├── DeathFlash (ColorRect)         ←  alpha flash on death
├── NearStarfield (CPUParticles2D) ←  runtime-created star particle overlay
├── SFX/
│   ├── HitSound / ExplodeSound / LaserSound / GameOverSound (AudioStreamPlayer)
│   └── MusicPlayer (AudioStreamPlayer)
└── UILayer (CanvasLayer)
    ├── HUD (Control)              ←  hud.gd
    │   ├── HPProgress (ProgressBar)   ←  player HP bar (green→yellow→red)
    │   ├── ShockFace (TextureRect)    ←  breathing idle animation
    │   ├── LaserIndicator + ProgressBar  ←  laser boost timer bar
    │   ├── MissileButton (TextureButton) ←  mobile missile fire
    │   └── EnemyHPBar (ProgressBar)   ←  boss/enemy HP display
    ├── StartMenu (Control)        ←  start_menu.gd
    │   ├── HelpButton             ←  opens How-To-Play panel
    │   └── TutorialButton         ←  starts tutorial sequence
    └── GameOverScreen (Control)   ←  game_over_screen.gd
```

### 1.3 Runtime Manager Instantiation

`game.gd._ready()` instantiates `PoolManager`, `SoundManager`, `FleetController`, `BoostManager`, and `TutorialManager` at runtime — they do not exist in the `.tscn` file. This allows `preload()` of their scripts without circular dependency issues. `GraphicsSettings` is registered as an autoload in `project.godot`.

---

## 2. Player System

**Script:** `player.gd` (470 lines) | **Node:** `CharacterBody2D` | **Scene:** `player.tscn`

### 2.1 Movement

| Platform | Method | Details |
| :--- | :--- | :--- |
| **Desktop** | WASD / Arrow Keys | `velocity.move_toward(dir * SPEED, ACCELERATION * delta)` then `move_and_slide()` |
| **Mobile** | Relative Touch Drag | `_last_drag_relative` accumulated per drag event; clamped to `TOUCH_DELTA_CLAMP = 800 px/frame` |

**Constants:**

| Constant | Value |
| :--- | :--- |
| `SPEED` | 400 u/s |
| `ACCELERATION` | 2500 u/s² |
| `FRICTION` | 2000 u/s |
| `TOUCH_DELTA_CLAMP` | 800 px/frame |

**Tilt Effect:** `rotation = lerp_angle(rotation, deg_to_rad(clamp(velocity.x / SPEED, -1.5, 1.5) * 20.0), delta * 10.0)`  
**Screen Clamp:** position clamped to `402 × 874` viewport with 20 px margin on all sides.

### 2.2 Shoot System

- **`laser_level` variable:** `1` = 2 barrels (default), `2` = 4 barrels (upgraded after EnemyShip_1 intro kill)
- **Default (laser_level 1):** 2-way parallel lasers — wing-tip offsets `±38 px`
- **Laser Upgrade active (laser_level ≥ 2):** 4-way — offsets `±38 px, ±19 px`
- **Cooldown:** delta-accumulation (`_shoot_cooldown += interval`) to avoid frame-rate drift
- **Fire Rate:** 0.22s default; scales down by 0.05s per stage, floor 0.1s. With Laser Upgrade boost: `interval × 0.4`
- **Laser Speed Multiplier:** 1.0× default; `2.5×` with Laser Speed boost
- **Muzzle Flash:** `MuzzleFlash` energy pulse `3.0 → 0.0` over 0.08s (`TRANS_QUAD`) on every shot
- **`laser_level` persists across deaths** — intentionally not reset on `die()`
- **`shoot_locked` flag:** `game.gd` can lock shooting during cinematic moments (bonus rounds, ship entrances)

### 2.3 Shield System

- **Grant:** Shield Boost power-up sets `has_shield = true`
- **Consumption:** `take_hit()` checks `has_shield` → absorbs one hit, calls `_remove_boost(SHIELD)`, grants **1.5s invincibility** after break
- **Visual:** Uses `shield_animation.tscn` scene (`AnimatedSprite2D` child). Skips activation animation — goes straight to `ShieldIdle`. Scale-up `0.05 → 0.55` over 0.5s (`TRANS_BACK / EASE_OUT`) with alpha fade-in `0.0 → 0.85` over 0.3s (`TRANS_SINE`). Breathing pulse: scale `0.50 ↔ 0.60` (1.0s each, `TRANS_SINE`, looping). Slow 8s rotation. All transforms on scene root `_shield_node` (`z_index = -1`, behind player). Initial modulate: `Color(0.3, 0.8, 1.0, 0.0)` (cyan tint).

### 2.4 Missile System

- **Unlock:** Missile Boost sets `missile_charges = mini(charges + 2, 2)`
- **Firing (standard):** `shoot_missiles()` fires 2 homing missiles from wing positions `(±45, 25)` px
- **Firing (targeted):** `shoot_missile_targeted(enemy)` fires a single missile pre-locked onto a tapped enemy. Alternates left/right wing via `_next_targeted_wing`. Called by the tap-to-target system in `game.gd`.
- **Homing:** Auto-targets nearest node via group scan (`"enemy"`, `"boss"`, `"guardian"`) + `EnemyContainer` children fallback
- **Stats:** Speed `500 u/s` · Turn speed `5.0` · Damage `5 HP` · Lifetime `4.0s`
- **Pool:** Retrieved from `PoolManager`; `reset_pool_state()` called deferred after node enters tree
- **Visual Indicator:** Wing `Sprite2D` icons (scale 0.08) appear while `missile_charges > 0`
- **Key:** `M` (desktop) · `MissileButton` HUD tap (mobile) · Tap enemy on screen (tap-to-target)

### 2.5 Boost State Management

`_active_boosts: Dictionary` maps `BoostType → remaining_seconds`. Each `_process` frame decrements all active boosts. Refreshing the same type resets its timer (no stacking).

### 2.6 Health, Death & Game Over

**HP System:** `hp = 1`, `max_hp = 1`. A single hit kills the player. The `lives` variable (in `game.gd`, default 3) controls respawns. `god_mode = true` by default (debug flag — makes `take_hit()` and `die()` no-op). `restore_hp()` resets to max.

**Damage Feedback:** Red flash (`Color(3.0, 0.3, 0.3)`, 0.2s QUAD tween), scale punch (1.3× → 1.0× BACK 0.15s), `make_invincible(1.0)`.

**On Death (`hp <= 0`):**

| Step | Mechanic |
| :--- | :--- |
| 1 | `Engine.time_scale → 0.05` |
| 2 | `DeathFlash` alpha `0.8 → 0` in 0.1s |
| 3 | `DeathBlur` LOD `0 → 2.0` in 0.2s |
| 4 | `shake_camera(8.0, 0.2)` |
| 5 | After 0.15s real-time: `Engine.time_scale → 1.0` |

**Respawn:** `respawn(at_position)` resets HP, clears dying state, restores visibility, re-enables processing, restarts thruster particles, grants 2.0s invincibility. Emits `hit` signal.

**Game Over (lives ≤ 0):** All enemies/lasers purged. Music stops. After 1.5s: HUD hides, `GameOverScreen.show_screen()` called, high score saved.

### 2.7 Thruster Particles

Two `CPUParticles2D` nodes at positions `(±19, 42)` behind the player (`z_index = -1`). 20 particles each, lifetime 0.35s. Color gradient: white-hot core → bright cyan → blue → transparent fade. Direction downward with 8° spread. Speed 120–200 u/s, scale 0.3–0.6. Disabled on `die()`, re-enabled on `respawn()`.

---

## 3. Combat System

### 3.1 Player Laser

**Script:** `laser.gd` | **Scene:** `laser.tscn` | **Pool:** Yes  
`game.gd` handles `laser_shot` signal from player → retrieves laser from pool → `laser.reset(pos, speed_mult, dir)` → added to `LaserContainer`.

### 3.2 Enemy Laser

**Script:** `enemy_laser.gd` | **Scene:** `enemy_laser.tscn` | **Pool:** Yes  
Enemies emit `laser_shot(pos, dir)` signal → `game.gd._on_enemy_laser_shot()` retrieves from pool → `z_index = 150`.

### 3.3 EnemyShip Laser Variants

Each EnemyShip type has a dedicated laser scene with unique visuals:

| Scene | Used By | Notes |
| :--- | :--- | :--- |
| `enemy_ship_1_laser.tscn` | EnemyShip_1 (Intro Vanguard) | Handled by `_on_enemy_ship_1_laser_shot()` |
| `enemy_ship_2_laser.tscn` | EnemyShip_2 (Mars boss) | Also used as ambient falling projectiles after Mars stage |
| `enemy_ship_4_laser.tscn` | EnemyShip_4 (Saturn boss) | Handled by `_on_enemy_ship_4_laser_shot()` |

### 3.4 Enemy Meteor Projectile

**Script:** `meteor_projectile.gd` | **Scene:** `meteor_projectile.tscn` | **Pool:** Yes  
Enemies emit `meteor_shot(pos, dir, scale)` signal → `game.gd._on_enemy_meteor_shot()` → spawned via `_spawn_single_meteor()`. Projectile meteors have `points = 0`.

### 3.5 Missile

**Script:** `missile.gd` | **Scene:** `missile.tscn` | **Pool:** Yes  
Homing via nearest-enemy scan each physics frame. On hit: `victim.take_damage(5)`, explosion pooled, missile destroyed. See **§2.4** for full stats.

### 3.6 Tap-to-Target Missile System

`game.gd._input()` implements a tap-to-target system for missiles:
1. On screen tap/click, performs a `PhysicsPointQueryParameters2D` point query in world space
2. Checks results for `BaseEnemy`, `MeteorProjectile`, or any node with `take_damage()` method
3. If an enemy is tapped and player has `missile_charges > 0`:
   - `_show_target_lock(enemy)` draws an animated lock-on reticle (four red bracket corners + center dot)
   - Reticle animates: scale `1.8× → 1.0×` (`TRANS_BACK`, 0.12s) + alpha fade-in
   - After 0.2s delay: `player.shoot_missile_targeted(enemy)` fires a single pre-locked missile

### 3.7 Deferred Collision

`_on_enemy_killed` uses `call_deferred("_apply_enemy_killed", ...)` to prevent **"Can't change state while flushing queries"** physics errors.

---

## 4. Enemy System

**Script:** `enemy.gd` | **Class:** `BaseEnemy` | **Node:** `Area2D`

### 4.1 Type Enum

| Type | Behaviour |
| :--- | :--- |
| `LINEAR` | Straight Y-axis descent; does not shoot |
| `STATIONARY` | Bézier arc fly-in, bobs vertically 2 px at 3 Hz, aims & shoots |
| `SEEKER` | Tracks player with `velocity.lerp(target_dir * speed, delta * 3.0)`, rotates to velocity |
| `STRIKER` | Descends to target Y (offset per index), mirrors player X with clamped lerp |
| `ORBITAL` | Trigonometric arc around a moving pivot (handled in orbital sub-scripts) |
| `ELITE`, `INFINITY` | Extended variants for boss-protection scripts |
| `STRATEGY` | Movement delegated to a `MovementStrategy` object |

### 4.2 Fly-In Animation (`play_fly_in`)

- **Path:** Quadratic Bézier arc — control point at 30% of path length, randomly left/right
- **Tween:** `TRANS_QUINT / EASE_OUT` over `duration` seconds
- **Ghost Trail:** `Line2D` added as deferred child, fades alpha `→ 0` over 0.3s then freed
- **Landing bounce:** sprite scales `_base_scale × 0.9 → _base_scale` (`TRANS_SINE`, 0.4s)

### 4.3 Hit Feedback (`take_damage`)

- `flash_hit_white()` — `self_modulate` to `Color(3,3,3)` → `WHITE` in 0.15s (whole-node white pop)
- Shader pulse: `hit_strength` & `outline_width` tween `1.0 → 0.0` over 0.2s via `hit_outline.gdshader`
- Scale pop: `_base_scale × 1.2 → _base_scale` (`TRANS_QUAD 0.05s` + `TRANS_SINE 0.15s`)

### 4.4 Spawn Flash

`flash_spawn()` called on every `reset_pool_state()`:  
`self_modulate = Color(2,2,2)` → `WHITE` over 0.4s (`TRANS_SINE`) — signals every pool re-entry.

### 4.5 Sprite Resolution (`_find_sprite`)

```gdscript
func _find_sprite() -> CanvasItem:
    if has_node("Sprite2D"): return $Sprite2D       # fast path (all static-sprite enemies)
    for child in get_children():
        if child is AnimatedSprite2D or child is Sprite2D: return child
    return null
```

Supports both `Sprite2D` (all legacy scenes) and `AnimatedSprite2D` (`enemy_ship.tscn`).

### 4.6 Death & Pool Return

`die()` → emits `despawned(self)` → hides node, disables process & physics → calls `pool_manager.return_to_pool(self, scene_file_path)` or `queue_free()` if pool unavailable.

`VisibleOnScreenNotifier2D.screen_exited` → `die()` (off-screen cleanup).

### 4.7 Shooting Logic

- Timer: `ai_shoot_timer` (randomised first shot `randf_range(0.5, ai_shoot_interval)`)
- `STATIONARY` types only (all non-LINEAR): fires when timer hits 0
- Viewport-cached rect check: only shoots if inside `get_viewport_rect().grow(100)`
- Direction: `(player.position - self.position).normalized()` or `Vector2.DOWN` if player null
- **Dual Gun Barrels:** `muzzle_pos_l` and `muzzle_pos_r` getters return the left/right barrel `global_position` from `GunMuzzleL`/`GunMuzzleR` markers (children of AnimatedSprite2D), falling back to `global_position` for non-ship enemies
- **Animation-synced firing:** Ship enemies fire via `frame_changed` signal when `AnimatedSprite2D.frame == ship_fire_frame` (default: frame 0). Non-ship enemies use `ai_shoot_timer`

### 4.8 Guardian Escort Spawning

```gdscript
spawn_guardian_escorts(target, count)
```
Positions `count` ships in a semicircle arc (radius 80 px). All set `Type.STATIONARY`, `hp = 3`, modulate `Color(1.2, 0.8, 0.8, 1.0)`.

---

## 5. Boss & Guardian System

**Scripts:** `boss_behavior.gd`, `boss_behavior_2.gd`, `boss_protector.gd`, `moon_guardian.gd`, `guardian_static.gd`, `red_guardian.gd`

### 5.1 Boss Spawn Flow

1. `check_stage_transition()` detects score threshold
2. `_is_transitioning = true` — 5s background Tween fade into new celestial layer
3. `spawn_boss()` — boss enters from `(201, -100)` with `enter_speed = 150`, settles at `y = 250`
4. `spawn_guardian_escorts(boss, 4)` — 4 escort ships spawned around boss
5. `BoostManager` switches to double-drop mode while boss is alive
6. `music_manager.set_intensity(1.0)` — music pitch shifts to 1.15×

### 5.2 Boss Stage Table

| Stage | Boss Scene | Threshold |
| :--- | :--- | :--- |
| MOON | `moon_boss.tscn` | 10,000 |
| MARS | `mars_guardian.tscn` | 25,000 |
| ASTEROID BELT | `meteor_boss.tscn` | 35,000 |
| JUPITER | `jupiter_boss.tscn` | 50,000 |
| SATURN | `saturn_boss.tscn` | 75,000 |
| URANUS | `uranus_boss.tscn` | 90,000 |
| NEPTUNE | `neptune_boss.tscn` | 105,000 |
| SCATTERED DISC | `scattered_boss.tscn` | 125,000 |
| KUIPER BELT | `meteor_boss_2.tscn` | 140,000 |
| OORT CLOUD | `oort_boss.tscn` | 160,000 |

### 5.3 Post-Boss Flow

When boss `killed` signal fires with `points ≥ 500`:
1. `explosion_boss_scene` pooled — `scale (0.7, 0.7)` — `shake_camera(10.0, 0.5)`
2. Combo Gift spawned at boss position
3. `boss_spawned = false`, parallax speed reset to 600
4. `spawn_minions(pos)` — resumes wave combat
5. `music_manager.set_intensity(0.0)` — music pitch returns to normal

---

## 6. Formation & Wave System

**Script:** `game.gd` — `spawn_meteor_formation()`, `_spawn_ambient_meteor()`

### 6.1 Wave Sequence

Deterministic 15-element cycle, repeating infinitely with a **10-second gap** between waves:

```
["V", "DIAMOND", "SQUAD", "X_PATTERN", "CIRCLE",
 "DOUBLE_V", "HEXAGON", "GRID", "WAVE", "CROSS",
 "SCATTER", "WALL", "DIAGONAL", "SPIRAL", "SQUAD"]
```

**Formation Speed:** `180.0 × (1.0 + stage_index × 0.12)` — linear scaling per stage depth.

### 6.2 Formation Patterns

| Pattern | Ships/Meteors | Description |
| :--- | :--- | :--- |
| **V** | 5 ships | Arrowhead, center randomised |
| **DOUBLE_V** | 6 ships | Two stacked V rows |
| **SQUAD** | 3 ships | Staggered diagonal row |
| **CROSS** | 5 ships | Plus-sign; `STATIONARY`, HP 3 |
| **X_PATTERN** | 5 ships | Diagonal X; `STATIONARY`, HP 3 |
| **HEXAGON** | 6 ships | Hexagon radius 140 px; `STATIONARY`, HP 3 |
| **GRID** | 9 ships | 3×3 grid; `STATIONARY`, HP 3 |
| **WALL** | 5 ships | Horizontal row Y=150; `STATIONARY`, HP 3 |
| **SCATTER** | 6 ships | Random positions upper field; `STATIONARY`, HP 3 |
| **CIRCLE** | 12 meteors | Ring radius 120 px, centre Y=-180 |
| **WAVE** | 10 meteors | Sinusoidal stream `amplitude=80, freq=3.0` |
| **DIAGONAL** | 12 meteors | Sweeping diagonal rain from random side |
| **SPIRAL** | 15 meteors | Archimedean spiral, angle step 0.5 rad |
| **DIAMOND** | 4 meteors | `DiamondStrategy` movement |

### 6.3 Ambient Meteor System

Spawns **between waves only** (suppressed during boss fights and stage transitions).  
Interval: `randf_range(1.5, 4.0)s`. Ambient meteors set `is_ambient` meta — excluded from `_total_enemy_count` so they don't block wave-clear detection.

11 patterns (type 0–10): Single · Cluster · Rain Stream · Spread Line · Arrowhead · Full Row · Diamond · Zigzag · Sine Wave · Ring · X-Pattern.

### 6.4 Wave Clear Detection

`_total_enemy_count` is incremented in `_spawn_init()` for non-ambient nodes and decremented in `_on_enemy_despawned()`. When `_wave_active && _total_enemy_count == 0`, `_start_wave_gap()` is called.

---

## 7. Power-Up System

**Script:** `boost_manager.gd`, `power_up.gd`

### 7.1 BoostType Enum

`LASER_UPGRADE · LASER_SPEED · MISSILE · SHIELD · BOOST_BAG · COMBO_GIFT`

### 7.2 BoostManager Lifecycle

| Event | Timer |
| :--- | :--- |
| Game start → first drop | 10s |
| Boost collected | Spawn timer **paused** |
| Boost expires / falls off-screen | 15s cooldown, then next drop |
| Boss/Guardian active | 2 boosts drop simultaneously |

- **Double drop logic:** `_is_boss_present()` checks `"boss"` and `"guardian"` groups
- **Type variation:** second drop attempts a different type via retry

### 7.3 Power-Up Data

| Power-Up | Color | Effect | Duration |
| :--- | :--- | :--- | :--- |
| **Laser Upgrade** | Blue `(0.2, 0.5, 1.0)` | 5-way fire; `fire_interval × 0.4`; sprite modulate `(1.5, 1.5, 2.0)` | 20s |
| **Laser Speed** | Orange/Red `(1.0, 0.3, 0.1)` | Laser velocity `× 2.5` | 20s |
| **Missile Boost** | Orange `(1.0, 0.5, 0.0)` | `+2` missile charges (hard cap 2) | Charge-based |
| **Shield** | Green `(0.2, 1.0, 0.2)` | Absorbs one hit; 1.5s invincibility after break | Until hit |
| **Coin** | Gold `(1.0, 0.8, 0.0)` | `add_score(10)` | Instant |
| **Combo Gift** | Golden `(1.0, 0.85, 0.2)` | Activates **all boosts**: Shield (30s) + Laser Upgrade (30s) + Laser Speed (30s) + 2 Missiles + Full HP restore. 15% spawn chance at score ≥ 5000. Triggers impossible wave (8s dense meteor storm, 2-4 meteors/0.15s). Golden screen flash + camera shake on collect. | 30s |

### 7.4 Visual (power_up.gd)

- Entry animation: `scale (0.1) → (1.0)` over 0.4s (`TRANS_BACK`)
- Animated glow: pulsing star sprite (alpha `0.2 ↔ 0.7`, 0.6s loops) + expanding ring (scale `1→4`, alpha `0.3→0`, 1.2s, loop resets)
- Coins: additional horizontal flip animation (scale.x flip loop, 0.6s)
- Fall speed: `280 u/s` default export
- Rotation: `90°/s` continuous spin while falling

### 7.5 Collection

`_do_collect()` called deferred on `body_entered`.
- **`COMBO_GIFT`:** Applies all 4 boosts (Shield 30s, Laser Upgrade 30s, Laser Speed 30s, +2 Missiles), calls `restore_hp()`, golden screen flash via `DeathFlash`, camera shake 6.0/0.3s.
- **`BOOST_BAG`:** Random boost type selected from `[LASER_UPGRADE, LASER_SPEED, MISSILE, SHIELD]` and applied.
- **Others:** Direct `apply_boost(type, 20.0)`.

---

## 8. Scoring & Stage Progression

### 8.1 Score Setter

```gdscript
var score := 0:
    set(value):
        score = value
        hud.score = score               # triggers HUD pop animation
        if score > high_score: high_score = score
        check_stage_transition()        # checks all thresholds every set
```

**Always use `self.score += N`** — direct `score = N` skips setter logic.

### 8.2 Scoring Table

| Entity | Points | Notes |
| :--- | :--- | :--- |
| Major Bosses | 500+ | Slow-motion + heavy shake + Combo Gift |
| Guardians / Orbitals | 100 | HP = 3 escort units |
| Standard Ships | 50 (default) | Pooled formation ships |
| Coins (pickup) | 10 | `add_score(10)` via `power_up.gd` |
| Meteors | 0 | Hazards; no score |

### 8.3 Stage Progression

`check_stage_transition()` runs every score update. If `next_stage > current_stage`, calls `transition_to_stage(new_stage)`:
1. `_is_transitioning = true` — suppresses all spawns
2. New celestial layer becomes visible; sprite alpha tweens `0 → 1.0` (1s) — Oort Cloud uses `0.4`
3. `await 5.0s`
4. `_is_transitioning = false` → `spawn_boss()`
5. `player.upgrade_fire_rate()` — reduces `fire_rate` by 0.05s (floor: 0.1s)

### 8.4 High Score Persistence

`FileAccess.open("user://save.data", READ_WRITE)` · `store_32` / `get_32` — single 32-bit integer.

---

## 9. Visual Systems

### 9.1 Parallax & Background

`ParallaxManager` (`parallax_manager.gd`) — set as script on `ParallaxBackground` at runtime:
- Controls `motion_offset.y` scroll speed
- Planet layer rotation/depth from `_planet_layers_config` array (set up in `game.gd._ready()`)

**Planet rotation rates:**

| Layer | Rot Speed | Depth |
| :--- | :--- | :--- |
| Moon | 0.04 | 0.10 |
| Earth | 0.02 | 0.12 |
| Mars | 0.06 | 0.15 |
| Asteroid Belt | 0.03 | 0.08 |
| Jupiter | 0.05 | 0.10 |
| Saturn | 0.03 | 0.09 |
| Uranus | 0.07 | 0.08 |
| Neptune | 0.04 | 0.07 |
| Scattered | 0.02 | 0.06 |

### 9.2 Camera

| Trigger | Intensity | Duration |
| :--- | :--- | :--- |
| Player death | 8.0 | 0.2s |
| Standard enemy kill | 2.0 | 0.1s |
| Boss kill | 10.0 | 0.5s |
| Countdown launch | 2.0 | 4.0s |

`shake_camera(intensity, duration)` — `TRANS_QUAD / EASE_IN` decay; resets `camera.offset = Vector2.ZERO`.

### 9.3 Death Effects

| Effect | Mechanic |
| :--- | :--- |
| **Time Dilation** | `Engine.time_scale = 0.05` for 0.15s real-time |
| **DeathFlash** | `ColorRect` alpha `0.8 → 0` over 0.1s |
| **DeathBlur** | `simple_blur.gdshader` LOD `0 → 2.0` over 0.2s; reversed `2.0 → 0` over 0.3s on respawn |
| **Invincibility Flash** | Sprite visibility toggled every 0.08s for 3.0s |

### 9.4 Pause Blur

Pause reuses `DeathBlur`: LOD `0 → 1.5` (0.2s). Unpause: `1.5 → 0` (0.2s). Both tweens use `TWEEN_PAUSE_PROCESS` so they survive `get_tree().paused = true`.

### 9.5 Launch Sequence

`_on_countdown_started()` creates a parallel tween:
- `IntroEarth.position.y → 10000` over 60s (linear, scrolls away)
- `player → PlayerSpawnPos` over 3s (`TRANS_SINE / EASE_OUT`)
- `camera.zoom 1.2 → 1.0` over 2s (`TRANS_SINE / EASE_IN_OUT`)

### 9.6 Z-Index Layering

| Element | Z-Index |
| :--- | :--- |
| Background | −100 |
| Entities (enemies, player) | 0 |
| Lasers (`LaserContainer`) | 100 — `z_as_relative = false` |
| Power-ups | 150 |
| UI | CanvasLayer (always top) |

### 9.7 Shaders

| Shader | Purpose |
| :--- | :--- |
| `hit_outline.gdshader` | Hit flash (`hit_strength`) + white outline (`outline_width`); uses instance shader parameters |
| `simple_blur.gdshader` | Post-process blur (death, pause); `lod` parameter |
| `planet_glow.gdshader` | Planet atmospheric glow |
| `start_menu.gdshader` | Animated start menu background |
| `enemy_rim_glow.gdshader` | Pulsing cyan/white rim outline on enemy silhouette |
| `enemy_shine.gdshader` | Moving diagonal specular sweep + base brightness boost on `AnimatedEnemyShip_1` |

### 9.8 Enemy Ship Visibility Stack

`AnimatedEnemyShip_1` uses a chained material setup for maximum contrast against dark backgrounds:

```
AnimatedEnemyShip_1.material = ShaderMaterial_hit (hit_outline.gdshader)
  └─ next_pass = ShaderMaterial_shine (enemy_shine.gdshader)
```

**Shine parameters** (tunable in Inspector):

| Param | Default | Effect |
| :--- | :--- | :--- |
| `base_boost` | 0.25 | Constant additive brightness |
| `shine_speed` | 0.8 | Swept highlight traversal rate |
| `shine_width` | 0.18 | Width of the bright band |
| `shine_power` | 1.6 | Peak brightness of sweep |
| `shine_color` | White | Highlight tint |

Additionally `flash_spawn()` (white `self_modulate` pop on every pool entry) and `flash_hit_white()` (white pop on every damage event) apply at the node level via `enemy.gd`.

### 9.9 Animated Enemy Ship

| Property | Value |
| :--- | :--- |
| Node name | `AnimatedEnemyShip_1` (AnimatedSprite2D) |
| Spritesheet | `asset/PNG/Enemies/EnemyShip_1 .png` |
| Frame count | 25 frames |
| Frame size | 287 × 174 px |
| Animation speed | 8 FPS |
| Entrance anim | `"EnemyShip1"` — 25 frames, `loop = false`. Plays once on spawn. |
| Idle anim | `"EnemyShip1_Idle"` — 1 frame from `EnemyShip_1_Idle.png` (147×174 px), `loop = true`. Auto-switched via `animation_finished` (`CONNECT_ONE_SHOT`). |
| HP Display | Numeric HP label **permanently hidden** (`hp_label.visible = false` in `take_damage()`) |

---

## 10. Audio Architecture

### 10.1 SoundManager

Pool of 8 `AudioStreamPlayer` nodes (bus: `SFX`). Round-robin selection via `_next_index`. API: `play_sfx(stream, volume_db, pitch_scale)`.

### 10.2 MusicManager

- Single `MusicPlayer` node; loopable via `finished` signal reconnect
- `set_intensity(0.0–1.0)` → `target_pitch = 1.0 + intensity * 0.15` (1.0 normal → 1.15 boss tension)
- Pitch transitions smoothly via `move_toward` in `_process`

### 10.3 SFX Volumes

| Category | Volume |
| :--- | :--- |
| Laser | −32 dB |
| Explosion | −22 dB |
| Hit | −18 dB |
| Game Over | Dedicated player |
| UI / Hover | Variable pitch |

### 10.4 Settings Menu Audio & Graphics Control

- **Sound (SFX bus)** and **Music (Music bus, fallback Master)** controlled via sliders (0–100). Linear → `linear_to_db()`. Live `%` label. Bus auto-muted at ≤ 0.
- **Graphics:** `Graphics.png` TextureButton — each tap cycles **Low → Medium → High → Low**.

| Preset | Glow | MSAA | FPS Cap |
| :--- | :--- | :--- | :--- |
| Low | Off | Disabled | 30 |
| Medium | Enabled (0.6) | 2× | 60 |
| High | Enabled (1.2) | 4× | Uncapped |

- **Glow:** Applied by finding `WorldEnvironment` in scene tree → `glow_enabled`, `glow_intensity`, `glow_bloom`.
- **Persist:** All settings saved to `user://settings.cfg` via `ConfigFile` on Save press. Auto-loaded on menu open.

---

## 11. Object Pooling

**Script:** `pool_manager.gd` | **Class:** `PoolManager`

### 11.1 Pooled Scenes

`laser.tscn` · `enemy_ship.tscn` · `meteor_projectile.tscn` · `explosion.tscn` · `explosion_boss.tscn` · `missile.tscn` · `enemy_laser.tscn`

### 11.2 Warm-Up

`_warm_up_resources_async()` — async; instantiates each scene, disables processing for one frame (primes GPU shader cache), then frees. Prevents first-frame hitches.

### 11.3 Pool Contract

Every poolable node **must** implement:

```gdscript
func reset_pool_state() -> void:
    # Fully reinitialise all state before re-use
```

Caller pattern:
```gdscript
var node = pool_manager.get_node_from_pool(scene)
# ... configure node ...
if node.has_method("reset_pool_state"):
    node.reset_pool_state()    # or call_deferred for nodes not yet in tree
```

### 11.4 Return to Pool

```gdscript
pool_manager.return_to_pool(self, scene_file_path)
```

Called from `BaseEnemy.die()`, `laser.gd._destroy()`, `missile.gd._destroy()`.

> **Critical:** Never call `.instantiate()` for pooled objects during active gameplay.

---

## 12. Game State Machine

```
START ──► COUNTDOWN ──► PLAYING ──────────────────► BOSS_FIGHT
              ▲              │                            │
              │         [WAVE_GAP 10s] ◄── wave cleared  │
              │              │                            │
              │              ▼                            ▼
              │        PLAYER_DEAD ─── lives > 0 ──► RESPAWN ──► PLAYING
              │              │
              │              └─── lives == 0 ──► GAME_OVER ──► RESET ──► START
              │
              └── (restart requested)
```

### 12.1 Key Flags (`game.gd`)

| Flag | Purpose |
| :--- | :--- |
| `game_started` | Enables wave / ambient meteor logic in `_process` |
| `boss_spawned` | Suppresses new wave/ambient spawns during boss encounters |
| `_is_transitioning` | Suppresses spawns during 5s celestial background tween |
| `_is_waiting_for_next_wave` | Active during the 10s inter-wave gap |
| `_wave_active` | True while a formation is on-screen; cleared when count == 0 |

### 12.2 Intro Sequence

Triggered by `_on_start_game()` → `_run_intro_sequence()`. Sets `intro_active = true` which **suppresses** all `WAVE_SEQUENCE` and `_is_waiting_for_next_wave` logic in `_process`.

**Meteor Phase (Score 0–10k):**

| Mechanic | Detail |
| :--- | :--- |
| Trigger | Score-driven (no fixed timer) |
| Meteor interval | Tapering: `1.2-2.0s` (score < 5k) → `1.8-2.5s` (5k-8k) → `2.5-3.5s` (8k-10k) |
| Ambient marking | All meteors set `is_ambient = true` — excluded from wave-clear count |
| Parallax | Default speed `600` throughout |

**Moon Bonus Round Transition (at 10k score):**

| Mechanic | Detail |
| :--- | :--- |
| Trigger | `score >= 10000` in `_process()` → `_start_moon_transition()` |
| Moon visual | `moon_layer` visible, larger `Moon` sprite (scale 1.2) fades in over 2s |
| Parallax | Tweens `600 → 900` over 2s for cinematic fly-by |
| Stage label | (Removed — no text overlay) |
| Bonus Round | `_intro_meteor_cooldown` set to 999.0 to suspend meteors.<br/>Calls `_drop_bonus_coin()` every 0.25s for 5 seconds to shower coins. |
| Wait | Bonus duration (5s) + 1s dramatic pause after coins finish |
| Guard | `_moon_transition_triggered` flag prevents double-trigger |


**Vanguard Arrival (after Bonus Round finishes):**

| Mechanic | Detail |
| :--- | :--- |
| Parallax settle | Tweens `900 → 300` over 1s (`TRANS_SINE`) |
| Ship spawn | `pool_manager.get_node_from_pool(enemy_ship_scene)` |
| Ship config | `Type.STATIONARY`, `hp=200`, `points=50`, `speed=180` |
| Entrance anim | `"EnemyShip1"` plays once (loop=false), auto-switches to `"EnemyShip1_Idle"` via `animation_finished` (`CONNECT_ONE_SHOT`) |
| Fly-in | `play_fly_in(Vector2(201, 250), 1.5)` |
| Player lock | Shooting locked ~3s during entrance |
| Signals | `killed`, `hit`, `laser_shot`, `despawned → _on_intro_ship_destroyed` |

**State Transition:**

`_on_intro_ship_destroyed` → `_end_intro()`:
- `intro_active = false`
- `timer.start()` — resumes spawn timer
- `_start_wave_gap()` — begins standard 10s countdown to first "V" formation

**Reset safety:** `reset_game_state()` sets `intro_active = false` + resets all intro timers + `_moon_transition_triggered = false`.

### 12.3 Restart Flow

`_on_restart_requested()`:
- Resets `score = 0`, `lives = 3`, `current_stage = SPACE`
- Frees all children of `EnemyContainer`, `FleetController`, `PowerupContainer`, `LaserContainer`
- Re-instantiates `Player`, reconnects signals
- Resets `IntroEarth`, camera zoom, music, `BoostManager`
- Calls `start_menu.start_countdown()`

---

## 13. UI Systems

### 13.1 HUD (`hud.gd`)

- **Score label:** `_pop_score()` — scale `1.0 → 1.15 → 1.0` on every increment
- **Lives:** 3 `TextureRect` hearts; on loss: scale `1.0 → 1.5 → 1.0` + red flash tween
- **Missile button:** visible when `missile_charges > 0`; press animates to `0.85×` scale
- **Safe area:** iOS/Android adjustable offsets via `UIConstants.get_safe_margin()`
- **Note:** Boost timer bars (laser, speed, shield) have been **removed** from the HUD.

### 13.2 Start Menu (`start_menu.gd`)

| Phase | Animation |
| :--- | :--- |
| Entrance | Menu alpha `0→1` (0.4s); title scale `0.5→1.0` (`TRANS_BACK`, 0.8s); buttons stagger-fade |
| Idle | Title floats ±8 px (`TRANS_SINE`, 2s loop); play button breathes `1.04↔0.98` |
| Hover (Desktop) | Button scales `1.15×`, rotates `+2°`, brightened modulate; SFX at pitch 1.5 |
| Click | Scale `1.2 → 1.0` click feedback |
| Transition | Menu scales `→1.2×` + alpha `→0` (0.6s), 0.4s pause, then countdown |
| Countdown | 3→2→1→GO! each at 0.8s: scale `0.2→0.75` (`TRANS_BACK`), fade out, pre-warmed textures |

### 13.3 Game Over Screen (`game_over_screen.gd`)

- Panel entrance: scale `0.8→1.0` (`TRANS_BACK`, 0.5s) + alpha `0→1.0` (0.3s)
- Score counter: counts `0 → final_score` via `tween_method` over 1.2s (`TRANS_CUBIC`)
- Smirk face idle breathing (1.05 ↔ 0.95, `TRANS_SINE`)
- Play Again pulse: scale + blue modulate shift (0.8s, looping)
- Restart: panel scales `→1.1×` + fades over 0.2s → emits `restart` signal

### 13.4 Settings Menu (`settings_menu.gd`)

- **Sound slider (0–100):** SFX audio bus volume. Live `%` label (`SFXLabel`).
- **Music slider (0–100):** Music bus (fallback: Master). Live `%` label (`MusicLabel`).
- **Graphics button (tap-to-cycle):** `Graphics.png` TextureButton. Cycles **Low → Medium → High → Low** on each press. `GraphicsLabel` shows current preset + `[ tap to change ]`.
- **Graphics Presets:** Low (glow off, MSAA off, 30fps) · Medium (glow 0.6, MSAA 2×, 60fps) · High (glow 1.2, MSAA 4×, uncapped). Glow applied via `WorldEnvironment` node.
- **Persistent Save:** `user://settings.cfg` via `ConfigFile`. Auto-loads on menu open.
- **UI:** Scale-in entrance (0.92→1.0 `TRANS_BACK`) + alpha fade. Spring-pop buttons with brightness flash. Fade out 0.2s + `queue_free()`.

### 13.5 UIConstants (`ui_constants.gd`)

| Category | Constant | Value |
| :--- | :--- | :--- |
| Touch Targets | `TOUCH_TARGET_MIN` | 52 px |
| | `BUTTON_MIN_HEIGHT` | 64 px |
| Typography | `FONT_SIZE_TITLE` | 28 px |
| | `FONT_SIZE_SCORE` | 18 px |
| | `FONT_SIZE_LABEL` | 16 px |
| | `FONT_SIZE_SMALL` | 14 px |
| Spacing | `EDGE_MARGIN` | 12 px |
| Colors | `BG_DARK` | `(0.06, 0.06, 0.1, 0.92)` |
| | `ACCENT` | `(0.35, 0.65, 1.0, 1.0)` |

`get_safe_margin()` → 16 px (iOS/Android), 12 px (Desktop).

### 13.6 Loading Scene (`loading_scene.gd`)

- **Entry Point:** `loading_scene.tscn` is `run/main_scene`.
- **Cover Image:** `AstralBurstCoverPage.png` displayed fullscreen as `TextureRect` (keep aspect centered).
- **Circular Spinner:** Drawn via `Control._draw()` override at bottom-center. Cyan energy arc fills with load progress, counter-rotating inner ring, 8 red trailing dots, 6 white spark dots, pulsing cyan center glow.
- **Minimum Display Time:** 2.8 seconds.
- **Threaded Loading:** `ResourceLoader.load_threaded_request()` loads `game.tscn`. On `THREAD_LOAD_LOADED` → `change_scene_to_packed()`.
- **Boot Splash:** `project.godot` sets `AstralBurstCoverPage.png` as engine splash with `show_progress_bar=false`, `fullsize=true`, `minimum_display_time=0`.

---

## 14. Input & Controls

**Mapped in `project.godot`:**

| Action | Desktop | Mobile |
| :--- | :--- | :--- |
| Movement | WASD | Relative touch drag |
| Shoot | Auto-fire | Auto-fire |
| Fire Missile | M Key | Tap `MissileButton` HUD icon |
| Pause | P Key | Settings gear icon |
| Reset | Shift + R | — |
| Quit | Escape | — |

**Mobile missile detection:** `_input()` in `game.gd` checks `InputEventScreenTouch` / `InputEventMouseButton` against `MissileButton.get_global_rect()`.

---

## 15. Physics & Collision

### 15.1 Collision Matrix

| Object | Layer | Mask | Notes |
| :--- | :--- | :--- | :--- |
| Player | 1 (`player`) | 2, 4 | CharacterBody2D; collides with enemies & top border |
| Enemy | 2 (`enemy`) | 1, 3 | Area2D; collides with player and player lasers |
| Laser | 3 (`laser`) | 2 | Area2D; collides with enemy layer only |
| Border (top) | 4 (`borderTop`) | 1 | StaticBody; restricts player upward movement |

### 15.2 Signal Groups

| Group | Usage |
| :--- | :--- |
| `"player"` | Enemy AI re-targeting; player absence detection |
| `"enemy"` | Mass-purge on game over / restart |
| `"boss"` | `BoostManager._is_boss_present()` detection |
| `"guardian"` | `BoostManager._is_boss_present()` detection |
| `"powerup"` | Missile collision exclusion |

### 15.3 CCD

Continuous Collision Detection enabled on primary projectiles to prevent tunnelling at high speeds.

---

## 16. Performance & Rendering

| Parameter | Value |
| :--- | :--- |
| Renderer | Compatibility (GLES3 / WebGL2) |
| Base Resolution | 402 × 874 px |
| Scaling Mode | `canvas_items` / Keep Width |
| Engine Version | Godot 4.6 stable |
| Simulation Sleep | `VisibilityNotifier2D.screen_exited` → `die()` / pool return |
| CCD | Enabled on primary projectiles |
| Shader Cache Warm-Up | `_warm_up_resources_async()` pre-instantiates pooled nodes one frame each |
| SFX Voice Limit | 8 concurrent `AudioStreamPlayer` nodes (round-robin pool) |
| Gravity | Disabled (top-down space, all kinematics) |

---

## 17. Project Structure

```
res://
├── asset/
│   ├── Backgrounds/        # Parallax background layers
│   ├── Bonus/              # BoostCollect.ogg, CoinCollect.ogg
│   ├── PNG/
│   │   ├── Boost/          # Power-up & missile sprites
│   │   ├── Countdown/      # 3.png, 2.png, 1.png, GO!.png
│   │   ├── Effects/        # shield3.png, star1.png, star3.png, etc.
│   │   ├── Enemies/        # EnemyShip_1 .png (spritesheet), Alien_2, BigBoss, etc.
│   │   ├── EnemyShip/      # EnemyShip1.png, EnemyShip2.png
│   │   └── Lives/          # Life.png, Die.png
│   ├── Spritesheet/        # sheet.png + sheet.xml
│   ├── UI/                 # HUD & menu UI assets
│   └── Vector/             # Source art
│
├── scene/
│   ├── loading_scene.tscn  # Main scene entry, threaded loader
│   ├── game.tscn           # Root scene (230 KB)
│   ├── player.tscn
│   ├── enemy_ship.tscn     # Animated pooled enemy (AnimatedEnemyShip_1)
│   ├── enemy.tscn / enemy_1.tscn / enemy_2.tscn / diver_enemy.tscn / large_enemy.tscn
│   ├── moon_boss.tscn / mars_guardian.tscn / meteor_boss.tscn / meteor_boss_2.tscn
│   ├── jupiter_boss.tscn / saturn_boss.tscn / uranus_boss.tscn / neptune_boss.tscn
│   ├── scattered_boss.tscn / oort_boss.tscn
│   ├── moon_guardian.tscn / earth_guardian.tscn / guardian_red.tscn / boss_protector.tscn
│   ├── [*_guardian_orbital.tscn]   # Moon, Mars, Jupiter, Saturn, Uranus, Neptune, Scattered
│   ├── laser.tscn / enemy_laser.tscn / missile.tscn / meteor_projectile.tscn
│   ├── explosion.tscn / explosion_boss.tscn / explode_animate.tscn
│   ├── laser_upgrade.tscn / laser_boost.tscn / laser_speed.tscn
│   ├── missile_boost.tscn / shield_boost.tscn / coin_boost.tscn / combo_gift.tscn
│   ├── hud.tscn / start_menu.tscn / game_over_screen.tscn / settings_menu.tscn
│   └── coin_animation.tscn
│
├── script/
│   ├── game.gd                  # Root authority (992 lines)
│   ├── player.gd                # Player controller (276 lines)
│   ├── enemy.gd                 # BaseEnemy class (310+ lines)
│   ├── boost_manager.gd         # Power-up cycle (118 lines)
│   ├── power_up.gd              # Unified power-up behaviour
│   ├── missile.gd               # Homing missile
│   ├── laser.gd / enemy_laser.gd
│   ├── meteor_projectile.gd
│   ├── explosion.gd / explode_animate.gd
│   ├── fleet_controller.gd
│   ├── movement_strategy.gd     # Base class
│   ├── simple_movement.gd / dive_movement.gd / ring_strategy.gd
│   ├── spiral_strategy.gd / spiral_collapse_strategy.gd
│   ├── diamond_strategy.gd / grid_strategy.gd / pincer_strategy.gd
│   ├── wall_trap_strategy.gd / cross_sweep_strategy.gd
│   ├── formation_break_dive_strategy.gd / fleet_movement.gd
│   ├── boss_behavior.gd / boss_behavior_2.gd / boss_protector.gd
│   ├── moon_guardian.gd / guardian_static.gd / red_guardian.gd / moon_enemy.gd
│   ├── pool_manager.gd / sound_manager.gd / music_manager.gd
│   ├── parallax_manager.gd / parallax_layer.gd
│   ├── hud.gd / start_menu.gd / game_over_screen.gd / settings_menu.gd
│   ├── ui_constants.gd          # Mobile-first design tokens
│   ├── loading_scene.gd         # Threaded loader
│   ├── score.gd
│   ├── hit_outline.gdshader     # Hit flash + outline
│   ├── simple_blur.gdshader     # DeathBlur / pause blur
│   ├── planet_glow.gdshader
│   ├── start_menu.gdshader
│   ├── enemy_rim_glow.gdshader  # Pulsing silhouette rim effect
│   └── enemy_shine.gdshader     # Moving specular sweep + base boost
│
└── project.godot
```

---

## 18. Critical Development Rules

1. **Setter Enforcement** — Always `self.score += N` and `self.lives -= 1` inside `game.gd`. Raw assignment bypasses HUD sync and stage checks.

2. **GameManager Authority** — All game-ending logic originates from `game.gd`. Nodes signal upward; `game.gd` acts. Never call game-ending logic from a child node.

3. **Signal Up, Call Down** — Children emit signals to notify parents. Parents call methods on children. Never reach up the tree from a child to modify parent state.

4. **No Direct Instantiation** — During active gameplay, pooled scenes (`laser`, `enemy_ship`, `meteor_projectile`, `explosion`, `missile`) must be retrieved from `PoolManager`. `.instantiate()` during gameplay is a critical violation.

5. **PowerupContainer Placement** — Power-ups must be added as children of `PowerupContainer` (not the game root). Set `top_level = true` and `z_index = 150` to ensure correct layering independent of parallax scaling.

6. **Deferred Collision Handling** — `_on_enemy_killed` uses `call_deferred("_apply_enemy_killed", ...)` to prevent physics flush errors.

7. **Pool Return** — `reset_pool_state()` must be implemented on every poolable node and must fully reset all state before re-use.

8. **Pause-Safe Tweens** — Tweens that must run while the game is paused must use `.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)`.

9. **Sprite Resolution** — Use `_find_sprite()` pattern (`Sprite2D` fast path → `AnimatedSprite2D` fallback) whenever an enemy script needs the visual node, to support both static and animated enemy types.

10. **Documentation Freshness** — Any structural or logic change must be reflected in `TECHNICAL_DOCUMENTATION.md` and `AstralBurstDocumentation.md` as part of the implementation lifecycle.
