# Project Status

_Last updated: 2026-12-24_

## Current development phase

**Early development — M1 Technical Foundation / M2 Driving Prototype / M3 Two Handling Models (in parallel).** M0 documentation awaits director review.

## Most recently completed milestone

None fully completed. M0 (Project Foundation) is Awaiting Validation.

## Current active task

Fixing handling problems found by the automated tests: acceleration too weak / automatic upshift, car creeping at rest, arcade drift recovery (M2-01, M2-03, M3-04).

## Features already implemented

Implemented means built but **not yet verified** by play-test:

- Godot 4.8 project that opens straight into a driving test area.
- Placeholder low-poly car, drivable with keyboard (gamepad bindings untested).
- Vehicle simulation: suspension, weight transfer, tyre grip, gearbox (auto/manual), reverse, brakes, handbrake.
- Realistic and Arcade handling modes (Tab), including arcade drifting.
- Cameras, HUD, telemetry overlay, reset.
- Automated tests: 8 of 12 pass.

## Features awaiting validation

- Documentation set (M0) — director review.
- Everything listed above — director play-test once the failing tests are fixed.

## Known issues

- Realistic mode accelerates too slowly and the automatic gearbox doesn't upshift early enough (60 km/h after 6 s; top speed ~110 km/h after 20 s).
- Car creeps very slowly at a standstill (no "parking hold").
- Arcade drift: after a handbrake drift the car keeps a large angle instead of straightening out.
- Gamepad untested (no controller in the dev environment).
- Windows Git needs a per-command `safe.directory` exception for this WSL folder.

## Next planned task

Fix the known handling issues until all tests pass, then hand a first build to the director for play-testing (M1-06, M2-09).

## Last documentation update

2026-12-24 — status, tracker and changelog updated for the first push.
