# Scrapyard chest receipts, private one-shot native QA

No publish/deploy/release, no dispatch API, no general push or PR hook, no secrets. Do not start without independent approval. First creation push of exactly `nyx/qa-chest-receipt-104-20261218` in the named repository; rejects forced/deleted/non-first/rerun events. Test must equal f95a21c at the start and before sealing. Workflow has no write access. Four serial native cases total, bounded deadlines and download, no retries. Upload only eight sealed PNG and one summarized receipt for one day.

A is the unmodified #104 product. B adds only the nine-file chest change, proven by the exact Git tree 61b355fd. The *same* transient script then instruments A and B; its verified source is the unmodified `tools/chest_preview.gd` from Test. Stock fixture explicitly sets Trituración's circuit completed; **it does not play the minigame from scratch**. The chest's actual `recover()` path awards the saved bit, using the stock real scene, camera, cutaway and reveal timing. Captures are normal-motion native Godot 4.8 X11/software-rendered, not an iPhone/browser build and not a performance benchmark.

- 06-core: Trituración, permanent Pinza de caudal and PLANO, 22 ticks after claim.
- 08-field-core: Servomotor ligero without secondary badge, 26 ticks after claim.
- Screens at 320×568 and 568×320; preserve mixed formats neither resized nor cropped.
- Receipt compares camera/scene positions, timing, persistent award and no cash delta. A/B distinct PNG, then independent visual judgment for both orientations. Exact four comparisons, not exhaustive portrayal of all 19 chests.

Do not rebase or retry this kit if Test advances or a single case fails. Do not publish evidence until optics are approved. Never merge the QA transport branch; it adds QA files only. Report which stage stopped, without uploading logs or user data.
