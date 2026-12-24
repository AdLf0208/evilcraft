# Slice 25 plan - the chalice's autofill (0.2.25)

Brief: the notes tail `## Next slice` after 0.2.24, re-derived at the gate from
`ports/_shared/upstream/evilcraft` (tag `1.21.1-1.2.100`, commit `aa81220`):
`ItemEntangledChalice.autofill` walks the player's extended inventory and fills
count-1 fluid containers from the world-shared tank, gated on the
`evilcraft:activated` component (crouching right-click toggles it) and capped at
`mbFlowRate` (100 mB) per container per tick.

## Tasks (TDD, red first hosted)

1. `runtime.rs`: the rule + tests
   - `AUTOFILL_PER_TICK: i32 = 100` - upstream's `GeneralConfig.mbFlowRate` default
     (`GeneralConfig.java:40`), the port has no config surface.
   - `autofill(active, tank, containers: &[(held, capacity)], per_tick) -> (SharedTank, Vec<i32>)`
     - the whole inventory pass: only an activated chalice fills; only blood moves; each
       container takes at most `per_tick`, at most its room, and the pass stops when the
       tank is empty (`ItemHelpers.tryFillContainerForPlayer`, `ItemEntangledChalice.autofill`).
   - tests: an inactive chalice fills nothing; the per-tick cap; the tank runs out
     mid-pass; a full container takes nothing; another fluid is left alone.
   Stubs for the red run; then implement.
2. `chalice.rs` (glue)
   - the `evilcraft:activated` flag under `minecraft:custom_data` (upstream's own data
     component, `RegistryEntries.java:260`): read + toggle.
   - `ChaliceItem::use_item`: a crouching right-click toggles the held chalice's flag
     (`BlockEntangledChalice.toggleActivation`).
   - `ChaliceItem::inventory_tick`: when activated, walk `player.inventory_slots`, fill
     count-1 extractors from the shared tank, write the changed slots and the tank back;
     refused while `living.used_item_hand` is set (`getUseItemRemainingTicks() == 0`).
3. `tools/e2e.sh` phase BA: unactivated differential, the toggle read-back, 100 mB/tick
   until 2,000 moved with shared 0, the other-id differential; `SELFTEST=autofill`
   inverts the final equality and prints the template's `(selftest: must fail)` marker.
4. Package x2 byte-identical, deploy, notes/README/RECEIPT/CONTENT/changelog, report, gates.

## Recorded deviations (planned)

- Only the Blood Extractor is fillable: the port carries no buckets of blood (blood is a
  tank id, not a world fluid) and no foreign item fluid-handler capability.
- The glint upstream shows on an activated chalice (`isFoil`) is not carried (cosmetic).
- The activation flag is the port's NBT under `minecraft:custom_data`, not a registered
  data component (the port's convention for mod data on items).
- `mbFlowRate` is the upstream default 100; there is no config to change it.
