# Development guide

Edit the Teal files in [`src/`](../src/). The build generates Lua in [`content/`](../content/) and the controls in [`mod.json`](../mod.json).
Run the commands below from the repository root.

## Setup

1. Install Bash, Git, Python 3.10 or later, Lua 5.2 or later, Teal and StyLua.
2. Put the shared `_logging` module beside this repository at `../_logging`. Keep the relative symbolic links intact.
3. If necessary, set the environment variables below.
4. Run `scripts/validate.sh` to check the repository without replacing generated files.

| Variable | Purpose | Default |
| --- | --- | --- |
| `TPF3_GAME_DIR` | Game installation with `api/tealdef` and `base/tealdef` | `~/.local/share/Steam/steamapps/common/Transport Fever 3` |
| `TL` | Teal executable | `tl` on `PATH`, then `~/.luarocks/bin/tl` |
| `LUA` | Lua executable for validation, settings export and model checks | `lua` on `PATH` |

The project passes validation with Teal 0.24.5 and StyLua 2.7.0.
For Lua Language Server, open the repository root. [`.luarc.json`](../.luarc.json) defines the Lua version, game globals and `ug_require` loader.

## Build and test

After a source change, run the generator and tests.

```sh
scripts/validate.sh --generate
```

The script treats Teal warnings as errors. It compiles and formats the sources in a temporary directory.
The default mode rejects outdated runtime files or settings before regression tests.
`--generate` updates the mod's Lua and synchronises the settings from [`settings.tl`](../src/swaying_waying/settings.tl).
Both modes check script formatting, run the Lua and shell test suites and check the Git diff for whitespace errors.

The shared logger has linked type definitions, source and Lua output.
If validation reports stale shared Lua, regenerate it in `../_logging`. This build never replaces it.

