# Native curvature investigation

**The mod uses `getAverageCurvature(40, 40)` for curve lean and sway on curves.**
The supplied `currentInfo.railVehicle.curvature` changed too abruptly in the tests.
In some locations it would have reversed the direction of lean.

The [curve response](../src/swaying_waying/curve_response.tl) uses 40 m of track ahead of the carriage and 40 m behind it.
The default interval is 1 m. **Frame** requests a new average on every update that needs curvature.
The diagnostic probe is off by default.

## Inputs

| Log field | Source | Meaning |
| --- | --- | --- |
| `supplied` | `currentInfo.railVehicle.curvature` | Value from the current render input |
| `previousSupplied` | `previousInfo.railVehicle.curvature` | Previous value, if available |
| `average40` | `getAverageCurvature(40, 40)` | Value used by the controller, including a cached value between samples |
| `point` | `getVehicleEdgeInfo(0).curvature` | Additional query at offset zero when the probe logs a sample |

The installed `api/tealdef/api/type/transformator.d.tl` and [API reference](https://wiki.transportfever3.com/script-doc/api/type/transformator.html) identify the supplied field as a number.
They give no sampling position, sign convention, units or averaging rule.
A search of 1,092 base content archives found no reads of this field in Lua or Teal scripts.
The game's tilting train used `transformator_util.calculateTilt` with an 80 m window on each side.

## Evidence from 18 October 2026

Both captures used ten Lua contexts and sampled positions 0, 2, 4 and 6 of a seven-carriage train.
The vehicle ID was 6615 in both captures, but the carriage IDs changed between them.
The logs contained no probe or curvature query failures.

| Capture (UTC) | Samples | Distinct carriage and game time pairs | Carriage IDs |
| --- | ---: | ---: | --- |
| 20:16:39–20:20:05 | 10,240 | 8,386 | 7239, 7377, 7379, 7381 |
| From 20:31:50, with offset check at 20:34:02 | 9,217 | 7,981 | 7149, 7433, 7435, 7437 |

### First capture

All sampled carriages faced forward and ran forward.
At each of the 2,628 game times with multiple carriages, the supplied values differed between carriages.
Duplicate observations from separate contexts agreed.

At game time 3,006,865 ms, carriage 7239 travelled at 12.35 m/s.
The supplied curvature was −0.01608. The point query gave +0.01820 and the average gave +0.01257.
The sign difference would have changed the lean direction.

The table shows the estimated shift in wheel distance for the same curve features relative to position 0.

| Carriage position | Point query | Supplied field |
| --- | ---: | ---: |
| 2 | 49 m | 97 m |
| 4 | 103 m | 203 m |
| 6 | 150 m | 299 m |

The fit used 1 m steps from 0 to 350 m and linear interpolation across gaps of at most 15 m.
It excluded data before 2,950,000 ms because wheel distance had reset.

At 1x lean, the median absolute target difference was 0.0025°. The 95th percentile was 1.331° and the maximum was 2.938°.
These values compare targets before damping. The observations have uneven time intervals.

The first offset check at 20:27:22 UTC found different carriages under the same vehicle ID.
Only the second capture permits a direct comparison with measured carriage spacing.

### Second capture with matched offsets

The inspector confirmed the four sampled IDs. The train was 167.053009 m long.
Its first and last carriage centres were 149.393006 m apart.
Carriage 7433 faced backwards. The other sampled carriages faced forwards.

| Run and carriage positions | Measured centre spacing | Point query shift | Supplied field shift |
| --- | ---: | ---: | ---: |
| Forward, 4–6 | 48.250603 m | About 48.5 m | About 96 m |
| Reverse, 2–4 | 52.691799 m | About 52.5 m | About 106 m |

The point query matched the measured spacing closely.
The supplied values aligned at about twice that spacing in both directions.
The first and last supplied signals also aligned near 299 m.
This suggests different sampling positions. The logs cannot establish the cause inside the engine.

The analysis used these conditions.

- Forward run from 3,460,100 to 3,630,000 ms. Reverse run from 3,638,400 to 3,770,000 ms.
- Moving samples with the same [train direction](native_spacing.md#orientation-comparison) and no distance reset within each run.
- Shifts in 0.5 m steps with at least 50% reference overlap. Linear interpolation excluded gaps above 15 m.
- Absolute shift distances in the table. Reverse shifts were negative. Neither fit required a curvature sign change.

One duplicate key for carriage 7149 at 3,452,000 ms had different wheel distances and slightly different supplied values.
Both queries agreed. This paused observation fell outside both runs.

## Repeat the comparison

Use the [render probe procedure](development.md#render-probes) with `CURVATURE_PROBE_ENABLED` in [`curvature_probe_config.tl`](../src/swaying_waying/curvature_probe_config.tl).

1. Enable curve lean. Set **Curve sampling interval** to **Frame** for a fresh average at or above 5 km/h.
2. Load a save with one moving train of at least two carriages. Include a rear-facing carriage if possible.
3. Follow the train through straight track, a curve entry and exit, and an S-curve for about 30 seconds.
4. Pause the game before you change the train.
5. Run the [spacing inspector](native_spacing.md#inspect-offsets) to record native offsets.
6. Match the vehicle and carriage IDs in the `Curvature probe` and `Spacing probe engine` entries.
7. For a reverse test, capture a separate run. Keep the carriage membership fixed.
8. Follow the [steps after the capture](development.md#after-the-capture).

### Read the trace

Each context selects its first moving, adapted rail train with at least two carriages.
The [probe](../src/swaying_waying/curvature_probe.tl) follows up to four positions, including both ends.
It logs `begin`, then up to 256 samples per carriage at least 100 ms of game time apart.
A `complete` entry marks the limit for each carriage.
A pause stops new samples. A clock rewind allows another sample without resetting the limit.

Each sample includes IDs, position, count, time, wheel distance, speed, reversal and facing.
`frames`, `suppliedChanges` and `averageChanges` count callbacks and changes since the previous sample.
`unavailable` means the probe has no value. A measured zero appears as zero.

The observer runs after motion output. It reuses the controller's average and queries only the point value.
An unexpected observer failure disables the observer in that context.
The extra queries and logging make this build unsuitable for performance measurements.

For a future comparison, check sign and scale on a constant-radius curve.
Use transitions to check sampling position, delay and smoothness.
Test trams separately. Measure query cost with diagnostics off before making a performance claim.
