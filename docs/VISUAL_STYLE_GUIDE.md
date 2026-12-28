# Visual Style Guide

_Last updated: 2026-12-28 (D-071…D-077 garage, crates, tracks, circuits, 88 cars, film cars; D-078 original names on Tribute tracks and real circuits)_

The authoritative description of how the game should look and how that look is built. Decision record: [DECISIONS.md](DECISIONS.md) D-056, D-057. Picture references: [references/](../references/README.md). Status of the work: [ROADMAP.md](ROADMAP.md) M16, [TASK_TRACKER.md](TASK_TRACKER.md) M16-xx.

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
- **CRT is separate from the presets** (D-057): the PS1 look must convince with CRT off. CRT is off by default and its scanlines are gentle when on.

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

## 7. Iteration 2 (director feedback, 2026-12-27, D-057)

Direction approved; a second iteration on the benchmark only. The F1 key in the benchmark cycles v0.1, iteration 1 and iteration 2 so all three can be compared from the same viewpoints. Priorities, in the director's order: vegetation, sky and atmosphere, barriers and grandstands, road and environment textures, car materials, retro effects.

| Area | Rule (iteration 2) |
|---|---|
| Sky | Painted panoramas, softer cloud shapes, slightly less saturated blue, a deep horizon haze and three hill ranges fading into it (far ones almost the haze colour). One palette per environment and weather: temperate, overcast (rain), dusk, desert, alpine. No 3D clouds. |
| Vegetation | Deliberately constructed: near trees are simple low-poly shapes (tiered pine of 3 faceted cones, slim poplar, round broadleaf of 2–3 faceted crowns, bush) with a small grey leaf texture and per-vertex lighting; beyond ~150 m flat painted cut-outs in 3–4 flat tones. Each kind has its own green, stands share a hue, heights vary ±30 %, and trees are thinned into clumps and clearings. The painted tree line behind is a row of distinct crowns (narrow pines, ragged broad trees) in two-tone clumps, broken into gaps. |
| Barriers and stands | Detail in textures, not geometry: concrete panels (4 m, joint, lighter lip, grime at the foot); catch fence with posts and rails painted into a coarse mesh texture whose wires blend softly with distance (no sparkle at low resolution); grandstands with simple painted spectators and a solid painted frame instead of a see-through lattice. |
| Road and kerbs | Red and white kerbs kept. Asphalt at a lower resolution (256 px across the road) with visible grain, faint warm/cool patches, subtle rubber in the tyre lanes and a few faint skid marks. Not dirty, not photographic. The first strip of grass beside the kerb is worn and dusty and blends into the verge by vertex colour. |
| Cars | Geometry unchanged and still the most detailed objects. Lit per vertex like the scenery; reflections simpler (a soft, banded picture of sky and horizon); glass dark tinted with a gentle sheen; less modern shine. |
| Colour | Restraint per surface, not a global filter: grass and natural ground less saturated, sky palettes calmer, vegetation varied; kerbs, lines, signs and cars keep their strength; distant scenery greys out into a deeper haze. |
| Retro rendering | Low resolution, limited colour depth, dithering, nearest filtering on textures (soft filtering only where thin detail would sparkle, such as fence wires), wobble and swim: all in the Authentic preset, independent of CRT. |

**Screenshots for review** come from the benchmark's fixed viewpoints: Enhanced; Authentic with CRT off; Authentic with CRT on; plus v0.1 and iteration 1 for comparison.

**Remaining inconsistencies after iteration 2** (next candidates): clouds can still look smoky near the horizon; the painted tree line reads spiky from high viewpoints; the stand frame and pit building are still the v0.1 shapes; tyre stacks, distance boards and sponsor banners are unchanged; night skies keep the v0.1 look; terrain beyond the verge is still smooth (not yet faceted).

## 8. Reference library

[references/visual_style/](../references/README.md) holds reference pictures by subject (gran_turismo_1, gran_turismo_2, ps1_environments, ps1_cars, ps1_textures, ps1_lighting), each with a NOTES.md saying what to take from each picture. They are for study only (never shipped or copied, ignored by Godot) and kept out of git by default.

## 9. Car pass (director, 2026-12-28, D-058)

Each car is modelled after the real car GT1 featured, under our parody maker. Nothing is taken from Gran Turismo itself. Rules (Proposal):

