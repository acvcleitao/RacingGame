# Project Status

_Last updated: 2026-12-28 (D-062 HD console look rolled out to the whole game)_

## Current development phase

**Early development: vertical slice (M6) completed; progression (M7–M9) approved; story mode (M10) with new cars and tracks built, awaiting play-test.** M1–M5 are built and were play-tested by the director on 2026-12-25. The director approved and closed M6 on 2026-12-26 (D-029): cars, scenery, HUD, menus, settings, driving line, tyre marks, controls and both slice tracks (Hillcrest Circuit for Realistic, Sunset Canyon Rush for Arcade). The director's music moves to the backlog (X-04). M7 (careers, money, garage) was approved the same day (D-031) and M8, the car shop, is built.


## Most recently completed milestone

**M6 — Vertical Slice** (2026-12-26, D-029). M0 is Awaiting Validation; M1–M5 still need formal completion against their criteria (see [ROADMAP.md](ROADMAP.md)).


## Current active task

**D-062 — HD console look everywhere** (director: "apply it everywhere since it looked amazing"): every race, test drive and the menu car preview now use the HD console look. Tree pop-in removed (trees stay 3D at any distance); night tracks lose the camera-flash effects (white screen flashes, hard-blinking bulbs, oversized lamp flares), Neon Boulevard first. Awaiting the director's play-test in races.

**D-061 — new visual direction** (director, with GT1/GT2 emulator screenshots: "it's not pixelized, it's low poly… revamp the entire visuals"): the target is now the period game as an emulator shows it at high resolution — low-poly shapes, high-quality textures, full resolution, no pixelation. First pass built as **HD console** (benchmark look 5): smooth detailed textures, period lighting and haze, punchier colour, shiny car paint and the hard dark shadow under the car. Awaiting the director's review; next, the scenery pass (forest walls, banners, road). The pixel looks (PS1 render, Classic TV) remain as options.

**D-060** (director request: "build it: widescreen, sharp HUD, light TV softness"): the **PS1 render** is on the visual benchmark (Settings → visual benchmark, F1 to the fourth look). The track and cars are drawn with the console's own rules (240 lines widescreen, pixel-snapped corners, warping textures, small unsmoothed textures, per-corner lighting, 15-bit colour with the console dither on shaded surfaces), with a sharp HUD and light TV softness; new picture preset **PlayStation**. Awaiting the director's review; races keep the current look until approval.

**D-059** (director feedback with a GT1 screenshot): new **Classic TV** picture preset (TV softness: the low-resolution picture blended like a period TV instead of hard pixels) and a closer period finish on the cars (bright sheen on top surfaces, near-black glass); the Skyrider's wheels now fill the arches, with a higher waistline and new bright five-spoke rims. Awaiting review; open question D-OPEN-23 (Classic TV as the default picture?).

**M16 car pass (D-058)**: the first car, the Nissun Skyrider, has a new body and texture modelled after the real mid-90s coupé in the GT1 roster (no GT assets), awaiting the director's review before the other cars follow. On the way, a texture import setting that washed out lamps, grilles and plates on 21 cars was fixed.

**M16 iteration 2 (D-057)** is built on the benchmark and awaiting the director's review: calmer painted skies per environment and weather, low-poly and cut-out trees in clumps, texture-based barriers, fence and stands, lower-resolution asphalt with a worn verge, restrained colour, simpler car reflections and tinted glass; CRT off by default and separate from the presets. F1 in the benchmark cycles v0.1 / iteration 1 / iteration 2.

**M16 Visual Overhaul (D-056)** is in progress: the style guide, picture presets (Enhanced default, Authentic, Modern, Custom) and the visual benchmark scene are built. The first pass of the new look is on the benchmark (F1 switches v0.1 / new): painted sky and distant hills (overcast in rain), textured road, kerbs and edge lines, matt period lighting in full colour, chunkier rain; as fast as v0.1 (Authentic preset faster). Awaiting the director's comparison; next: vegetation, terrain, barriers and transitions, then period imperfections.

