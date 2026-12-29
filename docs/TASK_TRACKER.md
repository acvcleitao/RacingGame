# Task Tracker

_Last updated: 2026-12-29 (D-081 all 38 Tribute layouts reworked toward their originals)_

Statuses: `Not Started` · `In Progress` · `Blocked` · `Completed`. "Completed" means the acceptance criteria are met — not just that code exists. Milestone context: [ROADMAP.md](ROADMAP.md).

## M0 — Project Foundation

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M0-01 | Inspect project directory and environment | Completed | — | Folder held only the brief (`prompt.txt`) |
| M0-02 | Create documentation set (overview, roadmap, design, architecture, tracker, changelog, decisions, status) | Completed | — | |
| M0-03 | CLAUDE.md permanent working rules | Completed | — | |
| M0-04 | Connect Git to GitHub repo and push | Completed | — | Built on the repo's initial commit |
| M0-05 | Director review of documentation | In Progress | M0-02 | Waiting for director feedback |

## M1 — Technical Foundation

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M1-01 | Engine decision | Completed | — | Godot 4.8 (D-003), revisitable |
| M1-02 | Godot project skeleton and folder structure | Completed | M1-01 | |
| M1-03 | Input bindings (keyboard + gamepad) | In Progress | M1-02 | Gamepad support extended in D-064; still untested on a real controller here |
| M1-04 | Headless automated test runner | Completed | M1-02 | `tests/run_tests.gd` |
| M1-05 | "How to run" instructions | Completed | M1-02 | In README |
| M1-06 | Director runs the project on their machine | Completed | M1-02 | Completion criterion for M1 |
| M1-07 | Standalone build/export procedure | Not Started | M1-06 | Needs export templates |
| M1-08 | Confirm target platforms (D-OPEN-02) | Blocked | Director | Assumption: Windows PC |

## M2 — Driving Prototype

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M2-01 | Raycast suspension with anti-roll bars | Completed | M1-02 | Implemented + tested; awaiting play-test |
| M2-02 | Tyre model (slip curve, friction circle, load sensitivity, progressive wheelspin) | Completed | M2-01 | Implemented + tested; awaiting play-test |
| M2-03 | Engine, gearbox (auto/manual), reverse, brakes, handbrake | Completed | M2-02 | Implemented + tested (acceleration, braking, reverse, shifting) |
| M2-04 | Aerodynamic drag / downforce | Completed | M2-02 | Implemented |
| M2-05 | Chase + bumper camera | Completed | M1-02 | Implemented, needs play-test |
| M2-06 | HUD and telemetry overlay | Completed | M2-03 | Implemented, needs play-test |
| M2-07 | Prototype test area (road loop, skid pad, slalom, ramps) | Completed | M1-02 | Implemented, needs play-test |
| M2-08 | Reset car | Completed | M2-07 | Implemented |
| M2-09 | Director play-test of baseline feel | Not Started | M2-01..08 | Completion criterion for M2 |
| M2-10 | Fix: engine default damping slowed the car | Completed | M2-03 | Found via tests; car now reaches expected speeds |
| M2-11 | Fix: parking hold so the car doesn't creep at rest | Completed | M2-02 | |

## M3 — Two Handling Models

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M3-01 | HandlingModel strategy + per-mode tuning data | Completed | M2-02 | Implemented |
| M3-02 | Realistic handling profile | Completed | M3-01 | Implemented |
| M3-03 | Arcade profile: grip, power, stability assist, air control | Completed | M3-01 | Implemented |
| M3-04 | Arcade drift system | Completed | M3-03 | Reworked 2026-12-25 to kart-style hold-to-drift (D-018); boost approved, calmer turn rate (D-024); awaiting play-test |
| M3-12 | Realistic: faster, more responsive turning (director feedback) | Completed | M3-02 | More grip, quicker steering, more lock at speed (D-018); awaiting play-test |
| M3-13 | 6-speed gearbox; fix automatic not shifting down while drifting | Completed | M2 | Implemented + tested (D-018) |
| M3-14 | Unlimited crashes: big impacts throw the car | Completed | M3-02 | Implemented + tested in both modes (D-019); awaiting play-test |
| M3-05 | In-game mode switch (Tab) | Completed | M3-01 | Implemented |
| M3-06 | In-game tuning panel for fast iteration (F2) | Completed | M3-01 | Implemented: live sliders, save/revert/copy; awaiting director use |
| M3-09 | Fix: loss of control above 40 km/h (director report) | Completed | M3-02 | D-010; regression test for keyboard steering 40–130 km/h |
| M3-10 | Fix: spins when braking into corners | Completed | M3-02 | Rear brake limiting + tyre load sensitivity |
| M3-11 | Fix: car kept turning after releasing steering under power | Completed | M3-02 | Even axle drive split; axle-level traction control |
| M3-07 | Driving assists options (ABS/TCS toggles in menu) | Completed | M3-02 | D-050: Settings Car default / On / Off, player car only; awaiting play-test |
| M3-08 | Director approval of both modes' feel | Completed | M3-01..05 | Completion criterion for M3 |

