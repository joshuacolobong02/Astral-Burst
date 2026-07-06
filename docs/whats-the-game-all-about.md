# 🎮 Astral Burst

> *Pilot a lone starship through 11 celestial stages, blasting through enemy formations and colossal bosses in a relentless vertical-scrolling space shooter.*

---

## Overview

| Detail              | Value                                         |
| ------------------- | --------------------------------------------- |
| **Genre**           | Vertical Scrolling Space Shooter (Shmup)      |
| **Platform(s)**     | Web (HTML5), Android (ARM64), Desktop (Windows / macOS) |
| **Players**         | Single-player                                 |
| **Target Audience** | Casual to Hardcore, Ages 10+                  |
| **Art Style**       | 2D Sprite-based with bloom and glow effects   |
| **Perspective**     | Top-down vertical scrolling                   |
| **Engine**          | Godot 4.6 (Compatibility Renderer)            |

---

## The Hook

Your ship auto-fires — your job is to *survive*. Weave through 16 distinct enemy wave formations, dodge organized meteor bursts, and face off against massive celestial bosses as you climb from Earth orbit all the way to the frozen edge of the Oort Cloud. Every stage transition transforms the battlefield with new backgrounds, tougher enemies, and escalating chaos that keeps your heart pounding.

---

## Story / Setting

### World

The game takes place across the solar system and beyond. Starting from low Earth orbit, the player's starship pushes deeper into space — past the Moon, Mars, the gas giants, and out to the scattered disc and ice planets at the edge of known space. Each celestial region brings its own parallax backdrop, unique planet entry animations, and stage-colored meteor hazards. The universe is hostile, beautiful, and constantly trying to kill you.

### Characters

| Character              | Role           | Description                                                                 |
| ---------------------- | -------------- | --------------------------------------------------------------------------- |
| **The Pilot**          | Protagonist    | An unnamed starship pilot pushing through increasingly dangerous space.      |
| **The Vanguard**       | Intro Boss     | A heavily-armored enemy mothership (HP 200) that serves as the first test.  |
| **Celestial Bosses**   | Stage Bosses   | Unique boss entities guarding each planetary threshold — Moon Boss, Mars Guardian, Jupiter Boss, Saturn Boss, and beyond. |
| **Guardian Escorts**   | Elite Enemies  | Shield-like orbital units that protect bosses and fire spread-fan attacks.   |

### Narrative Arc (if applicable)

Astral Burst is a score-chasing arcade experience rather than a story-driven game. The implicit narrative is one of relentless forward momentum — the pilot pushes ever deeper into uncharted space, each celestial milestone a new frontier conquered.

1. **Act 1 — Launch:** Survive the Vanguard encounter and the early meteor gauntlet from Earth to Moon.
2. **Act 2 — Escalation:** Enemy formations grow denser and more complex. Bosses deploy guardian escorts and spread-fan attacks. Post-Jupiter, swarms of tiny EnemyShip_3 units flood the screen in doubled counts.
3. **Act 3 — Endurance:** The final stages (Neptune → Scattered Disc → Ice Planet) push wave gaps to their 2-second floor. Survival *is* the victory.

---

## Core Fantasy

*Feel the addictive rush of threading a needle through walls of bullets and meteors, then unloading devastating Combo Gift power-ups that turn you into an unstoppable force — if only for 30 glorious seconds.*

---

## Core Pillars

| #  | Pillar                      | Description                                                                      |
| -- | --------------------------- | -------------------------------------------------------------------------------- |
| 1  | **Relentless Action**       | There is never a dull moment — waves, meteors, mini-patrols, and bosses keep the screen alive. |
| 2  | **Score Chasing**           | Every enemy, every combo, every close call feeds into a score that pushes you to one-more-run. |
| 3  | **Satisfying Destruction**  | Kills feel great — debris particles, camera shake, combo counters, and score popups reward every shot. |
| 4  | **Escalating Challenge**    | The game gets harder organically — faster waves, denser swarms, tougher bosses, shorter gaps. |
| 5  | **Accessibility**           | Auto-fire and simple movement (WASD or touch drag) mean anyone can jump in immediately. |

