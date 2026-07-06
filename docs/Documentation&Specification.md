# Astral Burst – Technical Documentation & Specification

## 0. Title & Executive Description

**Project Name:** Astral Burst  
**Engine:** Godot Engine 4.6 (Compatibility Renderer)  
**Genre:** Vertical Scrolling Space Shooter (Shmup)  
**Purpose:** Technical Specification & Architectural Blueprint  
**Scope:** Core Systems, Physics, AI, and Performance Mandates  

Astral Burst is a high-performance, cross-platform vertical shooter designed for high-density projectile combat. This document outlines the authoritative technical architecture, state management protocols, and engineering constraints required to maintain systemic integrity across Desktop, Mobile, and Web deployments.

---

## 1. Core Design Pillars

1. **Deterministic Physics Philosophy:** All entity movement utilizes fixed-rate physics calculations (`_physics_process`) to ensure frame-independent collision detection and consistent gameplay across varying hardware.
2. **Abstracted Control Interfaces:** The player control system translates discrete (keyboard) and continuous (relative touch drag) inputs into a unified velocity-based movement model.
3. **Optimized Resource Lifecycle:** High-frequency entities (projectiles, enemies, visual effects) are strictly managed via object pooling to eliminate runtime memory allocation spikes.
4. **Visual Hierarchy and Readability:** Strategic Z-index layering and shader-based feedback mechanisms ensure interactive elements remain distinct against complex parallax backgrounds.
5. **Score-Driven Stage Logic:** Difficulty and environment transitions are governed by a deterministic scoring economy, linking player performance directly to game state progression.

---

## 2. Technical Environment & Architecture

### 2.1 Project Structure

```
res://
├── asset/          # Binary resources: PNG (Sprites), OGG/WAV (Audio)
├── scene/          # Node compositions: .tscn files for UI and Entities
├── script/         # Logic layer: .gd (GDScript) and .gdshader (GLSL)
└── project.godot   # Global configuration and project settings
```