## M4 — Tracks and Timing

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M4-01 | Track data format and spline track builder | Completed | M3 | Implemented (D-011) |
| M4-02 | Surfaces: tarmac, kerb, grass, gravel | Completed | M4-01 | Implemented + tested |
| M4-03 | Barriers, run-off, embankments, banking | Completed | M4-01 | Implemented + tested (banking direction) |
| M4-04 | Lap timing, checkpoints, track limits | Completed | M4-01 | Implemented + tested (shortcut rejection) |
| M4-05 | Hillcrest Circuit | Completed | M4-01 | AI laps cleanly (about 1:11 Realistic, 1:00 Arcade) |
| M4-06 | Sunset Canyon Rush (arcade) | Completed | M4-01 | Crest jump + 30° banking; start line moved off the banked final turn onto the straight (2026-12-25) |
| M4-07 | Prototype menu (track + mode selection) | Completed | M4-01 | Implemented |
| M4-08 | Automatic test driver + lap tests | Completed | M4-01 | D-012 |
| M4-09 | Director play-test of both layouts | Not Started | M4-01..07 | Completion criterion for M4 |
| M4-10 | Decide on loops for arcade tracks | Not Started | Director | Not built yet |

## M5 — Racing and AI Opponents

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M5-01 | Racing line per track | Completed | M4-01 | Implemented + tested (stays on road, smoother than centre line) |
| M5-02 | AI driver: speed plan, braking, steering on the line | Completed | M5-01 | Implemented; auto laps now valid in Realistic |
| M5-03 | AI traffic: overtaking, following, side-by-side avoidance | Completed | M5-02 | Implemented + tested (passes a slower car without contact) |
| M5-04 | AI recovery (respawn when stuck, avoiding other cars) | Completed | M5-02 | Implemented |
| M5-05 | Difficulty levels (Easy / Medium / Hard) | Completed | M5-02 | Implemented; pace needs director play-test |
| M5-06 | Race manager: grid, countdown, laps, positions, finish, results | Completed | M4-04 | Implemented + tested (full races finish, unique positions) |
| M5-07 | Race HUD and results screen; restart; cool-down lap | Completed | M5-06 | Implemented |
| M5-08 | Menu: event type and race options | Completed | M4-07 | Implemented |
| M5-09 | Car-to-car collisions | Completed | — | Physical contact works; contacts counted (useful for damage, M11) |
| M5-10 | Director play-test of races in both modes | Not Started | M5-01..09 | Completion criterion for M5 |
| M5-11 | Decide on Arcade rubber-banding (D-OPEN-11) | Not Started | Director | Not built (D-016) |

