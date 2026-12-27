# Technical Architecture


Maturity labels: **Proposed** · **Planned** · **Implemented** · **Verified**. Decisions referenced as D-xxx are in [DECISIONS.md](DECISIONS.md).

## 1. Selected technologies

| Area | Choice | Status |
_Last updated: 2026-12-27 (D-056 visual overhaul started)_
| Game engine | **Godot 4.8** (stable) | Decided by Claude under director delegation (D-003); revisitable |
| Language | **GDScript** | Decided (D-003) |
| Physics backend | Godot's built-in 3D physics (rigid body for the car chassis); vehicle dynamics are our own code | Decided (D-004) |
| Version control | Git + GitHub (`main`) | Implemented |
| Automated tests | Own lightweight headless test runner (no third-party addon) | Implemented (D-006) |
| 3D asset tool | Open — Blender proposed for later real models; procedural placeholder meshes for now | Proposed |

**Why Godot (plain language):** free and open source (no fees or royalties), small download, starts quickly, very good at stylised low-poly 3D, exports to Windows/Linux/macOS (and web/mobile if ever wanted), and its scripting language is easy to read. It can also run without a window, which lets Claude run automated tests in the development environment. Alternatives considered are in D-003.

## 2. Project structure

```
project.godot            Godot project file (engine settings)
icon.svg                 Project icon
scenes/                  Playable scenes (.tscn)
  menu.tscn              Start scene: track, mode, car and event selection
  main.tscn              Driving scene: track (or test area) + car + camera + HUD + lap timer
src/                     Game code (GDScript)
  core/                  Input bindings, menu selection (GameSettings), player controls
  track/                 Track builder, track data format, surfaces
  race/                  Lap timing, race manager (grid, countdown, positions, results)
  ai/                    Racing line and AI driver (opponents and automated test driver)
  vehicle/               Vehicle simulation (see §4), car body shapes, textured car model and paint shader
  camera/                Cameras
  world/                 Test area, low-poly geometry helpers, environment builder (sky, sun, fog)
  audio/                 Synthesised car audio (engine, tyres, wind, impacts)
  ui/                    Menu (car showroom preview), HUD (rev dial, track map, wrong-way warning), telemetry, tuning panel, CRT screen filter (autoload)
data/                    Game data
  cars/                  Car definitions incl. body shape (data, not code)
  tracks/                Track definitions (control points, banking, look)
assets/                  Art assets
  cars/                  Car texture atlases (+ Godot import settings)
  env/                   Environment textures: tiling surfaces, sprite scenery, sky panoramas
tools/                   Asset generators run from the command line (car texture, environment textures)
tests/                   Automated headless tests + runner
docs/                    Project documentation
```

Planned additions: recorded audio and music under `assets/` if needed.

## 3. Architecture and major systems

