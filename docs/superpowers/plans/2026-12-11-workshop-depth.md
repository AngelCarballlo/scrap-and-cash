# Scrap & Cash: bench contracts and pressure

**Goal:** A short run gets harder, with visible commitments and reason to replay the same feed to beat a separate record.

**Architecture:** Keep GDScript rules deterministic and headless. One quote drives the selection labels and the score booked by the accepted press. Game UI is a consumer; selected/glowing part meshes never decide outcomes. Maintain the existing camera, models and touch mapping.

**Scope:** No timers while thinking, backend, ads or iOS claims. No dependencies beyond the original project/tools.

## Play progression

- First three draws are battery, radio and fan, so adjacent placement and a first chain are learnable. Later pieces use the seed.
- Every 8 placed pieces increases the lot, to a maximum of lot 4. Recharge requires 5, 6, 7, then 8 placements; show the remaining count at all times. Large chains still recover a charge.
- At most one accepted contract per lot, optional and fixed once accepted. Joining costs one of at least two available charges. Express asks for a chain of at least two including radio in three placements: +95 points, +1 charge. Select asks for three distinct part types in five placements: +160, +1 charge. Industrial asks for five pieces in seven placements: +280, +2 charges. A missed deadline consumes the deposit. At zero remaining placements, you can still break a qualifying chain before placing again. The selected contract can carry into the next lot.
- No-space plus zero charges ends a run immediately. New runs and date-seeded daily challenges have separate records; retry repeats a daily seed. Standard replay starts a fresh seed. A daily changes with the local date, never through a server.

## Work and verification

1. **Rules/save:** tests first for two terminal strategies, quote = commit, lot pressure, refunds/deadlines, and v1 migration. Modify scripts/workbench.gd and the storage envelope. Keep integer JSON, deterministic seeds, versioned data and atomic replacement.
2. **Controls and feedback:** tests first for real routes, rapid/double presses, contract choices, and resume. Update scripts/main.gd and scripts/board_view.gd. Reserve 390×844, show the order and next charge without obscuring the 3D board, allow skipping. Give chain steps visible head start, animate surviving components only where they actually move, keep reduced motion semantic.
3. **Proof:** Independently route coordinate clicks through the real OpenGL viewport; capture Workshop, active run, orders and result from the actual application, and build the GIF from rendered before/after frames. Replace README copy and links. Report lack of an actual iPhone signature/performance check.

## Review focus

- Old/pre-order saves resume without rewriting their score or RNG.
- Last-chance completed vs last-chance missed resolve once, never pay twice.
- A station becoming hotter exposes its true next recharge count.
- One frame with double press cannot spend, score or reserve a contract twice.
- A new daily record cannot overwrite a standard record, and a replay keeps the daily seed unchanged.
