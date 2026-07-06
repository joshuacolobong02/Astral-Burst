# 🕹️ How to Play — Astral Burst

> *Pilot your starship through waves of enemies and meteor hazards, rack up combos, collect power-ups, and push deeper into space — one celestial stage at a time.*

---

## Quick Start

*Get playing in under a minute.*

1. **Launch the game** — From the Start Menu, press the **Play** button.
2. **Survive the countdown** — A 3-2-1-GO! sequence kicks off the action.
3. **Move to dodge** — Use **WASD / Arrow Keys** (Desktop) or **drag anywhere on screen** (Mobile) to navigate your ship.
4. **Let your guns do the work** — Your ship auto-fires lasers. Focus on positioning and dodging.
5. **Collect power-ups** — Grab the glowing pickups that fall from above to boost your firepower, gain shields, or earn missiles.
6. **Defeat bosses to advance** — Each celestial stage ends with a boss fight. Kill the boss to move to the next region of space.

> **Your goal:** Score as many points as possible by destroying enemies and bosses across 11 celestial stages — from Earth orbit all the way to the Ice Planet.

---

## Controls

### Desktop

| Action            | Input                          |
| ----------------- | ------------------------------ |
| Move              | WASD / Arrow Keys              |
| Shoot             | Automatic (always firing)      |
| Fire Missiles     | M Key                          |
| Reset Scene       | Shift + R                      |
| Quit              | Escape                         |

### Mobile

| Action            | Input                          |
| ----------------- | ------------------------------ |
| Move              | Touch and drag anywhere         |
| Shoot             | Automatic (always firing)      |
| Fire Missiles     | Tap the Missile HUD button     |

> **Note:** Movement on mobile is **relative drag** — your ship moves relative to your finger's displacement, not directly under your finger. This means you can touch anywhere on the screen to start dragging.

---

## Core Gameplay Loop

```
┌─────────────┐
│  SURVIVE    │ ← Dodge meteors & enemy fire, stay alive
└──────┬──────┘
       ▼
┌─────────────┐
│  DESTROY    │ ← Wipe out enemy wave formations for points
└──────┬──────┘
       ▼
┌─────────────┐
│  COLLECT    │ ← Grab power-ups, coins, and Combo Gifts
└──────┬──────┘
       ▼
┌─────────────┐
│  ADVANCE    │ ← Hit score thresholds to reach new stages & fight bosses
└──────┬──────┘
       ▼
       └──────→ (Return to SURVIVE with faster waves & tougher enemies)
```

### What Keeps You Coming Back

Every run is a push to beat your high score. Stages get progressively harder — wave gaps shrink, enemy formations grow denser, and post-Jupiter the screen floods with swarms of tiny ships. The Combo Gift power-up offers moments of incredible power, and the combo kill system rewards aggressive play with escalating score multipliers and satisfying visual feedback.

---

## Game Modes

| Mode                  | Description                                               |
| --------------------- | --------------------------------------------------------- |
| **Endless Arcade**    | The primary experience — a single continuous run through 11 stages with escalating difficulty. No end point; your high score is the goal. |

> Astral Burst is a **single-player** experience.

> **Difficulty** scales automatically based on stage progression — wave gaps shrink from 5 seconds down to 2 seconds, enemy formations speed up, and new enemy types are introduced at each stage.

---

## Objectives & Win Conditions

### Primary Objective

Astral Burst is an **endless score chaser**. There is no final "win" screen — the Ice Planet stage (270,000+ pts) represents the current pinnacle, but the game continues beyond it. Your goal is to push your score as high as possible before all lives are lost.

### Optional Objectives

- Reach the Ice Planet stage (270,000+ pts) — the deepest stage in the game.
- Build a ×10+ kill combo for the maximum visual feedback and score multiplier.
- Collect every Combo Gift dropped by bosses to experience full power-up activation.
- Beat your personal high score (saved locally between sessions).

---

## Scoring

### How You Earn Points

You earn points by destroying enemies and collecting coins. Different enemies are worth different amounts:

| Enemy Type           | Points |
| -------------------- | ------ |
| Major Bosses         | 500+   |
| Guardians / Orbitals | 100    |
| Ships / Minions      | 50     |
| Coins                | 10     |
| Meteors              | 0      |

### Bonuses & Multipliers

