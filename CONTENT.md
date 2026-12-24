# EvilCraft for Horizon - carried content

This is the content inventory of the EvilCraft port: what the package carries from
the upstream jar (`evilcraft-1.21.1-neoforge-1.2.100.jar`, SHA-1
`720215e3810d3733846d1083ee3c95a19f42153d`) and what it does not. The behaviour,
the gaps and the per-slice evidence are in `notes.md`; upstream analysis is in
`FINDINGS.md`.

## Blocks

| Block | Shape |
|---|---|
| `evilcraft:blood_chest` | furnace template, 11-slot container, 10,000 mB blood tank, repair tick, menu + screen |
| `evilcraft:blood_infuser` | furnace template, 7-slot container, 10,000 mB tank, `evilcraft:blood_infuser` recipe type |
| `evilcraft:blood_stain` | white-carpet template, 5,000 mB tank, extractor click, fall-death spawn |
| `evilcraft:dark_tank` | tank block, 16,000 mB, extractor pour |
| `evilcraft:purifier` | 3,000 mB tank, purge slot, 60-tick curse strip |
| `evilcraft:colossal_blood_chest` | 3x3x3 multiblock controller, 45 repair slots, 10,000 mB |
| `evilcraft:dark_ore`, `evilcraft:dark_ore_deepslate` | overworld ore blocks with the jar's loot (4-5 Dark Gems, Fortune crushed pool, silk touch) |
| `evilcraft:dark_block`, `evilcraft:dark_power_gem_block` | iron-block-template storage blocks (9 gems each), metal sound, hardness 5, jar self-drop loot, `minecraft:mineable/pickaxe` |
| `evilcraft:dark_brick`, `evilcraft:dark_blood_brick` | stone-template cubes, hardness 5, `requires_tool`, jar self-drop loot, `minecraft:mineable/pickaxe`; the blood brick declares the jar's `active` boolean (default false) |
| `evilcraft:dark_brick_stairs`, `evilcraft:dark_blood_brick_stairs` | stone-stairs-template blocks with the jar's stairs models and blockstates |
| `evilcraft:entangled_chalice` | stone-template column (12x16x12 shape), four-bucket tank shared by id, the jar's blockstate/model/texture; a carried chalice autofills the inventory's blood containers from it once activated (100 mB a tick each); the item answers the item-fluid-handler capability over the same shared store, so a block click moves blood between the held chalice and a chalice block; a placed chalice draws its tank level in its bowl (the BER, upstream's surface formula) |
| `evilcraft:undead_*` | the Undead Wood set (log, wood, stripped variants, planks, stairs, slab, fence, fence gate, leaves, sapling) |
| `evilcraft:environmental_accumulator` | iron-block template, hardness 50 and the jar's metal resistance, the jar's blockstate/model/three textures, its loot table (drops the accumulation core), the `evilcraft:environmental_accumulator` recipe type, one internal slot, the weather beam tick and the idle-15 analogue output |
| `evilcraft:sanguinary_environmental_accumulator` | iron-block template, hardness 5, the jar's blockstate/model/three textures, its self-drop loot table, a six-slot menu (accumulate, result, four upgrades), the virtual tank over the eight surrounding blood tanks and the accumulate tick that shares the recipe type |
| `evilcraft:spirit_furnace` | smithing-table template, hardness 5, the jar's blockstate/off model/two textures, its self-drop loot table, a ten-slot menu (container, box, four drops, four upgrades), the ten-bucket tank and the hollow-cube cook tick over the carried Dark Blood Bricks |
| `evilcraft:spirit_reanimator` | furnace template, hardness 5, the jar's blockstate/off+on models/four textures, its self-drop loot table, an eight-slot menu (container, box, egg, output, four upgrades), the ten-bucket tank and the 500-tick reanimation that turns a boxed spirit and one egg into its spawn egg |
| `evilcraft:box_of_eternal_closure` | smithing-table template with the jar's chest shape (8 px wide, 0.43 high) and a horizontal `facing` that follows the placer, hardness 2.5, the jar's texture and chest model, its self-drop loot table, the capture tick (nearest frozen non-swarm spirit within ten blocks pulled in), the lid state that eases between closed and open (an empty-hand click opens a closed box and releases its spirit), the BER that draws the turned lid, the inner end-portal face while open and the contained spirit's model above it, and the item data that carries the captured spirit across a break |

## Entities

| Entity | Shape |
|---|---|
| `evilcraft:vengeance_spirit` | a living type copying `minecraft:zombie` (`movement_speed` 0.0), with an entity Part: its `SpiritData` attachment (inner entity id, remaining life, frost), the frost pausing its life and its removal at zero. The box captures it; its AI is the template's |

## Items

Blood Extractor, Blook, Vengeance Pickaxe, Promise of Tenacity I-III, Blood Waxed
Coal (and block), Blood Potash, Corrupted Tear, Bloody Cobblestone, Iron Promise
Acceptor, Dark Gem, Crushed Dark Gem, Dark Power Gem, the six bowls of promises,
Dark Brick, Dark Blood Brick, Weather Container and Environmental Accumulation
Core, Box of Eternal Closure (the spirit id in `minecraft:custom_data`), Spirit Spawn Egg
(upstream's per-mob spawn egg, one item carrying the type in `minecraft:entity_data`), and
the Undead Wood items above. Each item is a
`data/evilcraft/horizon/item/<id>.json` template registration with the jar's own
model, texture and lang entry where the jar has one; block items come from their
block's `"item": true` declaration.

## Recipes

- `data/evilcraft/recipe/blood_infuser/` - the jar's own Blood Infuser files,
  carried byte for byte (the vanilla-keyed ones, the `base/` tree infusions, and
  the tier bowls).
- `data/evilcraft/recipe/crafting/` - the jar's crafting recipes, converted to
  the 26.3 shape (bare item ids, `result.id`/`result.count`): the Undead Wood set
  and the bowl chain.
- `data/evilcraft/recipe/environmental_accumulator/` - the jar's three
  weather-container files, carried byte for byte (their `output_item.components`
  names upstream's own weather-container component, which the port reads into
  `minecraft:custom_data`).

## Data, tags and worldgen

Loot tables for every block, `minecraft:mineable/*` membership, the EvilCraft
block/item tags the carried recipes use, the `neoforge:add_features` biome
modifier with the `evilcraft:ore_dark` configured/placed features, and the
creative tab rows.

## Not carried

The rest of the jar: the swarm and player spirits and the Vengeance Focus beam that freezes
spirits, werewolves,
brooms, display stand,
the promise crafting chain (active bowls have
no crafting-remainder hook at the pin), and client renderers (the blood chest's BER,
the active bowl tint, the accumulator's beam, the spirit's own renderer; the box's
lid, its end-portal face, its target beam and its contained-spirit display
are carried for the eight vanilla inner mobs in `runtime::BOX_DISPLAYS`). See `notes.md` for the coverage table and the precise
`blocked(<symbol>)` reason per family.
