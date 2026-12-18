# Scrapyard #58 · pilot for the combat canvas only

## Inputs and result boundaries
- A: exact Test commit f2ce9681e042a68abfff5a6aff0b311cd96cf4f9.
- B: that commit with the single independently approved redraw patch.
- Both: byte-identical verified night fixture/tools/measurement script. Save
  546fa7adee51090b256e46764cc3262b1f224624779a3a919d50939b50d31925,
  day 3, actual cot and guard at 1×, no injected enemy/effect or clocks advanced
  by the test. Actual swipe must reproduce the runner, HP 3→1 and five combat
  energy. It checks natural effect expiry and that the interactive same night
  persists. The approved independent fixture proved full natural dawn; the
  timing pilot deliberately stops shortly after the quiet post-effect window.
- Local smoke checks: projected anchor/state in both orientations in headless
  (no pixels or timings), GDScript parser/refusal (exit 2 by
  design), shell syntax/no-raster refusal (exit 2), synthetic preflight and
  synthetic ABBA/PNG+framing validator, and synthetic source mutation tests. The
  object-export isolation is unchanged from the separately tested v2. No local raster,
  frame samples, CI run, GitHub changes or FPS results. Real renderer execution
  is still required.

## Run later, on an authorized isolated graphics runner
Prerequisites: a full local clone with the exact object already present,
Godot 4.8 stable, Git, Python 3.11+, patch, timeout, xvfb-run/xauth, Mesa, and free
space for two disposable exports plus import caches. Keep these files together.
It reads the exact Git object through a bare scratch reader with no source
config or checkout. No clone is downloaded, no hooks or filters are invoked,
and no source directory is written. The archive extractor rejects symlinks,
hardlinks, traversal, special files, and Git metadata. The child environments
have isolated HOME/TMPDIR/XDG config, cache, data and runtime.
The existing output parent, the chosen TMPDIR and the linked Git directory
are canonicalized before allocation. Output and scratch use exclusive private
directories. Destinations inside source, its Git metadata/object storage or
this kit are rejected even through a redirected parent. Use a runner under
one operator's control, not directories adversarially renamed during execution.
Each rendered run uses a private X display with TCP disabled.

    bash -n run-ab.sh
    python3 compare.py --selftest
    python3 compare.py --source-selftest
    ALLOW_RASTER=1 GODOT=/opt/godot/godot ./run-ab.sh /checkout /new/ab-result 1

One block is two adjacent comparisons (A,B then B,A) per orientation, all
serial. It contributes **one** descriptive block unit, not two independent
observations. The sole final validation JSON is always SMOKE_ONLY and never
evaluates a performance gain, even if you supply multiple blocks.
No new physics or code tuning between arms. Keep both quality preset and
window (390×844, 1056×594) matched. Stage production.patch only on B;
fixture.patch only supplies QA tools and is identical for A/B. The runner
checks the exact patches and full source/fixture inventories, and aborts on
imports, renderer death, script errors,
incompatible workload, incomplete samples or screenshots. No automatic retry.
Logs and outputs remain; only the tool's own temporary exports are removed.

The source-manifests directory retains sorted path/size/mode/SHA256 inventories:
the exported tree, both prepared trees before import, both after import and both
after the run. The two prepared trees must equal the export, plus exactly the
four pinned QA additions in both arms and the pinned main.gd change in B only.
Import cannot mutate, remove or add source/fixture files. The explicitly
generated root .godot cache is not in the inventory. Only new standalone
Godot import metadata is permitted outside that cache: recognized UID files
beside existing scripts/shaders and import descriptors declaring their exact
existing asset. Any existing metadata is protected like source. Newly generated
sidecar names and modes must agree across arms; imports must also agree byte for
byte, while renderer-assigned new resource UID strings may differ and are
retained as independent hashes. Before any display is started this comparison
must pass, and the final post-run inventories must match the imported trees.

