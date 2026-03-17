# Astral Burst – Game Documentation

**Version:** Godot 4.6 (Compatibility Renderer)
**Last Updated:** 2026-03-17
**Genre:** Vertical Scrolling Space Shooter (Shmup)
**Export Targets:** Web (HTML5), Android (ARM64), Desktop (Windows / macOS)

> **Astral Burst** is a high-octane Godot 4.x space shooter. Players pilot a starship through 11 distinct celestial stages, engaging enemy formations, bosses, and ambient meteor hazards, all while managing a power-up economy.

---

## 1. Core Gameplay Mechanics

### 1.1 Player Movement

| Platform | Method | Details |
| :--- | :--- | :--- |
| **Desktop** | WASD / Arrow Keys | Velocity-based movement with `move_and_slide`. Acceleration: 2500 u/s². Friction: 2000 u/s. Max speed: 400 u/s. |
| **Mobile** | Relative Touch Drag | Any touch drag point moves the ship relative to finger displacement. `TOUCH_DELTA_CLAMP` = 800 px/frame to prevent huge positional jumps. |

- **Tilt Effect:** Sprite rotates up to ±20° based on horizontal velocity: `lerp_angle(rotation, deg_to_rad(clamp(velocity.x / SPEED, -1.5, 1.5) * 20.0), delta * 10.0)`.
- **Screen Clamping:** Position strictly clamped to viewport bounds `(402×874)` with a 20-pixel margin on all sides.

### 1.2 Combat System

- **Default Fire Pattern:** Three parallel lasers (center + ±20 px offsets) auto-fired every `fire_rate` seconds (default: **0.22s**).
- **Laser Upgrade Fire Pattern:** Five parallel lasers (center + ±20 px, ±40 px offsets); fire interval reduced to `fire_rate × 0.4`.
- **Precision Accumulation:** Shoot cooldown uses delta accumulation (`_shoot_cooldown += interval`) to avoid frame-rate drift.
- **Laser Speed Multiplier:** Affected by `_laser_speed_mult`; default 1.0×, Laser Speed boost sets it to **2.5×**.
- **Fire Rate Scaling:** Each stage transition calls `upgrade_fire_rate()`, reducing `fire_rate` by **0.05s** down to a hard floor of **0.1s**.

### 1.3 Missile System

- **Unlock:** Missile Boost power-up grants **+2 charges** (capped at 2).
- **Firing:** Two missiles launch simultaneously from wing positions (`±45, 25` px from ship center).
- **Visual Indicator:** Wing-mounted Sprite2D icons appear on the ship while charges > 0.
- **Trigger:** `M Key` (Desktop) or dedicated HUD button / tap anywhere on the `MissileButton` rect (Mobile).
- **Pool Integration:** Missiles are retrieved from `PoolManager`; `reset_pool_state()` is called deferred after the node enters the tree.
- **Homing Behavior:** Missiles auto-target the nearest enemy via group scan (`"enemy"`, `"boss"`, `"guardian"` + `EnemyContainer` children). Turn speed: **5.0**. Damage per hit: **5 HP**. Lifetime: **4.0s**. Speed: **500 u/s**.

### 1.4 Health, Death & Game Over

- **HP System:** Player has `max_hp = 3` and `hp = 3`. Each hit reduces HP by 1 instead of instant death.
- **Damage Feedback:** Red sprite flash (0.2s) + scale punch (1.3× elastic) + 1s invincibility + camera shake.
- **Death (HP = 0):**
  1. `Engine.time_scale` → 0.05 (cinematic slow-motion flash).
  2. `DeathFlash` (ColorRect) fades from alpha 0.8 → 0 in 0.1s.
  3. `DeathBlur` (shader) ramps LOD from 0 → 2.0 in 0.2s.
  4. Camera shake: intensity 8.0, duration 0.2s.
  5. After 0.15s real-time: `Engine.time_scale` → 1.0.
- **Game Over (lives == 0):** All enemies / lasers purged; `GameOverScreen` shown after 1.5s; high score saved.
- **Dynamic AI Targeting:** Enemies poll `get_first_node_in_group("player")` each physics frame; if null, they fire straight down.

### 1.5 Shield System

- **Grant:** Activated by Shield Boost power-up.
- **Effect:** Next hit is absorbed; shield removed. Player gains **1.5s invincibility** after shield breaks.
- **Visual:** Uses `shield_animation.tscn` scene with `AnimatedSprite2D`. Activation plays `AnimatedPlayerShield` (13 frames, one-shot) with elastic scale pop (0.05 → 0.30). Transitions to `ShieldIdle` with breathing pulse (scale 0.27↔0.33), alpha shimmer (0.7↔0.95), and slow 8s rotation. Deactivation shrinks + fades out.

---

## 2. Scoring & Progression Rules

### 2.1 Win / Loss Criteria

- **Win Condition:** Endless score chaser. Oort Cloud (160,000+ pts) represents the current pinnacle.
- **Loss Condition:** Lives reach 0. `GameOverScreen` displays final score and all-time high score.
- **Persistence:** High score stored in `user://save.data` as a 32-bit integer (`FileAccess.store_32`).

### 2.2 Scoring Table

