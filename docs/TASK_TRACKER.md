# Task Tracker

_Last updated: 2026-12-25_

Statuses: `Not Started` · `In Progress` · `Blocked` · `Completed`. "Completed" means the acceptance criteria are met — not just that code exists. Milestone context: [ROADMAP.md](ROADMAP.md).

## M0 — Project Foundation

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M0-01 | Inspect project directory and environment | Completed | — | Folder held only the brief (`prompt.txt`) |
| M0-02 | Create documentation set (overview, roadmap, design, architecture, tracker, changelog, decisions, status) | Completed | — | |
| M0-03 | CLAUDE.md permanent working rules | Completed | — | |
| M0-04 | Connect Git to GitHub repo and push | Completed | — | Built on the repo's initial commit |
| M0-05 | Director review of documentation | In Progress | M0-02 | Waiting for director feedback |

## M1 — Technical Foundation

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M1-01 | Engine decision | Completed | — | Godot 4.8 (D-003), revisitable |
| M1-02 | Godot project skeleton and folder structure | Completed | M1-01 | |
| M1-03 | Input bindings (keyboard + gamepad) | In Progress | M1-02 | Implemented; gamepad untested (no controller here) |
| M1-04 | Headless automated test runner | Completed | M1-02 | `tests/run_tests.gd` |
| M1-05 | "How to run" instructions | Completed | M1-02 | In README |
| M1-06 | Director runs the project on their machine | Not Started | M1-02 | Completion criterion for M1 |
| M1-07 | Standalone build/export procedure | Not Started | M1-06 | Needs export templates |
| M1-08 | Confirm target platforms (D-OPEN-02) | Blocked | Director | Assumption: Windows PC |

## M2 — Driving Prototype

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M2-01 | Raycast suspension with anti-roll bars | In Progress | M1-02 | Implemented + tested; awaiting play-test |
| M2-02 | Tyre model (slip curve, friction circle, load sensitivity, progressive wheelspin) | In Progress | M2-01 | Implemented + tested; awaiting play-test |
| M2-03 | Engine, gearbox (auto/manual), reverse, brakes, handbrake | In Progress | M2-02 | Implemented + tested (acceleration, braking, reverse, shifting) |
| M2-04 | Aerodynamic drag / downforce | In Progress | M2-02 | Implemented |
| M2-05 | Chase + bumper camera | In Progress | M1-02 | Implemented, needs play-test |
| M2-06 | HUD and telemetry overlay | In Progress | M2-03 | Implemented, needs play-test |
| M2-07 | Prototype test area (road loop, skid pad, slalom, ramps) | In Progress | M1-02 | Implemented, needs play-test |
| M2-08 | Reset car | In Progress | M2-07 | Implemented |
| M2-09 | Director play-test of baseline feel | Not Started | M2-01..08 | Completion criterion for M2 |
| M2-10 | Fix: engine default damping slowed the car | Completed | M2-03 | Found via tests; car now reaches expected speeds |
| M2-11 | Fix: parking hold so the car doesn't creep at rest | Completed | M2-02 | |

## M3 — Two Handling Models

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M3-01 | HandlingModel strategy + per-mode tuning data | In Progress | M2-02 | Implemented |
| M3-02 | Realistic handling profile | In Progress | M3-01 | Implemented |
| M3-03 | Arcade profile: grip, power, stability assist, air control | In Progress | M3-01 | Implemented |
| M3-04 | Arcade drift system | In Progress | M3-03 | Implemented + tested; steering sets drift angle, centring straightens |
| M3-05 | In-game mode switch (Tab) | In Progress | M3-01 | Implemented |
| M3-06 | In-game tuning panel for fast iteration (F2) | In Progress | M3-01 | Implemented: live sliders, save/revert/copy; awaiting director use |
| M3-09 | Fix: loss of control above 40 km/h (director report) | Completed | M3-02 | D-010; regression test for keyboard steering 40–130 km/h |
| M3-10 | Fix: spins when braking into corners | Completed | M3-02 | Rear brake limiting + tyre load sensitivity |
| M3-11 | Fix: car kept turning after releasing steering under power | Completed | M3-02 | Even axle drive split; axle-level traction control |
| M3-07 | Driving assists options (ABS/TCS toggles in menu) | Not Started | M3-02 | Currently fixed in tuning data |
| M3-08 | Director approval of both modes' feel | Not Started | M3-01..05 | Completion criterion for M3 |

## M4 — Tracks and Timing

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M4-01 | Track data format and spline track builder | In Progress | M3 | Implemented (D-011) |
| M4-02 | Surfaces: tarmac, kerb, grass, gravel | In Progress | M4-01 | Implemented + tested |
| M4-03 | Barriers, run-off, embankments, banking | In Progress | M4-01 | Implemented + tested (banking direction) |
| M4-04 | Lap timing, checkpoints, track limits | In Progress | M4-01 | Implemented + tested (shortcut rejection) |
| M4-05 | Hillcrest Circuit (greybox) | In Progress | M4-01 | Test driver laps cleanly (about 1:26 Realistic, 1:08 Arcade) |
| M4-06 | Sunset Canyon Rush (greybox, arcade) | In Progress | M4-01 | Crest jump + 30° banking; test driver laps (about 0:54) |
| M4-07 | Prototype menu (track + mode selection) | In Progress | M4-01 | Implemented |
| M4-08 | Automatic test driver + lap tests | Completed | M4-01 | D-012 |
| M4-09 | Director play-test of both layouts | Not Started | M4-01..07 | Completion criterion for M4 |
| M4-10 | Decide on loops for arcade tracks | Not Started | Director | Not built yet |

## M5–M15

Not broken down yet; objectives in [ROADMAP.md](ROADMAP.md). M7–M13 hold the confirmed future scope from D-009 (shop, missions, story mode, damage, wonky cars, track diversity) — **not to be started before M6**. Tasks will be added when each milestone approaches.

## Outstanding / cross-cutting

| ID | Task | Status | Notes |
|---|---|---|---|
| X-01 | Resolve open decisions D-OPEN-02…19 | Not Started | See [DECISIONS.md](DECISIONS.md#open-decisions) |
| X-02 | Art/asset sourcing approach (R-02) | Not Started | Needed before M6 |