D-055 is built and awaiting play-test: period lighting with the PS1 picture on (no film tone curve, livelier colour, depth-cue fog with a crisp foreground, per-vertex lighting on the track, gentle texture swim) and more realistic trees and crowds.

D-054 (director feedback on the picture) is built and awaiting play-test: the PS1 picture is now Sharp by default (480 lines, lighter dithering, finer wobble; Classic 240 and Off in Settings) and ground and wall textures have four times the detail.

D-053 is built and awaiting play-test: 5 Tribute tracks (26 in all) — Lakeshore Grand Prix (sunny lakeside circuit with big grandstands), Bayview Heights (daytime hillside city, square corners and crests), Sentinel Valley (glacier valley under granite cliffs, tunnel), Via Notturna (night streets of an old capital) and Midtown Grid (city blocks between skyscrapers at dusk) — in their own "Tribute tracks" group with a TRIBUTE badge on the overview, and a race mission each (43 missions). The GT logo was not used on the badge (IP rule); see D-OPEN-22.

D-052 is built and awaiting play-test: 8 new original tracks (21 in all) — Palm Bay Seafront (seaside, day), Redrock Mesa (desert with tunnel and volcano), Harbour Lights (night city), Greenvale Park (pine parkland, rain), Vineyard Hills (hill town), Frostpeak Ring (snowy mountains), Dusty Ridge (open desert, sunset) and Nightwood (forest at dusk) — each with a race mission (38 missions).

D-051 is built and awaiting play-test:
- Doors carry their window, swing, shut again and wear off their hinges.
- Missions and story events have their own weather, time of day and hazards.
- PS1 picture on by default (Settings switch): 240 lines, 15-bit colour, dithering, vertex wobble; sharper car reflections.
- M14 content batch 1: 22 cars (12 new), 30 missions (22 new), story season two (10 chapters).

D-048 and D-049 are built and awaiting play-test:
- More car damage: the hood and trunk lid spring open and tear off in a big crash, windows crack and shatter, lamps smash, mirrors dangle before falling off.
- Much harsher wheel damage: a broken wheel comes off and the car grinds along on the hub.
- New menus: the setup screen has Track, Car and Race tabs with a circuit map, a grouped car list with stat bars and a summary line. The shop is one grouped list. Everything fits 1280×720.
- Time of day for quick races: Day, Dusk or Night on any track.

M13 weather and hazards (D-047) are built and awaiting play-test. Quick races offer:
- weather: the track's own, Clear, Rain, Thunderstorm, Snow or Sandstorm, each with less grip and shorter visibility;
- hazards: earthquakes with boulders rolling onto the road, and volcano eruptions with lava bombs at Azores and Sunset Canyon Rush.

The design is a Proposal. Missions and story events now set their own weather, time of day and hazards (D-051).

M12 wonky cars (D-045) are built and awaiting play-test: Bonkers Bullet (rocket), Hopper (jump and glide) and Kaboom (explosion, spiked wheels) in Arcade quick races, on the new "Wonky ability" key (F / gamepad B). The design is a Proposal; Arcade only was confirmed by the director (D-050).

M11 car damage (D-044, reworked by D-046 after director feedback) is built and awaiting play-test. It covers:
- damage by component (engine, radiator, gearbox, four wheels, four bodywork sides), each changing power, top speed, shifting, grip or drag;
- a body that bends and dents where it is hit, with mirrors, wing, scoop and bumpers that come off;
- scrape marks from every contact, new steam, smoke and fire;
- a HUD component diagram with messages;
- the On/Off setting and repair bills.

The component design is a Proposal; the rules were confirmed by the director (D-050). Doors now spring ajar and come off too (D-050).

Driving assists (M3-07, D-050 Proposal): Settings has ABS and Traction control (Car default / On / Off) for the player's car.

D-046 also makes the Azores waterfall 56 m tall, off the edge of a wooded plateau, and visible from the approach.

