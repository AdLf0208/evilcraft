# EvilCraft for Horizon — the blood economy

Ported from **EvilCraft 1.2.100** (`evilcraft`, CC BY 4.0 for code and images per its
release README, MIT in its build metadata, CyclopsMC/EvilCraft) for
Minecraft Java 26.3 on Horizon at pin `7ec3f5b` + mixins `e59da909`.

## What the package carries

- **Blood Extractor** (`evilcraft:blood_extractor`): a 5,000 mB container that fills with
  `floor(hp × 5)` to `floor(hp × 40)` mB of blood when its carrier kills a mob (melee,
  projectile or any other cause credited to the player). A crouching click drains a Blood
  Stain or pours into a Dark Tank.
- **Blood Chest** (`evilcraft:blood_chest`), **Blood Infuser** (`evilcraft:blood_infuser`),
  **Colossal Blood Chest** (`evilcraft:colossal_blood_chest`) and **Purifier**
  (`evilcraft:purifier`): machines over tanks of blood — repairing items (one damage point
  every two ticks for 5 mB, an anvil step for 125 mB), infusing items through the jar's own
  recipe files, and stripping one curse per 60 ticks and 1,000 mB. Each damage point the
  Blood Chest repairs has an upstream 1-in-10,000 chance to add a random `#minecraft:curse`
  enchantment (binding or vanishing curse, level 1); the Colossal Chest's bulk repair never
  curses, as upstream's `!isBulk` gate requires.
- **Blood Stain** (`evilcraft:blood_stain`): left by a mob's fall death with 20 mB per point
  of max health; a crouching extractor click drains it.
- **Dark Tank** (`evilcraft:dark_tank`): a 16,000 mB field sink.
- **Dark Ore** (`evilcraft:dark_ore`, `evilcraft:dark_ore_deepslate`): overworld ore that
  drops 4-5 Dark Gems (Crushed Dark Gems under Fortune, the block itself under silk touch).
- **Dark Gem chain**: a Dark Gem infused with 250 mB becomes a Dark Power Gem; nine gems
  pack into a Dark Block (nine power gems into a Dark Power Gem Block) and back.
- **Dark bricks**: `evilcraft:dark_brick` (four stone bricks around a Dark Block) and
  `evilcraft:dark_blood_brick` (a Dark Brick infused with 1,000 mB), each with its stairs.
- **Entangled Chalice** (`evilcraft:entangled_chalice`): one four-bucket tank shared by every
  chalice carrying the same string id. The jar's two special crafting files mint a fresh id
  for a crafted pair, or copy an existing chalice's; the contents are world data (upstream's
  `WorldSharedTankCache`), and each placed chalice mirrors them in its saved tank. A carried
  chalice tops up the blood containers in its bearer's inventory from its shared tank (100 mB
  a tick each), once a crouching right-click has toggled its autofill on (upstream's
  `evilcraft:activated` component). The item is also a fluid container: it answers the pin's
  item-fluid-handler capability with one tank over the same shared store, and a chalice
  block's click moves blood between the held chalice and the block's tank as it does for
  any container. A placed chalice draws its mirrored tank in its bowl, the fluid surface
  rising with the fill ratio (upstream's BER and dynamic model formula).
- **Blook**, three **Promise of Tenacity** tiers and the **Vengeance Pickaxe**: carried items.
  Upstream's `ToolBadEnchantPurifyAction` refuses to strip curses from the pickaxe, so its
  own curse survives the Purifier; this package keeps that item-id rule.
- **Environmental Accumulator** (`evilcraft:environmental_accumulator`): the jar's weather
  beam. While idle it scans the dropped items in the cell above itself, takes one whose
  `evilcraft:environmental_accumulator` recipe matches the level's weather, carries it for
  the recipe's duration, then drops the product and flips the weather to the recipe's
  output; a cooldown follows, and a comparator reads 15 while it is idle. The **Weather
  Container** (`evilcraft:weather_container`) is what the three carried recipes accumulate:
  in clear weather it captures CLEAR and brings rain, in rain it captures RAIN and clears
  the sky, in a thunderstorm it captures LIGHTNING and leaves rain. Breaking the block
  drops an **Environmental Accumulation Core** (`evilcraft:environmental_accumulation_core`).
- **Sanguinary Environmental Accumulator**
  (`evilcraft:sanguinary_environmental_accumulator`): the same weather machine running on
  blood. Its virtual tank is drawn from the eight blood tanks placed around it (upstream's
  `tankOffsets`; the amount is the smallest non-empty tank times eight, a drain spreads over
  them), one accumulation costs `cooldown × baseUsage` (60,000 mB for the carried
  weather-container files), and the assembled container lands in its result slot. Its
  six-slot menu (two machine slots and four upgrade slots) is the player's way in, and a
  screen reads the virtual tank and the progress.
- Every machine's own item carries its blood tank when broken, clamped to that machine's
  capacity when placed again (`evilcraft:copy_tank_data`).
- The five tank blocks declare a **comparator output**: upstream's `ceil(15 × amount / capacity)`
  of their blood tank, published from each machine's tick and announced to nearby comparators
  whenever it changes. A full Purifier reads 15; 2,000 of 3,000 mB reads 10.

All of it ships in one flat SDK `.hmod`: content, native code and manifest together.

## What it does not

The other three Purifier actions, the Spirit Furnace multiblock the dark blood bricks belong
to, entities and renderers that a content block cannot express. See `notes.md` for the full
coverage table and the recorded deviations.

## Building

The port is the flat SDK package (`api = "0.2"`, `[native]` pinned to the pin above):

```sh
cargo horizon-mod build                    # target/horizon-mod/evilcraft.hmod
cargo horizon-mod check evilcraft.hmod
cargo horizon-mod fits evilcraft.hmod --build 7ec3f5b46c2cd06bff377e8080bffef3e7edff19
```

The slice pipeline is GitHub-hosted (Tier G primary) on the author repo's
`test/github-actions-evilcraft` branch:

```sh
ports/tools/gh-slice.sh prepare evilcraft
ports/tools/gh-slice.sh dispatch evilcraft
ports/tools/gh-slice.sh watch evilcraft <run-id>
ports/tools/gh-slice.sh mirror evilcraft <run-id>
```

The deliverable is `evilcraft.hmod` in this folder; `target/` is disposable. Its size and
SHA-256 come from `cargo horizon-mod check evilcraft.hmod` and move whenever a packed file
changes. `tools/horizon.py`, `tools/package.py`, `tools/package.sh` and
`tools/assemble_content.py` belong to the retired `.hnmod` format and are kept as history.

## Licence

The upstream mod grants CC BY 4.0 for all code and images (its release README) and MIT in its
build metadata; both texts are kept here, and the carried textures, models and language
strings come from the jar (`FINDINGS.md` records the SHA-1). Local only until the maintainer
approves publishing.
