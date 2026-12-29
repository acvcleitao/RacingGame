# Roadmap

_Last updated: 2026-12-29 (D-079 IP rule removed; D-080 15 Tribute tracks, 7 real circuits, 29 cars)_

The whole roadmap is a **proposal** created at project start. Milestone order and scope will be adjusted as requirements evolve. Detailed tasks live in [TASK_TRACKER.md](TASK_TRACKER.md).

Statuses: `Not Started` · `In Progress` · `Awaiting Validation` · `Completed`.

## Overview

| # | Milestone | Status |
|---|---|---|
| M0 | Project Foundation | Awaiting Validation |
| M1 | Technical Foundation | In Progress |
| M2 | Driving Prototype | Completed |
| M3 | Two Handling Models | Completed |
| M4 | Tracks and Timing | Completed |
| M5 | Racing and AI Opponents | Completed |
| M6 | Vertical Slice | Completed |
| M7 | Progression Foundation (save, currency, garage) | Completed |
| M8 | Car Shop and Test Drives | In Progress |
| M9 | Missions and Medals | Completed |
| M10 | Story Mode | Completed |
| M11 | Car Damage | Completed |
| M12 | Wonky Cars | Completed |
| M13 | Track Diversity (time of day, weather, hazards, themes) | Completed |
| M14 | Content Expansion | In Progress |
| M15 | Polish and Release Preparation | Not Started |

M7–M13 come from the director's scope additions of 2026-12-24 (D-009). They are confirmed direction but deliberately late: none of them starts before the vertical slice (M6). Their order after M6 is a proposal.

The order puts **driving feel first** (M2–M3): it is the biggest risk and the core of both modes, so it gets validated before investing in content and art.

---

## M0 — Project Foundation

- **Purpose:** an organised project that can evolve over many sessions without losing requirements, decisions or progress.
- **Objectives:** documentation system; working rules (CLAUDE.md); initial roadmap; capture known requirements, open questions and risks; Git repository.
- **Deliverables:** all documents in `docs/`, `CLAUDE.md`, `README.md`, repository pushed to GitHub.
- **Dependencies:** none.
- **Completion criteria:** documents created and pushed; director has reviewed them and confirmed they reflect the vision.
- **Status:** Awaiting Validation.

## M1 — Technical Foundation

- **Purpose:** a runnable, empty game project on the chosen technology, with the director able to run it on their machine.
- **Objectives:** decide engine and platforms; create project skeleton and folder structure; input system (keyboard + controller); basic scene loading; automated test setup; build/export procedure documented.
- **Deliverables:** engine project committed; a build that opens a test scene with a placeholder car-shaped object; "how to run" instructions in README.
- **Dependencies:** M0; decisions D-OPEN-01 (engine) and D-OPEN-02 (platforms).
- **Completion criteria:** director runs the build on their machine successfully; automated tests run in the dev environment.
- **Status:** In Progress — the director runs and plays the game (M1-06 done); remaining: standalone export (M1-07) and target platforms (M1-08).

## M2 — Driving Prototype

- **Purpose:** prove the shared vehicle simulation core with one car on a flat test area.
- **Objectives:** vehicle physics core (wheels, suspension, tyre grip, engine, gearbox, brakes); chase camera; speedometer/debug overlay (telemetry); restart/reset.
- **Deliverables:** one placeholder car drivable on a test ground plane with a few corners/obstacles.
- **Dependencies:** M1.
- **Completion criteria:** car accelerates, brakes, steers, shifts gears and responds to weight transfer believably; stable at all speeds; director play-tests and approves the baseline feel.
- **Status:** Completed (2026-12-28, D-063). Approved by the director 2026-12-28 with all earlier work (D-063). Earlier status: Awaiting Validation — prototype built and passing automated tests; needs director play-test.

## M3 — Two Handling Models

- **Purpose:** make Realistic and Arcade feel clearly different on the same core.
- **Objectives:** realistic handling profile; arcade handling profile with drift system and assists; per-car tuning data; in-game tuning panel for fast iteration; mode switch.
- **Deliverables:** same car drivable in both modes, switchable in the test scene.
- **Dependencies:** M2.
- **Completion criteria:** director confirms each mode matches its intent (Realistic: grounded, traction/braking matter; Arcade: fast, forgiving, satisfying drifts).
- **Status:** Completed (2026-12-28, D-063). Approved by the director 2026-12-28 with all earlier work (D-063). Earlier status: In Progress — both handling models, mode switch and live tuning panel (F2) built; assist options (ABS / traction control) built in Settings (D-050); needs director approval of feel.

