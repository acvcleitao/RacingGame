# Roadmap

_Last updated: 2026-12-24_

The whole roadmap is a **proposal** created at project start. Milestone order and scope will be adjusted as requirements evolve. Detailed tasks live in [TASK_TRACKER.md](TASK_TRACKER.md).

Statuses: `Not Started` · `In Progress` · `Awaiting Validation` · `Completed`.

## Overview

| # | Milestone | Status |
|---|---|---|
| M0 | Project Foundation | Awaiting Validation |
| M1 | Technical Foundation | Awaiting Validation |
| M2 | Driving Prototype | Awaiting Validation |
| M3 | Two Handling Models | In Progress |
| M4 | Tracks and Timing | Not Started |
| M5 | Racing and AI Opponents | Not Started |
| M6 | Vertical Slice | Not Started |
| M7 | Game Structure and Progression | Not Started |
| M8 | Content Expansion | Not Started |
| M9 | Polish and Release Preparation | Not Started |

The order puts **driving feel first** (M2–M3): it is the biggest risk and the core of both modes, so it gets validated before investing in content and art.

---

## M0 — Project Foundation

- **Purpose:** an organised project that can evolve over many sessions without losing requirements, decisions or progress.
- **Objectives:** documentation system; working rules (CLAUDE.md); initial roadmap; capture known requirements, open questions and risks; Git repository.
- **Deliverables:** all documents in `docs/`, `CLAUDE.md`, `README.md`, repository pushed to GitHub.
- **Dependencies:** none.
- **Completion criteria:** documents created and pushed; director has reviewed them and confirmed they reflect the vision.
- **Status:** Awaiting Validation.

## M1 — Technical Foundation

- **Purpose:** a runnable, empty game project on the chosen technology, with the director able to run it on their machine.
- **Objectives:** decide engine and platforms; create project skeleton and folder structure; input system (keyboard + controller); basic scene loading; automated test setup; build/export procedure documented.
- **Deliverables:** engine project committed; a build that opens a test scene with a placeholder car-shaped object; "how to run" instructions in README.
- **Dependencies:** M0; decisions D-OPEN-01 (engine) and D-OPEN-02 (platforms).
- **Completion criteria:** director runs the build on their machine successfully; automated tests run in the dev environment.
- **Status:** Awaiting Validation — project, inputs, tests and run instructions done; waiting for the director to run it (M1-06). Standalone export (M1-07) still to do.

## M2 — Driving Prototype

- **Purpose:** prove the shared vehicle simulation core with one car on a flat test area.
- **Objectives:** vehicle physics core (wheels, suspension, tyre grip, engine, gearbox, brakes); chase camera; speedometer/debug overlay (telemetry); restart/reset.
- **Deliverables:** one placeholder car drivable on a test ground plane with a few corners/obstacles.
- **Dependencies:** M1.
- **Completion criteria:** car accelerates, brakes, steers, shifts gears and responds to weight transfer believably; stable at all speeds; director play-tests and approves the baseline feel.
- **Status:** Awaiting Validation — prototype built and passing automated tests; needs director play-test.

## M3 — Two Handling Models

- **Purpose:** make Realistic and Arcade feel clearly different on the same core.
- **Objectives:** realistic handling profile; arcade handling profile with drift system and assists; per-car tuning data; in-game tuning panel for fast iteration; mode switch.
- **Deliverables:** same car drivable in both modes, switchable in the test scene.
- **Dependencies:** M2.
- **Completion criteria:** director confirms each mode matches its intent (Realistic: grounded, traction/braking matter; Arcade: fast, forgiving, satisfying drifts).
- **Status:** In Progress — both handling models and mode switch built; tuning panel and assist options remain; needs director approval of feel.

## M4 — Tracks and Timing

- **Purpose:** a repeatable way to build tracks, and the first real tracks.
- **Objectives:** track building pipeline; track surfaces (tarmac, grass, gravel…); walls/barriers; checkpoints, lap counting and lap timing; respawn; one greybox traditional circuit; one greybox arcade track with at least one spectacular feature (e.g. jump or banked loop — to be confirmed).
- **Deliverables:** two greybox tracks with working time trial (lap times, best lap).
- **Dependencies:** M3 (track design depends on handling), decision on track authoring approach.
- **Completion criteria:** laps time correctly and can't be cheated by shortcuts; director approves both layouts as fun to drive.
- **Status:** Not Started.

## M5 — Racing and AI Opponents

- **Purpose:** turn driving into racing.
- **Objectives:** race start sequence; multiple cars; AI drivers that follow racing lines, brake, overtake and recover; positions and results; car-to-car collisions; difficulty levels.
- **Deliverables:** full race against AI on both greybox tracks.
- **Dependencies:** M4.
- **Completion criteria:** AI completes races reliably in both modes, provides a believable challenge, and doesn't cheat visibly (unless arcade rubber-banding is approved); director approves.
- **Status:** Not Started.

## M6 — Vertical Slice

- **Purpose:** one small, finished-quality slice of the real game that defines the look and sound.
- **Objectives:** final visual style (low-poly cars, environments, retro post-processing); first real car models; one finished track per mode; engine/tyre/collision audio and music; minimal front-end menus (mode, car, track, race); HUD.
- **Deliverables:** a short playable build that looks, sounds and plays like the intended game.
- **Dependencies:** M5; art direction decisions; asset creation approach (risk R-02).
- **Completion criteria:** director approves the slice as representative of the final game's identity and quality.
- **Status:** Not Started.

## M7 — Game Structure and Progression

- **Purpose:** give players reasons to keep playing.
- **Objectives:** to be designed — candidates include career, championships, licence tests, money, garage, upgrades/tuning (Realistic) and unlocks/challenges (Arcade); save system; settings.
- **Deliverables:** defined by the progression design (not yet decided).
- **Dependencies:** M6; progression design decisions (D-OPEN-05).
- **Completion criteria:** to be defined with the design.
- **Status:** Not Started.

## M8 — Content Expansion

- **Purpose:** enough cars and tracks for a complete game.
- **Objectives:** additional cars, circuits and arcade tracks; environments; balancing.
- **Deliverables:** content list to be defined (target numbers open — D-OPEN-06).
- **Dependencies:** M6 pipeline proven; M7 structure.
- **Completion criteria:** agreed content targets met and balanced.
- **Status:** Not Started.

## M9 — Polish and Release Preparation

- **Purpose:** a stable, shippable game.
- **Objectives:** performance optimisation; bug fixing; accessibility and options; packaging for target platforms; distribution (if any).
- **Deliverables:** release build(s).
- **Dependencies:** M8.
- **Completion criteria:** release checklist to be defined; director sign-off.
- **Status:** Not Started.

## Not yet placed on the roadmap

Topics mentioned as possibilities but not requested — they will only be scheduled if the director confirms them: multiplayer (split-screen / online), replays, photo mode, weather/night, damage, steering wheel support, track editor.
