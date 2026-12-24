# Swaying Waying

Swaying Waying adds body motion and optional onboard cameras.
It works with compatible trains, coaches, wagons and trams from the base game and other mods.
The effects are visual. Vehicle performance and the transport simulation stay the same.

**[Guides in all supported languages](release/readme.md)**

- [Player guide](release/docs/en/readme.md) covers settings, [camera modes](release/docs/en/readme.md#onboard-cameras) and [troubleshooting](release/docs/en/readme.md#troubleshooting).
- [Vehicle author guide](release/docs/en/vehicles.md) covers tags, moving parts, levels of detail and the [model checker](release/docs/en/vehicles.md#checking-a-model).
- [Track author guide](release/docs/en/tracks.md) covers track categories, speed limits and transitions at bridges and tunnels.

## Get started

If you use Cayde's Track Cant or James' Reusable US Assets, [check compatibility](#compatibility) first.

1. Enable **Swaying Waying** when you start a game or load a save.
2. Keep **Sway mode** set to **On** for motion that increases with speed.
3. To compare camera views, set **Onboard cameras** to **Both**.
4. In cockpit view, switch between views on a moving train.

**Reload the save after you change a setting.** No other mod is necessary.

## Adjust the motion

- For curve lean alone, leave **Sway mode** on. Set all three axis balances to **Off**.
- Each balance multiplies **Sway intensity**. For example, 2× intensity and 0.5× pitch give 1× pitch before track and vehicle effects.
- To skip curvature checks, set **Curve lean intensity** to **Off** and **Straight / Curve sway** to **100 / 100**.

See the [settings table](release/docs/en/readme.md#settings) for the defaults.

## Compatibility

| Other mod | Compatibility |
| --- | --- |
| **Cayde's Track Cant** (`cayde_devers_1`) | Disable one of the two mods. They are incompatible. |
| **James' Reusable US Assets** | Turn off **Enable Railcar Swaying** in that mod to prevent double sway. |
| Real Track Cant (`devers_1`) | Either load order works. Track cant and body sway work together. |
| Realistic Environment Pro (formerly Just More Weather) | Either load order works with the snow effect. |
| Auto Passenger Cameras (formerly Wagon Cameras) | Either load order works with the automatic views. A later mod that replaces the camera list can remove views. |

The mod preserves compatible wheel, door, pantograph and tilt animations.
Vehicles with [recognised suspension animations](release/docs/en/vehicles.md#custom-transformators-and-attachments) keep their own motion.
Model authors can also disable sway or cameras.

## Troubleshooting

Follow the [diagnostic steps](release/docs/en/readme.md#troubleshooting) to collect a model log.
See the [game log file guide](https://wiki.transportfever3.com/doku.php?id=gamemanual:installation:gamefilelocations#game_log_files) for the location of `stdout.txt`.

## Development

See the [development guide](docs/development.md) for setup, validation and packaging.
The [documentation index](docs/readme.md) also links to the performance notes and native tests.