| Entity Type | Points | Notes |
| :--- | :--- | :--- |
| **Major Bosses** | 500+ | Triggers slow-motion (0.05 time-scale) + heavy camera shake (intensity 10.0). Drops **Combo Gift**. |
| **Guardians / Orbitals** | 100 | Escort units with HP = 3. |
| **Ships / Minions (enemy_ship)** | 50 (default) | Standard pooled formation ships. |
| **Coins** | 10 | Scored via `add_score(10)` when `is_coin` pickup is collected. 15% random drop chance from destroyed enemies. |
| **Meteors** | 0 | Hazards only; can be destroyed but award no score. |

### 2.3 Stage Progression & Boss Table

Score thresholds are checked every time `self.score` is set (via the `set` property hook → `check_stage_transition()`). Transitions use a 5-second `Tween`-based background fade before spawning the boss.

| # | Stage | Score Threshold | Gap | Boss Scene |
| :--- | :--- | :--- | :--- | :--- |
| 1 | **SPACE** | 0 pts (Start) | — | — |
| 2 | **MOON** | 5,000 pts | 5k | `moon_boss.tscn` |
| 3 | **MARS** | 12,000 pts | 7k | `mars_guardian.tscn` |
| 4 | **JUPITER** | 55,000 pts | 43k | `jupiter_boss.tscn` |
| 5 | **SATURN** | 98,000 pts | 43k | `saturn_boss.tscn` |
| 6 | **URANUS** | 141,000 pts | 43k | `uranus_boss.tscn` |
| 7 | **NEPTUNE** | 184,000 pts | 43k | `neptune_boss.tscn` |
| 8 | **SCATTERED DISC** | 227,000 pts | 43k | `scattered_boss.tscn` |
| 9 | **ICE PLANET** | 270,000 pts | 43k | `oort_boss.tscn` |

**Post-Boss Flow:** After a boss is killed (`points >= 500`), the game:
1. Drops a **Combo Gift** at the boss's location.
2. Resets `boss_spawned = false`.
3. Resets parallax speed to 600.
4. Calls `spawn_minions()` to resume wave combat.

---

## 3. Enemy & Formation Systems

### 3.1 Enemy Types (BaseEnemy)

`BaseEnemy` (`enemy.gd`) defines the following `Type` enum values:

| Type | Behaviour |
| :--- | :--- |
| `LINEAR` | Straight Y-axis descent; does not shoot. |
| `STATIONARY` | Flies in via `play_fly_in()` arc tween (Quintic/Out), then bobs vertically (2px, 3 Hz). Aims and shoots at player. |
| `SEEKER` | Tracks player with velocity lerp (`delta * 3.0`); rotates toward velocity angle. |
| `STRIKER` | Descends to a target Y, then mirrors player X with clamped lerp. |
| `ORBITAL` | Radius-based trigonometric movement around a moving pivot (handled in `moon_guardian_orbital.gd`, `mars_guardian_orbital.gd`, etc.). |
| `ELITE`, `INFINITY` | Extended variants used by boss-protection scripts. |

**Fly-In Animation:** `play_fly_in(target_pos, duration)` employs a **Bézier arc** (quadratic, computed with a random control point at 30% of path length). A `Line2D` ghost trail follows the ship and fades out (`modulate:a → 0`, 0.3s) via `_fade_trail()`. Landing uses a soft-scale bounce (`_base_scale × 0.9 → _base_scale`, TRANS_SINE, 0.4s).

**Hit Feedback:** Shared `ShaderMaterial` (`hit_outline.gdshader`) — `hit_strength` & `outline_width` pulse from 1.0 → 0.0 over 0.2s; sprite scales `_base_scale × 1.2 → _base_scale` (TRANS_QUAD, 0.05s + TRANS_SINE, 0.15s).

**Projectile Types:** Each enemy can emit `laser_shot` or `meteor_shot` signals (set by `projectile_type` export). Shoot interval: `ai_shoot_interval` (default: **1.5s**); randomised first-shot offset `randf_range(0.5, ai_shoot_interval)`.

**Spread Fan Shot (Mars+):** Formation enemies at Mars stage and beyond automatically receive the `use_spread_fan` meta flag. When set, non-ship enemies fire a **3-bullet fan** (center + ±15°) instead of a single aimed shot — inspired by 1945 Air Force's spread fan attack pattern. Ship enemies (AnimatedSprite2D) retain their dual-barrel pattern.

### 3.2 Structured Wave Formations (`WAVE_SEQUENCE`)

The game cycles through a deterministic **16-element** sequence, repeating infinitely. Wave gaps are **adaptive** — shrinking from 5s down to a 2s floor based on stage depth (`_get_wave_gap()`). After the intro Vanguard, the first wave spawns in **3 seconds**.

```
["V", "DIAMOND", "SQUAD", "X_PATTERN", "CIRCLE",
 "DOUBLE_V", "HEXAGON", "GRID", "WAVE", "CROSS",
 "SCATTER", "WALL", "PINCER", "DIAGONAL", "SPIRAL", "SQUAD"]
```

**Adaptive Wave Gap Formula:** `max(5.0 - stage_index × 0.4, 2.0)` — each stage shaves 0.4s off the inter-wave gap. At Saturn (index 4) the gap is 3.4s; by Ice Planet (index 8) it hits the 2.0s floor.