- **Polygons go where the silhouette is:** rounded cross-sections, flared wheel arches, crowned bonnet and roof, tumblehome on the side glass, a believable glasshouse. Small things (lamps, grille, vents, handles, shut lines, plates, badges) are painted, not modelled.
- **Texture = four drawings of the car** (side, top, front, rear) plus wheel and colour swatches, at period resolution with 15-bit colour and dithering. Shading is baked gently; the per-vertex light does the rest.
- **Each car's face:** its lamp shapes, grille and intake proportions carry the identity of the real car; our own emblems, no real logos.
- **Proportions first:** length, wheelbase, track, roof height and overhangs follow the real car; wheels sit in their arches.
- **Damage keeps working:** bonnet, boot and doors are separate parts of the new body.

## 10. Classic TV picture and car finish (director, 2026-12-28, D-059)

- **The period picture is soft, not blocky:** few pixels, blended by the TV. Classic TV renders 240 lines with 15-bit colour and dither, then blends each pixel into its neighbours (more across than down). Hard square pixels (Authentic) stay available but are not the reference look.
- **Car finish:** a smooth, bright sky sheen on the surfaces facing up (bonnet, roof, boot) fading down the flanks; near-black glass with a soft streak; wheels filling the arches; bright, solid-looking rims.

## 12. HD console — the reference look (director, 2026-12-28, D-061)

**Supersedes §10–§11 as the target** (those looks stay as options).

- **Low-poly, not pixelated:** the period game as an emulator renders it at high resolution. Few polygons and painted textures; full screen resolution, sub-pixel precision (no wobble), perspective-correct, smoothly filtered full-detail textures, true colour (no dither).
- **Keep from the console:** per-corner lighting (sun + ambient), depth haze, flat unlit-looking surfaces, the hard dark polygon shadow under the car, bright sky reflections on car paint, near-black glass.
- **Colour:** punchier than a modern render (contrast +8%, saturation +15%).
- **Next:** scenery in the same spirit (dense textured forest walls, banner walls, brighter streaky road).

## 11. PS1 render (director, 2026-12-28, D-060)

- **Draw like the console, don't filter afterwards:** 240 lines (widescreen); polygon corners on whole pixels; affine texture warp; small textures (128 px world, 256 px cars) with no smoothing; lighting per corner, blended across the polygon; 15-bit colour with the 4×4 console dither on shaded surfaces only.
- **Keep:** sharp HUD, light TV softness, per-pixel fog (per-corner fog smeared across big ground polygons).
- **Leave out:** per-polygon depth sorting glitches (road, kerbs and lines would flicker).
- **Big polygons are split** (edges over 5 m) so warp and lighting stay in proportion.

## 2026-12-28 updates (D-063, D-065, D-058)

- **CRT:** on by default (D-063); gentle scanlines from D-057 kept; still a player setting.
- **HD scenery textures (D-065):** road 512×1024 with lengthwise wear streaks and a slightly brighter tint, leaf clusters 256×256, tree line 1024×256. Used only by the HD console look; the period looks keep their own textures.
- **Car pass (D-058, awaiting the director):** every car rebuilt as a lofted low-poly body with its own painted texture atlas, in the spirit of the mid-90s roster; no GT assets, no real brands.

## 2026-12-28 car fixes (D-069)
- Inside walls of wheel-arch openings are wheel-well black (no front/rear paint bleeding into them).
- Diagonal livery slashes sit on the doors, never on a fender cut by an arch.
- Front and rear screens: frame placed by height, no wipers drawn in the front/rear drawings.

## 2026-12-28 finishes, decals and cosmetics (D-071, D-072)
- Finishes stay in the period palette: gloss is the default; metallic sparkle is fine and sparse (no "snow"); chrome and gold reflect the sky panorama; pearl and holographic shift hue with the view angle.
- Decals are flat-colour shapes drawn on the body (no textures), sized to read from the chase camera; numbers are seven-segment digits in a roundel.
- Crate cosmetics are deliberately playful (roof toppers, trails, underglow) and never change a car's shape or speed.
- Every new car must read as its class from the side: sedans show a boot step, hatches a steep tailgate, coupes a long bonnet (D-074).
- Film cars (D-076): close low-poly versions; each must be recognisable from the side; numbers come from the paint (not the atlas) so they read right on both sides.
