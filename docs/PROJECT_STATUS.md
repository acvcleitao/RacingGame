# Project Status

_Last updated: 2026-12-25_

## Current development phase

**Early development: playable races against AI; vertical slice (M6) in progress.** M1–M5 are built; the director play-tested them on 2026-12-25 and the director's feedback (handling, drift, gearbox, crashes, scenery, reflections) has been acted on. M6 is In Progress: textured car, CRT filter, Gran Turismo-style scenery, scenery reflections and car sound are built. Future scope (shop, missions, story, damage, wonky cars, track diversity) is recorded as M7–M15 and will not start before M6.

## Most recently completed milestone

None fully completed. M0 is Awaiting Validation. M1–M5 need the director's play-test before they can be completed (see [ROADMAP.md](ROADMAP.md)).

## Current active task

The director play-tests the changes made from that feedback: Realistic turning (M3-12), hold-to-drift (M3-04), gearbox (M3-13), crashes (M3-14), new scenery and reflections (M6-03, M6-04), car sound (M6-05).

## Features already implemented

These are built and covered by automated tests, but **not yet verified by play-test**:

- **Scenery (Gran Turismo style):** sprite trees that face the player, textured grass/asphalt/concrete, catch fences, sponsor boards, steel start gantry, painted 360° skies; desert mesas, shrubs and cacti on the Canyon.
- **Car sound:** engine, tyre squeal, wind and crash sounds, heard in 3D for every car.
- **Crashes:** big impacts throw the car into the air and a tumble (both modes).
- **Main menu:**
  - choose a track, a driving mode and an event (Time Trial or Race);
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
- **Automated tests:** 22 of 22 pass.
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
- New handling: Realistic turning, hold-to-drift (and whether to keep the release boost), gearbox, crash launch: director play-test.
- Gamepad controls: not tested, because there is no controller in the dev environment.

## Known issues

- AI cars still touch lightly now and then in races (about 4 light contacts per test race), never hard enough to launch a car.
- Drift and Realistic grip were retuned after the second play-test (lighter drift, more grip); both need another play-test.
- Canyon jump landings still give one noticeable jolt.
- Car sound is synthesised and needs the director's ear (tyre squeal reworked after the "siren" feedback). Music will come from the director (D-022).
- AI cars use the same car and tuning as the player, so live tuning in F2 changes them too.
- Windows Git needs a per-command `safe.directory` exception for this WSL folder. This affects the dev environment only.

## Fixed this session

- Tyre squeal sounding like a siren.
- Automatic gearbox not shifting down while drifting.
- AI could drift back into a car it was overtaking.
- Earlier today: cars rolling backwards on the grid during the countdown; road sections sinking below the grass.

## Next planned task

1. Act on the director's play-test of today's changes.
2. Continue M6: integrate the director's music when ready, HUD and front-end polish (garage / car select), more cars with parody makers (D-013).

## Open questions for the director

See [DECISIONS.md](DECISIONS.md#open-decisions):

- D-018: keep the speed boost after a drift?
- D-OPEN-11: rubber-banding in Arcade races;
- D-OPEN-08: how far to push PS1-style effects beyond the CRT filter;
- D-OPEN-17: story structure;
- D-OPEN-18: where wonky cars can be used.

## Last documentation update

2026-12-25: play-test feedback (D-018 handling/drift/gearbox, D-019 crashes), GT-style scenery and reflections (D-020), car sound (D-021); earlier: races vs AI, CRT filter.
