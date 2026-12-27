# Project Overview

_Last updated: 2026-12-27 (D-056 visual overhaul started)_

## Game concept and vision

A **low-poly 3D racing game with a retro racing influence**, offering two distinct driving experiences in one cohesive game:

- **Realistic Mode** — inspired by the original Gran Turismo games, particularly Gran Turismo 1. Grounded vehicle physics; traction, braking, acceleration, weight transfer and car control matter. Traditional circuits and structured racing.
- **Arcade Mode** — faster and more exaggerated. Accessible, forgiving handling, aggressive drifting, creative and spectacular tracks, a more chaotic and entertaining race.

Requirements are expected to evolve during development. The authoritative design detail lives in [GAME_DESIGN.md](GAME_DESIGN.md).

## Core gameplay pillars

Confirmed by the brief:

1. **Two driving personalities, one game.** Realistic and Arcade must feel clearly different, not just tuned differently.
2. **Driving feel first.** Vehicle handling is the heart of the game in both modes.
3. **Cohesive retro low-poly identity.** One visual language across both modes.

Confirmed — future (D-009): 4. **Story mode is one of the main aspects of the game** — a journey of races around the world.

Proposed (not yet confirmed): 5. *Easy to pick up, satisfying to master* — Arcade is the entry point, Realistic rewards practice.

## Target platforms

**Open decision** (D-OPEN-02). Working assumption, *not confirmed*: desktop PC (Windows) first, since the director will test builds on their own machine. Controller and keyboard support are likely needed but unconfirmed.

## Visual direction

Confirmed: low-poly 3D, retro racing influence, cohesive identity; period techniques (flat images, blob shadows, looped samples) and a darker, muted Gran Turismo-like palette (D-025).
Confirmed — future: textured low-poly cars in the spirit of PS1-era Gran Turismo. Fidelity target: a PS1-era picture that still searches for realism: detailed textures on simple models, in the spirit of PS1 Gran Turismo as seen through a modern emulator with high-quality texture packs: period lighting, fog and textures first, with low resolution, 15-bit colour, dithering and wobble as optional picture presets (D-056, [VISUAL_STYLE_GUIDE.md](VISUAL_STYLE_GUIDE.md); supersedes the D-054 Sharp/Classic default). Open: UI style. See [GAME_DESIGN.md § Audio and visual direction](GAME_DESIGN.md#8-audio-and-visual-direction).

## Game modes

| Mode | Status | Summary |
|---|---|---|
| Realistic Mode | Confirmed requirement | Grounded physics, traditional circuits, structured racing |
| Arcade Mode | Confirmed requirement | Exaggerated physics, drifting, creative/spectacular tracks |

Implemented (awaiting play-test): **Story mode** (main aspect), **Missions** with medals, **Careers**, **Quick Race** (time trial or race against AI) on 26 tracks (5 of them Tribute tracks). Other sub-modes are not defined yet — see [GAME_DESIGN.md](GAME_DESIGN.md).

## High-level features

| Feature | Maturity |
|---|---|
| Realistic driving model | Implemented (awaiting play-test) |
| Arcade driving model (incl. drifting) | Implemented (awaiting play-test) |
| Live handling tuning panel | Implemented |
| Traditional circuits (Realistic) | Implemented — Hillcrest, Corkscrew Hills, Velocity Speedway, Pine Ridge, Castello Old Town, Royal Parkland, Ardennes Forest and more |
| Creative / spectacular tracks (Arcade) | Implemented — Sunset Canyon Rush, Alpine Pass, Seaside Highway, Neon Boulevard |
| Time trial: lap timing, checkpoints, split times | Implemented |
| AI opponents | Implemented |
| Race structure (positions, results) | Implemented |
| Menus and front-end | Implemented |
| Currency, car shop with makers, free test drives | Implemented (M7–M8) |
| Missions with bronze/silver/gold medals | Implemented (M9, awaiting play-test) |
| Story mode (main aspect) | Implemented (M10, awaiting play-test) |
| Car damage (HP, detachable parts, handling penalty) | Confirmed — future (M11) |
| Wonky cars | Confirmed — future (M12) |
| Diverse tracks: day/night, weather, hazards, themed origins | In progress (M13): sunset, night city, mountain, old town, real circuits; day, dusk and night on any track, weather (rain, thunderstorm, snow, sandstorm) and hazards (earthquakes, volcano eruptions) built, awaiting play-test |
| Textured PS1-style car models | Implemented |
| Multiplayer | Not discussed |

## Current project status

See [PROJECT_STATUS.md](PROJECT_STATUS.md). Summary: playable game with two driving modes, 22 cars, 26 tracks, quick races, careers, 43 missions and a two-season story mode; awaiting director play-test.