## M4 — Tracks and Timing

- **Purpose:** a repeatable way to build tracks, and the first real tracks.
- **Objectives:** track building pipeline; track surfaces (tarmac, grass, gravel…); walls/barriers; checkpoints, lap counting and lap timing; respawn; one greybox traditional circuit; one greybox arcade track with at least one spectacular feature (crest jump and steep banking built; loop not built — to be confirmed).
- **Deliverables:** two greybox tracks with working time trial (lap times, best lap).
- **Dependencies:** M3 (track design depends on handling), decision on track authoring approach.
- **Completion criteria:** laps time correctly and can't be cheated by shortcuts; director approves both layouts as fun to drive.
- **Status:** Completed (2026-12-28, D-063). Approved by the director 2026-12-28 with all earlier work (D-063). Earlier status: Awaiting Validation — track builder, surfaces, lap timing with checkpoints and track limits, Hillcrest Circuit and Sunset Canyon Rush (greybox) built; automated test driver laps both; needs director play-test of layouts.

## M5 — Racing and AI Opponents

- **Purpose:** turn driving into racing.
- **Objectives:** race start sequence; multiple cars; AI drivers that follow racing lines, brake, overtake and recover; positions and results; car-to-car collisions; difficulty levels.
- **Deliverables:** full race against AI on both greybox tracks.
- **Dependencies:** M4.
- **Completion criteria:** AI completes races reliably in both modes, provides a believable challenge, and doesn't cheat visibly (unless arcade rubber-banding is approved); director approves.
- **Status:** Completed (2026-12-28, D-063). Approved by the director 2026-12-28 with all earlier work (D-063). Earlier status: Awaiting Validation — races against 3/5/7 AI opponents on both tracks in both modes: countdown start, racing-line AI with overtaking and avoidance, three difficulty levels, live positions, results (D-016). Full races finish in automated tests; needs director play-test. Rubber-banding not built (decision open).

## M6 — Vertical Slice

- **Purpose:** one small, finished-quality slice of the real game that defines the look and sound.
- **Objectives:** final visual style (low-poly environments, retro post-processing); first real car models — **textured low-poly in the spirit of PS1-era Gran Turismo** (confirmed direction); one finished track per mode; engine/tyre/collision audio and music; front-end menus (mode, car, track, race); HUD.
- **Deliverables:** a short playable build that looks, sounds and plays like the intended game.
- **Dependencies:** M5; art direction decisions (D-OPEN-08); asset creation approach (risk R-02, D-OPEN-12).
- **Completion criteria:** director approves the slice as representative of the final game's identity and quality.
- **Status:** Completed (2026-12-26, D-029) — the director approved the slice and closed M6 without the music, which moves to the backlog (X-04). Delivered: textured cars and reflections, CRT filter, Gran Turismo-like scenery with a darker period palette and period techniques, sky, Realistic driving line, tyre marks, relief, grandstands, forest walls, pit building, sponsor bridge, corner furniture, start lights, HUD, wrong-way warning, four-car roster with car select, mixed AI fields, pause menu, settings and control remapping, car sound; slice tracks Hillcrest Circuit (Realistic) and Sunset Canyon Rush (Arcade, with tunnel, cliffs and blocky landforms).

## M7 — Progression Foundation

- **Purpose:** the shared backbone that shop, missions and story mode build on.
- **Objectives:** save/load system; player profile; currency; garage of owned cars; settings menu.
- **Deliverables:** money and owned cars persist between sessions.
- **Dependencies:** M6.
- **Completion criteria:** progress survives restarts; director approves the garage flow.
- **Status:** In Progress — chosen as the next milestone by the director (2026-12-26); careers, save file, prizes, bonuses, title menu and garage built (M7-01…08); **Completed** 2026-12-26, approved by the director (D-031). The settings menu objective is already delivered (M6-22, M6-24).

## M8 — Car Shop and Test Drives

