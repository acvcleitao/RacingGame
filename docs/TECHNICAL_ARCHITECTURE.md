# Technical Architecture

_Last updated: 2026-12-24 (track system, tuning panel)_

Maturity labels: **Proposed** · **Planned** · **Implemented** · **Verified**. Decisions referenced as D-xxx are in [DECISIONS.md](DECISIONS.md).

## 1. Selected technologies

| Area | Choice | Status |
|---|---|---|
| Game engine | **Godot 4.8** (stable) | Decided by Claude under director delegation (D-003); revisitable |
| Language | **GDScript** | Decided (D-003) |
| Physics backend | Godot's built-in 3D physics (rigid body for the car chassis); vehicle dynamics are our own code | Decided (D-004) |
| Version control | Git + GitHub (`main`) | Implemented |
| Automated tests | Own lightweight headless test runner (no third-party addon) | Implemented (D-006) |
| 3D asset tool | Open — Blender proposed for later real models; procedural placeholder meshes for now | Proposed |

**Why Godot (plain language):** free and open source (no fees or royalties), small download, starts quickly, very good at stylised low-poly 3D, exports to Windows/Linux/macOS (and web/mobile if ever wanted), and its scripting language is easy to read. It can also run without a window, which lets Claude run automated tests in the development environment. Alternatives considered are in D-003.

## 2. Project structure

```
project.godot            Godot project file (engine settings)
icon.svg                 Project icon
scenes/                  Playable scenes (.tscn)
  menu.tscn              Start scene: track and mode selection
  main.tscn              Driving scene: track (or test area) + car + camera + HUD + lap timer
src/                     Game code (GDScript)
  core/                  Input bindings, menu selection (GameSettings), player controls
  track/                 Track builder, track data format, surfaces
  race/                  Lap timing
  ai/                    Automatic driver (test driver; base for AI opponents)
  vehicle/               Vehicle simulation (see §4)
  camera/                Cameras
  world/                 Test area and low-poly geometry helpers
  ui/                    Menu, HUD, telemetry, tuning panel
data/                    Game data
  cars/                  Car definitions (data, not code)
  tracks/                Track definitions (control points, banking, look)
tests/                   Automated headless tests + runner
docs/                    Project documentation
```

Planned additions: `assets/` (models, textures, audio).

## 3. Architecture and major systems

| System | Responsibility | Status |
|---|---|---|
| Input | Keyboard and gamepad bindings defined in code at startup (`src/core/input_setup.gd`) | Implemented |
| Vehicle simulation | Suspension, tyres, drivetrain, handling models | Implemented (prototype, awaiting play-test) |
| Camera | Chase camera with speed-based distance/FOV; alternate views | Implemented (chase + bumper) |
| HUD / debug | Speed, gear, RPM, mode, lap times; telemetry overlay (F1) | Implemented (prototype) |
| Tuning panel | Live sliders for all handling values (F2); save to car file, revert, copy values | Implemented |
| World / test area | Procedurally built test ground with road loop, cones, ramps | Implemented |
| Track system | Spline-built tracks from data; surfaces; banking; barriers (D-011) | Implemented |
| Lap timer | Time trial with checkpoints and track limits | Implemented |
| Menu | Track and mode selection | Implemented (prototype) |
| Race manager | Start, positions, results | Planned (M5) |
| AI drivers | Opponent driving; current automatic test driver is the starting point (D-012) | Planned (M5) |
| Progression (save, currency, garage, shop, missions, story) | See ROADMAP M7–M10 | Confirmed — future |
| Damage | HP, visual wear, detachable parts, handling penalty | Confirmed — future (M11) |
| Environment | Time of day, weather, hazards | Confirmed — future (M13) |
| Audio | Engine/tyre/impact sounds, music | Planned (M6) |
| Front-end | Menus, settings, save data | Planned (M6–M7) |

Principle: systems talk through small, clear interfaces (e.g. the vehicle exposes *controls in* — throttle, brake, steer, handbrake, shift — and *telemetry out*). The player and AI drive cars through the same controls interface.

## 4. Vehicle physics architecture

**Status: Implemented (M2/M3 prototype), not yet Verified.**

The car is a single rigid body (the chassis). Four *wheel* components each cast a ray downward to find the ground and calculate forces each physics step (fixed 120 Hz for stability):

1. **Suspension** — spring + damper force from how much the ray is compressed. Because each wheel's load comes from its own suspension, **weight transfer emerges naturally**: braking loads the front, acceleration the rear, cornering the outside wheels. Anti-roll bars move load between left and right.
2. **Tyre forces** — at each contact the wheel's sliding velocity is measured. Lateral (sideways) grip follows a *slip-angle* curve (grip rises, peaks, then falls off when sliding — a simplified "magic formula"). Longitudinal force comes from engine drive and braking. Both share one **friction circle**: if a tyre uses its grip to accelerate or brake, less is left for cornering (traction loss, power oversteer, lock-up understeer). Grip scales with load, with diminishing returns (load sensitivity).
3. **Drivetrain** — engine torque curve by RPM, gearbox (ratios, final drive, automatic or manual shifting), drive layout (FF / FR / MR / 4WD), brakes with front/rear bias, handbrake on the rear wheels.
4. **Aerodynamics** — drag, rolling resistance, optional downforce.