D-043 is built and awaiting play-test: fewer sponsor banners (start straight and big corners only), Azores with 2 or 3 laps per race, a smooth last switchback exit and a waterfall in a large basalt escarpment.

D-042 is built and awaiting play-test: sponsor banners with fictional international and Portuguese brands along the barriers of every track; Azores with smooth switchback exits, cliff-edge stretches over the lake and a more natural waterfall.

D-041 is built and awaiting play-test: Azores without the terrain dips, the glen with a waterfall and dense forest (checkpoints 8–12) and a steeper serpentine (top about 212 m).

D-040 is built and awaiting play-test: street lamps light the cars, softer brake lights, and Azores with a serpentine climb in the first section and a long descent to the village in the second (10.3 km, about 4 min 43 s a lap).

D-039 is built and awaiting play-test: car reflections no longer change the car colours, and Azores has a 9.8 km layout with a clear climb (switchbacks, S-bends) and a long descent. Open point for the director: Azores laps take about 4 min 16 s.

D-038 is built and awaiting play-test: cars reflect neon and lamps on night tracks, brake lights work at night, Castello Borgo has a grey stone road and aqueducts, and Azores has a new route (start before a long curved bridge, climb the crater, descend round the lake, through the town). Alpine Pass and Ardennes were approved.

The director's second track feedback round (D-037, FB-27…32) is built and awaiting play-test: a longer Alpine Pass with the gallery blended into the hillside, a much louder Neon Boulevard with Portuguese parody brands, logos and slogans, a cleaned-up Ardennes, a medieval Castello Borgo with a stone road and changing road width, and a rebuilt 7.7 km Azores with a tall stone viaduct, a bigger village and farms. D-036 Proposals and the Castello Borgo name were approved.

The director's latest feedback batch (D-036, FB-17…26) is built and awaiting play-test: 2–3 sections per lap, straight-line help, rain at Corkscrew Hills, sunset Canyon, brighter Seaside, a new switchback Alpine Pass, an exaggerated Neon Boulevard, a deep Ardennes forest, Pine Ridge without the canyon tunnel, and two new tracks: Castello Borgo (stone-road old town) and Azores (Sete Cidades crater lakes). The game now has 13 tracks.

Five new tracks (D-035, FB-14…16) are built and awaiting play-test: Velocity Speedway, Pine Ridge Circuit and Castello Old Town (our own designs), plus Royal Parkland Autodrome and Ardennes Forest Circuit (real circuits under descriptive names, approximations).

The director's feedback batch (D-034, TASK_TRACKER FB-01…14) is built and awaiting play-test: split times, slipstream, rubber banding, heavier Realistic cars, grass slow-down, physics tyre stacks, sunset Seaside, lit Neon Boulevard with headlights, a rebuilt mountain Alpine Pass with a windowed gallery, the new Corkscrew Hills Raceway and distinct car looks. M10 (story mode) is also awaiting play-test: five chapters on a world map, a rival, a separate story save; plus six new cars from three makers and three new tracks (Seaside Highway, Alpine Pass, Neon Boulevard) (TASK_TRACKER M10-01 to M10-08, D-033). Goals, prizes and prices are first values; balancing is deferred (D-031).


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
- New handling: Realistic turning, hold-to-drift (calmer turn rate, D-024), gearbox, crash launch: director play-test.
- Gamepad controls: not tested, because there is no controller in the dev environment.

## Known issues

- AI cars still touch lightly now and then in races (about 4 light contacts per test race), never hard enough to launch a car.
- Buildings, boards and the start gantry no longer cast shadows (real-time shadows off, D-025).
- Canyon jump landings still give one noticeable jolt.
- Car sound is now made of looped samples (D-025) and needs the director's ear; it may sound slightly different from before. Music will come from the director (D-022).
- Live tuning in F2 changes the shared car data, so AI cars of the same model change too.
- Corkscrew Hills Raceway, Royal Parkland Autodrome and Ardennes Forest Circuit follow real circuits from memory and public descriptions only; they should be checked against real maps.
- The D-052 and D-053 tracks have missions but are not in story mode yet.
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

