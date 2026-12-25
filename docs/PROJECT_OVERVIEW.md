# Project Overview

_Last updated: 2026-12-25 (visual direction: D-025)_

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
Confirmed — future: textured low-poly cars in the spirit of PS1-era Gran Turismo. Open: exact fidelity target (e.g. faithful PS1-era look vs modern clean low-poly), colour palette, UI style. See [GAME_DESIGN.md § Audio and visual direction](GAME_DESIGN.md#8-audio-and-visual-direction).

## Game modes

| Mode | Status | Summary |
|---|---|---|
| Realistic Mode | Confirmed requirement | Grounded physics, traditional circuits, structured racing |
| Arcade Mode | Confirmed requirement | Exaggerated physics, drifting, creative/spectacular tracks |

Confirmed — future: **Story mode** (main aspect), **Missions** with medals. Implemented now: **Time trial** on two greybox tracks. Other sub-modes are not defined yet — see [GAME_DESIGN.md](GAME_DESIGN.md).

## High-level features

| Feature | Maturity |
|---|---|
| Realistic driving model | Implemented (awaiting play-test) |
| Arcade driving model (incl. drifting) | Implemented (awaiting play-test) |
| Live handling tuning panel | Implemented |
| Traditional circuits (Realistic) | Implemented — 1 greybox (Hillcrest Circuit) |
| Creative / spectacular tracks (Arcade) | Implemented — 1 greybox (Sunset Canyon Rush) |
| Time trial: lap timing, checkpoints, track limits | Implemented |
| AI opponents | Planned (M5) |
| Race structure (positions, results) | Planned (M5) |
| Menus and front-end | Prototype menu implemented; full front-end planned (M6) |
| Currency, car shop with makers, free test drives | Confirmed — future (M7–M8) |
| Missions with bronze/silver/gold medals | Confirmed — future (M9) |
| Story mode (main aspect) | Confirmed — future (M10) |
| Car damage (HP, detachable parts, handling penalty) | Confirmed — future (M11) |
| Wonky cars | Confirmed — future (M12) |
| Diverse tracks: day/night, weather, hazards, themed origins | Confirmed — future (M13) |
| Textured PS1-style car models | Confirmed — future (M6) |
| Multiplayer | Not discussed |

## Current project status

See [PROJECT_STATUS.md](PROJECT_STATUS.md). Summary: playable prototype with two driving modes, two greybox tracks and time trial; awaiting director play-test.
