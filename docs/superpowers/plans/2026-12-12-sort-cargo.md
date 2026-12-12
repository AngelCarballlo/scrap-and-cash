# Scrap & Cash · Sort a mixed load

**Goal:** Keep one cable or tube for the next order/repair and take the rest to the press. The current warehouse only moves all available stock in a fixed order, making the intentional choice awkward or impossible when several materials are already stored.

**UI:** Keep the same Almacén screen, two bulk buttons and workshop order. Add "Guardar una" / "Retirar una" tabs, each showing the same catalog of currently owned items (carried or stored) so a tile does not move after a one-piece transfer. Use existing thumbnails and plain source quantities. Two columns, three rows, and paging for a larger inventory. Disabled tiles still hold their place until a player leaves or actually loses the part in a different interaction. No new inventory system or save schema.

**Constraints:** Only during the day, with energy, in reach, and with capacity and a real item. Every successful transfer moves one piece and emits the same inventory event used by the bulk controls. No cash, order or sale changes. Store only the parts requested, not by implicit unloading or modal double action. A zero-capacity transfer does not consume stock.

- [x] Write and run failing model tests for selective deposit/retrieval, unrelated item integrity, stack limits and the press's sale of the leftover load.
- [x] Implement the minimal single-item transfer and test the original bulk and workshop paths.
- [x] Write failing touch test and then hook up mode choice, grid, counts, and pagination.
- [x] Exercise an actual mixed-load trip: keep parts for tools; sell remaining cargo; return to collect the one chosen type. Verify portrait and landscape layouts and assess real tap sizes honestly.
