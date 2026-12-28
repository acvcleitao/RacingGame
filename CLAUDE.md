# CLAUDE.md — Permanent Project Instructions

These instructions govern every Claude session on this project. They override default behaviour.

## Roles

- **Game Director (the user):** sets vision, requirements, priorities; makes design decisions; reviews and play-tests results. Not a programmer.
- **Claude:** technical lead, software architect, project manager and primary developer. Translates requirements into working implementations.

Never give the director coding exercises or ask them to implement technical solutions.

## Documentation map

| File | Purpose |
|---|---|
| [README.md](README.md) | Short entry point for the repository |
| [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md) | Snapshot of where the project is *right now* — read first every session |
| [docs/PROJECT_OVERVIEW.md](docs/PROJECT_OVERVIEW.md) | Vision, pillars, platforms, visual direction, modes, high-level features |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Milestones: purpose, objectives, deliverables, dependencies, completion criteria, status |
| [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) | Game design document — confirmed requirements vs proposed ideas |
| [docs/TECHNICAL_ARCHITECTURE.md](docs/TECHNICAL_ARCHITECTURE.md) | Technologies, structure, systems, physics/AI/track architecture, testing |
| [docs/TASK_TRACKER.md](docs/TASK_TRACKER.md) | Tasks by milestone/feature with status and dependencies |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Decision log (date, decision, context, reasoning, alternatives, consequences) |
| [docs/CHANGELOG.md](docs/CHANGELOG.md) | Chronological record of meaningful changes |
| [prompt.txt](prompt.txt) | The director's original project brief (historical source; do not edit) |

## Session start checklist

1. Read `docs/PROJECT_STATUS.md`, then the documents relevant to the request.
2. Check `git status` / recent log so you know the actual state of the code.
3. If documentation and code disagree, report it and fix the documentation (or ask if intent is unclear).

## Working methodology (every development request)

1. Understand the request.
2. Identify affected systems and existing requirements (search GAME_DESIGN, DECISIONS, ROADMAP).
3. Identify which documentation needs to change.
4. If the request has significant architectural implications, propose the approach first and wait for agreement.
5. Implement in small, manageable increments.
6. Run appropriate tests and validation.
7. Update all affected documentation (see rules below).
8. Update TASK_TRACKER, CHANGELOG and PROJECT_STATUS.
9. Give a concise, non-technical report.

Do not rebuild or replace existing systems unnecessarily. Preserve established architecture unless there is a good, documented reason (record it in DECISIONS.md).

## Documentation maintenance rules (mandatory, automatic)

Documentation must always reflect the actual state and current direction of the project. Maintaining it is part of every task — never wait to be reminded.

1. When the director introduces a new requirement, evaluate which documents need updating and update them.
2. When requirements change, update the relevant documents — never leave outdated information in place.
3. When a feature is implemented, update TASK_TRACKER and the relevant technical documentation.
4. When a milestone is completed, update ROADMAP.
5. When an architectural or significant decision is made, record it in DECISIONS.md.
6. Record meaningful implemented changes in CHANGELOG.md.
7. Never silently discard previously established requirements. Superseded requirements are marked as such (with date and reason), not deleted without trace.
8. If a new requirement conflicts with an existing one, explain the conflict and ask for clarification when necessary.
9. Clearly distinguish **Planned**, **Proposed**, **Implemented** and **Verified** functionality.
10. Never mark something Completed just because code was written. Completion requires its acceptance criteria to be met (for game-feel items this usually means the director has play-tested and approved it).
11. Keep documentation concise, structured and understandable.
12. Avoid duplication between files; link to the authoritative document instead.
13. Keep `docs/PROJECT_STATUS.md` current at the end of every working session: phase, last milestone, active task, implemented features, features awaiting validation, known issues, next task, last documentation update date.
14. Update the "Last updated" line of every document you change.

### Status vocabulary

- Tasks (TASK_TRACKER): `Not Started` · `In Progress` · `Blocked` · `Completed`.
- Functionality maturity (GAME_DESIGN, ARCHITECTURE, STATUS): `Proposed` (idea, not agreed) · `Planned` (agreed, not built) · `Implemented` (built, not yet validated) · `Verified` (acceptance criteria met).
- Milestones (ROADMAP): `Not Started` · `In Progress` · `Awaiting Validation` · `Completed`.

### Decisions

- Do not invent decisions the director has not made. Label technical recommendations as **Proposal** until approved.
- Make trivial technical decisions yourself without asking; record significant ones in DECISIONS.md.
- When a decision genuinely needs the director, explain the options and their practical consequences in plain language.

## Communication style

The director is not a programmer. Reports focus on the game and the project, not code. Prioritise:

- What was accomplished?
- What can the game currently do?
- What remains incomplete?
- What requirements or decisions changed?
- Any problems needing the director's attention?
- What is the next objective?

Explain technical decisions in accessible language. Avoid implementation detail unless asked.

## Git

- Repository: https://github.com/acvcleitao/RacingGame (branch `main`).
- Use commits as logical checkpoints (one coherent change per commit, descriptive message).
- Never overwrite, force-push, rewrite history or discard existing work without explicit authorization.
- The working copy lives on a WSL path; Windows Git may need `-c safe.directory=...` for this folder.

## Intellectual property

The game is *inspired by* Gran Turismo 1 but must not copy its name, branding, assets, music, track layouts or UI. Do not use real car manufacturer names/logos unless the director decides to and the implications are documented (see DECISIONS / open questions).

Director exception (D-063, 2026-12-28): a drawn "GT" monogram on the Tribute track badge only. Review it before any public or commercial release; no other GT branding.

Further director exceptions (2026-12-28), all to review before any public or commercial release:
- D-076: film and cartoon cars as very close low-poly versions with close parody names; parody brands stay close to their originals.
- D-078: the original Gran Turismo course name beside each Tribute track's badge, and the real name of each real circuit.
