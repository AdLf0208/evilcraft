# Slice 28 plan - the Environmental Accumulator (0.2.28)

## The brief vs the artefact (the gate's first finding)

The brief calls `evilcraft:environmental_accumulator` "a block entity with slots and a
tank" and asks for an assertion "its tank rose by exactly the recipe's amount in rain and
by nothing in clear weather". The artefact says otherwise, twice:

- the jar's block entity is `BlockEntityEnvironmentalAccumulator` (extends
  `BlockEntityBeacon`): **one internal item slot, no tank at all**. It scans dropped item
  entities in the cell above itself, matches an `evilcraft:environmental_accumulator`
  recipe on (item, current weather), carries the stack for `duration` ticks, then drops
  the assembled product and **changes the level's weather** to the recipe's output.
- the tank machine is the *other* block, `sanguinary_environmental_accumulator`
  (`BlockEntitySanguinaryEnvironmentalAccumulator`): two slots, a virtual tank over eight
  surrounding blood tanks, a menu and a screen; it **drains** blood, it does not gain it.

So the slice ports the named block (`environmental_accumulator`) as the artefact defines
it, and the in-game assertion is the weather differential the machine really has: the
same dropped weather container is captured as `CLEAR` under clear weather (and makes it
rain), as `RAIN` under rain (and clears it), and is left untouched in a thunderstorm,
with `SELFTEST=accumulator` inverting the captured type. The tank half of the brief is
recorded as belonging to the sanguinary variant, which is the next slice.

## Upstream read (CyclopsMC/EvilCraft)

- `BlockEntityEnvironmentalAccumulator` (+ `Ticker`), `BlockEnvironmentalAccumulator(Config)`.
- `core/weather/WeatherType{,Clear,Rain,Lightning,Any}`.
- `core/recipe/type/RecipeEnvironmentalAccumulator(+BiomeExtract)`,
  `RecipeSerializerEnvironmentalAccumulator(Abstract)`.
- `item/ItemWeatherContainer` + `component/DataComponentWeatherContainerTypeConfig`.
- `entity/item/EntityWeatherContainer`.
- Jar data: `data/evilcraft/recipe/environmental_accumulator/*.json` (7 files),
  `loot_table/blocks/environmental_accumulator.json` (drops the core, by design: the
  block is a Dark Temple find, the core crafts the sanguinary variant).

## Scope of this slice

Ported:
- the block `evilcraft:environmental_accumulator` (template `minecraft:iron_block`,
  hardness 50, resistance 6,000,000, metal sounds), its item, blockstate, model, three
  textures, lang, loot table (drops `environmental_accumulation_core`) and mineable tag.
- the core item `evilcraft:environmental_accumulation_core`.
- the weather container `evilcraft:weather_container` as an item: its tooltip and its
  type carried in `minecraft:custom_data` (upstream's own component has no registration
  route at this pin - the chalice's id precedent).
- the recipe type `evilcraft:environmental_accumulator` and its serializer's full codec
  (`input_item`, `input_weather`, `output_item`, `output_weather`, `duration`,
  `cooldown_time`, `processing_speed`).
- the three carried weather-container recipes (clear/rain/lightning).
- the block entity's state machine: idle scan -> processing -> finished -> cooldown ->
  idle, with the weather change on completion, the recipe saved by id, and the
  degradation counter.
- the analogue output (15 while idle, else 0), through the redstone cache.
- `/evilcraft accumulator <pos>`: state, tick, recipe, slot, weather, degradation, the
  item entities around it.
- e2e phase BD + `SELFTEST=accumulator`.

Not ported (recorded in the coverage table):
- the beacon beam render (client) and the accumulating/water particles.
- the degradation executor's random area effects (a separate subsystem; the counter is
  saved, the effects are not run).
- the boss bar.
- the biome-extract serializer (+ its item).
- the lightning-weather recipes (their items are not carried), and the sanguinary variant.

## Pin surface (checked first)

`block_entity_tick`, `block_entity_ticks`, `block_entity_part`, `block_entity_type`,
`register_recipe_type`, `register_raw_recipe_serializer`, `LevelRef::{entities_in,
item_entities, is_raining, is_thundering, set_weather, spawn_item, dimension,
update_neighbors}`, `EntityRef` removal (`entity_discard`/`entity_remove`),
`ItemEntitiesHost::{item_entity, item_entity_stack}`, `ItemStack::{components,
set_components}`, the comparator hooks (`has_analog_output`, `analog_output`).

## Order

1. runtime.rs: `Weather`, `weather_after`, `Clock`, `Accumulation`, `accumulation_for`,
   `capture_patch` - with their exact-value tests (red first).
2. accumulator.rs: the decoder, the Part (tick, analogue output), the readout.
3. lib.rs registration + blood.rs command.
4. Content: block/item/models/textures/lang/loot/tag, recipes.
5. tools/e2e.sh: phase BD + the SELFTEST inversion.
6. Version 0.2.28, notes, README, RECEIPT/CONTENT, the report.