## Timing vs. frames you can look at
- **Timing pass:** no fixed FPS, simulated measurement delta, VSync cap or frame
  image readback. The app asks the driver to disable VSync, records reported
  VSync and refresh, rejects an Engine cap/non-disabled VSync or physics/state
  mismatch, and warns/withholds conclusions on dominant common cadence.
  Lack of a cadence warning is not hardware certification. A vs. B share
  driver/engine/preset/view and the same starting save. Default 3 s warmup
  is excluded before empty day measurements; the first 1.4 s of the active
  shift are also excluded. Time.get_ticks_usec() between actual
  RenderingServer.frame_post_draw signals supplies wall-clock intervals.
  Do not treat Godot simulation step counts as elapsed or inferred FPS.
- Records separate day empty, live night before swipe, active trail,
  first cleanup (stamped via native CanvasItem draw), and idle after cleanup.
  Phase boundary intervals are omitted, except the isolated cleanup interval.
  No console/log/encoding on each measured frame, only arrays and one file
  outside the timing window. The runner keeps one identical natural swipe
  per run instead of lengthening the visual effect for more samples.
- **Capture pass:** replay the load/guard/swipe separately per arm and
  orientation. Save day idle, active native FX, first clear, and post-clear
  PNGs, with no sample timing. The final validation requires exactly four
  matching native-size files per orientation/arm; it checks decoded PNG
  dimensions and byte-stream integrity, actual SHA256 versus each metadata
  record, the declared phase/blade/timestamp, and the same workload in A/B
  and in the timing run. Each pair also compares relative time (within 50 ms):
  day at zero guard time; active within 55 ms of input; cleanup on the native
  last-draw timestamp; and post-clear on the first frame from +120 ms, bounded
  to +176 ms (the game caps a simulation step at 50 ms plus rounding margin).
  Both stages use the native orthographic view; A/B must share projection,
  camera position and lens size (0.01 world unit)
  and camera basis (0.003 vector distance), plus the same actual visible robot
  or struck runner and idle/raid state. The subject's projected world anchor
  may move at most 0.24 world units, 8 native PNG pixels and 0.18 rad of heading between
  arms to allow frame sampling without allowing different compositions.
  Anchor visibility means the real model is enabled and its projected point is
  in frame, not that no mesh obscures it. This authenticates comparable
  provenance, not exact pixels or animation rig poses. Logical canvas coordinates
  are transformed by Godot window stretch before comparison with native pixels.
  Inspect the active
  trail and its clearance after the first real render, rather than treating
  metadata as a visual verdict.
- Raw timing/<orientation>/block-XX/<slot>/run.json and separate
  capture/<orientation>/<arm>/*.png. The single validated-smoke.json is
  emitted only once every timing record and every capture validates.
  source-main.txt identifies A and B on each run, source-manifests logs the
  full fingerprints, and run.log is retained.
  If forced-rate metadata invalidates timing, stop the pilot and diagnose
  the runner rather than quietly dropping that arm. Independent rendered
  validation on exercised devices is separate from this software renderer.

## When (not) to claim a benefit
- The default one ABBA block is a smoke, not a result. Compare medians, p95,
  p99 and 1% lows, where 1% low is 1000 divided by the average ms of the
  slowest ceiling(n/100) intervals. Keep each workload/pair separate.
- A claim needs at least seven independent ABBA blocks, at least
  1,000 valid phase intervals in each arm, no effective timing cap,
  quiet paired-median improvements ≥max(5%, 0.25 ms), and a 95%
  confidence interval from resampling independent ABBA blocks whose lower
  end is above zero. The active p95/p99 must not degrade by more than
  max(5%, 0.5 ms). This smoke tool calculates descriptive per-run stats and
  block summaries only. It implements no acceptance, no confidence
  interval and no claim. The cadence screen is not proof of no quantization.
- One blade trail lasts ~0.18 simulation seconds; that phase and the one
  cleanup frame will usually be underpowered. Treat these as visual/state
  guardrails and do not claim a net game FPS improvement until the active
  tail is supported. Do not widen these samples across idle or change the
  scene/FX just to fill sample counts. Don't extrapolate software-raster
  timing to Safari/iPhone, desktop players, other rooms or overall FPS.
