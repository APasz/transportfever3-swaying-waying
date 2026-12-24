# Runtime LOD investigation

**The mod sets the [sway and callback limits](../release/docs/en/vehicles.md#sway-range) when it loads a model.**
The transformator has no documented input for the current level of detail (LOD) or camera distance.
A transform count alone cannot reliably identify the visible LOD.

A model can stop showing sway while its original animations still need updates.
The wrapper preserves the longer callback range in that case.
It does not try to switch off its calculations by inspecting the original animation output.

## What the interface exposes

The investigation checked two files in the game installation.

- `api/tealdef/api/type/transformator.d.tl`
- `base/tealdef/scripts/transformator_util.d.tl`

`TransfOutput:getUserTransfs()` and `getAnimationStates()` expose the original callback's output.
Neither identifies the rendered LOD. Different LODs can have the same number of nodes.
Other wrappers can also change the output. Inspecting that output on every callback would add work.

## Paused camera test on 18 October 2026

The test recorded 125 samples from ten Lua contexts between 21:34:05 and 21:36:21 UTC.
All contexts observed vehicle 6615 and leading carriage 7149 at game time 3,452,000 ms.
The model was `::/vehicle/train/china_df5/china_df5.mdl`.

An offline check of the same model gave these node counts.
The last column counts samples with that many transforms.

| LOD | Model visibility | Nodes after adaptation | Sway | Callback | Matching samples |
| --- | --- | ---: | --- | --- | ---: |
| 0 | 0–100 m | 29 | Yes | Yes | 85 |
| 1 | 100–400 m | 22 | Yes | Yes | 40 |
| 2 | 400–1,600 m | 4 | No | No | 0 |

The model kept its original `skipFromLod = 2`. Both observed counts match LODs with callbacks.
The capture did not record camera distance. It cannot confirm the actual switch distance.
Graphics settings can change that distance.

All samples had the same 18 original animation names and `instIndex = 0`.
The parameter table had no LOD field. Lua could not enumerate some nested native values with `pairs`.
The log showed no probe or motion failures.

### Models with a longer callback range

With default settings, 164 of 166 base game rail and tram models had matching sway and callback limits.
Two models kept longer callback ranges.

| Model | LODs with sway | LODs with callbacks | End of sway in model data |
| --- | --- | --- | ---: |
| CarGoTram | 0–1 | 0–2 | 400 m |
| Changchun 3000 | 0 | 0–1 | 434.306 m |

The DF5 test cannot establish when to skip calculations for these two models.
A separate runtime cutoff needs a reliable, inexpensive LOD signal and a test on a model with a longer callback range.

## Distance comparison on 20 October 2026

The scan compared [`model_policy.lodCount`](../src/swaying_waying/model_policy.tl) with two alternative policies.
The standard policy targets 500 m and excludes boundaries below 350 m.
Neither alternative changed the original visibility distances or shortened existing callback ranges.

The scan included 166 base game models and 2,349 model resources from 111 mods.
It excluded 2,126 decorative or non-vehicle resources and eight empty menu models.
For duplicate mod IDs and paths, the local development copy took priority.
Separate paint variants and vehicle sections each counted as one resource.

| Target / minimum | Catalogue | Earlier end of sway | Earlier end of callbacks |
| --- | --- | ---: | ---: |
| 350 m / 350 m | Base game | 0 of 166 | 0 of 166 |
| 350 m / 350 m | Mods | 0 of 2,349 | 0 of 2,349 |
| 200 m / 100 m | Base game | 162 of 166 | 12 of 166 |
| 200 m / 100 m | Mods | 1,780 of 2,349 | 745 of 2,349 |

The 350 m target selected the same boundaries as the standard policy throughout this catalogue.
For example, both targets choose 400 m from boundaries of 100, 400 and 1,600 m.

The 200 m test also lowered the minimum.
With this policy, 154 base game and 1,209 mod resources retained callbacks beyond the sway limit.
Only models that need new or extended callbacks for sway can save those callbacks with a shorter range.

These counts describe model files before all compatibility checks.
They cannot predict CPU time or frame rate in a save. Neither alternative is a player setting.

## Repeat the camera test

Use the [render probe procedure](development.md#render-probes) with `LOD_PROBE_ENABLED` in [`lod_probe_config.tl`](../src/swaying_waying/lod_probe_config.tl).

1. Enable **Detailed model logging** before you load the test save.
2. Load a save with an adapted train.
3. Pause the game to freeze the wheel and door animations.
4. Focus on the leading carriage at close range.
5. Zoom out past the sway limit. Pause for several seconds at each distance.
6. Zoom back in.
7. Repeat steps 5 and 6 for 30–60 seconds.
8. Match the model path in the `LOD probe` samples to its detailed LOD report.
9. Follow the [steps after the capture](development.md#after-the-capture).

### Read the trace

Each Lua context selects its first adapted carriage at list position 0, even when stationary.
The [probe](../src/swaying_waying/lod_probe.tl) samples the first callback and every 64th callback after that, up to 48 samples.
It runs after the original callback and before the mod adds motion.

- `LOD probe begin` identifies the context, vehicle, carriage and model.
- `LOD probe inventory` lists accessible keys, scalar values and model metadata.
- `LOD probe sample` records the callback count, game time, transform counts by type, animation names and dynamic input fields.
- `LOD probe complete` marks the sample limit. The probe stops calling the output getters.

A failed getter produces `unavailable` and a warning. An unexpected observer failure disables that observer.
The probe adds no track queries and makes no changes to animation output.