- **Rapid-Kill Combo:** Destroying enemies within a **1.5-second** window builds a combo counter (×3 → ×5 → ×10+). Higher combos trigger escalating camera shake, color-tiered score popups (white → gold → orange → red-hot), and screen-edge flashes at ×10+.
- **Wave-Clear Bonus:** Clearing an entire wave spawns a gold screen flash, a "WAVE CLEARED!" banner, and 4–6 bonus coins.
- **Combo Gift:** Dropped by major bosses, this golden power-up activates **all boosts simultaneously** (Shield + Laser Upgrade + Laser Speed + 2 Missiles + Full HP restore) for 30 seconds.

### Penalties (if any)

There are no direct score penalties. However, dying wastes time and resets your combo counter, reducing your scoring efficiency.

### Ranks (if applicable)

There is no ranking system. Your final score is compared against your personal **all-time high score**, which is saved locally between sessions.

---

## Game Over

### When the Game Ends

- Your **HP reaches zero** with **no remaining lives**.

### What Happens Next

A **Game Over screen** appears with your final score displayed via a dramatic count-up animation. Your all-time high score is shown for comparison. From here, you can:

- **Play Again** — Restart from the beginning with a new run.
- **Return to Main Menu** — Go back to the Start Menu.

### What You Keep and Lose

- **Kept:** Your all-time **high score** is saved permanently to local storage (`user://save.data`).
- **Lost:** Everything else — score, lives, power-ups, stage progress, and combo counters all reset on a new run.

---

## Tips & Strategies

### Getting Started

1. **Don't chase enemies — let them come to you.** Your ship auto-fires, so positioning is everything. Stay in the lower half of the screen where you have more reaction time.
2. **Grab every Shield power-up (green glow).** It absorbs one hit for free and grants 1.5 seconds of invincibility when it breaks — that's your safety net.
3. **Watch for the pulsing glow.** Power-ups have high-visibility animated glows and render above everything else. Don't miss them.

### Going Deeper

1. **Chain kills for combos.** Killing enemies within 1.5 seconds of each other builds your combo counter. Position yourself to sweep through formations quickly rather than picking off stragglers.
2. **Save missiles for bosses.** Missile charges are rare (max 2). The homing behavior is most valuable against tough boss targets rather than regular waves.
3. **Learn the wave sequence.** Formations rotate in a fixed 16-pattern cycle (V → Diamond → Squad → ...). Knowing what's coming lets you pre-position.

### Mastery

1. **Combo Gift timing is critical.** When you kill a boss and the Combo Gift drops, grab it immediately — the 30-second all-boost window is your highest scoring opportunity. An **impossible wave** (8s dense meteor storm) spawns alongside it — survive that for massive combo potential.
2. **Post-Jupiter swarm waves are score goldmines.** The tiny EnemyShip_3 units have low HP and come in massive counts (35+ per formation). A Laser Upgrade + Speed boost here can build ×10+ combos easily.
3. **Stage transition timing.** The 5-second background transition suppresses all spawns. Use this breather to reposition to center-screen before the boss appears.

---

## Quick Reference Card

```
╔══════════════════════════════════════════════╗
║       ASTRAL BURST — QUICK REF              ║
╠══════════════════════════════════════════════╣
║  GOAL:     Survive and score as high as     ║
║            possible across 11 stages        ║
║  MOVE:     WASD / Arrows / Touch Drag       ║
║  SHOOT:    Automatic                        ║
║  MISSILES: M Key / HUD Button              ║
║                                             ║
║  SCORING:                                   ║
║    Bosses .............. 500+ pts           ║
║    Guardians ........... 100 pts            ║
║    Ships ............... 50 pts             ║
║    Coins ............... 10 pts             ║
║    Kill Combo .......... ×3 / ×5 / ×10+    ║
║                                             ║
║  POWER-UPS:                                 ║
║    🔵 Laser Upgrade — 5-way spread (20s)    ║
║    🟠 Laser Speed — 2.5× velocity (20s)    ║
║    🟢 Shield — absorbs one hit             ║
║    🟡 Coin — +10 pts                       ║
║    🚀 Missile — +2 homing charges          ║
║    ⭐ Combo Gift — ALL boosts (30s)         ║
║                                             ║
║  GAME OVER WHEN:                            ║
║    • HP reaches 0 with no lives left        ║
║                                             ║
║  REMEMBER:                                  ║
║    • Stay low — more reaction time          ║
║    • Chain kills for combo multipliers      ║
║    • Save missiles for boss fights          ║
╚══════════════════════════════════════════════╝
```

---

> **Template Version:** 2.0
> **Last Updated:** 2026-06-01
> **Author(s):** Joshua Colobong
