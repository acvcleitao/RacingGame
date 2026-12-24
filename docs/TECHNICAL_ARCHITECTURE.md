# Technical Architecture

_Last updated: 2026-12-24_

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
  main.tscn              Entry scene: test ground + car + camera + HUD
src/                     Game code (GDScript)
  core/                  Global setup: input bindings, game settings
  vehicle/               Vehicle simulation (see §4)
  camera/                Cameras
  world/                 Test ground / track building helpers
  ui/                    HUD and debug overlays
data/                    Game data
  cars/                  Car definitions (data, not code)
tests/                   Automated headless tests + runner
docs/                    Project documentation
```

Planned additions: `src/track/`, `src/ai/`, `src/race/`, `assets/` (models, textures, audio).

## 3. Architecture and major systems

| System | Responsibility | Status |
|---|---|---|
| Input | Keyboard and gamepad bindings defined in code at startup (`src/core/input_setup.gd`) | Implemented |
| Vehicle simulation | Suspension, tyres, drivetrain, handling models | Implemented (prototype, awaiting play-test) |
| Camera | Chase camera with speed-based distance/FOV; alternate views | Implemented (chase + bumper) |
| HUD / debug | Speed, gear, RPM, mode; telemetry overlay | Implemented (prototype) |
| World / test area | Procedurally built test ground with road loop, cones, ramp | Implemented |
| Track system | Track geometry, surfaces, checkpoints, laps | Planned (M4) |
| Race manager | Start, positions, results | Planned (M5) |
| AI drivers | Opponent driving | Planned (M5) |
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

**Status: Planned (M4) — Proposed design.**

- Track **authoring approach is open** (D-OPEN-07). Proposed: tracks defined by a centre-line spline with width/banking, from which road, kerbs and barriers are generated — fast to iterate and gives the AI racing line for free. Spectacular arcade pieces (loops, jumps) are hand-built segments that plug in.
- Track metadata: checkpoints, start grid, racing line, surface zones (tarmac/grass/gravel with different grip).
- Environments: modular low-poly prop kits.

## 7. Asset management

**Status: Proposed.**

- Placeholder geometry is generated in code (boxes/cylinders) so gameplay work isn't blocked on art.
- Real models: low-poly `.glb` files in `assets/` (Blender proposed), one material palette shared to keep the look cohesive.
- Car definitions and tuning are Godot resource files in `data/`, editable without code.
- Licensing: only original or properly licensed assets; record sources for any third-party asset.

## 8. Testing strategy

**Status: Implemented (runner + first tests).**

- **Automated headless tests** (`tests/run_tests.gd`): Godot runs without a window, spawns a car on flat ground, simulates physics and checks measurable behaviour (settles on suspension, accelerates, brakes, turns, stays stable, mode differences). Run with:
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
