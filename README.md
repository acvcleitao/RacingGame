# RacingGame

A low-poly 3D racing game with a retro feel and two driving experiences:

- **Realistic Mode:** grounded handling and traditional circuits, inspired by the early Gran Turismo games.
- **Arcade Mode:** fast, forgiving, drift-heavy racing on spectacular, unconventional tracks.

**Status:** playable work in progress: 10 cars, 11 tracks, time trials and races against AI, careers, missions and story mode. See [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md).

## How to run

1. Download **Godot 4.8** (standard version, not .NET) from https://godotengine.org/download — it's a single program, no installation needed.
2. Start Godot, choose **Import**, and select this folder's `project.godot`.
3. Press **F5** (or the ▶ Play button, top right). The menu opens: pick a track, a driving mode, one of four cars and an event (**Time Trial**, or **Race** against AI opponents with your choice of opponents, laps and difficulty), then **DRIVE**. After a race, Enter races again. In Arcade mode, hold Space (or A on a gamepad) while steering to drift; let go to straighten out with a small boost. A subtle CRT screen filter is on by default; turn it off with the "CRT filter" button in the menu.

Controls are shown on screen (press **H** to hide them). Main keys: W/S accelerate/brake, A/D steer, Space handbrake, Tab switches Realistic/Arcade, R resets the car, C changes camera, F1 shows telemetry, F2 opens the tuning panel, Esc returns to the menu.

### Automated tests (for development)

```
godot --headless --path . --import
godot --headless --fixed-fps 120 --path . -s res://tests/run_tests.gd
```

Regenerate the car or environment textures after changing their painter scripts:

```
godot --headless --path . -s res://tools/generate_car_texture.gd          # texture atlas for every car in data/cars
godot --headless --path . -s res://tools/generate_environment_textures.gd   # scenery textures and skies
```

## Documentation

Start with [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md), then:

- [Project Overview](docs/PROJECT_OVERVIEW.md)
- [Roadmap](docs/ROADMAP.md)
- [Game Design](docs/GAME_DESIGN.md)
- [Technical Architecture](docs/TECHNICAL_ARCHITECTURE.md)
- [Task Tracker](docs/TASK_TRACKER.md)
- [Decisions](docs/DECISIONS.md)
- [Changelog](docs/CHANGELOG.md)

Working rules for AI-assisted development: [CLAUDE.md](CLAUDE.md).
