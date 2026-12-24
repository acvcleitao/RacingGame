# Changelog

_Last updated: 2026-12-24_

Newest first. Categories: Added · Changed · Removed · Technical · Fixed · Requirements.

## 2026-12-24

### Added
- Driving prototype (work in progress): one placeholder low-poly coupe driven on a procedurally built test area (road loop with kerbs, start gantry, skid pad, cone slalom, two jump ramps, trees).
- Vehicle simulation: raycast suspension, anti-roll bars, tyre grip model with weight transfer, engine/gearbox (automatic and manual), reverse, brakes with ABS, handbrake, drag and downforce.
- Two handling modes on the same car, switchable with Tab: Realistic and Arcade (drift system, stability assist, extra grip and power, air control).
- Chase (far/near) and bumper cameras; HUD (speed, gear, RPM, mode, drift); telemetry overlay (F1); controls help (H).
- Keyboard and gamepad bindings.
- Headless automated test suite (12 vehicle behaviour tests).
- Full documentation set in `docs/`, `CLAUDE.md` working rules, README.

### Technical
- Godot 4.8 project created (D-003); custom vehicle physics (D-004, D-005); 120 Hz physics (D-007); own test runner (D-006).
- Git repository connected to GitHub `main`, building on the repo's initial commit.

### Requirements
- Initial requirements captured from the director's brief (`prompt.txt`).
- Added requirement: maintain `docs/PROJECT_STATUS.md` (director).
- Director delegated engine choice / asked development to proceed without confirmation → Godot 4.8 chosen (revisitable).
