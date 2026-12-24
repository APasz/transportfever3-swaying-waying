# Swaying Waying — Player guide

[🌐 Languages](../../readme.md) · [Vehicle author guide](vehicles.md) · [Track author guide](tracks.md)

The mod adds sway, outward lean in curves and optional cameras to trains, coaches, wagons and trams. It does not change vehicle performance. Enable the mod when you start a game or load a save. **Reload the save after you change a setting.**

## Settings

| Setting | Default | Effect |
| --- | --- | --- |
| Sway mode | On | **Off** stops sway and curve lean. |
| Onboard cameras | Disabled | Choose a view for each compatible vehicle. |
| Sway intensity | 1× | Scale all three axes (0.25× to 2×). |
| Roll balance | 1× | Side-to-side rocking (off to 2×). |
| Pitch balance | 1× | Front and rear tilt in opposite directions (off to 2×). |
| Heave balance | 1× | Vertical movement of the whole body (off to 2×). |
| Curve lean intensity | 1× | Outward lean, independent of sway (off to 2×). |
| Straight / Curve sway | 100 / 100 | Percentage of sway on straight track and on curves. |
| Curve sampling interval | 1 m | Distance between curvature checks. |
| Track influence | 100% | Effect of track quality on strength and rhythm (off to 150%). |
| Track sampling interval | 5 m | Distance between track quality checks. |
| Vehicle variation | Normal | Effect of comfort and maintenance. |
| Detailed model logging | Off | Log the moving parts at each level of detail (LOD). |
| Memory usage | Standard | Number of carriage histories to keep. |

Below 5 km/h in either direction, sway and lean gradually stop. **On** starts at 5% at 5 km/h. The default profile reaches full strength at 120 km/h. **Speedless Sway** targets full strength from 5 km/h. Sway still follows distance and lean still depends on speed.

Each axis balance multiplies **Sway intensity**. For lean alone, leave **Sway mode** on and disable the three axes.

**100 / 0** keeps full sway on straight track and removes it on curves with a radius up to 1,000 m. **0 / 100** reverses the effect. Gentle curves blend the two values. The mod averages curvature over 40 m ahead and 40 m behind the vehicle. Opposite bends can cancel. Missing curvature gives normal sway without lean.

Short intervals follow changes closely. Long intervals save CPU time but can cause visible steps. Both controls offer Frame / 1 m / 3 m / 5 m / 10 m / 15 m.

At default settings, 160 km/h track gives normal sway. A 100 km/h limit increases it by 25%. A 350 km/h limit reduces it by 30%. Turning off **Vehicle variation** removes passenger comfort and maintenance effects. Vehicle tags still apply.

## Onboard cameras

| Mode | Available views |
| --- | --- |
| Disabled | Keep existing cameras only. |
| Stable | Follow the vehicle without added sway. Gradients and native tilt can still affect the view. |
| Sway | Follow the moving body. Requires sway. |
| Both | Compare both views at the same position at rest. With sway off, only the stable view is available. |

The mod keeps existing cameras and reuses matching views. It selects a crew seat or, if necessary, an existing camera.

Extra modes such as **Both + Extra** try a crew seat, a passenger seat, an existing camera and then an exterior view. The exterior camera faces forward near the rear, 0.5 m above the vehicle and its load. The mod skips unsafe views.

## Compatibility

- **Cayde's Track Cant** is incompatible. Disable one mod.
- In **James' Reusable US Assets**, turn off **Enable Railcar Swaying** to avoid double motion.
- Real Track Cant, Realistic Environment Pro and Auto Passenger Cameras are optional. Either load order works. Other mods can replace the camera list.

## Troubleshooting

- Sway can stop at distant LODs. Graphics settings affect the switch distance. Authors can also disable motion or cameras.
- For wagons without a cab, try **Both + Extra**.
- If the log reports a history limit, increase **Memory usage** if possible.

Enable **Detailed model logging**. Reload the save. Search `stdout.txt` for the `.mdl` path. Before restarting, copy the log from `crash_dump` in the game's userdata folder. After a crash, use the timestamped copy. Include the vehicle, settings, steps and log in your report.