---

## Key Features

- **11 Celestial Stages** — Each with unique parallax backgrounds, planet entry cinematics, and stage-colored meteors (red → yellow → silver).
- **16 Wave Formations** — V, Diamond, Hexagon, Pincer, Spiral, and more rotate in a deterministic sequence with adaptive timing.
- **Combo Kill System** — Chain kills within 1.5 seconds to build multipliers (×3 → ×5 → ×10+) with escalating camera shake and color-tiered score popups.
- **6 Power-Up Types** — Laser Upgrade, Laser Speed, Missiles, Shield, Coins, and the devastating Combo Gift that activates everything at once.
- **Homing Missiles** — Lock-on missiles that auto-target the nearest enemy, adding a strategic layer to the power-up economy.
- **Boss Encounters** — 8 unique boss fights with guardian escorts, orbital protectors, and spread-fan attack patterns.
- **Post-Jupiter Swarm Mode** — After defeating the Jupiter boss, formations switch to dense swarms of tiny ships in doubled counts, completely transforming the gameplay feel.
- **Object Pooling & Threaded Loading** — Silky-smooth performance with pre-warmed shader caches, pooled projectiles, and a threaded loading screen.

---

## What Makes It Different

| Inspiration / Competitor | What We Take                | What We Do Differently                                    |
| ------------------------ | --------------------------- | --------------------------------------------------------- |
| **1945 Air Force**       | Organized meteor waves, spread-fan attacks, death debris | Solar system progression with unique planet cinematics     |
| **Galaga**               | Classic wave-based shmup loop | 16 distinct formation patterns instead of repetitive rows  |
| **Gradius**              | Power-up economy, escalating difficulty | Combo Gift mechanic that temporarily grants *all* power-ups |

---

## Tone & Aesthetic

| Aspect          | Description                                                              |
| --------------- | ------------------------------------------------------------------------ |
| **Visual Tone** | Vibrant deep-space glow — bloom-lit projectiles, pulsing power-ups, cinematic slow-motion death effects |
| **Audio Tone**  | Layered SFX with stage-reactive music intensity (normal → boss tension)  |
| **Writing Tone**| Minimal — the action speaks. UI text is punchy and direct ("GO!", "WAVE CLEARED!") |
| **UI Feel**     | Mobile-first minimalist HUD with HP bar, score pop animations, and combo counter |

---

## Target Experience Length

| Metric               | Estimate                                          |
| -------------------- | ------------------------------------------------- |
| **Main Path**        | 20–40 minutes per run (reaching Ice Planet)       |
| **Completionist**    | Endless — score chasing with no upper cap         |
| **Average Session**  | 5–15 minutes                                      |
| **Replayability**    | High — randomized enemy mixes, score competition, and the drive to reach deeper stages |

---

## Monetization Model (if applicable)

| Model              | Details                        |
| ------------------ | ------------------------------ |
| **Price Point**    | Free (Web) / Free (Android)    |
| **In-App Purchases** | None                        |
| **DLC / Expansions** | None currently planned       |
| **Ads**            | No                             |

---

## Success Metrics

- **Retention:** Players consistently attempt "one more run" — measured by average sessions per user.
- **Progression:** Players regularly reach mid-game stages (Jupiter+) — measured by high score distribution.
- **Community:** Positive reception and organic sharing of high scores.
- **Personal:** Ship a polished, feature-complete vertical shmup that feels great to play.

---

## Open Questions

- [ ] Should additional stages beyond Ice Planet (Oort Cloud) be added for endgame variety?
- [ ] Would a local leaderboard or online score submission enhance replayability?
- [ ] Are there plans for additional ship types or selectable loadouts?

---

> **Template Version:** 1.0
> **Last Updated:** 2026-06-01
> **Author(s):** Joshua Colobong
