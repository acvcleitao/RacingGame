# Changelog

_Last updated: 2026-12-25_

Newest first. Categories: Added · Changed · Removed · Technical · Fixed · Requirements.

## 2026-12-25 — Races against AI, textured car, CRT filter

### Added
- **Races against AI opponents (M5):** choose Race in the menu with 3, 5 or 7 opponents, 1, 3 or 5 laps and Easy/Medium/Hard difficulty. Standing start with a 3-2-1-GO countdown, player at the back of the grid, live position and lap counter, results screen with times, gaps and best laps. Enter races again; after finishing, the computer drives your car on a cool-down lap.
- **AI drivers:** follow a racing line computed for each track, brake for corners, overtake slower cars on the side with more room, keep clear of cars alongside, back off instead of ramming, and recover from crashes. No rubber-banding. Fictional driver names and car colours.
- **First textured car (PS1-era style):** the placeholder coupe now has a proper 90s sports-coupe body (sloped windscreen, narrower cabin, mirrors, rear wing) with one painted texture: headlights, grille, intakes, plates, tail lights, exhausts, panel lines, door handles, tinted glass with reflections, 5-spoke rims, 15-bit colour with dithering. Paint and rim colours can be set per car.
- Car-to-car contacts are counted (groundwork for damage).
- **CRT filter:** subtle old-TV look over the whole game (scanlines, slight curvature, vignette). On by default; "CRT filter: On/Off" in the main menu, remembered between sessions (D-017).

### Fixed
- **Roads sinking under the grass:** near hills and in banked corners at ground level, parts of the road ended up below the ground, so cars drove "on grass" in the middle of the road (slower, and laps wrongly invalid). Road height now never overshoots between track points, and banked corners are raised so their low edge stays above the ground. This was the real cause of the earlier "test driver's laps are invalid" issue.
- Cars reversed on the grid during the countdown (the automatic gearbox read "stopped + brake" as a request for reverse). This is why cars seemed to "face the wrong way" in the last demo: they were rolling backwards in reverse gear.
- Matte parts of the car texture (grilles, tyres, trim) showed as light grey because of an import setting.

### Changed
- The automatic test driver is now the AI racing driver and follows the racing line: test laps are faster and within track limits (Hillcrest Realistic about 1:18, previously 1:26).
- Driving mode can't be switched during a race; reset is disabled during the countdown.
- Menu has an Event choice (Time Trial / Race) with race options.
- **Car look closer to Gran Turismo 1** (director feedback: "looks like a toy"): rounded, smooth-shaded body edges instead of sharp ones, deep crimson default paint, and soft blurry reflections (sky above, ground below) instead of a hard shiny horizon line.

### Requirements
- Director decisions: **fictional car makers with parody names** (D-013); **track roster includes real circuits and homage tracks** (D-014). Superseded items recorded in GAME_DESIGN.

### Technical
- Racing line uses curvature-averaging smoothing (K1999-style), opening the tightest corners from 21 → 32 m radius (Hillcrest) and 31 → 51 m (Canyon) (D-016).
- Car model built from a profile extrusion and one texture atlas painted by `tools/generate_car_texture.gd` (D-015).
- 20 automated tests, including racing line, AI overtaking and full 6-car races in both modes (all pass; 0 car contacts in the Hillcrest race).

## 2026-12-25 — Tracks, lap timing, tuning panel, handling stability

### Added
- Main menu: choose track (Test Area, Hillcrest Circuit, Sunset Canyon Rush) and driving mode, then DRIVE. Esc in-game returns to the menu.
- Track system (D-011): tracks are described as data (a path of points with elevation and banking) and built automatically: road, kerbs, run-off, walls, scenery, start gantry.
- Two first tracks: **Hillcrest Circuit** (Realistic-style: hills, esses, chicane, hairpin, grass run-off) and **Sunset Canyon Rush** (Arcade-style: wide desert road, banked U-turns, a big jump, gravel run-off).
- Surface types: tarmac, kerb, grass, gravel — each with its own grip and drag.
- Lap timing: current/last/best lap, 8 checkpoints (shortcuts don't count), track limits in Realistic mode (all four wheels off the track invalidates the lap).
- In-game tuning panel (F2): sliders for tyres, steering, power, aero, suspension and assists; changes apply instantly; save to the car file, revert, or copy values.
- Automatic test driver (D-012) used by the test suite to drive full laps and catch handling regressions.
- Reset (R) now places the car back on the track at the nearest point.

### Fixed
- **Car went out of control above ~40 km/h** (director report): steering lock is now limited to what the tyres can use at speed, traction control protects grip while cornering, the Realistic setup leans slightly toward understeer, and Arcade drifts only start on clear intent (D-010).
- Spinning when braking into corners: rear brakes no longer lock before the fronts, and tyre grip responds more naturally to load.
- Car kept turning on its own under throttle: drive force is now shared evenly across each axle.
- Arcade jump landings: no more nose-dives or bottoming out (car aligns to the ground in the air, softer landing, more suspension travel).
- Barriers intruding onto the road on tight corners.

### Requirements
- Future scope added as **Confirmed — future** (not to be built yet): car shop by maker with currency and free test drives; missions with bronze/silver/gold medals and money rewards; PS1-style textured car models; story mode with races around the world, each with a set mode; wonky cars; car damage; diverse tracks and conditions (day/night, weather, natural events, real/fictional/homage tracks). Roadmap extended with M7–M15; new open questions D-OPEN-15…19.

### Technical
- 17 of 17 automated tests pass, including quick-steer tests at 40–130 km/h in both modes and automatic full laps on both tracks.
- Screenshots verified: menu, Hillcrest with tuning panel, Canyon in Arcade.

## 2026-12-24 — First playable prototype

### Fixed
- Car accelerated far too slowly and topped out around 110 km/h: Godot's default body damping was acting as hidden extra drag. Now disabled for cars; our own drag model applies.
- Car stayed stuck in 1st gear in a permanent wheelspin: wheelspin now raises engine revs (so the gearbox shifts up), and grip fades gradually instead of dropping at once.
- Car crept slowly when standing still: added a parking hold.
- Arcade drift didn't end after straightening the steering: drift now steers toward an angle chosen by your steering, and rear grip returns as you centre it.
- Visuals: wheels were hidden inside the body; road colours were washed out; fog hid the sky; speed and gear readouts overlapped.

### Changed
- Placeholder car slightly narrower body / wider track so the wheels show.
- Telemetry shows "Forward speed" and "Drift angle".

### Technical
- All 12 automated tests pass; braking test now measures true stopping distance.
- Rendering verified with screenshots on the dev machine (Vulkan, Forward+).

## 2026-12-24 — Initial setup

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
