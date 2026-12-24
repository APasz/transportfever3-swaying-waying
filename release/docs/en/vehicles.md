# Swaying Waying — Vehicle author guide

[🌐 Languages](../../README.md) · [Player guide](README.md) · [Track author guide](tracks.md)

Most vehicles work automatically. Keep your metadata and original transformator. Your model can load without Swaying Waying. The examples show fields to add to existing tables.

## Feature tags

Add tags to `metadata.transportVehicle.filterTags` in the `.mdl` file. Keep existing tags.

```lua
filterTags = { "default", "swaying_waying_none" },
```

| Tag | Effect |
| --- | --- |
| `swaying_waying_none` | Leave the entire model unchanged. This tag takes priority. |
| `swaying_waying_only_camera` | Keep the original motion. Ignore sway options and allow stable cameras only. |
| `swaying_waying_no_camera` | Allow sway without added cameras or camera labels. |

Combining the last two tags disables both features. Player settings still apply. With cameras only, **Stable** and **Both** allow stable views, including Extra variants. Existing cameras remain.

## Vehicle response

Combine one strength tag with one profile. Conflicting tags in either pair cause a warning. The mod ignores that pair.

```lua
filterTags = { "default", "swaying_waying_smoother", "swaying_waying_slow" },
```

| Strength tag | Multiplier |
| --- | --- |
| `swaying_waying_rougher` | 1.25× |
| `swaying_waying_smoother` | 0.7× |

| Profile tag | Start of increase (km/h) | Full strength (km/h) | Short wave (m) | Third wave (m) |
| --- | --- | --- | --- | --- |
| `swaying_waying_quick` | 5 | 90 | 30 | 73 |
| Default | 8 | 120 | 40 | 97 |
| `swaying_waying_slow` | 18 | 160 | 56 | 137 |

With **On**, strength stays at 5% from 5 km/h to the start speed. It then increases to full strength. **Speedless Sway** skips the increase. All profiles keep a 65 m long wave.

At normal variation, `metadata.transportVehicle.comfortFactor` values of 0, 0.5 and 1 give factors of 1.1, 1 and 0.9. Only cargo entries that explicitly include `PASSENGERS` qualify. Missing, automatic (−1) or invalid values give 1. Availability dates have no effect.

Maintenance ranges from 0.95 in the best condition to 1.1 in the worst. The mod scales each automatic factor's difference from 1 before multiplying them. Strength tags always apply in full.

| Vehicle variation | Scale |
| --- | --- |
| Off | 0% |
| Reduced | 50% |
| Normal | 100% |
| Enhanced | 150% |
| Strong | 200% |

## Selecting a single body

Add `swayingWaying` to `metadata`. Set `group` to a node name. It must occur exactly once in each active level of detail (LOD).

```lua
swayingWaying = {
    sections = {
        { group = "body", lag = 0.0 },
    },
},
```

Only listed groups and eligible descendants move. If any required section fails in one active LOD, the model stays unchanged.

## Articulated vehicles and tenders

Give each independent body a section.

```lua
swayingWaying = {
    skipFromLod = 2,
    wheelbase = 12.0,
    sections = {
        { group = "engine_body", lag = 0.0 },
        { group = "tender_body", lag = 8.0, wheelbase = 8.0 },
    },
},
```

- Use 1–32 consecutive entries starting at 1. Sections cannot nest or share names or aliases.
- Set `lag` to a finite distance of 0 m or more. Use 0 at the front. A lag of 8 m samples motion 8 m behind. The long wave accounts for facing. Sections share curve lean.
- Use `wheelbase` for the distance between supports (2–30 m). This optional value affects pitch and heave. A section value overrides the model value. If both are absent, the mod checks the fake bogie positions. It then tries 65% of the model length within the limits. The last fallback is 10 m.

Automatic sections need consistent body groups across active LODs. Each group needs at least two supports. The outermost supports must span 2–30 m. The midpoints of adjacent spans must be at least 2 m apart. Otherwise suitable groups can share sway.

## Names by LOD

Use a non-empty `groupsByLod` map for different names. Only existing LODs are valid. The first is 0.

```lua
swayingWaying = {
    skipFromLod = 2,
    sections = {
        {
            group = "body",
            lag = 0.0,
            groupsByLod = {
                [0] = "body_high",
                [1] = "body_medium",
                [2] = "body_low",
            },
        },
    },
},
```

Omitted LODs use `group`. With a complete map this can be a logical name. Include inactive LODs if attachments need unanimated anchors.

## Pivot and axes

The default pivot uses the group's X and Y in model coordinates. Model bounds determine Z. To change the pivot, supply three finite coordinates in metres from the model origin. One pivot applies to all LODs.

