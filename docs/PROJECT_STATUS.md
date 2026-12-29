# Project Status

_Last updated: 2026-12-29 (D-082 real-road Tribute tracks, exact Monza/Spa/Laguna Seca, director's Mid-Field layout)_

## Current development phase

**Early development, content-rich build.** The director approved all work up to and including D-062 on 2026-12-28 ("Earlier work is done and tested"): handling, races and AI, careers, shop, missions, story (both seasons), damage, wonky cars, weather, hazards and time of day, the new menus, 26 tracks, the HD console look. Those tasks are Completed in the [task tracker](TASK_TRACKER.md).

## Most recently completed milestone

**M6 — Vertical Slice** (2026-12-26, D-029) is the last milestone formally closed. The work of M7–M14 and most of M16 was approved on 2026-12-28; [ROADMAP.md](ROADMAP.md) shows which milestones are now complete.

## Current active task

**2026-12-29:** project IP rule removed (D-079); all 38 Tribute layouts reworked toward their originals' signature moments (D-081); real-road rebuilds of 17 location Tributes, exact Monza/Spa/Laguna Seca and the director's Mid-Field layout (D-082) and 16 director layouts (D-083) built, awaiting play-test; 15 more Tributes and 7 more real circuits built; 29 more cars built (117 cars, D-080).

**Play-test fixes (D-078):** original names beside the Tribute badge and on real circuits, pause menu fits, Tow Matter's hook built; McKween, Beetles and DeLoreans being reshaped.

**Director batch 3 of 2026-12-28 (D-071…D-074)**: Garage with upgrade parts, paint colours, finishes and decals (D-071); joke parts that raise prize money and loot crates with 38 cosmetics (D-072); 16 more Tribute tracks with missions, dirt roads, Skyway and Cape fixes (47 tracks, D-073); 26 more classic-roster cars, body rework and electric-car sound (54 cars, D-074). Built; awaiting the director's play-test. Seven real circuits under made-up names (54 tracks, D-075). 34 more cars including iconic, off-road, electric and film cars with their own effects and KITT's voice (88 cars, D-076, D-077; film cars to review before any release).

**Director batch 2 of 2026-12-28 (D-068…D-070)**: Quick Race in steps (Race → Car → Race!), player 2's own car and the shared keyboard (arrow keys), controller remapping, licence tests (C/B/A), braking guide; car flaws fixed and new cars, 5 new tracks with missions (31 tracks) and 6 new cars (28 cars) (D-069, D-070). Built; awaiting the director's play-test.

**Director batch of 2026-12-28 (D-063…D-066)**, built and awaiting the director's play-test:
- CRT effect on by default; "GT" monogram on the Tribute badge (director exception to the IP rule, to review before any release).
- Career races roll their weather, time of day and hazards, shown before the race, with a bigger prize for harder conditions.
- Controller support everywhere (rumble, stick response, pad layout) and 2-player split screen in quick races (Player 2 in the same car, painted yellow).
- Scenery pass for the HD look (road, leaves, tree line).
- Car pass (D-058): the other cars rebuilt with painted textures after the Skyrider.
- Cleaner race screen (D-067): controls list only briefly, fading info line, driving line off by default.
- From the scope (Claude's choice): performance rating per car with closer quick-race fields, 4-round championships, reverse layouts.

## Features already implemented

These are built and covered by automated tests. The M6 items among them were approved by the director on 2026-12-26 (see TASK_TRACKER):

- **Slice tracks (D-028):** Hillcrest Circuit (Realistic) and Sunset Canyon Rush (Arcade, now with a rock tunnel through a mesa and painted canyon cliffs); start lights on the gantry follow the countdown.
- **Scenery (Gran Turismo style):** sprite trees that face the player, textured grass/asphalt/concrete, catch fences, sponsor boards, steel start gantry, painted 360° skies; desert mesas, shrubs and cacti on the Canyon.
- **Car sound:** engine, tyre squeal, wind and crash sounds, heard in 3D for every car.
- **Cars:** four cars to choose from in the menu, each with its own shape and character (names approved, D-024): Toyoda Celibra GT (rear-drive coupe), Hondo Civvy SR (front-drive hatch), Mitsubashi Lancet GSX (4WD turbo saloon), Fjord Mustanger GT (V8 muscle car). AI opponents drive a mix of these cars (D-024).
- **HUD:** rev-counter dial with speed and gear, track map with all cars, position/lap/times; wrong-way warning (arrow + beep after 2 s going the wrong way).
- **Crashes:** big impacts throw the car into the air and a tumble (both modes).
- **Story mode (M10, awaiting play-test):** five chapters, 15 events, rival Dario Vance, world map, own save and garage.
- **New content (awaiting play-test):** 10 cars from 7 makers, each with its own lights, rims and livery; 13 tracks including Seaside Highway (sunset), Alpine Pass (mountainside, windowed gallery), Neon Boulevard (night city), Corkscrew Hills Raceway and the D-035 batch (speedway, forest hills, old town, parkland and forest real circuits), Castello Borgo and Azores (D-036).
- **Missions (M9, approved):** four per career, medals with rewards, lent cars, missions screen.
- **New menu look (approved):** slanted buttons, dark panels, moving background, footer hints.
- **Car shop (M8, approved):** browse by maker, buy with confirmation, free test drives; first prices are a proposal.
- **Careers (M7, approved):** title screen with Quick Race and one career per mode; starter car, money, race prizes, time-trial bonuses, garage, automatic saving with backup.
- **Main menu:**
  - choose a track, a driving mode, a car (with a turning 3D preview) and an event (Time Trial or Race);
  - race options: 3/5/7 opponents, 1/3/5 laps (Azores 2/3), Easy/Medium/Hard;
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
  - rubber banding that helps the player less on harder levels (D-034); slipstream for every car.
- **Tracks:** three driving locations: Test Area, Hillcrest Circuit and Sunset Canyon Rush. They are built from data, with kerbs, run-off, walls, scenery and surfaces that grip differently.
- **Lap timing:** checkpoints stop shortcuts; grass no longer invalidates a lap; GT-style split times at every section marker (D-034).
- **Car:**
  - a textured PS1-era-style coupe, with paint and rim colours that can change per car;
  - since the "looks like a toy" feedback: rounded edges, smooth shading and deep crimson paint;
  - the paint, glass and rims reflect the track's own sky, hills and trees.
- **Vehicle simulation:** Realistic (now grippier and more responsive) and Arcade handling models; Arcade adds kart-style hold-to-drift with a release boost, air control and soft landings; 6-speed gearbox.
- **CRT filter:** subtle scanlines, curvature and vignette over the whole game. On by default again (D-063); the setting is saved.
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

- The D-063…D-066 batch above (director play-test).
- D-068…D-074: Quick Race steps, licences, remapping, braking guide, car fixes, garage, crates, joke parts, new tracks and cars.
- Gamepad and split screen on a real controller (none attached in the dev environment; covered by automated tests).
- M0 documentation set: director review.

## Known issues

- AI cars still touch lightly now and then in races (about 4 light contacts per test race), never hard enough to launch a car.
- Buildings, boards and the start gantry no longer cast shadows (real-time shadows off, D-025).
- Canyon jump landings still give one noticeable jolt.
- Car sound is now made of looped samples (D-025) and needs the director's ear; it may sound slightly different from before. Music will come from the director (D-022).
- Live tuning in F2 changes the shared car data, so AI cars of the same model change too.
- Corkscrew Hills Raceway, Royal Parkland Autodrome and Ardennes Forest Circuit follow real circuits from memory and public descriptions only; they should be checked against real maps.
- The D-052 and D-053 tracks have missions but are not in story mode yet.
- Career rivals are matched on the stock car, so upgraded cars make career races easier (D-071).
- Kasumi Avenue's daytime towers show lit windows; Montevento's road is pale; a few Costa Limonara houses sit slightly off the slope.
- New Tribute tracks are not in story mode yet.
- The hazards test was flaky in full runs; it now uses a fixed random seed.
- Batmobeel rocket and KITT turbo jump usable in normal races (AI does not use them).
- Mission medal times were measured before the heavier Realistic feel and new grass drag; Realistic targets may now be a little harder (balancing deferred, D-031).
- Windows Git needs a per-command `safe.directory` exception for this WSL folder. This affects the dev environment only.

## Fixed this session

- Car textures: lamps, grilles, plates and black trim on 21 cars were recoloured at import (alpha-border fix); now shown as painted.
- Double-tapping the drift button made the car jump (assist speed changes were read as a crash).
- Game getting slow: real-time shadows and per-sample sound replaced by period tricks (about 150 → 430 fps in an 8-car race).
- Tyre squeal sounding like a siren.
- Automatic gearbox not shifting down while drifting.
- AI could drift back into a car it was overtaking.
- Earlier today: cars rolling backwards on the grid during the countdown; road sections sinking below the grass.

## Next planned task

1. Director play-test of the D-063…D-066 batch, with a controller and in split screen.
2. Candidates from the scope (Proposals): the director's music when ready (X-04), new tracks in story mode, licence locks if wanted (D-OPEN-24), M15 release preparation.
3. Balancing of prices, prizes and targets (D-OPEN-19, deferred by the director).

## Open questions for the director

See [DECISIONS.md](DECISIONS.md#open-decisions):

- D-OPEN-24: should licences lock career races?
- D-OPEN-13 now also covers the film and cartoon cars (D-076).
- D-OPEN-19: car prices and rewards (balancing, deferred).
- D-OPEN-13: distribution intent; it decides whether the Tribute "GT" monogram (D-063) and the real-circuit tracks need changes before release.

## Last documentation update

2026-12-28: D-071…D-074 (garage, upgrades, paint, decals, joke parts, crates, 16 Tribute tracks, 26 cars, electric cars). 2026-12-28: earlier work approved; D-063…D-066 (CRT default, Tribute monogram, career conditions, controller and split screen, scenery and car pass, PR, championships, reverse). 2026-12-28: Classic TV picture and Skyrider round 2 (D-059); car pass, first car (D-058). 2026-12-27: period lighting, trees and crowds (D-055); sharper picture and detailed textures (D-054); Tribute tracks (D-053); eight new tracks (D-052); swinging doors, event conditions, PS1 picture, content batch 1 (D-051); doors, assists, damage rules and wonky cars confirmed (D-050); more damage and new menus (D-048), time of day (D-049); weather and hazards (D-047); damage rework and taller waterfall (D-046); M12 wonky cars (D-045); M11 car damage (D-044); D-043 (fewer banners, Azores laps, waterfall formation); D-042 (sponsor banners on all tracks, Azores corner exits, cliff edges, natural waterfall); D-041 (Azores glen and waterfall, dips fixed, steeper serpentine); D-040 (lamps light cars, softer brake lights, Azores serpentine); D-039 (reflections keep car colour, Azores v4); D-038 (car light reflections, brake lights, Castello aqueducts, Azores v3; Alpine and Ardennes approved); second track feedback round D-037 (Alpine, Neon brands, Ardennes, medieval Borgo with variable width, Azores v2); feedback batch D-036 (sections, rain, track reworks, Castello Borgo, Azores); five new tracks (D-035, resolves D-OPEN-20). Director feedback batch D-034 (driving, tracks, cars; GT copying declined). Story mode (M10), 6 cars, 3 tracks (D-033). 2026-12-26: missions (M9) and menu look; shop approved (D-032); car shop (M8); careers approved (M7, D-031); careers built; countdown beeps; M6 completed, M7 next (D-029); director approved the slice features (D-028); start lights; Canyon tunnel and cliffs; braking boards and tyre stacks (M6-23); control remapping (M6-24). 2026-12-25: brighter driving-line red, settings and volume (D-027); smooth sky, pause menu, pit building and sponsor bridge; director requests D-026 (sky, driving line, tyre marks, relief, grandstands, forest walls; track variety requirement); third play-test (D-025 period techniques and darker palette, drift-tap jump fix, performance); director answers recorded (D-024: names approved, mixed AI fields, drift boost kept, calmer drift); wrong-way warning, new HUD, car roster and car select (D-023); music by the director (D-022); second retune of drift and Realistic grip; earlier: play-test feedback (D-018 handling/drift/gearbox, D-019 crashes), GT-style scenery and reflections (D-020), car sound (D-021); earlier: races vs AI, CRT filter.
