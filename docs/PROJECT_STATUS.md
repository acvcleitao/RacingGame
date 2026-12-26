# Project Status

_Last updated: 2026-12-26_

## Current development phase

**Early development: playable races against AI; vertical slice (M6) in progress.** M1–M5 are built; the director play-tested them on 2026-12-25 and the director's feedback (handling, drift, gearbox, crashes, scenery, reflections) has been acted on. M6 is In Progress: textured car, CRT filter, Gran Turismo-style scenery, scenery reflections, car sound, a wrong-way warning, a new HUD (rev dial, track map) and a four-car roster with car select are built. Music will come from the director (D-022). Future scope (shop, missions, story, damage, wonky cars, track diversity) is recorded as M7–M15 and will not start before M6.

## Most recently completed milestone

None fully completed. M0 is Awaiting Validation. M1–M5 need the director's play-test before they can be completed (see [ROADMAP.md](ROADMAP.md)).

## Current active task

The director play-tests the new braking boards and tyre stacks (M6-23) and control remapping (M6-24), the glowing driving-line red, settings and volume (M6-22), the smooth sky, pause menu, pit building and sponsor bridge (M6-15, M6-20, M6-21), the Realistic driving line, tyre marks, relief, grandstands and forest walls (D-026), plus the darker palette, blob shadows and looped car sound (D-025).

## Features already implemented

These are built and covered by automated tests, but **not yet verified by play-test**:

- **Scenery (Gran Turismo style):** sprite trees that face the player, textured grass/asphalt/concrete, catch fences, sponsor boards, steel start gantry, painted 360° skies; desert mesas, shrubs and cacti on the Canyon.
- **Car sound:** engine, tyre squeal, wind and crash sounds, heard in 3D for every car.
- **Cars:** four cars to choose from in the menu, each with its own shape and character (names approved, D-024): Toyoda Celibra GT (rear-drive coupe), Hondo Civvy SR (front-drive hatch), Mitsubashi Lancet GSX (4WD turbo saloon), Fjord Mustanger GT (V8 muscle car). AI opponents drive a mix of these cars (D-024).
- **HUD:** rev-counter dial with speed and gear, track map with all cars, position/lap/times; wrong-way warning (arrow + beep after 2 s going the wrong way).
- **Crashes:** big impacts throw the car into the air and a tumble (both modes).
- **Main menu:**
  - choose a track, a driving mode, a car (with a turning 3D preview) and an event (Time Trial or Race);
  - race options: 3/5/7 opponents, 1/3/5 laps, Easy/Medium/Hard;
  - CRT filter on/off.
- **Races against AI:**
  - standing start with a 3-2-1-GO countdown;
  - live position and laps;
  - a results screen with gaps and best laps;
  - Enter starts the race again;
  - a cool-down lap after you finish.
- **AI drivers:**
  - follow a racing line and brake for corners;
  - overtake on the side with more room and avoid cars alongside;
  - recover after an incident;
  - no rubber-banding.
- **Tracks:** three driving locations: Test Area, Hillcrest Circuit and Sunset Canyon Rush. They are built from data, with kerbs, run-off, walls, scenery and surfaces that grip differently.
- **Lap timing:** checkpoints stop shortcuts, and track limits apply in Realistic mode.
- **Car:**
  - a textured PS1-era-style coupe, with paint and rim colours that can change per car;
  - since the "looks like a toy" feedback: rounded edges, smooth shading and deep crimson paint;
  - the paint, glass and rims reflect the track's own sky, hills and trees.
- **Vehicle simulation:** Realistic (now grippier and more responsive) and Arcade handling models; Arcade adds kart-style hold-to-drift with a release boost, air control and soft landings; 6-speed gearbox.
- **CRT filter:** subtle scanlines, curvature and vignette over the whole game. It is on by default, and the setting is saved.
- **Tools and views:**
  - tuning panel (F2);
  - cameras;
  - HUD;
  - telemetry (F1);
  - help (H);
  - reset (R).