## M6 — Vertical Slice

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M6-01 | First textured car (PS1-era style): model, atlas, paint shader | Completed | — | Requested by director 2026-12-25 (D-015); revised after "looks like a toy" feedback (rounded edges, crimson, soft reflections); approved by the director 2026-12-26 ("Everything looks nice") |
| M6-02 | Subtle CRT filter, on by default, toggle in menu (saved) | Completed | — | Requested by director 2026-12-25 (D-017); approved by the director 2026-12-26 ("Everything looks nice") |
| M6-03 | Gran Turismo-like environment art: sprite trees, textures, fences, boards, painted skies | Completed | M4-01 | Director request 2026-12-25 (D-020); approved by the director 2026-12-26 ("Everything looks nice") |
| M6-04 | Semi-realistic car reflections from the track scenery | Completed | M6-01 | D-020; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-05 | Car audio: engine, tyres, wind, impacts | Completed | M2 | D-021 (synthesised); now looped samples (D-025); closed with M6 by director decision 2026-12-26 (D-029); the sound can be revisited any time |
| M6-06 | Music: integrate the director's tracks (player, playlists, volume) | Blocked | Director's music (D-022) | Moved out of M6 by director decision 2026-12-26 (D-029); tracked as X-04 |
| M6-07 | Wrong-way warning: arrow at top of screen + warning sound | Completed | M4 | Director request 2026-12-25; implemented (after 2 s, U-turn arrow, beep); approved by the director 2026-12-26 ("Everything looks nice") |
| M6-08 | HUD polish: rev-counter dial, track map with car dots | Completed | — | Implemented 2026-12-25; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-09 | Car roster: data-driven body shapes + three new parody-maker cars | Completed | M6-01 | D-023; names approved (D-024); approved by the director 2026-12-26 ("Everything looks nice") |
| M6-10 | Car select in menu with showroom preview; two-column menu | Completed | M6-09 | Implemented 2026-12-25; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-11 | Mixed-car AI fields (roster shuffled per race) | Completed | M6-09 | D-024; race test uses a mixed field; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-12 | Darker, muted palette (colour grade, track colours, tree shades) | Completed | M6-03 | Director request 2026-12-25 (D-025); approved by the director 2026-12-26 ("Everything looks nice") |
| M6-13 | Period techniques for performance: blob shadows, looped-sample car audio | Completed | M6-05 | D-025; 8-car race about 150 → 430 fps on the dev machine; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-14 | Bug: double-tapping the drift button made the car jump | Completed | M3-04 | Fixed 2026-12-25 (assist speed changes no longer count as crashes); regression test added; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-15 | Gradient sky with low-poly clouds; stronger scanlines | Completed | M6-02 | Director request 2026-12-25 (D-026); gradient made smooth after feedback; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-16 | Realistic driving line (dashed, blue to red by speed), menu option | Completed | M5 | D-026; red made vivid and glowing with braking need (D-027); tested; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-17 | Tyre marks: painted rubber plus lasting marks from braking, sliding and drifting | Completed | — | D-026; tested; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-18 | Track relief: rising kerbs, bumpy grass, low-poly hills | Completed | M4 | D-026; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-19 | Painted-image scenery: grandstands with crowds, layered forest walls | Completed | M6-03 | D-026 (GT track-viewer reference); approved by the director 2026-12-26 ("Everything looks nice") |
| M6-20 | Pause menu: resume, restart, driving line and CRT options, quit to menu | Completed | — | Implemented 2026-12-25 (Esc); tested; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-21 | Circuit landmarks: pit building (painted garage front), sponsor bridge | Completed | M6-19 | Implemented 2026-12-25 on both tracks; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-22 | Settings: master/effects/music volume, driving line, CRT; shared by main and pause menus; gamepad Start pauses | Completed | M6-20 | D-027; tested; approved by the director 2026-12-26 ("Everything looks nice") |
| M6-23 | Corner furniture: 150/100/50 m braking boards and tyre stacks at the big corners | Completed | M6-17 | Tested (boards stand off the road, stacks present on both tracks); approved by the director 2026-12-26 ("Everything looks nice") |
| M6-24 | Control remapping: Settings → Controls page for the main key of each driving action, reset to defaults, help shows current keys | Completed | M6-22 | Tested; approved by the director 2026-12-26 ("Everything looks nice"). Gamepad button remapping not included |
| M6-25 | Start lights on the gantry: red one by one during the countdown, green at GO | Completed | M5 | D-028; approved by the director 2026-12-26 |
| M6-26 | Finished Arcade track: Sunset Canyon rock tunnel, painted canyon cliffs | Completed | M6-19 | D-028. Revised after director feedback 2026-12-26: rounded tunnel through a natural plateau, cars darkened inside, a continuous cliff backdrop closes the gaps near the end of the lap. Tunnel and plateau approved 2026-12-26; then spikes removed from the cliff tops, blocky background landforms added and the background made less repetitive (director requests); tested; approved by the director 2026-12-26 ("Changes look great") |

| M6-27 | Countdown sound: a low beep for each start light (3, 2, 1) and a higher, longer tone at GO | Completed | M6-25 | Director request 2026-12-26 (after M6 closed); tested in every race; approved by the director 2026-12-26 |

## M7–M15

M6, M7 and M9 are Completed (D-029, D-031, D-033); M8 shop approved (D-032). M11–M15: objectives in [ROADMAP.md](ROADMAP.md), broken down when each approaches.

## M7 — Progression Foundation

Director decisions: D-030 (separate careers per mode, free starter car, race prizes + time-trial bonus, Quick Race kept).

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M7-01 | Save system: one save file with two careers (Realistic, Arcade), saved automatically after every event, safe against a damaged file | Completed | — | Technical foundation |
| M7-02 | Career data: money, owned cars, active car, records (races, wins, best laps per track and car) | Completed | M7-01 | One per mode (D-030) |
| M7-03 | New-career flow: choose mode career, pick a free starter car, starting money | Completed | M7-02 | Approved by the director 2026-12-26 |
| M7-04 | Economy v1: race prize money by position (scaled by difficulty, laps, opponents); time-trial bonus for a new best lap | Completed | M7-02 | Amounts to tune; revisit with M8 prices |
| M7-05 | Garage screen: owned cars, choose the active car, money and records | Completed | M7-02 | |
| M7-06 | Main menu: Quick Race (current free play) · Realistic Career · Arcade Career · Settings | Completed | M7-03, M7-05 | Quick Race keeps every car free (D-030) |
| M7-07 | Results screen shows prize or bonus earned and the new balance | Completed | M7-04 | |
| M7-08 | Automated tests: save/load round trip, damaged-file recovery, careers kept separate, prize and bonus amounts | Completed | M7-01…07 | |

## M8 — Car Shop and Test Drives

Started 2026-12-26 (D-031). Balancing of prices and prizes is deferred by the director ("we can balance stuff later").

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M8-01 | Car prices in the car data | Completed | M7 | **Proposal:** Hondo Civvy SR $9,500, Toyoda Celibra GT $11,500, Fjord Mustanger GT $17,500, Mitsubashi Lancet GSX $21,000 |
| M8-02 | Shop screen in each career: maker tabs, cars with price or "Owned", showroom turntable, specs and description, balance | Completed | M8-01 | Opened with "Car Shop" on the career screen |
| M8-03 | Buying: needs enough money; a second press confirms; the car goes to the garage, becomes the active car, saved at once | Completed | M8-02 | |
| M8-04 | Free test drive of any car: time trial on the selected track, nothing paid or recorded, Esc returns to the shop | Completed | M8-02 | |
| M8-05 | Automated tests: prices, makers, buying rules, saved purchase, test drive returns to the shop without giving the car | Completed | M8-01…04 | |
| M8-06 | More cars per maker for a fuller catalogue | In Progress | M8-02 | D-051: 12 new cars (22 in the shop); more to come in M14 |

