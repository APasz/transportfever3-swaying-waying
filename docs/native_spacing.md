# Native carriage spacing

The game exposes carriage offsets through `carriageListSystem`.
Vehicle transformators cannot call `api.engine` to read them.
The mod uses a separate long-wave phase for each carriage by default.
The experimental [`carriageLag` switch](development.md#motion-isolation) uses an estimated spacing of 20 m per carriage position.

In one 20-carriage train, the measured length was 500.808594 m.
The differences between adjacent offsets ranged from 16.295364 to 32.304703 m in magnitude.
Offsets decreased along the list and crossed zero. All carriages reported the same wheel distance.

## Inspect offsets

In a loaded test save, run this command in the Lua console.

```lua
ug_require("apasz_swaying_waying::/swaying_waying/spacing_probe.lua").inspect()
```

To inspect one train, pass its vehicle ID or the ID of a carriage to `inspect(id)`.
Without an ID, the [inspector](../src/swaying_waying/spacing_probe.tl) checks transport vehicles for carriage lists.
The engine rejects direct enumeration of `CARRIAGE_LIST`.

Search [`stdout.txt`](../release/docs/en/README.md#troubleshooting) for `Spacing probe engine`.
Check for a `complete` or `failed` entry.
Each carriage entry gives the vehicle and carriage IDs, list position, offset, signed difference from the previous offset and two reversal flags.
The first difference is zero. The inspector only reads game state.

## Orientation comparison

The community terms describe the effect on the train.
The order that the API reports can stay the same even when the physical order changes.

| Operation | Physical order | Travel relative to each carriage's facing |
| --- | --- | --- |
| Reverse | Same | Changes |
| Flip | Reversed | Same |

The `reversible` setting describes a vehicle's capability.
In the tests, trains with reversible vehicles at both ends reversed. The other train flipped.

Two tests used four carriages each. Both had facing flags `{false, false, false, true}`.
Each train kept the same carriages before and after its operation.

| Observation | Flip | Reverse |
| --- | --- | --- |
| Carriage IDs and API list indices | Same | Same |
| Render `carriagesReversed` and native `Carriage.reversed` | Same | Same |
| Render `landVehicle.reversed` and native `CarriageInfo.reversed` | Same | All flags changed |
| Native offsets | Same | All signs changed |

The inspector labels `Carriage.reversed` as `apiCarriageReversed` and `CarriageInfo.reversed` as `apiListReversed`.
The render observations came from a temporary hook that has since been removed.
The console inspector reports only the native data.

### How the controller uses orientation

The API position starts at 0. The Lua facing array starts at 1.
The [controller](../src/swaying_waying/vehicle/transformator.script.tl) calculates the common direction on each update that uses the long wave.

```lua
local facing = landVehicle.carriagesReversed[positionInCarriageList + 1]
local consistReversed = landVehicle.reversed ~= facing
```

Every carriage gave the same result in each snapshot.
The result stayed `false` for the flip and changed from `false` to `true` for the reverse.

The common direction determines the sign of wheel distance for the long wave.
Individual facing sets the direction of long-wave roll, pitch and section offsets.
Heave keeps its sign. The short and third waves use the original distance.
The separate `axisReversed` flag corrects model axes.

Missing orientation data produces a diagnostic. Wheel distance can reset during a turnaround, so the phase can change abruptly.

## Repeat the comparison

Use a different train for each operation. Include carriages that face opposite directions where possible.

1. Let the train move briefly.
2. Pause the game.
3. Run the [spacing inspector](#inspect-offsets).
4. Resume the game.
5. Reverse or flip the train.
6. Repeat steps 1–3 without changing the carriages.
7. Compare the carriage IDs before you compare offsets and flags.
8. Save the log before you restart the game.

## Disabled custom state bridge

**Do not use `makeCustomEntityUpdateStateCmd` on a carriage without `CUSTOM_STATE`.**
The command requires an existing component. In the native test, the missing component caused a fatal assertion in `GetComponentDataIndex` on the simulation thread.
Lua `pcall` cannot catch this asynchronous failure.

The [disabled bridge](../src/swaying_waying/spacing_bridge_probe.tl) keeps the old `test` and `clear` entry points.
Both raise a Lua error before any game API call. This prevents old console commands from repeating the crash.
