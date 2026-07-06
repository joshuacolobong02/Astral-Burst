# Astral Burst — Issue Log

## New

_No new issues._

## Resolve (Latest)

- **#048** — Broken preload: `meteor_boss_2.tscn` deleted but `game.gd` still preloaded it (parse-time crash). Removed dead-code preload
- **#049** — God mode regression: `player.gd` had `god_mode = true` default, making player invincible. Set to `false`
- **#050** — Node not found: `EngineExhaust` removed from `player.tscn` but `@onready` reference remained. Changed to `get_node_or_null()`
- **#051** — [FEATURE] EnemyShip_4: new enemy ship for Saturn stage. Custom cinematic with bonus round + dramatic entrance (hp=400, dual-laser shooting boss). Formations use Ship_4 at Saturn+
- **#052** — EnemyShip_3 formations: changed from DIVER (all dive at player simultaneously, hp=6) to STATIONARY (stay in pattern, face player, hp=3)

## Retest (1945-Inspired Enhancements)

- **#038** — Adaptive wave gaps: 5s→2s floor, shrinking per stage via `_get_wave_gap()`
- **#039** — Mixed enemy types per formation: `_get_formation_scene(is_leader)` gives tougher center enemies
- **#040** — PINCER formation: 2×5 ships converge from screen edges with edge warning indicators
- **#041** — Spread fan shot: 3-bullet fan (center ± 15°) for non-ship enemies at Mars+
- **#042** — Death debris particles: stage-coloured CPUParticles2D burst on every enemy kill
- **#043** — Edge warning indicators: red bar flash at screen edge before side-entering enemies
- **#044** — Meteor wave system: 3-5 patterns in rapid bursts (0.4-0.8s apart), cooldown scales with stage
- **#045** — Critical HP visuals: pulsing red tint + smoke particles when enemy HP < 20%
- **#046** — Removed blanket spread fan from `_spawn_ship()` — was causing all formation enemies to fire triple lasers
- **#047** — Fixed post-Jupiter 2+2 cycle: meteors now spawn properly during meteor-wave phase via `_is_ship3_meteor_phase()` helper

---

## Retest

- **#027** — Shield: No blinking, cyan circle, centered on ship
- **#028** — Bonus round: No enemies spawn, player shooting locked, coins only
- **#029** — Missile auto-aim: Target survives pool reset via `_pre_assigned_target`
- **#030** — Enemy death: Quick fade-out (0.15s), no spin — explosion handled by game.gd
- **#031** — Enemy shooting recoil: White flash + scale punch on fire
- **#032** — EnemyShip_3 boss: STATIONARY/idle after Jupiter bonus round
- **#033** — Post-Jupiter formations: DIVER type with Space Shooter-style swooping entrance
- **#034** — Formation entrance: 0.15s stagger, 1.5s flight, alternating left/right, wide Bezier curves
- **#035** — Formation hold: 5-8s before dive attacks begin
- **#036** — Boost pause: No boosts after Jupiter boss defeat, resume at Saturn
- **#037** — HUD: Shield icon, boost timers, missile counter shown in-game

---

## Resolve

- **#001** — HP bar init hard-codes `3`. Uses `lives` var now
- **#002** — Thrusters emit while player is dead. Stop/restart in `die()`/`respawn()`
- **#003** — Pooled explosion keeps 3× scale. Reset in `reset_pool_state()`
- **#004** — Hits don't update HP bar. Acceptable with `max_hp=1`
- **#005** — God mode left ON. Set `god_mode = false`
- **#006** — Planet exit/entry overlap. Added 0.5s delay
- **#007** — Meteor debris temp nodes. Reduced to 4 particles
- **#008** — Meteor shake spam. Added 0.3s cooldown
- **#009** — Docs reference removed features. Updated section 3.1
- **#010** — Planet bob tweens conflict with exit. Tracked via `_planet_tweens`, killed on exit
- **#011** — Planet rotation tweens leak. Tracked and killed on exit/restart
- **#012** — Moon has no exit when Mars enters. Added `_exit_previous_planet(MOON, MARS)` in Mars cinematic
- **#013** — Mars/Jupiter skip exit call. Added explicit exit calls in both cinematics
- **#014** — EnemyShip_3 laser uses Ship_2 handler. Removed — Ship_3 is idle only
- **#015** — 1s transition delay too long. Reduced to 0.5s
- **#016** — EnemyShip_3 shoots. Set `ai_shoot_interval=9999`, removed laser signal
- **#017** — Shield indicator. Added 🛡 SHIELD label in HUD status container
- **#018** — Boost duration display. Added countdown timers (⚡ LASER, 🔫 POWER, 🚀 MISSILE) with remaining seconds
- **#019** — Missile charge visibility. Added 💣 ×N counter in HUD status container
- **#020** — BONUS ROUND banner. Added `show_bonus_round_banner()` with gold pulse
- **#021** — WARNING banner. User declined — kept existing `flash_warning()` only
- **#022** — Score/HP bar overlap. Moved enemy HP bar offset from 52→42px
- **#023** — Shooting lock feedback. Added `show_shooting_locked()` at bonus rounds + boss entrances
- **#024** — DIVER enemies too small. Scale 0.25→0.35
- **#025** — DIVER z-index vs planets. No clip — planets on ParallaxLayer behind enemies
- **#026** — `_clear_enemies_for_bonus()` coverage. Added FleetController child cleanup

---

## Re-Open

_No re-opened issues._
