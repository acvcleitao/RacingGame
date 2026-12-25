# Project Status

_Last updated: 2026-12-25_

## Current development phase

**Early development: playable races against AI.** M1–M4 (foundation, driving, two handling models, tracks and timing) are built and waiting for the director's play-test. M5 (races against AI) is built and is Awaiting Validation. Early M6 work has started: the first textured car and a CRT screen filter. Future scope (shop, missions, story, damage, wonky cars, track diversity) is recorded as M7–M15 and will not start before M6.

## Most recently completed milestone

None fully completed. M0 is Awaiting Validation. M1–M5 need the director's play-test before they can be completed (see [ROADMAP.md](ROADMAP.md)).

## Current active task

The director reviews the revised car look (M6-01) and the CRT filter (M6-02), and play-tests races (M5-10).

## Features already implemented

These are built and covered by automated tests, but **not yet verified by play-test**:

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
  - since the "looks like a toy" feedback: rounded edges, smooth shading, deep crimson paint and soft reflections in the Gran Turismo 1 spirit.
- **Vehicle simulation:** Realistic and Arcade handling models; Arcade adds drift, air control and soft landings.
- **CRT filter:** subtle scanlines, curvature and vignette over the whole game. It is on by default, and the setting is saved.
- **Tools and views:**
  - tuning panel (F2);
  - cameras;
  - HUD;
  - telemetry (F1);
  - help (H);
  - reset (R).
- **Automated tests:** 20 of 20 pass.
  - Full laps in both modes are within track limits.
  - The AI overtakes without contact.
  - Full 6-car races finish in both modes, with no car moving on the grid during the countdown.

## Features awaiting validation

- M0 documentation set: director review.
- Driving feel in both modes: director play-test.
- Tracks, lap timer, menu and tuning panel: director play-test.
- Races and AI behaviour (M5-10): director play-test.
- Revised car look (M6-01) and CRT filter strength (M6-02): director approval.
- Gamepad controls: not tested, because there is no controller in the dev environment.

## Known issues

- On Sunset Canyon Rush the starting grid sits on the banked final U-turn, which looks awkward. AI cars still touch occasionally there (8 light contacts in a 2-lap test race; 0 on Hillcrest).
- Arcade handbrake drifts can overshoot the intended maximum angle (about 56° against a target of 45°). This waits on play-test feedback.
- Canyon jump landings still give one noticeable jolt.
- The automatic gearbox short-shifts into 2nd quickly from a standing start.
- AI cars use the same car and tuning as the player, so live tuning in F2 changes them too.
- Windows Git needs a per-command `safe.directory` exception for this WSL folder. This affects the dev environment only.

## Fixed this session

- Cars "facing the wrong way" in the last demo: on the grid, the cars were rolling backwards in reverse gear during the countdown. This is fixed and now covered by a test.
- Road sections sank below the grass near hills and banked corners. This was the real cause of the earlier "invalid laps" issue.

## Next planned task

1. Act on the director's feedback on the car look, the CRT filter and races.
2. Move the Canyon start off the banked turn.
3. Continue M6: sound, more cars with parody makers (D-013), and a settings screen.

## Open questions for the director

See [DECISIONS.md](DECISIONS.md#open-decisions):

- D-OPEN-11: rubber-banding in Arcade races;
- D-OPEN-08: how far to push PS1-style effects beyond the CRT filter;
- D-OPEN-17: story structure;
- D-OPEN-18: where wonky cars can be used.

## Last documentation update

2026-12-25: races vs AI (M5), textured car revised toward the GT1 look, CRT filter (D-017), road and countdown fixes.