- **Automated tests:** 24 of 24 pass (new: wrong-way warning; every car is stable, survives steering taps and laps Hillcrest cleanly).
  - Full laps in both modes are within track limits.
  - Drifts last while the button is held; the gearbox shifts down mid-drift; a 162 km/h wall hit throws the car about 9 m up.
  - The AI overtakes without contact.
  - Full 6-car races finish in both modes, with no car moving on the grid during the countdown.

## Features awaiting validation

- M0 documentation set: director review.
- Driving feel in both modes: director play-test.
- Tracks, lap timer, menu and tuning panel: director play-test.
- Races and AI behaviour (M5-10): director play-test.
- Revised car look and reflections (M6-01, M6-04), CRT filter strength (M6-02), new scenery (M6-03) and car sound (M6-05): director approval.
- New handling: Realistic turning, hold-to-drift (calmer turn rate, D-024), gearbox, crash launch: director play-test.
- Wrong-way warning (M6-07), new HUD (M6-08), four cars and car select (M6-09, M6-10), mixed-car AI fields (M6-11): director play-test and approval.
- Darker palette (M6-12), blob shadows and looped car sound (M6-13): director approval.
- Sky, scan lines, driving line, tyre marks, relief, grandstands and forest walls (M6-15 – M6-19), pause menu (M6-20), pit building and sponsor bridge (M6-21), settings and volume (M6-22), braking boards and tyre stacks (M6-23), control remapping (M6-24): director play-test and approval.
- Gamepad controls: not tested, because there is no controller in the dev environment.

## Known issues

- AI cars still touch lightly now and then in races (about 4 light contacts per test race), never hard enough to launch a car.
- Buildings, boards and the start gantry no longer cast shadows (real-time shadows off, D-025).
- Canyon jump landings still give one noticeable jolt.
- Car sound is now made of looped samples (D-025) and needs the director's ear; it may sound slightly different from before. Music will come from the director (D-022).
- Live tuning in F2 changes the shared car data, so AI cars of the same model change too.
- Windows Git needs a per-command `safe.directory` exception for this WSL folder. This affects the dev environment only.

## Fixed this session

- Double-tapping the drift button made the car jump (assist speed changes were read as a crash).
- Game getting slow: real-time shadows and per-sample sound replaced by period tricks (about 150 → 430 fps in an 8-car race).
- Tyre squeal sounding like a siren.
- Automatic gearbox not shifting down while drifting.
- AI could drift back into a car it was overtaking.
- Earlier today: cars rolling backwards on the grid during the countdown; road sections sinking below the grass.

## Next planned task

1. Act on the director's play-test of today's changes.
2. Continue M6: integrate the director's music when ready; a finished track per mode (with the new painted-image scenery); more front-end polish (gamepad button remapping); a performance rating for AI cars once faster or slower cars are added.
3. Later (M13 and new tracks): very varied courses — beach, mountains, caverns, bridges, tunnels, abandoned railway, old towns, neon city (X-03).

## Open questions for the director

See [DECISIONS.md](DECISIONS.md#open-decisions):

- D-OPEN-11: rubber-banding in Arcade races;
- D-OPEN-08: how far to push PS1-style effects beyond the CRT filter;
- D-OPEN-17: story structure;
- D-OPEN-18: where wonky cars can be used.

## Last documentation update

2026-12-26: braking boards and tyre stacks (M6-23); control remapping (M6-24). 2026-12-25: brighter driving-line red, settings and volume (D-027); smooth sky, pause menu, pit building and sponsor bridge; director requests D-026 (sky, driving line, tyre marks, relief, grandstands, forest walls; track variety requirement); third play-test (D-025 period techniques and darker palette, drift-tap jump fix, performance); director answers recorded (D-024: names approved, mixed AI fields, drift boost kept, calmer drift); wrong-way warning, new HUD, car roster and car select (D-023); music by the director (D-022); second retune of drift and Realistic grip; earlier: play-test feedback (D-018 handling/drift/gearbox, D-019 crashes), GT-style scenery and reflections (D-020), car sound (D-021); earlier: races vs AI, CRT filter.