Stability measures (D-010): grip-limited steering lock, engine force split evenly per axle with axle-level traction control, ABS with rear brake limiting, load-dependent tyre cornering stiffness, mild-understeer Realistic set-up. Arcade adds stability assist, drift control by target angle (D-008), landing assist and air control that lines the car up with the ground.

### Separation between Realistic and Arcade models

- **Shared core:** chassis, suspension, raycasting, drivetrain, telemetry. One car definition drives in both modes.
- **Handling model (swappable strategy):** `HandlingModel` base class with two implementations:
  - `RealisticHandling` — physically grounded tyre curve, real friction circle, no hidden help beyond optional assists (ABS/TCS planned as options).
  - `ArcadeHandling` — higher, more forgiving grip; speed-sensitive steering; a **drift system** (handbrake or flick initiates; rear grip is reduced while drifting, yaw is assisted, speed is preserved, counter-steer assist holds the angle); extra stability and down-force; air control.
- **Tuning data per mode:** each car has a realistic and an arcade tuning resource (`HandlingTuning`), so modes can be tuned independently without touching code.

This keeps the two experiences genuinely different while avoiding two separate physics engines (D-005).

## 5. AI opponent architecture

**Status: Planned (M5) — Proposed design.**

- AI drives through the same controls interface as the player (no "physics cheats" by default).
- Tracks provide a **racing line** (a path with target speeds). AI steers toward a look-ahead point on the line and brakes based on upcoming curvature and its car's grip.
- Behaviour layer: overtaking (offset from line), avoidance, recovery (reverse/respawn when stuck), difficulty (line precision, braking margin, reaction).
- Arcade may add optional catch-up (rubber-banding) — needs director decision.

## 6. Track and environment systems

**Status: Implemented (M4), awaiting play-test.**

- A track is a data file (`data/tracks/*.tres`): control points (x, height, z), banking per point, road/kerb/run-off widths, barrier height, colours, scenery type (D-011).
- `Track` samples a smooth centre line (every ~3 m), computes direction, banking (outside of corners raised automatically) and curvature, then builds road, kerbs, run-off shoulders, barriers and embankments as meshes with matching collision. Inside run-off narrows in tight corners so barriers never cross the road.
- Surfaces are tagged on colliders (tarmac, kerb, grass, gravel) and read by each wheel; grass/gravel reduce grip and add drag. Arcade reduces the off-road penalty (`offroad_penalty`).
- Queries: nearest point and progress, lateral offset, reset transform, grid slots — used by lap timing, reset and the automatic driver.
- Planned: hand-built special pieces (loops, splits), props and buildings; environment system for time of day and weather (M13).

### Future-proofing for confirmed future scope (D-009)
- Car models must be built from separable parts so damage can detach them (M11).
- Car data must tolerate extreme values and allow special abilities (wonky cars, M12).
- Surfaces and lighting must be parameterised so weather can change grip and visibility (M13).

## 7. Asset management

**Status: Proposed.**

- Placeholder geometry is generated in code (boxes/cylinders) so gameplay work isn't blocked on art.
- Real models: low-poly `.glb` files in `assets/` (Blender proposed), one material palette shared to keep the look cohesive.
- Car definitions and tuning are Godot resource files in `data/`, editable without code.
- Licensing: only original or properly licensed assets; record sources for any third-party asset.

## 8. Testing strategy

**Status: Implemented (runner + first tests).**

- **Automated headless tests** (`tests/run_tests.gd`, 17 tests): Godot runs without a window and checks measurable behaviour — suspension, acceleration, braking, steering, stability, mode differences, keyboard-style steering at 40–130 km/h, track building and banking, surfaces, lap timing and shortcut rejection, and full automatic laps of both tracks. Run with:
  `godot --headless --path . -s tests/run_tests.gd`
- **Director play-testing** is required for anything about *feel*. Automated tests prove the car works; only the director can confirm it feels right. Features stay "Implemented" until play-tested and approved.
- **Telemetry overlay** (F1 in game) shows tyre loads and slip so feel issues can be described and diagnosed.

## 9. Technical risks

| ID | Risk | Impact | Mitigation |
|---|---|---|---|
| R-01 | Vehicle handling feel is hard to get right in both modes | High | Driving first on the roadmap; data-driven tuning; telemetry; frequent director play-tests |
| R-02 | No artist on the project — low-poly art must still look cohesive | High | Procedural placeholders now; strict palette/style guide; decide on asset sourcing before M6 |
| R-03 | Claude cannot play the game; feel feedback depends on the director | Medium | Automated behavioural tests; short feedback loops; clear test instructions with each build |
| R-04 | IP: "inspired by Gran Turismo" must not become copying; real car brands need licences | Medium | Original names, cars, tracks and UI; decision on real cars before content production |
| R-05 | AI on unconventional arcade tracks (loops, jumps, walls) | Medium | Racing-line data per track; arcade pieces annotated with AI hints |
| R-06 | Physics stability at high speed / on loops | Medium | 120 Hz physics, ray-based wheels, tests at high speed |
| R-07 | Scope growth (two modes ≈ two games) | Medium | Shared core; vertical slice before content expansion |
| R-08 | Engine version drift (Godot 4.8 used now) | Low | Pin version in docs; upgrade deliberately |