| Pattern | Description |
| :--- | :--- |
| **V** | 5-ship arrowhead, center-randomized. |
| **DOUBLE_V** | Two stacked V formations (6 ships total). |
| **SQUAD** | 3-ship staggered diagonal row. |
| **CROSS** | 5-ship plus-sign; stationary, HP 3 each. |
| **X_PATTERN** | 5-ship diagonal X; stationary, HP 3 each. |
| **CIRCLE** | 12 meteors in a ring (radius 120 px, center Y = -180). |
| **HEXAGON** | 6 stationary ships arranged in a hexagon (radius 140 px). |
| **GRID** | 3×3 grid of 9 stationary ships. |
| **WALL** | 5-ship horizontal wall at Y = 150. |
| **WAVE** | 10-meteor sinusoidal stream (`wave_amplitude=80, wave_frequency=3.0`). |
| **DIAGONAL** | 12-meteor sweeping diagonal rain from a random side. |
| **SPIRAL** | 15-meteor Archimedean spiral (angle step 0.5 rad, Y step 45 px). |
| **DIAMOND** | 4 meteors with `DiamondStrategy` movement. |
| **SCATTER** | 6 ships at randomized positions in the upper play field. |
| **PINCER** | Two groups of 5 ships converge from opposite screen edges. Center ship is the formation leader (tougher type). Edge warnings flash before entry. |

**Mixed Enemy Types:** Formations use `_get_formation_scene(is_leader)` to select enemy types per position. The center/leader ship of each formation gets a tougher type (e.g., `large_enemy_scene` at Mars, `diver_enemy_scene` at Saturn). Wing/follower positions receive randomized mixes of available types.

**Formation speed scaling:** `180.0 × (1.0 + stage_index × 0.12)` — scales linearly with stage depth.

**Post-Jupiter Boss (EnemyShip_3 Swarm):** After defeating EnemyShip_3 in Jupiter, all ship-based formations switch to tiny EnemyShip_3 units (scale **0.25×**, HP **6**) in roughly doubled counts (e.g., GRID 7×5=35, SCATTER 20, V 13, WALL 9×3=27). Spacing is tightened proportionally to fill the screen with dense swarms.

**Swarm Kill Satisfaction UX:**
- **Rapid-Kill Combo:** Kills within a 1.5s window build a combo counter (×3, ×5, ×10+). Camera shake escalates with combo; screen-edge flash at ×10+.
- **Score Popups:** Floating "+50" labels rise from each kill position with combo-tiered color (white → gold → orange → red-hot).
- **Mini-Explosions:** Tiny ships get 0.3× scale explosions (proportional to ship size).
- **Wave-Clear Celebration:** Gold screen flash + "WAVE CLEARED!" banner + 4-6 bonus coins on clearing a swarm wave.
- **HUD Combo Label:** Centered "×N!" pop-in display with TRANS_BACK animation, auto-fades after 1.0s.

### 3.3 Ambient Meteor Wave System

Meteors now spawn in **organized wave bursts** (1945-style) instead of scattered individual spawns. The `_run_meteor_wave()` function fires 3–5 patterns in rapid succession (0.4–0.8s apart), then sets a cooldown before the next wave.

- **Wave size:** 3–5 patterns per burst (alternating `_spawn_ambient_meteor()` and `_spawn_patterned_meteor_drop()`)
- **Burst interval:** 0.4–0.8s between patterns within a wave
- **Cooldown:** `max(randf(6.0, 10.0) - stage_index × 0.6, 3.0)` seconds — shorter at later stages
- **First wave:** 8 seconds after game start
- **Suppressed during:** boss fights, stage transitions, post-Jupiter

Spawns between waves only (not during boss fights or stage transitions).

11 randomized micro-patterns (pattern_type 0–10):

| # | Pattern | Description |
| :--- | :--- | :--- |
| 0 | **Single** | One meteor at a random X. |
| 1 | **Cluster** | 3 meteors within ±50 px of a center. |
| 2 | **Rain Stream** | 5 meteors stacked diagonally. |
| 3 | **Spread Line** | 4 evenly spaced meteors across the width. |
| 4 | **Arrowhead** | 5 meteors in a V shape. |
| 5 | **Full Row** | 5 meteors at a single Y, horizontal spacing 70 px. |
| 6 | **Diamond** | 4 meteors in a diamond arrangement. |
| 7 | **Zigzag** | 4 meteors alternating left/right offsets every 80 px. |
| 8 | **Sine Wave** | 6 meteors with `wave_amplitude=60, wave_frequency=2.0`, phase-offset per meteor. |
| 9 | **Ring** | 8 meteors in an 80-px radius circle. |
| 10 | **X Pattern** | ±2 range of meteors crossing both diagonals. |

### 3.4 Ambient Mini-Ship Patrols

Between waves, scaled-down (0.5×) enemy ships spawn every **8–15 seconds** to keep gameplay varied beyond just meteors.

- **Type:** `enemy_ship_scene` only — they **shoot lasers** at the player.
- **Scale:** 0.5× (half size of Vanguard, like its scouts/children).
- **HP:** 2 each.
- **6 Patterns:** Solo scout, pair patrol, diagonal flankers, top pair, staggered pair, lone sniper.
- **Ambient Flag:** Marked `is_ambient` so they don't block wave progression.

