# Project Status

_Last updated: 2026-12-25_

## Current development phase

**Early development — driving prototype with tracks.** M1–M3 (foundation, driving, two handling models) are built and waiting for the director's play-test. M4 (track system and lap timing) is built and also awaits validation. Future scope (shop, missions, story, damage, wonky cars, track diversity) is recorded as M7–M15 and will not start before M6.

## Most recently completed milestone

None fully completed. M0 is Awaiting Validation; M1–M4 need the director's play-test to complete (see [ROADMAP.md](ROADMAP.md)).

## Current active task

Director play-test of the current build, especially the handling above 40 km/h after the stability fixes (M3-08, M4-10). M3-06 (tuning panel) is In Progress until the director has tried it.

## Features already implemented

Implemented and covered by automated tests, but **not yet verified by play-test**:

- Main menu: pick track and driving mode; Esc returns to the menu.
- Three driving locations: open Test Area, **Hillcrest Circuit** (Realistic-style) and **Sunset Canyon Rush** (Arcade-style, with a big jump).
- Tracks built from data (path, elevation, banking) with kerbs, run-off, walls and scenery.
- Surfaces with different grip: tarmac, kerb, grass, gravel.
- Lap timing: current, last and best lap; checkpoints stop shortcuts; track limits in Realistic mode.
- Placeholder low-poly coupe with full vehicle simulation (suspension, weight transfer, tyre grip, gearbox, brakes with ABS, traction control, handbrake, drag).
- Realistic mode: stable at speed and slightly understeery by design; quick steering inputs from 40 to 130 km/h no longer spin the car.
- Arcade mode: faster, more grip, drift system (handbrake or a deliberate power-slide), air control and soft landings on jumps.
- In-game tuning panel (F2): live sliders, save to the car file, revert, copy values.
- Cameras (far chase, near chase, bumper), HUD, telemetry (F1), help (H), reset to track (R).
- Automated tests: 17 of 17 pass, including full automatic laps (Hillcrest Realistic about 1:26, Hillcrest Arcade about 1:08, Canyon Arcade about 0:53). Screenshots of the menu, both tracks and the tuning panel checked on the dev machine.

## Features awaiting validation

- M0 documentation set — director review.
- Driving feel in both modes, especially the fix for losing control above 40 km/h — director play-test.
- Tracks, lap timer, menu and tuning panel — director play-test.
- Gamepad controls (no controller in the dev environment).

## Known issues

- The test driver's Realistic laps on Hillcrest are marked invalid because it cuts corners (about 2.7 s off-road per lap). This is a weakness of the test bot, not of the game.
- Arcade handbrake drifts can overshoot the intended maximum angle (about 56° against 45°). Waiting on play-test feedback.
- Canyon jump landings are soft but still give one noticeable jolt as the landing assist engages.
- Automatic gearbox short-shifts into 2nd quickly from a standing start.
- Windows Git needs a per-command `safe.directory` exception for this WSL folder (dev environment only).

## Next planned task

Act on the director's play-test feedback (tune handling with the panel). Then M5: AI opponents and simple races.

## Open questions for the director

See [DECISIONS.md](DECISIONS.md) open decisions, notably D-OPEN-04 (real vs fictional car makers), D-OPEN-15 (tracks inspired by other games/pop culture: homages only), D-OPEN-17 (story structure) and D-OPEN-18 (where wonky cars can be used).

## Last documentation update

2026-12-25 — tracks, lap timing, menu, tuning panel, stability fixes; future scope added to roadmap.
