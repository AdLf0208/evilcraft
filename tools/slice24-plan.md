# Slice 24 plan - the Entangled Chalice (0.2.24)

Brief: the notes tail `## Next slice` after 0.2.23. Re-derived at the gate: the tail's
teleport assertion does not exist in the artefact (`BlockEntangledChalice` has no teleport);
the family is a **world-shared tank keyed by a string id** that travels on the item, created
by the `_new` crafting serializer and copied by the `_copy` one.

## Tasks (TDD, red first hosted)

1. `runtime.rs`: the rules + tests
   - `tank_name(id)` - three words from the port's own word list, upstream's index arithmetic
     (wrapping, as Java's int does); a non-numeric id is its own name.
   - `shaped_matches(pattern, grid, width, height)` - vanilla's trimmed, offset shaped match.
   - `SharedTank { fluid, amount }` + `reconciled(store, mirror, last, capacity)` - the tick's
     mirror/delta rule: adopt a first mirror, apply an external delta, never touch a foreign fluid.
   - `chalice_transfer(tank, extractor, capacity, extractor_capacity)` - the click both ways.
   - `next_chalice_id(counter)` - the `_new` recipe's id (wrapping counter, never empty).
   Stubs for the red run; then implement.
2. `chalice.rs` (glue): block/BE/item Parts, the two `CraftingRecipeKind`s, the level
   attachment `TANKS` (`evilcraft:world_shared_tanks`) + the id counter attachment, the
   `/evilcraft chalice` readout.
3. `lib.rs`: register the block entity type + Part, the fluids capability, the item Part,
   the two crafting serializers, the command.
4. `blood.rs`: `/evilcraft blood` reaches the chalice through the shared store.
5. Data: block declaration (stone template, custom column shape, `occludes: false`),
   blockstate/model/item model/texture/lang, creative tab row, self-drop loot table,
   `mineable/pickaxe`, the two jar recipe files.
6. `tools/e2e.sh` phase AZ: craft the pair (new), place two, share a tank, third chalice
   different id reads 0, copy recipe links, break/place keeps the id, extractor click moves
   blood; `SELFTEST=chalice` inverts the equality; the PASS line.
7. Package x2, deploy, notes + report + the gates.

## Recorded deviations (planned)

- BER fluid renderer and dynamic light not carried (client render; blood has no light type).
- The item is not a fluid-handler capability (the port's convention: blood in `custom_data`).
- No autofill from a carried chalice into the inventory (a later slice).