### 3.5 Guardian Escort Spawning

`spawn_guardian_escorts(target, count)` positions `count` ships in a semicircle arc (radius 80 px) around the target entity. Each escort ship: `Type.STATIONARY`, `hp = 3`, pinkish modulate (`Color(1.2, 0.8, 0.8, 1.0)`).

---

## 4. Power-Up System

### 4.1 BoostManager Lifecycle

| Event | Timer |
| :--- | :--- |
| Game start → first boost spawn | **10 seconds** |
| Boost collected by player | Spawn timer **paused** |
| Boost expires / falls off-screen | **15-second** cooldown before next drop |

- **Single Drop (normal):** 1 boost at a random X within the viewport.
- **Double Drop (boss/guardian active):** 2 boosts side-by-side; attempts to give different types for the second slot.
- **ComboGift:** Dropped exclusively by major bosses (`points ≥ 500`). Activates multiple effects simultaneously. Not part of the timed cycle.

### 4.2 Power-Up Types

| Power-Up | Color | Effect | Duration |
| :--- | :--- | :--- | :--- |
| **Laser Upgrade** | Blue `(0.2, 0.5, 1.0)` | 5-way spread fire; fire interval ×0.4; sprite modulate `Color(1.5, 1.5, 2.0)`. | 20 seconds |
| **Laser Speed** | Orange/Red `(1.0, 0.3, 0.1)` | Laser projectile velocity ×2.5 | 20 seconds |
| **Missile Boost** | Orange `(1.0, 0.5, 0.0)` | +2 missile charges (max 2). Wing icons appear. | Charge-based |
| **Shield** | Green `(0.2, 1.0, 0.2)` | Absorbs one hit. Grants 1.5s invincibility on break. Uses `shield_animation.tscn`. | Until hit |
| **Coin** | Gold `(1.0, 0.8, 0.0)` | +10 pts. 15% drop from any destroyed enemy; also obtainable as a timed drop. | Instant |
| **Combo Gift** | Golden `(1.0, 0.85, 0.2)` | Activates **all boosts** simultaneously: Shield (30s) + Laser Upgrade (30s) + Laser Speed (30s) + 2 Missiles + Full HP restore. 15% spawn chance when score ≥ 5000. Triggers an **impossible wave** (8s dense meteor storm). | 30 seconds |

**Stack Rule:** Active timed boosts of the same type **refresh** their timer (no double-stacking). New type → added independently.

**Visual:** Each power-up has an animated glow effect — a pulsating star sprite (alpha 0.2↔0.7) plus an expanding ring that resets. Color is determined by the boost type. Coins have a horizontal flip animation. Fall speed: **280 u/s** default.

---

## 5. Visual & Audio Systems

### 5.1 Start Menu Animations

- **Entrance:** Menu fades in (0.4s); Title pops in with `TRANS_BACK / EASE_OUT` scale from 0.5→1.0 (0.8s); buttons stagger-fade in with 0.1s delay increments.
- **Idle:** Title floats ±8 px vertically (`TRANS_SINE`, 2s loops); Play button "breathes" scale 1.04↔0.98 (`TRANS_SINE`, 1.2s loops).
- **Hover (Desktop):** Buttons scale to 1.15×, rotate +2°, modulate brightened. Hover SFX plays at pitch 1.5.
- **Countdown Sequence:** 3 → 2 → 1 → GO! Each number pops in with `TRANS_BACK / EASE_OUT` (scale 0.2→0.75) and fades out over 0.8s per step. Pre-warmed textures avoid first-use lag.

### 5.2 Camera Shake

`shake_camera(intensity, duration)` uses a `Tween.TRANS_QUAD / EASE_IN` tween to decay a random offset from `intensity → 0`, then resets `camera.offset = Vector2.ZERO`.

| Trigger | Intensity | Duration |
| :--- | :--- | :--- |
| Player death | 8.0 | 0.2s |
| Standard enemy kill | 2.0 | 0.1s |
| Boss kill | 10.0 | 0.5s |
| Countdown launch | 2.0 | 4.0s |

### 5.3 Death Debris Particles (1945-Style)

Every enemy kill spawns a brief `CPUParticles2D` burst alongside the existing explosion:
- **Particle count:** 3–8 (proportional to debris scale).
- **Lifetime:** 0.35s with gravity (400 u/s²).
- **Stage-coloured:** Warm orange/red near Space/Mars, golden near Jupiter, cool blue near Neptune/Ice Planet.
- **Scale:** 0.3× for post-Jupiter swarm kills, 1.0× for normal enemies.
- **Auto-cleanup:** `queue_free()` after 0.6s.

### 5.4 Edge Warning Indicators

A **red bar indicator** (6×60 px `ColorRect`) flashes at the left or right screen edge before enemies enter from the sides (used by the PINCER formation). Flash-in 0.15s → 0.5s hold → 0.3s fade-out. Z-index 200 (above all gameplay elements).

### 5.5 Death Effects

