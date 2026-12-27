# Visual reference library

Reference pictures for the art direction (M16, [docs/VISUAL_STYLE_GUIDE.md](../docs/VISUAL_STYLE_GUIDE.md)).
Point Claude at a folder or a file ("match the tree line in references/visual_style/ps1_environments/forest_01.png")
instead of describing a look in words.

## Rules

- **For study only.** Pictures here are never shipped, imported into the game or copied. Godot ignores
  this folder (`.gdignore`). The game's own textures are always painted from scratch (IP rule in CLAUDE.md:
  no names, branding, assets, music, track layouts or UI from Gran Turismo).
- **Kept out of git by default** (`.gitignore`): screenshots of commercial games belong to their owners,
  so they stay on the director's machine. Notes (`.md`) are tracked.
- **Name files by subject**, e.g. `treeline_hills_01.png`, `kerb_closeup_02.png`, and add a line to the
  folder's `NOTES.md` saying what to take from it ("tree shapes and spacing, not the colours").

## Folders

- `visual_style/gran_turismo_1/`: Screenshots of the first game: circuits, menus-free race views, replays.
- `visual_style/gran_turismo_2/`: Screenshots of the second game, including emulator captures with high-quality texture packs (the default Enhanced target, D-056).
- `visual_style/ps1_environments/`: Track-side scenery from period racing games: tree lines, hills, skies, grandstands, barriers, fences, buildings.
- `visual_style/ps1_cars/`: Period car models: polygon counts, how bodies are shaded, how reflections and glass are painted.
- `visual_style/ps1_textures/`: Close-ups of period textures: asphalt, kerbs, grass, concrete, signs, crowd sprites.
- `visual_style/ps1_lighting/`: Lighting and atmosphere: time of day, fog and haze, rain, night, how distance fades.
