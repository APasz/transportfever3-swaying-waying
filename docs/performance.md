# Motion performance

**Memory usage** controls how much history the mod retains.
The two sampling intervals control how often the mod asks the game for track data.
These settings affect different parts of the calculation.

## Memory budgets

Each Lua context has a carriage history cache and a track history cache.
The entry limit applies to **each** cache. The game can run several contexts.
The presets do not limit total game memory.

| Preset | Entries per cache | Inactivity before expiry | Shared wave calculations |
| --- | ---: | ---: | --- |
| Low | 2,048 | 10 s | No |
| Standard (default) | 8,192 | 60 s | Yes |
| High | 32,768 | 5 min | Yes |

The caches use game time. Each protects entries used in the last second.
A full cache can replace the least recently used unprotected entry.
Each new time step removes up to eight expired entries per cache. A lookup also removes an expired entry.
If the clock moves backwards, the caches discard their histories.

If all entries are protected, the mod logs a warning for the affected cache.

- **Carriage history budget reached** means additional carriages use temporary storage. They retain no damping or curvature history between updates.
- **Track history budget reached** means additional carriages use the neutral track response. The mod skips track quality queries for them.

If either warning appears, select a higher preset if available. Reload the save.
A higher preset does not increase the configured sway strength.

### Measured memory use

A Lua 5.2.4 test filled both caches with single-section carriages, one model and normal track.
The moving case used all axes and trains of 100 carriages.
The table shows additional Lua memory after garbage collection in one context.

| Preset | Basic histories | Moving carriages with warm caches |
| --- | ---: | ---: |
| Low | 5.6 MiB | 10.8 MiB |
| Standard | 22.4 MiB | 57.1 MiB |
| High | 89.8 MiB | 228.4 MiB |

These measurements exclude shared modules and native game memory.
The number of sections, active axes and distribution of carriages across contexts affect actual use.

## Sampling and suspension

The [controller](../src/swaying_waying/vehicle/transformator.script.tl) calculates the response once per carriage before it processes the sections.

| Input | Default interval | What happens between samples |
| --- | --- | --- |
| Curvature | 1 m | The mod reuses the average over 40 m ahead and behind. It updates speed, orientation and damping. |
| Track quality | 5 m | The mod smooths strength and wave weights over distance with a 30 m exponential length scale. |

**Frame** requests new data on each update that needs it.
The mod skips curvature queries below 5 km/h. It takes a new sample on restart or after a clock rewind.
**Track influence** set to **Off** stops track quality queries independently of curve sampling.

Sway strength and curve lean use a critically damped response with a 0.15 s response parameter.
From rest, the response reaches about 95% of a step change in 0.36 s of game time.
Both calculations share one exponential. A pause holds the response. A new history starts at the current target.

### Settled vehicles below 5 km/h

Below 5 km/h, the suspension first returns to neutral in either travel direction.
Once both responses and their velocities settle, the controller sends neutral animation times directly.
It skips track, maintenance, speed and wave calculations. The original transformator still runs.
The damping clock stays current so the vehicle can start to sway gradually after a long stop.

## Motion calculations

Each carriage has a repeatable phase for three waves. The [vehicle profile](../release/docs/en/vehicles.md#vehicle-response) sets the nominal wavelengths.
The long wave accounts for [travel direction and carriage orientation](native_spacing.md#orientation-comparison).
Track quality changes the weights of the waves without resetting their phases.

The front and rear supports sample the same vertical profile.
Their mean gives heave. Their height difference divided by the wheelbase determines pitch.
The mod uses both heights even when only one vertical effect is active.

| Motion | Base limit before multipliers | Final animation limit |
| --- | ---: | ---: |
| Roll | ±1.2° | ±8° including curve lean |
| Pitch | ±0.2° | ±1° |
| Heave | ±2 cm | ±10 cm |
| Curve lean | ±1.5° at 1x | Included in roll |

Track and vehicle factors multiply the sway axes. Curve lean has its own intensity.
The mod adds lean to roll before it limits the combined angle.

### Irregular profiles

The [irregularity module](../src/swaying_waying/irregularity.tl) uses separate seeds for lateral motion, vertical motion and short-wave spacing.
The same seed and position give the same result in each context.
This simulates variation in the ride. It does not measure defects in the track.

- **Amplitude.** The fine and broad cells span half and twice the nominal short wavelength (20 m and 80 m for the default profile).
  Quintic interpolation keeps slope and curvature continuous. The variation reaches 10% of the normalised range at most and decreases near the limits.
- **Spacing.** A phase shift of up to 0.08 cycles varies over two and eight short wavelengths.
  Local wavelength stays within approximately 90–112.5% of nominal. The phase shift cannot accumulate over distance.

The mod stores six sets of coefficients for the centre and the two supports.
It updates them when the seed or cell changes. With **Roll balance** off, it skips the lateral samples and centre sine.

## Shared waveform calculations

Standard and High can reuse distance calculations for a train with at least 20 carriages.
This requires pitch or heave, retained history and repeated distance coordinates in the same Lua context.
The raw and signed distances must match for the same train and profile.
Otherwise the evaluator calculates waves directly.

Each carriage keeps its own phase, facing, section offsets, support geometry and suspension response.
The evaluator applies the current track weights after it retrieves the cached coefficients.
Sharing works in both long-wave phase modes. It does not depend on which carriage updates first.

| Active effects | Direct trigonometric calls per section | Calls after sharing starts |
| --- | ---: | --- |
| All axes, with irregularity | 7 | 4 per matching distance pair and profile, plus 3 per section |
| All axes, without irregularity | 6 | 6 per matching distance pair and profile |
| Roll only, all waves | 3 | Direct calculation |
| Settled motion | 0 | None |

These counts exclude initial phase and geometry calculations. A disabled wave adds no distance-dependent trigonometric calls.

## Standalone benchmark

Run the benchmark from the repository root. The optional first argument sets the frame count. The default is 120.

```sh
lua scripts/benchmark_motion.lua 120
```

For a comparison with an earlier evaluator, supply a compatible motion module as the second argument.

```sh
lua scripts/benchmark_motion.lua 250 /path/to/baseline-motion.lua
```

The [benchmark](../scripts/benchmark_motion.lua) prints the generated `carriageLag` mode.
It uses 1,000 carriages and reports median CPU time from three runs.
A ratio below 1 means the candidate took less CPU time.

- The stationary test compares the full controller path with the shortcut for settled carriages.
- Moving tests compare direct evaluation with the normal selection of direct or shared calculations.
  They check separate roll, pitch and heave checksums after warming the caches.
- The steady tests use 1, 7, 20 or 100 carriages per train in one or ten Lua contexts.
  Additional tests use changing track weights or roll alone.

The contexts run in sequence. The benchmark excludes native query costs, rendering, engine scheduling and game frame rate.

### Interpreting earlier measurements

In a Lua 5.2.4 test with 120 frames and independent phases, variable spacing increased full-axis time from about 0.33 s to 0.50–0.51 s.
Roll alone increased from 0.158 s to 0.219 s.
A later five-run comparison saved about 0.9 ms per 1,000-carriage update by skipping lateral work when roll was off.

A separate 10 km check used three seeds and all three profiles.
The root mean square strength changed by less than 0.2% on each axis after the spacing change.
Nearly 3,000 complete short waves measured 94.6–105.5% of nominal length.

An earlier 250-frame test with experimental carriage lag measured a 62% reduction for settled vehicles.
Sharing saved 4–13% for trains of 20 or 100 carriages in that test.
Small trains and roll-only cases took about 2–3% longer than the direct reference.
Results vary with the interpreter, phase mode and distribution of callbacks.
