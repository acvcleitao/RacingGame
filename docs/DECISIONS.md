# Decisions

_Last updated: 2026-12-24_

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

---

## Open decisions

Decisions that need the director. Claude will not invent answers; working assumptions are labelled.

| ID | Question | Why it matters | Working assumption |
|---|---|---|---|
| D-OPEN-01 | ~~Game engine~~ | — | Resolved by D-003 (revisitable) |
| D-OPEN-02 | Target platforms (Windows only? Linux/macOS? consoles? web?) | Controls, performance budget, builds | Windows PC first |
| D-OPEN-03 | Input devices: keyboard, gamepad, steering wheel? | Handling tuning, UI navigation | Keyboard + gamepad |
| D-OPEN-04 | Real licensed cars or fictional cars? | Legal risk, art workload | Fictional 90s-style cars |
| D-OPEN-05 | Progression: career/money/upgrades/licences? Shared or separate per mode? | Defines M7 | None |
| D-OPEN-06 | Content targets (number of cars, circuits, arcade tracks) | Scope, schedule | None |
| D-OPEN-07 | Track authoring approach (spline-generated vs hand-modelled) | Track pipeline in M4 | Spline-based (proposal) |
| D-OPEN-08 | Visual fidelity: faithful PS1-style vs modern clean low-poly vs hybrid | Art pipeline, shaders | None |
| D-OPEN-09 | Multiplayer (split-screen, online, none)? | Architecture impact if added late | None (not planned) |
| D-OPEN-10 | Damage model (none / visual / mechanical)? | Physics, art | None |
| D-OPEN-11 | Arcade extras: boost/nitro, car combat, AI rubber-banding? | Arcade identity | None |
| D-OPEN-12 | Who creates 3D art/audio (Claude procedural, asset packs, artist)? | Visual quality, budget | Procedural placeholders |
| D-OPEN-13 | Distribution/commercial intent (personal, free release, commercial)? | Licensing, platform work | None |
| D-OPEN-14 | Music direction | Audio identity | None |
