# Project Overview

_Last updated: 2026-12-24_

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

Proposed (not yet confirmed): 4. *Easy to pick up, satisfying to master* — Arcade is the entry point, Realistic rewards practice.

## Target platforms

**Open decision** (D-OPEN-02). Working assumption, *not confirmed*: desktop PC (Windows) first, since the director will test builds on their own machine. Controller and keyboard support are likely needed but unconfirmed.

## Visual direction

Confirmed: low-poly 3D, retro racing influence, cohesive identity.
Open: exact fidelity target (e.g. faithful PS1-era look vs modern clean low-poly), colour palette, UI style. See [GAME_DESIGN.md § Audio and visual direction](GAME_DESIGN.md#8-audio-and-visual-direction).

## Game modes

| Mode | Status | Summary |
|---|---|---|
| Realistic Mode | Confirmed requirement | Grounded physics, traditional circuits, structured racing |
| Arcade Mode | Confirmed requirement | Exaggerated physics, drifting, creative/spectacular tracks |

Sub-modes (time trial, single race, championship, career, multiplayer…) are **not yet defined** — see [GAME_DESIGN.md](GAME_DESIGN.md).

## High-level features

| Feature | Maturity |
|---|---|
| Realistic driving model | Planned |
| Arcade driving model (incl. drifting) | Planned |
| Traditional circuits (Realistic) | Planned |
| Creative / spectacular tracks (Arcade) | Planned |
| AI opponents | Planned (implied by "racing"; details open) |
| Race structure (laps, positions, results) | Planned |
| Menus and front-end | Planned |
| Progression system | Proposed (not confirmed) |
| Multiplayer | Not discussed |

## Current project status

See [PROJECT_STATUS.md](PROJECT_STATUS.md). Summary: pre-production, documentation complete, no gameplay code yet.
