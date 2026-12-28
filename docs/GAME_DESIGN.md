# Game Design Document

_Last updated: 2026-12-28 (D-071 upgrades, paint and garage; D-072 joke parts and crates; D-073 sixteen Tribute tracks; D-074 twenty-six cars and electric cars; D-075 seven real circuits)_
Each section separates **Confirmed** requirements (stated by the director) from **Proposed** ideas (suggestions awaiting a decision). Proposed items must not be treated as requirements until confirmed. Open questions are collected in [DECISIONS.md § Open decisions](DECISIONS.md#open-decisions).

Sources of confirmed requirements: the original brief ([prompt.txt](../prompt.txt), 2026-12-24) and the director's scope additions of 2026-12-24 (marked **Confirmed — future**: agreed direction, deliberately scheduled late, not to be implemented yet; see D-009).

---

## 1. Core gameplay

**Confirmed**
- 3D racing game with two distinct driving experiences: Realistic Mode and Arcade Mode.
- Driving and racing are the core activity.

**Confirmed — future**
- **Story mode is one of the main aspects of the game** (see §5).

**Proposed**
- Core loop: pick mode → pick car → race → earn result/reward → improve car or unlock content → race again.
- Quick-play option that gets the player racing in a few seconds.

## 2. Realistic and Arcade modes

### Realistic Mode

**Confirmed**
- Inspired by the original Gran Turismo games, particularly Gran Turismo 1.
- More grounded vehicle physics and handling.
- Emphasis on traction, braking, acceleration, weight transfer and vehicle control.
- Traditional racing circuits and structured racing experiences.
- **Fast and responsive** (director play-test, 2026-12-25): cars must turn convincingly at speed without slowing to a crawl for moderate corners. Implemented: more tyre grip, quicker steering and more steering lock at speed (D-018).

**Proposed**
- Driving assists as options (traction control, ABS, braking line) — off by default or selectable. ABS and traction control built in Settings as Car default / On / Off, player car only (D-050, Proposal); braking line not built.
- **Driving line (Confirmed, director 2026-12-25, D-026; Implemented):** a dashed guide line along the racing line, blue by default; where the car is too fast to make the corner it turns red, blending blue → red by how much too fast, the red glowing brighter and more vivid the harder you would need to brake (director, D-027), and back to blue as the car slows. On/off in the menu, on by default (saved).
- Manual/automatic gearbox choice.
- Car differences that matter: drivetrain (FF / FR / MR / 4WD), power, weight, tyres.
- Structured events: championships, licence-style tests (GT1 inspiration, own design).

### Arcade Mode

**Confirmed**
- Faster and more exaggerated driving.
- More accessible handling.
- Aggressive drifting.
- **Drift works like kart racers** (director, 2026-12-25): hold the drift button while steering to drift; the drift lasts while the button is held and ends when it is released. Implemented: steering into the drift tightens it, steering away widens it; releasing straightens the car with a small speed boost that grows with drift length (boost approved by the director, D-024). Drift circles about 18–60 m; the turn builds up smoothly over the first half second (D-024).
- More forgiving physics.
- Creative, unconventional and spectacular tracks.
- More chaotic and entertaining racing.

**Proposed**
- Boost / nitro earned by drifting, jumps or near-misses.
- Drift scoring and combo system.
- Strong recovery helpers (auto-straighten after big crashes, quick respawn).
- Optional catch-up for AI (rubber-banding) to keep the pack close — chaos over precision.
- Possibly car-to-car contact as a weapon (bumping/takedown-lite) — needs decision; risks diluting "racing".

### Shared

**Open:** can the same car be used in both modes? (Proposed: yes — each car has a realistic and an arcade handling profile.) Can tracks be shared across modes?

## 3. Vehicle behaviour

**Confirmed**
- Realistic: grounded — traction, braking, acceleration, weight transfer, control.
- Arcade: exaggerated, accessible, forgiving, aggressive drifting.
- **Crashes are not limited** (director, 2026-12-25): a hard enough impact throws the car into the air and into a tumble. Implemented in both modes (slightly softer in Realistic) (D-019).
- Gearbox: 6 speeds; roughly 65 / 95 / 130 / 165 / 205 / 245 km/h at the rev limit in Realistic (Arcade gears are taller). The automatic shifts down while sliding or drifting (bug fixed 2026-12-25).
- **Car roster (Implemented, D-023; names are proposals):** four cars, each with its own body shape, texture and driving character:
  - Toyoda Celibra GT: balanced rear-drive coupe (the original car);
  - Hondo Civvy SR: light front-drive hatchback, high-revving;
  - Mitsubashi Lancet GSX: turbo four-wheel-drive rally saloon;
  - Fjord Mustanger GT: heavy V8 rear-drive muscle car.

  **Added 2026-12-27 (Implemented, D-033; names, specs and prices are Proposals):** three new makers with two cars each: Nissun Skyrider RS (twin-turbo 4WD coupe) and Sylva K (light turbo rear-drive coupe); Mazdo Rotora RS (rotary rear-drive coupe, 9,000 rpm) and Breeze MX (small roadster); Chevrolay Stingrey (V8 sports car) and Nomado (classic V8 wagon). Ten cars in all.

  The AI drives a Hillcrest lap within about 1.5 s with each of them, so they are roughly equal in pace. Names approved by the director. AI opponents drive a mix of cars: the roster is shuffled and dealt out each race (D-024).

**Proposed**
- Every car defined by data (mass, power curve, gears, grip, suspension, drivetrain, body shape) so new cars need no code. **Implemented** (D-023).
- Car classes / performance rating to group cars into fair races.

**Confirmed — future**
- **Car damage:** cars have HP; the model gets visibly beaten up over time. Damage does not need to be realistic, but parts (hood, mirrors, chassis pieces) should be able to come off. Damage affects gameplay: damaged cars handle worse.
- **Wonky cars:** deliberately absurd cars — e.g. 0–100 km/h in 0.01 s and nearly uncontrollable, cosmetic wheel spikes, cars that fly, cars that explode, etc.

- **Car damage D-044 / D-046 (Implemented, awaiting play-test; component design is a Proposal):** damage by component (engine, radiator, gearbox, four wheels, four bodywork sides) from real impacts only. Engine: less power and top speed. Radiator: overheating and steam. Gearbox: slow and missed shifts, lost top gears. Wheels: grip, pull and shake. Bodywork: drag. The body bends and dents where hit; mirrors, wing and scoop break off and bumpers hang then drop. Every contact leaves scrape marks (light contacts only scratch). Steam, smoke and fire. HUD component diagram green → yellow → orange → red with messages. Both modes and AI cars; Settings On/Off; repairs cost money after career and story races. _(D-044's four zones, outline and health % superseded by D-046, 2026-12-27.)_
- **More damage D-048 (Implemented, awaiting play-test; Proposal):**
  - Hood and trunk lid spring open and flap, then tear off in a big crash (engine bay shows); windows crack and shatter (windscreen crazes); lamps smash (night lamps go dark); mirrors dangle, then fall.
  - Wheels much harsher: up to 55% less grip, drag, a strong pull and shaking steering. A broken wheel comes off and the car grinds on the hub.
  - Doors (D-050, reworked D-051 after director feedback): the window is part of the door; a damaged door's latch gives, it swings with braking, cornering and knocks, the wind shuts it at speed, a hard slam can click it shut, and wear on the hinges tears it off.

- **Wonky cars D-045 (Implemented, awaiting play-test; design is a Proposal):** Bonkers Bullet (absurd power + rocket booster), Bonkers Hopper (jump and glide), Bonkers Kaboom (spiked wheels, explodes to blast nearby cars away); "Wonky ability" key (F / B) with a HUD gauge; Arcade quick races only.

- **Content batch D-051 (Implemented, awaiting play-test; names and prices Proposal):** 22 cars in the shop (12 new), 30 missions (22 new, all 13 tracks, each with its own conditions), story season two (5 chapters: forest, old towns, speed kings, royal grounds, volcano island).
- **Tribute badge (D-063, director exception to the IP rule):** a drawn "GT" monogram with "TRIBUTE" marks these tracks in the menu; review before any release.
- **Tribute tracks D-053 (Verified 2026-12-28; names and layouts Proposal):** Lakeshore Grand Prix (sunny lakeside circuit with big grandstands), Bayview Heights (daytime hillside city, square corners and crests), Sentinel Valley (glacier valley under granite cliffs, tunnel), Via Notturna (night streets of an old capital) and Midtown Grid (city blocks between skyscrapers at dusk). Original layouts in the mood of classic PS1-era racing locations; grouped as "Tribute tracks" in the track list, with the game's own TRIBUTE badge on the overview (the GT logo is not used: IP rule, D-OPEN-22). One race mission each (26 tracks, 43 missions).
- **New tracks D-052 (Implemented, awaiting play-test; names and layouts Proposal):** Palm Bay Seafront (seaside, day), Redrock Mesa (desert with tunnel and volcano), Harbour Lights (night city), Greenvale Park (pine parkland, rain), Vineyard Hills (hill town), Frostpeak Ring (snowy mountains), Dusty Ridge (open desert, sunset) and Nightwood (forest at dusk); generated original layouts, each with its own race mission (21 tracks, 38 missions).

**Confirmed (D-050, director):** damage rules of D-044 (both modes, On/Off, repair bills in career and story); wonky cars Arcade only.

## 4. Racing mechanics

**Confirmed**
- Structured racing experiences in Realistic Mode; chaotic racing in Arcade Mode.

**Proposed**
- Race types: single race, time trial, championship series; arcade-only types (drift challenge, elimination).
- Standing or rolling starts.
- Collisions with cars and barriers; off-track surfaces slow the car (Realistic) or are softened (Arcade).
- Penalties for cutting corners in Realistic Mode.
- Grid size target: 6 cars (GT1-like) — open. The prototype offers 4, 6 or 8 cars.

**Implemented (prototype, awaiting play-test)** — see D-016
- Single race against AI opponents (3, 5 or 7) over 1, 3 or 5 laps, on any track with lap timing, in either mode.
- Standing start: cars held on the grid during a countdown (3-2-1-GO); the player starts at the back.
- AI drivers follow a racing line, brake for corners, overtake slower cars, avoid cars alongside and recover from crashes. Three difficulty levels (Easy, Medium, Hard). **Rubber banding (D-034, Implemented):** AI cars ahead of the player ease off and cars behind push, scaled by the gap; the help to the player shrinks with difficulty.
- **Slipstream (D-034, Implemented):** a car close behind another has less drag and gains speed; applies to every car.
- **Realistic feel (D-034, Implemented):** cars feel heavier (more body inertia, slower steering) and grass slows the car strongly.
- **Tyre stacks (D-034, Implemented):** physics objects that scatter when hit.
- Live position and lap counter; results screen with finishing times, gaps and best laps; Enter restarts the race. After finishing, the computer drives the player's car on a cool-down lap.
- Car-to-car collisions (physical contact between all cars).
- The driving mode is fixed for the whole race.

**Implemented 2026-12-28 (awaiting play-test; details Proposal)**
- **Split-screen co-op (D-064, director request):** two players in quick races, top/bottom split, each with their own camera and HUD, against the AI field. Player 2 picks their own car (D-068; the same car as Player 1 is painted yellow) and can drive on the same keyboard with the arrow keys. The race ends when both have finished.
- **Braking guide (D-068):** optional chevrons on the racing line before corners that need braking.
- **Licence tests (D-068):** C, B and A licences of three short tests each (braking box, corners, sectors), medals and bonuses; optional for now (D-OPEN-24).
- **Championship (D-066):** Quick Race series of 4 rounds (the chosen track plus three of the same mode), points 10-8-6-5-4-3-2-1 for the top eight, standings after each round, champion at the end.
- **Reverse layouts (D-066):** any track can be driven the other way in quick races.
- **Performance rating (D-066):** every car has a PR from power-to-weight, drive layout and drag; quick-race opponents are picked mostly within about 22% of the player's PR.

## 5. Progression systems

**Confirmed — future**
- **Currency** earned by playing, spent on cars.
- **Car shop:** browse cars by maker, buy them with currency, and **test drive any car for free** on a racing track before buying.
- **Missions:** challenges where you compete for better times and earn **bronze, silver and gold** medals, rewarding money for the shop (inspired by the mission modes of handheld-era Gran Turismo games; our own design and content).
- **Story mode** (a main pillar): a journey through multiple races around the world; each race has a specific mode. For now a race is either Realistic or Arcade; more race modes may be added later.

**Confirmed (2026-12-25, D-013):** car makers are **fictional, with made-up names clearly inspired by real ones** (e.g. "Fjord" for Ford). Own logos; no real logos or model names.

**Confirmed (director, 2026-12-26, D-030) — M7 progression foundation**
- **Separate careers per mode:** Realistic and Arcade each have their own money, garage and records, like two careers in one game.
- **New career:** choose one of the cheaper cars as a free starter car, plus a little money.
- **Earning (until missions exist):** races pay prize money by finishing position; time trials pay a small bonus for beating your best lap.
- **Quick Race stays:** the current free-play menu remains (any car, any track, no money); careers are separate menu entries where only owned cars can be used and prizes are paid.

**Confirmed (director, 2026-12-26, "fine"):** starter choice between the two cheapest cars (Hondo Civvy SR, Toyoda Celibra GT) and 2,000 in starting money; one save profile per player with automatic saving after every event; amounts shown with a plain "$"-style money symbol (no real currency, no Gran Turismo terms). Prize and bonus amounts are tuned during M7 and revisited with the shop (M8).

**Implemented (2026-12-26, awaiting play-test):** title screen with Quick Race and the two careers; starter pick; career screen with garage of owned cars and record; race prizes by position (1st–8th: $1,000 / 650 / 450 / 300 / 200 / 150 / 120 / 100 at Normal, 3 laps, 6 cars; ×0.7 Easy, ×1.4 Hard; fewer laps or cars pay less, more pay more); time-trial bonus $100 for a first lap with a car on a track, $150 for each new best lap; automatic saving with a backup copy. **Proposal:** these amounts are a first guess to tune with the director.

**Implemented (2026-12-26, M8, awaiting play-test):** car shop in each career, browsed by maker; buy with a confirmation press (the car joins the garage and becomes active); free test drive of any car as a time trial on the selected track, with nothing paid or recorded. **Proposal (unbalanced, D-031):** prices Hondo Civvy SR $9,500, Toyoda Celibra GT $11,500, Fjord Mustanger GT $17,500, Mitsubashi Lancet GSX $21,000. **Proposal:** selling cars later.

**Implemented (2026-12-26, M9, awaiting play-test; all Proposal, D-032):** missions per career, each lending its car. *Time attack:* best valid lap against gold/silver/bronze times (from AI reference laps: gold about 2% faster than the AI, silver 3% slower, bronze 9% slower). *Race:* start last of six, 2 laps; gold 1st, silver 2nd, bronze 3rd. Rewards: time attack $600 / $1,200 / $2,500, race $1,000 / $2,000 / $4,000 (bronze / silver / gold total); a better medal pays the difference. Realistic: First Steps (Hondo, Hillcrest), Rear-Drive Balance (Toyoda), Taming the V8 (Fjord), From the Back (Mitsubashi race). Arcade: Canyon Run (Hondo), Turbo Through the Tunnel (Mitsubashi), Hillcrest Sideways (Toyoda), Canyon Comeback (Fjord race, Hard AI). Mission races do not count in the career race record.

**Confirmed (director, 2026-12-27, D-033) — story mode:** a world tour of chapters, one per location, each with 3–4 events mixing Realistic and Arcade; finishing a chapter opens the next on a world map; a light story with a recurring rival and short intro and closing texts; its own save (money, garage) separate from the careers.

**Implemented (2026-12-27, awaiting play-test; content is Proposal):** five chapters of three events: Hillcrest (Where It Starts), Seaside Highway (The Coast Road), Sunset Canyon (Desert Heat), Alpine Pass (Into the Clouds), Neon Boulevard (Neon Nights, the final). Each chapter ends in a race against the rival Dario Vance, who drives a Nissun Skyrider RS a little above the field's pace. Events open one after another; goals are a finishing place or a lap time; prizes from $1,200 to $10,000, and replays pay 20%. A new story starts with a free starter car and $2,000; the story has its own car shop access and garage.

**Open (future):** full economy balance and car prices (D-OPEN-19, with M8).

**Proposed**
- Realistic: career with money, buying cars, upgrades/tuning, licence tests gating events (GT1-inspired structure, original content).
- Arcade: unlock tracks/cars through challenges and medals.

**Implemented 2026-12-28 (D-063, director "Yes"; values Proposal):** free career races roll their own weather, time of day and hazards (night tracks stay night, wet tracks stay wet, snow only in mountains, sandstorms only in deserts). The roll is shown before the race; harder conditions add to the prize (rain +15%, storm +30%, snow or sandstorm +25%, dusk +5%, night +10%, hazards +20%). Missions and story events keep their fixed conditions (D-051).

**Implemented 2026-12-28 (D-071, director request; values Proposal):** a Garage per car. Career: upgrade parts (engine stages 1–3, weight reduction 1–3, sports/racing tyres, suspension and brakes), priced from the car's price and raising its PR. Career and Quick Race: paint colour, finish (gloss, matte, metallic, pearl, chrome) and decal (stripes, roundel, side band, flames, chequered roof…), with decal colour and race number. Missions and licence tests use stock cars.

**Implemented 2026-12-28 (D-072, director request; values Proposal):** *Joke parts* — deliberately bad parts (square tyres, lawnmower engine, grand piano in the boot, soap brakes, shopping-trolley steering, parachute) that each raise the prize money (+30% to +60%, stacking). *Crates* — earned, never bought: a Tour Crate for each first story goal met (25% on replays), a Street Crate after a Quick Race by finishing place (60 / 40 / 25 / 8%). 38 cosmetic items in five rarities (decals, finishes, roof toppers, trails, underglow, wheel colours), no duplicates; cosmetic only.

## 6. Tracks and environments

**Confirmed**
- Realistic: traditional racing circuits.
- Arcade: creative, unconventional and spectacular tracks.

**Proposed**
- Realistic circuits: varied settings — city street circuit, countryside, coastal, high-speed oval/test course.
- Arcade tracks: jumps, banked walls, loops, shortcuts, moving or destructible scenery, unusual locations.
- Reverse layouts to multiply content cheaply.

**Confirmed — future (diverse tracks)**
- Time of day: day and night.
- Weather: snow, rain, sandstorm, thunderstorm.
- Dynamic hazards: earthquakes, volcano eruptions.
- **Weather and hazards D-047 (Implemented, awaiting play-test; design is a Proposal):**
  - Quick races offer a weather choice: the track's own, Clear, Rain, Thunderstorm (lightning, thunder, gusts), Snow (white ground, flakes, fog) or Sandstorm (dust haze, blowing sand, gusts). Each lowers grip (rain -15%, storm -21%, snow -30%, sand -10%) and visibility.
  - Hazards can be switched on: earthquakes (shaking, jolts, boulders rolling onto the road) on every track, and volcano eruptions (lava fountain, ash, lava bombs that throw and damage cars) at Azores and Sunset Canyon Rush.
  - ~~Careers, story and missions keep the track's own weather with no hazards (D-OPEN-21).~~ Superseded 2026-12-27 by D-051 (director): each mission and story event sets its own weather, time of day and hazards; free career races keep the track's own.
- **Time of day D-049 (Implemented, awaiting play-test; Proposal):** quick races offer the track's own, Day, Dusk (low orange sun) or Night (starry sky, moonlight, street lamps along the road that light the cars, glowing signs); lights on at dusk and night; combines with any weather.
- Track origins (confirmed 2026-12-25, D-014): **real-world circuits**, original fictional tracks, and **homage tracks** inspired by video games and pop culture (our own names and designs; no copies of another game's tracks, names or assets). Real circuit names are used only if checked or licensed before release, otherwise descriptive names.

**Confirmed — future (track variety, director 2026-12-25)**
- New courses must be very varied: by the beach, in the mountains, through caverns, over bridges and through tunnels, along abandoned railway lines, through old towns, and Tokyo-like city streets full of neon signs, among others.

**Implemented (2026-12-27, D-033, awaiting play-test) — first themed tracks (from the variety list):**
- **Seaside Highway** (Realistic): a seafront straight beside an animated sea, a beach with palms and a lighthouse, then a climb into wooded hills with a hairpin.
- **Alpine Pass** (Arcade): banked switchbacks climbing through pines, blocky snow-capped mountains and a painted range behind, a rock tunnel, a fast descent.
- **Neon Boulevard** (Realistic, night): a street circuit of right-angle corners between lit tower blocks, neon signs (made-up words, no brands), street lamps with pools of light and a glowing skyline.

**Verified (approved by the director 2026-12-26, D-026 – D-028)**
- Circuit landmarks: a pit building with a painted garage front along the main straight and a sponsor bridge across the track (both tracks).
- Corner furniture: 150 / 100 / 50 m braking boards on the outside before each big braking zone, and black-and-white tyre stacks against the barrier on the corner outside (both tracks).

**Implemented (2026-12-26, D-028, awaiting director approval)**
- Slice tracks: Hillcrest Circuit (Realistic) and Sunset Canyon Rush (Arcade).
- Start lights on the start gantry: three columns light red one by one during the countdown, all green at GO.
- Sunset Canyon: a rounded rock tunnel through a natural plateau on the calmest straight (dark inside, period-style painted shadow; cars dim inside it), painted canyon cliffs beside the track and a continuous cliff backdrop all around (director feedback 2026-12-26); blocky low-poly background landforms (mountains, plateaus, buttes, ridges, boulders). Tunnel and plateau approved 2026-12-26.
- **Confirmed (director, 2026-12-26):** background structures are low-textured; anything that is not a flat image must be very blocky to fit the aesthetic.
- Start lights: **Verified** (approved 2026-12-26). Countdown sound (director, 2026-12-26; **Implemented**): a low beep at each red light, a different higher, longer tone at GO.
- Track detail in the spirit of the director's GT track-viewer reference: rubber marks painted on the asphalt (racing groove, braking streaks, sliding arcs); lasting tyre marks laid by every car when braking hard, sliding or drifting; kerbs that rise to the outside; gently bumpy grass beside the track and low-poly hills beyond; grandstands full of spectators on steel lattice; layered painted forest walls.

**Implemented (prototype, awaiting play-test)**
- Track system with spline-built road, kerbs, run-off, barriers, banking and elevation; surfaces (tarmac, kerb, grass, gravel) with grip and drag; Arcade softens the off-road penalty.
- Two greybox tracks: Hillcrest Circuit (traditional) and Sunset Canyon Rush (arcade: crest jump, 30° banked turns).
- Time trial: lap timing with checkpoints (shortcuts don't count). Running onto the grass does not invalidate a lap (D-034).
- **Split times (D-034, Implemented):** at each section marker the HUD shows the sector time and the gap to the best lap's split, GT-style.
- **Track looks (D-034, Implemented):** Seaside Highway at sunset; Neon Boulevard lit (lamps both sides, headlights, varied neon and buildings, lit markers); Alpine Pass on a mountainside (3.7 km, windowed gallery facing the valley and the sun); Corkscrew Hills Raceway (real-circuit approximation under D-014). Homage tracks copying another game's layouts are not built (D-034).
- **More tracks (D-035, Implemented):** original tracks in GT-style settings plus real circuits under descriptive names. First batch: Velocity Speedway (banked ring), Pine Ridge Circuit (forest hills, tunnel), Castello Old Town (hillside street course, castle), Royal Parkland Autodrome and Ardennes Forest Circuit (real-circuit approximations). Names and layouts are Proposals.
- **Feedback batch D-036 (Implemented):** laps split into 2–3 sections; rain as a track setting (Corkscrew Hills: wet road, about 15% less grip); straight-line assist; Neon Boulevard exaggerated with parody brand neon (D-013); Alpine Pass switchbacks with a long gallery; Ardennes deep forest; Castello Borgo (house fronts as edges, cobbled road); **Azores** (crater lakes, stone bridge, village, crater switchbacks, rim road). Values, names and layouts approved by the director (D-037).
- **Second track round D-037 (Implemented):** Alpine Pass longer with a blended gallery; Neon Boulevard with Portuguese parody brands, logos and slogans everywhere (D-013); Ardennes cleaned up; Castello Borgo with a continuous stone road, medieval buildings and a **road width that changes over the lap**; Azores rebuilt (7.7 km, gentle corners, tall stone viaduct, bigger village, farms, taller crater walls). Layouts, brand list and widths are Proposals. Alpine Pass and Ardennes approved (D-038).
- **Night car lighting D-038 (Implemented):** on night tracks cars reflect nearby signs and lamps, and brake lights light up when braking. Castello Borgo gets grey flagstones and aqueducts; Azores gets the v3 route (start before a long curved bridge, climb, top, descent round the lake, through the town); D-039: reflections keep the car colour; Azores v4 has a clear climb and descent, more height, S-bends and sharper corners (9.8 km). D-040: street lamps light the cars; softer brake lights; Azores climb is a serpentine, then a long descent to the village (10.3 km). D-041: Azores glen with waterfall. D-042: smooth switchback exits, cliff-edge road over the lake, natural waterfall. D-043: races offer 2 or 3 laps; waterfall in a basalt escarpment. D-046: the waterfall is 56 m tall off a wooded plateau and visible from the approach.
- **Five more tracks (D-070, Implemented):** Glowstone Caverns, Rustline Junction, Sandpiper Bay, Cape Estuary Speedway (Tribute), Metro Skyway (Tribute); one mission each. Names and layouts are Proposals.
- **Trackside sponsor banners D-042/D-043 (Implemented):** every track has advertising banners on its barriers, but only in short groups at the start/finish straight and the biggest corners (no clutter): 32 fictional brands (international and Portuguese parodies, D-013) with emblems and slogans; billboards use the same artwork; they glow at night.

## 7. Menus and user experience

**Confirmed**
- **Wrong-way warning** (director, 2026-12-25): after driving against the track direction for a while, show an arrow at the top of the screen and play a warning sound. Implemented: after 2 s, a flashing red U-turn arrow (pointing the way to turn) with "WRONG WAY" and a two-tone beep; it clears as soon as the car is going the right way again.

**Implemented (D-048, awaiting play-test; layout is a Proposal):** the setup screen has three tabs (Q / E or shoulder buttons):
- **Track:** scrolling list with lap lengths, circuit map, facts and description.
- **Car:** list grouped by maker; showroom with turntable, power, weight and power-to-weight bars, description.
- **Race:** driving mode, event, opponents, laps, difficulty; in quick races also time of day, weather and hazards.

A summary line and the Drive button stay visible. The Car Shop is one list grouped by maker with the same showroom. Every screen fits 1280×720. _(The one-screen two-column layout was superseded by D-048, 2026-12-27: it no longer fitted 13 tracks and 13 cars.)_

**Proposed**
- Main menu → mode select (Realistic / Arcade) → car select → track select → race.
- Clear visual distinction between the two modes in the UI (colour, typography).
- HUD: speed, gear, RPM, position, lap, lap times; arcade adds boost/drift score. **Implemented (2026-12-25):** retro rev-counter dial (red zone, needle, digital speed and gear inside; gear flashes red near the limiter) and a track map with every car as a dot; position, lap and times on the left.
- Full controller support; rebindable controls **Verified (approved 2026-12-26):** Settings → Controls changes the main key of each driving action (taking a used key swaps the two; arrow keys, Esc and other fixed keys stay; Reset to defaults); the in-game help shows the current keys. Gamepad buttons are not remappable yet. **Pause menu Implemented (2026-12-25):** Esc or gamepad Start pauses the game; Resume, Restart, the settings panel, Quit to menu. **Settings Implemented (D-027):** master, effects and music volume, driving line, CRT filter — the same panel in the main menu (Settings button) and the pause menu, saved between sessions.

- **Controller support (D-064, Implemented 2026-12-28, awaiting play-test):** gamepad in every menu (B goes back) and in the game, rumble on impacts and off road (Settings switch), stick steering response (Linear / Smooth / Precise), pad layout shown in Settings → Controls, notice when a controller is plugged in or out. Gamepad buttons are not rebindable yet (Proposal for later).

- **Clean race screen (D-067, Implemented 2026-12-28):** controls list only briefly on the first drive (H toggles it), small fading car/mode line, driving line off by default.

- **Quick Race in steps (D-068, Implemented):** 1 Race (track and settings) → 2 Car (cars and players) → Race!; Back steps back. Careers keep the tabbed setup.
- **Controller remapping (D-068, Implemented):** every driving control can take another button, trigger or stick direction.

## 8. Audio and visual direction

**Confirmed**
- Low-poly 3D graphics.
- Retro racing influence.
- Cohesive visual identity across the game.
- **Period techniques (Confirmed, director 2026-12-25, D-025):** use the same shortcuts 90s console developers used — flat images instead of models where possible, blob shadows instead of real shadows, looped sound samples — both to save resources and because it makes the game look and sound like it came from that era. Implemented: sprite trees and shrubs, painted panorama skies, blob car shadows, looped engine/tyre/wind samples.
- **Palette (Confirmed, director 2026-12-25, D-025):** darker colours with more shades, closer to Gran Turismo's muted, serious look. Implemented: per-track colour grade, darker asphalt, olive grass, muted kerbs and boards, hazier air, darker and more varied trees. Awaiting director approval.
- **Sky (Confirmed, director 2026-12-25, D-026; Implemented):** a smooth, linear blue-to-white gradient from the top of the sky to the horizon (no visible steps — director correction), with a few low-poly clouds.
- **Scan lines (director 2026-12-25):** made clearly visible (CRT filter strength raised). _(Superseded 2026-12-27 by D-057: gentler scanlines, CRT off by default — the director finds them too prominent for the default presentation. The off-by-default part was itself superseded 2026-12-28 by D-063: CRT on by default, gentle scanlines kept.)_
- **Painted images for depth (Confirmed, director 2026-12-25, D-026):** scenery should rely on flat images arranged to create the illusion of depth, as in the GT track viewer: forest walls, crowds and similar.

**Confirmed — future**
- **Better car models:** not necessarily more polygons, but **textured** low-poly models in the spirit of PS1-era Gran Turismo cars (painted texture maps for details such as lights, grilles, windows, decals).

**Implemented (awaiting director approval)** — see D-015
- First textured car: the placeholder coupe now has a 90s sports-coupe body with one painted texture (lights, grilles, plates, panel lines, tinted glass with reflections, 5-spoke rims, 15-bit colour with dithering). Body and rim colours can be changed per car. After director feedback the body has rounded, smooth-shaded edges, deep crimson default paint and a soft, blurry reflection closer to Gran Turismo 1 (D-015 revision).
- **CRT filter (Implemented, D-017; scanlines strengthened 2026-12-25):** scanlines, aperture mask, slight curvature and vignette over the whole game; can be turned on or off in Settings (saved). **On by default again since D-063 (2026-12-28); was off by default and independent of the picture presets since D-057.**
- **Gran Turismo-like scenery (Implemented, D-020):** director request with PS1 reference screenshots. Flat painted sprite trees that turn to face the player (dense forest walls along the circuit), textured grass, asphalt, gravel, sand and concrete, chain-link catch fences, fictional sponsor boards, a lattice start gantry with a START banner, textured mesas, shrubs and cacti in the desert, and 360° painted skies with distant hills or mesas and clouds.
- **Semi-realistic car reflections (Implemented, D-020):** the paint reflects the track's own sky, hills and tree line (blurred on paint, sharper on glass and chrome), replacing the single bright band.
- **Car sound (Implemented, D-021, D-025):** synthesised engine loops pitched with rpm and cross-faded by throttle, tyre squeal, wind at speed, crunches for impacts and landings; every car is heard in 3D. Music is composed by the director (D-022).

- **Period lighting D-055 (Implemented, awaiting play-test; details Proposal):** with the PS1 picture on: no film tone curve, livelier colour, depth-cue fog (crisp foreground), per-vertex lighting on the track, gentle texture swim; trees and crowds redrawn with more realistic detail at no extra geometry.
- **Classic TV picture D-059 (director requirement "capture the old feel"; Implemented, awaiting review; details Proposal):** picture preset with the low-resolution picture blended like a period TV (no hard pixels); Enhanced stays the default pending D-OPEN-23.
- **HD console look everywhere D-062 (director approval; Implemented, awaiting play-test):** the default look of the whole game; no tree pop-in; night tracks without camera-flash effects.
- **HD console look D-061 (director requirement "higher quality… low poly, not pixelized; revamp the entire visuals"; Implemented on the benchmark, awaiting review; details Proposal):** the reference look: low-poly, high-resolution, high-quality textures; pixel looks remain options.
- **PS1 render D-060 (director requirement "build it: widescreen, sharp HUD, light TV softness"; Implemented on the benchmark, awaiting review; details Proposal):** world and cars drawn with the console's rules; picture preset PlayStation; races unchanged until approval.
- **Car pass D-058 (director requirement; Skyrider Implemented, awaiting review; details Proposal):** each car is modelled after the real car GT1 featured, under our parody maker, in the period's style (shape in the polygons, details painted); no GT assets or real logos. One car first (Nissun Skyrider), the rest after approval.
- **Visual overhaul iteration 2 D-057 (Implemented on the benchmark, awaiting review; details Proposal):** calmer painted skies per environment and weather, low-poly and cut-out trees in clumps, texture-based barriers/fence/stands, lower-resolution asphalt with a worn verge, restrained colour per surface, simpler car reflections and tinted glass. Rules: [VISUAL_STYLE_GUIDE.md §7](VISUAL_STYLE_GUIDE.md#7-iteration-2-director-feedback-2026-12-27-d-057).
- **Visual overhaul D-056 (Planned; director brief, details Proposal):** PS1 Gran Turismo inspired art direction as seen through a modern emulator with texture packs; geometry, textures, lighting and fog first, artefacts optional; one identity for Realistic and Arcade. Picture presets Enhanced (default) / Authentic / Modern / Custom (Implemented). Rules in [VISUAL_STYLE_GUIDE.md](VISUAL_STYLE_GUIDE.md). _(Supersedes the D-054 Sharp/Classic/Off switch 2026-12-27.)_
- **Sharper picture D-054 (Implemented, awaiting play-test; director feedback, details Proposal):** default Sharp = 480 lines with lighter dithering and finer wobble; Classic 240 lines or Off in Settings; ground and wall textures at four times the detail. _(D-051's 240-line default superseded 2026-12-27.)_
- **PS1 picture D-051 (Implemented, awaiting play-test; director direction "look basically like GT1 on the PS1", details Proposal):** 240-line square-pixel picture in 15-bit colour with ordered dithering, vertex wobble on cars and track, sharp menus and HUD; on by default, Settings "PS1 picture" switch. Cars: sharp horizon reflection along the sides and stronger shine.

**Proposed**
- ~~Visual reference point choice (faithful retro vs modern low-poly)~~ — resolved 2026-12-27 by D-051: faithful PS1 picture. Original options were:
  (a) a *faithful retro* look — low-resolution rendering, texture warping, dithering, limited palette; or
  (b) a *modern low-poly* look — clean flat-shaded models, modern lighting, retro colour and UI.
  (A hybrid with an optional "retro filter" is also possible.)
- Fictional car designs evoking 90s cars (avoids licensing).
- **More period tricks (Proposal, Claude, D-025):** tree lines drawn as long painted strips instead of single sprites; mesas and distant buildings as flat cut-outs; fog that hides scenery pop-in; lighting painted into textures and vertex colours; fewer sprites far from the road.
- Music: composed by the director (D-022, 2026-12-25); the game will integrate the tracks once provided.

## Superseded requirements

When a requirement changes, the old version is kept here with date and reason.

- **2026-12-27 — "Realistic enforces track limits (four wheels off = lap invalid)"** (§6). Superseded by the director: laps are not invalidated for touching grass (D-034). Checkpoints still stop shortcuts.
- **2026-12-27 — "AI: no rubber-banding"** (§4). Superseded by the director's request for rubber banding that weakens with difficulty (D-034).

- **2026-12-25 — Proposal "Realistic circuits: original fictional circuits (not real-world replicas, avoiding licensing)"** (§6). Superseded by the director's decision to include real-world circuits (D-014).
- **2026-12-25 — Working assumption "fictional makers evoking real-world styles"** (D-OPEN-04). Replaced by the director's decision: fictional makers with parody names clearly inspired by real ones (D-013).
- **2026-12-25 — Arcade drift started by a handbrake flick or a power-slide and held by an assist until the car straightened** (D-016 era implementation). Superseded by the director's request for kart-style hold-to-drift (D-018).
- **2026-12-25 — Strong recovery helpers that keep the car upright after big crashes** (§2 Arcade proposal; air control damped tumbles). Superseded by the director's "don't limit crashes" (D-019): after a big impact the upright assists switch off until the car settles. Recovery remains: reset (R) and AI respawn.