| System | Responsibility | Status |
|---|---|---|
| Input | Keyboard and gamepad bindings defined in code at startup (`src/core/input_setup.gd`) | Implemented |
| Vehicle simulation | Suspension, tyres, drivetrain, handling models | Implemented (prototype, awaiting play-test) |
| Camera | Chase camera with speed-based distance/FOV; alternate views | Implemented (chase + bumper) |
| HUD / debug | `RevGauge` dial (rpm, speed, gear), `TrackMap` (overhead outline + car dots), position/lap/times, `WrongWayIndicator` (arrow + beep, fed by `LapTimer.wrong_way`); telemetry overlay (F1) | Implemented |
| Tuning panel | Live sliders for all handling values (F2); save to car file, revert, copy values | Implemented |
| World / test area | Procedurally built test ground with road loop, cones, ramps | Implemented |
| Track system | Spline-built tracks from data; surfaces; banking; barriers (D-011); textured surfaces (world-projected), sprite scenery in MultiMesh batches (camera-facing billboard shader), catch fences, sponsor boards, start gantry (D-020) | Implemented |
| Environment look | `EnvironmentBuilder`: per-track panorama sky, sun (no shadow maps), fog, ambient and colour grade (saturation/brightness/contrast) from track data; hands the panorama to the car shader as its reflection map (D-020, D-025). Cars draw a blob shadow quad laid on the plane under their wheels (D-025) | Implemented |
| Driving line | `DrivingLine` (src/race): one MultiMesh of dash quads on the racing line; per-dash allowed speed = corner limit + braking pass (pace 0.92, 6.5 m/s²); colour = blue→red by current speed / allowed speed (0.97–1.15), red glow via instance custom data up to 1.6 (own unshaded, fog-free shader that offsets the colour grade); Realistic only, `GameSettings.driving_line` (saved) (D-026) | Implemented |
| Tyre marks | `SkidMarks` (src/race): one MultiMesh ring buffer of 20 000 dark quads; vehicles report each wheel's marking intensity (slide, hard braking, wheelspin, drift) every physics step. Track paints static rubber (`Track._build_rubber`) once from the racing line and a speed plan (D-026) | Implemented |
| Scenery images | `Track`: pit building (facade texture + concrete shell) and sponsor bridge, rock tunnel (`_plan_tunnel` picks the calmest straight clear of crests, stands and pits and reserves it in `_blocked`; `_build_tunnel`: unshaded dark bore with straight walls and a rounded arch, a noise-displaced plateau grid that sinks into the terrain at its edges and near other track parts, portal faces from the arch to the silhouette, transparent shadow strips on road and walls; `tunnel_shade(i)` drives `TunnelShade` (src/race), which sets the `shade` instance uniform of the car paint per car), `_build_backdrop_ring` (a closed ring of painted cliffs beyond the farthest track in every direction, radii from `_plan_backdrop`), `_build_landforms` (rocks scenery: faceted `_prism` shapes for mountains, plateaus, buttes, ridges and boulders in one mesh, triplanar rock at 26 m, placed between the track and the ring), painted backdrop strips (`_build_painted_walls`: forest or cliff texture, optional gaps), corner furniture (`_build_corner_furniture`: braking zones found from the same speed plan as the rubber marks; distance boards with Label3D, tyre stacks in one MultiMesh), grandstands (crowd texture on a sloping strip, truss texture on lattice faces), two layers of forest-wall strips, low-poly terrain grid (24 m cells, `ground_height()` for prop placement), bumpy shoulders, rising kerbs; sky = smooth gradient panorama + low-poly cloud MultiMesh (`EnvironmentBuilder`) (D-026) | Implemented |
| Lap timer | Checkpoints stop shortcuts (grass no longer invalidates a lap, D-034); split time recorded at every checkpoint and compared with the best lap's (`split_*`, `split_passed` signal; HUD split panel); wrong-way detection (moving and facing against the track tangent for 2 s) | Implemented |
| Slipstream and rubber banding | `RaceManager._update_slipstream` sets `Vehicle.slipstream` (0..1, car within 3–30 m straight ahead and 2.4 m sideways; cuts drag by up to `SLIPSTREAM_DRAG_CUT`); `_update_rubber_band` sets `AutoDriver.rubber` (target-speed scale) and `Vehicle.power_scale` from the gap to the player and `difficulty` (D-034) | Implemented |
| Tyre stacks | `TyreStacks` (src/track): one RigidBody3D per tyre, frozen until a car or loose tyre enters an Area3D around its stack; one MultiMesh follows the moving bodies | Implemented |
| Mountain terrain | `TrackDefinition.mountain_peak/mountain_radius`: `Track._mountain_ground` sets the ground from the two nearest road stretches (shelf beside the road, then the mountain's slope up towards the summit and down to the valley), blended into a rugged cone far away; per-triangle colours (grass, rock on steep faces, snow above the snow line); landforms only across the valley | Implemented |
| Town scenery | `scenery = "town"`: `Track._build_town` places two rows of stucco houses per side (`_house`: tinted `town_facade` walls, gabled `roof_tiles` roofs, all in one `Town` mesh; `_house_free` keeps them off the road and each other), `_bell_tower`s, `_build_castle` beside the highest point of the track, cypress and olive sprites. Textures from `generate_environment_textures.gd` (`_town_facade`, `_roof_tiles`) | Implemented |
| Sectors (D-036) | `Track.sector_checkpoints`: 3 sectors when the lap is ≥ 2.5 km, else 2; `LapTimer` records a split only at those checkpoints | Implemented |
| Straight-line assist (D-036) | `Vehicle._straight_assist`: after the wheel has been centred 0.25 s (grounded, not drifting, low slip) a torque damps yaw rate; strength `HandlingTuning.straight_assist` (tuning slider) | Implemented |
| Rain / weather grip (D-036) | `TrackDefinition.rain`, `wet_grip`; `Vehicle.weather_grip` scales max grip (AI profiles include it); `Rain` node: camera-following GPU particle streaks and a synthesised hiss; wet asphalt material; headlights on | Implemented |
| Weather (M13, D-047) | `Weather` (src/world/weather.gd), `Kind` CLEAR/RAIN/STORM/SNOW/SAND. `Weather.apply(def, kind)` returns a duplicated `TrackDefinition` with sky, sun, fog, ground/shoulder colours and textures (snow.png) changed; main.gd builds both the environment and the track from it. `grip()` sets `Vehicle.weather_grip`, `wind()` sets `Vehicle.wind_strength` (gusting side force in `_apply_aero`, random `wind_dir` per race), `needs_lights()` the headlights. The `Weather` node (added by `EnvironmentBuilder.build(parent, def, kind)`) follows the camera: `Rain` (heavy in storms), GPU snow flakes / sand streaks / dust puffs; storms flash the sun and ambient light, draw a jagged emissive bolt mesh and play synthesised thunder delayed by distance/343 m/s; wind loop. `GameSettings.weather` (-1 = track's own) applies to quick races only (`main._free_choice`) | Implemented |
| Time of day (M13, D-049) | `TimeOfDay` (src/world/time_of_day.gd) `Kind` DAY/DUSK/NIGHT. `default_for(def)` (street lights → night, sun below 16° → dusk); `apply(def, kind)` returns a duplicate with sun, sky, fog, grading, clouds and reflection panorama changed; night sets `street_lights` (lamp posts, light pools, glints, glowing signs, bloom) and `stars` (`EnvironmentBuilder.gradient_sky` 2048-wide with stars). `GameSettings.time_of_day` (quick races, `main._free_choice`); applied before the weather; `needs_lights` turns the headlights on | Implemented |
| Hazards (M13, D-047) | `Hazards` (src/world/hazards.gd) added by main.gd when `GameSettings.hazards` (quick races). Timer → `trigger(kind)`; `warning` signal → `Hud.flash`. Earthquake: `Hazards.shake` (read by `ChaseCamera._shake`), jolts through `Vehicle.set_assist_velocity` (not counted as crashes), boulders = RigidBody3D spheres (layer 1, 30 s) dropped 40–140 m ahead of the player. Volcano (`TrackDefinition.volcano`, `volcano_bearing`): ridged cone mesh beyond the track, lava-lake disc, OmniLight glow, lava fountain and ash column (`CarDamageFx`), GPU ash fall; lava bombs tween from the sky to points round the road ahead and on impact add a velocity change to cars within 9 m (so `CarDamage` sees an impact) plus fire, smoke, debris and a synthesised boom | Implemented |
| Night lighting (D-036) | `Flares` (additive camera-facing star sprites, `flare.gdshader`); `Track._build_night_extras` builds board spotlights on arms with beams, lamp flares and light cones; searchlights; glow in the environment when `street_lights` | Implemented |
| Fence collision (D-036) | Catch fences carry a `CatchFenceBody` static collision on every track | Implemented |
| Deep forest scenery (D-036) | `scenery = "deep_forest"`: dense, 2× scale trees (`_build_forest`), ferns, mossy rocks, `mist.gdshader` puffs, `Birds` (MultiMesh flocks + synthesised song) | Implemented |
| Town edge / road texture (D-036) | `TrackDefinition.town_edge` puts house fronts flush with the barrier; `road_texture`/`road_tile` swap the asphalt (cobbles for Castello Borgo) | Implemented |
| Crater scenery (D-036) | `scenery = "azores"`: `crater_*` fields shape a crater in the terrain (floor below zero, ground plane lowered); `lakes`/`lake_colors` (`lake.gdshader`), `_build_stone_bridge`, village houses and church, hydrangea and cedar sprites, basalt walls, rim mist | Implemented |
| Car light reflections (D-038) | `Track._collect_glints` gathers lamp flares and neon labels into `glint_pts`/`glint_cols` (30 m hash, `glints_near`); `CarGlints` node gives each car (two per frame) its 12 nearest; `car_paint.gdshader` adds specular glints and coloured spill; night cars get their own material copy | Implemented |
| Brake lamps (D-038) | `Vehicle._build_lamps`: dim tail lamps plus a hidden `BrakeLamps` group (bright lenses, flares, red omni light) shown while `brake_input > 0.1` and moving forward | Implemented |
| Crater ground between legs (D-041) | `_crater_ground` finds the nearest sample of a different stretch (≥ 60 samples away along the road); between two stretches within ~140 m the ground ramps linearly from one road height to the other (kept off the road shoulder) | Implemented |
| Azores glen (D-041) | `_azores_glen`: giant-tree sprites, ferns, boulders and mist on the middle fifth of the lap; waterfall sheet (`waterfall.gdshader`, scrolling streaks), rock face and pool at 50% of the lap; `_glen_fall_spot` keeps cedars clear | Implemented |
| Sponsor banners (D-042) | `BannerBrands` (src/track/banner_brands.gd) lists the brands; `tools/generate_banners.gd` (run with a renderer) draws them into `assets/env/banners.png` (2×16 strips of 512×64). `_build_trackside_banners` adds one `TracksideBanners` mesh of atlas quads on the inner wall faces (span ≈ 8× banner height; D-043: only a group each side past the start line and on the outside of the 3–8 highest-curvature corners ≥ 250 m apart; skips tunnels and the pits side); hoardings use `_board_material` (atlas offset per brand); emission on night tracks | Implemented |
| Azores cliff edges (D-042) | `_glen_edge` marks 42.5–47% and 53–57.5% of the lap; on the lake side `_crater_ground` drops ~32 m within 14 m of the barrier and tree placement skips that side; waterfall built from `_prism` basalt columns | Implemented |
| Per-track lap choices (D-043) | `GameSettings.TRACKS[id].laps` (Azores `[2, 3]`); `lap_choices(id)` / `laps_for(id)` fit the chosen count; the menu rebuilds the Laps row on track change; `main.gd` uses `laps_for` | Implemented |
| Car damage (M11, D-044, D-046, D-048, D-050) | Doors (D-050): `CarModel` cuts a door rectangle out of each lower side with `Geometry2D.clip/intersect_polygons` into parts door_l / door_r (`_side_fill`, `_side_lookup`); `CarDamage` hinges them at the front edge (kind "door"), parents the mirrors to them and adds a deformable cabin (floor, bulkheads, seats). `CarDamage` (src/vehicle/car_damage.gd) child of each `Vehicle`: `comp` = 11 components 0..1 (`Part` enum). `Vehicle._track_damage` takes the peak horizontal speed change over 0.1 s once per impact (threshold 3.5 m/s) and calls `impact()`; the hit point is the strongest recent body contact (`PhysicsDirectBodyState3D` contacts read each physics step), else the body outline. Bodywork sides get the hit by direction, inner components by distance from the hit (reach 1.7 m) × fragility × armour. Effects: `power_factor(rev_frac)` (engine, `overheat` from the radiator), `max_gear`/`shift_mult` (gearbox, plus random missed shifts), `wheel_grip(i)`/`steer_pull`/`wheel_tilt` (wheels), `drag_mult` (bodywork). `CarDeform` cuts the body mesh to ≤0.3 m edges (~10k vertices) and adds dents (crater + broad bend + buckle + crinkle, a function of the original positions so hard-edge copies never split), pressed in over 0.18 s at ≤25 rebuilds/s. `CarModel.build_body(split_parts)` builds mirrors, wing and scoop as separate meshes; these and the bumpers move with the dents and become RigidBody3D pieces on layer 6. Scrapes: up to 24 bands per car (start, end, normal, width, strength) in a per-car `material_overlay` (car_scrape.gdshader), stretched along sliding contacts. `CarDamageFx`: puff-texture steam/smoke, additive fire, sparks, debris bursts. `DamageIndicator`: chassis diagram + `condition_changed` messages. `GameSettings.damage` sets `CarDamage.enabled`; `main._repair_bill` charges career/story from `health()`. **D-048:** `build_body(split)` also splits the hood (with its scoop) and trunk lid, each with a black underside. Every piece hangs from a pivot at its hinge (`_add_piece`); the lids have their own `CarDeform` and the scrape overlay. `_pose_piece` opens and flaps lids and mirrors from the damage share `k`; a single hit of `big` or more on that side detaches it, and anything parented to a piece (the wing on the trunk lid) goes with it. `_build_bays`: deformable engine bay and boot meshes. Glass and lamps: `glass[4]` / `lamps[4]` raised by hits near them plus body flex (`_hit_glass`), uploaded to car_scrape.gdshader (`glass_c`, `glass_n`, `lamp_c`: procedural radial and spider-web cracks, crazed windscreen, shattered hole, smashed lens). `CarDamageFx.glass_burst`; `lamp_broken` → `Vehicle._on_lamp_broken` hides the night lamp, dims the beam and rebuilds the flares. Wheels: `wheel_grip` 1 − 0.55·c^1.1, `wheel_drag` added to rolling resistance in `_apply_tyre`, `steer_pull` ×2.6. At 0.95 `lose_wheel` → `Vehicle.drop_wheel`: the wheel becomes a RigidBody3D and the corner's ray radius drops to the 0.13 m hub, with grip 0.2 and hub sparks. | Implemented |
| PS1 picture (D-051) | `CrtFilter` autoload adds a CanvasLayer at layer -1 (under HUD and menus) with ps1_screen.gdshader: samples the screen at 240 lines (nearest), quantises to 32 levels per channel with a 4×4 Bayer dither. Global shader value `ps1_snap` (project [shader_globals]) = 120 when on: car_paint, car_scrape and track/ps1_surface.gdshader snap clip-space xy to that grid for vertices 0.2–250 m away and on screen (POSITION is always written). `Track.surface_material` now returns the ps1_surface ShaderMaterial (triplanar texture × vertex colour × tint); the 4 km fallback ground plane keeps `surface_material_std` (snapping huge triangles breaks depth). |
| Event conditions (D-051) | Mission and story event dicts may hold "weather" (Weather.Kind), "time" (TimeOfDay.Kind), "hazards" (bool); `main._event_conditions()` applies them; `Weather.conditions_text()` for the cards. |
| Period lighting (D-055) | `EnvironmentBuilder.build`: when `GameSettings.ps1_look`, TONE_MAPPER_LINEAR, saturation lerp(grade, 1.2, 0.5), contrast ×1.05, FOG_MODE_DEPTH with begin 0.22/density and end 1.7/density (clamped), exposure 0.72 on street-light tracks. `ps1_surface.gdshader`: render_mode vertex_lighting; global `ps1_affine` (0.5 when PS1 on, set by CrtFilter) mixes screen-linear (affine) triplanar coordinates. Tree sprites 256×512, crowd 512×512 from tools/generate_environment_textures.gd. |
| Picture presets (D-056) | `GameSettings.picture_preset` (Enhanced/Authentic/Modern/Custom) with `render_lines`, `dither`, `color_15bit`, `wobble`, `swim`, `ps1_look` (saved under video/). `CrtFilter.apply()`: when `render_lines` < window height, root viewport `scaling_3d_mode = NEAREST`, `scaling_3d_scale = lines / height` (3D rendered small, UI native); ps1_screen layer only for dither / 15-bit; globals `ps1_snap` (wobble), `ps1_affine` (swim). Settings → Picture options page. `GameSettings.gt_style` gates the new look (benchmark only until approved). |
| Visual benchmark (D-056) | `scenes/visual_benchmark.tscn` / `src/visual/visual_benchmark.gd`: Hillcrest + AutoDriver car + ChaseCamera + photo viewpoints; F-keys toggle look/preset/options; command line `-- bench <out.png> <look> <view> [preset] [rain]` saves a screenshot and quits. |
| Sharp picture (D-054, superseded by D-056) | `GameSettings.ps1_sharp` (saved video/ps1_sharp): `CrtFilter.apply()` sets ps1_screen lines 480/240, dither 0.6/1.0, global `ps1_snap` = lines/2, CRT scanlines 480/240; `cycle_ps1()` Sharp→Classic→Off. `tools/generate_environment_textures.gd`: const S = 4 scales the noise surfaces to 512 px (large-scale noise / S, pixel grain kept); `_upres(img, k, seed, grain)` enlarges patterned tiles with crisp edges, bevels and grain. |
| Tribute tracks (D-053) | `TrackDefinition.tribute` flags them: `MainMenu._build_track_tab` adds a "Tribute tracks" group heading, `TrackOutline` draws the TRIBUTE badge bottom right. New track settings: `backdrop_height` / `backdrop_texture` (alpine rock walls; granite_wall.png), `sea` now works on any scenery. City backdrop uses skyline_day.png when `TimeOfDay.default_for` is DAY. City-grid layouts are hand-placed rectilinear loops with chamfered corners. |
| New tracks (D-052) | Layouts made offline by a generator (polar harmonics → Catmull-Rom spline; checks min radius, length, corner count, self-distance, grade ≤ 7.5%; start on the straightest stretch; banking from radius), written into TrackDefinition .tres files based on existing theme templates. `_test_new_tracks` builds each listed track (`new_track_runs`) and drives an AI lap. |
| Door swing (D-051) | `CarDamage._swing_doors` → `_swing(delta, felt_accel, speed)`: angle/velocity per door, inertia from acceleration, wind closing torque ∝ v², hinge wear on stops, knocks and wind, latch on hard slams (50%), `DOOR_AJAR` rest angle when loose. Door meshes include the window piece of the greenhouse side. |
| Wonky cars (M12, D-045) | `CarSpec` Wonky group (`wonky`, `ability`, `ability_cooldown`, `wheel_spikes`); `GameSettings.WONKY_CARS` (separate from `CARS`); `WonkyAbility` child of the `Vehicle` reads `ability_input` (PlayerController, action `ability`): ROCKET central force 26 m/s² with fuel, HOP velocity impulse + glide lift, KABOOM radial velocity change to every car in group `vehicles` within 15 m (damage follows from the speed change); wonky cars force Arcade in Vehicle, main.gd and the menu; HUD `ProgressBar` gauge | Implemented |
| Aqueducts (D-038) | `_street_arches` → `_aqueduct`/`_arch_span`: lower piers skip the road (spans widen), upper arcade, channel; `stone_paving.png` material; positions in `arch_samples` | Implemented |
| Variable road width (D-037) | `TrackDefinition.width_scale` (one value per control point, smoothed per sample); `Track.width_scale_at(i)` scales road, kerbs, walls and start line; `RacingLine` limits, `AutoDriver` road limit and `LapTimer` off-track test follow it | Implemented |
| Nearby-road lookup (D-037) | `Track._samples_near(p, r)`: 40 m spatial hash of samples, used by `_too_close` and crater ground | Implemented |
| Alpine gallery slope (D-037) | `_gallery_slope_point` covers the gallery roof with hillside; `_mountain_ground` capped under the road | Implemented |
| Neon signage (D-037) | `CITY_BRANDS` (parody name, emblem, slogan, colour); face-slot allocator `_face_take` prevents overlaps; `_poster`, `_big_screen`, logo boards, awnings; `neon_blink.gdshader` (chase / pulse / video screen) via `_blink` mesh; `_build_blimp` | Implemented |
| Medieval town (D-037) | `TrackDefinition.medieval`: `_old_house`, `_tower_house`, `_street_arches` (`arch_samples`), `old_facade.png`, `stone_paving.png` | Implemented |
| Crater v2 (D-037) | `_build_stone_bridge`: arched viaduct where the road crosses a lake or lies within `bridge_half_length` of `bridge_at`; `_build_farmland` (farms, cows); village density falls with distance from `village_at`; clouds kept above the crater rim | Implemented |

| Gallery | `tunnel_windows`: `Track._build_gallery` builds a concrete gallery with a solid mountain wall, flat roof, pillars and window openings on the valley side (`gallery_valley_side`), cliff and mountain above; road light stripes and `tunnel_shade` alternate pillar/window. `tunnel_samples` / `tunnel_at` set length and position | Implemented |
| Night lighting | `Vehicle.headlights_on` (set by main from `street_lights`): head/tail lamp boxes and a SpotLight3D per car; `_sign_mat` makes gantry, bridge, boards and hoardings unshaded at night; city neon in one unshaded vertex-colour mesh (`CityNeon`) plus Label3D signs | Implemented |
| Car styles | `CarSpec.headlight_style/taillight_style/rim_style/livery/livery_color` painted by tools/generate_car_texture.gd; `BodyShape.wing_style/hood_scoop` built by `CarModel.build_body` | Implemented |
| Careers | `Career` (src/core: money, owned cars, active car, records, best laps per "track|car"; `record_race` pays the prize, `record_lap` returns the best-lap bonus); `Economy` (starter cars, starting money, prize table and scaling, lap bonuses, money formatting); `SaveGame` (user://career.json with "realistic" and "arcade" careers; written to a temp file then renamed, previous good file kept as .bak and used if the main file is damaged). `GameSettings.career_mode` (-1 = Quick Race) tells `main.gd` to pay out and save, and locks the mode toggle | Implemented (awaiting play-test) |
| Story mode | `Story` (src/core): `CHAPTERS` (location, map position, intro/outro, events with track, mode, kind race/time, goal, prize, rival), unlock rules, `record` (best result, prize or replay share). Saved as a third `Career` (`Story.MODE` = 2, key "story") with `story_results`. Menu `show_story()` with `StoryMap` (custom-drawn world map) and `start_story_event()`; `GameSettings.story_event` / `rival`; `main.gd` `_setup_story` judges the result; `_setup_race` gives the first AI the rival name, car and pace | Implemented (awaiting play-test) |
| Location scenery | `TrackDefinition.scenery` coast / alpine / city plus `terrain_follows_road` (ground rises to just under the road instead of embankments on a plain), `sea` / `sea_shore_x` (water shader plane, beach band, terrain and trees masked off the sea), `street_lights`. Track builders: `_build_coast` (palms, lighthouse), alpine forest + `ALPINE_KINDS` snow-capped landforms + mountain backdrop ring, `_build_city` (tower blocks in one unshaded facade mesh, `Label3D` neon signs), `_build_street_lights` (posts, lamps, additive light pools). New textures: palm, mountain_wall, facade, skyline, sky_city, granite | Implemented (awaiting play-test) |
| Missions | `Missions` (src/core): catalogue `LIST` (id, career mode, track, lent car, kind TIME_ATTACK or RACE, targets [bronze, silver, gold], race settings), `medal_for`, `payout`; `Career.medals` / `mission_best` / `record_mission`. Starting one stashes the player's event (`GameSettings.stash_event`) and sets `mission_id`; `main.gd` `_setup_mission` shows targets (`Hud.mission_text`) and awards on a valid lap or on the finish; the menu restores the event and reopens the missions (`menu_screen = "missions"`) | Implemented (awaiting play-test) |
| Menu theme | `UiTheme` (src/ui): one shared `Theme` (slanted `StyleBoxFlat` buttons, yellow pressed/focus, panels, sliders), `background()` with `menu_background.gdshader` (gradient, scrolling grid, livery stripes), `title()`/`heading()` labels; used by the main menu (pages on `PanelContainer`s, footer bar), the pause menu and settings | Implemented (awaiting play-test) |
| Car shop | `CarSpec.price`; `Economy.catalogue()` (the roster) and `makers()`; `Career.buy()`; menu `show_shop()` / `buy_car()` / `test_drive()`. A test drive sets `GameSettings.test_drive` (time trial, `main.gd` skips payouts and records); the menu restores the event and active car on return and reopens the shop (`menu_screen = "shop"`); the pause menu offers "Back to shop" | Implemented (awaiting play-test) |
| Menu (D-048) | Title page → starter pick for a new career → setup page. Setup (`_show_setup`): `_tab_area` rebuilt by `_show_tab(0..2)` (Q/E, shoulder buttons in `_unhandled_input`): Track: `MenuWidgets.scroll_list` + `TrackOutline`, which draws the Catmull-Rom course from `TrackDefinition.points` and gives `length_m` / `course_length()`. Car: rows grouped by maker (`_sorted_cars`) + `_showroom()` with `CarPreview` and `MenuWidgets.car_stats`. Race: `_choice_row`s, race-only rows greyed for time trials. `_refresh_summary` keeps the summary line current. Shop: `show_shop` / `_fill_shop`, one grouped list + `_showroom`. A test checks every tab fits 720 − 34 px | Implemented |
| Countdown sound | `CountdownSound` (src/race): watches `RaceManager.lights()`; synthesised square-wave beeps on the SFX bus (660 Hz short for 1–3, 1320 Hz ringing for GO) | Implemented |
| Start lights | `StartLights` (src/race): lamp box on the start gantry; reads `RaceManager.lights()` each frame (0 dark, 1–3 red columns, 4 green); `main.gd` hands it the race; dark in time trial (D-028) | Implemented |
| Pause menu / settings | `PauseMenu` (CanvasLayer, process always): Esc or Start toggles `get_tree().paused`; Resume, Restart (reload scene), `SettingsPanel`, Quit to menu. `SettingsPanel` (shared with the main menu overlay): volume sliders → `GameSettings.apply_audio()` (buses Master → SFX, Music; created at runtime), driving line and CRT toggles, and a Controls page (`InputSetup.REBINDABLE`, `rebind()` swaps duplicates and refuses `RESERVED_KEYS`, custom keys in `GameSettings.key_bindings`, section "controls"); all saved in user://settings.cfg (D-027) | Implemented |
| Race manager | Grid, countdown, laps, live positions, finishing order, results (D-016) | Implemented (awaiting play-test) |
| AI drivers | Racing line, braking plan, overtaking, avoidance, recovery, difficulty (D-016) | Implemented (awaiting play-test) |
| Car visuals | Textured low-poly body (chamfered, smooth-shaded) built from the car's `BodyShape` data, and wheels, from one atlas per car; paint/rim tint per car; reflections sampled from the track panorama, blurred by material (D-015, D-020) | Implemented (awaiting approval) |
| Screen filter | `CrtFilter` autoload: top CanvasLayer with a screen-texture shader (scanlines, mask, curvature, vignette); setting saved in `user://settings.cfg` via GameSettings (D-017) | Implemented |
| Progression (save, currency, garage, shop, missions, story) | See ROADMAP M7–M10 | Confirmed — future |
| Damage | HP, visual wear, detachable parts, handling penalty | Confirmed — future (M11) |
| Environment | Time of day, weather, hazards | Weather and hazards implemented (D-047) |
| Audio | `CarAudio` per car: looped samples (on the SFX bus) synthesised once per engine type at race load (engine low/high rpm × off/on throttle, pitched by rpm and cross-faded; tyre squeal; wind) plus an impact WAV; 3D positional (D-021, D-025). Music: planned, tracks from the director (D-022) | Implemented (sound effects) |
| Front-end | Menus, settings, save data | Implemented |

Principle: systems talk through small, clear interfaces (e.g. the vehicle exposes *controls in* — throttle, brake, steer, handbrake, shift — and *telemetry out*). The player and AI drive cars through the same controls interface.

## 4. Vehicle physics architecture

**Status: Implemented (M2/M3 prototype), not yet Verified.**

The car is a single rigid body (the chassis). Four *wheel* components each cast a ray downward to find the ground and calculate forces each physics step (fixed 120 Hz for stability):

1. **Suspension** — spring + damper force from how much the ray is compressed. Because each wheel's load comes from its own suspension, **weight transfer emerges naturally**: braking loads the front, acceleration the rear, cornering the outside wheels. Anti-roll bars move load between left and right.
2. **Tyre forces** — at each contact the wheel's sliding velocity is measured. Lateral (sideways) grip follows a *slip-angle* curve (grip rises, peaks, then falls off when sliding — a simplified "magic formula"). Longitudinal force comes from engine drive and braking. Both share one **friction circle**: if a tyre uses its grip to accelerate or brake, less is left for cornering (traction loss, power oversteer, lock-up understeer). Grip scales with load, with diminishing returns (load sensitivity).
3. **Drivetrain** — engine torque curve by RPM, gearbox (ratios, final drive, automatic or manual shifting), drive layout (FF / FR / MR / 4WD), brakes with front/rear bias, handbrake on the rear wheels.
4. **Aerodynamics** — drag, rolling resistance, optional downforce.

Crash launch (D-019): the vehicle watches its horizontal velocity change over ~25 ms; above `crash_threshold` (car data) it adds upward speed, a tumble and a random spin scaled by the excess and the per-mode `crash_launch`, and sets `crash_timer`, during which upright assists are skipped. Automatic downshifts are judged on road speed, not engine rpm (D-018). Driving assists that change the velocity directly (drift arc, release slingshot, boost, landing assist) go through `Vehicle.set_assist_velocity()`, which shifts the detector's history by the same amount so an assist never reads as an impact (fix 2026-12-25: quick drift taps launched the car).

Stability measures (D-010): grip-limited steering lock, engine force split evenly per axle with axle-level traction control, ABS with rear brake limiting, load-dependent tyre cornering stiffness, mild-understeer Realistic set-up. Arcade adds stability assist, drift control by target angle (D-008), landing assist and air control that lines the car up with the ground.

### Separation between Realistic and Arcade models

- **Shared core:** chassis, suspension, raycasting, drivetrain, telemetry. One car definition drives in both modes.
- **Handling model (swappable strategy):** `HandlingModel` base class with two implementations:
  - `RealisticHandling` — physically grounded tyre curve, real friction circle, no hidden help beyond optional assists (ABS/TCS: `Vehicle.abs_on()` / `tcs_on()` read `GameSettings.abs_assist` / `tcs_assist` (-1 car default, 0 off, 1 on) when `uses_player_assists`, set by main.gd for the player; D-050).
  - `ArcadeHandling` — higher, more forgiving grip; speed-sensitive steering; a **hold-to-drift system** (D-018): while the drift button is held the travel direction is carved along an arc whose radius the steering sets (18–60 m, turn rate capped at 1.9 g and eased in over 0.45 s, D-024), the body is held at a drift angle relative to it, tyre grip is reduced and the handbrake does not brake; release straightens the path and adds a boost scaled by drift length; extra stability and down-force; air control.
- **Tuning data per mode:** each car has a realistic and an arcade tuning resource (`HandlingTuning`), so modes can be tuned independently without touching code.

This keeps the two experiences genuinely different while avoiding two separate physics engines (D-005).

## 5. AI opponent architecture

**Status: Implemented (M5), awaiting play-test (D-016).**

- AI drives through the same controls interface as the player; no physics cheats. Rubber banding (D-034) only scales the AI's target speeds and engine torque by the gap to the player.
- **Racing line** (`src/ai/racing_line.gd`, computed once per track in about 0.5 s): sideways offsets from the centre line, clamped to the road minus a safety margin. Method follows the well-known "K1999" approach from open-source racing AI: each point is moved sideways until the curvature through it equals the average of its neighbours'. This runs coarse to fine (points 32 samples apart down to 1), interpolating in between. The line runs outside → apex → outside and opens the tightest corners considerably (Hillcrest 21 → 32 m radius, Canyon 31 → 51 m). A first attempt that pulled points toward their neighbours' midpoint gave the *shortest* path instead, which hugs the inside of long corners, so it was replaced.
- **Speed plan:** cornering speed per point from line curvature and the car's grip (scaled by difficulty "pace"), then a backward pass so braking for each corner starts in time.
- **Driving:** steers at a look-ahead point on the line (distance grows with speed); throttle/brake track the planned speed.
- **Traffic:** for cars ahead in its path (including ones about to cross, predicted 0.6 s ahead) the AI picks the passing side with more room, or else follows at a speed it could still brake from. It moves away from cars alongside.
- **Field:** in a race, `main.gd` shuffles `GameSettings.CARS` and deals one car to each opponent (D-024); opponents keep their own driver paint colours.
- **Recovery:** respawns on the track after 2.5 s stuck or upside down, shifted sideways if another car is on that spot.
- **Difficulty:** Easy/Medium/Hard = 80 / 87 / 94 % of the cornering limit, ±2 % per driver, plus random start reactions.
- **Race manager** (`src/race/race_manager.gd`): holds the cars on the brakes during the countdown, then gives each car its own lap timer (lap 1 starts from the grid behind the line). It ranks running cars by distance covered and finished cars by finishing order, and ends the race when everyone has finished or 40 s after the player finishes.
- Risk R-05 (AI on loops/walls) still applies to future special track pieces.

## 6. Track and environment systems

**Status: Implemented (M4), awaiting play-test.**

- A track is a data file (`data/tracks/*.tres`): control points (x, height, z), banking per point, road/kerb/run-off widths, barrier height, colours, scenery type (D-011).
- `Track` samples a smooth centre line (every ~3 m), computes direction, banking (outside of corners raised automatically) and curvature, then builds road, kerbs, run-off shoulders, barriers and embankments as meshes with matching collision. Inside run-off narrows in tight corners so barriers never cross the road.
- Ground clearance rules: centre-line height never overshoots between two control points (smooth curves otherwise dip below a flat section next to a hill), and where a banked corner is near ground level the road is raised so its low edge (kerb included) stays above the ground plane.
- Surfaces are tagged on colliders (tarmac, kerb, grass, gravel) and read by each wheel; grass/gravel reduce grip and add drag. Arcade reduces the off-road penalty (`offroad_penalty`).
- Queries: nearest point and progress, lateral offset, reset transform, grid slots — used by lap timing, reset and the automatic driver.
- Planned: hand-built special pieces (loops, splits), props and buildings; environment system for time of day and weather (M13).

### Future-proofing for confirmed future scope (D-009)
- Car models must be built from separable parts so damage can detach them (M11).
- Car data must tolerate extreme values and allow special abilities (wonky cars, M12).
- Surfaces and lighting must be parameterised so weather can change grip and visibility (M13).

## 7. Asset management

**Status: Partly implemented.**

- **Cars (D-015, D-023):** `CarModel` builds the body by extruding the car's `BodyShape` side profile (twelve points in a fixed order) across the width (narrower glasshouse), plus mirrors, wing and 12-sided wheels, all UV-mapped to one 512×512 atlas. Atlas layout: side view, a wrap-around strip (nose → hood → windscreen → roof → rear glass → trunk → tail), wheel face, tread and small solid patches. `tools/generate_car_texture.gd` paints one atlas per car in `data/cars/` (to its `texture_path`) from the same layout and body shape; door lines, markers and wheel arches are placed relative to the shape and wheelbase, so details line up with each car. The alpha channel marks the material: paint, trim/rims, glass or matte. `car_paint.gdshader` tints paint and trim per car instance and reflects the track's sky panorama (blurred mip levels on paint, sharper on glass and chrome, road colour for downward reflections) (D-020). Texture import: lossless, mipmaps, nearest filtering, no alpha-border fix (that would recolour matte texels).
- **Environment (D-020, D-026):** `tools/generate_environment_textures.gd` paints `assets/env/`: 128-px tiling detail textures (grass, asphalt, concrete, gravel, sand, rock strata), sprite images with alpha (pine, broadleaf, shrub, cactus, chain-link fence), scenery strips (tree_wall, crowd, truss), building front (pit_facade) and 2048×1024 equirectangular sky panoramas per track, all in 15-bit colour with dithering. Imports: lossless, mipmaps, alpha coverage preserved for sprites. Tracks pick their textures and sky in data.
- Other placeholder geometry is generated in code (boxes/cylinders) so gameplay work isn't blocked on art.
- Real models: low-poly `.glb` files in `assets/` (Blender proposed), one material palette shared to keep the look cohesive.
- Car definitions and tuning are Godot resource files in `data/`, editable without code.
- Licensing: only original or properly licensed assets; record sources for any third-party asset.

## 8. Testing strategy

**Status: Implemented (runner + first tests).**

- **Automated headless tests** (`tests/run_tests.gd`, 34 tests): Godot runs without a window and checks measurable behaviour — suspension, acceleration, braking, steering, stability, mode differences, hold-to-drift, quick drift taps never triggering a crash launch, downshifting while drifting, crash launch (and no launch on a gentle bump), keyboard-style steering at 40–130 km/h, track building and banking, surfaces, lap timing and shortcut rejection, full automatic laps of both tracks, the racing line, AI overtaking, complete races with 6 cars in a mixed field, the wrong-way warning, the driving line colours, tyre marks, the pause menu, control remapping, corner furniture, start lights, the Canyon tunnel, careers (save/load, damaged-file recovery, separate careers, prize and bonus amounts), the car shop (prices, buying rules, test drive), missions (medals, rewards, saving, menu return), story mode (unlocks, prizes, save, rival), the three new tracks (no self-crossing, clean AI lap), and every car in the roster (stability, steering taps, a clean AI lap). Run with:
  `godot --headless --path . -s tests/run_tests.gd`
- **Director play-testing** is required for anything about *feel*. Automated tests prove the car works; only the director can confirm it feels right. Features stay "Implemented" until play-tested and approved.
- **Telemetry overlay** (F1 in game) shows tyre loads and slip so feel issues can be described and diagnosed.

## 9. Technical risks

| ID | Risk | Impact | Mitigation |
|---|---|---|---|
| R-01 | Vehicle handling feel is hard to get right in both modes | High | Driving first on the roadmap; data-driven tuning; telemetry; frequent director play-tests |
| R-02 | No artist on the project — low-poly art must still look cohesive | High | Procedural placeholders now; strict palette/style guide; decide on asset sourcing before M6 |
| R-03 | Claude cannot play the game; feel feedback depends on the director | Medium | Automated behavioural tests; short feedback loops; clear test instructions with each build |
| R-04 | IP: "inspired by Gran Turismo" must not become copying; real car brands need licences | Medium | Original names, cars, tracks and UI; decision on real cars before content production |
| R-05 | AI on unconventional arcade tracks (loops, jumps, walls) | Medium | Racing-line data per track; arcade pieces annotated with AI hints |
| R-06 | Physics stability at high speed / on loops | Medium | 120 Hz physics, ray-based wheels, tests at high speed |
| R-07 | Scope growth (two modes ≈ two games) | Medium | Shared core; vertical slice before content expansion |
| R-08 | Engine version drift (Godot 4.8 used now) | Low | Pin version in docs; upgrade deliberately |
