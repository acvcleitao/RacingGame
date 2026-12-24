# Project Status

_Last updated: 2026-12-24_

## Current development phase

**Early development — first playable driving prototype.** M1 (Technical Foundation), M2 (Driving Prototype) and M3 (Two Handling Models) are built and waiting for the director's first play-test. M0 documentation also awaits review.

## Most recently completed milestone

None fully completed. M0 is Awaiting Validation; M1–M3 need the director's play-test to complete (see [ROADMAP.md](ROADMAP.md)).

## Current active task

Director play-test of the first build (M1-06, M2-09, M3-08).

## Features already implemented

Implemented and covered by automated tests, but **not yet verified by play-test**:

- Godot 4.8 project that opens straight into a driving test area (road loop with kerbs and start gantry, skid pad, cone slalom, two jump ramps, trees).
- Placeholder low-poly coupe, drivable with keyboard; gamepad bindings defined.
- Vehicle simulation: suspension, weight transfer, tyre grip with wheelspin/lock-up, auto/manual gearbox, reverse, brakes with ABS, handbrake, drag.
- Realistic mode: 0–90 km/h in about 6 s, about 190 km/h after 20 s, stops from 90 km/h in about 34 m.
- Arcade mode: faster (about 135 km/h after 6 s, about 250 km/h after 20 s), more grip, stability assist, air control, drift system (handbrake or power-slide to start; steering holds the angle; centring the steering straightens the car).
- Cameras (far chase, near chase, bumper), HUD, telemetry overlay (F1), controls help (H), reset (R).
- Automated tests: 12 of 12 pass. Rendering checked with screenshots on the dev machine.

## Features awaiting validation

- M0 documentation set — director review.
- Driving feel in both modes, cameras, HUD and test area — director play-test.
- Gamepad controls (no controller in the dev environment).

## Known issues

- Arcade handbrake drifts can briefly overshoot the intended maximum angle (about 58° against a 45° target). Needs play-test feedback before tuning.
- Automatic gearbox short-shifts into 2nd almost immediately from a standing start (wheelspin in 1st). Acceptable for now; revisit with launch tuning.
- Road surface has the same grip as grass (surface types arrive in M4).
- Windows Git needs a per-command `safe.directory` exception for this WSL folder (dev environment only).

## Next planned task

Collect director play-test feedback and tune handling. Then M3-06 (in-game tuning panel) and start M4 (track system with lap timing).

## Last documentation update

2026-12-24 — first playable prototype; all tests passing.
