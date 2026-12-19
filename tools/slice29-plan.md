# Slice 29 plan - the Sanguinary Environmental Accumulator (0.2.29)

## The family

The tank machine the slice-28 report named in its `## Next slice`: the second
environmental accumulator, `evilcraft:sanguinary_environmental_accumulator`
(`BlockEntitySanguinaryEnvironmentalAccumulator`, its menu and screen, and the
**virtual tank** over the eight blood tanks around it). Upstream reads it in
`ports/_shared/upstream/evilcraft` at tag `1.21.1-1.2.100`:

- `blockentity/BlockEntitySanguinaryEnvironmentalAccumulator` (+ `$Metadata`,
  `$Inventory`, `$CapabilityRegistrar`), `blockentity/tickaction/
  sanguinaryenvironmentalaccumulator/AccumulateItemTickAction`;
- `core/fluid/VirtualTank` (spread-evenly: amount = smallest non-empty child x 8,
  drain spread over the eight children);
- `core/blockentity/BlockEntityWorking` (tier/upgrade metadata, `getTankTierMultiplier`),
  `core/blockentity/tickaction/TickComponent` (the progress clock);
- `block/BlockSanguinaryEnvironmentalAccumulator(Config)` (`baseUsage = 50`,
  upgrades EFFICIENCY/SPEED/TIER1..3), `inventory/container/
  ContainerSanguinaryEnvironmentalAccumulator` (2 machine slots + 4 upgrade slots),
  `client/gui/container/ContainerScreenSanguinaryEnvironmentalAccumulator`;
- `core/recipe/type/RecipeEnvironmentalAccumulator` (the recipe type slice 28
  already registered: `input_item`, `input_weather`, `output_item(+count,
  components)`, `output_weather`, optional `duration`/`cooldown_time`/
  `processing_speed`).

The machine: while slot 0 holds an item a recipe takes in the level's current
weather, and the result slot can take the product, and all eight surrounding
tanks hold blood, and the virtual tank holds `cooldown_time x baseUsage` mB, it
advances one tick per game tick; at the recipe's duration it puts the product in
slot 1, consumes one input and drains the virtual tank. Progress resets when any
condition fails (TickComponent's `resetTickWhenCantTick`).

## The numbers (upstream's own)

- `baseUsage = 50`; the three carried weather-container recipes have no
  `cooldown_time`, so the default 1,200 applies: one operation costs
  **60,000 mB**.
- Default duration 100 ticks (no `duration` in those files).
- Each of the eight tanks is an `evilcraft:dark_tank`, 16,000 mB: eight full
  ones are a virtual 128,000 mB (min 16,000 x 8).
- Tank offsets: (-3,0,-1), (-3,0,1), (3,0,-1), (3,0,1), (-1,0,-3), (-1,0,3),
  (1,0,-3), (1,0,3).

## The one upstream defect this slice fixes

`VirtualTank.drain` computes each child's share as
`maxDrain / tanks + (i <= maxDrain % tanks ? 1 : 0)`. For 60,000 over 8 that
gives 7,501 to the first child and 7,500 to the rest: **60,001 mB drained for a
60,000 mB request** (and the early `== maxDrain` return can never fire). The
port spreads exactly (`share + (i < remainder ? 1 : 0)`), so a 60,000 request
drains exactly 60,000 and the virtual amount falls by exactly 60,000 over eight
equal tanks. Recorded under `## Upstream defects fixed`; the e2e asserts the
exact 60,000.

## Scope of this slice

Ported:
- block `evilcraft:sanguinary_environmental_accumulator` (template
  `minecraft:iron_block`, hardness 5, sounds stone, requires tool), its item,
  blockstate/model/three textures/lang/creative row/loot table (drops itself);
- block entity type + Part: 6 slots (input 0, result 1, four upgrade slots 2-5),
  the menu `evilcraft:sanguinary_environmental_accumulator_menu`, the screen;
- the virtual tank over the eight neighbours (read saved `fluids`, drain by
  exact spread, write back through `merge_data`);
- the machine tick: recipe match on input + weather, duration/progress,
  60,000 mB per operation, result-slot fit, input consume, progress reset;
- `/evilcraft sanguinary <pos>` readout (virtual amount/capacity, valid tanks,
  progress/duration, slots, weather, recipe) - harness only;
- e2e phase BE + `SELFTEST=sanguinary`.

Not ported (recorded in the coverage table):
- the `on` block state, its `on` model and the light 4 while working (content
  blocks have no boolean property and the pin has no `light_emission` Part);
- the speed/efficiency promises and the tier tank multiplier (their items are
  not carried; the dummy tank is not exposed anyway);
- the GUI texture (the port's `Screen` draws the plain panel), the beam/particle
  client render;
- the crafting recipe (`garmonbozia` and `blood_infusion_core` are not carried);
- the machine's slot placement predicates (a content menu cannot place-filter a
  slot; the tick simply does not match).

## Pin surface (checked first)

`block_entity`, `block_entity_ticks`, `block_entity_tick`, `block_entity_part`,
`block_entity_type`, `block_container` (menu), `BlockEntityPart::{screen,
screen_draw}`, `Host::recipes_of_type`, `LevelRef::{is_raining, is_thundering,
block, game_time}`, `BlockEntityRef::{data, merge_data, item_slot}`,
`host.block_entity(level, pos)`. No new registrar trait is needed.

## Order

1. `runtime.rs`: the sanguinary constants, `virtual_amount`, `drain_shares`,
   `blood_usage`, `accumulate_tick` and their exact-value tests (red first,
   hosted).
2. `src/sanguinary.rs`: the Part (tick, screen, screen draw), the child-tank
   reads/writes and the readout.
3. `lib.rs` registration + `blood.rs` command registration/dispatch.
4. Content: block/item declaration, blockstate/model/textures, lang, creative
   row, loot table.
5. `tools/e2e.sh`: phase BE (place the ring, fill it, rain, menu-insert, tick,
   assert product + exact 60,000 spent + consumed input, the clear-weather
   differential) + the `SELFTEST=sanguinary` inversion.
6. Version 0.2.29, notes, README, RECEIPT/CONTENT, the report.
