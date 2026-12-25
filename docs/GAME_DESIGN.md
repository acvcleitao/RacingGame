# Game Design Document

_Last updated: 2026-12-25 (makers, track sources, races vs AI, textured car, GT1-style finish, CRT filter)_

Each section separates **Confirmed** requirements (stated by the director) from **Proposed** ideas (suggestions awaiting a decision). Proposed items must not be treated as requirements until confirmed. Open questions are collected in [DECISIONS.md § Open decisions](DECISIONS.md#open-decisions).

Sources of confirmed requirements: the original brief ([prompt.txt](../prompt.txt), 2026-12-24) and the director's scope additions of 2026-12-24 (marked **Confirmed — future**: agreed direction, deliberately scheduled late, not to be implemented yet; see D-009).

---

## 1. Core gameplay

**Confirmed**
- 3D racing game with two distinct driving experiences: Realistic Mode and Arcade Mode.
- Driving and racing are the core activity.

**Confirmed — future**
- **Story mode is one of the main aspects of the game** (see §5).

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

**Confirmed — future**
- **Car damage:** cars have HP; the model gets visibly beaten up over time. Damage does not need to be realistic, but parts (hood, mirrors, chassis pieces) should be able to come off. Damage affects gameplay: damaged cars handle worse.
- **Wonky cars:** deliberately absurd cars — e.g. 0–100 km/h in 0.01 s and nearly uncontrollable, cosmetic wheel spikes, cars that fly, cars that explode, etc.

**Open (future):** how damage interacts with each mode (e.g. off or reduced in some modes?), whether wonky cars can be used everywhere or only in specific modes/events (D-OPEN-18).

## 4. Racing mechanics

**Confirmed**
- Structured racing experiences in Realistic Mode; chaotic racing in Arcade Mode.

**Proposed**
- Race types: single race, time trial, championship series; arcade-only types (drift challenge, elimination).
- Standing or rolling starts.
- Collisions with cars and barriers; off-track surfaces slow the car (Realistic) or are softened (Arcade).
- Penalties for cutting corners in Realistic Mode.
- Grid size target: 6 cars (GT1-like) — open. The prototype offers 4, 6 or 8 cars.

**Implemented (prototype, awaiting play-test)** — see D-016
- Single race against AI opponents (3, 5 or 7) over 1, 3 or 5 laps, on any track with lap timing, in either mode.
- Standing start: cars held on the grid during a countdown (3-2-1-GO); the player starts at the back.
- AI drivers follow a racing line, brake for corners, overtake slower cars, avoid cars alongside and recover from crashes. Three difficulty levels (Easy, Medium, Hard); no rubber-banding.
- Live position and lap counter; results screen with finishing times, gaps and best laps; Enter restarts the race. After finishing, the computer drives the player's car on a cool-down lap.
- Car-to-car collisions (physical contact between all cars).
- The driving mode is fixed for the whole race.

## 5. Progression systems

**Confirmed — future**
- **Currency** earned by playing, spent on cars.
- **Car shop:** browse cars by maker, buy them with currency, and **test drive any car for free** on a racing track before buying.
- **Missions:** challenges where you compete for better times and earn **bronze, silver and gold** medals, rewarding money for the shop (inspired by the mission modes of handheld-era Gran Turismo games; our own design and content).
- **Story mode** (a main pillar): a journey through multiple races around the world; each race has a specific mode. For now a race is either Realistic or Arcade; more race modes may be added later.

**Confirmed (2026-12-25, D-013):** car makers are **fictional, with made-up names clearly inspired by real ones** (e.g. "Fjord" for Ford). Own logos; no real logos or model names.

**Open (future):** story structure, setting and narrative (D-OPEN-17); economy balance (D-OPEN-19).

**Proposed**
- Realistic: career with money, buying cars, upgrades/tuning, licence tests gating events (GT1-inspired structure, original content).
- Arcade: unlock tracks/cars through challenges and medals.
- Decide whether progression is shared between modes or separate.

## 6. Tracks and environments

**Confirmed**
- Realistic: traditional racing circuits.
- Arcade: creative, unconventional and spectacular tracks.

**Proposed**
- Realistic circuits: varied settings — city street circuit, countryside, coastal, high-speed oval/test course.
- Arcade tracks: jumps, banked walls, loops, shortcuts, moving or destructible scenery, unusual locations.
- Reverse layouts to multiply content cheaply.

**Confirmed — future (diverse tracks)**
- Time of day: day and night.
- Weather: snow, rain, sandstorm, thunderstorm.
- Dynamic hazards: earthquakes, volcano eruptions.
- Track origins (confirmed 2026-12-25, D-014): **real-world circuits**, original fictional tracks, and **homage tracks** inspired by video games and pop culture (our own names and designs; no copies of another game's tracks, names or assets). Real circuit names are used only if checked or licensed before release, otherwise descriptive names.

**Implemented (prototype, awaiting play-test)**
- Track system with spline-built road, kerbs, run-off, barriers, banking and elevation; surfaces (tarmac, kerb, grass, gravel) with grip and drag; Arcade softens the off-road penalty.
- Two greybox tracks: Hillcrest Circuit (traditional) and Sunset Canyon Rush (arcade: crest jump, 30° banked turns).
- Time trial: lap timing with checkpoints (shortcuts don't count); Realistic enforces track limits (four wheels off = lap invalid).

## 7. Menus and user experience

**Confirmed:** none specific yet.

**Implemented (prototype):** one-screen menu: track, driving mode, event (Time Trial or Race) and race options (opponents, laps, difficulty).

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

**Confirmed — future**
- **Better car models:** not necessarily more polygons, but **textured** low-poly models in the spirit of PS1-era Gran Turismo cars (painted texture maps for details such as lights, grilles, windows, decals).

**Implemented (awaiting director approval)** — see D-015
- First textured car: the placeholder coupe now has a 90s sports-coupe body with one painted texture (lights, grilles, plates, panel lines, tinted glass with reflections, 5-spoke rims, 15-bit colour with dithering). Body and rim colours can be changed per car. After director feedback the body has rounded, smooth-shaded edges, deep crimson default paint and a soft, blurry reflection closer to Gran Turismo 1 (D-015 revision).
- **CRT filter (Implemented, D-017):** subtle scanlines, aperture mask, slight curvature and vignette over the whole game; on by default, can be turned off in the main menu (saved).

**Proposed**
- Visual reference point: late-1990s console racers, with a choice between
  (a) a *faithful retro* look — low-resolution rendering, texture warping, dithering, limited palette; or
  (b) a *modern low-poly* look — clean flat-shaded models, modern lighting, retro colour and UI.
  (A hybrid with an optional "retro filter" is also possible.)
- Fictional car designs evoking 90s cars (avoids licensing).
- Audio: engine sounds that respond to RPM/load, tyre squeal, impact sounds; music style open (90s-inspired electronic / rock?).

## Superseded requirements

When a requirement changes, the old version is kept here with date and reason.

- **2026-12-25 — Proposal "Realistic circuits: original fictional circuits (not real-world replicas, avoiding licensing)"** (§6). Superseded by the director's decision to include real-world circuits (D-014).
- **2026-12-25 — Working assumption "fictional makers evoking real-world styles"** (D-OPEN-04). Replaced by the director's decision: fictional makers with parody names clearly inspired by real ones (D-013).
