# Visual Style Guide

_Last updated: 2026-12-27 (M16 visual overhaul: direction, audit, plan, benchmark)_

The authoritative description of how the game should look and how that look is built. Decision record: [DECISIONS.md](DECISIONS.md) D-056. Status of the work: [ROADMAP.md](ROADMAP.md) M16, [TASK_TRACKER.md](TASK_TRACKER.md) M16-xx.

## 1. Direction (director, 2026-12-27)

**A modern game designed around the visual language of a late-90s PlayStation racer.** Primary references: Gran Turismo 1 and 2 *as seen through an enhancing emulator such as DuckStation*: high internal resolution, geometry correction (stable, non-wobbling vertices), true colour and high-quality texture patches. The look comes from the *content and the lighting*, not from degrading the image:

- low-poly geometry with deliberate polygon distribution (cars get the detail, scenery is simple);
- photographic-style textures of modest resolution with nearest-neighbour sampling and visible, deliberate repetition;
- per-vertex (Gouraud) lighting from one sun and a sky ambient, no real-time shadows, blob shadows under cars;
- linear distance fog towards a horizon colour; simple painted skies;
- restrained reflections (environment-mapped car paint, nothing else shiny);
- PS1 imperfections (low internal resolution, 15-bit colour with dither, vertex wobble, texture swim, CRT) available as **options**, added after the content and lighting are right.

The game may exceed the original hardware where that helps (more trees, more trackside detail, higher resolution, more polygons on cars), as long as each element follows the rules below. **Not** the target: modern low-poly mobile style (smooth flat colours, round puffy clouds, soft gradients everywhere), and not a modern game with a filter on top.

Realistic and Arcade share one visual identity; tracks may differ in palette, time of day and weather.

## 2. Rules by area

### Image
- Default preset **Enhanced**: native resolution, no dither, true colour, stable vertices, no texture swim. The DuckStation look.
- Preset **Authentic**: 240p internal resolution (426×240 at 16:9), nearest-neighbour upscale, 15-bit colour with ordered dither, vertex wobble, texture swim.
- Preset **Modern**: the v0.1 picture (no period lighting) for comparison.
- Every effect can be changed on its own in Settings. The HUD and menus always render at full resolution.

### Geometry (budgets)
| Element | Budget | Notes |
|---|---|---|
| Player / AI car | up to ~6,500 tris incl. wheels and damage parts | Most detailed object; keep silhouettes and proportions |
| Tree | 2 tris (billboard) or 4 (crossed) | Photographic cut-out; painted tree-line strips behind the first row |
| Trackside object (board, tyre stack, post) | ≤ 200 tris | Tyre stacks currently 13,600 for the track: candidates for simplification |
| Grandstand section | ≤ 600 tris | Boxes with crowd texture |
| Terrain | 24 m cells, faceted | Visible facets are wanted; no extra subdivision |
| Whole track (visible) | ≤ ~150k tris | Hillcrest today: ~61k total |

### Materials and textures
- One lighting model for all scenery: the GT world shader (per-vertex light, per-vertex fog, no specular, no PBR).
- Textures: **photographic in character, modest in size** (64–256 px per tile), nearest-neighbour with mipmaps, tiled so the repetition reads (GT asphalt, grass, concrete).
- Road texture mapped **along the road** (not projected from above), so it carries lengthwise detail: darker racing line, tyre polish, seams, worn edges.
- Kerbs are textured striped blocks; walls are concrete with stains and panel joints; sponsor boards are sharp, printed, slightly faded.
- Vertex colour carries baked variation (darker near walls and under trees, dirt at edges).

### Lighting and atmosphere
- One directional sun + hemisphere ambient (sky colour from above, ground colour from below), computed per vertex. Night: faked lamp pools, emissive signs.
- Fog: linear, per vertex, from a begin to an end distance, towards the horizon colour. The foreground stays crisp.
- Sky: painted photographic panorama (clouds in the image), not 3D cloud puffs.
- No real-time shadows, no SSAO, no bloom by day, no film tone curve.

### Track environments
Distinct road texture, clearly visible kerbs, simple concrete barriers, sponsor boards, billboard trees backed by tree-line strips, distant hills, simple grandstands, a few characterful trackside objects; soft transitions road → shoulder → grass. The road stays the visual focus.

