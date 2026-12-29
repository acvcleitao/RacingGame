# Decisions

_Last updated: 2026-12-29 (D-082 real-road Tribute tracks, exact Monza/Spa/Laguna Seca, director's Mid-Field layout)_

Format per decision: Date · Decision · Context · Reasoning · Alternatives considered · Consequences. "Decided by" shows whether the director decided, or Claude decided under delegation (revisitable by the director at any time).

---

## D-001 — Documentation-first project setup
- **Date:** 2026-12-24 · **Decided by:** Director (brief)
- **Decision:** establish a Markdown documentation system before gameplay, maintained automatically under the rules in [CLAUDE.md](../CLAUDE.md). Additional file `PROJECT_STATUS.md` requested by the director.
- **Context:** project will span many sessions; requirements will evolve.
- **Reasoning:** prevents loss of requirements, decisions and progress.
- **Alternatives:** none considered (director requirement).
- **Consequences:** every task includes documentation updates.

## D-002 — Documentation lives in `docs/`
- **Date:** 2026-12-24 · **Decided by:** Claude (trivial technical choice)
- **Decision:** all project documents in `docs/`; `README.md` and `CLAUDE.md` stay at the repository root.
- **Context:** the root will also hold the engine project files.
- **Reasoning:** keeps the root clean; `CLAUDE.md` must be at the root to be loaded automatically.
- **Alternatives:** all files at root.
- **Consequences:** links between documents use `docs/` paths.

## D-003 — Game engine: Godot 4.8 with GDScript
- **Date:** 2026-12-24 · **Decided by:** Claude under director delegation ("proceed without asking for confirmation"); **director may revisit**.
- **Decision:** build the game in Godot 4.8 (stable), scripting in GDScript.
- **Context:** an engine was needed to start M1; the director asked development to proceed without confirmation. Builds will be tested on the director's own machine.
- **Reasoning:** free/open source with no royalties; lightweight; well-suited to stylised low-poly 3D; exports to desktop (and web/mobile); can run headless so Claude can run automated tests; readable language.
- **Alternatives considered:**
  - *Unity* — mature, large asset store; but licensing/fee history, heavier, harder to run headless in this environment.
  - *Unreal Engine* — top-tier visuals and vehicle tooling; overkill for low-poly, very heavy, C++/Blueprints slow to iterate here.
  - *Web (Three.js + a physics library)* — runs in a browser; but more engine plumbing to build ourselves and weaker tooling for a full game.
- **Consequences:** the director installs Godot 4.8 (free, no installer) to open/run the project until we produce standalone builds. Switching engines later would mean rewriting code — the cost of reconsidering grows over time, so the director should raise objections early.

## D-004 — Custom raycast vehicle model instead of Godot's built-in VehicleBody3D
- **Date:** 2026-12-24 · **Decided by:** Claude (technical)
- **Decision:** car = one rigid body; our own wheel/suspension/tyre/drivetrain code.
- **Context:** both modes need fine control of handling; Realistic needs weight transfer and traction behaviour; Arcade needs drifting and assists.
- **Reasoning:** the built-in vehicle node has a limited tyre model and is hard to make either realistic or arcade-y; custom code gives full control and is stable on loops/jumps.
- **Alternatives:** Godot VehicleBody3D; a third-party vehicle addon.
- **Consequences:** more code to own and test; full control over feel.

## D-005 — One shared vehicle core with swappable handling models
- **Date:** 2026-12-24 · **Decided by:** Claude (architecture)
- **Decision:** shared chassis/suspension/drivetrain; `RealisticHandling` and `ArcadeHandling` strategies; per-car tuning per mode.
- **Context:** two distinct driving experiences required.
- **Reasoning:** distinct feel without maintaining two physics engines; every car works in both modes.
- **Alternatives:** two completely separate vehicle implementations; one model with a single "realism" slider.
- **Consequences:** handling differences live in the handling models and tuning data.

## D-006 — Own lightweight headless test runner
- **Date:** 2026-12-24 · **Decided by:** Claude (technical)
- **Decision:** simple test runner script in `tests/` instead of a third-party test addon.
- **Reasoning:** no external dependency to install or keep compatible with Godot 4.8; enough for behavioural physics tests.
- **Alternatives:** GUT, gdUnit4.
- **Consequences:** fewer test conveniences; can migrate later if tests grow.

## D-007 — Fixed 120 Hz physics tick
- **Date:** 2026-12-24 · **Decided by:** Claude (technical)
- **Decision:** physics runs 120 times per second.
- **Reasoning:** stiff suspension and tyre forces are more stable at a higher rate; cost is small for a low-poly game.
- **Alternatives:** Godot default 60 Hz.
- **Consequences:** slightly more CPU per car; revisit when many AI cars are on track.

## D-008 — Arcade drift is steered by a target drift angle
- **Date:** 2026-12-24 · **Decided by:** Claude (implementation; feel to be validated by director)
- **Decision:** while drifting in Arcade mode, steering input sets the target drift angle (full lock = maximum angle, centred = straighten out). An assist turns the car toward that angle, and rear grip returns as steering is centred.
- **Context:** the first version let drifts continue indefinitely at a large angle even with the steering centred.
- **Reasoning:** predictable, controllable drifts suit "accessible handling" and "aggressive drifting" in the brief.
- **Alternatives:** purely physics-driven drifting with reduced rear grip (hard to control with a keyboard); fixed-angle scripted drifts (less expressive).
- **Consequences:** drift feel is mostly controlled by tuning values (`drift_yaw_assist`, `drift_max_angle_deg`, `drift_rear_grip`), which can be adjusted after play-tests.

## D-009 — Future scope additions (shop, missions, story mode, damage, wonky cars, track diversity, textured cars)
- **Date:** 2026-12-24 · **Decided by:** Director
- **Decision:** add to the confirmed scope, to be built much later (not now): car shop with makers, currency and free test drives; missions with bronze/silver/gold medals and money rewards; story mode as a main aspect (races around the world, each with its own mode); car damage with HP, detachable parts and handling penalties; wonky (absurd) cars; diverse tracks (day/night, weather, natural hazards, real/fictional/pop-culture-inspired); textured PS1-style car models.
- **Context:** director's direction for the long-term game.
- **Consequences:** roadmap extended with M7–M13 after the vertical slice; GAME_DESIGN updated ("Confirmed — future"). Partly resolves D-OPEN-05 (progression), D-OPEN-08 (cars are textured low-poly) and D-OPEN-10 (damage). Raises new open questions D-OPEN-15…19. Technical implications to respect early: car models must be built from separable parts (for detachable damage), the car data format must allow extreme values and special abilities (wonky cars), and the track/environment system should leave room for weather and time of day.

## D-010 — Handling stability measures (keyboard-friendly)
- **Date:** 2026-12-24 · **Decided by:** Claude (fix for director report "car goes out of control above 40 km/h")
- **Decision:** (1) grip-limited steering: at speed, full steering input turns the wheels only as far as gives maximum cornering grip; (2) engine force split evenly per axle, traction control limits the axle as a whole and leaves room for cornering (TCS on by default, can be switched off in the tuning panel); (3) ABS includes rear brake limiting (EBD); (4) tyre cornering stiffness grows less than linearly with load; (5) Realistic set-up biased to mild understeer; (6) Arcade: stronger stability assist, harder accidental drift entry, extra gravity only in the air, stiffer springs, landing assist, air control aligns the car with the ground.
- **Reasoning:** each item reproduces how real cars and their standard aids behave, or (Arcade) a common arcade assist; all were found and verified with automated keyboard-style and driving tests.
- **Alternatives:** heavy virtual stability control (feels artificial in Realistic mode); removing weight transfer (loses the Realistic brief).
- **Consequences:** Realistic is forgiving but still requires braking before corners; all values are adjustable live (F2).

## D-011 — Track system: spline-built tracks from data
- **Date:** 2026-12-24 · **Decided by:** Claude under delegation (resolves D-OPEN-07; revisitable)
- **Decision:** each track is a data file of control points (position, height, banking). The game builds road, kerbs, run-off, barriers and embankments from it; banking automatically raises the outside of corners; inside run-off narrows in tight corners so barriers never cross the road.
- **Reasoning:** very fast to create and change layouts (a few numbers), gives the centre line for lap timing, resets and AI, and fits the low-poly look.
- **Alternatives:** hand-modelled tracks in a 3D tool (more freedom, much slower to iterate).
- **Consequences:** unusual pieces (loops, splits, buildings) will need hand-built additions placed along the spline later.

## D-012 — Automated test driver for play-testing
- **Date:** 2026-12-24 · **Decided by:** Claude
- **Decision:** a simple automatic driver follows the track centre line at grip-limited speeds; tests make it lap each track and check for spins, crashes and lap completion.
- **Reasoning:** Claude can't play the game; this catches handling and track problems before the director plays, and is the starting point for AI opponents (M5).
- **Consequences:** it is a tester, not a racer — lap times are conservative. Superseded in part by D-016: the same driver now follows a racing line and races (2026-12-25).

## D-013 — Fictional car makers with parody names
- **Date:** 2026-12-25 · **Decided by:** Director (resolves D-OPEN-04)
- **Decision:** car makers are fictional, with made-up names clearly inspired by real ones (example given: "Fjord" for Ford).
- **Context:** the car shop is browsed by maker (D-009); real brands would need licences.
- **Consequences:** no licences needed and no real logos used. **Risk note (Claude):** names that look or sound very close to a real brand can still attract trademark complaints, especially in a commercial release. Mitigation: own logos and badge shapes (never imitate real ones), avoid real model names, and have the final name list checked before any public or commercial release (ties to D-OPEN-13).

## D-014 — Track sources: original, homage and real circuits
- **Date:** 2026-12-25 · **Decided by:** Director (resolves D-OPEN-15)
- **Decision:** the track roster mixes original tracks, homage tracks (inspired by other games and pop culture, under our own names, never copies) and real-world circuits.
- **Consequences:** real circuit layouts can generally be reproduced, but many circuit names and logos are trademarks. Working approach (Claude proposal): build real-circuit layouts faithfully, ship them under their real names only if that is checked or licensed before release, otherwise use descriptive names; no circuit logos or sponsor branding. Homage tracks borrow themes and atmosphere, not layouts, names or assets.

## D-015 — Textured car models: one atlas per car, tinted by a paint shader
- **Date:** 2026-12-25 · **Decided by:** Claude (implements the director's request for a higher-quality texture in the PS1-era spirit; look to be approved by the director)
- **Decision:** each car is a low-polygon body (side profile extruded across the width, narrower glasshouse, mirrors, wing) mapped onto one 512×512 texture with baked shading, panel lines, lights, glass reflections and rims, reduced to 15-bit colour with dithering. A shader tints body paint and rims per car, so one texture serves every colour, and adds metallic, clear-coat gloss and a stylised sky/horizon reflection, like shiny paint in era racing games. The first texture is generated by a script (`tools/generate_car_texture.gd`) using the same layout as the model.
- **Reasoning:** matches the confirmed "textured, not more polygons" direction (D-009); per-car colours are needed for AI opponents now and for the shop later; a script-made texture can be regenerated or painted over by an artist later.
- **Alternatives:** flat-coloured boxes (previous placeholder); hand-painted textures (no artist yet, D-OPEN-12); one texture per colour (wasteful).
- **Consequences:** new cars need a body profile and a texture in the same layout. Retro screen effects such as texture wobble and low resolution stay open under D-OPEN-08. Separable damage parts (D-009) will need the body split into pieces later.
- **Revision (2026-12-25, director feedback "looks like a toy, reflections not right", compared with a GT1 red sports car):** body edges are now chamfered and smooth-shaded (Gouraud-style, like era cars) instead of hard-edged; default paint is a deep crimson; the finish is solid lacquer with a soft, blurry sky-to-ground reflection and a gentle sun highlight instead of mirror-like metallic with a sharp horizon line. Rims and glass keep a brighter shine.

## D-016 — AI racing and race format (first version)
- **Date:** 2026-12-25 · **Decided by:** Claude (M5 implementation; to be validated by director play-test)
- **Decision:** AI cars drive a pre-computed racing line that cuts corners within the road, brake for corners using a speed plan, steer around slower cars on the side with more room, keep clear of cars alongside and back off rather than ram. Three difficulty levels set how close to the grip limit they drive, with small per-driver variation and random start reactions. Races use a standing start with a countdown and the player at the back of the grid; positions are live; results show times, gaps and best laps. **No rubber-banding** (AI never speeds up or slows down artificially; D-OPEN-11 stays open for Arcade). The driving mode is fixed during a race.
- **Reasoning:** gives believable, fair racing that works in both modes and on any track built by the track system, without hand-placed AI data.
- **Alternatives:** hand-authored racing lines per track (better lines, more work per track); rubber-banding (keeps races close but can feel unfair).
- **Consequences:** AI pace is set by data, so difficulty is easy to tune after play-tests. AI cars currently use the same car and tuning as the player (live tuning in F2 affects them too).

## D-017 — Subtle CRT screen filter, on by default
- **Date:** 2026-12-25 · **Decided by:** Director (request: "subtle, can be turned off in the settings, on by default"); implementation details by Claude
- **Decision:** a full-screen CRT effect over the whole game (menus, racing, HUD): faint scanlines, a faint RGB aperture mask, slight colour fringing, gentle screen curvature and vignette. A "CRT filter: On/Off" button in the main menu turns it off; the choice is saved between sessions.
- **Reasoning:** adds the old-TV feel of the PS1 era without hurting readability.
- **Alternatives:** stronger effect (harder to read text); off by default (director chose on).
- **Consequences:** a settings file (`user://settings.cfg`) now exists and can hold future options. A fuller settings screen will be needed later; the toggle sits in the main menu for now.

---

## D-018 — Handling feedback: responsive Realistic steering, kart-style Arcade drift, 6-speed gearbox
- **Date:** 2026-12-25 · **Decided by:** Director (play-test feedback); tuning values by Claude
- **Decision:** Realistic: tyre grip 1.0 → 1.15, less understeer (rear grip bias 1.12 → 1.06), quicker steering (150 → 200°/s) and more steering lock kept at speed. Arcade: the handbrake button is the drift button. Hold it while steering above 36 km/h and the car slides in that direction for as long as it is held. Steering into the drift tightens the arc (about 16 m radius) and steering away widens it (about 55 m). Releasing straightens the car. **Approved by the director (D-024):** a small speed boost on release, up to about 11 km/h after a 2.5 s drift. Gearbox: 6 speeds instead of 5, so cars sit in sensible gears (about 165 km/h in 4th in Realistic). The automatic now judges downshifts on road speed, so it also shifts down while sliding.
- **Reasoning:** the director found Realistic too slow to turn and the drift unclear. Drift was asked to work "like Mario Kart" (hold to drift, release to stop). Reaching 170 km/h in 3rd felt wrong, and automatic downshifts failed while drifting.
- **Alternatives:** keep the handbrake-flick drift with a toggle (rejected by the director); keep 5 speeds with shorter ratios (lower top speed).
- **Consequences:** Realistic is grippier than a strict simulation, in line with GT1's accessible feel. AI lap times dropped (Hillcrest Realistic about 1:11, previously 1:16). The earlier drift implementation is superseded (GAME_DESIGN).

## D-019 — Crashes are not limited
- **Date:** 2026-12-25 · **Decided by:** Director ("if I'm going fast enough and hit something my car should go flying"); implementation by Claude
- **Decision:** a sudden change of horizontal speed above 7 m/s within about 25 ms (a hard hit on a wall or car) throws the car upward and into a tumble, scaled by the impact. For 2.5 s afterwards the assists that keep the car upright (air control, landing assist, stability assist, drift) are off. Strength is set per mode: Arcade 1.0, Realistic 0.7 (tuning panel: "Crash launch").
- **Reasoning:** walls had been absorbing impacts, and the Arcade air-control assist damped any tumble.
- **Alternatives:** purely physical impacts (cars rarely leave the ground); launch only in Arcade.
- **Consequences:** spectacular crashes in both modes. Light racing contacts stay below the threshold, and AI race tests show no launches. Ties in with future damage (D-009).

## D-020 — Environment art: sprite scenery, painted skies, environment-mapped car reflections
- **Date:** 2026-12-25 · **Decided by:** Director (Gran Turismo-like scenery, flat sprite trees that turn towards the player, PS1 reference screenshots); technical approach by Claude
- **Decision:** scenery uses classic techniques:
  - camera-facing painted sprites for trees, shrubs and cacti (drawn in large batches);
  - small tiling textures projected onto the track (asphalt, grass, gravel, sand, concrete, rock strata);
  - chain-link fences and fictional sponsor boards;
  - one 360° painted sky per track (distant hills, tree line or mesas, clouds, sun).

  The sky panorama is also the environment map for car reflections. All textures are painted by `tools/generate_environment_textures.gd` in 15-bit colour with dithering. Each track's look (sky, textures, sun, fog, fence, boards) is data in its definition.
- **Reasoning:** matches the PS1 aesthetic the director asked for and stays cheap to render. Reflections now show the real surroundings instead of a single bright band.
- **Alternatives:** 3D low-poly trees (previous; looked "dull"); real-time reflection probes (costly, too modern-looking).
- **Consequences:** new tracks choose a sky and textures in data. A hand-painted art pass can replace any generated texture later without code changes.

## D-021 — Synthesised car audio
- **Date:** 2026-12-25 · **Decided by:** Claude (M6 objective "engine/tyre/collision audio"; sound to be judged by the director)
- **Decision:** car sound is generated in real time instead of using recordings:
  - an engine note from rpm and throttle (four-cylinder firing frequency, harmonics, load-dependent tone);
  - tyre squeal from sliding;
  - wind at speed;
  - a synthesised crunch for impacts and landings.

  Every car has positional sound; opponents use a lower sample rate to save processing.
- **Reasoning:** works now without licensing or recording assets, and responds exactly to the simulation.
- **Alternatives:** recorded engine loops (needs assets, D-OPEN-12); no sound until an audio artist is found.
- **Consequences:** sound character can be tuned in code, and can be replaced by recorded samples later. Music is covered by D-022.

## D-022 — Music is composed by the director
- **Date:** 2026-12-25 · **Decided by:** Director
- **Decision:** the director composes the game's music. Claude does not generate or source music; the game will play the director's tracks once they are provided.
- **Consequences:** M6-06 becomes "integrate the director's music" (music player, menu/race playlists, volume setting) and waits on the tracks. D-OPEN-14 (music direction) belongs to the director as composer.

## D-023 — Data-driven car bodies and the first car roster
- **Date:** 2026-12-25 · **Decided by:** Claude (M6 "first real car models", D-013 parody makers); car and maker names approved by the director (D-024)
- **Decision:**
  - each car's body silhouette is data (`BodyShape`: twelve profile points, widths, rear wing yes/no) used by both the 3D model and the texture painter, so a new car is a data file plus a generated texture;
  - first roster: Toyoda Celibra GT (the original coupe), Hondo Civvy SR (front-drive hatch), Mitsubashi Lancet GSX (four-wheel-drive turbo saloon), Fjord Mustanger GT (V8 muscle car), tuned to similar lap pace;
  - car select in the menu with a turning showroom preview;
  - AI opponents first used the player's car; superseded by D-024 (mixed fields).
- **Reasoning:** gives the director variety to try now and proves the pipeline for many more cars (shop, D-009), without hand-modelling.
- **Alternatives:** hand-made models per car (needs an artist, D-OPEN-12); one body shape scaled per car (looks the same).
- **Consequences:** names can be changed in data at any time. Mixed-car AI fields adopted in D-024.


## D-024 — Director's answers: roster names, mixed AI fields, drift boost kept, calmer drift
- **Date:** 2026-12-25 · **Decided by:** Director (play-test answers); implementation and tuning values by Claude
- **Decision:**
  - the car and maker names in D-023 are approved (Toyoda Celibra GT, Hondo Civvy SR, Mitsubashi Lancet GSX, Fjord Mustanger GT);
  - AI opponents drive a mix of cars: the roster is shuffled each race and dealt out to the opponents, so the field always shows different cars;
  - the speed boost after a drift (D-018 Proposal) is kept;
  - the Arcade drift was "way too aggressive (curves too much and too fast)": drift circles widened to 18–60 m (were 10–38 m), sideways grip limit lowered (1.9 g instead of 2.6 g), the turn builds up over the first half second instead of snapping in, and the drift angle settles more smoothly. Speed kept while drifting is unchanged.
- **Reasoning:** direct director feedback. The roster cars already lap within about 1.5 s of each other with the AI, so a mixed field needs no extra balancing yet.
- **Alternatives:** a performance rating to match AI cars to the player's car (not needed while all four cars are close in pace; revisit when faster or slower cars are added).
- **Consequences:** test drift turns 184° in 2.5 s (was 237°). The race test now runs a mixed field. AI difficulty no longer fully explains race order, because car choice adds about ±1 s per lap.


## D-025 — Period techniques and a darker, muted palette
- **Date:** 2026-12-25 · **Decided by:** Director (direction: "use the same kinds of shortcuts and tricks old game devs used to save resources", "darker colours, more shades, the monochromatic and serious feel of Gran Turismo"); techniques chosen by Claude
- **Decision:**
  - **period techniques are a design goal**, not only an optimisation: where a 90s console game would fake something with a flat image or a cheap trick, this game does the same;
  - real-time shadow maps are off; each car gets a soft "blob" shadow patch on the ground;
  - car sound uses short looped samples (synthesised once per engine type when a race loads) that are pitched and cross-faded, instead of being generated sample by sample while driving;
  - a per-track colour grade (less saturation, slightly darker, more contrast) plus darker asphalt, olive grass, muted kerbs, walls and sponsor boards, hazier air and darker, more varied tree shades.
- **Reasoning:** play-test found the game too bright and colourful and getting slower. Measurement showed the slowdown came from real-time shadows and per-sample sound synthesis, not the trees (already flat sprites, D-020). A full 8-car race went from about 150 to about 430 frames per second on the dev machine.
- **Alternatives:** keep real shadows at lower quality (still costly, and not period-correct); recorded audio files (licensing, D-OPEN-12).
- **Consequences:** buildings and boards no longer cast shadows. The engine sound changed character slightly and needs the director's ear. Partly resolves D-OPEN-08: the direction is period-faithful techniques; specific effects such as low-resolution rendering, texture wobble and dithering are still open. Further candidate tricks are listed as Proposals in GAME_DESIGN §8.


## D-026 — Period sky, driving line, tyre marks, track relief and painted-image scenery
- **Date:** 2026-12-25 · **Decided by:** Director (requests after the third play-test, with a GT track-viewer screenshot as reference); implementation by Claude
- **Decision:**
  - **sky:** a deliberately low-quality banded gradient (blue at the top, near-white at the horizon) with a few flat-shaded low-poly clouds; the old painted panorama stays only as the cars' reflection map;
  - **CRT scanlines** clearly stronger;
  - **driving line (Realistic only):** dashed line along the racing line; each dash compares the car's speed with the highest speed from which it could still brake for that point; blue when fine, blending to red when too fast; menu option, on by default;
  - **tyre marks:** rubber painted on the asphalt when the track loads (groove along the racing line, braking streaks, sliding arcs), plus lasting marks from every car's hard braking, sliding, wheelspin and drifting for the whole race;
  - **relief:** kerbs rise about 7 cm to the outside; the grass beside the track has gentle bumps; low-poly hills rise beyond the circuit (flat near it, trees placed on them);
  - **painted-image scenery:** grandstands made of a sloping crowd image on see-through steel lattice, and forest walls (long tree-line images at two distances) replacing about half of the single sprite trees.
- **Reasoning:** the director's direction (D-025) to use period techniques and flat images for depth, matched to the GT reference. Everything is drawn in a few batches: an 8-car race still runs above 500 frames per second on the dev machine.
- **Alternatives:** a detailed painted sky (rejected by the director); individual 3D spectators (costly and not period-correct).
- **Consequences:** two new automated tests (driving line colours, tyre marks), 27 in total. New painted textures (tree_wall, crowd, truss) come from the environment texture tool. Future tracks must be very varied (GAME_DESIGN §6).


## D-027 — Settings screen and audio buses; brighter driving-line warning
- **Date:** 2026-12-25 · **Decided by:** Claude (settings, as planned M6 front-end polish); Director (driving-line red "a lot brighter and colourful, brighter the more you need to brake")
- **Decision:**
  - sound is split into an **Effects** bus (engines, tyres, impacts, wrong-way beep) and a **Music** bus (for the director's tracks), both under Master; master/effects/music volumes are saved settings;
  - one settings panel (volumes, driving line, CRT filter) is shared by the main menu (new Settings button) and the pause menu; the gamepad Start button opens the pause menu (except on the results screen, where it still means "race again");
  - the driving line's red is pure and vivid and glows brighter the harder the car would need to brake (glow from 97% up to 160% of the allowed speed); it ignores haze and compensates the scene's colour grade.
- **Reasoning:** music integration (M6-06) needs its own volume; one shared panel avoids two diverging option screens.
- **Alternatives:** separate option screens per menu; a volume per car sound.
- **Consequences:** the default master volume is 80%. Keyboard controls rebinding was added on 2026-12-26 (M6-24); gamepad buttons are not remappable yet.

## D-028 — Slice features approved; finishing the two slice tracks
- **Date:** 2026-12-26 · **Decided by:** Director (approval: "Everything looks nice. Keep going" after play-testing the build with braking boards and control remapping); finishing items chosen by Claude under the M6 objective "one finished track per mode"
- **Decision:**
  - the features built for the vertical slice up to M6-24 are **approved** (TASK_TRACKER: Completed). The car sound (M6-05) stays open until the director comments on how it sounds; the music (M6-06) waits for the director's tracks;
  - Hillcrest Circuit is the slice's **Realistic** track and Sunset Canyon Rush its **Arcade** track;
  - both get **start lights** on the gantry that follow the countdown (three columns light red one by one, all green at GO; dark in time trial);
  - Sunset Canyon gets a **rock tunnel** through a mesa on its calmest straight, placed automatically away from the jump, grandstands and pits; inside it is dark (unshaded rock and a painted shadow on the road and walls, the period trick instead of real lighting); and **painted canyon cliffs** in the distance, the desert counterpart of the forest walls.
- **Reasoning:** the director asked for tunnels in future courses; a tunnel and cliffs make the Arcade track feel like a canyon rather than a desert loop. Start lights make the countdown visible in the world, not only on the HUD. All of it costs nothing measurable (still about 520 frames per second).
- **Alternatives:** a cavern section (bigger change to the layout); real light and shadow in the tunnel (costly, not period-correct).
- **Consequences:** M6 is left with the director's music and the car sound review.
- **Update 2026-12-26 (director feedback: gaps in the background near the end of the lap; "darken the cars in the tunnel"; tunnel "rounded" and its structure "more natural, like a mountain or plateau"):** the bore now has straight walls and a rounded arch; the mountain is a rugged low-poly plateau that slopes down and sinks into the desert floor (kept clear of other parts of the track); cars dim to 35% of full light inside the tunnel, fading in and out at the mouths (a per-car shade value in the car paint, no real lighting); the deliberate gaps in the cliff strips are gone and a continuous ring of painted cliffs around the whole circuit closes the horizon. Start lights approved.
- **Update 2026-12-26 (director: tunnel and plateau "look great"; "spikes at the top" of the cliffs; "more structures of the same kind ... low textured and, if not just a bitmap, very blocky"):** the cliff texture's outline is now broad plateaus joined by slopes (no thin spires) and one of the two overlapping cliff strips was dropped; the horizon ring repeats every 200 m instead of 70 m. The old round rock cylinders are replaced by **blocky landforms**: faceted prisms (5–7 sides) forming distant mountains, stepped plateaus, tall buttes, long canyon ridges and boulders, with a coarse rock texture, all in one mesh, kept clear of the track and inside the horizon ring. Fewer draw calls than before. After the director saw "a lot of patterns": cliff strip and ring height and texture stretch now wander along the track, and every landform gets a random taper, lean and tilted, uneven top.

## D-029 — M6 closed without music; progression (M7) next
- **Date:** 2026-12-26 · **Decided by:** Director ("Close M6 without music, start progression next"; "Changes look great so far")
- **Decision:** the vertical slice (M6) is complete. The revised Canyon background is approved. The car sound closes with M6 as it is (it can be revisited). Integrating the director's music leaves M6 and becomes backlog task X-04, done whenever the tracks arrive. The next milestone is M7, progression foundation, ahead of new tracks.
- **Reasoning:** the music depends on the director's composing schedule and should not hold up the milestone; progression is the backbone of the shop, missions and story (M8–M10).
- **Alternatives:** wait for the music before closing M6; build new tracks (M13) first.
- **Consequences:** ROADMAP M6 Completed, M7 In Progress. The Music bus and volume setting already exist, so adding the music later is a small task.

## D-030 — Progression foundation: separate careers, starter car, early earning, Quick Race kept
- **Date:** 2026-12-26 · **Decided by:** Director (answers to the M7 questions)
- **Decision:**
  - **separate careers per mode:** Realistic and Arcade each have their own money, garage and records (the director chose this over the recommended shared progress);
  - a new career starts by **picking one of the cheaper cars for free**, plus a little money;
  - **earning before missions:** races pay prize money by finishing position, and time trials pay a small bonus for beating your best lap;
  - **Quick Race stays:** free play with any car and track, no money; careers are separate entries that use only owned cars.
- **Reasoning:** two careers give each mode its own identity and more replay value; free play keeps the game easy to pick up and lets players try every car.
- **Alternatives:** shared wallet and garage (simpler, recommended by Claude); fixed starter car; money-only start; no earning until missions; garage-only driving.
- **Consequences:** the save file holds two independent careers; the shop (M8), missions (M9) and story (M10) must say which career they belong to, and prices and rewards may need balancing per mode. Partly resolves D-OPEN-05 (shared vs separate: separate) and D-OPEN-19 (how money is earned early on). Starter cars (Hondo Civvy SR, Toyoda Celibra GT), 2,000 starting money and a "$"-style money symbol approved by the director the same day ("fine"); prize amounts are tuned in M7.

## D-031 — Careers and countdown approved; M8 car shop started; balancing later
- **Date:** 2026-12-26 · **Decided by:** Director ("Careers and countdown approved, start M8 car shop. We can balance stuff later")
- **Decision:** M7 (careers, save file, prizes, bonuses, garage, title menu) and the countdown beeps (M6-27) are approved; M8 (car shop and test drives) starts; prices and prize amounts are not balanced now.
- **Consequences:** M7 Completed. Car prices go in as a **Proposal** (M8-01) and stay unbalanced until the director asks; the shop sells the existing roster and needs more cars for a fuller catalogue (M8-06). Selling cars is not part of M8 (**Proposal**, could be added later).

## D-032 — Shop approved; M9 missions and medals started; menu look improved
- **Date:** 2026-12-26 · **Decided by:** Director ("Shop approved, start M9 missions and medals. Improve the Menu UI")
- **Decision:** the car shop (M8-01…05) is approved; M9 starts; the menus get a better look.
- **Claude's choices (Proposal, open to change):** two mission kinds to start, time attack and race-from-the-back; missions lend their car; four missions per career; each medal paid once, upgrades pay the difference; mission races do not count towards the career race record. Menu style: slanted buttons, yellow highlight, dark panels, moving grid background.
- **Consequences:** M8 stays open only for more cars (M8-06). Medal targets and rewards are unbalanced first values (D-031).

## D-033 — Missions and menu approved; story mode design; first content push
- **Date:** 2026-12-27 · **Decided by:** Director ("Missions and menu approved, start M10 story mode. Make more makers, cars and tracks…", then answers to four questions)
- **Decision:**
  - M9 missions and the menu look are approved;
  - story mode is a **world tour of chapters**: each location is a chapter of 3–4 events mixing Realistic and Arcade, and finishing a chapter opens the next on a world map;
  - **light narrative**: a recurring rival and short intro and closing texts per chapter;
  - **separate story save** with its own money and garage, because a chapter mixes both modes;
  - first content push: **3 new tracks and 6 new cars** from three new makers, from the director's track ideas (X-03).
- **Claude's choices (Proposal):** 5 chapters of 3 events (Hillcrest, coast, desert, mountains, city), the final event of each against the rival "Dario Vance" in a faster car; replays pay 20% of the prize; makers Nissun, Mazdo, Chevrolay; tracks Seaside Highway, Alpine Pass, Neon Boulevard; all texts, names, prices and goals.
- **Consequences:** resolves D-OPEN-17 (story structure) for now; partly answers D-OPEN-06 (content targets). Prices, prizes and goals stay unbalanced (D-031).

## D-034 — Director feedback: driving feel, track looks, rubber banding; GT copying declined
- **Date:** 2026-12-27 · **Decided by:** Director (feedback message after the M10 build)
- **Decision (director requirements):**
  - countdown sound quieter and lower; Seaside Highway at sunset;
  - Alpine Pass much bigger and *on* a mountain: visibly high up, real climbs and descents, a tunnel with windows on the side facing the sun and the valley;
  - Neon Boulevard: lamps on both sides, car headlights at night, more neon in varied places with logos and varied buildings, lit section markers;
  - Realistic: heavier cars, grass slows the car; laps are **not** invalidated for touching grass;
  - slipstream (faster behind another car); **AI rubber banding that helps the player less on higher difficulty** (resolves D-OPEN-11 for rubber banding);
  - GT-style split times at the section markers compared with the best lap;
  - tyre stacks with physics; cars should look less alike.
- **Not carried out (conflict, explained to the director):** "copy the model, textures and style" of Gran Turismo cars, and copying GT's own track layouts and settings (Mid-Field, Seattle, Trial Mountain, SSR11, Grand Valley, etc.). These conflict with CLAUDE.md ("must not copy its name, branding, assets, music, track layouts or UI") and D-014 ("our own names and designs; no copies of another game's tracks"). Cars were made distinct with original designs instead. The director chooses how to proceed in D-OPEN-20.
- **Built under D-014:** Corkscrew Hills Raceway, a track based on a real Californian circuit's corner sequence and elevation, under a descriptive name. It is an approximation from public descriptions, not surveyed data (**Proposal**).
- **Claude's choices (Proposal):** rubber band strength (AI ahead eases off up to 10% / 6% / 2% on Easy / Medium / Hard; AI behind pushes up to 3–5%); slipstream removes up to 55% of drag within 30 m; Realistic body inertia ×1.45 and steering 25% slower; grass drag; new Alpine Pass layout (3.7 km) with a 180 m windowed gallery; brand names and emblems on the city signs; each car's light, rim and livery style.
- **Supersedes:** "Realistic enforces track limits (four wheels off = lap invalid)" and "AI: no rubber-banding" (see GAME_DESIGN superseded list).

## D-035 — More tracks: original GT-style settings and more real circuits
- **Date:** 2026-12-27 · **Decided by:** Director ("Do both: original GT-style tracks and more real circuits")
- **Decision:** resolves D-OPEN-20 with options (a) + (b): new tracks are our own designs set in the kinds of places GT-era racers used (speedway, old town, forest mountain), plus more real-world circuits under descriptive names (D-014). GT's own layouts, names and car models are still not copied (IP rule unchanged).
- **First batch built (names and layouts are Claude's Proposals):**
  - original: **Velocity Speedway** (3.1 km, two 18° banked turns and a dogleg front straight), **Pine Ridge Circuit** (3.1 km forest hills with a tunnel), **Castello Old Town** (2.5 km hillside street course with houses, bell towers and a castle; new "town" scenery);
  - real circuits: **Royal Parkland Autodrome** (5.7 km, based on a famous Italian parkland circuit), **Ardennes Forest Circuit** (5.4 km, based on a famous Belgian forest circuit, 80 m of elevation change).
- **Caveat:** the real-circuit layouts are approximations from memory and public descriptions, not surveyed data.
- **Consequences:** the quick-race track menu now shows 4 columns; more tracks can follow in later batches (e.g. a night city expressway, a lakeside resort circuit).

## D-036 — Director feedback batch: sectors, weather, track reworks and the Azores track
- **Date:** 2026-12-27 · **Decided by:** Director (feedback message), with Claude's Proposals marked
- **Decided by the director:** laps have 2–3 sections, not one per marker; Sunset Canyon Rush at sunset; Seaside a little brighter (sun higher); Alpine Pass with a more interesting shape and a much longer tunnel that blends into the mountain; Neon Boulevard much more exaggerated (neon everywhere with parody brands, no coloured roof squares, higher walls cars cannot fly over, spotlights on boards, light flares, a navy night mood like the reference screenshot); Corkscrew Hills in the rain and a bit slippery; Pine Ridge without the canyon tunnel; an Old Town variant with buildings as the track edges and a stone road; a much denser, damper Ardennes forest with birds and moss; a new track on São Miguel (Azores) inspired by the Sete Cidades roads; cars stay straight more easily on straights.
- **IP:** brand names on Neon Boulevard are parodies like the car makers (D-013). The reference screenshot was used for mood only (navy sky, lamp flares, light shafts); no layout, asset or UI was copied. The Azores track is an original layout in a real place (D-014), not a survey of the real roads.
- **Proposals (Claude):** 3 sections for laps of 2.5 km or more, otherwise 2; straight-line assist strength 4 (adjustable in the tuning panel); rain grip 85%; the track name **Castello Borgo** for the stone-road variant; the Alpine Pass switchback layout (4.8 km, 140-sample stone gallery); the Azores layout (6.0 km: causeway and old bridge between a blue and a green lake, the village, switchbacks up the crater wall, rim road to a viewpoint); the list of parody brands; catch fences now stop cars on every track.
- **Consequences:** 13 tracks. Weather (rain) exists as a track setting and can be reused.
- **Update 2026-12-27 (D-037):** the director approved the Castello Borgo name and all Proposals above.

## D-037 — Second track feedback round: Alpine, Neon, Ardennes, Castello Borgo, Azores
- **Date:** 2026-12-27 · **Decided by:** Director (feedback message), with Claude's Proposals marked
- **Decided by the director:** Castello Borgo name and all D-036 Proposals approved. Alpine Pass: more interesting, the tunnel blended into the mountain, no cloud over the road, the road always clearly readable (no grass over the asphalt, walls visible). Neon Boulevard: no overlapping signs, much louder imagery, **Portuguese brands with made-up names based on them**, with logos and slogans on the advertising everywhere. Ardennes: no clipping textures, no assets that look too white. Castello Borgo: a continuous stone road surface (not loose stones), old buildings as scenery and as the road edges, **road width that changes over the lap**. Azores: much gentler corners, a much longer track, a bigger village that gets denser towards its centre, a **tall stone bridge** separating the two lakes, more rural, and taller surroundings so the road always feels like it runs along a valley, even at its highest point.
- **IP:** Neon brands are parodies of Portuguese brands, like the car makers (D-013): altered names, original emblems drawn from simple shapes, original slogans; no real logo is reproduced. The reference images (a 90s racer screenshot for the stone surface, a photo of the Sete Cidades bridge) were used for the surface and the concept only; nothing was copied.
- **Proposals (Claude):** the Alpine layout (4.9 km, extra downhill loop off the balcony) and the gallery's earth slope; the parody brand list and slogans; Castello Borgo widths (from 35% wider to 25% narrower than normal) and the medieval building set (jettied houses, tower houses, street arches); the Azores v2 layout (7.7 km, start mid-bridge, rim road up to about 100 m, descent through the village), a crater about 3.5 km across with walls up to 380 m, a 400 m-long arched viaduct about 35 m above the water, farms with cows and dry-stone walls.
- **Consequences:** road width can now vary along any track (the AI, racing line and lap rules follow it). Medieval old-town buildings and the stone paving texture can be reused.

## D-038 — Night car lighting, Castello aqueducts, Azores v3
- **Date:** 2026-12-27 · **Decided by:** Director (feedback message), with Claude's Proposals marked
- **Decided by the director:** Alpine Pass and Ardennes approved as they are. Cars must reflect the lights on night tracks, and brake lights must light up when a car brakes (applies to every night track). Castello Borgo: the road must read as stone, not dirt; the street arches should look like aqueducts. Azores: the v2 layout was a downgrade; new route: start before the bridge, a long curved bridge, the town outskirts, up the crater, a short run at the top, downhill to the bottom, around the lake, through the middle of the town and back to the bridge.
- **Note on the Azores route:** a closed lap cannot start just before the bridge and also end coming out of the town into the bridge from the same side without the road crossing itself. Claude kept the start next to the town and curved the bridge across the lakes so that it lands on the town's other side; the lap goes round the blue lake on the way down from the crater wall and along its west shore before entering the town.
- **Proposals (Claude):** reflections are done the period way: the nearest twelve signs and lamps are reflected as moving glints and a soft coloured spill on paint, glass and chrome, instead of a full mirror image; brake lights are a brighter lamp, glow and a little red light behind the car; two two-tier aqueducts on Castello Borgo; grey flagstone paving; the Azores v3 layout (7.6 km, bridge about 650 m long and up to 28 m high, crater floor 800 m, rim 420 m).
- **Consequences:** every night track (and rain track with lamps) gets brake lights; tracks with street lights get reflections.

## D-039 — Reflections keep the car colour; Azores v4 with a clear climb and descent
- **Date:** 2026-12-27 · **Decided by:** Director (feedback message), with Claude's Proposals marked
- **Decided by the director:** the D-038 reflections spoiled the car colours and must not. Azores is better but should be more interesting: one clear uphill part and one clear downhill part, more elevation, double bends / S-bends, and sharper turns along some of the straights.
- **Proposals (Claude):** reflections reduced to small sharp highlights (no coloured glow over the paint); the Azores v4 layout: 9.8 km, a climb from the floor to about 188 m with S-bends and two switchbacks (about 60 m radius), a short crest, a 2.4 km descent round the far side of the blue lake, a right-left flick at the town's edge and a double bend on the west-shore pastures. The AI lap is about 4 min 16 s, the longest in the game.
- **Consequences:** Azores races take much longer than other tracks; lap counts may need to be lower there (open for the director).

## D-040 — Lamps light the cars, softer brake lights, Azores v5 (climb, serpentine, descent)
- **Date:** 2026-12-27 · **Decided by:** Director (feedback messages), with Claude's Proposals marked
- **Decided by the director:** reflections look good, but cars must be lit by street lamps like the road is; brake lights a little less strong and without the flare. Azores: remove the bump-like rises on the first sharp corner; keep the top-down structure but make two clear elevation sections, a sharp uphill in the first section and a downhill in the second section that lasts until the village; add serpentine sections to one part.
- **Proposals (Claude):** lamp light on the car body takes the car's own colour (no tint), reaching about 26 m from each lamp; the Azores climb rebuilt as a serpentine of four switchbacks (about 58 m radius, road 35% wider there) at 10% between switchbacks and 6.5% in them, up to about 190 m; a rolling run along the top; then a steady 8% drop of about 2.4 km to the lake floor; banking smoothed and capped at 6° (the source of the bumps). 12% climbs were tried and dropped: the AI stalls after switchbacks. The lap is now 10.3 km (about 4 min 43 s for the AI); the length limit in the checks was raised to 11 km.
- **Consequences:** Azores is the longest track by far; lap counts there remain an open question for the director (D-039).

## D-041 — Azores: no dips, the glen with a waterfall, a steeper serpentine
- **Date:** 2026-12-27 · **Decided by:** Director (feedback message), with Claude's Proposals marked
- **Decided by the director:** fix the major terrain dips around checkpoints 4–7; make the almost-straight stretch from checkpoints 8 to 12 more interesting with a waterfall at the side and a dense forest like the Ardennes, only around that section; make the serpentine a bit steeper all the way up so the highest point is higher; the road down is perfect (unchanged).
- **Proposals (Claude):** the ground between stacked stretches of road now ramps straight from one to the next; the glen: giant trees up to the barriers on both sides, ferns, mossy boulders and mist from checkpoint 8 to 12, with a waterfall (about 16–34 m, sized to the hillside) dropping down a rock face into a pool beside the road at checkpoint 10; serpentine climb at 11.5% (7% in the switchbacks, road 45% wider there), top about 212 m.

## D-042 — Azores corner exits, cliff-edge road, natural waterfall; sponsor banners on every track
- **Date:** 2026-12-27 · **Decided by:** Director (feedback message with an F1 pit-straight reference image), with Claude's Proposals marked
- **Decided by the director:** fix the road deforming at the end of each corner between checkpoints 4 and 7; make the waterfall less blocky and more natural (its position is right); in some places bring the road close to the cliff edge, with fewer trees on the side overlooking the lakes; trackside sponsor advertising along the track edges on all tracks, with our fictional brands (some international, some Portuguese), with symbols, icons and slogans.
- **Proposals (Claude):** each switchback now ends as smoothly as it begins (its last point was missing, so the final part of the turn was squeezed into one long step), the road width and banking blend over several points, and a kink before the climb is smoothed; two cliff-edge stretches in the glen (just before and just after the waterfall) where the ground drops about 30 m from the barrier on the lake side with no trees there; the waterfall falls down an arc of basalt columns with moss, a wavering water sheet and boulders round the pool. Banners: 32 parody brands (16 international, 16 Portuguese, e.g. SAGRAS, DELTO CAFÉS, CAIXA GERALDA, SUMOLA, WURTEN), each with its own colours, emblem and slogan, drawn into one picture by a tool; they hang on the inside of the barriers in runs of one brand with short gaps, on both sides of every track, and glow on night tracks. The existing roadside billboards use the same artwork. Under D-013 the names are parodies; some are close to real Portuguese brands, so the director may want to review the list.
- **Consequences:** Azores 10.3 km, about 4 min 31 s for the test car; every track gains banners (checked by an automatic test).

## D-043 — Fewer banners, Azores laps, last switchback exit, waterfall formation
- **Date:** 2026-12-27 · **Decided by:** Director (feedback message), with Claude's Proposals marked
- **Decided by the director:** sponsor banners on every track but not everywhere (no clutter); fix the last corner exit right before checkpoint 8; races on Azores have fewer laps, 2 minimum; the waterfall better integrated: more natural water and a larger rock formation that starts before the waterfall.
- **Proposals (Claude):** banners only where a real circuit sells the space: one short group on each side just past the start line, and one short group (3–6 banners, one or two brands) on the outside of each of the biggest corners (3–8 per track by length); Azores races offer 2 or 3 laps (default 2), other tracks keep 1/3/5; the last switchback now leads into the top stretch through short steps; the waterfall drops straight down out of a cleft in a basalt escarpment that rises out of the hillside about 75 m before the fall (three stepped rows of columns with moss and ferns) and sinks back after it, in three strands of water with a ring of churning foam in the pool.
- **Supersedes:** D-042's banner placement (runs along most of the walls).

## D-044 — Car damage (M11): first version
- **Date:** 2026-12-27 · **Decided by:** Director asked to continue with the next phases; the design below is Claude's **Proposal** within D-009 (HP, visible wear, parts that come off, worse handling) and the working assumptions of D-OPEN-16.
- **Proposal:** each car has four damage zones (front, rear, left, right). Only real impacts count: a speed change below about 13 km/h in one hit (light racing contacts) does nothing; harder hits fill the zone that was hit. Health = 100% minus the damage; the HUD shows a small car outline (green → yellow → red per side) and the health percentage. The body is pushed in and scuffed where it was hit and the paint loses its shine; the two mirrors come off at 30% side damage and the bumpers at 45% front or rear damage, and bounce away down the road (gone after 14 s); the engine smokes when the front is badly hit or health is below 35%. A damaged car loses power (front damage takes up to 35%, a wreck still limps on at 40%), grip (up to 12%) and pulls towards the damaged side. Damage applies in both modes and to AI cars; it lasts for the whole race and a respawn does not repair it. Settings has "Car damage: On/Off" (on by default). In career and story races the player pays for repairs after the finish: 30 per point of health lost (up to 3,000); missions (lent cars) and quick races are free.
- **Alternatives:** damage only in Realistic; damage only visual; repairs at a garage screen between races. Can be changed after the director's play-test.
- **Consequences:** D-OPEN-16 is answered provisionally by this Proposal (stays open until the director confirms). M11 moves to Awaiting Validation. The bonnet and other chassis panels do not come off yet: the body is one piece (D-009 asked for separable parts; the mirrors and bumpers are the first separate pieces).

## D-045 — Wonky cars (M12): first set
- **Date:** 2026-12-27 · **Decided by:** Director asked to continue with the next phases; the design is Claude's **Proposal** within D-009 (absurd performance, cosmetic wheel spikes, special abilities such as flying and exploding) and the working assumption of D-OPEN-18.
- **Proposal:** a joke maker, Bonkers Motor Co., with three cars: **Bonkers Bullet** (featherweight, absurd power, plus a rocket booster held on the ability key: 0–100 km/h in under a second, 3 s of rocket fuel that refills; hard to keep on the road), **Bonkers Hopper** (jumps on command and glides while the key is held: about 3 m high, over 1.5 s in the air), **Bonkers Kaboom** (spiked chariot wheels; explodes on command every 6 s, blasting every car within 15 m away and damaging them while it bounces up unharmed). New rebindable "Wonky ability" key (F, gamepad B); HUD ability gauge. Where they can be used (D-OPEN-18 working assumption): Arcade quick races only — picking one switches to Arcade, they are not in careers, the shop, story or missions, and AI opponents never drive them.
- **Consequences:** M12 moves to Awaiting Validation. D-OPEN-18 stays open until the director confirms. Names are Proposals.

## D-046 — Car damage reworked: component health, bending body, scrapes; taller waterfall
- **Date:** 2026-12-27 · **Decided by:** Director (feedback message with a reference picture of a damage diagram), with Claude's Proposals marked
- **Decided by the director:** the car's geometry must physically change over time: lose parts, get dents and bends in the chassis; the smoke looked bad; light bumps and crashes leave scratches on the paint (not grey pixels) and these do not need to cause damage; damage by section: different components of the car take damage and, when damaged enough, change handling, top speed, acceleration and so on; the HUD shows a component diagram like the reference (green → yellow → orange → red) instead of a plain health bar; the Azores waterfall taller and more majestic (it looked hidden). Then go ahead with the weather and hazards phase.
- **Proposals (Claude):**
  - **Components:** engine, radiator, gearbox, four wheels (with suspension) and four sides of bodywork. A hit damages the bodywork where it lands and the components near it, more once the bodywork in front of them is crushed.
  - **What each component does:** engine: less power, especially near the top of the revs (lower top speed); radiator: the engine overheats under load and loses power, with steam; gearbox: slower and missed shifts, and the top one or two gears are lost; wheels: less grip, a pull to that side and a shaking steering wheel; bodywork: more drag.
  - **Body:** the body is cut into small pieces so it crumples: each hit leaves a crater at the contact point inside a broad bend, with the hood or roof buckling next to it. Mirrors, rear wing and hood scoop break off; bumpers hang from one end, then drop; a bent wheel leans and the body sags at that corner.
  - **Scratches:** every contact (walls, cars, rolling over) leaves scrape marks where it touched: fine lines along the slide that are paler for light scuffs and bare metal for hard scrapes, with sparks when metal grinds fast. Light contacts only scratch.
  - **Smoke:** soft, rolling puffs: white steam from the radiator, grey to black smoke from the engine, flames from a wrecked engine, and a burst of debris on hard hits.
  - **HUD:** a top-down chassis diagram coloured per component, with the latest change written above it (for example "Engine Broken"); the health percentage is gone (overall health still sets the repair bill).
  - **Waterfall:** now 56 m tall, falling off the edge of a wooded plateau that rises behind the cliff (with a stream running to the edge). The cliff forms an amphitheatre round the pool and the rocks in front step down, so the fall can be seen from the approach. The water is wider, in four strands, turned slightly towards drivers coming up the road, with more spray.
- **Supersedes:** D-044's four-zone damage model, HUD outline and health %, the grey scuffs and the old smoke. D-044's rules (both modes, On/Off setting, repair bills) are unchanged and still await the director (D-OPEN-16).

## D-047 — Weather and hazards (M13)
- **Date:** 2026-12-27 · **Decided by:** Director ("go ahead with the weather and hazards phase", within D-009: snow, rain, sandstorm, thunderstorm with effects on grip and visibility; earthquakes and volcano eruptions); the design below is Claude's **Proposal**.
- **Proposal:**
  - **Weather** (any track, chosen per race, or the track's own):
    - **Rain:** as before (wet shiny road, about 15% less grip).
    - **Thunderstorm:** dark sky, heavy slanted rain, lightning bolts with flashes, rolling thunder that arrives after the flash, side wind gusts, about 21% less grip.
    - **Snow:** white ground and verges, frosted trees, falling flakes, white fog, about 30% less grip.
    - **Sandstorm:** orange-brown sky and thick dust haze (short visibility), blowing sand, strong gusts, about 10% less grip.
    - Lights come on in any bad weather.
  - **Hazards** (switched on per race; events every minute or so, the first about 30 s in, announced on the HUD):
    - **Earthquake** (every track): the camera shakes, cars are jolted (the shaking itself does no damage), and 3–5 boulders roll off the roadside onto the road ahead of the player. Hitting one damages the car, and they clear after 30 s.
    - **Volcano eruption** (tracks with a volcano: Azores and Sunset Canyon Rush, which now show a volcano on the horizon): the crater glows, a lava fountain and an ash column rise, ash falls, and lava bombs rain down round the road ahead, bursting into fire and throwing nearby cars about (they take damage).
  - **Where:** in quick races the Quick Race screen has a "Conditions" row with "Weather" (the track's own, Clear, Rain, Thunderstorm, Snow, Sandstorm) and "Hazards: Off/On". Careers, story events and missions keep each track's own weather with no hazards for now (D-OPEN-21).
- **Consequences:** M13's weather and hazards are built and await the director's play-test. New open question D-OPEN-21.

## D-048 — More car damage, steeper wheel damage, menus rebuilt for the content (director feedback)
- **Date:** 2026-12-27 · **Decided by:** Director ("more car damage: broken windows and mirrors, the hood must come off on a big crash, etc."; "the damaged wheels debuff can be a lot steeper"; "revamp the menus to fit our amount of resources"). How it is done is Claude's **Proposal**.
- **Proposal:**
  - **Damage, more of it:**
    - The hood and trunk lid are separate pieces that dent with the body. They spring open and flap as their end is damaged, and tear off in a big crash: the hood in a head-on hit from about 70 km/h, or once the front is badly damaged. An engine bay (and a boot) shows underneath.
    - Windows crack from the point nearest the hit, with radial cracks and a spider web, and the body flexing in a hard hit cracks them too. Side and rear windows shatter into a hole; the windscreen crazes all over and stays in place. Glass crumbs burst out.
    - Head and tail lamps smash (dark broken lens). At night a smashed lamp goes dark and the headlight beam dims, then goes out.
    - Mirrors dangle down the door before they fall off. The rear wing rides on the trunk lid.
  - **Wheels, much harsher:** a damaged wheel loses up to 55% of its grip (was 32%), scrubs speed away, pulls the car to its side about 2.6 times harder and shakes the steering twice as much. A broken wheel comes off and rolls away; the car drops onto the hub, grinds along with sparks and drags hard to that side. In testing it ran at 43 km/h after 5 s, against 98 km/h with four wheels.
  - **Menus:**
    - The Quick Race and career setup screen is now three tabs: **Track** (scrolling list with lap lengths, a map of the circuit, facts and description), **Car** (list grouped by maker with power, plus a showroom with power, weight and power-to-weight bars) and **Race** (driving mode, event, opponents, laps, difficulty, time of day, weather, hazards).
    - A one-line summary of every choice and the Drive button stay on screen. Q / E or the shoulder buttons switch tabs.
    - The Car Shop is one scrolling list grouped by maker, with prices, and the same showroom.
    - Every screen fits a 1280×720 window. This fixes the Race options hidden under the footer.
- **Consequences:** M11 and the menus await the director's play-test. A lost wheel makes a car very hard to drive, which is intended ("a lot steeper"). Doors coming off are still not built.

## D-049 — Time of day on any track (M13)
- **Date:** 2026-12-27 · **Decided by:** Director (M13 objective "day/night", D-009; "continue with implementation"); the design is Claude's **Proposal**.
- **Proposal:** quick races have a "Time of day" choice: the track's own, Day, Dusk or Night.
  - **Dusk:** low orange sun with a visible disc, purple-to-orange sky, warm haze.
  - **Night:** dark blue starry sky, faint moonlight, and street lamps along the road with pools of light, which light the cars. Signs and banners glow.
  - Cars run with their lights on at dusk and night. Weather can be combined with any time of day.
  - Careers, story events and missions keep each track's own time of day (as with weather, D-OPEN-21).
- **Consequences:** M13's day/night objective is built and awaits play-test. What remains in M13 is homage tracks (D-OPEN-15) and any more weather or hazard ideas.

## D-050 — Doors come off, damage rules and wonky cars confirmed, driving assist options
- **Date:** 2026-12-27 · **Decided by:** Director ("make the doors come off too", "wonky cars only on arcade", "those dmg rules sound nice"); the assist options are Claude's **Proposal** (M3-07).
- **Doors:** each side's door is its own panel. A side hit springs it ajar; it flaps while driving and comes off in a hard hit (the mirror goes with it), showing the cabin with seats.
- **Damage rules confirmed (resolves D-OPEN-16):** damage in both Realistic and Arcade, an On/Off setting, repair bills after career and story races (as built by D-044).
- **Wonky cars confirmed (resolves D-OPEN-18):** Arcade only, as built (Arcade quick races).
- **Assists (Proposal):** Settings has ABS and Traction control, each "Car default", "On" or "Off". They apply to the player's car only; AI cars keep each car's own setting.
- **Consequences:** M11-03 doors done; M3-07 built and awaiting play-test. M11 and M12 still need the director's play-test to be Completed.

## D-051 — Doors that swing and shut, event conditions, PS1 picture, first content expansion
- **Date:** 2026-12-27 · **Decided by:** Director (door feedback; "careers and story events get fixed conditions that are mission specific"; content "a lot, as many as you can manage"; "push the aesthetic further so that it looks basically like GT1 on the PS1, mostly the cars"). Details below are Claude's **Proposals** within those directions.
- **Doors (director feedback: they stayed open, could not break, and the window stayed behind):** the window is now part of the door. A door stays latched until its side is damaged; then it swings on its hinge: braking, cornering and knocks throw it open, the wind pushes it shut at speed, a hard slam can click it shut until the next hit, and every bang against its stops, every knock and the wind tearing at it wide open wear the hinges until it comes off.
- **Event conditions (resolves D-OPEN-21):** every mission and story event can set its own weather, time of day and hazards (shown on its card). Quick races keep the player's choice. Free career races keep each track's own conditions (Claude's reading of "careers": career play is made of missions and story events). Lap-time targets of events with rain, storm or snow are measured in those conditions.
- **PS1 picture (resolves D-OPEN-08):** on by default, switchable in Settings ("PS1 picture"). The 3D view is shown at 240 lines with square, unsmoothed pixels in 15-bit colour with the 4×4 ordered dither of the period; car and track vertices snap to that coarse grid (the PS1 wobble). Menus and the HUD stay sharp. Car sides now catch a sharp horizon reflection (sky above the shoulder line, road below) and the paint shine is stronger. Not copied from Gran Turismo: no names, menus, assets or layouts (IP rule).
- **Content targets (resolves D-OPEN-06 as "as many as manageable"):** first batch: 12 new cars (22 in the shop; new parody makers Subaro, Dodgy, Lotos, Peugeut under D-013), 22 new missions (30 in all, every track used) and a second story season of 5 chapters (10 chapters, 30 events). Names and prices are Proposals. New tracks are next.
- **Consequences:** M14 starts. Car prices, prizes and targets still need balancing (D-031). The final car-name list still needs the trademark check noted in D-013 before any release.

## D-052 — Eight new original tracks
- **Date:** 2026-12-27 · **Decided by:** Director ("Go ahead with the new tracks", within D-051 "as many as you can manage"). Names, layouts and settings are Claude's **Proposals**.
- **Tracks (21 in all):** Palm Bay Seafront (seaside, day), Redrock Mesa (desert with tunnel and volcano), Harbour Lights (night city), Greenvale Park (pine parkland, rain), Vineyard Hills (hill town), Frostpeak Ring (snowy mountains), Dusty Ridge (open desert, sunset) and Nightwood (forest at dusk). Lengths 2.5–4.8 km.
- **Layouts:** produced by a layout generator from random smooth shapes, checked for corner radius, length, number of corners, gradient (max 7.5%) and no near-crossings; the start goes on the straightest stretch. None is a copy of a real or Gran Turismo circuit (IP rule). Scenery reuses the existing themes (seaside, canyon, city, forest, old town, mountains) with their own colours, time of day and weather.
- **Missions:** 8 new races, one per new track, with their own conditions (38 missions in all). Lap targets from measured AI laps.
- **Consequences:** every new track drives a full AI lap without leaving the road. The new tracks are not yet in story mode. Balancing still pending (D-031).

## D-053 — Tribute tracks
- **Date:** 2026-12-27 · **Decided by:** Director ("Go ahead with the Tribute set"; tribute tracks labelled on the track screen with a symbol at the bottom right of the track overview). Names, layouts and settings are Claude's **Proposals**.
- **Tracks (26 in all):** Lakeshore Grand Prix (sunny lakeside circuit with big grandstands), Bayview Heights (daytime hillside city, square corners and crests), Sentinel Valley (glacier valley under granite cliffs, tunnel), Via Notturna (night streets of an old capital) and Midtown Grid (city blocks between skyscrapers at dusk). Each is set in the mood of a classic PS1-era racing location the director listed under D-OPEN-20 (Mid-Field, Seattle, El Capitan, Rome, New York), with an original layout and name; no layouts, names or assets copied (IP rule, D-035).
- **Label:** the track list has a "Tribute tracks" group; a tribute track's overview shows a TRIBUTE badge (bottom right) and its facts line says "Tribute track".
- **Not carried out (conflict, explained to the director):** the director asked for "the symbol of the game (GT)" on the badge. Gran Turismo's logo is its branding, which CLAUDE.md forbids using. The badge is the game's own emblem instead (a chequered shield and laurel). See D-OPEN-22.
- **Also:** 5 race missions, one per tribute track, with their own conditions (43 missions). Daytime city tracks now show a daylit skyline (also Neon Boulevard when raced by day); alpine tracks can set their rock-wall picture and height; any track can have a lake/sea beside it.
- **Consequences:** M14 continues. Tribute tracks are not in story mode yet.

## D-054 — Sharper PS1 picture and detailed textures (director feedback)
- **Date:** 2026-12-27 · **Decided by:** Director ("way too low quality... missing the charm of quasi-high definition textures with not so detailed models; pixelized yes but still searching for realism", with GT1 reference pictures). Details are Claude's **Proposals**.
- **Picture:** the PS1 picture now defaults to **Sharp**: 480 lines (like the hi-res replay picture of the period), lighter dithering, a finer vertex wobble and finer CRT scanlines. **Classic** (240 lines, D-051) and Off stay in Settings.
- **Textures:** ground and wall textures rebuilt at four times the detail (512-pixel tiles for asphalt, grass, concrete, gravel, sand, snow, rock, granite and stone paving; house walls, cobbles, roof tiles, city windows and pit walls enlarged with crisp edges, bevels and fine grain). Models stay simple.
- **Supersedes:** D-051's 240-line default (Classic remains selectable).
- **Consequences:** more texture memory (small). Next candidates if wanted: photo-like trees and crowds, lengthwise road wear, stronger colour contrast.

## D-055 — Period lighting, realistic trees and crowds (director request)
- **Date:** 2026-12-27 · **Decided by:** Director ("make the trees and crowds look more realistic, be wary of performance"; study PSX-inspired games for what is "still missing"). Details are Claude's **Proposals**.
- **Finding:** research on PS1 rendering and modern PSX-style games points to lighting more than textures: the console had no film-style tone curve, no soft haze, lit polygons per vertex (Gouraud), and drew textures without perspective correction (a slight swim). Our picture mixed retro textures with modern lighting (filmic tone mapping, desaturated grading, exponential haze, per-pixel shading).
- **Changes (while the PS1 picture is on):** linear tone mapping with livelier colour (lower exposure on night tracks), depth-cue fog that keeps the foreground crisp and closes in towards the distance, Gouraud (per-vertex) lighting on track surfaces (also cheaper), and a gentle texture swim (half-strength affine mapping). PS1 picture Off keeps the previous modern look.
- **Trees and crowds:** pine and broadleaf sprites redrawn at 256×512 (drooping needle layers, leaf clumps lit from one side, gaps, bark); the grandstand crowd redrawn at 512×512 (individual spectators with heads, hair, shaded shirts, some standing, waving or with flags). Same number of trees and stands: no extra geometry, only slightly more texture memory.
- **Consequences:** next candidates: lengthwise road wear, Gouraud shading on cars, photo-like signs.

## D-056 — Visual overhaul: PS1 Gran Turismo inspired art direction (director brief)
- **Date:** 2026-12-27 · **Decided by:** Director (brief "Visual Overhaul – PS1 Gran Turismo Inspired Art Direction"; "the most important aspect of the game"). Clarified the same day: the target is the game **as seen through a modern PS1 emulator with high-quality texture packs** (high internal resolution, stable polygons, full colour, sharper textures), not the raw console picture. Details are Claude's **Proposals**.
- **Direction:** the period look comes from geometry, textures, lighting, fog and art direction first; screen effects (low resolution, dithering, 15-bit colour, wobble, swim, CRT) come last and are options, never forced. Rules in [VISUAL_STYLE_GUIDE.md](VISUAL_STYLE_GUIDE.md).
- **Picture presets (replace D-054's Sharp / Classic / Off):** **Enhanced** (default: period lighting and fog, full-resolution 3D, no artefacts), **Authentic** (240-line 3D, 15-bit colour, dithering, wobble, swim), **Modern** (pre-D-055 lighting), and **Custom** (any option changed on the Picture options page). The 3D picture is rendered at the chosen resolution and enlarged with sharp pixels; menus and HUD always stay at full resolution. The low-resolution 3D now also runs faster (it used to be a screen filter on a full-resolution picture).
- **Benchmark first:** a dedicated benchmark scene (Hillcrest Circuit, one AI-driven car, chase camera and fixed photo viewpoints, clear or rain) switches between the v0.1 look and the new look and shows frame rate and triangle counts. The new look is built and compared there before it reaches the rest of the game; rollout waits for the director's approval.
- **Preserved:** physics, controls, AI, racing systems, track generation, HUD and camera.
- **Consequences:** M16 added to the roadmap; the v0.1 look stays available through the Modern preset until the new look is approved.

## D-057 — Visual overhaul iteration 2 (director feedback)
- **Date:** 2026-12-27 · **Decided by:** Director ("happy with the direction"; another iteration on the benchmark before rollout; priorities vegetation, sky, barriers and grandstands, road textures, car materials, retro effects). Details are Claude's **Proposals**.
- **Changes (benchmark only, iteration 2):** painted sky palettes per environment and weather with softer clouds, calmer blue and three hazy hill ranges; low-poly trees near and painted cut-outs far, in clumps with varied greens and heights; a simpler painted tree line; texture-based barriers, fence and grandstands; lower-resolution asphalt with grain and subtle rubber; a worn verge beside the kerbs; restrained colour per surface (no global filter) and deeper distance haze; car paint lit per vertex with simpler reflections and tinted glass.
- **CRT:** separate from the picture presets and **off by default**, with gentler scanlines; the PS1 look must convince without it. Settings files from before this change start with CRT off once.
- **Comparison:** the benchmark keeps v0.1 and iteration 1 (F1 cycles all three).
- **Reference library:** `references/visual_style/` by subject, for study only, ignored by Godot and kept out of git by default (screenshots of commercial games belong to their owners). **Proposal.**
- **Consequences:** iteration 2 is as fast as or faster than iteration 1 (lower-resolution textures, cut-outs for far trees). Rollout still waits for the director's approval.

## D-058 — Car pass: cars modelled after the GT1 roster, one car first
- **Date:** 2026-12-28 · **Decided by:** Director ("improve the car's visuals… take inspiration from GT's cars… recreate it here under the same car maker… do this for 1 car first and show me the finished model"). Details are Claude's **Proposals**.
- **IP boundary:** no meshes, textures or other assets are taken from Gran Turismo (IP rule; same line as D-034). Each car is modelled after the *real* car that GT1 featured, under our parody maker (D-013), using the period's way of building cars: polygons spent on the silhouette, wheel arches, tumblehome and glasshouse; lights, grille, panel lines and shading painted into the texture. Our own emblems; no real logos.
- **First car:** Nissun Skyrider (our version of the mid-90s twin-turbo four-wheel-drive coupé in the GT1 list; also the benchmark car).
- **How:** a second body builder lofts the body through cross-sections (`CarLoft`) and a matching texture painter draws side, top, front and rear views. Cars without a loft are unchanged. Damage (opening bonnet, boot, doors; lamps; dents) works on the new body.
- **Fix found on the way:** 21 car textures were imported with an "alpha border fix" that recoloured matte details (lamps, grilles, plates, black trim), contrary to the documented import settings; switched off for all cars, so every car's painted details now show as painted.
- **Consequences:** the other cars follow one by one after the director approves the Skyrider. No physics or handling change.

- **2026-12-28 update:** the director asked for "the rest of the car's pass"; all 21 cars now follow the Skyrider's method (lofted body, painted texture), names, prices and handling unchanged. Two new wing styles (whale tail, tall wing). Awaiting the director's review.

## D-059 — Classic TV picture and closer period car finish (director feedback)
- **Date:** 2026-12-28 · **Decided by:** Director (with a GT1 screenshot: "the original looks blurry but high definition at the same time while ours is either crystal clear (Modern and Enhanced) or pixelized (Authentic). I want to capture the old feel"; "something about the game's car is not quite like ours"). Details are Claude's **Proposals**.
- **Picture:** new option **TV softness** — the low-resolution picture is blended like a period TV (wider across than down) instead of hard square pixels, which also melts the dithering into smooth gradients. New preset **Classic TV** (240 lines, 15-bit colour, dither, wobble, swim, TV softness). Enhanced stays the default until the director decides; the preset button cycles Enhanced → Classic TV → Authentic → Modern.
- **Car finish (iteration 2 paint):** smooth bright sky sheen on surfaces facing up (bonnet, roof, boot) fading down the flanks, near-black glass with a soft streak (replaces the banded reflections of D-057). Skyrider: wheels fill the arches, slightly higher waistline (shallower windows), new wide bright five-spoke rims (rim style 5).
- **Consequences:** no measurable cost (8 samples per pixel on a 240-line picture). Gameplay unchanged.

## D-060 — PS1 render: the world drawn the way the console drew it (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("That still doesn't look right", pointing to a PSX rendering guide and the godot-psxlike project; then "Yes, build it: widescreen, sharp HUD, light TV softness"). Details are Claude's **Proposals**.
- **What changes:** instead of filtering a modern picture afterwards, every surface is drawn with the console's own rules: 240 lines (widescreen), corners snapped to whole pixels, textures that slide and warp across large polygons (affine mapping), small textures with no smoothing, lighting worked out per corner and blended across the polygon, fog per pixel, and 15-bit colour with the console's 4×4 dither applied only on shaded surfaces (flat colours stay clean). The HUD stays sharp; a light TV softness blends the pixels.
- **Where:** a fourth look on the visual benchmark ("PS1 render", F1) with a new picture preset **PlayStation** (cycle: Enhanced → PlayStation → Classic TV → Authentic → Modern). Like iterations 1 and 2, the races keep the current look until the director approves.
- **Not copied from the guide:** per-polygon depth (the console's sorting glitches) is left out because it makes the road, kerbs and lines flicker through each other. Large ground polygons are cut into smaller ones so the texture warp and the per-corner lighting stay in proportion, as the period games did.
- **Reverses for this look only:** the detailed ground textures of D-054 (textures are reduced to period size).
- **Consequences:** about 6× more triangles on the benchmark track (from cutting large polygons), still well over 500 frames per second. Gameplay unchanged.
- **Superseded as the reference direction by D-061** (same day): kept as an option on the benchmark.

## D-061 — HD console look: low-poly, not pixelated (director direction)
- **Date:** 2026-12-28 · **Decided by:** Director (after the PS1 render, with GT1/GT2 emulator screenshots: "make a higher quality version of it… something that resembles the DuckStation version of it with high quality textures. It's not pixelized, it's low poly which is different. You're going in a bad direction. Revamp the entire visuals"). Details are Claude's **Proposals**.
- **Direction:** the reference look is the period game as an emulator renders it at high resolution: **low-poly** shapes, painted textures, the console's lighting and haze, but **full screen resolution, smooth high-detail textures, no wobble, no texture warp, no dither, true colour**. Pixelation (240 lines, hard pixels, dither) is no longer the target; it stays available as options (Authentic, Classic TV, PlayStation presets; PS1 render look).
- **Supersedes as reference:** the pixel-focused parts of D-059 (Classic TV as "the old feel") and D-060 (PS1 render as the target). D-OPEN-23 (Classic TV/PlayStation as default) is now moot unless the director wants it.
- **Built (benchmark look 5, "HD console", F1):** the PS1 render's scene conversion with high-resolution variants: full-detail textures with smooth filtering, perspective-correct mapping, no polygon cutting, a slightly punchier colour (contrast +8%, saturation +15%); car paint on the full texture with clear sky reflections; the period car shadow, a hard-edged dark polygon under the car (also in the PS1 render). Picture preset: Enhanced (full resolution).
- **IP:** look and techniques only; no GT assets, tracks, names, brands or UI (the director's screenshots contain real brands and GT logos; none are used).
- **Next (Proposal):** scenery in the same spirit (dense textured forest walls, banner walls, brighter road texture), then rollout to the races after approval.
- **Consequences:** cheaper than the PS1 render (about 60–75k triangles, 730–950 fps on the benchmark). Gameplay unchanged.


## D-062 — HD console look everywhere, by default (director approval)
- **Date:** 2026-12-28 · **Decided by:** Director (after driving the benchmark: "a really nice improvement, especially with the CRT shaders. Can you apply this new look to everything as default?… apply it everywhere since it looked amazing"; "there's a lot of textures popping in which I don't like"; "take special care of the Tokyo track since the extreme usage of lights might have a weird effect that looks like camera flashes"). Details are Claude's **Proposals**.
- **Rollout:** every race, test drive and the menu car preview use the HD console look (D-061) by default; the visual benchmark still compares all looks. The picture presets and the CRT setting are unchanged (CRT stays a player setting, off by default per D-057, unless the director decides otherwise).
- **Pop-in fixed:** trees no longer swap from 3D models to flat cards at 150 m (the swap was the visible pop-in); in the HD look every tree is a 3D model at any distance (benchmark: 640–990 fps on the tracks checked).
- **Night tracks:** scenery still takes the car headlights and other local lights (flashes, hazard lamps) on top of the period lighting, so night roads stay lit.
- **Neon Boulevard (the Tokyo-style track) and other night tracks:** the video screens' random white flashes are removed; marquee bulbs pulse softly instead of hard blinking; lamp flares fade out when the camera passes under them, grow less with distance and fade far away — the sources of the "camera flash" effect.
- **Consequences:** the iteration 2 / v0.1 looks are no longer reachable in races (benchmark only). Cars on night tracks no longer show the per-lamp glints of D-040 in their paint (the HD car reflects the sky); to revisit if missed.

## D-063 — Earlier work approved; CRT on by default; GT monogram on the Tribute badge; career conditions (director)
- **Date:** 2026-12-28 · **Decided by:** Director ("Earlier work is done and tested"; "CRT effect by default"; "GT Logo on the Tribute badge"; "Weather, time of day and hazards outside quick races -> Yes"; "I'll leave the specifics to your discretion"). Details are Claude's **Proposals**.
- **Approval:** everything built and play-tested up to D-062 is marked Completed in the task tracker (damage, wonky cars, weather/hazards/time of day, new menus, new and Tribute tracks, story season two, director feedback items, the HD look). Still open: the car pass (D-058), gamepad tested on real hardware, the director's reference pictures, open decisions.
- **CRT:** on by default (reverses the "off by default" part of D-057). Existing players get it on once (new settings key); it can still be switched off in Settings.
- **Tribute badge:** shows a slanted "GT" monogram (blue G, red T, drawn with the game's own font) with "TRIBUTE" on a dark plate. **Director exception to the IP rule** (resolves D-OPEN-22 with option (c), limited to this badge): it is a drawn monogram, not Gran Turismo's logo artwork, but the letters still point at the brand. **Must be reviewed before any public or commercial release** (trademark risk; see D-OPEN-13). Nothing else uses GT names or branding.
- **Career conditions:** free career races (outside missions and story events, which keep their fixed conditions from D-051) now roll their weather, time of day and hazards when the career screen opens. Night tracks stay at night; tracks that are always rainy stay wet; snow only in the mountains, sandstorms only in rocky deserts. The roll is shown on the career screen before the race, with the extra prize. Harder conditions pay more: rain +15%, storm +30%, snow or sandstorm +25%, dusk +5%, night +10%, hazards +20% (added up). A new roll comes after each race. Completes D-OPEN-21 for careers.
- **Consequences:** CLAUDE.md's IP section keeps its general rule; this exception is recorded here.

## D-064 — Controller support and split-screen co-op on quick races (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("Add controller support and split screen co-op multiplayer on quick races"). Details are Claude's **Proposals**. Resolves D-OPEN-03 (keyboard + gamepad) and D-OPEN-09 (local split screen; no online).
- **Controller:** every menu and the game work with a gamepad (Xbox-style layout: right trigger throttle, left trigger brake, left stick steering, A handbrake, bumpers change gear, Y camera, X wonky ability, Start pause, B back in menus). Rumble on impacts and off road, with a Settings switch; Settings → Controls also has a stick steering response (Linear, Smooth, Precise) and shows the pad layout. A notice appears when a controller is plugged in or out.
- **Split screen:** Quick Race → Players "2 (split screen)". Screen split top/bottom, each player with their own camera, HUD and race position, AI cars as usual. Player 2 drives the same car as Player 1, painted yellow so the two are easy to tell apart. The race ends when both humans finish. Only quick races (careers, missions and story stay single player).
- **Who controls what:** with two pads, Player 1 has keyboard + pad 1 and Player 2 has pad 2; with one pad, Player 1 the keyboard and Player 2 the pad; with no pads, the two share the keyboard (Player 2 on the arrows and number pad).
- **Not done yet:** Player 2 choosing their own car; split screen on real gamepads is untested here (no controller attached), the logic is covered by automated tests.

## D-065 — Scenery pass for the HD look
- **Date:** 2026-12-28 · **Decided by:** Director ("Do the rest of the car's pass and scenery pass"); textures and values are Claude's **Proposals**.
- **What changed:** the HD look gets new higher-resolution road (lighter asphalt with lengthwise wear streaks), leaf and tree-line textures; the road is slightly brighter so it reads better against the grass. Performance unchanged (about 700–800 fps on the benchmark tracks).

## D-066 — Performance rating, championships and reverse layouts (from the scope, Claude's choice)
- **Date:** 2026-12-28 · **Decided by:** Claude under the director's delegation ("Add more features as well from our scope and refine our work… leave the specifics to your discretion"). All **Proposals**, revisitable.
- **Performance rating (PR):** each car shows a single number from power-to-weight, drive layout and drag, shown in the shop and garage. Quick-race opponents are picked mostly from cars within about 22% of the player's PR, so fields are closer.
- **Championship:** Quick Race → Series "Championship (4 rounds)": the chosen track plus three more of the same mode, points 10-8-6-5-4-3-2-1, standings after every round, a champion at the end. No prize money (quick races).
- **Reverse:** Quick Race → Direction "Reverse" drives any track the other way (same start line, pit and tunnels mirrored).
- **Not chosen:** licence tests and parts upgrades (bigger, need director design input, D-OPEN-05).

## D-067 — Cleaner race screen (director approval)
- **Date:** 2026-12-28 · **Decided by:** Director (felt the game looked worse than the renders; a side-by-side showed the same picture, with the on-screen text and driving line making the difference; approved the clean-up). Details are Claude's **Proposals**.
- **Controls list:** shown only for 8 seconds at the start of the first drive of each session, then fades; H brings it back at any time.
- **Car and mode line (top left):** smaller, fades out after 5 seconds and comes back for a moment when the camera, gearbox or mode changes. Lap and position info moves up.
- **Driving line:** off by default (supersedes the "on by default" part of D-026); Settings switch unchanged. Existing players get it off once (new settings key).

## D-068 — Quick Race in steps, licence tests, controller remapping, player 2's car and keyboard, braking guide (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("Work on Licence tests, button remapping for controllers, letting Player 2 choose their own car, an on-track braking guide… make the quick race user journey better and 3 phased: 1 -> Race… then click next; 2 -> Car… then click Race or Go… This is where you can add a second player"; "I want a second player to be able to play on the same keyboard as well using the arrow keys instead of WASD"; "rewrite the history related with the PS1 visuals article"). Details are Claude's **Proposals**.
- **Quick Race in three steps:** 1 RACE (track list, map and facts, and every race setting as a compact "‹ value ›" selector: mode, event, opponents, laps, difficulty, series, time of day, weather, hazards, direction) → NEXT → 2 CAR (players, who is choosing, player 2's controls, car list with showroom) → RACE! → 3 the race. Back (or Esc/B) steps back; Q/E or LB/RB move between steps. Leaving a race returns to step 2. Careers keep their tabbed screen (garage, shop, missions, licences).
- **Player 2:** picks their own car on step 2 ("Choosing for: Player 1 / Player 2"); the same car as player 1 is the yellow copy, another car keeps its own colours. "Player 2 uses": Auto (a controller if one is plugged in, else the keyboard), Keyboard (arrows) or Controller (falls back to the keyboard without one). On a shared keyboard player 1 drives with WASD (and the other main keys) and player 2 with the arrow keys, / handbrake, ; and . gears, L camera, K ability, Backspace reset (numpad keys also work). No numpad needed (laptops).
- **Controller remapping:** Settings → Controls has a controller column next to the keys: pick a control, press a button, trigger or stick direction. Taking an input another control uses swaps the two; Start (pause), Back (mode) and L3 (auto/manual) stay fixed; Reset to defaults restores keys and buttons. Saved with the settings; used by split screen too.
- **Licence tests:** a new Licences screen in both careers: C, B and A licences, three tests each (braking into a box, single corners, sectors, a nearly full lap), in lent cars (Hondo Civvy, Toyoda Celibra, Nissun Skyrider) on Hillcrest, Pine Ridge, Corkscrew Hills, Alpine Pass and Velocity Speedway. A 3-2-1 hold, then the run; leaving the road (three wheels off) or hitting a wall fails it; Enter tries again. Medals by time (targets from the AI's runs: gold +2%, silver +10%, bronze +20%), paying $300 / $700 / $1,500; bronze or better in all three tests earns the licence and a bonus ($3,000 / $6,000 / $12,000). **Licences do not lock any races yet** — see D-OPEN-24.
- **Braking guide:** Settings → "Braking guide: On/Off" (off by default). Before every corner that needs real braking (more than about 30 km/h of speed to lose for the player's car), chevrons are painted on the racing line: two yellow ones 40 m and 20 m before, a red one where braking starts. Worked out from the car's grip and power (both modes), like the AI's speed plan.
- **Git history:** the third-party article copy (docs/PSX_Visuals.md) was removed from the repository's history (commits after b225eca rewritten, force-pushed with the director's authorization) and is ignored from now on; the director's local copy is untouched.

## D-069 — Car flaws fixed and six new cars (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("Fix the car flaws… make more tracks and cars based on the priorities we set up before"). Fixes, names, specs and prices are Claude's **Proposals**.
- **Fixes:** the pale smear at the wheel arches had two causes: the inside walls of the arch openings were painted with the front/rear drawings (now wheel-well black, all lofted cars), and livery 5's diagonal slash sat on the front fender (now across the doors). Celibra: slim slatted intake instead of the black oval. Elisa: lower, rounder nose and fenders, pinched waist, lamps on the fenders. Familio: longer roof, more upright hatch. Stingrey: taller rear glasshouse with wrap-round rear glass. Front and rear screens on all lofted cars no longer show black zigzags. 22 car paint sheets repainted.
- **Six new cars (mid-90s roster, parody makers per D-013):** Hondo NXR (mid-engine, 279 hp, $38,000), Mitsubashi Gusto VR-4 (4WD, 281 hp, $28,000), Toyoda Mister GT (mid-engine, 244 hp, $19,000), TVX Gryphon 500 (rear-drive, 340 hp, $46,000), Ashton Marvin DV7 (rear-drive, 333 hp, $52,000), Toyoda Chazer Tourer (rear-drive, 281 hp, $17,500). Two new parody makers: TVX and Ashton Marvin. Handling copied from tested cars; all 28 cars lap Hillcrest cleanly with the AI in both modes.
- **Open points:** the Gryphon may be cheap for its pace; the Elisa's front view is still broad; the Elisa stays rear-drive in its specs.

## D-070 — Five new tracks (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("make more tracks… based on the priorities we set up before"). Names, layouts and missions are Claude's **Proposals**; all layouts are original (no GT circuit copied).
- **Tracks:** Glowstone Caverns (Arcade, 3.4 km, lamplit caverns and limestone towers); Rustline Junction (Realistic, 3.5 km, derelict rail yard, engine shed, stone viaduct over the road); Sandpiper Bay (Arcade, 3.1 km, beach resort with boardwalk, huts, dunes, hotels); Cape Estuary Speedway (Tribute, Realistic, 5.3 km, white arch bridge over a river mouth, two tunnels); Metro Skyway (Tribute, any mode, 5.0 km, night elevated expressway with gantry signs). 31 tracks in all; each also drives reversed.
- **Missions:** one per track (two time attacks, three races), targets from the AI's laps like "First Steps".
- **Open points:** the ground below the Metro Skyway reads almost black at night; Cape Estuary's beach patches have straight edges; on reversed Rustline the rail yard sits on a different stretch. (Both visual points fixed in D-073.)

## D-071 — Car upgrades, paint finishes, decals and a Garage (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("Add car upgrades, decals and finishes for the paint… your decisions seem fine"). Parts, prices and looks are Claude's **Proposals**. Resolves the "upgrades/tuning parts" half of D-OPEN-05.
- **Garage** (career screen, and "Paint & Decals" on Quick Race step 2): tabs PARTS, JOKES, PAINT, DECALS, EXTRAS in a career; PAINT, DECALS, EXTRAS in Quick Race (free there, saved per car).
- **Parts (career only, bought per car, priced as a share of the car's price):** Engine Stage 1–3 (+8 / +17 / +30% power), Weight reduction 1–3 (−5 / −10 / −15%), Sports / Racing tyres (+6 / +12% grip), Sports / Racing suspension (stiffer, less roll, lower), Sports / Racing brakes (+12 / +25%). Parts raise the car's PR. Missions and licence tests always use stock cars; career rivals are still matched on the stock car (so upgrades make races easier — revisit if too easy).
- **Paint:** 16 colours ($400). Finishes: Gloss (free), Matte, Metallic (fine sparkle), Pearl, Chrome ($200–$4,000). **Decals:** stripes, number roundel, stripes + number, side band, flames, chequered roof, colour choice and race number ($300).
- **Consequences:** the car shader gained finishes and decals drawn in the car's own space (no new textures). All looks are saved with the career.

## D-072 — Joke parts and loot crates (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("Add really bad upgrades (debuffs)… like square tires that increase the amount of money you get when winning a race. Create a loot box system… similar to rocket league. You gain loot boxes by playing the story mode or randomly after finishing a quick race with higher chances on better placement on the podium"). Items, odds and bonuses are Claude's **Proposals**.
- **Joke parts (career, JOKES tab):** Square Tyres (bumpy, less grip, +60% prize money), Lawnmower Engine (−45% power, +50%), Grand Piano in the boot (+350 kg, +30%), Soap Brakes (−60% braking, +35%), Shopping-trolley Steering (wobbly, +40%), Parachute (double drag, +30%). $150–$300 each, removed for free; bonuses stack and are shown after the race.
- **Crates:** never sold for money (no real or in-game purchase). **Tour Crate** (better odds) the first time a story goal is met, and a 25% chance on story replays (once per run). **Street Crate** after a Quick Race, by finishing place: 1st 60%, 2nd 40%, 3rd 25%, otherwise 8%; each human player rolls. Career races give none.
- **Contents (38 cosmetic items, 5 rarities Common → Legendary, no duplicates):** 9 decals (pinstripes, polka, camo, chequered flanks, lightning, tiger, sunburst, pixel storm, galaxy), 4 finishes (candy, carbon, holographic, gold), 8 roof toppers, 7 trails, 5 underglows, 5 wheel colours. A Crates screen on the title shows the count and collection; opening shakes the crate and reveals the item in its rarity colour.
- **Consequences:** inventory saved with the save file; cosmetic only — crates never affect speed.

## D-073 — Sixteen more Tribute tracks, dirt roads, Skyway and Cape fixes (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("Copy more GT tracks…"; "more tracks from GT1 and later iterations… popular on that specific game"). **Conflict noted:** the IP rule forbids copying GT track layouts, so per D-035 each famous GT-original location becomes a Tribute with an **original layout and original name** that only borrows its mood. Names, layouts and missions are Claude's **Proposals**.
- **Tracks (mood source in brackets):** Grauhorn Village (alpine village), Dockside Nocturne (night city harbour), Poggio Dorato (Italian orchard hills), Cascade Ridge (forest mountain with waterfall), Montevento (Italian hilltop town), Highfield Speedring (fast banked ring), Alpweide (Swiss mountain road), Darkpine Gorge (deep forest), Ambermoor Ring (autumn circuit), Westmark Proving Ground (high-speed test course), Crimson Gulch Speedway (red-rock canyon), Motu Ridge Trail (tropical dirt rally), Kasumi Avenue (eastern capital by day), Jade Harbour (harbour city at night), Costa Limonara (cliff coast road), Avenida Castellar (European capital). One mission each.
- **Dirt roads:** a track can now have a loose road surface (Motu Ridge): less grip, more rolling drag, no white lines; the AI drives to the lower grip.
- **Fixes:** Metro Skyway has a lit city on the ground below; Cape Estuary's beach is a curved natural shoreline.
- **Open points:** Kasumi's daytime towers show lit windows; Montevento's road is pale; some Costa Limonara houses sit slightly off the slope.

## D-074 — Twenty-six more cars from the classic roster, body rework, electric cars (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("Copy more… cars"; "Add the remaining GT1 cars too"). Names (parody makers per D-013), specs and prices are Claude's **Proposals**.
- **Cars:** Hondo Integro R, Mazdo Eunice Roadster, Mitsubashi Forto GP, Nissun 108SX, Subaro Legato RS, TVX Cerberon 4.2, Toyoda Soaro GT-T; Hondo Accolade SiR, Hondo Del Sole SiR, Hondo QR-X SiR, Mazdo Kosmo 20B, Mazdo Lantern Type-R, Mazdo Savanah FC, Mitsubashi Gallant VR-4, Mitsubashi Mirago Asti RX, Nissun Primo 2.0Te, Nissun Pulsor GTi-R, Nissun Skyrider 32R, Nissun Sylva 13K, Subaro Alcyon SVR, Toyoda Levyn BZ, Toyoda Exivo 200GT, Toyoda Marque II Tourer, Toyoda Starlite Glance V, Toyoda Supremo 70R, Chevrolay Stingrey '67. 54 cars in all; every car laps cleanly with the AI in both modes.
- **Prices adjusted:** TVX Gryphon $58,000, Hondo NXR $30,000, Mitsubashi Gusto $20,000, Ashton DV7 $24,000. Lotos Elisa nose reworked.
- **Body rework:** the 19 later cars were first built on one shared coupe shape; rebuilt so sedans, hatches, the targa, the glass-tailed hatch, the long-bonnet coupe and the '67 fastback each read differently from the side.
- **Electric cars:** a car can be electric: it sounds like a rising motor whine instead of an engine.

## D-075 — Seven real circuits under descriptive names (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("more tracks from GT1 and later iterations… popular on that specific game and that you have enough information to recreate it"). Real circuits may be reproduced under descriptive names (D-014); names, missions and scenery are Claude's **Proposals**.
- **Circuits (real circuit in brackets):** Ise Bay Figure Eight (Suzuka, with the crossover bridge), Kanto Club Circuit (Tsukuba), Snowcap Peak Speedway (Fuji, volcano on the horizon), Eifel Mountain Ring (Nürburgring Nordschleife, 20.7 km), Riviera Harbour Circuit (Monaco: tunnel, harbour, casino square), Tablelands Mountain Circuit (Mount Panorama), Kentish Downs Circuit (Brands Hatch GP). One mission each. 54 tracks in all.
- **Accuracy:** outlines from OpenStreetMap and heights from public elevation data; our lines stay within about 2 m of the real ones (Monaco's hairpin widened, up to 6 m). Monaco's climb is halved (about 22 m instead of 44 m) so the stacked streets fit.
- **No real names or branding:** circuit names, sponsor boards and landmarks are made up.
- **Open points:** the figure eight and the 20 km ring don't fit two automatic track checks (a road crossing itself; length and lap-time limits), so they are checked by a separate lap run; the long ring takes about half a minute to load.

## D-076 — Film and cartoon cars as close low-poly versions; parody brands stay close (director)
- **Date:** 2026-12-28 · **Decided by:** Director ("No stand ins. I want basically a copy of them but in low poly"; "CTC Correios is nice leave it as is. They should all be very close to the original").
- **Context:** Claude flagged that the Batmobile, Ecto-1, KITT, Lightning McQueen, Tow Mater, the gadget DB5 and the Interceptor are protected film/TV/cartoon character designs, and proposed original stand-ins. The director declined the stand-ins.
- **Decision:** these cars are built as very close low-poly versions (shape, colours, signature details), with parody names close to the originals and emblems drawn from our own simple shapes. Also added under "etc.": the time-machine DeLorean and the number-53 Beetle. Movie paint schemes (Bullitt green, Bandit black-and-gold with bonnet bird, the T-bird road-trip turquoise) are applied to the matching cars. Parody brands in general (cars, banners) should stay very close to their originals (confirms D-013, D-037; "CTC Correios" kept).
- **Each car unique (director: "try to make each of these cars unique"; Bumblebee added):** every film car has its own body, handling character and a signature effect: KITT's sweeping red scanner and a talking car computer (with a turbo-boost jump), Ecto-Uno's flashing light bar and siren, the time machine's sparks, flash, boom and fire trails at 88 mph, the Batmobile's afterburner (rocket boost), the Interceptor's supercharger whine, Bumblebee's radio-dial chatter, own horns for the No. 95 racer, the tow truck and the No. 53 Beetle, and the agent DB5's smoke screen. Effects and horns are synthesised in the game (no audio files to license).
- **KITT's voice (Claude's choice):** 21 original lines (start, turbo, crash, speed, off-road, spin, reset, finish, idle remarks) spoken by the computer's built-in synthetic voice and processed to sound like a calm in-car computer. It does not imitate the actor's voice or quote the series; heard by the player only.
- **Consequences / risk:** these are recognisable copies of characters owned by film studios. Acceptable for a private project; **before any public or commercial release** they must be reviewed, licensed or removed (together with the D-063 monogram and D-075 circuits; see D-OPEN-13).

## D-077 — Thirty-four more cars: candidates, iconic, off-road, electric and film cars (director request)
- **Date:** 2026-12-28 · **Decided by:** Director ("Add the Demio with a bit more power as well as cars not from GT1 from the list of likely candidates. Also add iconic cars… Add Jeeps, Range rovers and UMM as well as Tesla Model S and cybertruck"; film cars per D-076). Names (parody makers per D-013/D-076), specs and prices are Claude's **Proposals**.
- **Candidates:** Mazdo Demia GT (+17% power), Toyoda Aristoc V300, Mazdo Presto V6, Mitsubashi Legnam VR-4.
- **Iconic:** DeLoreon DM-82, Folksvagen Beedle 1303, Jagwire Series E 4.2, Fjord Mustanger '68 Fastback (red), Ashton Marvin DV5, BMV Dreier 325i, Fjord Falkon GT Coupe, Pontiax Fyrebird T/A '77 (black and gold, bonnet bird), Dodgy Charjer RT '70, Ferraro 250 Californio, Fjord GT-41, Fjord Thunderburd '66 (cream). The MX-5 and the '94 Supra were already in (Mazdo Eunice Roadster, Toyoda Supremo).
- **Off-road:** Jeap Wrangle 4.0, Jeap Cherroky 4.0, Rovar Ranger 3.9, UMN Altar II (tall, long-travel, all-wheel drive). **Electric:** Teslo Model Ess, Teslo Cyburtruck (brushed steel).
- **Film cars (D-076):** Batmobeel '89, Ecto-Uno, Nite Ryder K.I.T.T., Ashton DV5 Agent, Fjord Mustanger '68 Pursuit, Fjord Falkon Interceptor, Lightnin' McKween, Tow Matter, Fjord Thunderburd '66 Road Trip, DeLoreon DM-82 Time Racer, Folks Beedle 53, Bumbelbi Camarro. Each has its own body, handling character and signature (D-076).
- **Racing numbers:** a car can carry its own number (McKween 95, Beedle 53), drawn by the paint on both doors so it reads correctly on each side.
- **Consequences:** 88 cars. Slow cars (Beetles, Jeeps, Range Rover, UMM, DeLorean, Tow Matter) only need 95 km/h in the roster check. McKween and GT-41 are the dearest normal cars ($70,000). The Batmobeel's rocket and KITT's turbo jump work in normal races and the AI does not use them — balance to review. Limits of the body system: Batmobeel fins, Ecto-Uno's roof equipment and Tow Matter's hook are partly painted; the DB5 and Beetle are close but not exact.

## D-078 — Original names on Tribute tracks and real circuits; play-test fixes (director)
- **Date:** 2026-12-28 · **Decided by:** Director ("Add to each homage track the original name where it was inspired from near the GT logo"; after Claude explained the conflict with "no other GT branding": "yes, show both names on all of them").
- **Decision:** every Tribute track (23) shows "after <original>" above the GT badge and in its facts line (e.g. Montevento — after Città di Aria; Darkpine Gorge — after Deep Forest Raceway); every real-circuit track (10) shows a REAL CIRCUIT plate with the circuit's real name (e.g. Riviera Harbour Circuit — Circuit de Monaco). Our own track names stay. Extends the D-063 exception.
- **Play-test fixes (same session):** the pause menu no longer runs off the screen (settings scroll); long track descriptions scroll in their own box; Tow Matter gets a modelled tow boom with a chain and hook that swing with the car; McKween, the Beetles and the DeLoreans are being reshaped.
- **Consequences / risk:** the original course names are Gran Turismo's and the circuit names their owners'. Fine for a private project; **review before any public or commercial release** (with D-063, D-075, D-076; D-OPEN-13).

## D-079 — Project IP rule removed (director)
- **Date:** 2026-12-29 · **Decided by:** Director ("What is the IP rule you are mentioning? That shouldn't exist. Errase it").
- **Decision:** the "Intellectual property" section of CLAUDE.md (from the original brief: no copying of Gran Turismo's name, branding, assets, music, track layouts or UI; no real maker names without a documented decision) is removed. The director decides homages case by case; earlier decisions (D-013 parody makers, D-063, D-076, D-078) stand. The original brief in prompt.txt is kept unedited as history.
- **Superseded:** the IP restriction in CLAUDE.md (2026-12-25 to 2026-12-29) and the "original layout" requirement of D-035/D-053/D-073 as a project rule.
- **Claude's own limit (not a project rule):** Claude does not recreate another game's levels corner for corner, so Tribute tracks stay homages (setting, mood, signature features, original layout) rather than copies of GT's fictional courses. Real circuits are unaffected.

## D-080 — Fifteen more Tribute tracks, seven more real circuits, twenty-nine more cars (director request)
- **Date:** 2026-12-29 · **Decided by:** Director ("add more tracks from GT and more cars"). Choices, names, specs and prices are Claude's **Proposals**.
- **Tribute tracks (after):** Blackbark Hollow (Smokey Mountain), Gletscherpass (Swiss Alps), Boulevard Lumière (Opera Paris), Riverlight Central (Seoul Central), Vermilion Rim (Grand Canyon), Mont Givre (Chamonix; new snow road surface), Colle dei Cipressi (Toscana), Aozora Expressway (Tokyo Expressway), Sodium Loop (Clubman Stage Route 5), Kamena Bay (Dragon Trail), Momiji Hills (Kyoto Driving Park), Azure Point Speedway (Blue Moon Bay), Lago Serena (Lago Maggiore), Rebstock Village (Alsace), Capo Mirto (Sardegna Road Track). Pikes Peak and Goodwood left out (point-to-point; the game races loops).
- **Real circuits:** Sarthe Endurance Circuit (Le Mans, 13.6 km), Northants Airfield Circuit (Silverstone), Paulista Bowl Circuit (Interlagos), Atlantic Speedway Road Course (Daytona; banking 24°), Finger Lakes Circuit (Watkins Glen), Mojave Willow Raceway (Willow Springs), Styrian Alpine Ring (Red Bull Ring). From OpenStreetMap and elevation data, within about 2 m.
- **Cars (117 in all):** Skyrider 2000GT-R '71, Datsoon 240Zed, Toyoda 2000-GT, Hondo S2K, Nissun Sylva S15, Hondo Civvy Type-RR, Mitsubashi Lancet Evo VI TMA, Subaro Impressor 22B, Toyoda Celico GT-Fore, Nissun GT-RR R35, Toyoda Supremo A90; Lanchia Delto Integrala, Lanchia Strato, Audy Quatro S1, Peugeut 205 T16, Fjord Escord RS Cosworthy, Mino Cupper S, Fiad Cinquino, Folks Golfo GTI; Lamborgino Countash, Ferraro F-40, Ferraro Testarosso, Porsha 930 Turbo, McLaran F-One, Jagwire XJ-220; race cars Mazdo 787R, Toyoda GT-Uno, Nissun R390 GT1, Mercedez CLK-GTR. Rally cars in their famous colours without sponsor names.
- **Consequences:** 69 tracks (88 with reversed layouts counted once each), 117 cars. The performance-rating check now allows up to 2000 (race cars 1273–1730, above every road car). 14 cars sit at the $70,000 price cap — balancing open. Le Mans, like the Nordschleife, is checked outside the standard track test (length).

## D-081 — Tribute layouts reworked toward their originals (director request)
- **Date:** 2026-12-29 · **Decided by:** Director ("Tribute tracks should also match the layout of the original GT tracks… keep the mood and setting"; agreed approach "rework them that way"). Each new layout is Claude's **Proposal**.
- **Decision:** all 38 Tribute tracks get a new road that plays the original's signature moments (famous straights, hairpins, tunnels, bridges, banking) in lap order, at a similar length and rhythm. Designed from memory of each course, not traced corner for corner. Names, settings, scenery and moods are kept; tunnels, bridges, rivers and shorelines moved to the new signature spots.
- **Consequences:** most laps change length (e.g. Test Course 5.5 → 7.8 km; Special Stage Route 5 4.95 → 3.8 km; Deep Forest 4.45 → 3.6 km; Tokyo R246 3.1 → 4.2 km). Race missions keep laps and rivals; 14 time-attack targets reset to 1.09 / 1.03 / 0.98 × the new flying lap. Metro Skyway gained a covered section. Director 2026-12-29: stretch Test Course to ~10 km and add landmark buildings to Rome (amphitheatre, monument), New York (plaza) and Mid-Field (grandstand, race-control tower, lakeside lookout tower and pier) — built; Test Course 10.0 km, time-attack targets 144.9/137.0/130.3 s. Open: several originals are longer than their tributes.

## D-082 — Real roads for the GT location tracks; exact Monza, Spa, Laguna Seca; director's Mid-Field layout
- **Date:** 2026-12-29 · **Decided by:** Director.
- **Context:** the director asked for the exact (top-view) layouts of the Gran Turismo courses. Claude declined to copy the layouts of GT's own fictional courses (Claude's own limit, not a project rule; D-079 stands) and offered the options below, which the director accepted.
- **Decision:**
  1. Lakeshore GP (Mid-Field tribute) is rebuilt to the layout the director supplied (11 corners, crossover bridge, pit lane beside the main straight).
  2. Corkscrew Hills (Laguna Seca), Royal Parkland (Monza) and Ardennes Forest (Spa) are rebuilt from map and elevation data to match the real circuits, like the other real circuits.
  3. The ~15 Tribute tracks set in real places (Seattle, Rome, New York, Tokyo R246, Hong Kong, Opera Paris, Madrid, Seoul, Amalfi, Chamonix, Matterhorn, Lago Maggiore, Alsace, Toscana, Grand Canyon) are rebuilt on the real streets and roads of those places from map data. Routes through the famous spots are Claude's **Proposal**; names, scenery and moods are kept.
  4. The fictional courses (Trial Mountain, Deep Forest, Grand Valley, High Speed Ring and others) keep their D-081 layouts and are tuned from the director's notes.
- **Consequences:** lap lengths, landmarks and time-attack targets change again on the rebuilt tracks.

## D-083 — Director's own layouts for the fictional Tribute courses
- **Date:** 2026-12-29 · **Decided by:** Director.
- **Decision:** 16 fictional-course Tributes are rebuilt to layouts the director designed (references/Track layouts/, inspired by the "journey" of each original): Trial Mountain, Deep Forest, Grand Valley, High Speed Ring, Autumn Ring, Special Stage Route 5 and 11, Test Course, Apricot Hill, Red Rock Valley, Città di Aria, Blue Moon Bay, Sardegna, Dragon Trail, Kyoto Driving Park, Smokey Mountain. Mid-Field likewise (D-082). Clubman Stage Route 5 (Sodium Loop) keeps its D-081 layout (the drawing sent was a duplicate of Special Stage Route 5; director: ignore). Special Stage Route 11: director lets Claude choose the most natural loop through its junctions. Tokyo Expressway: director approved raising the lap-length limit so it can follow the real ~14.8 km C1 loop. Names, scenery and moods kept.
- **Consequences:** supersedes the D-081 layouts (and the 10 km Test Course) for these tracks; landmarks and time-attack targets re-placed and re-timed.

## Open decisions


Decisions that need the director. Claude will not invent answers; working assumptions are labelled.

| ID | Question | Why it matters | Working assumption |
|---|---|---|---|
| D-OPEN-01 | ~~Game engine~~ | — | Resolved by D-003 (revisitable) |
| D-OPEN-02 | Target platforms (Windows only? Linux/macOS? consoles? web?) | Controls, performance budget, builds | Windows PC first |
| D-OPEN-03 | ~~Input devices~~ | — | Resolved by D-064 (keyboard + gamepad; wheels not planned) |
| D-OPEN-04 | ~~Car makers: real or fictional?~~ | — | Resolved by D-013 (fictional, parody names) |
| D-OPEN-05 | ~~Progression~~ — resolved by D-009, D-030, D-068 (licence tests) and D-071 (upgrade parts) | — | Resolved (director accepted Claude's proposals, 2026-12-28; play-test pending) |
| D-OPEN-06 | ~~Content targets~~ | — | Resolved by D-051 (as many as manageable) |
| D-OPEN-07 | ~~Track authoring approach~~ | — | Resolved by D-011 |
| D-OPEN-08 | ~~Visual fidelity~~ | — | Resolved by D-051 (faithful PS1 picture, on by default, switchable) |
| D-OPEN-09 | ~~Multiplayer~~ | — | Resolved by D-064 (2-player split screen in quick races; no online) |
| D-OPEN-10 | ~~Damage model~~ | — | Resolved by D-009 (HP, detachable parts, handling penalty) |
| D-OPEN-11 | Arcade extras: boost/nitro, car combat? (rubber banding resolved by D-034) | Arcade identity | None |
| D-OPEN-12 | Who creates 3D art/audio (Claude procedural, asset packs, artist)? | Visual quality; textured cars need painted textures | Procedural placeholders |
| D-OPEN-13 | Distribution/commercial intent (personal, free release, commercial)? | Licensing — especially for real circuits and pop-culture-inspired tracks | None |
| D-OPEN-14 | ~~Music direction~~ | — | Resolved by D-022 (the director composes the music) |
| D-OPEN-15 | ~~How close may real/game/pop-culture tracks be?~~ | — | Resolved by D-014 (homage tracks + real circuits) |
| D-OPEN-16 | ~~Damage rules per mode, On/Off, repairs~~ | — | Resolved by D-050 (D-044 rules confirmed) |
| D-OPEN-17 | ~~Story mode design~~ | — | Resolved by D-033 (world tour chapters, light narrative with a rival, separate save) |
| D-OPEN-21 | ~~Weather, time of day and hazards outside quick races~~ | — | Resolved by D-051 (missions, story) and D-063 (free career races) |
| D-OPEN-18 | ~~Where wonky cars can be used?~~ | — | Resolved by D-050 (Arcade only) |
| D-OPEN-20 | GT homage tracks and cars: the director asked to copy GT tracks (Mid-Field, Seattle, Matterhorn, SSR11, Apricot Hill, Trial Mountain, El Capitan, Citta di Aria, Grand Valley, Rome, High Speed Ring, Eiger, New York) and GT car models/textures, which the IP rule forbids. Options: (a) original tracks in the same kinds of settings and moods (e.g. a city-at-dusk circuit, a forested mountain circuit with tunnels, a European old-town street course, a fast banked oval-ish speedway, a night city expressway, a lakeside resort circuit); (b) more real-world circuits under D-014; (c) change the IP rule (not recommended) | Track list for M13; legal exposure | Resolved by D-035: (a) + (b) |
| D-OPEN-22 | ~~GT logo on the Tribute badge~~ | — | Resolved by D-063 (director exception: GT monogram on the badge; review before any release) |
| D-OPEN-23 | ~~Make Classic TV (or PlayStation) the default picture?~~ | — | Moot after D-061 (HD look at full resolution is the direction); Enhanced stays the default |
| D-OPEN-24 | Should licences lock career races (e.g. some tracks or prize races need the B or A licence), as in classic racers? | Career progression; licences are optional rewards until decided | Optional (D-068) |
| D-OPEN-19 | Economy: car prices and reward amounts — partly resolved by D-030 (race prizes by position, time-trial best-lap bonus) | Balance of shop/missions/story | First prices in M8 (Proposal); balancing deferred by the director (D-031) |