## M9 — Missions and Medals

Started 2026-12-26 (D-032). Medal targets and rewards are a first **Proposal**, to balance later (D-031).

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M9-01 | Mission framework: time attack (best valid lap) and race (start last, finish high); lent car; targets per medal | Completed | M7 | Catalogue in `Missions` |
| M9-02 | Medals and rewards: bronze/silver/gold, each paid once; a better medal pays the difference; best result kept; saved per career | Completed | M9-01 | |
| M9-03 | First missions: 4 per career on the two tracks | Completed | M9-01 | Targets from AI reference laps (gold about 2% faster than the AI, silver 3% slower, bronze 9% slower) |
| M9-04 | Missions screen: list with medals, brief, car, track, targets and rewards, best result; HUD shows targets; result message; Esc returns to the missions | Completed | M9-02 | |
| M9-05 | Automated tests: catalogue, medal rules, rewards, saving, separate careers, menu return | Completed | M9-01…04 | |

## M10 — Story Mode

Started 2026-12-26 (D-033): world tour chapters, light story with a rival, separate story save, first content push of 3 tracks and 6 cars.

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M10-01 | Story data: chapters (one per location) of 3 events mixing Realistic and Arcade; goals (finishing place or lap time); prizes; intro and closing texts | Completed | M7 | `Story`; 5 chapters, 15 events (Proposal content) |
| M10-02 | Story save: own money, garage and results, starter car pick, shop access | Completed | M10-01 | Kept with the careers in the save file |
| M10-03 | Progression: events open one after another; finishing a chapter opens the next; replays pay a share of the prize | Completed | M10-01 | |
| M10-04 | Rival: Dario Vance races in each chapter's final event in a faster car and above the field's pace | Completed | M10-01 | Name is a Proposal |
| M10-05 | Story screen: world map with the tour route, chapter story text, events with status, goal and prize, car choice; HUD goal; result message | Completed | M10-02 | |
| M10-06 | Automated tests: chapter data, unlocks, prizes, separate save, menu flow, rival on the grid | Completed | M10-01…05 | |
| M10-07 | New cars: three makers (Nissun, Mazdo, Chevrolay), six cars | Completed | M8 | Names, prices and specs are Proposals |
| M10-08 | New tracks: Seaside Highway (coast), Alpine Pass (mountains, tunnel), Neon Boulevard (night city) | Completed | M6 | Covers part of X-03; reworked after feedback (FB-02…04) |

## M11 — Car Damage

Started 2026-12-27 (D-044, Proposal design).

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M11-01 | Damage model: components (engine, radiator, gearbox, 4 wheels, 4 bodywork sides) from real impacts (light contacts harmless) | Completed | M5 | `CarDamage`; reworked D-046 |
| M11-02 | Visible wear: body bends and dents at the hit (CarDeform), scrape marks from every contact, steam/smoke/fire, debris and sparks | Completed | M11-01 | D-046 |
| M11-03 | Parts that come off: hood and trunk lid (open, flap, tear off; engine bay), mirrors (dangle), rear wing, bumpers; wheels come off; windows crack and shatter; lamps smash | Completed | M11-01 | D-048; doors added D-050 (spring ajar, flap, come off; cabin) |
| M11-04 | Handling per component: power and top speed (engine, overheating radiator), shifts and gears (gearbox), grip, pull and shake (wheels), drag (bodywork) | Completed | M11-01 | D-046 |
| M11-05 | HUD component diagram (green → yellow → orange → red) with condition messages; Settings "Car damage: On/Off" | Completed | M11-01 | D-046 |
| M11-06 | Repairs cost money after career and story races | Completed | M7 | 30 per health point (Proposal) |
| M11-07 | Automated test: front and side hits by component, dents, lost part, wall scrape, light bump harmless, broken engine/gearbox/wheel/body effects, switch off | Completed | M11-01…04 | |

## M12 — Wonky Cars

Started 2026-12-27 (D-045, Proposal design).

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M12-01 | Car data: wonky flag, ability, cooldown, wheel spikes | Completed | — | `CarSpec` "Wonky" group |
| M12-02 | Bonkers Bullet: absurd power + rocket booster | Completed | M12-01 | |
| M12-03 | Bonkers Hopper: jump and glide | Completed | M12-01 | |
| M12-04 | Bonkers Kaboom: explosion that blasts nearby cars, spiked wheels | Completed | M12-01, M11 | |
| M12-05 | "Wonky ability" key (F / B), HUD gauge, Arcade-only rules in menu and game | Completed | M12-01 | Arcade only confirmed (D-050) |
| M12-06 | Automated test: rocket 0–100, hop and glide, blast, spikes, Arcade only | Completed | M12-02…04 | |

