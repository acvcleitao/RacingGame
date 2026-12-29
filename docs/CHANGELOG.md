# Changelog

_Last updated: 2026-12-29 (D-081 all 38 Tribute layouts reworked toward their originals)_

Newest first. Categories: Added · Changed · Removed · Technical · Fixed · Requirements.

## 2026-12-29 — More tracks and cars; IP rule removed (D-079, D-080)

### Added
- 15 Tribute tracks (GT2–GT7 originals), 7 real circuits (Le Mans, Silverstone, Interlagos, Daytona, Watkins Glen, Willow Springs, Red Bull Ring), each with a mission.
- 29 cars: Japanese icons, European classics and rally cars, supercars, four Le Mans racers (117 cars).
- Snow road surface.

### Requirements
- CLAUDE.md's IP rule removed (D-079).

### Changed
- All 38 Tribute tracks redesigned around their originals' signature moments, in order (D-081); landmarks moved, time-attack targets reset.
- 16 fictional-course Tributes rebuilt to the director's own layouts (D-083), several with crossover bridges; Tokyo Expressway on the real C1 loop (13.75 km).
- 16 Tribute tracks rebuilt on the real streets and roads of their places from map data (Rome, New York, Seattle, Tokyo R246, Hong Kong, Paris, Madrid, Seoul, Chamonix, Zermatt, Grindelwald, Stresa, Riquewihr, Val d'Orcia, Grand Canyon, Yosemite) (D-082); Amalfi, Tokyo Expressway, Swiss Alps and Tahiti keep their layouts.
- Monza, Spa and Laguna Seca rebuilt to match the real circuits from map data; Lakeshore GP rebuilt to the director's Mid-Field layout with a crossover bridge (D-082). Story and licence goals on those tracks rescaled.
- Test Course stretched to 10 km; landmark buildings for Rome Night (amphitheatre, obelisk square), New York (plaza with arch and towers) and Mid-Field (grandstand, control tower, lakeside tower and pier).

## 2026-12-28 — Original names on tracks, play-test fixes (D-078)

### Added
- Tribute tracks show "after <original>" beside the badge; real circuits show their real name.
- Tow Matter: modelled tow boom with a swinging chain and hook.

### Fixed
- Pause menu ran off the screen (settings now scroll).
- Long track descriptions ran over the buttons on Quick Race step 1.
- Hazards test made repeatable (fixed random seed).

## 2026-12-28 — Thirty-four more cars and film-car signatures (D-076, D-077)

### Added
- Cars (88 in all): Demia GT, Aristoc, Presto, Legnam; DeLoreon, Beedle, Series E, Mustanger '68, DV5, Dreier, Falkon, Fyrebird, Charjer, Californio, GT-41, Thunderburd; Wrangle, Cherroky, Ranger, Altar; Model Ess, Cyburtruck; film cars Batmobeel, Ecto-Uno, K.I.T.T., DV5 Agent, Mustanger Pursuit, Falkon Interceptor, McKween, Tow Matter, Thunderburd Road Trip, Time Racer, Beedle 53, Bumbelbi.
- Film-car signatures: KITT's scanner and voice, Ecto light bar and siren, time-machine fire trails, afterburner, supercharger whine, radio chatter, horns, smoke screen.
- Racing numbers drawn on both doors (readable on each side).

, joke parts, 23 tracks, 26 cars (D-071…D-075)

### Added
- Garage: upgrade parts (engine, weight, tyres, suspension, brakes), paint colours, finishes (gloss, matte, metallic, pearl, chrome), decals with colour and race number; paint and decals also in Quick Race.
- Joke parts: square tyres, lawnmower engine, grand piano, soap brakes, shopping-trolley steering, parachute — each raises prize money.
- Crates: Tour Crates from story goals, Street Crates after Quick Races (better odds for better places); 38 cosmetics (decals, finishes, roof toppers, trails, underglow, wheel colours); Crates screen with reveal.
- Tribute tracks: Grauhorn Village, Dockside Nocturne, Poggio Dorato, Cascade Ridge, Montevento, Highfield Speedring, Alpweide, Darkpine Gorge, Ambermoor Ring, Westmark Proving Ground, Crimson Gulch Speedway, Motu Ridge Trail (dirt), Kasumi Avenue, Jade Harbour, Costa Limonara, Avenida Castellar (47 tracks), each with a mission.
- Real circuits (D-075): Ise Bay Figure Eight, Kanto Club Circuit, Snowcap Peak Speedway, Eifel Mountain Ring, Riviera Harbour Circuit, Tablelands Mountain Circuit, Kentish Downs Circuit (54 tracks), each with a mission.
- Cars: 26 more from the classic roster (54 cars).
- Electric cars: motor-whine sound.

### Changed
- 19 car bodies rebuilt so each class looks distinct; Elisa nose; prices of Gryphon, NXR, Gusto, DV7.

### Fixed
- Metro Skyway: lit city on the ground below; Cape Estuary: curved natural beach.

## 2026-12-28 — Car fixes, six new cars, five new tracks (D-069, D-070)

### Added
- Cars: Hondo NXR, Mitsubashi Gusto VR-4, Toyoda Mister GT, TVX Gryphon 500, Ashton Marvin DV7, Toyoda Chazer Tourer (28 cars).
- Tracks: Glowstone Caverns, Rustline Junction, Sandpiper Bay, Cape Estuary Speedway (Tribute), Metro Skyway (Tribute) (31 tracks), each with a mission.
- Track scenery extras: extra tunnels/caverns with lamps, rail yard and viaduct, road bridges over water, skyway deck and gantries, beach resort.

### Fixed
- Pale smear at the wheel arches (all lofted cars); livery slash moved onto the doors.
- Celibra intake, Elisa shape, Familio hatch, Stingrey rear glass; black zigzags on front/rear screens.

## 2026-12-28 — Quick Race in steps, licences, controller remapping, braking guide (D-068)

### Added
- Quick Race in steps: 1 Race (track and settings) → Next → 2 Car (cars and players) → Race!
- Player 2 chooses their own car; "Player 2 uses" Auto / Keyboard (arrows) / Controller; shared keyboard: WASD for player 1, arrows for player 2.
- Controller remapping in Settings → Controls (buttons, triggers, stick directions; swaps; reset).
- Licence tests in both careers: C, B, A licences, three tests each, medals and licence bonuses.
- Braking guide (Settings): yellow and red chevrons before corners that need braking.
- Tool: tools/measure_licences.gd (AI runs → licence targets).

### Changed
- The Players setting moved from the race settings to the Car step.
- Careers get a Licences button next to Missions.

### Technical
- Repository history rewritten to remove a third-party article copy (now in .gitignore).
- New tests: quick race steps (with player 2's own car on the arrows), braking guide, controller remapping, licences; setup-menu test now covers the career tabs.



### Changed
- Controls list shows for 8 s on the first drive of a session, then fades (H shows it again).
- Car/mode line in the top left is smaller and fades out after 5 s; it reappears briefly when camera, gearbox or mode changes.
- Driving line off by default (Settings switch kept).

## 2026-12-28 — Controller, split screen, career conditions, championships (D-063…D-066)

### Requirements
- Director approved all earlier work (marked Completed). CRT on by default; GT monogram on the Tribute badge (director exception to the IP rule, review before release); weather, time of day and hazards outside quick races; controller support and 2-player split screen in quick races.

### Added
- Gamepad support across menus and driving, rumble (Settings switch), stick steering response (Linear / Smooth / Precise), pad layout in Settings → Controls, controller connected/disconnected notice. B goes back in menus.
- Quick Race → Players "2 (split screen)": top/bottom split, own camera and HUD per player, Player 2 in the same car painted yellow, race ends when both finish. Two pads, one pad or a shared keyboard.
- Career races roll their weather, time of day and hazards, shown before the race with a prize bonus (up to +30% per condition, added up); the reward shows the bonus.
- Performance rating (PR) for every car, shown in the shop and garage; quick-race opponents picked mostly near the player's PR.
- Quick Race → Series "Championship (4 rounds)" with points and standings.
- Quick Race → Direction "Reverse" for every track.
- HD scenery textures: lighter road with wear streaks, detailed leaves and tree line.
- Car pass (D-058): all 21 cars rebuilt after the Skyrider: new low-poly bodies with their own painted textures (pop-up lamps, targa and soft tops, two-tone paint, wagon and saloon shapes, new whale-tail and tall wings). The wonky cars keep their own look.

### Changed
- CRT effect on by default (existing players get it on once).
- Tribute badge shows a "GT" monogram with "TRIBUTE".
- Garage ordered by how close each car is to the player's PR.

### Technical
- Input actions per player (p1_/p2_ prefixes), pad assignment for split screen; race manager waits for every human; HUD follows its own player.
- Settings file path overridable (tests no longer touch the player's settings).
- New automated tests: controller, career conditions, split screen, performance rating, championship, reverse tracks.

## 2026-12-28 — HD console look everywhere (D-062, M16)

### Changed
- The whole game (races, test drives, menu car preview) uses the HD console look by default.
- Trees are 3D models at every distance in this look (no more pop-in from 3D trees turning into flat cards).
- Night tracks: no more random white flashes on video screens; softer marquee bulbs; lamp flares fade when passed close and far away (Neon Boulevard "camera flash" effect).

### Technical
- HD scenery and car shaders take local lights (headlights, flashes) on top of the period lighting.

## 2026-12-28 — HD console look: new visual direction (D-061, M16)

### Requirements
- Director: the target is the period game upscaled in an emulator, low-poly with high-quality textures, not pixelated. The pixel looks stay as options.

### Added
- Visual benchmark look 5, **HD console**: full resolution, smooth full-detail textures, no wobble/warp/dither, period lighting and haze, punchier colour, clear reflections on the car.
- Period car shadow: a hard-edged dark polygon under the car (HD console and PS1 render).
- Benchmark launch option to open in a given look and picture preset.

## 2026-12-28 — PS1 render on the benchmark (D-060, M16)

### Added
- Visual benchmark look 4, **PS1 render**: the world and cars drawn with the console's rules (240 lines widescreen, pixel-snapped corners, warping textures, small unsmoothed textures, per-corner lighting, 15-bit colour with the console dither on shaded surfaces only), sharp HUD, light TV softness.
- Picture preset **PlayStation**; the preset button cycles Enhanced → PlayStation → Classic TV → Authentic → Modern.

### Technical
- New PSX shaders for track surfaces, other scenery and car paint; large ground polygons are cut into smaller ones on load.

## 2026-12-28 — Classic TV picture; Skyrider round 2 (D-059, M16)

### Added
- Picture option **TV softness** and preset **Classic TV**: the low-resolution picture is blended like a period TV instead of shown as hard pixels.
- Rim style 5: wide, bright five-spoke (used by the Skyrider).

### Changed
- Iteration 2 car paint: smooth bright sky sheen on the bonnet, roof and boot; near-black glass with a soft streak.
- Skyrider: wheels fill the arches; slightly higher waistline; darker glass in its texture.
- The picture preset button cycles Enhanced → Classic TV → Authentic → Modern.

## 2026-12-28 — Car pass, first car: Nissun Skyrider (D-058, M16)

### Added
- New Skyrider body modelled after the real mid-90s coupé in the GT1 roster (no GT assets): rounded cross-sections, flared wheel arches, crowned bonnet and roof, sloping glasshouse with tumblehome, short pedestal wing.
- New Skyrider texture: slanted headlights, narrow grille with our own emblem, big lower intake and fog lamps; four round tail lamps in a dark panel; door and quarter windows with a black pillar; shut lines, handle, side markers, fuel flap.

### Changed
- Detachable bumpers on lofted cars are a slim black lip (the bumper itself is painted on the body).

### Fixed
- Matte details on 21 car textures (lamps, grilles, plates, black trim) were being recoloured at import; all cars now show their painted details.

### Technical
- `CarLoft` body builder and loft texture painter; `flank_lean` shader switch; the texture generator can repaint single cars.


### Added
- Benchmark: iteration 2 look (F1 now cycles v0.1 / iteration 1 / iteration 2).
- Sky panoramas for temperate, overcast, dusk, desert and alpine settings: softer clouds, calmer blue, three hazy hill ranges.
- Low-poly trees (tiered pines, poplars, round broadleaves, bushes) near the camera and painted cut-outs far away, in clumps with varied greens and heights; simpler painted tree line.
- Texture-based concrete barriers, catch fence and grandstands; lower-resolution asphalt with grain, subtle rubber and skid marks; worn verge beside the kerbs.
- Car paint for iteration 2: per-vertex lighting, simpler reflections, tinted glass.
- Reference library folders (references/visual_style/) with notes on how to use them.

### Changed
- CRT effect is off by default and independent of the picture presets; gentler scanlines when on.
- Iteration 2 colour: grass and ground less saturated per surface, deeper distance haze; kerbs and cars keep their contrast.

### Requirements
- Director feedback on benchmark 1: approve direction, iterate on vegetation, sky, structures, road, cars and colour; CRT separate; compare Enhanced / Authentic with and without CRT before rollout.

## 2026-12-27 — Visual overhaul started (D-056, M16)

### Added
- Visual style guide (docs/VISUAL_STYLE_GUIDE.md) with audit, plan and performance risks.
- Picture presets Enhanced (default), Authentic, Modern and Custom; Picture options page (3D resolution, colours, dithering, vertex wobble, texture swim, period lighting).
- Visual benchmark scene (from Picture options) to compare the v0.1 look with the new look.

- New look on the benchmark (switch with F1): painted sky with clouds and distant hills (overcast in rain), asphalt, kerbs and edge lines textured along the track, matt period lighting in full colour, chunkier rain.

### Changed
- Low-resolution 3D is now rendered at that resolution (faster) while menus and HUD stay sharp; replaces Sharp / Classic / Off.

### Requirements
- Director brief: PS1 Gran Turismo inspired art direction, as seen through a modern emulator with texture packs; effects are options.

## 2026-12-27 — Period lighting, trees and crowds (D-055)

### Changed
- With the PS1 picture on: linear colour without the film tone curve, livelier saturation, depth-cue fog (crisp foreground), per-vertex lighting on track surfaces, gentle texture swim; night tracks slightly lower exposure.
- Trees (pine, broadleaf) and the grandstand crowd redrawn with realistic detail; same number of objects.

## 2026-12-27 — Sharper picture, detailed textures (D-054)

### Changed
- PS1 picture Sharp by default: 480 lines, lighter dithering, finer vertex wobble and scanlines; Settings cycles Sharp / Classic (240) / Off.
- Ground and wall textures at four times the detail (asphalt, grass, concrete, gravel, sand, snow, rock, granite, paving, cobbles, roof tiles, house and city walls, pit walls).

### Requirements
- Director feedback: keep the pixel look but search for realism: detailed textures on simple models.

## 2026-12-27 — Tribute tracks (D-053)

### Added
- Lakeshore Grand Prix (sunny lakeside circuit with big grandstands), Bayview Heights (daytime hillside city, square corners and crests), Sentinel Valley (glacier valley under granite cliffs, tunnel), Via Notturna (night streets of an old capital) and Midtown Grid (city blocks between skyscrapers at dusk) (26 tracks).
- "Tribute tracks" group in the track list and a TRIBUTE badge on their overview.
- 5 race missions, one per Tribute track (43 missions).

### Changed
- Daytime city tracks show a daylit skyline.

### Requirements
- The GT logo requested for the badge was not used (IP rule); the game's own emblem is shown (D-OPEN-22).

## 2026-12-27 — Eight new tracks (D-052)

### Added
- Palm Bay Seafront (seaside, day), Redrock Mesa (desert with tunnel and volcano), Harbour Lights (night city), Greenvale Park (pine parkland, rain), Vineyard Hills (hill town), Frostpeak Ring (snowy mountains), Dusty Ridge (open desert, sunset) and Nightwood (forest at dusk) (21 tracks).
- 8 new race missions, one per new track, with their own conditions (38 missions).

### Technical
- Track layout generator (original smooth layouts checked for corners, gradient and spacing); build-and-lap test covers the new tracks.

## 2026-12-27 — Swinging doors, event conditions, PS1 picture, more content (D-051)

### Added
- PS1 picture (on by default, Settings switch): 240-line picture, 15-bit colour, dithering, wobbling vertices on cars and track.
- 12 new cars (Subaro Impressor WRX, Hondo Prelyde SiR, Toyoda Supremo RZ, Toyoda Sprintr 86, Mitsubashi Eclipso GS, Nissun 300ZR, Mazdo Familio GT-X, Fjord Escapade Cosmo, Chevrolay Camarro Z, Dodgy Viperion GTS, Lotos Elisa S, Peugeut 360 S16).
- 22 new missions across all 13 tracks; story season two (5 chapters, 15 events).
- Missions and story events have their own weather, time of day and hazards, shown on their cards.

### Changed
- Doors carry their window, swing on their hinges, can slam shut again and wear off.
- Car sides reflect a sharp horizon line; paint shine stronger.

### Requirements
- Director: fixed conditions per mission/story event (D-OPEN-21), as much content as manageable (D-OPEN-06), faithful PS1 look (D-OPEN-08).

## 2026-12-27 — Doors, driving assists, decisions confirmed (D-050)

### Added
- Doors spring ajar in side hits, flap while driving and come off in hard hits, showing the cabin.
- Settings: ABS and Traction control (Car default / On / Off) for the player's car.

### Requirements
- Director confirmed the damage rules (both modes, On/Off, repair bills) and wonky cars in Arcade only (D-OPEN-16 and D-OPEN-18 resolved).

## 2026-12-27 — More damage, new menus, time of day (D-048, D-049)

### Added
- Hood and trunk lid spring open, flap and tear off in big crashes (engine bay underneath); windows crack and shatter; head and tail lamps smash (and go dark at night); mirrors dangle before falling; broken wheels come off and roll away.
- Time of day for quick races: the track's own, Day, Dusk or Night (stars, moonlight, street lamps along any track).

### Changed
- Damaged wheels hurt much more: less grip, drag, a strong pull and shaking steering.
- Setup screen rebuilt as Track / Car / Race tabs with a circuit map, a car list grouped by maker with stat bars, and a summary line; the Car Shop is one list grouped by maker.

### Fixed
- Race options hidden under the footer on a 1280×720 screen.
- Two flaky automated tests (wind gusts tied to the clock, boulder test timing) and a test leaving its scene behind.

## 2026-12-27 — Weather and hazards (M13, D-047)

### Added
- Weather for quick races: the track's own, Clear, Rain, Thunderstorm (lightning, thunder, gusts), Snow (snowy ground, flakes, fog) and Sandstorm (dust haze, blowing sand, gusts), each with less grip and shorter visibility.
- Hazards for quick races: earthquakes (shaking, jolts, boulders rolling onto the road) and volcano eruptions (lava fountain, ash, lava bombs) at Azores and Sunset Canyon Rush, which now have a volcano on the horizon.
- Quick Race screen: "Conditions" row with Weather and Hazards.

## 2026-12-27 — Car damage rework and taller waterfall (D-046)

### Changed
- Car damage works per component: engine, radiator, gearbox, four wheels and four sides of bodywork, each changing the car (power and top speed, overheating, missed shifts and lost gears, grip, pull and shaking steering, drag).
- The body bends and dents where it is hit; mirrors, wing and hood scoop break off; bumpers hang then drop; bent wheels lean.
- Every contact leaves scrape marks along the slide (light contacts only scratch), with sparks; new soft steam, smoke and flames; debris burst on hard hits.
- HUD: component diagram (green → yellow → orange → red) with messages such as "Engine Broken", replacing the outline and health %.
- Azores waterfall: 56 m tall off the edge of a wooded plateau, wider water, visible from the approach.

## 2026-12-27 — Wonky cars (M12, D-045)

### Added
- Three wonky cars from Bonkers Motor Co. for Arcade quick races: Bullet (rocket booster), Hopper (jump and glide), Kaboom (spiked wheels, explodes to blast nearby cars away).
- "Wonky ability" key (F, gamepad B), rebindable in Settings; HUD ability gauge; controls help line.

## 2026-12-27 — Car damage (M11, D-044)

### Added
- Car damage in both modes and for AI cars: real impacts dent and scuff the body where it was hit, knock off mirrors and bumpers, make the engine smoke, and cost power and grip; a bent car pulls to one side.
- HUD damage outline with health %.
- Settings: "Car damage: On/Off".
- Repair bill after career and story races.

## 2026-12-27 — Fewer banners, Azores laps and waterfall formation (D-043)

### Changed
- Sponsor banners only at the start/finish straight and the biggest corners of each track.
- Azores races offer 2 or 3 laps (default 2).
- Azores waterfall: falls from a cleft in a long basalt escarpment that begins well before it; three strands of water and churning foam.

### Fixed
- Azores: road deformed at the exit of the last switchback before checkpoint 8.

## 2026-12-27 — Sponsor banners everywhere, Azores corner exits and cliff edges (D-042)

### Added
- Sponsor banners along the barriers of every track: 32 fictional brands (16 international, 16 Portuguese) with their own colours, emblems and slogans; they glow at night.
- Azores: two cliff-edge stretches in the glen with an open view over the lake.

### Changed
- Roadside billboards show the new brand artwork.
- Azores waterfall: basalt columns, moss, a wavering water sheet, boulders round the pool.

### Fixed
- Azores: road deformed at the end of each switchback (checkpoints 4–7), and a kink before the climb.

## 2026-12-27 — Azores glen and waterfall, steeper serpentine (D-041)

### Added
- Azores glen (checkpoints 8–12): dense giant forest on both sides, ferns, mossy boulders, mist, and a waterfall falling down a rock face into a pool beside the road.

### Changed
- Azores serpentine steeper (11.5%, top about 212 m); switchbacks wider.

### Fixed
- Azores: the deep dips in the ground between the serpentine's stretches of road.

## 2026-12-27 — Lamps light the cars, Azores serpentine (D-040)

### Changed
- Night tracks: street lamps now light the car body (in the car's own colour), and every neon sign is reflected (most were being missed).
- Brake lights: dimmer lamp and glow, no flare.
- Azores: the climb is a serpentine of four wider switchbacks up to about 190 m; a rolling run along the top; a steady 8% drop to the lake floor and on to the village; banking smoothed (no more bumps on the first sharp corner). 10.3 km.

### Technical
- Track length limit in the checks raised to 11 km.

## 2026-12-27 — Reflections fix, Azores v4 (D-039)

### Changed
- Car reflections on night tracks are now small sharp highlights only; the paint keeps its own colour.
- Azores: 9.8 km layout with a clear climb (floor to about 188 m, S-bends, two switchbacks), a short crest, a long descent round the blue lake, a right-left flick at the town's edge and a double bend on the pastures.

### Requirements
- Feedback recorded as D-039.

## 2026-12-27 — Night car lights, Castello aqueducts, Azores v3 (D-038)

### Added
- Cars on tracks with street lights reflect the nearby neon signs and lamps: moving glints and a soft coloured glow on paint, glass and chrome.
- Brake lights on night tracks: the rear lamps brighten, flare and cast a red glow when a car brakes (player and AI).

### Changed
- Castello Borgo: grey flagstone road; the street arches are replaced by two tall two-tier stone aqueducts that cross the street and run on over the rooftops.
- Azores: new 7.6 km route: start beside the village, a long curved stone bridge between the blue and green lakes, the town's edge, the climb up the crater wall, a short top run, a long descent round the blue lake, the west-shore pastures and the middle of the village.

### Requirements
- Alpine Pass and Ardennes approved (FB-19, FB-24, FB-27, FB-29 Completed). Feedback recorded as D-038.

## 2026-12-27 — Second track feedback round (D-037)

### Changed
- Alpine Pass: new 4.9 km layout with a downhill loop; the gallery roof is covered by the hillside; the ground never rises over the road; clouds are kept away from the circuit.
- Neon Boulevard: every sign has its own space (no overlaps); 32 Portuguese parody brands with emblems and slogans on posters with chasing bulbs, animated video screens, branded shop awnings, logo boards, corner chevrons, light strings and a blimp with screens.
- Ardennes: big trees no longer cut into the road area, painted tree walls removed, kerbs, tyre stacks and lines toned down, mist fades softly where it meets the ground.
- Castello Borgo: continuous worn stone road; medieval houses (jettied upper floors, timber beams), tower houses and street arches; the road widens and narrows over the lap.
- Azores: new 7.7 km layout with gentle corners; a crater about 3.5 km across with taller walls; a tall arched stone viaduct between the lakes; a larger village denser towards its centre; farms, cows and dry-stone walls; thousands of cedars on the crater walls.

### Technical
- Variable road width per track (racing line, AI and lap rules follow it); faster nearby-road lookup for scenery; animated neon shader; soft mist edges; new stone paving and old facade textures.
- Tests: track length limit raised to 10 km, AI lap time limit raised; new checks for street arches, changing width and the stone bridge.

### Requirements
- Director feedback recorded as D-037; D-036 Proposals and the Castello Borgo name approved.

## 2026-12-27 — Director feedback: sections, rain, track reworks, Azores (D-036)

### Added
- **Azores (6.0 km, new track):** a volcano road on São Miguel inspired by Sete Cidades: start on the causeway between a blue lake and a green lake, over an old stone bridge, through a white-walled village with a church, up switchbacks on the crater wall past hydrangea hedges and cedars, and along the rim to a viewpoint.
- **Castello Borgo (1.6 km, new track):** an old-town variant where the house fronts are the track edges and the road is cobbled stone.
- **Rain:** Corkscrew Hills is now a rain track: falling rain, rain sound, grey sky, wet shiny road, headlights on and about 15% less grip.
- **Straight-line help:** with the wheel centred the car settles straight on straights instead of wandering (adjustable in the tuning panel).
- **Neon Boulevard:** parody brand neon everywhere (shops, blades, rooftops, video screens), searchlights sweeping the sky, red tower beacons, star-shaped light flares on lamps and car lights, spotlights on arms lighting the boards, a navy night sky with glow.
- **Ardennes deep forest:** many more and much taller trees, ferns, mossy rocks, mist and flocks of birds with birdsong.

### Changed
- **Sections:** a lap now has 2 sections (3 on laps of 2.5 km or more) instead of one per marker.
- **Sunset Canyon Rush** is at sunset; **Seaside Highway** is a little brighter.
- **Alpine Pass** rebuilt as a 4.8 km switchback road with stacked hairpins, a balcony and a long stone gallery with a grass roof that blends into the mountain.
- **Pine Ridge** no longer has the canyon tunnel.
- **Walls:** the Neon Boulevard walls are higher, and catch fences now stop cars on every track.

### Removed
- The coloured squares on top of the Neon Boulevard buildings.

### Requirements
- Director feedback batch recorded as D-036.

## 2026-12-27 — Five new tracks (D-035)

### Added
- **Velocity Speedway (3.1 km):** a fast ring with two steeply banked turns and a bent front straight lined with grandstands; flat out almost all the way, so slipstreaming decides races.
- **Pine Ridge Circuit (3.1 km):** a forest circuit in the hills: a climb, a fast sweeper, a crest into a rock tunnel and a winding descent.
- **Castello Old Town (2.5 km):** a street course through a hillside old town of coloured stucco houses with tiled roofs, bell towers, cypresses and olive trees, climbing to a hairpin under a castle.
- **Royal Parkland Autodrome (5.7 km):** a flat, very fast circuit in a wooded park with long straights and chicanes, based on a famous Italian circuit (descriptive name, D-014).
- **Ardennes Forest Circuit (5.4 km):** a long forest circuit with big climbs and drops (a steep uphill left-right-left after a valley), based on a famous Belgian circuit (descriptive name, D-014).

### Changed
- The track menu shows four columns so all 11 tracks fit.

### Requirements
- The director chose both original GT-style tracks and more real circuits (D-035, resolves D-OPEN-20). The two real-circuit layouts are approximations.

## 2026-12-27 — Director feedback: driving, tracks and cars

### Added
- **Split times (GT-style):** passing each section marker shows the sector time and the gap to the same point on your best lap (green faster, red slower); the lap line shows the lap time and gap.
- **Slipstream:** close behind another car you have less drag and gain speed ("SLIPSTREAM" shows on the HUD). Works for AI cars too.
- **AI rubber banding:** AI cars ahead of you ease off and cars behind push harder, scaled by the gap; the help you get shrinks on Medium and is small on Hard (D-034).
- **Tyre stacks have physics:** each tyre flies when a car hits the stack.
- **Night racing:** cars on Neon Boulevard have headlights (glowing lamps and a beam on the road) and red tail lights.
- **Neon Boulevard:** street lamps on both sides; buildings of many shapes (stepped towers, round towers, twin slabs, low shops, towers on podiums); neon in many places: words on walls, blade signs over the pavement, rooftop logo billboards for made-up brands with glowing emblems, shopfront strips, neon tubes up building corners and logo signs hung across the road. The start gantry, sponsor bridge, boards and distance markers are lit and readable at night.
- **Alpine Pass rebuilt (3.7 km, was 1.5 km):** the road now runs high on the side of a snow-capped mountain, 200–285 m above the valley: a long climb with a hairpin, a high balcony and a fast descent past a second hairpin, with real 6–9% climbs and drops. The tunnel is now a **gallery cut into the cliff with windows on the valley side**, facing the sun: sunlight falls through in stripes. Mountains stand across the valley, clouds float below the road.
- **New track: Corkscrew Hills Raceway (3.3 km, Realistic):** a hill circuit following the corner sequence of a famous Californian circuit (allowed under D-014, descriptive name): downhill kink into a tight hairpin, square infield corners, a long climb and a plunging left-right corkscrew, a sweeping downhill curve and the final hairpin. The layout is an approximation (see D-034).
- **Car looks:** each car now has its own headlights (round, rectangular, pop-up, slim), tail lights (round, full-width bar, quad blocks, tall split blocks), rims (five-spoke, mesh, dish, steel with hubcap, ten-spoke) and livery (twin stripes, side stripe, two-tone, roundel, side flash); some cars gained a hood scoop, a tall GT wing or a ducktail. All designs are our own.

### Changed
- **Start countdown** beeps are quieter and lower.
- **Seaside Highway is now a sunset track:** low orange sun over the sea, warm sky and haze, a sunset sky reflected in the cars.
- **Realistic mode:** cars feel heavier (slower to turn in and settle, slower steering) and grass slows the car much more.
- **Laps are no longer invalid for running onto the grass**; cutting the course is still caught by the checkpoints.
- Story mode's mountain chapter races are shorter (1, 1 and 2 laps) because the new Alpine Pass is much longer.

### Requirements
- Director feedback recorded as D-034. Requests to copy Gran Turismo car models, textures and fictional track layouts were not carried out: they conflict with the project's IP rule and D-014; alternatives are proposed (D-OPEN-20).

## 2026-12-27 — Story mode (M10), new cars and tracks

### Added
- **Story mode** (first button on the title screen): a racing tour in five chapters across a world map: Hillcrest, the coast, the desert, the mountains and a night city for the final. Each chapter has three events mixing Realistic and Arcade, with a short story text before and after.
- **A rival, Dario Vance**, waits at the end of every chapter in a fast black-and-gold coupe.
- Story mode has its own save: pick a free starter car, earn prize money by meeting each event's goal, buy cars in the shop and choose which one to drive. Won events can be replayed for a smaller prize.
- **Six new cars from three new makers:** Nissun Skyrider RS and Sylva K, Mazdo Rotora RS and Breeze MX, Chevrolay Stingrey and Nomado.
- **Three new tracks:** Seaside Highway (sea, beach, palms, lighthouse, hill climb), Alpine Pass (switchbacks, pines, snowy peaks, tunnel) and Neon Boulevard (night streets, towers, neon signs, street lamps).

### Changed
- Quick Race shows the cars and tracks in compact grids so the bigger roster fits.

### Requirements
- The director approved the missions and the menu look and chose the story design (D-033).

## 2026-12-26 — Missions (M9) and new menu look

### Added
- **Missions** in each career ("Missions" on the career screen): four per career. Time attacks ask for a lap under the target time; races start you at the back and ask for a podium. The mission lends you its car.
- **Medals:** bronze, silver and gold, each with a money reward paid once; a better medal later pays the difference. Medals and best results are saved, and the title screen counts your medals.
- In a mission the HUD shows the targets, and a message announces the medal and the money as soon as you earn it. Esc takes you back to the missions screen.

### Changed
- **New menu look** (director request): slanted racing-style buttons with a yellow highlight, dark panels, a moving grid background with livery stripes, and a bottom bar with control hints and your career money. The pause menu and settings use the same style.

### Requirements
- The director approved the car shop and started M9 (D-032).

## 2026-12-26 — Car shop (M8)

### Added
- **Car shop** in each career ("Car Shop" on the career screen): browse by maker, see each car on the turntable with its specs, description and price, and your balance.
- **Buying cars:** press Buy and then Confirm; the car goes straight into your garage and becomes your active car. If you can't afford it, the shop says how much more you need.
- **Free test drives:** drive any car in the shop on the selected track as a time trial; nothing is paid or recorded, and Esc takes you back to the shop.
- First car prices (a proposal, to balance later): Hondo Civvy SR $9,500, Toyoda Celibra GT $11,500, Fjord Mustanger GT $17,500, Mitsubashi Lancet GSX $21,000.

### Requirements
- The director approved the careers (M7) and the countdown beeps, and started M8; balancing comes later (D-031).

## 2026-12-26 — Careers (M7)

### Added
- **Title screen:** Quick Race (free play, unchanged), Realistic Career, Arcade Career, Settings, Quit. Each career button shows its money, cars and wins.
- **Two separate careers** (D-030): a new career lets you pick a free starter car (Hondo Civvy SR or Toyoda Celibra GT) and gives you $2,000.
- **Career screen:** your money and record (races, wins, podiums), track and event choice, and a garage that lists only the cars you own. The driving mode is fixed by the career.
- **Prize money:** races pay by finishing position (1st $1,000 at Normal difficulty over 3 laps with 6 cars; more for harder AI, more laps and bigger fields). Time trials pay $100 for your first lap on a track with a car and $150 each time you beat your best lap.
- The results screen shows the prize and your new balance; a time-trial bonus appears on screen when you set the lap.
- **Automatic saving** after every race and bonus, with a backup copy so a damaged save file does not lose your career.

## 2026-12-26 — Countdown sound

### Added
- **Countdown beeps** (director request): a short low beep as each start light comes on (3, 2, 1) and a longer, higher tone at GO.

## 2026-12-26 — Vertical slice (M6) completed

### Requirements
- **Progression decisions (D-030):** separate careers for Realistic and Arcade; a new career starts with a free starter car of your choice; races pay prize money and time trials pay a best-lap bonus; Quick Race (free play with every car) stays. M7 tasks added to the task tracker.
- The director closed M6: the slice is approved, the revised Canyon background is approved, the car sound closes as it is, and the music moves to the backlog until the director's tracks are ready (D-029).
- Next milestone: M7, progression foundation (save/load, profile, money, garage).

## 2026-12-26 — Canyon background landforms

### Changed
- **Less repetitive background** (director feedback: "a lot of patterns"): the painted cliffs rise and fall and stretch differently along the track, and the landforms have uneven, tilted tops and more varied shapes.
- **No more spikes on the cliff tops:** the painted cliffs now show broad plateaus with sloped edges; the distant ring no longer repeats like a row of teeth.

### Added
- **Blocky background landforms** around the Canyon: distant mountains, stepped plateaus, tall buttes, long canyon ridges and scattered boulders, all chunky low-poly shapes with a coarse rock texture (they replace the old round rocks).

### Requirements
- Tunnel and plateau approved by the director.

## 2026-12-26 — Canyon revisions after the director's feedback

### Changed
- **Tunnel is rounded** (arched roof) and runs through a **natural-looking plateau** that slopes down into the desert, instead of a box-shaped block.
- **Cars go dark in the tunnel**, fading in at the entrance and out at the exit.
- **No more gaps in the Canyon background:** a continuous ring of painted cliffs now surrounds the whole circuit, including the end of the lap.

### Requirements
- Start lights approved by the director.

## 2026-12-26 — Approvals, start lights, Canyon tunnel and cliffs

### Requirements
- The director approved the vertical-slice features so far ("Everything looks nice"); they are now marked Completed. The car sound still awaits the director's comments; the music awaits the director's tracks (D-028).

### Added
- **Start lights** on the start gantry: red lamps light one by one during the countdown and all turn green at GO.
- **Sunset Canyon tunnel:** the track now runs through a rock tunnel cut into a mesa, dark inside, with rock pillars around it.
- **Canyon cliffs:** painted cliff walls line the Canyon track in the distance, so it feels like driving through a canyon.

### Technical
- Track checks now confirm the start lights, and that the tunnel exists and sits on a gentle stretch away from the jump.

## 2026-12-26 — Corner furniture and control remapping

### Added
- **Change your controls:** Settings now has a Controls page (main menu and pause menu). Click a control and press the new key; if another control already uses that key, the two swap. "Reset to defaults" puts everything back. The arrow keys and the gamepad always keep working, and the in-game help (H) shows your current keys.
- **Braking boards:** 150, 100 and 50 m countdown signs on the outside of the track before every big braking zone, so you can pick your braking point like in the period racers.
- **Tyre stacks:** black and white-painted tyre walls against the barrier on the outside of those corners.

### Technical
- The track checks now confirm every board stands clear of the road and that tyre stacks are present on both circuits.
- 29 automated tests (new: changing, swapping, refusing and resetting keys).

## 2026-12-25 — Brighter driving-line warning, settings and volume

### Changed
- **Driving line red is vivid and glows** (director feedback): pure, bright red that gets brighter the harder you would need to brake.

### Added
- **Settings:** master, effects and music volume sliders, plus the driving line and CRT filter switches. They are in the main menu (new Settings button, replacing the two separate switches) and in the pause menu, and are saved.
- **Gamepad Start** opens the pause menu (on the results screen it still means "race again").

## 2026-12-25 — Smooth sky, pause menu, pit building and sponsor bridge

### Changed
- **Sky is a smooth gradient** (director feedback): blue at the top fading evenly to white at the horizon, with no visible bands.

### Added
- **Pause menu** (Esc): Resume, Restart, Driving line on/off, CRT filter on/off, Quit to menu. The game freezes while it is open (Esc used to go straight back to the main menu).
- **Pit building** along the main straight with a painted garage front (window band, red stripe, garages with shutters up or down), and a **sponsor bridge** across the track, on both circuits.

### Technical
- 28 automated tests (new: the pause menu freezes and resumes the game).

## 2026-12-25 — Director requests: period sky, driving line, tyre marks, relief, grandstands

### Added
- **Driving line in Realistic mode:** a dashed line along the ideal racing line. It is blue, and turns red (with a blue-to-red blend) where you are too fast to make the corner, going back to blue as you slow down. It can be switched on or off in the menu ("Driving line"), and is on by default.
- **Tyre marks:** the asphalt now shows rubber from earlier races (a darker groove along the racing line, braking streaks, sliding arcs). Every car, yours and the computer's, leaves marks when braking hard, sliding, spinning its wheels or drifting, and the marks stay for the whole race.
- **Grandstands full of spectators** on steel lattice, and **forest walls**: long painted tree lines at two distances that make the woods look deep, as in the GT track-viewer reference.
- **Gentle relief off the road:** kerbs rise slightly to the outside, the grass beside the track has small bumps, and low hills rise beyond the circuit.

### Changed
- **Sky:** now a deliberately simple banded gradient, blue at the top to near-white at the horizon, with a few chunky low-poly clouds.
- **Scan lines** are clearly stronger.
- About half of the single sprite trees are replaced by the forest walls.

### Requirements
- Future courses must be very varied: beach, mountains, caverns, bridges, tunnels, abandoned railway lines, old towns and neon-lit Tokyo-like streets (GAME_DESIGN §6).

### Technical
- 27 automated tests (new: driving line colours, tyre marks). An 8-car race still runs above 500 fps on the dev machine.

## 2026-12-25 — Third play-test: drift-tap jump fixed, darker look, faster game

### Fixed
- **Double-tapping the drift button no longer makes the car jump** (director report). The drift's sharp change of direction was being mistaken for hitting a wall, which triggered the crash launch. A new test checks quick taps and direction switches.

### Changed
- **Darker, more muted look** (director request, D-025):
  - a colour grade over the whole picture (less saturation, slightly darker, more contrast);
  - darker asphalt, olive grass, muted red/white kerbs, greyer walls and sponsor boards;
  - hazier air on Hillcrest, dustier light in the Canyon;
  - darker trees with a wider spread of shades.
- **The game runs much faster** (director: "starting to get a bit slow"): a full 8-car race went from about 150 to about 430 frames per second on the dev machine. The trees were not the cause (they were already flat images). The fixes use 90s tricks (D-025):
  - real-time shadows are replaced by a soft shadow patch under each car;
  - car sound now plays short looped samples that are pitched and blended, instead of being calculated note by note for every car.

### Requirements
- New direction from the director: use the same shortcuts old game developers used, both to save resources and to look like the era (D-025).

### Technical
- 25 automated tests (new: quick drift taps never count as a crash).

## 2026-12-25 — Director answers: mixed AI fields, calmer drift

### Changed
- **AI opponents now drive a mix of cars** (director decision, D-024): every race shuffles the four cars and gives one to each opponent. Before, they all drove your car in different paint colours.
- **Arcade drift is calmer** (director feedback: "curves too much and too fast"):
  - wider drift circles (18–60 m instead of 10–38 m);
  - a lower sideways limit;
  - the turn builds up over the first half second instead of snapping in;
  - the drift angle settles more smoothly.

  Speed kept while drifting is unchanged. In the test drift the car now turns 184° in 2.5 s (was 237°).

### Requirements
- Car and maker names approved; speed boost after a drift kept (D-024).

### Technical
- The race test now runs a mixed field of all four cars.

## 2026-12-25 — Wrong-way warning, new HUD, four-car roster

### Added
- **Wrong-way warning** (director request): drive against the track direction for 2 seconds and a flashing red U-turn arrow appears at the top of the screen with "WRONG WAY" and a warning beep. The arrow points the quicker way to turn round. It disappears as soon as you're heading the right way.
- **New HUD:** a retro rev counter with red zone and needle, with speed and gear inside (the gear flashes red at the limiter), and a track map in the top-right corner showing every car.
- **Three new cars**, each with its own body shape and character (names are proposals, D-023):
  - Hondo Civvy SR: light front-drive hatchback;
  - Mitsubashi Lancet GSX: turbo four-wheel-drive rally saloon with a wing;
  - Fjord Mustanger GT: big V8 muscle car.

  The original coupe is now the Toyoda Celibra GT.
- **Car select in the menu** with power, weight, drive type, a short description and a turning 3D showroom preview. The menu now uses two columns so everything fits on screen.

### Technical
- Car bodies are now data (`BodyShape`), used by both the 3D model and the texture generator; the original coupe is unchanged.
- Two new automated tests (24 in total): the wrong-way warning, and every car (stability at top speed, steering taps, a clean AI lap of Hillcrest).

## 2026-12-25 — Second play-test: tyre sound, lighter drift, more Realistic grip

### Changed
- **Tyre squeal no longer sounds like a siren** (director feedback): it was a wobbling pure tone. It is now a rough screech made from filtered noise, and it starts only when the tyres are clearly sliding.
- **Arcade drift feels lighter:** tighter drift circles (10–38 m instead of 16–55 m), the drift angle settles faster, and less speed is lost while sliding.
- **Realistic mode turns more:** more tyre grip (1.45 instead of 1.15), a little downforce, quicker steering and more steering lock kept at speed. AI lap of Hillcrest 1:05 (was 1:11).
- **Arcade engine slightly stronger** (power ×1.7 instead of ×1.6), so Arcade still accelerates clearly harder than the grippier Realistic car.

### Requirements
- Music will be composed by the director (D-022). M6-06 now waits on the director's tracks.

## 2026-12-25 — Play-test feedback: handling, drift, crashes, scenery, reflections, sound

### Changed
- **Realistic mode turns much better at speed** (director feedback): more tyre grip, less understeer, quicker steering and more steering lock kept at speed. AI lap of Hillcrest about 1:11 (was 1:16).
- **Arcade drift now works like kart racers:** hold the drift button (Space / A) while steering and the car drifts that way for as long as you hold it. Push into the turn to tighten the drift, away to widen it. Let go and the car straightens out with a small speed boost that grows the longer you drifted (the boost is a proposal, see D-018). The HUD shows "DRIFT!", turning orange as the boost charges.
- **Crashes are no longer limited:** hit a wall or a car hard enough and your car flies and tumbles (both modes; a bit softer in Realistic). Gentle bumps and normal racing contact don't trigger it.
- **6-speed gearbox:** gears now match speeds more sensibly (about 165 km/h in 4th in Realistic).
- **Sunset Canyon Rush:** the start line and grid moved onto the straight, away from the banked final turn.

### Added
- **Gran Turismo-style scenery:**
  - flat painted trees that turn to face you, forming forest walls along Hillcrest;
  - textured grass, asphalt and concrete barriers;
  - chain-link catch fences;
  - advertising boards with fictional sponsors;
  - a steel start gantry with a START banner;
  - painted 360° skies with clouds, distant hills and a tree line.
- **Sunset Canyon Rush desert:** striped rock mesas, desert shrubs and cacti, sand and gravel, and a sunset sky with distant mesas.
- **Realistic reflections:** car paint, glass and rims reflect the track's own sky, hills and trees (soft on paint, sharper on glass), replacing the single white band.
- **Car sound:**
  - an engine that revs with the rpm and growls under throttle;
  - tyre squeal when sliding;
  - wind at speed;
  - crunches for crashes and hard landings.

  Every car is heard in 3D, so opponents can be heard around you.

### Fixed
- The automatic gearbox didn't shift down while drifting at speed: spinning wheels kept the engine revs high. Downshifts are now based on road speed.
- AI cars could drift back into a car they were overtaking once alongside; they now keep a car's width of space until clear.

### Technical
- Sprite scenery uses one batched, camera-facing billboard per type; surfaces use world-projected tiling textures; all environment textures are painted by `tools/generate_environment_textures.gd` (D-020).
- Car audio is synthesised in real time (D-021); no audio files.
- 22 automated tests (new: hold-to-drift, downshift while drifting, crash launch in both modes plus no launch on a gentle bump). All pass.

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
