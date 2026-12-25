# Decisions

_Last updated: 2026-12-24 (scope additions)_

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
- **Consequences:** it is a tester, not a racer — lap times are conservative.

---

## Open decisions

Decisions that need the director. Claude will not invent answers; working assumptions are labelled.

| ID | Question | Why it matters | Working assumption |
|---|---|---|---|
| D-OPEN-01 | ~~Game engine~~ | — | Resolved by D-003 (revisitable) |
| D-OPEN-02 | Target platforms (Windows only? Linux/macOS? consoles? web?) | Controls, performance budget, builds | Windows PC first |
| D-OPEN-03 | Input devices: keyboard, gamepad, steering wheel? | Handling tuning, UI navigation | Keyboard + gamepad |
| D-OPEN-04 | Car makers in the shop: real licensed brands or fictional makers? | Legal risk, art workload; the shop browses "by maker" (D-009) | Fictional makers evoking real-world styles |
| D-OPEN-05 | ~~Progression~~ — partly resolved by D-009 (currency, shop, missions, story). Still open: upgrades/tuning parts? licence tests? shared or separate progress per mode? | Defines M7–M10 | Shared progress, one currency |
| D-OPEN-06 | Content targets (number of cars, tracks, missions, story races) | Scope, schedule | None |
| D-OPEN-07 | ~~Track authoring approach~~ | — | Resolved by D-011 |
| D-OPEN-08 | Visual fidelity — partly resolved by D-009 (textured low-poly cars, PS1-GT spirit). Still open: faithful PS1 rendering effects (low resolution, texture wobble, dithering) vs modern lighting? | Shaders, post-processing | Textured low-poly with optional retro filter |
| D-OPEN-09 | Multiplayer (split-screen, online, none)? | Architecture impact if added late | None (not planned) |
| D-OPEN-10 | ~~Damage model~~ | — | Resolved by D-009 (HP, detachable parts, handling penalty) |
| D-OPEN-11 | Arcade extras: boost/nitro, car combat, AI rubber-banding? | Arcade identity | None |
| D-OPEN-12 | Who creates 3D art/audio (Claude procedural, asset packs, artist)? | Visual quality; textured cars need painted textures | Procedural placeholders |
| D-OPEN-13 | Distribution/commercial intent (personal, free release, commercial)? | Licensing — especially for real circuits and pop-culture-inspired tracks | None |
| D-OPEN-14 | Music direction | Audio identity | None |
| D-OPEN-15 | Tracks "from real circuits, other video games or pop culture": how close may they be? | Copyright/trademark risk. Real circuit layouts can usually be approximated but names are trademarks; another game's tracks and pop-culture properties are protected | Original tracks that *pay homage* (themes, spirit) under our own names; no copies of other games' tracks, names or assets |
| D-OPEN-16 | Damage in each mode: same in Realistic and Arcade? Can it be switched off? Repairs cost money? | M11 design | Damage in both; repairs cost money in story/career |
| D-OPEN-17 | Story mode design: setting, characters/narrative or pure race sequence, world locations, structure | Defines M10 | None |
| D-OPEN-18 | Where wonky cars can be used (everywhere, Arcade only, special events)? | Balance; Realistic integrity | Arcade and special events only |
| D-OPEN-19 | Economy: how money is earned and car prices | Balance of shop/missions/story | To be designed in M7 |