- **Purpose:** players browse and buy cars (confirmed, D-009).
- **Objectives:** shop browsable by maker; car details and prices; buy with currency; free test drive of any car on a racing track.
- **Deliverables:** working shop with a starter catalogue.
- **Dependencies:** M7; makers real or fictional (D-OPEN-04); enough car models (M6 pipeline).
- **Completion criteria:** director can browse, test drive and buy cars; purchases appear in the garage.
- **Status:** In Progress — started 2026-12-26 (D-031). Shop, buying and free test drives approved by the director (D-032); only a fuller catalogue remains (M8-06, needs more car models).

## M9 — Missions and Medals

- **Purpose:** short challenges that reward skill and fund the shop (confirmed, D-009).
- **Objectives:** mission framework (target times and conditions); bronze/silver/gold medals; money rewards; mission select screen.
- **Deliverables:** a first set of missions on existing tracks.
- **Dependencies:** M7; M4 timing; M5 (missions involving opponents).
- **Completion criteria:** medals and rewards work and persist; director approves difficulty curve.
- **Status:** Completed — approved by the director 2026-12-27 (D-033).

## M10 — Story Mode

- **Purpose:** one of the main aspects of the game — a journey of races around the world (confirmed, D-009).
- **Objectives:** story structure and progression; locations around the world; each race has a specific mode (initially Realistic or Arcade; more race modes later); presentation (map, intros, rewards).
- **Deliverables:** a playable first chapter.
- **Dependencies:** M5, M7; story design (D-033); tracks from M13/M14.
- **Completion criteria:** the tour can be played from the first chapter to the final; progress, prizes and the rival work; director approves.
- **Status:** Completed (2026-12-28, D-063). Approved by the director 2026-12-28 with all earlier work (D-063). Earlier status: In Progress — started 2026-12-27 (D-033). Five chapters, the rival, the story save and the world map built, with 3 new tracks and 6 new cars (M10-01…08), awaiting the director's play-test.

## M11 — Car Damage

- **Purpose:** collisions have visible and gameplay consequences (confirmed, D-009).
- **Objectives:** car HP; progressive visual wear; detachable parts (hood, mirrors, chassis pieces); handling degrades with damage; repair rules.
- **Deliverables:** damage on all car models.
- **Dependencies:** M6 car model pipeline (models must be built in separable parts); M5 collisions.
- **Completion criteria:** damage is visible, parts come off, damaged cars handle measurably worse; director approves feel.
- **Status:** Completed (2026-12-28, D-063). Approved by the director 2026-12-28 with all earlier work (D-063). Earlier status: Awaiting Validation — built 2026-12-27 (D-044), reworked the same day after director feedback (D-046): damage by component (engine, radiator, gearbox, wheels, bodywork) each changing the car, a body that bends and dents where hit, mirrors/wing/scoop/bumpers that come off, scrape marks from every contact, steam/smoke/fire, HUD component diagram, On/Off setting, repair bills in career and story. D-048: hood and trunk lid spring open and tear off, windows crack and shatter, lamps smash, mirrors dangle, much harsher wheel damage with wheels coming off. Doors are still to do.

## M12 — Wonky Cars

- **Purpose:** absurd, chaotic cars for fun (confirmed, D-009).
- **Objectives:** extreme performance cars (e.g. 0–100 km/h in 0.01 s); cosmetic extras (wheel spikes); special abilities (flying, exploding, etc.).
- **Deliverables:** a first set of wonky cars.
- **Dependencies:** M11 (explosions/damage), vehicle core stability at extreme values; where they may be used: Arcade only (D-050).
- **Completion criteria:** each wonky car works without breaking the game; director approves.
- **Status:** Completed (2026-12-28, D-063). Approved by the director 2026-12-28 with all earlier work (D-063). Earlier status: Awaiting Validation — first set built 2026-12-27 (D-045, Proposal design): Bonkers Bullet (rocket), Hopper (jump and glide), Kaboom (explosion, wheel spikes); Arcade quick races only.

## M13 — Track Diversity