| Effect | Mechanic |
| :--- | :--- |
| **Time Dilation** | `Engine.time_scale = 0.05` for 0.15s real-time on player death; 0.05× on boss kill. |
| **DeathFlash** | `ColorRect` alpha 0.8 → 0 over 0.1s (`TRANS_LINEAR`). |
| **DeathBlur** | `simple_blur.gdshader` LOD parameter tweened 0 → 2.0 over 0.2s on death; 2.0 → 0 over 0.3s on respawn. |
| **Invincibility Flash** | Sprite toggles visibility every 0.08s for 3.0s post-respawn. |

### 5.4 Parallax & Background

- **ParallaxManager** (`parallax_manager.gd`): Controls `motion_offset.y` and planet layer rotation/depth based on `current_stage` and player X position.
- **Background Scrolling:** NebulaLayer (BG1) and StarLayer (BG2) use flip-stacked tiling (normal image + vertically-flipped copy at y=1748) for seamless gradient transitions.
- **Star Particles:** 25 CPUParticles2D near-stars (200–400 px/s, scale 0.2–0.5, white at 80% alpha) stream downward for visible flying-through-space effect.
- **Texture Filter:** Linear (`default_texture_filter=1` in `project.godot`) for smooth non-pixelated sprites.
- **Planet Layers:** 9 celestial bodies (Moon through Ice Planet) with individual rotation speeds and parallax depths.
- **Stage Transition:** Each planet slides in from a unique off-screen direction with a 5s SINE IN_OUT glide + 3s fade-in + slow rotation + idle bob after settling. Starts far off-screen (300–500px beyond viewport). Mars has a special cinematic: enters from top-left (-300, -400) to bottom-right with coin shower bonus round.

**Planet Entry Directions:**

| Planet | Entry Direction |
| :--- | :--- |
| Moon | Far above ↓ |
| Mars | Far top-left ↘ (cinematic) |
| Jupiter | Far top-right ↙ |
| Saturn | Far top-left ↘ |
| Uranus | Far bottom-right ↗ |
| Neptune | Far bottom-left ↗ |
| Scattered | Far top-right ↙ |
| Ice Planet | Far top-left ↘ |

### 5.5 Z-Index Layering

| Element | Z-Index |
| :--- | :--- |
| Background | -100 |
| Entities (enemies, player) | 0 |
| Lasers (LaserContainer) | 100 — set as absolute (`z_as_relative = false`) |
| Power-ups | 150 |
| UI | CanvasLayer (always on top) |

### 5.6 Audio Architecture

- **SoundManager:** Manages a pool of `AudioStreamPlayer` nodes for concurrent SFX. Max 8 concurrent voices.
- **MusicManager:** Loopable BGM tracks mapped to stages; cross-fade intensity controlled by `music_manager.set_intensity(float)` (0.0 = normal, 1.0 = boss tension).
- **SFX Categories:** Laser (−32 dB), Explosion (−22 dB), Hit (−18 dB), Game Over (dedicated player), UI / Hover.

---

## 6. Technical Configuration

### 6.1 Input & Controls

| Action | Desktop | Mobile |
| :--- | :--- | :--- |
| **Movement** | WASD / Arrow Keys | Relative drag (anywhere) |
| **Shoot** | Auto-fire | Auto-fire |
| **Missiles** | M Key | Tap MissileButton HUD icon |
| **Reset** | Shift + R | — |
| **Quit** | Escape | — |

### 6.2 Physics Layers & Groups

| Object | Layer | Mask | Notes |
| :--- | :--- | :--- | :--- |
| Player | 1 | 2, 4 | CharacterBody2D; collides with enemies & top border |
| Enemy | 2 | 1, 3 | Area2D; collides with player and player lasers |
| Laser | 3 | 2 | Area2D; collides with enemy layer only |
| Border (top) | 4 | 1 | StaticBody; restricts player vertical movement |

**Signal Groups:**
- `"player"` — Used by all enemy AI for dynamic re-targeting on respawn.
- `"enemy"` — Used on restart to get all enemies and `queue_free()` them.
- `"boss"` / `"guardian"` — Used by `BoostManager._is_boss_present()` to trigger double-drop logic.

### 6.3 Object Pooling

- **PoolManager** (`pool_manager.gd`): Runtime-instantiated in `game.gd._ready()`. Manages `laser.tscn`, `enemy_ship.tscn`, `meteor_projectile.tscn`, `explosion.tscn`, `explosion_boss.tscn`.
- **Warm-Up:** `_warm_up_resources_async()` pre-instantiates all poolable scenes on one physics frame each, then frees them — primes the GPU shader cache and avoids first-frame hitches.
- **Return to Pool:** `BaseEnemy.die()` calls `pool_manager.return_to_pool(self, scene_file_path)`. Each pooled node implements `reset_pool_state()` to reinitialize all state before re-use.
- **Direct Instantiation Prohibited:** Calling `.instantiate()` during active gameplay for pooled objects is a critical code violation.

### 6.4 Critical Code Rules

