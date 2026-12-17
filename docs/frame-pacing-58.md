# Frame pacing #58

Baseline: `3af584d4cd711a97bd3d2d527cae56b6a7071a12` (test + current #52 head).
This branch is a partial implementation, not a verified 60 FPS claim. Keep the issue open until the combined art/interiors build passes hardware measurements.

## Run locally with a real renderer

```sh
godot --path . --rendering-method gl_compatibility --script res://tools/yard_perf.gd -- scenario=central seconds=60 warmup=10 repeats=3 capture=/tmp/central.png
godot --path . --rendering-method gl_compatibility --script res://tools/yard_perf.gd -- scenario=raid wide seconds=60 warmup=10 repeats=3
```

Scenarios: home, expanded, flooded, central, graveyard, ridge, cabin, bike, loader, raid, menu. Default samples are fixed-view render fixtures (simulation paused; animation may continue), not scripted travel or an entire night. Add `live` to enable simulation and autosaves; the scene can evolve. `fast` selects Fluidez, `wide` landscape, `hidpi` a larger portrait window. `quick` uses 10 warmup and 16 sampled frames for software CI only. Save files are isolated and cleaned. No headless FPS claims.

Reports include wall-clock frame intervals (not CPU/GPU attribution), p50/p90/p95/p99, slowest 1% mean FPS, missed budgets, drawing statistics, Godot static memory, node counts, startup and hardware metadata. Static memory is not process RSS or browser heap. CI records three short repetitions at both commits and screenshots for review; a 35% relative p50/p95 regression fails the software smoke job. This is intentionally not an absolute FPS gate.

## Changes so far

- Hoist invariant bag mass/capacity and day/vehicle eligibility out of resource scans. Preserve stock, zone, tool and pickup/tie conditions.
- Schedule combat canvas redraw only while an effect is visible, plus one clearing draw on exit.
- Preserve quality presets, autosave, camera and gameplay rules. No unmeasured LOD or particle reduction.

## Outstanding acceptance

- Review actual CI artifacts and run the complete suite; do not merge on a failed or missing check.
- Rebase/update after #52, #53 and other art changes and repeat all comparisons.
- Real desktop and iPhone Safari in both orientations: 10 s warmup / 60 s / 3 repetitions per route; record OS, browser, refresh, viewport, CPU/GPU, memory, timings. Capture movement, transitions, all eight interiors, pump, waves/bosses, merchant, videos, long thermal/memory test and save stutter. Existing fixtures are only a subset.
- Capture matched screenshots and footage, verify visual and interaction fidelity, profile CPU/GPU independently, optimize measured bottlenecks and repeat. No result or screenshot is claimed until it exists.
