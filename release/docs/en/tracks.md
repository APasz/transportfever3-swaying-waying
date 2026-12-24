# Swaying Waying — Track author guide

[🌐 Languages](../../readme.md) · [Player guide](readme.md) · [Vehicle author guide](vehicles.md)

Track quality changes sway strength and rhythm. The track works without Swaying Waying. No import or dependency is necessary.

## Track categories

Add a category to the top-level `categories` array in the `.street.lua` file. Keep existing entries.

```lua
categories = { "tracks", "swaying_waying_rougher" },
```

| Category | Effect |
| --- | --- |
| `swaying_waying_rough` | Set the factor to 1.25. |
| `swaying_waying_smooth` | Set the factor to 0.7. |
| `swaying_waying_rougher` | Multiply the automatic factor by 1.25. |
| `swaying_waying_smoother` | Multiply the automatic factor by 0.7. |

Fixed values take priority over multipliers. Two fixed values cause a warning and restore the automatic factor. Conflicting multipliers have the same effect if no fixed value applies.

## Automatic response

At 100% track influence, untagged track uses these values. The mod interpolates between speed limits.

| Limit (km/h) | Factor | Short wave | Long wave | Third wave |
| --- | --- | --- | --- | --- |
| ≤ 100 | 1.25× | 64% | 16% | 20% |
| 160 | 1× | 52% | 28% | 20% |
| ≥ 350 | 0.7× | 36% | 44% | 20% |

**Track influence** scales differences from the 160 km/h response, including category effects. **Off** gives that response everywhere. Above 100%, differences increase. The combined track and vehicle factor stays between 0.35 and 2.

The mod smooths changes over distance without resetting wave phases. Curve lean depends on speed and curvature separately.

## Bridges and tunnels

The vehicle remembers the last normal track. A bridge or tunnel category overrides the line category. Multipliers use the original speed factor. Without history, the mod checks both directions and prefers the higher limit. It retries failed searches after 100 m while still checking the current track.

## Test the track

1. Compare tagged and untagged sections at the same speed and limit.
2. Set **Track influence** to 100%. Reload the save.
3. Cross a boundary in both directions. Check the transition into a tunnel or onto a bridge.
4. Repeat with track influence off. The difference should disappear.