```lua
swayingWaying = {
    sections = {
        {
            group = "offset_body",
            lag = 0.0,
            pivot = { x = 4.0, y = 0.0, z = 0.8 },
        },
    },
},
```

With `axes = "model"`, X runs along the vehicle, Y across it and Z up. The mod compensates for rotation, reflection and scale. For local orientation use `axes = "group"` with orthogonal axes. The pivot stays in model coordinates. Transforms must be affine and invertible.

## Fixed parts

Select `body`. Place other fixed mechanisms outside it. Branches containing axles listed in `metadata.railVehicle.config.axles` stay fixed.

```text
RootNode
  body
    body_mesh
    windows
    doors
  bogie_front
  bogie_rear
  fixed_mechanism
```

Other children inherit motion. Select the body directly if its parent also contains the axles. An empty named locator can move if it has no children or animations.

For automatic detection, put the tilting body beside the bogies. Attach rigid geometry and accessory skins directly to it. Each skin needs an animated bone. Use only leaf bones without meshes or separate placements. Keep gangways outside. Adjacent couplers move independently.

## Sway range

`skipFromLod` gives the first LOD without sway. Use an integer from 1 to the number of LODs. This works with or without sections. A value of 2 includes LODs 0 and 1. The mod keeps longer callback ranges. Before extending a custom transformator, check every extra LOD.

Automatic selection uses the `visibleTo` boundary nearest 500 m, with a minimum of 350 m. Ties favour the shorter distance. If all boundaries are below 350 m, all LODs qualify. Invalid or missing distances use LOD counts. Automatic selection respects custom limits.

For skinned gangways the mod can omit trailing LODs without axles. The rest must agree on the body and bogie and axle counts. Explicit limits remain strict. Visibility distances never change.

## Custom transformators and attachments

Keep named references. New pivots can invalidate cached indices. The mod forwards update, particle and model emission callbacks with their parameters. Unresolved callbacks prevent adaptation.

The mod preserves known suspension animations if they occur in every active LOD. USRA uses `sway` and `tender_sway` with `::/vehicle/shared/ani/tilt.ani`. AM415 uses `am_lift`, `am_pitch` and `am_roll` with matching `ani/am_*.ani` files. Use the camera-only tag to allow cameras.

Numeric references in `seatProvider.seats[].group`, `particleSystem.emitters[].child` and `cameraConfig.positions[].group` use preorder traversal. The original root of LOD 0 has index 0. Each target needs a unique name. Numbers in `cargoEntry.seats` index the seat list from 0. Avoid gaps.

Use the same camera anchor name in every LOD. A shared anchor across body mesh variants needs identical rigid frames without separate placement, animation or name conflicts.

For emitted bodies, use two arrays in each `metadata.transformatorConfig.params.randomGroups` entry. List resource names in `models` and parent names in `locators`. Keep both arrays free of gaps. A non-empty model list counts as body content. Only these locator references follow the moving attachments automatically.

## Configuration errors

Check `stdout.txt` for the model and field. Unknown fields and invalid values prevent adaptation. Reserve `metadata.transformatorConfig.params.swayingWaying` for the mod.

| Log text | Action |
| --- | --- |
| `swayingWaying.sections[2].lag must be a finite distance >= 0 metres (got nil)` | Set the second section's lag. |
| `swayingWaying.sections[1] group 'body_medium' must occur exactly once in LOD 1 (found 0)` | Check spelling and case in the second LOD. |
| `has no movable body content` | Check for fixed axle branches. |

## Checking a model

Run these commands from the root of the [source repository](https://github.com/APasz/transportfever3-swaying-waying) with Python 3.10+ and Lua 5.2+. Typed resources require `tl`. The game package contains no checker.

```sh
python3 scripts/check_game_models.py /path/to/my_mod/content/vehicle/train/example.mdl --strict --verbose
```

```sh
python3 scripts/check_game_models.py /path/to/my_mod --dependency /path/to/required_mod --strict
```

- Omit the target for base game models. A mod directory needs `mod.json`.
- For a standalone file, use `--namespace` if necessary. Repeat `--dependency` for other resource providers.
- Select the game with `--game-dir` or `TPF3_GAME_DIR`. Use `--verbose` for LOD details.

The checker fails on load errors, changes to geometry or materials at rest, or no rail models. `--strict` also rejects warnings and skipped rail models. Explicit exclusions, camera-only models and known suspension pass. The checker does not generate cameras.

Test both directions and LOD changes in game. Check wheels, articulation, doors, seats, labels, particles and cameras with the intended mods.