1. **Setter Enforcement:** Always use `self.score += N` and `self.lives -= 1` inside `game.gd` to trigger property setters and HUD updates.
2. **GameManager Authority:** All game-ending logic originates from `game.gd`. Nodes signal upward; `game.gd` acts.
3. **Signal Up, Call Down:** Children emit signals; parents call children's methods. Never reach up the tree from a child to modify parent state directly.
4. **PowerupContainer Placement:** Power-ups must be added as children of `PowerupContainer` (not the game root) to inherit the correct fall speed independent of parallax scaling.
5. **Laser Reset:** Player signals `laser_shot(scene, position, speed_mult, direction)`; `game.gd` retrieves from pool and calls `laser.reset(pos, speed_mult, dir)`.
6. **Deferred Collision Handling:** `_on_enemy_killed` uses `call_deferred("_apply_enemy_killed", ...)` to avoid "Can't change state while flushing queries" physics errors. All `add_child` calls for Area2D nodes inside signal callbacks (`_drop_bonus_coin_at`, `_on_intro_ship_destroyed`, `_on_mars_ship2_destroyed`) must use `.call_deferred()`.

### 6.5 Rendering & Performance

| Parameter | Value |
| :--- | :--- |
| Renderer | Compatibility (GLES3 / WebGL2) |
| Base Resolution | 402 × 874 (vertical) |
| Scaling Mode | `canvas_items` / Keep Width |
| Engine Version | Godot 4.6 stable |
| Simulation Sleep | `VisibilityNotifier2D.screen_exited` → `die()` / return to pool |
| CCD | Enabled on primary projectiles |

---

## 7. Game State Machine

```
START → COUNTDOWN → PLAYING ──────────────────────────────────▶ BOSS_FIGHT
			▲            │                                             │
			│            ▼                                             │
			│    [WAVE_GAP: 5s] ◀─── wave cleared                   │
			│            │                                             │
			│            ▼                                             ▼
			│     PLAYER_DEAD ──── lives > 0 ──▶ RESPAWN (0.8s) ──▶ PLAYING
			│            │
			│            └── lives == 0 ──▶ GAME_OVER ──▶ RESET ──▶ START
			│
			└─── (restart requested by player)
```

**Key Flags in `game.gd`:**

| Flag | Purpose |
| :--- | :--- |
| `game_started` | Enables wave / ambient meteor logic in `_process`. |
| `boss_spawned` | Suppresses new wave/ambient spawns during boss encounters. |
| `_is_transitioning` | Suppresses spawns during 5s celestial background Tween. |
| `_is_waiting_for_next_wave` | Active during the 5s inter-wave gap (3s after intro). |
| `_wave_active` | True while a formation is on-screen; cleared when `_total_enemy_count == 0`. |

**Pause Blur:** Toggling pause reuses the `DeathBlur` shader (`simple_blur.gdshader`). LOD tweens 0 → 1.5 on pause, 1.5 → 0 on unpause (both 0.2s, `TWEEN_PAUSE_PROCESS`).

---

## 8. Project Structure

```
res://
├── asset/
│   ├── Backgrounds/         # Parallax background layers
│   ├── Bonus/               # Boost collect / coin collect SFX (OGG)
│   ├── PNG/
│   │   ├── Boost/           # Power-up & missile sprites
│   │   ├── Countdown/       # 3, 2, 1, GO! countdown images
│   │   ├── Effects/         # Shield, glow, VFX sprites
│   │   ├── Enemies/         # Enemy spritesheets (EnemyShip_1, Alien_2, BigBoss, etc.)
│   │   ├── EnemyShip/       # Standalone enemy ship PNGs
│   │   └── Lives/           # Life.png / Die.png heart sprites
│   ├── Spritesheet/         # Global spritesheet (sheet.png + sheet.xml)
│   ├── UI/                  # HUD / menu UI assets
│   └── Vector/              # Vector art sources
├── scene/
│   ├── loading_scene.tscn   # Threaded loader → game.tscn
│   ├── game.tscn            # Root scene (230 KB – fully authored tree)
│   ├── player.tscn
│   ├── enemy_ship.tscn      # Pooled animated enemy (AnimatedEnemyShip_1)
│   ├── enemy.tscn / enemy_1.tscn / enemy_2.tscn / diver_enemy.tscn / large_enemy.tscn
│   ├── [boss].tscn          # moon, mars_guardian, meteor, jupiter, saturn, uranus, neptune, scattered, meteor_2, oort
│   ├── [guardian].tscn      # moon_guardian, earth_guardian, guardian_red + orbital variants
│   ├── boss_protector.tscn  # Boss shield unit
│   ├── laser.tscn / enemy_laser.tscn / missile.tscn / meteor_projectile.tscn
│   ├── explosion.tscn / explosion_boss.tscn / explode_animate.tscn
│   ├── [boost].tscn         # laser_upgrade, laser_boost, laser_speed, missile_boost, shield_boost, coin_boost, combo_gift
│   ├── hud.tscn / start_menu.tscn / game_over_screen.tscn / settings_menu.tscn
│   └── coin_animation.tscn
├── script/
│   ├── game.gd              # Root authority (992 lines)
│   ├── player.gd            # Player controller (276 lines)
│   ├── enemy.gd             # BaseEnemy class (294 lines)
│   ├── boost_manager.gd     # Power-up cycle authority (118 lines)
│   ├── power_up.gd          # Unified power-up behavior
│   ├── fleet_controller.gd  # Ordered fleet movement
│   ├── [movement_strategy].gd  # Strategy pattern: simple, dive, orbit, ring, spiral, diamond, grid, pincer, wall_trap, cross_sweep, formation_break_dive
│   ├── boss_behavior.gd / boss_behavior_2.gd / boss_protector.gd
│   ├── guardian_static.gd / red_guardian.gd / moon_enemy.gd / moon_guardian.gd
│   ├── laser.gd / enemy_laser.gd / missile.gd / meteor_projectile.gd
│   ├── explosion.gd / explode_animate.gd
│   ├── pool_manager.gd / sound_manager.gd / music_manager.gd
│   ├── parallax_manager.gd / parallax_layer.gd
│   ├── hud.gd / start_menu.gd / game_over_screen.gd / settings_menu.gd
│   ├── ui_constants.gd      # Shared mobile-first design tokens
│   ├── loading_scene.gd     # Threaded resource loader
│   ├── score.gd
│   ├── hit_outline.gdshader / planet_glow.gdshader / simple_blur.gdshader / start_menu.gdshader
│   └── *.gd.uid             # Godot UID reference files
└── project.godot
```

