# Scrapyard: first outer bridge cut, one-shot visual proof
This is a disposable QA branch, never a release or a change to runtime files.
Compare f379ec4ba8d6af1b370a462e4d5606b3bd78f7cb with its approved two-file
patch in isolated copies. A literal patch is only a QA input on this branch.
Both copies walk and pay for gate 2 using real touch input and the normal
camera, finish the uninterrupted build, then walk across it. The synthetic
day-4 save starts with the same seed, budget and Fluidez settings in both.
No attempt is made to show a standing robot in the intentional remote shot.

Expected evidence per arm: native 1056×594 and 320×568 viewport PNGs,
12 consecutive Godot post-draw frames starting with that arm’s first remote
shot, plus one image at the first simulation tick satisfying the old cut
predicate. At the matched tick A is remote, B still shows the near work.
Compare the first remote shot of each arm by shot ordinal, not sim time.
Each image’s metadata records camera pose, construction elapsed, projected
mesh and actual sea depth, skip rectangle and digest. The complete A/B
source inventory is checked before and after import and each capture.
Input hashes, exact patch and CLI version are pinned. No empirical cut
times are used for acceptance. Captures are lossless and unretouched;
the 60 serialized simulation steps/s are for matching only, never a timing
or FPS test. Software rendering does not validate iPhone or web hardware.
Inspect the first frames and subsequent movement manually, especially
whether the first strip reads and Skip remains clear on the small screen.

Only the first creation push to nyx/qa-bridge-cut-receipt-20261218 can run. There is
no dispatch, retry, deploy, package build, PR or permissions to write.
Failures retain bounded diagnostic logs; native pixels are included only
after both orientations and both arms validate. A short on-screen sequence
can be assembled later from the original frames without interpolation.