## M13 — Weather and hazards

Started 2026-12-27 (D-047, Proposal design). Track themes in M13 are tracked under M10-08 and the feedback rounds.

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M13-01 | Weather system: kinds, look changes per track, grip, wind, lights | Completed | D-036 rain | `Weather` |
| M13-02 | Thunderstorm: heavy rain, lightning bolts and flashes, thunder, gusts | Completed | M13-01 | |
| M13-03 | Snow: snowy ground texture, frosted trees, flakes, fog | Completed | M13-01 | snow.png |
| M13-04 | Sandstorm: dust haze, blowing sand and dust clouds, gusts | Completed | M13-01 | |
| M13-05 | Earthquakes: camera shake, jolts, boulders onto the road | Completed | — | `Hazards` |
| M13-06 | Volcano: cone on the horizon, eruption with glow, lava fountain, ash, lava bombs that throw and damage cars | Completed | M11 | Azores, Sunset Canyon Rush |
| M13-07 | Quick Race "Conditions": weather and hazards choices | Completed | M13-01 | Missions and story events set their own (D-051) |
| M13-08 | Automated tests: weather looks, grip order, lightning, wind; quake jolts without damage, boulder hit, volcano placement, bombs | Completed | M13-01…06 | |
| M13-09 | Time of day: day, dusk, night (stars, moonlight, street lamps) on any track, quick races | Completed | M13-01 | D-049 |

## M14 — Content expansion

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M14-01 | New cars, batch 1 (12 cars, 4 new makers) | Completed | M8 | D-051; awaiting play-test |
| M14-02 | New missions, batch 1 (22, every track, own conditions) | Completed | M9 | Lap targets from measured AI laps |
| M14-03 | Story season two (5 chapters, 15 events) | Completed | M10 | D-051 |
| M14-04 | New tracks (8 original layouts, 21 in all) | Completed | M13 | D-052; awaiting play-test |
| M14-06 | Missions for the new tracks (8 races) | Completed | M14-04 | D-052; 38 missions |
| M14-07 | Tribute tracks (5) with Tribute badge and missions | Completed | M14-04 | D-053; GT monogram on the badge (D-063) |
| M14-05 | Balance prices, prizes and targets for the larger roster | Not Started | M14-01…04 | D-031 |

