# Scrap & Cash · Dawn salvage

**Goal:** Connect the first confrontation to the next day's scrap economy. Repelling an intruder before the safe is reached leaves cable and tube stock for the morning. Their value is real ($27 at an unmodified press, or both parts for a full repair, or useful progress for the workshop). Losing an encounter or having an empty safe is not equivalent to repelling one.

**Architecture:** Keep at most one waiting parcel at a reachable spot south of the safe. Only visible and collectible by walking over it during the day; require the full 5 kg of free bag space, never consume it on a full bag, and save the pending flag atomically alongside inventory. No new quest page, paid boost, or running timer. If later raids are repelled with a parcel still waiting, they cannot duplicate it.

**Proof:** Character walks, earns boots by selling, can choose to reserve stock in the workshop test, enters the bed after a legitimate quota, repels or ignores the attacker, and returns to a new day. Assert the defended parcel visibly spawns and is collected, then use the real service action or press to prove a meaningful difference. Prove the old normal sale and day 1 behavior remain. Check device-sized portrait and horizontal control without claiming Safari on hardware.

- [x] Write and run failing rules tests for the defense, no-defense, full bag, no overnight pickup, save, and repair/sale fork.
- [x] Implement the one-slot reward using existing combat and collection code; run model regressions and save checks.
- [ ] Add failing input-scene test, then render the parcel and connect sound/pickup HUD. Test the actual route from a new yard and no artificial position edits.
- [ ] Export separate candidate and keep public stable versions unchanged while checking.