- **Purpose:** varied, spectacular settings (confirmed, D-009).
- **Objectives:** day/night; weather (snow, rain, sandstorm, thunderstorm) with effects on grip and visibility; dynamic hazards (earthquakes, volcano eruptions); tracks based on real circuits, fictional tracks, and tracks inspired by video games and pop culture.
- **Deliverables:** environment/weather system and a set of themed tracks.
- **Dependencies:** M6 visual pipeline; IP constraint for track origins (D-OPEN-15).
- **Completion criteria:** to be defined per feature; director approves.
- **Status:** Completed (2026-12-28, D-063). Approved by the director 2026-12-28 with all earlier work (D-063). Earlier status: In Progress — first themed tracks built for M10 (2026-12-27): a coast road (now at sunset), a mountain pass high on a mountainside with a windowed gallery, and a night city street circuit; first real-circuit-based track (Corkscrew Hills Raceway, D-034). D-035 batch: Velocity Speedway, Pine Ridge Circuit, Castello Old Town (original), Royal Parkland Autodrome and Ardennes Forest Circuit (real circuits, descriptive names). D-036: Castello Borgo and Azores added, Alpine Pass and Neon Boulevard reworked; first weather (rain on Corkscrew Hills). D-037: Alpine, Neon, Ardennes, Castello Borgo (variable road width) and Azores reworked. D-038: Alpine and Ardennes approved; Castello aqueducts; Azores v3; car light reflections and brake lights on night tracks. D-039–D-041: Azores climb, serpentine, glen and waterfall. D-042: sponsor banners on every track; Azores corner exits and cliff edges. D-047: weather (rain, thunderstorm, snow, sandstorm) and hazards (earthquakes, volcano eruptions) for quick races, awaiting play-test. D-049: day, dusk and night on any track for quick races, awaiting play-test.

## M14 — Content Expansion

- **Purpose:** enough cars, tracks, missions and story content for a complete game.
- **Objectives:** additional cars (normal and wonky), tracks, missions, story chapters; balancing.
- **Deliverables:** as much content as manageable (D-051, director): cars, tracks, missions, story chapters.
- **Dependencies:** M7–M13.
- **Completion criteria:** director satisfied with the amount and balance of content.
- **Status:** In Progress — first batch 2026-12-27 (D-051): 12 new cars (22), 22 new missions (30), story season two (10 chapters); 8 new tracks (21) and 8 more missions (38) (D-052); 5 Tribute tracks (26) and 5 more missions (43) (D-053); 6 cars (28) (D-069); 5 tracks (31) with 5 missions (D-070); upgrades, paint, decals, garage (D-071); joke parts and crates (D-072); 16 Tribute tracks (47) with 16 missions (D-073); 26 cars (54) (D-074); 7 real circuits (54 tracks) with 7 missions (D-075); 34 cars incl. film cars (88) (D-076, D-077); 15 Tributes, 7 circuits, 29 cars (D-080). Next: Tribute layout rework, balancing.

## M15 — Polish and Release Preparation

- **Purpose:** a stable, shippable game.
- **Objectives:** performance optimisation; bug fixing; accessibility and options; packaging for target platforms; distribution (if any).
- **Deliverables:** release build(s).
- **Dependencies:** M14.
- **Completion criteria:** release checklist to be defined; director sign-off.
- **Status:** Not Started.

## M16 — Visual Overhaul

- **Purpose:** one coherent PS1 Gran Turismo inspired look, as seen through a modern emulator with high-quality texture packs (D-056).
- **Objectives:** period lighting (per-vertex sun, simple sky gradient, distance fog), road, kerb and roadside textures, billboard and low-poly vegetation, faceted terrain, simpler chunkier rain, optional period artefacts; one identity for Realistic and Arcade.
- **Deliverables:** [VISUAL_STYLE_GUIDE.md](VISUAL_STYLE_GUIDE.md); picture presets and options; visual benchmark scene; the new look on the benchmark, then on every track and car.
- **Dependencies:** none (physics, AI, tracks and HUD unchanged).
- **Completion criteria:** director approves the look on the benchmark, then after rollout across the game; performance at least as good as v0.1.
- **Status:** In Progress — style guide, picture presets and benchmark scene built (2026-12-27); HD console look chosen as the direction (D-061) and rolled out to the whole game (D-062, 2026-12-28), awaiting play-test; next the scenery pass and the remaining cars. 2026-12-28: CRT on by default, scenery pass and the car pass for all cars (D-063, D-065, D-058), awaiting the director.

## Not yet placed on the roadmap

Mentioned as possibilities but not requested — scheduled only if the director confirms: multiplayer (split-screen / online), replays, photo mode, steering wheel support, track editor, loops on arcade tracks.