## Director feedback 2026-12-27 (D-034)

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| FB-01 | Countdown beeps quieter and lower | Completed | — | Awaiting play-test |
| FB-02 | Seaside Highway at sunset | Completed | — | Sunset sky panorama, sun disc |
| FB-03 | Alpine Pass rebuilt on a mountainside, bigger, real climbs; tunnel with windows facing the sun and valley | Completed | — | 3.7 km, gallery 180 m; layout is a Proposal |
| FB-04 | Neon Boulevard: lamps both sides, more varied neon and logos, varied buildings, lit section markers | Completed | — | Brand names Proposal |
| FB-05 | Car headlights and tail lights on night tracks | Completed | — | |
| FB-06 | Realistic: heavier cars; grass slows the car | Completed | — | Values Proposal |
| FB-07 | Slipstream | Completed | — | |
| FB-08 | AI rubber banding weaker for the player on higher difficulty | Completed | — | Values Proposal |
| FB-09 | GT-style split times at the section markers vs best lap | Completed | — | |
| FB-10 | Laps not invalidated for grass | Completed | — | |
| FB-11 | Tyre stacks with physics | Completed | — | |
| FB-12 | Cars look less alike (original lights, rims, liveries, wings) | Completed | — | Copying GT cars declined (D-034) |
| FB-13 | Real-circuit track: Corkscrew Hills Raceway | Completed | — | Approximation; check against a real map |
| FB-14 | More tracks: original GT-style settings + real circuits (first batch of 5) | Completed | D-035 | Velocity Speedway, Pine Ridge, Castello Old Town, Royal Parkland, Ardennes Forest; names/layouts Proposal |
| FB-15 | Old-town scenery (houses, roofs, bell towers, castle, cypresses) | Completed | FB-14 | Used by Castello Old Town |
| FB-16 | Track menu fits 11 tracks (4 columns) | Completed | FB-14 | |
| FB-17 | Laps have 2–3 sections | Completed | D-036 | 3 when the lap is 2.5 km or more (Proposal) |
| FB-18 | Sunset Canyon Rush at sunset; Seaside brighter | Completed | D-036 | |
| FB-19 | Alpine Pass: more interesting shape, much longer blended tunnel | Completed | D-036 | Approved by the director 2026-12-27 (D-038) |
| FB-20 | Neon Boulevard exaggerated: parody neon, no roof squares, higher walls with collision, board spotlights, flares, navy mood | Completed | D-036 | Brand list Proposal |
| FB-21 | Corkscrew Hills in the rain, a bit slippery | Completed | D-036 | Grip 85% (Proposal) |
| FB-22 | Pine Ridge: canyon tunnel removed | Completed | D-036 | |
| FB-23 | Old-town variant with buildings as edges and stone road (Castello Borgo) | Completed | D-036 | Name approved (D-037) |
| FB-24 | Ardennes: dense tall forest, damp mist, moss, birds | Completed | D-036 | Approved by the director 2026-12-27 (D-038) |
| FB-25 | New track: Azores (Sete Cidades) | Completed | D-036 | Original layout in a real place |
| FB-26 | Cars stay straight more easily on straights | Completed | D-036 | Assist 4 (approved D-037), tuning slider |
| FB-27 | Alpine Pass: more interesting, tunnel blended into the hillside, cloud off the road, no grass over the road | Completed | D-037 | Approved by the director 2026-12-27 (D-038) |
| FB-28 | Neon Boulevard: no overlapping signs, louder imagery, Portuguese parody brands with logos and slogans, blimp, video screens | Completed | D-037 | Brand list Proposal |
| FB-29 | Ardennes: no clipping, no over-white assets | Completed | D-037 | Approved by the director 2026-12-27 (D-038) |
| FB-30 | Castello Borgo: stone road (grey flagstones, D-038), medieval buildings as edges, aqueducts over the street (D-038) | Completed | D-037 | |
| FB-31 | Road width that changes over the lap (first on Castello Borgo) | Completed | D-037 | Widths Proposal |
| FB-32 | Azores: gentle corners, bigger denser village, tall stone bridge, farms, taller crater walls; v3 route (D-038): start before a long curved bridge, outskirts, climb, top, descent round the lake, through the town | Completed | D-037 | v3 layout Proposal |
| FB-33 | Cars reflect neon signs and lamps on night tracks (small highlights, car colour kept, D-039) | Completed | D-038 | Glint method Proposal |
| FB-35 | Azores: clear climb (serpentine, D-040) and descent to the village, S-bends, sharper corners, no bumps | Completed | D-039 | v5 layout Proposal |
| FB-36 | Street lamps light the cars; softer brake lights without flare | Completed | D-040 | |
| FB-37 | Azores: no terrain dips on the serpentine, glen with waterfall and dense forest (CP 8–12), steeper serpentine | Completed | D-041 | |
| FB-38 | Azores: smooth switchback exits (CP 4–7) | Completed | D-042 | |
| FB-39 | Azores: road beside the cliff edge in places, fewer trees on the lake side; more natural waterfall | Completed | D-042 | |
| FB-40 | Sponsor banners with fictional international and Portuguese brands (emblems, slogans) on every track, not everywhere (D-043) | Completed | D-042, D-043 | Brand list Proposal |
| FB-41 | Azores: smooth exit of the last switchback before checkpoint 8 | Completed | D-043 | |
| FB-42 | Azores races: fewer laps, 2 minimum | Completed | D-043 | 2 or 3 laps offered |
| FB-43 | Azores waterfall: natural water, large rock formation starting before the fall | Completed | D-043 | |
| FB-44 | Car damage: body bends and loses parts over time, better smoke, scratches from light contacts, damage by component affecting handling/top speed/acceleration, component diagram on the HUD | Completed | D-046 | Component design Proposal |
| FB-45 | Azores waterfall taller and more majestic (was hidden) | Completed | D-046 | 56 m, plateau behind |
| FB-46 | More car damage: broken windows and mirrors, hood comes off in a big crash, etc. | Completed | D-048 | Also trunk lid, lamps, wheels off |
| FB-47 | Damaged wheels: much steeper handling penalty | Completed | D-048 | Broken wheel comes off |
| FB-48 | Menus rebuilt to fit the amount of content (13 tracks, 13 cars) | Completed | D-048 | Setup tabs, grouped shop list |
| FB-49 | Doors come off too | Completed | D-050 | Awaiting play-test |
| FB-50 | Doors swing, close again and break off; window moves with the door | Completed | D-051 | Awaiting play-test |
| FB-51 | Fixed conditions per mission and story event | Completed | D-051 | All missions and story events |
| FB-52 | PS1 picture: low resolution, 15-bit colour, dithering, vertex wobble; car reflections | Completed | D-051 | On by default, Settings switch |
| FB-54 | More realistic trees and crowds (performance-safe) | Completed | D-055 | Textures only, awaiting play-test |
| FB-55 | "Something missing" in the period look: research PSX-style games, period lighting | Completed | D-055 | Linear colour, depth fog, Gouraud, texture swim |
| FB-53 | Picture too low quality: sharper (480-line) picture and detailed textures, simple models | Completed | D-054 | Awaiting play-test; Sharp / Classic / Off in Settings |
| FB-34 | Brake lights light up when braking on night tracks | Completed | D-038 | |