- **asset/**: Immutable binary data. Organized by asset type (Backgrounds, UI, Audio).
- **scene/**: Decoupled scene files. Each major entity (Player, Enemy, Boss) exists as a self-contained scene.
- **script/**: Centralized logic. Scripts are named after their corresponding scenes or their specific movement strategies.

### 2.2 Module Responsibilities & Coding Standards

- **Encapsulation:** Nodes must manage their own internal state. External modification of properties (Score, Health) is strictly prohibited; all state changes must be triggered via signals or public setter methods.
- **Signal Communication:** The "Signal Up, Call Down" pattern is enforced. Parents call methods on children; children emit signals to notify parents of events (e.g., `killed`, `hit`).
- **Singleton Responsibilities:** Autoloads are limited to global managers (e.g., `SoundManager`, `PoolManager`) that provide services to the entire scene tree.
- **State Ownership:** The `Game` node serves as the ultimate authority for score, life count, and stage progression.

### 2.3 Node Hierarchy (Scene Tree)

```
Game (Node2D)
├── ParallaxBackground (ParallaxBackground)
│   ├── SpaceLayer / NebulaLayer / DeepStarLayer / MidStarLayer
│   ├── [PlanetaryLayers...] (Moon, Earth, Mars, AsteroidBelt, Jupiter, Saturn, Uranus, Neptune, Scattered, OortCloud)
├── Camera2D
├── IntroEarth (Sprite2D) — Earth visible during start menu
├── Player (CharacterBody2D)
│   ├── Sprite2D / Muzzle (Marker2D) / CollisionShape2D
├── PlayerSpawnPos (Marker2D)
├── EnemyContainer (Node2D)
├── LaserContainer (Node2D) — z_index=100, z_as_relative=false
├── PowerupContainer (Node2D)
├── PoolManager (Node) — runtime-instantiated
├── SoundManager (Node) — runtime-instantiated
├── MusicManager (Node)
├── FleetController (Node2D) — runtime-instantiated
├── BoostManager (Node2D) — runtime-instantiated
├── DeathBlur (ColorRect) — simple_blur.gdshader
├── DeathFlash (ColorRect)
├── SFX/ (HitSound, ExplodeSound, MusicPlayer, LaserSound, GameOverSound)
├── UILayer (CanvasLayer)
│   ├── HUD (Control)
│   ├── StartMenu (Control)
│   └── GameOverScreen (Control)
└── WorldEnvironment (WorldEnvironment)
```

---

## 3. Physics & Core Mechanics

### 3.1 Player Specification

- **Body Type:** `CharacterBody2D`
- **Mass/Gravity:** N/A (Top-down kinematics)
- **Friction/Damping:** Linear interpolation (`move_toward`) applied at 2000.0 units/sec.
- **Velocity Cap:** 400.0 units/sec.
- **Life System:** Dual-layer health model:
  - **HP (per life):** `hp = 1`, `max_hp = 1`. One-shot death — any single hit kills the player. Player dies immediately on contact.
  - **Lives (respawns):** `lives = 3`. Each death costs 1 life. If lives > 0, player respawns at default spawn position after 1.5s with 2s invincibility (flashing). Enemies/projectiles persist during respawn. When lives = 0, Game Over triggers.
  - **HUD:** Green HP bar (bottom-center) shows remaining lives (not HP). Bar decreases by 1 segment per death.
- **Animation Systems:**
  - **Engine Thrusters:** Dual `CPUParticles2D` behind each engine nozzle. White→cyan→blue gradient, 20 particles, 0.35s lifetime, 8° spread.
  - **Respawn:** Player reappears at spawn position with 2s invincibility flashing.

### 3.2 Combat System

- **Fire System:** Periodic interval based on `fire_rate` constant (Default: 0.22s).
- **Cooldown Logic:** Accumulated delta-time subtraction within `_physics_process`.
- **Projectile Pooling:** Projectiles are retrieved from `PoolManager`. Direct instantiation during gameplay is prohibited.
- **Damage Rules:** Standard entities are destroyed on a single collision. Bosses utilize an internal `hp` counter.

### 3.3 Collision Matrix

| Object | Layer | Mask | Notes |
|--------|-------|------|-------|
| Player | 1 | 2, 4 | Collides with enemies and top border |
| Enemy | 2 | 1, 3 | Collides with player and player lasers |
| Laser | 3 | 2 | Collides only with enemy layer |
| Border | 4 | 1 | Restricts player vertical movement |

---

## 4. Stage / Progression System

- **Stage Structure:** Linear sequence of 9 celestial regions: Space → Moon → Mars → Jupiter → Saturn → Uranus → Neptune → Scattered → Ice Planet.
- **Unlock Logic:** Score-based thresholds (Moon at 5k, Mars at 12k, Jupiter at 27k, Saturn at 43k, Uranus at 52k, Neptune at 64k, Scattered at 75k, Ice Planet at 85k).
- **Boss Triggers:** Spawns automatically upon reaching the score milestone for the current region.
- **Transition Rules:** Stage background visibility and parallax speed updates are executed via `Tween` interpolation to ensure visual smoothness.
- **Moon Bonus Round:** After Moon arrival, 7 coin pattern waves drop every 0.8s. Patterns: V-formation (5), horizontal line (6), diamond (4), zigzag (6), circle arc (8), cross (5), cascade (7).

---

## 5. Enemy AI & Behavior

- **Target Acquisition:** Player presence is verified via the `"player"` group (`get_first_node_in_group`). If null, AI defaults to standard vertical descent.
- **Behavior Types (BaseEnemy `Type` enum):**
	- `LINEAR` — Straight Y-axis descent; does not shoot.
	- `STATIONARY` — Flies in via Bézier arc tween, bobs vertically (2px, 3 Hz), aims and shoots at player.
	- `SEEKER` — Tracks player with velocity lerp (`delta * 3.0`); rotates toward velocity angle.
	- `STRIKER` — Descends to a target Y, then mirrors player X with clamped lerp.
	- `ORBITAL` — Radius-based trigonometric movement around a moving pivot.
	- `ELITE`, `INFINITY` — Extended variants used by boss-protection scripts.
	- `STRATEGY` — Movement delegated to a `MovementStrategy` object.
- **State Management:** Enemies use `is_spawning` and `is_dead` boolean flags (not a formal FSM). `is_spawning` is true during `play_fly_in()` arc tween; `is_dead` is set on lethal damage.
- **Sprite Resolution:** `_find_sprite()` dynamically finds `Sprite2D` or `AnimatedSprite2D` children, supporting both static and animated enemy visuals (e.g., `AnimatedEnemyShip_1`).

---

## 6. Power-Up & Economy System

- **Spawn Logic:** Governed by `BoostManager`. Types selected from `BoostType` enum: `LASER_UPGRADE`, `LASER_SPEED`, `MISSILE`, `SHIELD`, `BOOST_BAG`, `COMBO_GIFT`.
- **Duration Rules:** Timed effects (Laser Boost, Speed) expire after 20.0s.
- **Stack Rules:** Non-stacking. Refreshing a boost resets the active timer.
- **Economy:** 15% probability for Coin drop (10 pts via `add_score(10)`) from destroyed standard enemies.
- **Combo Gift:** 15% spawn chance when score ≥ 5000. Activates **all boosts** simultaneously: Shield (30s) + Laser Upgrade (30s) + Laser Speed (30s) + 2 Missiles + Full HP restore. Triggers an **impossible wave** (8s dense meteor storm). Golden screen flash + camera shake on collect.
- **Shield:** Absorbs one hit. Grants **1.5s invincibility** after shield breaks. Uses `shield_animation.tscn` with activate-to-idle animation transition.
- **Visual:** Each power-up has animated glow (pulsating star + expanding ring colored by type). Fall speed: 280 u/s.
- **SFX Volume:** Coin collection at −12 dB, boost collection at −10 dB. Played via `SoundManager` pool to survive `queue_free()`.
- **Vanguard Reward:** Defeating EnemyShip_1 permanently upgrades `laser_level` from 1→2 (2 barrels → 4 barrels). Persists across deaths, resets on game restart. Blue tint visual indicator.
- **Vanguard Fire Rate:** EnemyShip_1 attack animation plays at 5 FPS (25 frames = ~5s fire cycle). Laser projectile speed: 500.
- **Vanguard Victory Celebration:** On defeat: gold flash + camera shake (4.0 intensity, 0.5s) + 8-coin shower + random power-up drop.
- **Ambient Mini-Ships:** Scaled-down (0.5×) enemy ships spawn every 8–15s between waves. They shoot lasers at the player. HP: 2. 6 patrol patterns (solo, pair, flankers, top pair, staggered, lone sniper).

---

## 6.5. Meteor System

- **Collision Radius:** 22 px (CircleShape2D). Stage-specific textures: Red family (Space/Moon/Mars), Yellow (Jupiter–Uranus), Silver (Neptune–Ice Planet).
- **Ambient Spawn Interval:** 1.5–4.0s. 11 micro-patterns. Patterned drops every 12–20s (6 patterns: Wall, Chevron, Helix, Ring, Zigzag Wall).
- **Size-Based Scoring:** Meteor points scale with visual size. Large (scale ≥ 1.2) = 100 pts, Medium (0.8–1.19) = 50 pts, Small (< 0.8) = 25 pts.

## 6.7. Scoring Economy

| Entity | Points | Notes |
|--------|--------|-------|
| Meteor (Large, ≥ 1.2 scale) | 100 | Solo lone wolf, comet lead rock |
| Meteor (Medium, 0.8–1.19) | 50 | Default ambient size |
| Meteor (Small, < 0.8 scale) | 25 | Comet tail, small fragments |
| Enemy Ship (post-bonus, EnemyShip_1) | 500 | Intro vanguard ship |
| Enemy Ship (Mars EnemyShip_2) | 500 | Mars boss encounter |
| Enemy Ship (in formation patterns) | 65 | All V/CROSS/GRID/WALL/PINCER/etc. |
| Enemy Ship (Jupiter swarm, post-boss) | 65 | Swoop formation units (0.25× scale) |
| Boss (stage boss) | 500 | Moon/Mars/Jupiter/Saturn+ bosses |
| Jupiter EnemyShip_3 (boss) | 799 | Jupiter boss encounter |
| Coin pickup | 10 | Via `add_score(10)` |


## 6.6. Parallax & Starfield

- **Background Images:** `AtralBurstBG1.png` and `AtralBurstBG2.png` with flip-stacked tiling (normal + vertically-flipped copy) for seamless scrolling.
- **Star Particles:** 25 CPUParticles2D near-stars (200–400 px/s, scale 0.2–0.5, white) for visible flying-through-space effect.
- **Texture Filter:** Linear (`default_texture_filter=1`) for smooth non-pixelated sprites.

---

## 7. Game State Machine

```
START → COUNTDOWN → PLAYING → BOSS_FIGHT → [LEVEL_UP] → PLAYING
					  │
					  └── PLAYER_DEAD → (Lives > 0) → RESPAWN → PLAYING
									  │
									  └── (Lives == 0) → GAME_OVER → RESET
```

---

## 8. Visual Systems & Rendering Logic

- **Z-Index Layering:**
	- Background: -100
	- Entities: 0
	- Projectiles: 100
	- Power-ups: 150
	- UI: CanvasLayer (Top)
- **VFX Systems:** CPU-based particle systems for explosions; shader-based hit flashes.
- **Shader Usage:** `WorldEnvironment` Glow (Bloom) applied to projectiles; `CanvasModulate` for atmospheric tint.

---

## 9. Audio Architecture

- **AudioManager Responsibilities:** Manages a pool of `AudioStreamPlayer` nodes for concurrent SFX playback.
- **BGM Lifecycle:** Loopable tracks mapped to specific celestial regions; cross-fading managed by `MusicManager`.
- **SFX Categories:** Laser, Explosion, UI, PowerUp.
- **Concurrency Rules:** Maximum 8 concurrent SFX voices to prevent audio clipping.

---

## 10. Edge Case Handling

| Edge Case | Strategy |
|-----------|----------|
| Multiple Projectiles | Collision checks deferred via `call_deferred` to avoid physics-step conflicts. |
| Rapid Scoring | HUD score display interpolated via `lerp` for visual continuity during high-frequency updates. |
| Scene Reload | Total memory purge of `PoolManager` and `EnemyContainer` before tree re-entry. |
| High Velocity Collisions | Continuous Collision Detection (CCD) enabled for primary projectiles. |

---

## 11. Performance Audit & Optimization

- **Pooling Rules:** All projectiles and explosions must be returned to pool; never freed during active gameplay.
- **Simulation Sleep:** Off-screen entities are disabled or returned to pool based on `VisibilityNotifier2D` signals.
- **Renderer Constraints:** Compatibility mode selected for maximum reach (HTML5/Mobile).
- **Resolution Scaling:** Base resolution 402x874. Scaling mode `canvas_items` with `keep_width` aspect.

---

## 12. Critical Development Rules

1. **No Direct Mutation:** Never modify `self.score` or `self.lives` without utilizing the `self.` prefix to trigger property setters.
2. **GameManager Authority:** All game-ending logic must originate from the `Game` script.
3. **No Hard-Coding:** All gameplay thresholds (Stage scores) must reside in `game.gd` variables or a dedicated config script.
4. **Pool Enforcement:** Direct calls to `.instantiate()` for projectiles in gameplay scripts are prohibited.

---

## 13. Versioning & Compliance

- **Engine Compatibility:** Godot 4.6 stable.
- **Renderer Mode:** Compatibility (GLES3/WebGL2).
- **Export Targets:** Web (HTML5), Android (ARM64), Desktop (Windows/macOS).
- **Update Requirements:** All binary assets must be imported with sRGB bypass for mobile color accuracy.

---

## 14. Loading Scene

- **Entry Point:** `loading_scene.tscn` is `run/main_scene` in `project.godot`.
- **Cover Image:** `AstralBurstCoverPage.png` displayed fullscreen as a `TextureRect` (stretch mode: keep aspect centered).
- **Circular Spinner:** Drawn procedurally via `Control._draw()` override at the bottom-center. Cyan-blue outer energy arc fills with load progress (18%→100%), counter-rotating inner ring, 8 red trailing dots, 6 white pulsing sparks, and a pulsing cyan center glow.
- **Minimum Display Time:** 2.8 seconds ensures the cover page is always visible.
- **Threaded Loading:** Uses `ResourceLoader.load_threaded_request()` to load `game.tscn`. Progress polled each frame via `load_threaded_get_status()`.
- **Scene Transition:** On `THREAD_LOAD_LOADED`, calls `change_scene_to_packed()`.
- **Boot Splash:** `project.godot` sets `AstralBurstCoverPage.png` as the engine boot splash with `show_progress_bar=false` and `minimum_display_time=0`.

---

## 15. Settings Menu

- **Controls:**
  - **Sound Slider (0–100):** Adjusts `SFX` bus volume. Live `%` label.
  - **Music Slider (0–100):** Adjusts `Music` bus (fallback `Master`). Live `%` label.
  - **Graphics Button (tap-to-cycle):** `Graphics.png` TextureButton. Each tap cycles **Low → Medium → High → Low**. Label below shows current preset.
- **Graphics Presets:** Low (glow off, MSAA off, 30fps) · Medium (glow 0.6, MSAA 2×, 60fps) · High (glow 1.2, MSAA 4×, uncapped).
- **Glow:** Applied by finding `WorldEnvironment` and toggling `glow_enabled`, `glow_intensity`, `glow_bloom`.
- **Persistent Save:** `user://settings.cfg` via `ConfigFile`. Auto-loads on menu open.
- **Audio:** Linear 0–100 → dB conversion. Bus auto-muted at value ≤ 0.
- **UI Animation:** Scale-in entrance (`TRANS_BACK`) + spring-pop buttons. Fade out 0.2s + `queue_free()`.

---

## 16. Missile System

- **Homing:** Auto-targets nearest enemy via `"enemy"`, `"boss"`, `"guardian"` group scan + EnemyContainer fallback.
- **Meteor Targeting:** `MeteorProjectile` is added to the `"enemy"` group at `_ready()`, making it a valid homing target for missiles.
- **Stats:** Speed 500 u/s, turn speed 5.0, damage 5 HP, lifetime 4.0s.
- **Pooling:** Managed by `PoolManager`; `_destroy()` returns to pool or `queue_free()`.

---

## 17. Enemy Ship Animation

- **Entrance Animation (`EnemyShip1`):** 25-frame spritesheet (`EnemyShip_1.png`), each frame 287×174 px, plays once at 8 FPS (`loop = false`).
- **Idle Animation (`EnemyShip1_Idle`):** Single frame from `EnemyShip_1_Idle.png` (147×174 px), `loop = true`. Auto-switched via `animation_finished` signal (`CONNECT_ONE_SHOT`).
- **HP Display:** Numeric HP label **permanently hidden** in `take_damage()`.
- **Hit Shader:** `hit_outline.gdshader` applied as material.
- **Script Compatibility:** `enemy.gd._find_sprite()` dynamically resolves `Sprite2D` (fast path) or `AnimatedSprite2D` (fallback).
- **Vanguard (Intro):** HP = 300. Entrance plays once, then idle loops at 1.8× speed for aggressive fire cadence.