0. Director play-test of the HD console look in races (D-062), Neon Boulevard at night in particular; then the scenery pass in the same spirit (forest walls, banner walls, road texture) and the remaining cars of the car pass (D-058).
1. Director play-test of D-042 to D-055 (including the period lighting, trees and crowds, the sharper picture, the Tribute tracks, the 8 new tracks, the PS1 picture, swinging doors, new cars, missions and story season two): sponsor banners, the Azores fixes, laps and waterfall, car damage (M11, reworked twice), wonky cars (M12), weather, hazards and time of day (M13), the new menus, doors and driving assists; an answer on D-OPEN-21 (weather, time of day and hazards outside quick races).
2. M14 content expansion continues: balancing of prices, prizes and targets; more cars if wanted.
3. Damage follow-ups: damage in careers carried between races if wanted.
4. Backlog: the director's music when ready (X-04); new tracks in story mode; a performance rating for AI cars.

## Open questions for the director

See [DECISIONS.md](DECISIONS.md#open-decisions):

- D-OPEN-19: car prices and rewards for the larger roster (balancing, M14-05);
- D-OPEN-22: GT logo on the Tribute badge (IP rule forbids it; own emblem used for now);
- D-OPEN-23: make Classic TV the default picture?

(D-OPEN-20, GT homage tracks, was resolved by D-035: original tracks in GT-style settings plus real circuits; no copied layouts.)

## Last documentation update

2026-12-28: Classic TV picture and Skyrider round 2 (D-059); car pass, first car (D-058). 2026-12-27: period lighting, trees and crowds (D-055); sharper picture and detailed textures (D-054); Tribute tracks (D-053); eight new tracks (D-052); swinging doors, event conditions, PS1 picture, content batch 1 (D-051); doors, assists, damage rules and wonky cars confirmed (D-050); more damage and new menus (D-048), time of day (D-049); weather and hazards (D-047); damage rework and taller waterfall (D-046); M12 wonky cars (D-045); M11 car damage (D-044); D-043 (fewer banners, Azores laps, waterfall formation); D-042 (sponsor banners on all tracks, Azores corner exits, cliff edges, natural waterfall); D-041 (Azores glen and waterfall, dips fixed, steeper serpentine); D-040 (lamps light cars, softer brake lights, Azores serpentine); D-039 (reflections keep car colour, Azores v4); D-038 (car light reflections, brake lights, Castello aqueducts, Azores v3; Alpine and Ardennes approved); second track feedback round D-037 (Alpine, Neon brands, Ardennes, medieval Borgo with variable width, Azores v2); feedback batch D-036 (sections, rain, track reworks, Castello Borgo, Azores); five new tracks (D-035, resolves D-OPEN-20). Director feedback batch D-034 (driving, tracks, cars; GT copying declined). Story mode (M10), 6 cars, 3 tracks (D-033). 2026-12-26: missions (M9) and menu look; shop approved (D-032); car shop (M8); careers approved (M7, D-031); careers built; countdown beeps; M6 completed, M7 next (D-029); director approved the slice features (D-028); start lights; Canyon tunnel and cliffs; braking boards and tyre stacks (M6-23); control remapping (M6-24). 2026-12-25: brighter driving-line red, settings and volume (D-027); smooth sky, pause menu, pit building and sponsor bridge; director requests D-026 (sky, driving line, tyre marks, relief, grandstands, forest walls; track variety requirement); third play-test (D-025 period techniques and darker palette, drift-tap jump fix, performance); director answers recorded (D-024: names approved, mixed AI fields, drift boost kept, calmer drift); wrong-way warning, new HUD, car roster and car select (D-023); music by the director (D-022); second retune of drift and Realistic grip; earlier: play-test feedback (D-018 handling/drift/gearbox, D-019 crashes), GT-style scenery and reflections (D-020), car sound (D-021); earlier: races vs AI, CRT filter.
