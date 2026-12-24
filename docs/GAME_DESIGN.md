# Game Design Document

_Last updated: 2026-12-24_

Each section separates **Confirmed** requirements (stated by the director) from **Proposed** ideas (suggestions awaiting a decision). Proposed items must not be treated as requirements until confirmed. Open questions are collected in [DECISIONS.md § Open decisions](DECISIONS.md#open-decisions).

Source of confirmed requirements so far: the original brief ([prompt.txt](../prompt.txt), 2026-12-24).

---

## 1. Core gameplay

**Confirmed**
- 3D racing game with two distinct driving experiences: Realistic Mode and Arcade Mode.
- Driving and racing are the core activity.

**Proposed**
- Core loop: pick mode → pick car → race → earn result/reward → improve car or unlock content → race again.
- Quick-play option that gets the player racing in a few seconds.

## 2. Realistic and Arcade modes

### Realistic Mode

**Confirmed**
- Inspired by the original Gran Turismo games, particularly Gran Turismo 1.
- More grounded vehicle physics and handling.
- Emphasis on traction, braking, acceleration, weight transfer and vehicle control.
- Traditional racing circuits and structured racing experiences.

**Proposed**
- Driving assists as options (traction control, ABS, braking line) — off by default or selectable.
- Manual/automatic gearbox choice.
- Car differences that matter: drivetrain (FF / FR / MR / 4WD), power, weight, tyres.
- Structured events: championships, licence-style tests (GT1 inspiration, own design).

### Arcade Mode

**Confirmed**
- Faster and more exaggerated driving.
- More accessible handling.
- Aggressive drifting.
- More forgiving physics.
- Creative, unconventional and spectacular tracks.
- More chaotic and entertaining racing.

**Proposed**
- Boost / nitro earned by drifting, jumps or near-misses.
- Drift scoring and combo system.
- Strong recovery helpers (auto-straighten after big crashes, quick respawn).
- Optional catch-up for AI (rubber-banding) to keep the pack close — chaos over precision.
- Possibly car-to-car contact as a weapon (bumping/takedown-lite) — needs decision; risks diluting "racing".

### Shared

**Open:** can the same car be used in both modes? (Proposed: yes — each car has a realistic and an arcade handling profile.) Can tracks be shared across modes?

## 3. Vehicle behaviour

**Confirmed**
- Realistic: grounded — traction, braking, acceleration, weight transfer, control.
- Arcade: exaggerated, accessible, forgiving, aggressive drifting.

**Proposed**
- Every car defined by data (mass, power curve, gears, grip, suspension, drivetrain) so new cars need no code.
- Car classes / performance rating to group cars into fair races.
- Visual damage only, or no damage (open — see Open decisions).

## 4. Racing mechanics

**Confirmed**
- Structured racing experiences in Realistic Mode; chaotic racing in Arcade Mode.

**Proposed**
- Race types: single race, time trial, championship series; arcade-only types (drift challenge, elimination).
- Standing or rolling starts.
- Collisions with cars and barriers; off-track surfaces slow the car (Realistic) or are softened (Arcade).
- Penalties for cutting corners in Realistic Mode.
- Grid size target: 6 cars (GT1-like) — open.

## 5. Progression systems

**Confirmed:** none yet.

**Proposed**
- Realistic: career with money, buying cars, upgrades/tuning, licence tests gating events (GT1-inspired structure, original content).
- Arcade: unlock tracks/cars through challenges and medals.
- Decide whether progression is shared between modes or separate.

## 6. Tracks and environments

**Confirmed**
- Realistic: traditional racing circuits.
- Arcade: creative, unconventional and spectacular tracks.

**Proposed**
- Realistic circuits: original fictional circuits (not real-world replicas, avoiding licensing), varied settings — city street circuit, countryside, coastal, high-speed oval/test course.
- Arcade tracks: jumps, banked walls, loops, shortcuts, moving or destructible scenery, unusual locations.
- Reverse layouts to multiply content cheaply.
- Time-of-day / weather variations — not requested.

## 7. Menus and user experience

**Confirmed:** none specific yet.

**Proposed**
- Main menu → mode select (Realistic / Arcade) → car select → track select → race.
- Clear visual distinction between the two modes in the UI (colour, typography).
- HUD: speed, gear, RPM, position, lap, lap times; arcade adds boost/drift score.
- Full controller support; rebindable controls; pause menu with restart.

## 8. Audio and visual direction

**Confirmed**
- Low-poly 3D graphics.
- Retro racing influence.
- Cohesive visual identity across the game.

**Proposed**
- Visual reference point: late-1990s console racers, with a choice between
  (a) a *faithful retro* look — low-resolution rendering, texture warping, dithering, limited palette; or
  (b) a *modern low-poly* look — clean flat-shaded models, modern lighting, retro colour and UI.
  (A hybrid with an optional "retro filter" is also possible.)
- Fictional car designs evoking 90s cars (avoids licensing).
- Audio: engine sounds that respond to RPM/load, tyre squeal, impact sounds; music style open (90s-inspired electronic / rock?).

## Superseded requirements

None yet. When a requirement changes, move the old version here with date and reason.