### Weather
Rain: fewer, chunkier, more opaque streaks and a darker, glossier road look made with texture and colour rather than modern reflections.

## 3. Audit (2026-12-27, v0.1)

**Already fits:** no shadow maps (blob shadows under cars); all lights faked (no Omni/Spot lights); billboard trees and painted tree walls; painted backdrop rings; flat-shaded track quads; Gouraud lighting on ps1-surface materials (D-055); vertex-coloured kerbs and road shading; environment-mapped car paint; low-poly landforms; Label3D sponsor names; CRT and PS1 picture options.

**Largest inconsistencies:**
1. **Four lighting models** side by side: Gouraud ps1 surfaces, per-pixel StandardMaterial3D (boxes, strips, grandstands, pits, banners, posts, tyres), unshaded billboards (trees ignore the sun) and unshaded city facades.
2. **Road texture projected from above** (triplanar): no lengthwise detail possible; kerbs are vertex colours on the asphalt texture.
3. **Sky**: smooth gradient with 3D sphere cloud puffs (mobile-game look); the painted panorama exists but only feeds car reflections.
4. **Texture density** ranges from 32 px (enlarged) facades to 512 px ground and 1024 px banners; banners use smooth filtering, everything else nearest.
5. **Terrain** has smooth normals and generic noise textures; the road → grass transition is abrupt.
6. **Fog** is Godot per-pixel fog (depth fog since D-055), not per-vertex.
7. **Rain** is 9,000 thin translucent GPU particles (modern look).
8. **Image pipeline** downsamples a full-resolution render in a post shader (no performance gain, MSAA blurs edges first).
9. **Car** geometry is an extruded side profile: correct silhouette, but slab sides compared with GT's shaped bodies (more cross-section curvature, flared arches).

Measured (Hillcrest): ~61.5k track triangles (tyre stacks 13.6k, terrain/road ~30k, rubber 6k, trees ~2k), car ~6.2k.

## 4. Implementation plan (Proposal)

1. **Picture settings** (low risk): presets Enhanced / Authentic / Modern plus separate options for internal resolution (Native / 480p / 360p / 240p via Godot's nearest-neighbour 3D scaling, which also speeds up rendering), dithering, colour depth, vertex wobble, texture swim and CRT.
2. **Benchmark scene** (Settings → Visual benchmark): Hillcrest Circuit, one car driven by the AI, the existing chase camera, fixed photo viewpoints, and a switch between the v0.1 look and the new GT look.
3. **GT world shader**: one unshaded shader with per-vertex sun + hemisphere ambient, per-vertex linear fog, triplanar or UV texturing, vertex colour, alpha cut-out and optional faceted lighting. Applied to every scenery material in the GT look.
4. **Road and kerb UVs**: the road and kerbs get UVs along the track; new road and kerb textures.
5. **Painted sky** as the visible sky; 3D cloud puffs off in the GT look.
6. **GT texture set** (assets/env/gt/): asphalt, kerb, grass, shoulder, concrete wall, tree sprites, tree-line strip, hills, sky.
7. **Terrain**: faceted lighting, vertex-colour variation, softer shoulder transition.
8. **Rain** redesign.
9. **Imperfections** tuned last (Authentic preset).
10. After director validation of the benchmark: roll out to all tracks, then the car geometry pass.

## 5. Performance risks

| Change | Risk | Mitigation |
|---|---|---|
| Unshaded per-vertex shader | Lower cost than now | — |
| Internal resolution < native | Lower cost | — |
| Per-vertex fog on very large triangles | Fog error on 4 km ground plane | Keep the far ground plane on per-pixel fog |
| Road UVs | None at runtime | Build-time change only |
| More trees / crossed billboards | Overdraw from alpha cut-outs | Keep counts near today's; cut-outs, no blending |
| Painted sky panorama | One texture | — |
| Chunkier rain | Fewer particles than now | — |
| Night lamps with per-vertex lighting | Lamp pools need lights in the shader | Keep faked additive pools; add a small light array later if needed |

## 6. Benchmark protocol

The benchmark is the reference for every visual decision before rollout. It is captured from the same fixed viewpoints in both looks (v0.1 and GT) and with each preset. Changes reach the other tracks only after the director approves the benchmark.