To check the installed base game models, run the [offline model checker](../release/docs/en/vehicles.md#checking-a-model).

```sh
python3 scripts/check_game_models.py --strict
```

### Release checks

1. Restore the default [motion switches](#motion-isolation).
2. Disable the camera experiments, debug logging and both [render probes](#render-probes).
3. Set `LUA` to a Lua 5.2 executable.
4. Run `scripts/validate.sh --generate`.
5. Run `python3 scripts/check_game_models.py --strict`.
6. Test movement, articulation, animations and camera switching in game.
7. [Stage the public guides](#release-documentation) alongside `mod.json`, `strings.json`, `_metadata/` and `content/`.
8. Follow symbolic links when you build the archive. Check that `content/swaying_waying/logging.lua` contains the logger.

Players need no separate logging mod.

The game uses Lua 5.2. The Teal target `5.1` emits calls to `bit32` for bitwise operations.
StyLua parses the output as Lua 5.2. Tests supply the required `bit32` functions on newer interpreters.

### Release documentation

Use the [English guides](../release/docs/en/) as the source for translations.
Use lowercase for all file and directory names in the release.
For example, the [`strings.json`](../strings.json) key `pt_BR` maps to `docs/pt_br/`. Keep the original key in the game data.
Keep code, identifiers and log messages unchanged. Use the translated labels from the game.

Calculate the SHA-256 of the English file (UTF-8, LF).
After you review a translation, put that value in its final `<!-- en: … -->` comment.
For example, use `sha256sum release/docs/en/vehicles.md` for the vehicle guide.
Run `python3 tests/release_docs_check.py` to check path case, language coverage, links, settings, examples and revision markers.
Set `TPF3_GAME_DIR` to include the installed game's language list in the check.

| Source | Path in the mod |
| --- | --- |
| [Language index](../release/readme.md) | `readme.md` |
| [Localised guides](../release/docs/) | `docs/` |
| [Previous author guide entry point](model-authors.md) | `model-authors.md` |

Keep development documents and test tools in the repository.
Open the archive's `readme.md` and check that you can reach all three guides without an internet connection.

## Code layout

[`src/mod.script.tl`](../src/mod.script.tl) reads settings and registers the model modifier.
The following modules are in [`src/swaying_waying/`](../src/swaying_waying/).

| Task | Modules |
| --- | --- |
| Define controls and defaults | `settings`, `constants`, `memory_policy` |
| Read metadata and select LODs, bodies and sections | `model_authoring`, `model_policy`, `model_analysis` |
| Add pivots and update attachments | `model_injection`, `model_nodes`, `model_references`, `animation_bindings` |
| Prepare, validate and report changes | `model_modifier`, `model_transaction`, `model_reporting`, `values` |
| Resolve resources and preserve callbacks | `model_compatibility`, `origin_loader`, `resource_paths` |
| Select and attach cameras | `model_cameras`, `camera_compatibility`, `camera_hud_policy` |
| Compile settings and store carriage history | `runtime_config`, `runtime_state`, `bounded_cache` |
| Calculate motion | `motion`, `irregularity`, `motion_response`, `curve_response`, `track_response`, `vehicle_response` |
| Call the original transformator and apply motion | `vehicle/transformator.script` |

### Model preparation

The modifier works on a copy. It checks the hierarchy, selected levels of detail (LODs), generated names and attachment targets before it commits the changes.
LOD and child arrays cannot contain gaps. Generated names must avoid collisions.
A successful commit preserves existing table identities and shared references. A failed report cannot undo the commit.

The mod uses dedicated wrappers for standard trains, tilting trains and trams.
It also recognises native `::shared/...` names. The generic wrapper resolves custom callbacks relative to their original resources.
An unresolved callback or a conflict at `metadata.transformatorConfig.params.swayingWaying` prevents sway adaptation.
This private record contains the schema version, model identity, settings, profile and sections.
Authors use [`metadata.swayingWaying`](../release/docs/en/vehicles.md#selecting-a-single-body) instead.

Roll uses the game's `::/vehicle/shared/ani/tilt.ani` on a separate animation state.
This lets native tilt and sway run together. The mod supplies `pitch.ani` and `heave.ani`.
The runtime shares compiled data by model path and revision. Each carriage has its own [motion history](performance.md#memory-budgets).

### Diagnostics

The startup log shows the active settings, camera options, debug switches, probes and disabled motion components.
The model summary gives the number of active and total LODs, section count and original transformator.
Repeated calls on an adapted model produce no new summary.

**Detailed model logging** adds the zero-based LOD number and authored visibility distances.
Missing bounds appear as `unspecified`. Invalid distances appear as `invalid`.
Active LODs also show the detected and excluded groups, motion nodes and moving visual count.
An excluded placement group can still have moving children.

For general debug messages, set `DEBUG_LOGGING_ENABLED` in [`logging_config.tl`](../src/swaying_waying/logging_config.tl) to `true`.
Regenerate Lua and restart the game. The shared logger sends debug messages to `log.verbose`.

Each Lua context reports a repeated callback failure once per model, revision and failure type.
The warning includes the original error, transformator, vehicle and carriage.
An invalid configuration disables sway for that revision. A valid replacement produces a recovery message if the rejected revision remains in the cache.
Track query failures give one warning per failure type.

## Motion isolation

Use [`motion_config.tl`](../src/swaying_waying/motion_config.tl) to test individual effects.
All switches default to `true` except `carriageLag`, which defaults to `false`.

| Switch | Effect of `false` |
| --- | --- |
| `roll` | Disable roll and curve lean. The player's **Roll balance** affects only procedural roll. |
| `pitch`, `heave` | Disable the corresponding axis. |
| `shortWave`, `longWave`, `thirdWave` | Remove the wave. Keep the other weights unchanged. |
| `irregularity` | Remove amplitude and spacing variation. |
| `curveLean` | Disable curve lean and keep procedural roll. |
| `trackResponse` | Use the neutral track response and skip track quality queries. |
| `vehicleResponse` | Ignore comfort, maintenance and vehicle strength tags. |
| `speedEnvelope` | Target full strength from 5 km/h. Keep the lower speed cutoff. |
| `carriageLag` | Use an independent long-wave phase for each carriage. |
| `sectionLag` | Remove section offsets from all waves. |

1. Change the switches for the test.
2. Run `scripts/validate.sh --generate --isolation`.
3. Restart the game to load the new Lua files.
4. To check an existing diagnostic build, run `scripts/validate.sh --isolation`.
5. After the test, restore the defaults.
6. Run `scripts/validate.sh --generate` without `--isolation`.

Isolation mode keeps the selected switches on disk. The regression tests enable all motion components in memory.
Normal validation rejects disabled standard components. It permits either value of `carriageLag`.

To compare long-wave phases, first enable only `roll` and `longWave`.
The long wave keeps its 28% weight on neutral track.
Then enable `carriageLag` as well. This uses a common phase and an estimated 20 m per carriage position.
See the [spacing tests](native_spacing.md) for the orientation rules.

## Camera placement

The [camera selector](../src/swaying_waying/model_cameras.tl) uses the full seat transform.
A forward view points within 45° of the model's +X axis. The seat's `forward` flag does not control this test.

1. The selector prefers a forward crew view with the `driving` or `driving_upright` animation.
2. Otherwise, it uses the first forward crew view, then the first valid crew view in model order.
3. If no crew view is usable, it follows the [camera mode](../release/docs/en/readme.md#onboard-cameras).

Eye height is 1.2 m above the seat origin, or 1.6 m for `idle` and `walk`.
The default field of view is 60°. A camera within 1 m with matching forward and up directions supplies its pose and field of view.

The mod keeps the order of existing cameras. It reuses a matching view if its attachment moves the same way in every LOD.
Generated anchors stay clear of animations that hide crew or lights by collapsing an axis.
They can follow native tilt, the supported E353, 885 and 383 tilt animations, and Real Track Cant roll.
Distant LODs keep the view beyond the sway range.

Camera changes have a separate rollback step. A failed camera addition can leave valid sway in place.
The mod copies writable nodes, child lists and camera data. It can share read-only geometry and animations.
Inherited writable tables and external generators require a full copy.

### Development camera HUD

Both switches in [`camera_config.tl`](../src/swaying_waying/camera_config.tl) default to `false`.
After a change, regenerate Lua and restart the game.

- `multipleCrewSeats` adds views for all valid crew seats in regular modes. The mod suppresses duplicate views.
  **+ Extra** still selects one viewpoint.
- `hudEnabled` adds an experimental head-up display (HUD) to the upper right of cockpit view.
  When off, it adds no UI hooks, styles or camera labels.

**The HUD can appear twice with Compass.** Compass (`dk_compass`) uses the same callout recipe name.

The HUD adds a child to the full-screen callout layout. It leaves camera input and switching unchanged.
It refreshes vehicle details five times per second and caches up to 512 model records.
The log includes the initial vehicle and model details, panel bounds, visibility and camera metadata availability.

Lua has no selected cockpit camera index in the tested interface.
The HUD compares the eye position with known viewpoints between simulation updates.
If several views coincide, it hides the camera label. It can still identify a unique carriage.
Without a matching view, it checks physical extents or render bounds. Ambiguous carriage matches leave only the vehicle name.

To test the HUD in game, switch between cockpit and free camera modes.
Rename the vehicle. Check reversed and repeated carriages, coincident views and camera changes within one train.
Test the default UI and Dark UI at 75–150% scale. Check Auto Passenger Cameras, keyboard and controller input, and screenshots.

## Compatibility checks

The [player guide](../README.md#compatibility) lists required settings. These checks cover model data in the tested mod versions.

| Integration | Behaviour to verify |
| --- | --- |
| Real Track Cant | Refresh absolute part placements after a hierarchy change. The generic wrapper must forward model discovery and emission as well as updates and particles. |
| Realistic Environment Pro | Use its snow adapter only when enabled. Check both load orders for duplicate or missing emitters. |
| Auto Passenger Cameras (revision 6) | Preserve automatic cameras in both orders. Include new views in its overlay. Leave its configured extras, UI and input handling intact. |
| PRR B6sa/B6sb | Rebuild valve gear indices and node counts through `buildLodTables`. Preserve solver geometry. Skip the model if the builder fails. |
| Mid Century Boxcars | Keep random bodies attached to moving locators. Exclude the LOD 1 wheels without renaming the original nodes. |

Auto Passenger Cameras can require a `RootNode` even when Swaying Waying adds no cameras.
The adapter can reuse an unnamed, unanimated root in the correct frame.
Otherwise it adds a parent only if all attachment frames remain valid.
Camera generation and overlay updates have separate rollback steps.
Cayde's Track Cant stores indices that the mod cannot safely rebuild.

### Installed-mod sway audit

These dated checks used different installed collections. The counts refer to model files.
Offline checks cannot establish how every combination of mods renders in game.

| Date | Results |
| --- | --- |
| 2026-12-24 | The comparison covered 15,465 files with both camera views. All 11,819 previously adapted files kept their hierarchies, bindings, attachments and camera positions. Another 690 files across 11 packs accepted sway. |
| 2026-12-21 | Of 11,031 files, 10,794 accepted sway, 29 kept their own suspension, 149 were skipped and 53 were outside the rail categories. Six failed validation. |
| 2026-10-25 | Of 4,950 candidates, 2,798 were rail or tram models. Of these, 2,712 accepted sway, 20 kept USRA sway, 40 were empty helpers and 26 were skipped. |

Six Kessel 200 wagons (`mcs_gtw4`) failed transform validation in the December checks.
A node transform must contain 16 finite numbers.
The December fixes added support for 463 files. Of these, 64 used numeric seat references and 383 used numeric particle references.
The other 16 were Class 66 and Köf II locomotives with inconsistent attachment frames across LODs.
A separate check covered 7,604 active LODs on 3,651 models from 24 mods with optional integrations off.
It checked that wheels, bogie frames and skinned connectors stayed outside the body pivots.

The December game log showed sway in LODs 0 and 1 for the following models.

| Model | Files | End of sway range in model data |
| --- | ---: | ---: |
| JR East E257 | 302 | 322 m |
| JR Kyushu White Sonic 885 | 14 | 175 m |
| JR West 681 | 79 | 100 m |

On the 885, the tilting body carries the blinds and wipers. The pantograph and gangways keep their original motion.
On the NSW Mariyung, the body, doors and lights share a pivot. The bogies and gangway bones keep their original placement.

## Render probes

The [curvature probe](native_curvature.md) compares three curvature values.
The [LOD probe](native_lod.md) records the original transformator's output.
Both default to off. Use this procedure with the switch and test case in the relevant guide.

1. Set the selected switch to `true`.
2. Run `scripts/validate.sh --generate`.
3. Restart the game.
4. Follow the [curvature test](native_curvature.md#repeat-the-comparison) or the [LOD test](native_lod.md#repeat-the-camera-test).

### After the capture

1. Copy [`stdout.txt`](../release/docs/en/readme.md#troubleshooting) before the next restart.
2. Set the switch back to `false`.
3. Run `scripts/validate.sh --generate` again.
4. Restart the game before you measure performance.

The [spacing inspector](native_spacing.md) runs separately from the Lua console. It needs no diagnostic build.
