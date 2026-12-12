# Scrap & Cash · Shift orders for the hired helper

**Goal:** After opening the workshop and hiring help, choose whether the helper should bring mixed scrap, keep cables stocked, or prioritize tubes. Use the existing shop, one short row in Patio rather than another drawer. An order should have a real effect for repairs and cargo planning, not be a cosmetic toggle.

**Rules:** Respect the present wage, delivery interval, warehouse capacity, stock and day/night. When focused, never collect a different material by accident. When blocked or out of stock, wait until space or stock returns. A changed order resets the helper's walk once; tapping the active one isn't a way to accelerate work. Save the optional field compatibly; old crews remain on mixed scrap.

- [x] Red model test: no directing unowned crews or from across the yard; pay on the existing buy flow, then target only the chosen scrap, with capacity, restocking and save validation.
- [x] Implement the assignment in the yard rules without changing half-hour or payout schedules.
- [x] Red scene test: physically enter the shop and hire, choose the order with a touch, watch delivered inventory and confirm retention on reload. Add the row and show the actual active choice.
- [ ] Verify ordinary supply, workshop stock and first-night cargo don't regress. Export and test a separate candidate privately.