## M16 — Visual Overhaul (D-056)

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| M16-01 | Visual audit and style guide | Completed | — | [VISUAL_STYLE_GUIDE.md](VISUAL_STYLE_GUIDE.md); awaiting director review |
| M16-02 | Picture presets (Enhanced / Authentic / Modern / Custom) and options; low-resolution 3D with full-resolution UI | Completed | — | Built; replaces D-054's Sharp/Classic/Off |
| M16-03 | Visual benchmark scene (Hillcrest, one car, chase and photo views, v0.1 vs new look) | Completed | M16-02 | Built; Settings → Picture options → Visual benchmark |
| M16-04 | Period world lighting: per-vertex sun and sky light, distance fog, one lighting model for all scenery | Completed | M16-03 | Benchmark: matt per-vertex scenery, flat warm ambient, full colour, fog matched to the painted horizon |
| M16-05 | Road and kerb textures laid along the track; softer road–grass transitions | Completed | M16-04 | Benchmark: asphalt with wear and sealed cracks, ribbed red/white kerbs, chipped edge lines; transitions still to do |
| M16-06 | Painted sky panorama and distant hills | Completed | M16-04 | Benchmark: day and overcast panoramas with two hill ranges; puff clouds off |
| M16-07 | Vegetation: billboard and low-poly trees, tree lines | Completed | M16-04 | Iteration 2 (D-057): low-poly near, cut-outs far, clumps, new tree line |
| M16-08 | Faceted terrain, barriers, grandstands, signage pass | Completed | M16-05 | Iteration 2: barrier, fence, stand textures; terrain and signage still to do |
| M16-09 | Simpler, chunkier rain | Completed | M16-04 | Benchmark: 1,500 thick streaks near the camera (was 9,000) |
| M16-10 | Period imperfections tuned last (dither, wobble, swim, CRT) | Not Started | M16-04…09 | |
| M16-11 | Director comparison on the benchmark; rollout to all tracks and cars | Completed | M16-04…10 | HD console look approved and rolled out to the whole game (D-062); awaiting the director's play-test in races |
| M16-12 | Car materials: per-vertex lighting, simpler reflections, period glass | Completed | M16-04 | Iteration 2 on the benchmark |
| M16-13 | CRT independent of presets, off by default (superseded 2026-12-28: on by default, D-063), gentler scanlines | Completed | M16-02 | D-057 |
| M16-14 | Visual reference library (references/visual_style/) | In Progress | — | Folders and notes created; pictures to be added by the director |
| M16-15 | Car pass: cars modelled after the GT1 roster (D-058), one car first | In Progress | M16-12 | Nissun Skyrider built; awaiting the director's review before the other cars |
| M16-17 | Classic TV picture: TV softness option and preset (D-059) | Completed | M16-02 | Built; awaiting the director's review (and D-OPEN-23, default picture) |
| M16-18 | PS1 render: world drawn with the console's rules, PlayStation preset (D-060) | Completed | M16-11 | Built on the benchmark (F1, look 4); awaiting the director's review |
| M16-19 | HD console look: low-poly, high-resolution, high-quality textures (D-061) — new reference direction | Completed | M16-18 | Look 5 on the benchmark built; awaiting the director's review; scenery pass next |
| M16-20 | Night tracks: remove camera-flash effects (screens, bulbs, lamp flares), Neon Boulevard first (D-062) | Completed | M16-19 | Built; awaiting the director's check |
| M16-21 | Tree pop-in in the HD look (D-062) | Completed | M16-19 | 3D trees at every distance; awaiting the director's check |
| M16-16 | Car texture import: matte details recoloured by the alpha-border fix | Completed | — | Fixed for 21 cars (matches the documented import settings); awaiting the director's check |

## Director batch 2026-12-28 (D-063…D-066)

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| B63-01 | CRT on by default | In Progress | M16-13 | D-063; existing players get it on once |
| B63-02 | GT monogram on the Tribute badge | In Progress | M14-07 | D-063 director exception; review before any release |
| B63-03 | Career races roll weather, time of day and hazards, with prize bonus | In Progress | M13 | D-063; shown on the career screen |
| B63-04 | Controller: menus, driving, rumble, stick response, hot-plug notice | In Progress | M1-03 | D-064; untested on real pads here |
| B63-05 | Split-screen co-op (2 players) in quick races | In Progress | B63-04 | D-064; P2 same car in yellow |
| B63-06 | Scenery pass: HD road, leaves and tree-line textures | In Progress | M16-19 | D-065 |
| B63-07 | Car pass: all cars lofted with painted textures | In Progress | M16-15 | D-058; all 21 built, awaiting the director; known flaw: pale smear at the front wheel arches |
| B63-08 | Performance rating and closer quick-race fields | In Progress | M8 | D-066 |
| B63-09 | Quick-race championship (4 rounds, points) | In Progress | M5 | D-066 |
| B63-10 | Reverse layouts on every track | In Progress | M4 | D-066 |
| B63-12 | Cleaner race screen: controls list once, fading info line, driving line off by default | In Progress | — | D-067; awaiting the director |
| B63-11 | Automated tests for B63-03…B63-10 | Completed | — | Controller, career conditions, split screen, PR, championship, reverse |