---

## 9. Loading Scene

- **Entry Point:** `loading_scene.tscn` is the main scene (`project.godot → run/main_scene`).
- **Cover Image:** `AstralBurstCoverPage.png` displayed as a fullscreen `TextureRect` (stretch mode: keep aspect centered).
- **Circular Spinner:** Drawn procedurally via `Control._draw()` override at the bottom-center of the screen:
  - **Outer track ring** (dim blue, `Color(0.08, 0.28, 0.55, 0.35)`).
  - **Cyan progress arc** fills from 18% → 100% as loading progresses, rotates continuously at 1.6 rad/s.
  - **8 red trailing dots** (thruster exhaust style, fading trail).
  - **6 white pulsing spark dots** (lightning style).
  - **Pulsing cyan center glow** that brightens with load progress.
- **Minimum Display Time:** 2.8 seconds — ensures the cover is always visible even on fast loads.
- **Threaded Loading:** `ResourceLoader.load_threaded_request()` loads `game.tscn` in background.
- **Completion:** On `THREAD_LOAD_LOADED`, calls `change_scene_to_packed()`. On failure, logs error and halts.
- **Boot Splash:** `project.godot` configures `AstralBurstCoverPage.png` as the engine boot splash image with `show_progress_bar=false` (hides default blue bar), `fullsize=true`, and `minimum_display_time=0`.

---

## 10. Settings Menu