## Director batch 2026-12-28 (2) (D-068…)

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| B68-01 | Quick Race in steps: Race → Next → Car → Race! | In Progress | — | D-068; awaiting the director |
| B68-02 | Player 2 chooses their own car | In Progress | B63-05 | D-068 |
| B68-03 | Player 2 on the same keyboard (arrow keys) | In Progress | B63-05 | D-068; no numpad needed |
| B68-04 | Controller button remapping | In Progress | B63-04 | D-068 |
| B68-05 | Licence tests (C, B, A; 9 tests) | In Progress | M9 | D-068; locking races open (D-OPEN-24) |
| B68-06 | On-track braking guide | In Progress | — | D-068 |
| B68-07 | Remove the article copy from git history | Completed | — | Done with the director's authorization; file ignored |
| B68-08 | Car flaws fixed (arch smear, Celibra intake, Elisa, Familio, Stingrey) | In Progress | B63-07 | D-069; built, awaiting the director |
| B68-09 | New cars from the mid-90s roster (6) | In Progress | M14 | D-069; NXR, Gusto, Mister GT, Gryphon, DV7, Chazer |
| B68-10 | New tracks (5: cavern, railway, coastal valley, night expressway, beach) | In Progress | M14 | D-070; built with missions, awaiting the director |
| B68-11 | Car upgrade parts and the Garage | In Progress | M8 | D-071; built, awaiting the director |
| B68-12 | Paint colours, finishes and decals | In Progress | B68-11 | D-071; also in Quick Race |
| B68-13 | Joke parts (debuffs that raise prize money) | In Progress | B68-11 | D-072 |
| B68-14 | Loot crates (story and Quick Race drops, 38 cosmetics) | In Progress | B68-12 | D-072; never bought |
| B68-15 | Sixteen Tribute tracks + Skyway/Cape fixes + dirt roads | In Progress | M14 | D-073; original layouts |
| B68-16 | Real circuits under descriptive names (7) | In Progress | M14 | D-075; built with missions, awaiting the director |
| B68-17 | Twenty-six more cars + body rework | In Progress | M14 | D-074; 54 cars |
| B68-18 | Electric cars (motor sound) | In Progress | — | D-074 |
| B68-19 | Iconic real cars, off-roaders, EVs, Demio and candidates (22) | In Progress | B68-18 | D-077; built, awaiting the director |
| B68-20 | Film/cartoon cars as close low-poly versions (Batmobile, Ecto-1, KITT, McQueen, Mater, gadget DB5, Interceptor, time-machine DeLorean, No. 53 Beetle, Bumblebee) | In Progress | B68-19 | D-076, D-077; built (12 cars), review before any release |
| B68-21 | Film-car signatures: KITT voice and scanner, light bar and siren, time trails, afterburner, blower, radio, horns, smoke screen | In Progress | B68-20 | D-076; built and tested |
| B68-22 | Racing numbers that read right on both sides | In Progress | B68-20 | D-077 |
| B68-23 | Original names beside the Tribute badge and on real circuits | In Progress | — | D-078 |
| B68-24 | Pause menu fits the screen; track descriptions scroll | In Progress | — | D-078 |
| B68-25 | Tow Matter's swinging hook; McKween, Beetle, DeLorean reshaped | In Progress | B68-20 | D-078 |
| B68-26 | 15 more Tribute tracks (GT2–GT7 originals) | In Progress | M14 | D-080; built and tested, awaiting the director |
| B68-27 | 7 more real circuits (Le Mans, Silverstone, Interlagos, Daytona, Watkins Glen, Willow Springs, Red Bull Ring) | In Progress | M14 | D-080; built and tested, awaiting the director |
| B68-28 | 29 more cars (Japanese icons, European, supercars, Le Mans racers) | In Progress | M14 | D-080; built and tested, awaiting the director |
| B68-29 | Rework all 38 Tribute layouts toward their originals (signature moments in order, length and rhythm; not traced) — built and tested, awaiting the director | In Progress | D-079, D-081 | director request 2026-12-29 |

## Menu look (director request 2026-12-26)

| ID | Task | Status | Depends on | Notes |
|---|---|---|---|---|
| UI-01 | Shared menu theme: slanted racing buttons, yellow selected state, dark panels, moving grid background, footer with control hints and career money; applied to main, pause and settings menus | Completed | — | Director: "Improve the Menu UI"; style is a **Proposal** |

## Outstanding / cross-cutting

| ID | Task | Status | Notes |
|---|---|---|---|
| X-01 | Resolve open decisions D-OPEN-02…19 | In Progress | D-OPEN-04 and D-OPEN-15 resolved 2026-12-25 (D-013, D-014). See [DECISIONS.md](DECISIONS.md#open-decisions) |
| X-02 | Art/asset sourcing approach (R-02) | Not Started | Needed before M6 |
| X-04 | Music: integrate the director's tracks into the Music bus (player, playlists) | Blocked | Waiting for the director's music (D-022); moved out of M6 (D-029). The Music volume control already exists |
| X-03 | Varied future courses: beach, mountains, caverns, bridges, tunnels, abandoned railway, old towns, neon-lit city | In Progress | Director requirement 2026-12-25 (GAME_DESIGN §6); applies to every new track (M13 track diversity) |