- **Access:** Settings gear icon on HUD (in-game) or Settings button on Start Menu.
- **Controls:**
  - **Sound Slider (0–100):** Adjusts `SFX` audio bus volume (linear → dB). Live `%` label displays current value.
  - **Music Slider (0–100):** Adjusts `Music` bus (falls back to `Master` if Music bus doesn't exist). Live `%` label.
  - **Graphics Button (tap-to-cycle):** Uses the `Graphics.png` TextureButton. Each tap cycles **Low → Medium → High → Low**. Label below shows current preset and `[ tap to change ]` hint.
- **Graphics Presets:**

  | Preset | Glow/Bloom | MSAA | FPS Cap |
  | :--- | :--- | :--- | :--- |
  | **Low** | Off | Disabled | 30 |
  | **Medium** | Enabled (intensity 0.6) | 2× | 60 |
  | **High** | Enabled (intensity 1.2) | 4× | Uncapped |

  - Glow is applied by finding `WorldEnvironment` in the scene tree and toggling `glow_enabled`, `glow_intensity`, and `glow_bloom`.
- **Persistent Save:** All settings saved to `user://settings.cfg` via `ConfigFile` when Save is pressed. Settings auto-load on menu open.
- **Audio Muting:** Bus auto-muted when slider value ≤ 0.
- **UI Animation:** Scale-in entrance (0.92→1.0 with `TRANS_BACK`) + alpha fade (0→1.0). Spring-pop animation on buttons with brightness flash. Fade out 0.2s + `queue_free()` on close.

---

## 11. Game Over Screen

- **Entrance:** Panel scales 0.8 → 1.0 (`TRANS_BACK / EASE_OUT`, 0.5s) with alpha fade 0 → 1.0 (0.3s).
- **Score Counter:** Final score counts up from 0 via `tween_method` over 1.2s (`TRANS_CUBIC / EASE_OUT`).
- **Smirk Face:** Idle breathing animation (scale 1.05 ↔ 0.95, `TRANS_SINE`, 1.0s loops).
- **Play Again Pulse:** Button scales 1.06 ↔ 1.0 with blue-tinted modulate shift (0.8s, `TRANS_SINE`, loops).
- **Touch Feedback:** Button-down shrinks to 0.9×, button-up returns to 1.0×.
- **Restart Flow:** Panel scales out to 1.1× + fades to 0 in 0.2s, then emits `restart` signal.

---

## 11a. How To Play Screen

- **Access:** "?" circle button at the bottom-right corner of the Start Menu. Built procedurally in `start_menu.gd → _create_help_button()`.
- **Visual:** Semi-transparent dark panel (`Color(0.04, 0.04, 0.12, 0.95)`) with accent border, centered overlay with dim background.
- **Content Sections:** Movement, Shooting, Missiles, Power‑ups, Bosses, Pause — each with header + description.
- **Close:** "GOT IT!" button at bottom. Fade-out animation (0.2s) + `queue_free()`.
- **Entrance Animation:** Scale 0.92→1.0 (`TRANS_BACK`) + alpha fade 0→1.0 (0.3s), matching settings menu pattern.
- **"?" Button Pulse:** Subtle alpha pulse (1.0↔0.6, `TRANS_SINE`, 1.5s loops). Hidden during countdown transition.
- **Scene:** `how_to_play.tscn` + `how_to_play.gd` (procedural — all UI built in `_ready()`).

---

## 12. UIConstants (Mobile-First Design Tokens)

`ui_constants.gd` (`class_name UIConstants`) provides shared constants for cross-platform UI sizing:

| Category | Token | Value |
| :--- | :--- | :--- |
| Touch Targets | `TOUCH_TARGET_MIN` | 52 px |
| | `BUTTON_MIN_HEIGHT` | 64 px |
| Typography | `FONT_SIZE_SCORE` | 18 px |
| | `FONT_SIZE_TITLE` | 28 px |
| | `FONT_SIZE_LABEL` / `_SMALL` | 16 / 14 px |
| Spacing | `SPACING_XS` → `SPACING_XL` | 4, 8, 12, 16, 24 px |
| | `EDGE_MARGIN` | 12 px |
| Colors | `BG_DARK` | `(0.06, 0.06, 0.1, 0.92)` |
| | `ACCENT` | `(0.35, 0.65, 1.0, 1.0)` |

`get_safe_margin()` returns 16 px on iOS/Android, 12 px on desktop. Used by HUD, Start Menu, and Game Over Screen to offset UI elements away from notch/safe areas.

---

## 13. Enemy Ship Animation System

- **Scene:** `enemy_ship.tscn` uses an `AnimatedSprite2D` node (`AnimatedEnemyShip_1`) driven by a 25-frame spritesheet (`EnemyShip_1.png`).
- **Frame Slicing:** 25 `AtlasTexture` sub-resources, each 287×174 px, sequentially extracted from a horizontal strip.
- **Entrance Animation:** `"EnemyShip1"` — 25 frames at **8 FPS**, `loop = false`. Plays once on spawn.
- **Idle Animation:** `"EnemyShip1_Idle"` — single frame from `EnemyShip_1_Idle.png` (147×174 px), `loop = true`. Switched to automatically via `animation_finished` signal (`CONNECT_ONE_SHOT`) after entrance completes.
- **HP Display:** Numeric HP label on enemies is **permanently hidden** (`hp_label.visible = false` in `take_damage()`).
- **Hit Shader:** `hit_outline.gdshader` applied as material; `enemy.gd` resolves the sprite via `_find_sprite()` which supports both `Sprite2D` and `AnimatedSprite2D` children.
- **Compatibility:** All other enemy scenes retain `Sprite2D` nodes; the dynamic finder checks for `Sprite2D` first (fast path) then falls back to the first `AnimatedSprite2D` child.
- **Vanguard (Intro Ship):** Spawned during intro sequence with HP = 200 (requires 4× more hits). Uses the entrance → idle animation switch. `game.gd` plays `"EnemyShip1"`, connects `animation_finished` to switch to `"EnemyShip1_Idle"`.
- **Victory Celebration:** On Vanguard death: gold screen flash (`Color(1.0, 0.85, 0.2)`) + camera shake (intensity 4.0, 0.5s) + 8-coin shower from death position + random power-up drop (laser/missile/shield/speed).

## 14. Meteor Projectile

- **Collision Radius:** 22 px (`CircleShape2D`) — covers the visual area of scaled meteor sprites.
- **Stage-Specific Textures:** Red family (Space/Moon/Mars), Yellow (Jupiter–Uranus), Silver (Neptune–Ice Planet). Selected via `_get_stage_meteor_texture()` in `game.gd`.
- **Sprite Scale:** 0.25× base, randomized at spawn (0.6–1.4×).

## 15. Intro Meteor Intensity

- **Score-Driven Escalation:** The Earth-to-Moon intro meteor phase now intensifies as the player's score rises:

  | Score Range | Spawn Interval | Double-Burst Chance |
  | :--- | :--- | :--- |
  | 0 – 1,500 | 1.2 – 1.8s | 0% |
  | 1,500 – 2,500 | Accelerating to 0.7s | Growing to ~30% |
  | 2,500 – 4,000 | 0.5 – 0.7s | Up to 45% |
  | 4,000+ (coin teaser zone) | Sparse | Sparse |

- **Double-Burst Mechanic:** At higher scores, a second pattern can spawn simultaneously for maximum chaos.

## 15. Player HP Bar

- **Visual:** Green horizontal bar at the **bottom-center** of the screen (created procedurally in `hud.gd`).
- **Show:** `show_player_hp_bar(max_lives)` called on game start.
- **Update:** `update_player_hp_bar(current_lives)` called in `lives` setter.
- **Hearts Hidden:** Traditional heart icons (`LivesContainer` + `LivesBG`) are permanently hidden.
