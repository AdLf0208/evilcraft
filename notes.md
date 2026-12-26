# evilcraft — EvilCraft: the blood loop (slice 1: the repair loop, slice 2: the Blood Infuser, slice 3: the tank in the dropped machine, slice 4: projectile kills, slice 5: the Blood Stain, slice 6: the fall-death stain, slice 7: the Colossal Blood Chest, slice 8: the Dark Tank, slice 9: the Purifier's curse action and the Blook, slice 10: review fixes, slice 11: the Vengeance Pickaxe's immunity, slice 12: the tanks' comparator signal, slice 13: the Blood Chest's curse roll, slice 14: the Undead Wood set, slice 15: the two undead-tree infusions, slice 16: the fermented-spider-eye infusion; three of the purifier's four actions stay blocked)

> **Format (2026-11-18):** this port is now the flat **SDK package** (`api = "0.2"`,
> `[native]` at `0b14f8a`) built by `cargo horizon-mod build`. The `.hnmod`, `mixins/evilcraft/`,
> `content/` and `horizon-mixin.toml` described in the sections below are **retired** and were
> deleted; read them as history. The migration, the hook-by-hook mapping and the new ladder are
> in [§ Migration to the SDK format](#migration-to-the-sdk-format-2026-11-18) at the foot.

- **Mod:** EvilCraft (`evilcraft`), **content / deep**, core, priority **P0**.
- **Licence:** **CC BY 4.0** for all code and images — the exact release's own README
  (`1.21.1-1.2.100`) says so — with **MIT** as the grant its build metadata declares
  (`gradle.properties: license=MIT`, copied into the jar's `neoforge.mods.toml`). Resolved
  2026-11-18 (review #1168): the README is the narrower grant and it covers the two carried
  textures, so the port distributes under CC BY 4.0 with attribution, and keeps the MIT text
  as `LICENSE-MIT`. **Rank 0** either way. Local-only until the maintainer approves
  publishing (ARCHITECTURE §8).
- **Ported from:** EvilCraft 1.2.100, Minecraft Java 1.21.1 NeoForge, author
  rubensworks (kroeser). Jar kept as evidence:
  `ports/_shared/licence-cache/evilcraft-1.21.1-neoforge-1.2.100.jar`
  (SHA-1 `720215e3810d3733846d1083ee3c95a19f42153d`).
- **Approach (from `horizon/docs/modpacks.md`):** `deep` tier → block entities,
  fluids, and possibly an entity; take the smallest loop that is complete in itself.
  The jar's blood economy (extractor → blood → chest/infuser/purifier) is the loop;
  this slice is the two ends of it. Content rides inside the `.hnmod` (the AE2
  embedding pattern, ARCHITECTURE §3), so the port ships **one file**.
- **Pin:** Horizon `1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9`, horizon-mixins
  `5a64af938ec86b00d53d16a408aabc0038fb3e57` (schema 6). `compatibility.json` carries
  the pin and the `game.rs` hash (`64813cf4…f80f`).

## The slice

| Half | What | Source |
|---|---|---|
| Item | `evilcraft:blood_extractor` — a container for 5,000 mB of blood that fills when the player kills a mob | jar item + `ItemBloodExtractor`, `ItemBloodExtractorConfig` |
| Block | `evilcraft:blood_chest` — 10 repair slots + 1 factor slot, a 10,000 mB tank of blood, repairs 1 damage a point every 2 ticks for 5 mB, anvils in 125 mB steps, a 1/10,000 curse roll | jar block + `BlockEntityBloodChest`, `BlockBloodChestConfig`, `RepairItemTickAction`, `BloodChestRepairActionRegistry`, `AnvilRepairAction` |
| Menu | `evilcraft:blood_chest_menu` — 11 slots, 2 data slots (tank, capacity) | `ContainerBloodChest` (2×5 + 1) |

Every number is upstream's; `FINDINGS.md` names the file each came from. The one
that reads wrong at first glance: `AnvilRepairAction` returns **25F**, which
`RepairItemTickAction` *multiplies* by `mBPerDamage` (5), so an anvil step costs
**125 mB** — pinned by `a_chipped_anvil_becomes_an_anvil_for_one_hundred_twenty_five_mb`.

### The loop, in game

1. Kill a mob with the player's melee while a Blood Extractor is carried: the kill is
   worth `floor(hp × 5) + nextInt(max(1, floor(hp × 40) − floor(hp × 5)))` mB
   (a 20 HP zombie: 100–799 mB), which the carried extractor takes on its next
   inventory tick.
2. Put the extractor in the chest's container slot: the tick empties it into the tank.
3. Damaged tools in the ten chest slots lose a damage point every second tick,
   5 mB each; a chipped anvil becomes an anvil for 125 mB.

## Hooks used (all stamped in `native-hooks.json` at the pin)

*(Historical: these are the retired `.hnmod` injections. The SDK parts and hooks that replaced
each one are in [§ Migration to the SDK format](#migration-to-the-sdk-format-2026-11-18).)*

| Injection | Hook | API | What it does |
|---|---|---|---|
| `embedded-content` | `content_root` (raw target, AE2 pattern) | 41 | writes `data/evilcraft-content.hmod` to `.horizon-cache/` and appends it to the dev list |
| `block-entity` | `block_entity` v1 | 15 | gives `evilcraft:blood_chest` a block entity |
| `block-entity-ticks` | `block_entity_ticks` v1 | 15 | ticks it on the server |
| `block-entity-container` | `block_entity_container` v1 | 16/17 | 11 slots + the menu |
| `block-entity-fluids` | `block_entity_fluids` v1 | 54 | one 10,000 mB tank (`evilcraft:blood`), every face an output |
| `block-entity-tick` | `block_entity_tick` v1 | 15 | empties the container slot, repairs |
| `inventory-tick` | `inventory_tick` v1 | 39 | a carried extractor takes the kill's blood |
| `mob-killed` | `mob_killed` v1 | 40 | the kill's blood for that player |
| `screen` / `screen-draw` | `screen`, `screen_draw` v1 | 19 | the 11-slot layout and the tank readout |
| `tooltip` | `tooltip` v1 | 12 | "Blood: x/5,000 mB" on the extractor |
| `register-commands` / `perform-command` | `register_commands`, `perform_command` v1 | 8 | `/evilcraft info|blood|damage|held` (harness commands, upstream has none) |

## Upstream source read (analysis only, not copied)

<https://github.com/CyclopsMC/EvilCraft>, tag `1.21.1-1.2.99`, commit
`de23efdb83ea1b84addad6e3b1dc51a37147dc1a`. Files read:

- `src/main/java/org/cyclops/evilcraft/item/ItemBloodExtractorConfig.java`,
  `item/ItemBloodExtractor.java`
- `blockentity/BlockEntityBloodChest.java`, `blockentity/BlockEntityBloodChestConfig.java`
- `block/BlockBloodChestConfig.java`, `block/BlockBloodStain.java`,
  `block/BlockBloodStainConfig.java`, `blockentity/BlockEntityBloodStain.java`
- `blockentity/tickaction/bloodchest/{RepairItemTickAction,BulkRepairItemTickAction,BloodChestRepairActionRegistry,DamageableItemRepairAction,AnvilRepairAction}.java`
- `inventory/container/ContainerBloodChest.java`
- `core/blockentity/BlockEntityTankInventory.java`
- `client/render/blockentity/RenderBlockEntityBloodChest.java`
- `GeneralConfig.java` (the blood converters, unused here)

Bugs/quirks kept: the anvil step's 25× multiplier (see above); the blacklist is a
**regex** over the item id (`itemBlacklist = ["minecraft:stick"]`), which this slice
applies as an exact id; the extractor fills **every** extractor the player carries,
one at a time, until the amount is spent.

## Gaps (what this slice does not do)

1. **Recipes are not carried.** `blood_chest` needs `evilcraft:blood_infusion_core`
   (a crafted item, not an infusion) and `blood_extractor` needs `dark_spike` +
   `dark_gem`; none of those are in this slice, so both items are creative-only for
   now. Slice 2 adds the Blood Infuser that both hang off — see § **Slice 2**.
2. **The curse roll is not applied.** `randomBadEnchants = true`,
   `randomBadEnchantsChance = 10000` is recorded in `runtime.rs`
   (`BAD_ENCHANT_CHANCE`) but adding an enchantment component is not implemented.
3. **The BER chest model is not carried.** `RenderBlockEntityBloodChest` draws a
   chest model with `textures/model/blood_chest.png`; a content model cannot do a
   block-entity renderer, so the block is a cube over the mod's own
   `colossal_blood_chest` texture.
4. **Projectile kills give no blood.** Upstream hears any player kill whose damage
   source names the player (arrows included); the pin's `mob_killed` hook hears
   melee, sweep and spear only.
5. **`evilcraft:copy_tank_data`** (the loot function that carries the tank into the
   dropped block) has no Horizon equivalent; the block drops bare.
6. **The tank holds blood only by convention.** `block_entity_accepts_fluid` is not
   stamped at this pin, so another mod's pipe can push water into the tank; the
   chest then reads 0 mB and repairs nothing until blood is put back (no data loss:
   the foreign fluid is left untouched).
7. **No blood stain, colossal chest, purifier, dark ore, undead wood,
   spirits/vengeance, werewolves, promises/bowls, brooms, or the environmental
   accumulator** — the rest of the jar. `FINDINGS.md` lists the families. *(The Blood
   Infuser was in this list and is carried as of slice 2, the Blood Stain as of slice 5,
   the Colossal Blood Chest as of slice 7, the Dark Tank as of slice 8, the Purifier and
   the Blook as of slice 9, the undead wood as of slice 14 and the Environmental
   Accumulator (the base machine) as of slice 28 — see the slices below; the promise items
   are carried as its upgrades only.)*
8. **`/evilcraft blood|damage|held` are harness commands**, not upstream features
   (upstream has no commands at all in this area); they exist so the scenario can
   read and set a chest without a GUI.

## Deviations

- **Item fluid storage.** The extractor keeps its blood in the stack's
  `minecraft:custom_data` (`evilcraft:blood`, an int) rather than as a
  `Capabilities.FluidHandler.ITEM`: the pin's item fluid helpers carry only water and
  lava (API 147). The stack still saves, syncs and stacks by contents.
- **Blood is a tank id** (`evilcraft:blood`), not a world fluid: Horizon has no blood
  block or bucket ("the world itself has only vanilla's fluids").
- **The max health is read from the game's mob list** (`game.mobs`) in `mob_killed`,
  because at that point the mob is at 0 health and every typed helper
  (`native_mob`) filters the living. Reading the field is compile-checked and loud if
  the pin moves.
- **The repair tick is one global counter**, so every eligible slot repairs on the
  same tick; upstream ticks ten independent components. The rate per slot is the same
  (one point per two ticks), and the e2e measures it.
- The block template is `minecraft:furnace` (a horizontal `facing`, a full cube) and
  the sound is `minecraft:oak_planks` (upstream `SoundType.WOOD`).

## Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Verification

See `VALIDATION.md` for the ladder, the artifacts and the three e2e legs; the logs
are under `ports/_shared/evidence/evilcraft/`.

## Reviewer repairs (2026-11-11) — PR review items and what changed


Each item below is quoted from `ports/_shared/horizon-mods/reviews/pr-*-evilcraft.md` (the review is the specification), with what this repair did about it.

- **Reviewer:** licence notice not in the bundle
  **Repair:** `tools/package.py` ships `LICENSE` + `LICENSE-NOTICE.md` in the `.hnmod`; the carried `.hmod` carries `data/evilcraft/license/`.
- **Reviewer:** relative upstream link
  **Repair:** Already absolute (`https://github.com/CyclopsMC/EvilCraft`).
- **Reviewer:** upstream permission unverified
  **Repair:** `LICENSE-NOTICE.md` now records that the 1.21.1 jar's `META-INF/neoforge.mods.toml` declares `license="MIT"`, that the exact release's README declares **CC BY 4.0 for all code and images**, and that the repository has no root licence file (hence GitHub's 404). Resolved again in the 2026-11-18 review-fix pass: the package distributes under CC BY 4.0, see [`## Review fixes (2026-11-18)`](#review-fixes-2026-11-18).
- **Reviewer:** registry artifact delivery
  **Repair:** **Staging (orchestrator, not ours)**: the artifact is not in registry release/staging as `<sha256>.<ext>`; the orchestrator answers it with `horizon-mods#686` (no write access to the registry's releases). Every repackaged artifact below has a fresh sha256 for that re-push, and the author release must be re-uploaded from the port repository.

Skills: superpowers/using-superpowers,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Migration to the SDK format (2026-11-18)

Horizon's mod-API merge (horizon-rust/horizon#16941, launcher ≥ 0.2.70) retired `.hnmod`, and the
registry closed **#665** for it. This port is now one flat `.hmod`: content, native code and the
manifest in one archive, built by `cargo horizon-mod build` against **nightly
`0b14f8acfd97fa2c750e42795249dcc981178ca4`** (2026-11-18, launcher 0.2.78) and **mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**. Version **0.2.0** (the old PR carried 0.1.0; the form
refuses a duplicate while an older version's PR is open).

### What the package is now

```text
evilcraft.hmod                    130,338 B  sha256 a25beba6…7908f4
  horizon-mod.toml                the only manifest: id/name/version/api/side/capabilities + [native]
  Cargo.toml, Cargo.lock          depends on horizon-mod-api from .horizon/sdk/ (fetched, never packed)
  src/lib.rs                      the one #[mod_api::horizon_mod] impl Hooks
  src/runtime.rs                  9,629 B, byte-identical to the retired mixins/evilcraft/runtime.rs
                                  (sha256 5325b286…8c223a, unchanged before and after the ladder)
  src/blood.rs                    the two Parts, the kill, the commands, the tank/stack readers
  assets/evilcraft/  data/evilcraft/   the carried content, plus data/evilcraft/license/
  icon.png                        512x512, 99,194 B
  LICENSE, LICENSE-NOTICE.md, README.md, uses.json
```

### Files created, moved and deleted

| Action | Path |
|---|---|
| created | `horizon-mod.toml`, `src/lib.rs`, `src/blood.rs` |
| moved, unchanged | `mixins/evilcraft/runtime.rs` → `src/runtime.rs` (byte-identical, sha256 above) |
| moved | `content/assets/evilcraft/` → `assets/evilcraft/`, `content/data/evilcraft/` → `data/evilcraft/` |
| deleted | `evilcraft.hnmod`, `mixins/` (15 helper `.rs`, `horizon-mixin.toml`, `support.rs`), `content/` (sources + the built `content/evilcraft.hmod`), `compatibility.json`, `rust-toolchain.toml`, the standalone `Cargo.toml`/`Cargo.lock` |
| kept | `LICENSE`, `LICENSE-NOTICE.md`, `icon.png` (copied from the publish tree), `FINDINGS.md`, `PLAN.md`, `README.md`, `VALIDATION.md`, `tools/` |

### Manifest mapping

| retired | now |
|---|---|
| `horizon-mixin.toml` `[mod] id/version`, `[compatibility] horizon_revision` | `horizon-mod.toml`: `id`, `version`, `[native] horizon` (+ `game`, `mixins`) |
| `horizon-native.json` (one file per project) | gone; one `.hmod` **is** the mod, content included |
| `content/horizon-mod.toml` (a second manifest) | merged into the root manifest: `api = "0.2"`, `side = "both"`, `capabilities = ["registries"]` |
| `[[module]] runtime` / `state` (injected as `crate::game::evilcraft*`) | plain Rust modules `src/runtime.rs` / `src/blood.rs` in the same crate |
| `[[injection]]` (13 of them) + one helper `.rs` per hook | `#[mod_api::horizon_part]` impls, `Hooks` methods and two `Registrar` declarations |
| the AE2 embedding (`content_root` raw target, `native_data!`, `.horizon-cache` write) | **gone**: `assets/` and `data/` sit in the same package as `src/`, so nothing is embedded, written or registered twice |
| `Cargo.toml` `[lib] path = "mixins/evilcraft/runtime.rs"` | crate root `src/lib.rs` + `horizon-mod-api` from `.horizon/sdk/` |

### Each old hook, and what replaced it

| retired helper (hook) | SDK replacement | notes |
|---|---|---|
| `embedded_content.rs` (`content_root`, raw target) | nothing | content and code are one package |
| `block_entity.rs` (`block_entity` v1) | `Registrar::block_entity_type("blood_chest").blocks(&["blood_chest"]).build()` + `BlockEntityPart::block_entity` → `None` | the declaration owns the type; `None` is the empty saved compound |
| `block_entity_ticks.rs` | `BlockEntityPart::block_entity_ticks` → `event.ticks = true` | |
| `block_entity_container.rs` (`native_block_entity_container`) | `Registrar::block_container(&block, ModContainer { slots: 11, menu: Some("evilcraft:blood_chest_menu"), .. })` | no face reaches a slot, as before |
| `block_entity_fluids.rs` (`native_block_entity_fluids`) | `Registrar::block_fluids(&block, ModFluidTanks)` | **the risk area**: the tank contents are still the saved `fluids` list — `Fluid` (string) + `Amount` (int) per tank, `minecraft:empty` for an empty one — read and written by the engine in `crates/horizon-client/src/game/blocks/machines/native_fluids.rs`; the declaration must match it (`0xFF…`-style key names unchanged, same shape). `FLUIDS` (`Capabilities.Fluid.BLOCK`) now reads those tanks, so a pipe can still drain them |
| `block_entity_tick.rs` (`block_entity_tick` v1) | `BlockEntityPart::block_entity_tick` with `event.entity` (`ModBlockEntityView` → `items`, `nbt`, `data`) | the entity is out of the world during the call; the reply stays `Changed` because the tick writes `ticks` |
| `inventory_tick.rs` (`native_inventory_tick`) | **folded into `mob_killed`** | see the gap below: `ItemPart::inventory_tick`'s event carries no player, so nothing can name the `ItemPlace::PlayerSlot` to write. Upstream fills at the kill anyway (`fillForAllBloodExtractors`), and `mob_killed` hands the player's uuid over, so the port fills there and the kill cache is gone |
| `mob_killed.rs` (`native_mob_killed`) | `Hooks::mob_killed`; `host.entity(id)` → `host.living(..)` → `living.max_health(host)`; the roll from `level.with_random(host, \|random\| random.next_int_bound(span))` | no more `game.mobs[..].attrs.max_health`; no more reading the game's mob list |
| `screen.rs` (`native_screen`) | `BlockEntityPart::screen` → `mod_api::Screen` | same 11-slot layout, same inventory origin |
| `screen_draw.rs` (`native_screen_draw`) | `BlockEntityPart::screen_draw` → `DrawContext::text(&text, at, argb, shadow)` | colour is now **ARGB** (`0xFF404040`), was RGB |
| `tooltip.rs` (`native_tooltip`) | `ItemPart::tooltip`, attached to `evilcraft:blood_extractor` | only that item hears it |
| `register_commands.rs` | `Hooks::register_commands` → `Vec<mod_api::Command>` (`Command::new` / `Command::op`) | |
| `perform_command.rs` (`native_perform_command`, raw line) | `Hooks::run_mod_command`, a **parsed** `CommandInvocation` (`literals`, typed `arguments`), `Flow::Cancel` when handled | feedback via `host.commands().feedback(Text::literal(..))`; `pos` arrives resolved as `BlockPos` |

### Host calls the glue now makes (what replaced the old game access)

| retired (`crate::game::Game`) | now |
|---|---|
| `game.native_with_mod_block_entity(pos, \|e\| ..)` | `host.block_entity(level, pos)` → `BlockEntityRef`; `entity.data(host)`, `entity.item_slot(host, slot)`, `entity.merge_data(host, patch)`, `entity.set_data_slots(host, v)`, `entity.set_item_slot(host, tx, slot, stack)` inside `host.transaction(..)` |
| `game.world.block_entities.get(&key)` | `host.block_entity(level, pos)` |
| `game.held()` / `held_slot()` / `stack_in_mut()` / `hand_stack_replaced()` | `player.selected_slot(host)`, `ItemPlace::PlayerSlot { player: player.uuid(), slot }`, `place.stack(host)`, `player.set_inventory_slot(host, slot, stack)` |
| `game.native_acting_id()` | the hook's own player: `event.player` (`mob_killed`), `CommandSource::Player { player, .. }` (`run_mod_command`) |
| `game.world.random.next_int_bound(n)` | `level.with_random(host, \|r\| r.next_int_bound(n))` (needs `RandomSource` in scope) |
| `game.world.game_time` | `level.game_time(host)` |
| `game.mobs[..].attrs.max_health` | `host.living(host.entity(id)).max_health(host)` |
| `stack.data()/data_mut()` + `tidy()` | `ItemStack::{get,set,remove}` with this port's own `Component` descriptor for `minecraft:custom_data`; `set_damage`/`clear_damage` for damage |
| `game.native_text(batch, ..)` | `ScreenDrawEvent.draw.text(..)` |
| `game.native_feedback(Text)` | `host.commands().feedback(Text)` |

The blood in the extractor is still an int under the stack's `minecraft:custom_data`
(`evilcraft:blood`), and still removed entirely when it reaches 0 so an emptied extractor stacks
with a plain one; the tank is still `nbt["fluids"]`.

### Deviations that changed in the migration

1. **The kill fills the extractors; the inventory tick no longer does.** Upstream does exactly this
   (`ItemBloodExtractor.fillForAllBloodExtractors(player, ..)` on `LivingDeathEvent`); the retired
   port had to park the blood in a side cache because the old hook could not write an inventory
   slot. The cache, the per-player pending map and the mod's only global state are gone, so a
   restart cannot lose a kill's blood either.
2. **`/evilcraft held` no longer prints "pending N mB, K kills"** — there is no cache to report.
   The read form prints the held blood; the operator form still sets it.
3. **A repaired stack loses its damage component entirely** (`clear_damage`) rather than writing 0,
   so it stacks with a fresh one, which is what the retired `tidy()` gave.

### New and remaining gaps

1. **API gap (new, worth reporting upstream): `ItemPart::inventory_tick` names no player.** Its
   event is `{ stack, slot, selected }`, and the write route it documents — `ItemPlace::PlayerSlot
   { player, slot }` — needs the player's uuid, which only `host.acting_player()` might supply and
   that hook is not listed among the ones that swap a player's state in. Issue shape: *"the player
   a `inventory_tick` stack belongs to, in the event or as `ItemPlace`"*. The port does not depend
   on it: it fills at the kill.
2. `ModFluidTanks` is `#[non_exhaustive]`: it cannot be built with a struct literal from a mod; fill
   a `Default` (recorded as a trap below).
3. The slice's content gaps are unchanged: recipes are not carried (both items are creative-only),
   the curse roll is not applied, the BER chest model is a cube, projectile kills still give no
   blood (the pin's `mob_killed` hears melee, sweep and spear), `evilcraft:copy_tank_data` has no
   equivalent, and blood is a tank id, not a world fluid.

### Ladder (all run in one `build-slot.sh` lease, log: `ports/_shared/evidence/evilcraft/sdk-migration-ladder.log`)

```sh
cd ports/evilcraft
cargo fmt --check                                        # clean
cargo clippy --all-targets -- -D warnings                # clean
cargo test                                               # 17 passed; 0 failed
cargo horizon-mod build                                  # Built ./target/horizon-mod/evilcraft.hmod
cp target/horizon-mod/evilcraft.hmod evilcraft.hmod      # the deliverable lives in the port, not target/
cargo horizon-mod check evilcraft.hmod                    # exit 0, 130,338 B, sha256 a25beba6…
cargo horizon-mod fits evilcraft.hmod                     # exit 0: "0b14f8a  made for"
cargo horizon-mod check                                   # project mode: cargo check (host + wasm32) + uses
```

Through the shared registry (the campaign's only supported entry point):

```sh
BUILD_LOCAL=1 ports/tools/build-slot.sh run --job sdk-ec --port ports/evilcraft --step check -- \
    bash -lc 'cd ports/evilcraft && cargo horizon-mod check evilcraft.hmod'
```

`cargo horizon-mod check` prints *"native source: unsandboxed; not executed by the registry
check"*: the check validates the package, the manifest, the pins and the API-use list, and compiles
nothing. The compile is the separate `cargo check` (project mode) and `cargo test` above.

**No in-game run in this window.** `tools/e2e.sh` drives the retired ladder (`horizon.py stage →
build → ctl`) and `--dev-mod` loads `content/`, which no longer exists; the SDK package needs a game
built at `0b14f8a`, and the shared binaries on disk are the `1d63e0a` pair. The three e2e logs under
`ports/_shared/evidence/evilcraft/` are the **retired bundle's** evidence and stay as history — they
are not evidence about this package. The first in-game leg for this format is
`cargo horizon-mod run --game <a 0b14f8a game>`, which the wave must schedule once such a binary
exists.

### Traps this migration cost

1. **Run the tool with the port as the working directory, and force local.** `build-slot.sh run`
   forwards compile steps to the far box, which syncs the port into *its* root; `bash -lc 'cd
   ports/evilcraft && …'` then dies with "No such file or directory" there. `BUILD_LOCAL=1` (or a
   command without `cd`) is what worked.
2. **`cargo horizon-mod check <file>` and `fits <file>` resolve the path against the cwd**, so the
   same `cd` is needed; without it: `evilcraft.hmod: No such file or directory`.
3. **Host reads live on handles, not on the host.** `host.item_key_id(..)`, `host.player_level(..)`,
   `host.player_inventory_slots(..)`, `host.living_max_health(..)`, `host.level_game_time(..)` and
   `host.game_stack(..)` do not exist on `&dyn Host`/`&mut dyn ServerHost`; they are `key.id(host)`,
   `player.level(host)`, `player.inventory_slots(host)`, `living.max_health(host)`,
   `level.game_time(host)` and `place.stack(host)`. `rustc`'s *"there is a method `item_key` with a
   similar name"* is the tell.
4. **`ModFluidTanks` is `#[non_exhaustive]`** (unlike `ModContainer`): a struct literal is refused
   even with `..Default::default()`; assign fields on a `Default` value.
5. **`next_int_bound` needs `RandomSource` in scope**, or `rustc` offers `next_int`.
6. **A `BlockEntityPart` needs its `BlockPart` companion impl too**, each annotated with its own
   `#[mod_api::horizon_part]` (an empty `impl BlockPart for Chest {}` here). Registering the part on
   the block entity type is enough for the block-scoped hooks (`screen`, `screen_draw`): the
   installer expands the type's blocks onto the Part automatically.
7. **The artifact lands in `target/`**, which is disposable: copy it to the port root before
   recording (`evilcraft.hmod`), as the campaign's delivery rule says.
8. **The packer decides what travels.** It took `LICENSE`, `LICENSE-NOTICE.md`, `README.md`,
   `icon.png`, `assets/`, `data/`, `src/` and `uses.json`; the licence also rides as
   `data/evilcraft/license/` because `tools/stamp_license.py` now writes there.
9. `cargo fmt` in the port runs over `src/runtime.rs` too; it is already rustfmt-clean, so the
   byte-identical requirement survived (checked before and after: `5325b286…8c223a`).

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

### Changelog for the resubmission (verbatim)

> Supersedes #665, closed because Horizon retired `.hnmod` (#17992). Changes: flat SDK package with
> `api = "0.2"` and `[native]` pinned to `0b14f8a`; hooks rewritten as `impl mod_api::Hooks`
> methods against typed hosts/events (the chest is a `BlockEntityPart`, the extractor an
> `ItemPart`, the kill and the commands global hooks; the tank and its slots are now
> `Registrar::block_fluids`/`block_container` declarations, and the AE2 content embedding is gone
> because one `.hmod` carries the content and the code); `runtime.rs` and its tests unchanged
> (17/17, byte-identical).

## Review fixes (2026-11-18) — registry source review #1168

Skills: superpowers/using-superpowers,systematic-debugging,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

File: `var/review-all/1168-evilcraft.md`. Package **0.2.1**, `evilcraft.hmod` 142,922 B, sha256
`dc620c8b8de282fd8ee2edca590774059a5ffa53866477942035469ffd1cfb0c`.

1. **Licence: MIT-only omitted the upstream README's CC BY 4.0 grant for code and images.**
   Resolved from the artefacts: the exact tag `1.21.1-1.2.100`'s `README.md` says *"All code and
   images are licenced under Creative Commons 4 (CC BY 4.0)"*, its `gradle.properties` says
   `license=MIT`. The README is the narrower grant and it covers the two carried textures, so the
   port now distributes under **CC BY 4.0** (`LICENSE` = the full CC BY 4.0 legal code) and keeps
   the MIT text as `LICENSE-MIT`; `LICENSE-NOTICE.md` records both grants, the attribution
   (rubensworks), the source tag and the changes. `tools/stamp_license.py` writes the three files
   into `data/evilcraft/license/` so they travel inside the package. **Entry change is the
   orchestrator's**: `license = "CC-BY-4.0"`.
2. **`src/blood.rs:278` `/evilcraft info` read any block entity with saved data at any loaded
   position (slots, damage, tank), and `mod_entity` accepted another mod's container.**
   Fixed on both axes: `info` is declared `Command::op(…, 2)` (the level `/data get block` needs)
   and its body re-checks `may_read(permission)`; `mod_entity` now requires the block at `pos` to
   be `evilcraft:blood_chest` and answers *"is not a Block Chest"* otherwise. Pinned by
   `the_readout_needs_an_operator_and_names_only_this_chest` (unit) and by the in-game phase
   **A2** (a vanilla chest with a custom name is refused) and **G** (a de-opped player is refused,
   the console re-ops). `cargo test`: **18 passed**.

**Found by the in-game leg (fixed here, not in the reviewer's list).** The Blood Chest's tick
`take()` the container slot and only wrote it back when blood remained, so a **fully drained
extractor was destroyed** instead of staying in its slot (upstream's
`EmptyFluidContainerInTankTickAction` leaves the container). The slot now keeps the item — an
extractor rewritten empty, any other item untouched (its custom data is never touched) — and the
e2e's phase F asserts `container evilcraft:blood_extractor@0` next to `tank 760`. The e2e also
gained phase **A2** (a vanilla chest with saved data answers *is not a Block Chest*) and **G**
(the de-opped player is refused). In-game: `PASS` + `E2E EXIT:0` (`evidence/evilcraft-e2e/`), the
same command on the package-less Nightly `EXIT:1`.

## Slice 2 — the Blood Infuser (2026-11-21)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. The port moves from
`0b14f8a` to the campaign pin; `.horizon/sdk` was deleted and refetched (the tool prints `SDK 0a875da`).
Package **0.2.2** — the form/PR discipline is the orchestrator's; this file records what the bytes are.

### The gap this slice closes, and why this family

From the slice-1 gap list (unchanged § *Gaps*, item 7):

> No blood stain, colossal chest, **purifier, blood infuser**, dark ore, undead wood, spirits/vengeance,
> werewolves, promises/bowls, brooms, or the environmental accumulator — the rest of the jar.

The **Blood Infuser** is the jar's central blood machine: every other machine's inputs (the infusion
core, the purifier, the promise chain) flow through it, and it is the only family in the remaining list
that is *both* self-contained and provable in a game at this pin. It also closes the other half of gap
1 for later slices: once `blood_infusion_core` exists, `blood_chest` and `blood_extractor` become
craftable with the jar's own recipes (still not carried — see the gaps below).

**Tier:** `deep` still governs the port; this slice is a `machines` family inside it — a block entity
with slots and a tank, a content menu type, a custom recipe type read as data, and a tick. No entity,
renderer or dimension, so it does not exceed the tier.

### What is in it

| Half | What | Source |
|---|---|---|
| Block | `evilcraft:blood_infuser` — `facing`/`lit` from the `minecraft:furnace` template, `strength 2.5`, `SoundType.STONE`, `requiresCorrectToolForDrops` | jar block + `BlockBloodInfuser`, `BlockBloodInfuserConfig` |
| Block entity | 7 slots (`SLOT_CONTAINER=0`, `SLOT_INFUSE=1`, `SLOT_INFUSE_RESULT=2`, 4 upgrade slots), a 10,000 mB blood tank, the infusion tick | `BlockEntityBloodInfuser` (`SLOTS`, `SLOT_*`, `LIQUID_PER_SLOT`) |
| Menu | `evilcraft:blood_infuser_menu` — 7 slots, 3 data slots (tank, progress, duration) | `ContainerBloodInfuser` (3 machine slots + 4 upgrade slots) |
| Recipe type | `evilcraft:blood_infuser`, read through `Host::recipes_of_type` — 9 of the jar's 40 files | `RecipeBloodInfuser`, `RecipeSerializerBloodInfuser` |
| Tier upgrades | `evilcraft:promise_tier_1..3` (items, creative-only here) → the machine's tier | `ItemPromise`, `BlockEntityWorking.Metadata.getTier` |
| Commands | `/evilcraft infuser <pos>`, `/evilcraft load <pos> <slot> <id>`, and `/evilcraft blood` now sets either machine's tank | harness only (upstream has no commands) |

The tick is upstream's: `TickComponent` adds one to the action's tick, runs it, and resets at the
recipe's `duration`; `InfuseItemTickAction.canTick` refuses while the tank cannot pay the recipe's
`input_fluid.amount`, so a stalled machine loses its progress; the product joins the result slot (same
item, room for `output_item.count`), one input leaves the infusion slot and the blood is drained once
at completion. `RecipeBloodInfuser.matches` gates on `tier <= machine tier`, and the machine's tier is
the promise in an upgrade slot — so with no promise the machine does nothing, which phase I proves.

Carried recipes (the jar's `blood_infuser/convenience/` files whose ingredient and product are both
items the game or this package has): `bone→blaze_rod` 2,500 mB/500 t, `wheat_seeds→nether_wart`
5,000/1,000, `sand→soul_sand` 2,500/1,000, `dirt→grass_block` 350/300, `cobblestone→netherrack`
500/500, `rotten_flesh→spider_eye` ×8 375/500, `brown_mushroom→red_mushroom` 2,000/150,
`skeleton_skull→zombie_head` 1,000/500, `zombie_head→creeper_head` 5,000/1,000.

### TDD: the red proof, before the implementation

`sdk-test-red.log` (a run with the tests written and `infusion_for`/`infuse_tick`/`machine_tier`/
`decode_infusion` stubbed):

```
test result: FAILED. 20 passed; 6 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s

---- runtime::tests::a_bone_becomes_a_blaze_rod_for_two_and_a_half_thousand_mb stdout ----
thread 'runtime::tests::a_bone_becomes_a_blaze_rod_for_two_and_a_half_thousand_mb' (1320410) panicked at src/runtime.rs:357:64:
a bone is infused
---- runtime::tests::a_tier_three_recipe_needs_a_tier_three_machine stdout ----
thread 'runtime::tests::a_tier_three_recipe_needs_a_tier_three_machine' (1320423) panicked at src/runtime.rs:388:9:
assertion failed: infusion_for(&recipes, "minecraft:bone", 3).is_some()
---- runtime::tests::a_tier_promise_is_the_machines_tier stdout ----
thread 'runtime::tests::a_tier_promise_is_the_machines_tier' (1320422) panicked at src/runtime.rs:438:9:
assertion `left == right` failed
  left: 0
 right: 1
```

Green: `sdk-test.log` — **26 passed, 0 failed**; `sdk-clippy.log` — `cargo fmt --check` clean,
`cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (all in `build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`)

| Step | Command | Result | Log |
|---|---|---|---|
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 413 API uses, content accepted | `sdk-project-check.log` |
| tests (red) | `cargo test` | **FAILED 6/26** | `sdk-test-red.log` |
| tests (green) | `cargo test` | **26 passed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build` twice | **164,572 B**, sha256 `3c1dbf04…`, **`cmp` identical**, 61 entries, no `Cargo.lock` | `sdk-build.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, **164,572 B**, sha256 `3c1dbf04…`, `EXIT:0` | `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits evilcraft.hmod --build 0a875da` | `0a875da  made for`, `EXIT:0` | `sdk-fits.log` |
| fits, another build | `… --build 0b14f8a` | `0b14f8a  fits`, `EXIT:0` | `sdk-fits.log` |
| gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1** | report in the job |

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`launcher-game.sh build evilcraft` → `native-0a875da-19366e9d0373`, with the log line
`Compiling evilcraft (1 of 1)`; the export's `horizon-native-mods/evilcraft/{src,data}` and
`horizon-mod.toml` are byte-identical to the port (`diff -r` empty, `cmp` empty) — the game ran the
sources this package is built from.

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` | **PASS + `EXIT:0`** (phases A, A2, B–F, H–N) | `e2e-launcher.log` |
| control | `CONTROL=1 GAME=$CONTROL_GAME` | **FAIL + `EXIT:1`**: *without the package: no chest or infuser item, both blocks stayed `minecraft:air`* | `e2e-launcher-control.log` |
| selftest (slice 1) | `SELFTEST=1` | **FAIL + `EXIT:1`** at C (the pickaxe *was* repaired) | `e2e-launcher-selftest.log` |
| selftest (this slice) | `SELFTEST=infuser` | **FAIL + `EXIT:1`** at K (the bone *was* infused) | `e2e-launcher-selftest-infuser.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=4 ok=4 missing-exit=0
bad-exit=0`, exit 0.

Transcript of the new phases (verbatim from `e2e-launcher.log`):

```
== H: the Blood Infuser's own recipe files load, and an unknown id is refused ==
  Blood Infuser [206, 101, 0]: tank 0/10000 mB, tier 0, cont empty@0, in empty@0, out empty@0, progress 0, recipes 9/9
  block evilcraft:blood_infuser, 9/9 recipe files in force
  evilcraft:no_such_item is not an item this game has.
== I: a tier-3 recipe waits for a tier-3 machine (the tier gate) ==
  Blood Infuser [206, 101, 0]: tank 10000/10000 mB, tier 0, cont empty@0, in minecraft:bone@1, out empty@0, progress 0, recipes 9/9 t=…
  560 ticks at tier 0: the bone is untouched, no product, 10000 mB left
== J: the menu's seven slots, and the promise that tiers the machine ==
  Blood Infuser [206, 101, 0]: tank 10000/10000 mB, tier 3, cont empty@0, in minecraft:bone@1, out empty@0, progress 17, recipes 9/9 t=…
  the menu lists 7 slots; a Promise of Tenacity III in slot 303 makes the machine tier 3
== K: the bone is infused into a blaze rod for 2,500 mB in 500 ticks ==
  Blood Infuser [206, 101, 0]: tank 7500/10000 mB, tier 3, cont empty@0, in empty@0, out minecraft:blaze_rod@1, progress 0, recipes 9/9 t=…
  500 ticks: tank 10000 -> 7500 mB, one blaze rod for one bone
  took 1 x minecraft:blaze_rod out of the result slot into inventory slot 1
== L: every other carried recipe is crafted the way its file declares ==
  minecraft:rotten_flesh -> minecraft:spider_eye x8 for 375 mB in 500 ticks
  took 8 x minecraft:spider_eye out of the result slot into inventory slot 6
  … (all nine recipes assert product, count, consumed input and blood spent)
== M: the container slot empties a filled extractor into the tank ==
  extractor 1,000 mB -> tank 1000 mB, extractor 0 mB
== N: both machines break into themselves (loot tables and the mineable tag) ==
  evilcraft:blood_infuser: mined with a pickaxe, 1 on the ground, 0 picked up
  evilcraft:blood_chest: mined with a pickaxe, 1 on the ground, 0 picked up
```

Phase I is the infuser's own differential: the same machine, the same bone, the same full tank and 560
ticks produce nothing at tier 0 and one blaze rod for 2,500 mB once a tier-3 promise is in slot 303.
Phase N is a survival break (a creative player's break drops nothing at this pin — the first version of
the phase failed on exactly that), and it now proves **both** machines' loot tables and
`minecraft:mineable/pickaxe` membership.

### Coverage table (this package, family → proof)

| Family (jar) | Status | Proof |
|---|---|---|
| `blood_chest` block, item, menu, tank, repair tick | tested | A–D, F (slice 1, still green) |
| `blood_extractor` item, kill fill, tooltip | tested | E, F |
| `blood_infuser` block, menu (7 slots), tank, infusion tick | tested | H–M |
| `evilcraft:blood_infuser` recipe type (9 files) | tested | L (nine recipes, product + count + input consumed + blood spent) |
| tier gate (`RecipeBloodInfuser.matches` + `ItemPromise`) | tested | I (nothing at tier 0) vs J/K (infuses at tier 3) |
| `promise_tier_1..3` items as upgrades | tested (as upgrades) | J, K, L |
| loot tables + `minecraft:mineable/pickaxe` for both blocks | tested | N |
| harness commands `info`, `blood`, `damage`, `infuser`, `load`, `held` | tested | A2, B, D, F, H, I, M |
| `blood_stain`, `colossal_blood_chest`, `purifier`, `spirit_*`, `dark_tank`, `display_stand`, `environmental_accumulator`, `box_of_eternal_closure`, `entangled_chalice` | not ported | the rest of the jar's machinery (gap 7) |
| dark ore / gems, undead wood, vengeance/spirits, werewolves, brooms, misc items | not ported | gap 7; dark ore would need worldgen, inert at this pin |
| promise/bowl family (`bowl_of_promises_*`, `promise_acceptor_*`, speed/efficiency promises) | not ported | the promise items are carried as machine upgrades only; their crafting chain is a later slice |
| jar recipes for `blood_chest` / `blood_extractor` / `blood_infusion_core` | not ported | their ingredients (`hardened_blood_shard`, `dark_gem`, `dark_spike`, `dark_power_gem`) are not carried yet — gap 1 |
| 31 of the jar's 40 infuser recipes | not ported | their input or output is an evilcraft item this package does not carry; two are unreachable upstream (defects below) |
| `copy_tank_data` (the tank in the dropped block) | tested | O/P (6,500 mB broken, carried, re-placed; an empty chest carries nothing; a 20,000 mB payload clamps to 10,000) — slice 3 |
| projectile kills giving blood | **tested** | Q (slice 4: `living_death` credits the player's causing entity; a skeleton's arrow does not) |
| curse roll on repair | not ported | gap 2 (unchanged) |
| `experience` on infusion | not ported | upstream stores `xp` and drops it when the result is taken; a mod content menu has no slot-take hook to hang that on (deviation 1) |
| worldgen (dark ore) | blocked(configured-feature-not-registered) | mod worldgen is inert at `0a875da` (HANDOVER §9d 19) — not spent on |

### Deviations this slice adds

1. **No experience.** Upstream `BlockEntityBloodInfuser.xp` accumulates the recipe's `xp` and the
   result slot's `onTake` drops it at the player. The pin's content menu has no per-slot take callback
   (a `MenuPart` click hook may exist later), so the port neither stores nor awards it; no gameplay
   output is lost besides the points.
2. **No speed/efficiency promises.** The four upgrade slots exist and only the three tier promises are
   carried and read (the machine's tier). `promise_speed_*`/`promise_efficiency_*` are not carried, so
   their multipliers are not modelled.
3. **The tank is not resized by the tier.** Upstream multiplies the tank by the tier (`getTankTierMultiplier`,
   `1 << (tier * 2)`; the lang says ×2/×4/×8). The port keeps 10,000 mB for every tier; every carried
   recipe costs ≤ 5,000 mB, so nothing carried becomes unreachable.
4. **`lit` is never set.** The furnace template's `lit` state exists (its blockstate maps both values to
   the same model), but the tick does not flip it; upstream's `ON` property changes the model and the
   light level. Same cosmetic gap as the chest's.
5. **The tier is the highest promise anywhere in the upgrade slots.** Upstream refuses a second tier
   promise and gates which slot each tier may sit in (`getRequiredTierForSlot`); the port reads the
   highest of the four slots and does not police the index. One promise in any slot gives the same answer.
6. **The result slot is not `SlotRemoveOnly`.** A content menu cannot refuse placement per slot, so a
   player can put an item into the result slot; the machine will not overwrite it (the tick needs the
   slot empty or holding the product) and a pipe cannot reach it (`outputs = [container, result]`,
   `inputs = [container, infuse]`).
7. **Nine of forty infuser recipes.** The rest name items this package does not carry; each carried file
   is the jar's own bytes (only the directory flattened from `convenience/` to
   `recipe/blood_infuser/`), so a data pack can override or add them as upstream's `RecipeManager` allows.

### Upstream defects found (and what the port does instead)

1. **`rotten_flesh → leather` can never be made.** `convenience/minecraft_leather.json` (tier 1,
   375 mB) has the same input and the same cost as `convenience/minecraft_spider_eye.json` (tier 2,
   375 mB), and upstream's `getRecipe` takes the **highest tier** match
   (`BlockEntityBloodInfuser.recipeCache`: `max(comparingInt(getInputTier))`). The leather file is dead
   data upstream. The port does not carry it (`runtime::tests::a_rotten_flesh_makes_eight_spider_eyes`
   asserts the winner and the absence), and `runtime::infusion_for` documents the rule. Fixing it would
   mean changing a balance number (its tier or cost), which is not this campaign's call.
2. **`creeper_head → wither_skeleton_skull` cannot pay.** The file asks for **25,000 mB** of a
   **10,000 mB** tank (`BlockEntityBloodInfuser.LIQUID_PER_SLOT`), so `canTick` never passes and the
   recipe is unreachable without a tier upgrade (which multiplies the tank — deviation 3 does not).
   Not carried; `runtime::tests::every_carried_recipe_fits_its_tank_and_names_a_tier` pins that every
   carried recipe fits the tank. Worth an upstream report with defect 1.
3. **Not upstream — this port's own defect, found and fixed here:** both machines are
   `requires_tool: true` and the jar lists both in `minecraft:mineable/pickaxe`, but slice 1 never
   carried that tag, so **a survival break dropped nothing** (measured: a diamond pickaxe in hand, the
   block became air, `drops: []`). The tag now carries both blocks (`data/minecraft/tags/block/mineable/pickaxe.json`,
   the jar's own list) and phase N proves both drops. The chest's drop was untested before this slice.

### API notes this slice cost (worth an upstream issue/doc fix)

1. **A custom recipe type's serializer name is the recipe file's `type`.** `register_recipe_type("evilcraft:blood_infuser")`
   plus `register_raw_recipe_serializer(name, "evilcraft:blood_infuser")` with a *bare* `name` registers
   cleanly and then **crashes the game at data load**: `recipe …/minecraft_blaze_rod.json, unregistered
   recipe serializer evilcraft:blood_infuser`. Passing the type as the name
   (`register_raw_recipe_serializer("evilcraft:blood_infuser", "evilcraft:blood_infuser")`) is what works.
   The doc says "the name" without saying it is the file's `type`; the crash gives no hint.
2. **`Host::recipes_of_type` hands back each recipe's `json` already parsed** (`Arc<serde_json::Value>`),
   so a machine reads its own fields without a second parse — worth documenting for porters
   (`Recipe::json`), and the reason this port needs no JSON dependency of its own.
3. **`/evilcraft load` needs the `<id:id>` argument kind.** A `word` argument stops at `:`
   (`argument.entity...` style), and `string` is quoted-only, so an item id in a command needs `id`
   (delivered as `CommandArgumentValue::String`) — the campaign's `item`-argument trap applies to
   `fits`, this is the other side of it.

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

### Data-shape gate (`check_261_dialect.py`), and the one offender

```
$ python3 ports/tools/check_261_dialect.py ports/evilcraft/evilcraft.hmod
  FAIL evilcraft.hmod:data/evilcraft/loot_table/blocks/blood_chest.json: pools[0] spells "rolls": 1.0; 26.3 writes an integral roll as 1
data shape: 1 offender(s) in 11 recipe/loot file(s)
  ok   … the infuser's loot table, and all nine recipe files: bare item/tag strings
```

The one offender is slice 1's chest table, and `"rolls": 1.0` is one of the three shapes the checker's
own header calls **unverified** ("26.3 may well accept them"). It does: phase N breaks a fresh chest in
survival and gets its item (1 dropped). The three *fatal* shapes are clean — no `{"item": …}` ingredient
anywhere (the infuser's own `input_item` object is this mod's recipe type, which the checker reads as the
mod's own and accepts), no `"conditions": [ … ]` loot array, and both `requires_tool` blocks are in
`minecraft:mineable/pickaxe`. The value is left as the jar-verified bytes so the delivered package stays
byte-identical to the game build that produced the e2e evidence.

## Slice 3 — the tank in the dropped machine (2026-11-21)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.3**
(0.2.2 was the last build this package had before the slice; the registry entry and the PR are the
orchestrator's).

### The gap this slice closes, and why this family

Slice 1's gap list, item 5, unchanged in the slice-2 section:

> **`evilcraft:copy_tank_data`** (the loot function that carries the tank into the dropped block) has no
> Horizon equivalent; the block drops bare.

It is the jar's own behaviour for **both** machines: `data/evilcraft/loot_table/blocks/blood_chest.json`
and `…/blood_infuser.json` both run `minecraft:copy_name` then `evilcraft:copy_tank_data`
(`LootFunctionCopyTankData`). Upstream source read for this slice:
<https://raw.githubusercontent.com/CyclopsMC/EvilCraft/master/src/main/java/org/cyclops/evilcraft/loot/functions/LootFunctionCopyTankData.java>
(the `master` branch's file, fetched 2026-11-21 — a raw fetch, so no commit hash is pinned; the two loot
tables were read from the jar itself, `ports/_shared/licence-cache/evilcraft-1.21.1-neoforge-1.2.100.jar`).
Its `run` copies the block entity's tank — and only the tank — into the item's fluid handler, setting the
item tank's capacity first; nothing else from the block entity travels. Blood is the mod's currency, so a
machine that loses its whole tank to a pickaxe is the gap a player notices first.

**Tier:** `deep` still governs the port; this slice is a `machines`/`logic` family inside it — a drop
listener and an item Part on the two machines, no new block, machine, entity or renderer. It does not
exceed the tier.

### What is in it

| Half | What | Source |
|---|---|---|
| Drop listener | `Hooks::block_drops` on both machines' blocks: the block entity's saved data is read from the event (`level.block_entity_data`) and the tank written onto the machine's own drop as `minecraft:block_entity_data` | `LootFunctionCopyTankData`, the two loot tables |
| Placement | `ItemPart::on_block_placed_by` on both machines' items: the placed machine takes the tank its item carried, clamped to 10,000 mB | upstream sets the item tank's capacity before inserting (`IFluidHandlerCapacity.setTankCapacity`) |
| Rules | `runtime::carried_tank` (an empty tank travels on nothing; a negative amount is not a tank) and `runtime::restored_tank` (the clamp) | `if (!resource.isEmpty())`, the capacity |

Nothing else changed: the payload is the **tank alone**. The engine already spills a mod container's
stacks as their own item entities when the block is removed
(`crates/horizon-client/src/game/spill.rs`, `PreRemove::Contents`), so a payload that also carried
`Items` would put every stack in the world twice — once on the ground, once inside the block when it is
placed back. Phase O puts a cobblestone in slot 0 and asserts both halves of that: the stack spills
(`items_left_on_ground: 2`), and the payload has no `Items` key and the replaced chest's slots are empty.

### The item's shape

```text
evilcraft:blood_chest  components: {"minecraft:block_entity_data":
                                     {id: "evilcraft:blood_chest",
                                      fluids: [{Amount: 6500, Fluid: "evilcraft:blood"}]}}
```

The `id` is the block entity **type**'s registry id (the same string as the block), because
`TypedEntityData.loadInto` only loads a payload that names the block entity it is placed as. This is the
route the campaign already proved for a machine's buffers (`industrialforegoing` 0.2.2,
`rftoolsutility` 0.2.1); the difference here is the container half above.

### TDD: the red proof, before the implementation

`sdk-test-red-slice3.log` (the three tests written, `carried_tank`/`restored_tank` stubbed to
`None`/`0`):

```
test result: FAILED. 26 passed; 3 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s

---- runtime::tests::a_broken_machine_carries_its_tank_and_an_empty_one_carries_nothing stdout ----
thread '…' panicked at src/runtime.rs:391:9:
assertion `left == right` failed
  left: None
 right: Some(6500)

---- runtime::tests::a_carried_tank_comes_back_whole stdout ----
thread '…' panicked at src/runtime.rs:400:48:
a filled tank travels

---- runtime::tests::a_doctored_tank_is_clamped_to_the_capacity_when_it_is_placed stdout ----
thread '…' panicked at src/runtime.rs:407:9:
assertion `left == right` failed
  left: 0
 right: 10000
```

Green: `sdk-test.log` — **33 passed, 0 failed** (30 before the slice; the three new ones plus four in
`src/tank.rs`: the payload holds the id and the tank and nothing else, an empty machine carries nothing,
a doctored payload is clamped, and each machine names its own block). `sdk-clippy.log`:
`cargo fmt --check` clean, `cargo clippy --all-targets -- -D warnings` 0 warnings.

The four `tank.rs` tests are the ones that would catch a regression of the two traps this slice had to
respect: a payload that grows an `Items` key (`a_broken_machine_carries_only_its_tank` asserts exactly two
keys) and a payload accepted past the capacity.

### The ladder (`build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, no `--target-dir`)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` | **FAILED 3/29** (`EXIT:101`) | `sdk-test-red-slice3.log` |
| tests (green) | `cargo test` | **33 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 455 API uses, 14 hooks, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **170,472 B**, sha256 `fde8475d…3590`, `cmp` identical, 62 entries, no `Cargo.lock` | `sdk-build.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `EXIT:0` | `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits evilcraft.hmod --build 0a875da` | `0a875da  made for`, `EXIT:0` | `sdk-fits.log` |
| fits, another build | `… --build 0b14f8a` | `0b14f8a  fits`, `EXIT:0` | `sdk-fits.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** | job report |
| artifact record | `sdk-artifact-0.2.3.txt` | bytes/sha/entries/manifest/runtime sha + check and fits lines | `sdk-artifact-0.2.3.txt` |

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`ports/tools/launcher-game.sh build evilcraft` → `native-0a875da-732cfde441bf`, with the log line
`Compiling evilcraft (1 of 1)`; the export's `src/`, `data/` and `horizon-mod.toml` are byte-identical to
the port (`diff -r`/`cmp` empty, `version = "0.2.3"`), so the game ran the sources this package is built
from.

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` | **`PASS` + `EXIT:0`** (A, A2, B–F, H–P) | `e2e-launcher.log` |
| control (no package at all) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the control game has neither item and both blocks stay `minecraft:air`, then the chest item does not register | `e2e-launcher-control.log` |
| selftest (slice 1) | `SELFTEST=1` | **`FAIL` + `EXIT:1`** at C (*the pickaxe was not repaired … damage 216*) | `e2e-launcher-selftest.log` |
| selftest (slice 2) | `SELFTEST=infuser` | **`FAIL` + `EXIT:1`** at K (*the bone was not infused …*) | `e2e-launcher-selftest-infuser.log` |
| selftest (this slice) | `SELFTEST=tank` | **`FAIL` + `EXIT:1`** at O (*the dropped chest carries none mB, expected 6500*) | `e2e-launcher-selftest-tank.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=5 ok=5 missing-exit=0 bad-exit=0`
(exit 0).

Transcript of the two new phases (verbatim from `e2e-launcher.log`):

```
== N: both machines break into themselves (loot tables and the mineable tag) ==
  evilcraft:blood_infuser: mined with a pickaxe, 1 dropped, 0 picked up
  evilcraft:blood_chest: mined with a pickaxe, 1 dropped, 0 picked up
== O: a broken machine's item carries its blood tank ==
  Blood Chest [202, 101, -4]: tank 6500/10000 mB, container empty@0, slots [0:minecraft:cobblestone@0], t=8080
  break: {"block":"minecraft:air","drops":{"evilcraft:blood_chest":1,"minecraft:cobblestone":1},"picked_up":{},"items_left_on_ground":2}
  the dropped evilcraft:blood_chest: Player59308 has the following entity data: {components: {"minecraft:block_entity_data": {id: "evilcraft:blood_chest", fluids: [{Amount: 6500, Fluid: "evilcraft:blood"}]}}, count: 1, id: "evilcraft:blood_chest"}
  the picked-up chest carries 6500 mB of evilcraft:blood in evilcraft:blood_chest, 0 stack(s)
  the cobblestone the chest held spilled on its own (2 item(s) left on the ground)
  Blood Chest [202, 101, -8]: tank 6500/10000 mB, container empty@0, slots [], t=8304
  placed again: tank 6500/10000 mB, slots empty
== P: an empty chest carries nothing, and a doctored payload is clamped ==
  Blood Chest [206, 101, -4]: tank 0/10000 mB, container empty@0, slots [], t=8352
  break: {"block":"minecraft:air","drops":{"evilcraft:blood_chest":1},"picked_up":{},"items_left_on_ground":1}
  the dropped evilcraft:blood_chest: Player59308 has the following entity data: {count: 1, id: "evilcraft:blood_chest"}
  an empty chest's item carries no block entity data: '{count: 1, id: "evilcraft:blood_chest"}'
  Blood Chest [206, 101, -8]: tank 0/10000 mB, container empty@0, slots [], t=8538
  placed again: tank 0/10000 mB
  the doctored chest: Player59308 has the following entity data: {components: {"minecraft:block_entity_data": {id: "evilcraft:blood_chest", fluids: [{Amount: 20000, Fluid: "evilcraft:blood"}]}}, count: 1, id: "evilcraft:blood_chest"}
  the doctored item asks for 20000 mB of evilcraft:blood
  Blood Chest [206, 101, -12]: tank 10000/10000 mB, container empty@0, slots [], t=8596
  206, 101, -12 has the following block data: 10000
  20,000 mB asked by the item, 10000 mB in the machine (saved 10000)
```

**Fail-capable, three ways.** (1) `SELFTEST=tank` inverts O's own assertion and exits 1 (log above).
(2) Phase P is the differential on the same block, the same survival break and the same block entity
path: a chest with **nothing** in its tank drops an item with no payload and places back at 0, so the tank
in O can only come from the listener reading the block entity. (3) The whole-package control
(`CONTROL=1 GAME=$CONTROL_GAME`) leaves both ids unknown. A *fourth* one — the same e2e against a package
built **without** the listener — was not produced: 0.2.2 (which had no `block_drops`) had already been
removed by the launcher's version cache, and rebuilding it costs a second game link; phase P is the same
item state a listener-less break leaves behind, and `SELFTEST=tank` is the assertion inverted.

### Harness facts learned here (record these before the next drop/listener slice pays for them again)

1. **`ctl entities`' `components` is the client's mirror and does not carry a mod component.** An item
   entity whose stack holds `minecraft:block_entity_data` reads `.item.components: null` there while the
   server holds it (measured: `/evilcraft probe` showed `applied=Ok(())` on a drop whose mirror was
   `null`). Read a held stack with `ctl command "data get entity @s SelectedItem"` and parse
   `… has the following entity data: {…}` — that is the server's own view and it shows the payload.
2. **`ctl break`'s reply is the server's drop count** (`{block, drops, picked_up, items_left_on_ground}`)
   and is a sturdier assertion than counting item entities on the client; `items_left_on_ground` is also
   the container-spill check. `break_into` and `break_survival` now use it.
3. **`data get block <pos> <path>` prints `<x>, <y>, <z> has the following block data: <value>`
   (`commands.data.block.query`), not the vanilla `… after scale factor of … is …` form** — that form is
   only used when a `scale` argument is given.
4. **A stale chat line is a real false-pass risk**: `SelectedItem` replies are read newest-first, so the
   helper waits for a line that differs from the previous one (`selected_item_line`), the same fix the
   infuser readout needed in slice 2.
5. **The launcher has one global build lock** (`.build.lock`): a `native-build` refuses with *"A native
   build or cache cleanup is running"* while another agent builds, so retry against `flock -n` rather
   than in a tight loop.

### Deviations this slice adds

1. **The payload is applied twice on a normal placement, harmlessly.** The engine applies the item's
   `minecraft:block_entity_data` to the new block entity before `on_block_placed_by` runs (the same
   behaviour `industrialforegoing` and `rftoolsutility` rely on), and `MachineItem` then writes the tank
   back only when the clamped value differs from what the machine holds — so a legal payload is written
   once (by the engine) and a doctored one is corrected by the Part. A machine with no payload is left
   exactly as the game placed it.
2. **A dispenser has no placer**, so the Part cannot reach the level to clamp; a dispenser-placed machine
   carries the payload unclamped until its own first tick, which writes the tank back through
   `write_tank` (clamped). No carried case is reachable through a dispenser (`block_entity_data` is only
   set by `/give`, creative pick-block or a drop).
3. **An explosion cannot carry the tank**: the event's block entity is gone for an explosion, exactly as
   upstream's `LootContextParams.BLOCK_ENTITY` is absent there, so a blown-up machine drops bare. This is
   upstream behaviour, not a gap.

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `copy_tank_data` on `blood_chest` and `blood_infuser` | **tested** | O (6,500 mB in, 6,500 on the item, 6,500 back after placing), P (empty → nothing; 20,000 → 10,000 in the readout *and* in the saved data) |
| the container's stacks on a broken machine | **tested (the opposite)** | O: the cobblestone in slot 0 spills as its own item entity, the payload has no `Items`, the replaced chest's slots are empty |

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 4 — projectile kills give blood (2026-11-21)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.4**.
The registry entry, the PR and the ledger stay the orchestrator's.

### The gap this slice closes, and why this family

Slice 1's gap 4, unchanged since:

> **Projectile kills give no blood.** Upstream hears any player kill whose damage source names the
> player (arrows included); the pin's `mob_killed` hook hears melee, sweep and spear only.

Upstream's rule is `ItemBloodExtractor.bloodObtainEvent(LivingDeathEvent)`: if
`event.getSource().getEntity() instanceof ServerPlayer`, every extractor that player carries takes
`floor(hp × 5) .. floor(hp × 40)` mB. **`living_death` is that same event at this pin** — NeoForge's
`LivingDeathEvent`, with the source's causing/direct ids and the weapon — so the fill moved there.
One hook hears every cause of death, so a melee kill cannot be double-filled (phase E is the
regression guard).

**Tier:** `deep` still governs the port; this slice is a `logic` family inside it — one listener on an
existing death moment, no block, machine, entity or renderer.

### Why not `loot_drops` (the shape the brief named), measured

`loot_drops` **does** carry the credit (`damage_source.causing` resolves to the player for a bow
kill — a temporary marker proved the rule reached its last step), but **a player-inventory write made
there does not survive the call**: the hook's own re-read saw the written stack, and `/evilcraft held`
read 0 afterwards. The write is inside the loot roll; `living_death` runs before the loot, where the
same write lands. (It is also the event upstream listens to.) Evidence in the job's probe runs.

Two further harness facts this cost, both recorded below: the pin captures a death's killing blow
only for a mod listening on `living_death`/`loot_drops`, and a player **switched** from survival to
creative no longer keeps a death-hook inventory write.

### What is in it

| Half | What | Source |
|---|---|---|
| Listener | `Hooks::living_death` → `runtime::killer`/`Credit`: the source's **causing** entity resolved through `host.entity`/`host.players`, a player's blow or arrow credited, a mob's arrow/fall/`/kill` not | `ItemBloodExtractor.bloodObtainEvent`, `LivingDeathEvent` |
| Rule | `runtime::Credit::{Player, Nobody}` + `Credit::fills` (the only credit that fills) | same |
| Harness | `/evilcraft held` replies end in `t=<game time>`, so a readout can never equal the previous one | the infuser's readout had the same fault |

`runtime::blood_from_kill`/`fill_extractor`/`kill_span` are unchanged; the amount is still
`floor(hp × 5) + nextInt(max(1, floor(hp × 40) − floor(hp × 5)))` on the level's random.

### TDD: the red proof, before the implementation

`sdk-test-red-slice4.log` (the three credit tests written, `Credit::fills` stubbed to `false`):

```
test result: FAILED. 35 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s

---- runtime::tests::a_players_word_or_arrow_kill_fills_the_extractor stdout ----
thread 'runtime::tests::a_players_word_or_arrow_kill_fills_the_extractor' (545841) panicked at src/runtime.rs:449:9:
assertion failed: Credit::Player.fills()
```

Green: `sdk-test.log` — **36 passed, 0 failed**; `sdk-clippy.log` — `cargo fmt --check` clean,
`cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (`build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, no `--target-dir`)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` | **FAILED 1/36** (`EXIT:101`) | `sdk-test-red-slice4.log` |
| tests (green) | `cargo test` | **36 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 467 API uses, 14 hooks, `EXIT:0` | `sdk-build-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **172,019 B**, sha256 `a6632c3c…90b8`, `CMP-IDENTICAL`, 62 entries, no `Cargo.lock` | `sdk-build-check.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `EXIT:0` | `sdk-build-check.log` |
| fits, the pin | `cargo horizon-mod fits evilcraft.hmod --build 0a875da` | `0a875da  made for`, `EXIT:0` | `sdk-fits.log` |
| fits, another build | `… --build 0b14f8a` | `0b14f8a  fits`, `EXIT:0` | `sdk-fits.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** | job report |

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`ports/tools/launcher-game.sh build evilcraft` → `native-0a875da-cc7e9092a372`/`…155194bd99f7`, with
`Compiling evilcraft (1 of 1)`; the export's `src/`, `data/` and `horizon-mod.toml` are byte-identical
to the port (`diff -r`/`cmp` empty, `version = "0.2.4"`), so the game ran the sources this package is
built from.

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` (with `OLD=1 OLD_GAME=<0.2.3 export>`) | **`PASS` + `EXIT:0`** (A, A2, B–F, H–R) | `e2e-launcher.log` |
| control (no package at all) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control.log` |
| selftest (slice 1) | `SELFTEST=1` | **`FAIL` + `EXIT:1`** at C (*the pickaxe was not repaired … damage 218*) | `e2e-launcher-selftest.log` |
| selftest (this slice) | `SELFTEST=blood` | **`FAIL` + `EXIT:1`** at Q (*a bow kill filled 0 mB, expected at least 100*) | `e2e-launcher-selftest-blood.log` |
| selftest (slice 2, 0.2.3) | `SELFTEST=infuser` | **`FAIL` + `EXIT:1`** at K — kept as history | `e2e-launcher-selftest-infuser.log` |
| selftest (slice 3, 0.2.3) | `SELFTEST=tank` | **`FAIL` + `EXIT:1`** at O — kept as history | `e2e-launcher-selftest-tank.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=6 ok=6 missing-exit=0
bad-exit=0` (exit 0).

Transcript of the new phases (verbatim from `e2e-launcher.log`):

```
== Q: a bow kill fills the carried extractor (every cause of death, the player's) ==
  the carried bow killed the zombie at 206.5,101,10.5
  Blood Extractor held: 541/5000 mB, t=8779.
  a 20 HP zombie killed by an arrow filled the carried extractor with 541 mB
== R: a skeleton's arrow kills the same mob and fills nothing (the kill's differential) ==
  Arrow has the following entity data: {NoGravity: 1b, Motion: [0.0d, 0.0d, 0.0d], damage: 100.0d, Owner: [I; -1676472134, 1616924017, -1795264654, 1366240336], …}
  Blood Extractor held: 0/5000 mB, t=8912.
  the skeleton's arrow killed the zombie and the extractor stayed at 0 mB
```

and the previous package's leg, first in the same run (`== the previous package (0.2.3): the same bow
kill fills nothing ==`): `Blood Extractor held: 0/5000 mB.` after the same bow kill.

**Fail-capable, three ways.** (1) `SELFTEST=blood` inverts Q's assertion and exits 1. (2) Phase R is
the rule's differential on the same extractor and the same mob: a lethal arrow whose `Owner` is read
back as the skeleton's UUID kills the zombie and leaves the extractor at 0, so only a *player's*
causing entity fills. (3) The whole-package control (`CONTROL=1`) fails at phase A's first check, and
the **previous package** (0.2.3, the launcher's export kept as `evilcraft-0.2.3`) runs the same bow
kill in the same run and reads 0 — the gap this slice closes.

### Harness facts learned here

1. **`loot_drops` cannot write a player's inventory at this pin.** A fill made there is visible to a
   re-read inside the hook and gone by the next tick. `living_death` (before the loot) lands.
2. **The pin only captures a mob's killing blow for a mod listening on `living_death`/`loot_drops`.**
   A port that registers only a later hook sees deaths with no source (the arena's `/kill` deaths
   still reach them, with a generic source and no player).
3. **A player switched from survival to creative stops keeping a death hook's inventory write.**
   Measured: the same bow kill filled 266 mB (creative from launch), 598 mB (survival), and 0 after a
   `gamemode survival` → `gamemode creative` switch. The kill phases therefore run in survival, where
   arrows are consumed and 32 are given (`arm_bow`), with Resistance 5 so the AI mob cannot kill the
   player mid-phase.
4. **A mob needs AI for projectile damage.** `NoAI:1b` freezes it so completely that an arrow does
   nothing (20 HP stays 20); melee still lands. Phase Q's target is an AI zombie; phase E's (melee)
   stays frozen.
5. **A skeleton's own arrow can be summoned**: `summon minecraft:arrow … {NoGravity:1b,Owner:<skeleton
   UUID int-array>,damage:100.0}`; `data get entity` reads `Owner` back for the assertion, then
   `data merge entity … {Motion:[-2.0,0,0]}` sends it. A frozen (`NoAI`) zombie takes no projectile
   damage, so the target zombie is AI.
6. **`/evilcraft held` now ends in `t=<game time>`**: the harness reads the newest chat line, and a
   readout that can repeat its exact text made a fixed wait read the previous one (the infuser's
   readout had the same fault in slice 2).

### Deviations this slice adds

1. **The fill is on `living_death`, not `loot_drops`** (see above). The credit rule is unchanged:
   upstream's causing entity. A tame wolf's kill credits the wolf (not its owner), as upstream does;
   a player killed by a player fills the killer's extractor, also as upstream's event would.
2. **The random is the level's, not the player's** (`player.getRandom()` upstream) — unchanged from
   slice 1, recorded there.
3. **No Vein Sword boost.** Upstream multiplies the span by `ItemVeinSwordConfig.extractionBoost` when
   the killing player holds an `ItemVeinSword`; the port does not carry that item, so no boost.

### Upstream defects fixed

None new. (`copy_tank_data`'s applier, the shadowed leather recipe and the 25,000 mB recipe are the
earlier slices'.)

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| a **projectile** kill by the player (arrow) fills the carried extractor | **tested** | Q: a 20 HP zombie at range, 32 arrows, 541 mB (100..799 asserted) |
| a **mob's** projectile kill fills nothing | **tested** | R: a skeleton's arrow (its `Owner` read back) kills the zombie, extractor 0 |
| the previous package (0.2.3) on the same bow kill | **tested (the gap)** | the run's first leg: 0 mB |
| melee kills still fill (the regression guard) | **tested** | E: 100..799 (unchanged phase) |
| `/kill` and the environment fill nothing | **tested** | R's `/kill` cleanup + phase C's empty-tank control; unit `the_environment_and_kill_command_fill_nothing` |
| projectile kills giving blood | **tested** | Q (was `not ported`) |

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 5 — the Blood Stain (`BlockBloodStain`, `BlockEntityBloodStain`) (2026-11-22)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.5**.
The registry entry, the PR and the ledger stay the orchestrator's.

### The gap this slice closes, and why this family

Slice 1's gap 7, unchanged since:

> No **blood stain**, colossal chest, purifier, blood infuser, dark ore, undead wood,
> spirits/vengeance, werewolves, promises/bowls, brooms, or the environmental accumulator —
> the rest of the jar.

`FINDINGS.md` (read from `BlockBloodStain`, `BlockEntityBloodStain`, `ItemBloodExtractor.onItemUseFirst`)
states the family precisely: a mob's **fall death** leaves a stain holding `bloodMBPerHP = 20` × its max
health mB in a **5,000 mB** tank, and a **crouching right-click with a Blood Extractor** drains it into the
extractor; a stain a committed change drains to 0 removes its block. It is the source end of the blood
economy the port already ships (extractor → infuser/chest), it is self-contained, and it is provable in a
game with one click — so it is the highest-value family left that fits the tier.

**Tier:** `deep` still governs the port; this slice is a `logic`/`machines` family inside it — one block
with a block entity and a small tank, and one item-use hook. No new machine, entity, renderer or
dimension.

### What is in it

| Half | What | Source |
|---|---|---|
| Block | `evilcraft:blood_stain` — the `minecraft:white_carpet` template (a 1-pixel shape on the floor, sturdy support below), `hardness 0.5`, `explosion_resistance 0.5`, `SoundType.STONE`, its item | jar block + `BlockBloodStain`, `BlockBloodStainConfig` |
| Tank | one **5,000 mB** tank in the block entity's saved `fluids` list, every face reaching it, **no input** (a pipe can drain, never fill), exactly upstream's `BlockEntityBloodStain.FluidHandler` (`insert` answers 0) | `BlockEntityBloodStain.CAPACITY`, its `FluidHandler` |
| Click | `ItemPart::use_on` on `evilcraft:blood_extractor`: a **crouching** right-click on a stain moves `min(stain, extractor room)` mB into the item; standing, another block, a full extractor and an empty stain all answer `Pass` | `ItemBloodExtractor.onItemUseFirst` |
| Removal | a click that empties the stain removes its block (`LevelRef::remove_block`) | `BlockEntityBloodStain.setAmount(0, true)` |
| Data | the jar's `blockstates/blood_stain.json` (12 weighted, rotated variants), `models/block/blood_stain_0..2.json`, `textures/block/blood_stain_0..2.png`, `textures/item/blood_stain.png`, its item model (the jar's parent is `cyclopscore:item/flat`, which this package does not carry), the lang keys, the creative-tab row, and the jar's `data/minecraft/tags/block/replaceable.json` | the jar's own files |
| Command | `/evilcraft stain <pos>` (the tank readout) and `/evilcraft blood <pos> <amount>` now reaching the stain, clamped to its own 5,000 mB | harness only (upstream has none) |

The rules are [`crate::runtime::stain_draw`] (`StainDraw { stain, extractor, moved }` and
`drains_the_stain`), `STAIN`/`STAIN_TANK`; the game side is [`crate::stain`]; the capacity-aware tank
readers are `blood::read_tank_with`/`write_tank_with` (the chest and infuser keep their 10,000 mB ones).

### TDD: the red proof, before the implementation

`sdk-test-red-slice5.log` (the four tests written, `stain_draw` stubbed to a zero move):

```
test result: FAILED. 36 passed; 4 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s

---- runtime::tests::a_crouching_click_moves_only_the_room_the_extractor_has stdout ----
thread '…' panicked at src/runtime.rs:512:9:
assertion `left == right` failed: the extractor had room for 1,000 mB
  left: 0
 right: 1000

---- runtime::tests::a_stain_with_less_than_the_room_empties_into_the_extractor stdout ----
thread '…' panicked at src/runtime.rs:521:9:
assertion `left == right` failed
  left: (0, 0, 0)
 right: (1000, 0, 1000)

---- runtime::tests::a_full_extractor_takes_nothing_and_leaves_the_stain_alone stdout ----
thread '…' panicked at src/runtime.rs:529:9:
assertion `left == right` failed
  left: 0
 right: 3500

---- runtime::tests::a_stain_never_holds_more_than_five_buckets stdout ----
thread '…' panicked at src/runtime.rs:539:9:
assertion `left == right` failed: a doctored stain gives at most its own tank
  left: (0, 0, 0)
 right: (5000, 0, 5000)
```

Green: `sdk-test.log` — **40 passed, 0 failed**; `sdk-clippy.log` — `cargo fmt --check` clean,
`cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (`build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, no `--target-dir`)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` | **FAILED 4/40** (`EXIT:101`) | `sdk-test-red-slice5.log` |
| tests (green) | `cargo test` | **40 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 494 API uses, 16 hooks, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **182,285 B**, sha256 `7a1ead32…0e69bc`, `CMP-IDENTICAL`, 75 entries, no `Cargo.lock` | `sdk-build.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `EXIT:0` | `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits evilcraft.hmod --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, `EXIT:0` | `sdk-fits.log` |
| fits, another build | `… --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, `EXIT:0` | `sdk-fits.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** | job report |
| dialect gate | `python3 ports/tools/check_261_dialect.py evilcraft.hmod` | unchanged: slice 1's one `"rolls": 1.0`; the new block file and tag are not recipes/loot | job report |
| artifact record | `sdk-artifact-0.2.5.txt` | bytes/sha/entries/manifest/runtime sha, check and fits lines, the packed `data/` list | `sdk-artifact-0.2.5.txt` |

The two `fits` runs name the **full** commit: with `--build 0a875da` the tool first asks GitHub for the
release list, and that was rate-limited (`403`) and connection-reset twice on 2026-11-22, while the full
sha is answered from `.horizon/cache/<sha>/` and prints the same `0a875da  made for`.

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`ports/tools/launcher-game.sh build evilcraft` → `native-0a875da-f476825c075c`, with the log line
`Compiling evilcraft (1 of 1)`; the export's `src/`, `data/` and `horizon-mod.toml` are byte-identical to
the port (`diff -r`/`cmp` empty, `version = "0.2.5"`), so the game ran the sources this package is built
from.

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` (with `OLD=1`, the 0.2.3 export) | **`PASS` + `EXIT:0`** (A, A2, B–F, H–U) | `e2e-launcher.log` |
| control (no package at all) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control.log` |
| selftest (slice 1) | `SELFTEST=1` | **`FAIL` + `EXIT:1`** at C (*the pickaxe was not repaired … damage 218*) | `e2e-launcher-selftest.log` |
| selftest (this slice) | `SELFTEST=stain` | **`FAIL` + `EXIT:1`** at S (*the crouching click moved 0 mB into the extractor, expected exactly the 1000 mB room it had*) | `e2e-launcher-selftest-stain.log` |
| selftest (slice 2, 0.2.3) | `SELFTEST=infuser` | `FAIL` + `EXIT:1` — kept as history | `e2e-launcher-selftest-infuser.log` |
| selftest (slice 3) | `SELFTEST=tank` | `FAIL` + `EXIT:1` — kept as history | `e2e-launcher-selftest-tank.log` |
| selftest (slice 4) | `SELFTEST=blood` | `FAIL` + `EXIT:1` — kept as history | `e2e-launcher-selftest-blood.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=7 ok=7 missing-exit=0 bad-exit=0`
(exit 0).

Transcript of the new phases (verbatim from `e2e-launcher.log`):

```
== S: a crouching click with the extractor draws a stain's blood into it ==
  placed evilcraft:blood_stain at 204,101,-10
  Blood Stain [204, 101, -10]: tank 0/5000 mB, t=8972
  Blood Stain [204, 101, -10]: tank 3500/5000 mB, t=8990
  the stain's saved tank: 204, 101, -10 has the following block data: [{Amount: 3500, Fluid: "evilcraft:blood"}]
  Blood Extractor held: 4000/5000 mB, t=9030.
  crouch + right-click on 204,101,-10 (aim on evilcraft:blood_stain)
  Blood Extractor held: 5000/5000 mB, t=9070.
  Blood Stain [204, 101, -10]: tank 2500/5000 mB, t=9077
  extractor 4000 -> 5000 mB, stain 3500 -> 2500 mB (moved exactly 1000)
== T: a standing click moves nothing; a crouching click on stone moves nothing ==
  right-click on 204,101,-10 (aim on evilcraft:blood_stain)
  Blood Extractor held: 4000/5000 mB, t=9123.
  Blood Stain [204, 101, -10]: tank 3500/5000 mB, t=9129
  standing: extractor 4000 mB, stain 3500 mB (nothing moved)
  crouch + right-click on 204,101,-10 (aim on evilcraft:blood_stain)
  Blood Extractor held: 5000/5000 mB, t=9161.
  Blood Stain [204, 101, -10]: tank 2500/5000 mB, t=9167
  crouching: extractor 4000 -> 5000 mB, stain 3500 -> 2500 mB (the same click, sneaking)
  crouch + right-click on 204,101,-8 (aim on minecraft:stone)
  Blood Extractor held: 4000/5000 mB, t=9226.
  the same crouching click on minecraft:stone: extractor still 4000 mB
== U: a drained stain removes its block, and vanilla may replace it ==
  Blood Stain [204, 101, -10]: tank 400/5000 mB, t=9256
  crouch + right-click on 204,101,-10 (aim on evilcraft:blood_stain)
  Blood Extractor held: 5000/5000 mB, t=9289.
  a stain drained to 0 is gone (minecraft:air), and the extractor took its 400 mB (5000 mB)
  placed evilcraft:blood_stain at 204,101,-12
  right-click on 204,101,-12 (aim on evilcraft:blood_stain)
  a stone placed onto a stain landed above it (evilcraft:blood_stain stays, minecraft:stone above): minecraft:replaceable is inert at this pin
```

**Fail-capable, four ways.** (1) `SELFTEST=stain` inverts S's own assertion and exits 1 (log above).
(2) Phase T is the crouch rule's differential on the same stain and the same extractor: standing moves
nothing, and the *same* click crouching moves 1,000. (3) Phase T's second half is the block rule's
differential: the same crouching click on `minecraft:stone` moves nothing. (4) The whole-package control
leaves every id unknown, so S cannot even place the stain.

### Harness facts learned here (record these before the next thin-block slice pays for them again)

1. **`ctl look-at-block` cannot aim at a one-pixel block, and neither can `ctl interact`.** Both aim at
   the *cell's* centre (`pos + 0.5`), which for a stain is above its shape (`y .. y+0.0625`), so the ray
   sails over it: `no face of block [204, 101, -10] is visible from here`. A stain is aimed at with
   `ctl look-at <x+0.5> <y+0.02> <z+0.5>` (a point inside the shape) and clicked with `ctl mouse right
   click`; `ctl looking-at` then proves the crosshair is on `evilcraft:blood_stain`.
2. **A cell's centre is `+0.5` in *every* axis — not string concatenation.** `"$z.5"` for `z=-10` is
   `-10.5`, which is the centre of cell **-11**: the first aim was half a block off in z, read
   `minecraft:stone`, and cost a run. The helper computes the centre with `awk`.
3. **`ctl place` reports the block two ticks after its click**, so a click the client dropped (or the
   server applied a tick late) reads as *the block did not change*; the stain's placement helper re-reads
   after 20 ticks and only then falls back to a plain right-click on the floor, printing what it saw.
4. **`minecraft:replaceable` is not read at this pin.** It is a per-state block fact in the game's
   `facts` export (a mod block inherits its *template's* flag), and `BlockProperties` in
   `horizon-mods/src/content.rs` has no `replaceable` key, so a content block cannot set it. Measured: a
   stone placed onto a stain lands **above** it (phase U). The jar's `data/minecraft/tags/block/replaceable.json`
   is carried (it is upstream's own data) and is **inert** here; the gap is
   `blocked(replaceable-not-expressible)` for that one behaviour.
5. **A busy server can answer `/evilcraft held` five seconds late** (the chat is read newest-first, so a
   short budget reads the previous readout). The helper's budget is now 12 s of ticks; measured on
   `SELFTEST=stain`'s first attempt, where phase R timed out on a reply that arrived a moment later.
6. **An enderman in the cell blocks a placement, and the End spawns them.** `ctl place`'s
   *the block did not change (blocked by an entity, or the item cannot be placed)* was literal: a dump
   showed five endermen around the player, and the fallback click failed the same way. The stain's
   placement helper kills non-player entities within 8 blocks of the player first, as `arena` does at the
   start of the run; a mob's own phase must therefore not expect a mob it summoned earlier.

### Deviations this slice adds

1. **The stain is the `minecraft:white_carpet` template.** Its shape is vanilla's carpet (a 1-pixel box
   across the cell), which is upstream's `Block.box(0, 0, 0, 16, 1, 16)` exactly, but its **collision**
   is the carpet's 1-pixel box where upstream is `noCollision()`. The model, the blockstate and the four
   textures are the jar's own, so it draws as the jar's flat splash.
2. **No fall-death spawn yet.** Upstream's listener places (or tops up) a stain when a mob dies from
   **fall damage**, `bloodMBPerHP = 20` × its max health, capped at the tank. This slice is the block, its
   tank and the click; the spawn is the next slice — **closed by slice 6, below** — and the surface it
   needs is there: `living_death`'s
   `event.source` is a `HurtSource` with `damage_type` (`"minecraft:fall"`), `position` and the victim id,
   so the rule, the placement and its differential are expressible without a new hook. The e2e sets the
   tank with the harness command in the meantime.
3. **No particles.** Upstream spawns blood splashes on the click, on an attack and when an entity walks
   through; a content block has no client-side particle path in this port (same class as the chest's BER).
4. **No hopper support.** Upstream also lets a stain rest on a hopper (`blockstate.getBlock() == HOPPER`);
   the carpet template requires a face-sturdy block below, so a stain on a hopper cannot survive.
5. **The bloom of rotations is the jar's blockstate**, 12 weighted variants with `y` 0/90/180/270; the pin
   supports weighted variants, so each stain picks one at random as upstream does.
6. **The tank is not resized and holds blood only by convention**, exactly as the two machines'
   (gap 6 of slice 1): `block_entity_accepts_fluid` is not stamped, so another mod's pipe can push a
   foreign fluid in; the stain then reads 0 mB and the click moves nothing until blood is written back.

### Upstream defects fixed

None new. (`copy_tank_data`'s applier, the shadowed leather recipe, the 25,000 mB recipe and the missing
pickaxe tag are the earlier slices'.)

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `blood_stain` block, its item, blockstate, three models, four textures, lang, creative row | **tested** | S: placed from its own item, read back at `204,101,-10`, `0/5000 mB` |
| the stain's 5,000 mB tank in the saved `fluids` list | **tested** | S: `/evilcraft blood` sets 3,500 and `/data get block … fluids` reads `[{Amount: 3500, Fluid: "evilcraft:blood"}]` |
| the crouching click moves exactly the extractor's room | **tested** | S: 3,500 → 2,500 and 4,000 → 5,000, exactly 1,000 |
| a **standing** click moves nothing (the rule) | **tested** | T: extractor 4,000, stain 3,500 unchanged |
| a crouching click on a **vanilla** block moves nothing | **tested** | T: `minecraft:stone`, extractor 4,000 unchanged |
| a drained stain removes its block | **tested** | U: 400 mB out, cell `minecraft:air` |
| the jar's `minecraft:replaceable` entry | blocked(replaceable-not-expressible) | U measures it inert: a stone placed onto a stain lands above it |
| fall-death spawning (`bloodMBPerHP = 20`) | **tested** | slice 6: V (a 20 HP zombie's fall → `400/5000`), X (a second fall → `800/5000`, no second block), W (a sword kill leaves the cell air) |
| click/attack/walk-through particles | not ported | deviation 3 |
| `blood_stain` on a hopper | not ported | deviation 4 (template support rule) |
| `/evilcraft stain`, and `/evilcraft blood` reaching the stain | **tested** | S, T, U (every readout above) |

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 6 — a fall death leaves a Blood Stain (`BlockBloodStain.bloodStainedBlockEvent`) (2026-11-22)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.6**.
The registry entry, the PR and the ledger stay the orchestrator's.

### The gap this slice closes, and why this family

Slice 5's deviation 2, and its coverage row, named it exactly:

> **No fall-death spawn yet.** Upstream's listener places (or tops up) a stain when a mob dies from
> **fall damage**, `bloodMBPerHP = 20` × its max health, capped at the tank.

It is the source end of the stain slice 5 already ships (the block, its five-bucket tank and the
extractor's crouching click), it is self-contained, and the assertion is one number a scenario can
read: `/evilcraft stain <pos>`.

**Tier:** `deep` still governs the port; this slice is a `logic` family inside it — one listener on the
death moment the port already hears (`living_death`, slice 4), a level write and a tank merge. No new
block, machine, entity or renderer.

### Upstream source read (analysis only, not copied)

<https://github.com/CyclopsMC/EvilCraft>, `master` checkout at `ports/_shared/upstream/evilcraft`
(commit `aa81220`, read 2026-11-22):

- `block/BlockBloodStain.java` — `bloodStainedBlockEvent(LivingDeathEvent)`, the whole rule;
- `block/BlockBloodStainConfig.java` — `bloodMBPerHP = 20`, `spawnBlacklist = ["tconstruct:.*"]`,
  `spawnOnBlockEntities = false`, `noCollission()`, `strength(0.5F)`;
- `blockentity/BlockEntityBloodStain.java` — `CAPACITY = 5000`, `addAmount` clamps to it and removes
  the block at 0.

The rule as the file states it: when the death's source **is** the level's fall damage source (and the
mob is not a vengeance spirit), take `floor(entity x/y/z)`, read the block at `y-1`; if that is a stain
add to *it*, otherwise move to the mob's own cell and place a stain there when it is empty and can
survive; then add `20 × maxHealth` mB to the block entity at that cell. Upstream defers the write one
tick (`event.getEntity().getServer().execute(..)`) because Forge's fall handler caches the block it
landed on.

### What is in it

| Half | What | Source |
|---|---|---|
| Listener | `stain::on_death` from `Hooks::living_death`: only `event.source.damage_type == "minecraft:fall"`; the victim's own `EntityRef::block_position`, its max health through the same `blood::max_health` the extractor fill uses | `BlockBloodStain.bloodStainedBlockEvent` |
| Rule | `runtime::stain_blood` (`20 × hp`, capped at the tank), `runtime::fall_stain(victim, hp, below, own)` with `Cell::{Free, Stain(tank), Taken}` and `FallStain { cell, place, tank }` | the same file's order: below first, then the mob's own cell |
| Placement | `LevelRef::set_block` with the stain's own default state (`host.block_state_id(STAIN)`, `NEIGHBORS \| CLIENTS`), then the tank merged into the new block entity's saved `fluids` | `setBlockAndUpdate(pos, defaultBlockState())` + `addAmount` |
| Support | `room_for_stain`: the cell is `minecraft:air`/`cave_air`/`void_air` **and** `block_face_sturdy(below, Up, Center)` — the carpet template's own `canSurvive` | `isEmptyBlock` + `canSurvive` |

Nothing else changed: the extractor fill, the tank's serialisation, the click and the commands are the
earlier slices'. `/evilcraft stain` (slice 5) is the readout this slice's assertions use.

### TDD: the red proof, before the implementation

`sdk-test-red-slice6.log` (the five tests written, `stain_blood`/`fall_stain` stubbed to `0`/`None`):

```
test result: FAILED. 41 passed; 4 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s

---- runtime::tests::a_fall_never_fills_a_stain_past_its_five_buckets stdout ----
thread 'runtime::tests::a_fall_never_fills_a_stain_past_its_five_buckets' (196483) panicked at src/runtime.rs:690:9:
assertion `left == right` failed: an 8,000 mB fall fits 5,000
  left: 0
 right: 5000

---- runtime::tests::a_fall_one_cell_above_a_stain_tops_that_stain_up stdout ----
thread 'runtime::tests::a_fall_one_cell_above_a_stain_tops_that_stain_up' (196484) panicked at src/runtime.rs:672:9:
assertion `left == right` failed
  left: None
 right: Some(FallStain { cell: [10, 100, 20], place: false, tank: 800 })

---- runtime::tests::a_second_fall_tops_the_stain_it_lands_on_up_instead_of_placing_another stdout ----
thread 'runtime::tests::a_second_fall_tops_the_stain_it_lands_on_up_instead_of_placing_another' (196493) panicked at src/runtime.rs:659:9:
assertion `left == right` failed
  left: None
 right: Some(FallStain { cell: [10, 101, 20], place: false, tank: 800 })

---- runtime::tests::a_twenty_hp_zombies_fall_leaves_four_hundred_mb_in_its_own_cell stdout ----
thread 'runtime::tests::a_twenty_hp_zombies_fall_leaves_four_hundred_mb_in_its_own_cell' (196502) panicked at src/runtime.rs:643:9:
assertion `left == right` failed
  left: 0
 right: 400
```

The fifth test (`a_fall_with_no_cell_to_stain_leaves_the_level_alone`: `Cell::Taken` → `None`, zero and
negative health → no blood) passes against the stub by construction — it is the boundary a *wrong*
implementation would break, not one the stub breaks.

**A red run before it changed the rule.** The first draft of `fall_stain` only knew "the cell below is a
stain" and "the cell below is not", so a second death on the same spot would have found the mob's own
cell *occupied* and written nothing — the counterfactual's 800 mB would have failed in game. Re-reading
`BlockBloodStain.java` showed the second death tops up the block entity **in the mob's own cell** (the
mob stands on the stain), and the rule gained the `Cell::Stain` case; the red log above is the run
against that corrected rule, not the first draft.

Green: `sdk-test.log` — **45 passed, 0 failed**; `sdk-clippy.log` — `cargo fmt --check` clean,
`cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (`build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, no `--target-dir`)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` | **FAILED 4/45** (`EXIT:101`) | `sdk-test-red-slice6.log` |
| tests (green) | `cargo test` | **45 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 510 API uses, 16 hooks, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **185,614 B**, sha256 `b99d911e…1872c`, `CMP-IDENTICAL`, 75 entries, no `Cargo.lock` | `sdk-build.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `EXIT:0` | `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits evilcraft.hmod --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, `EXIT:0` | `sdk-fits.log` |
| fits, another build | `… --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, `EXIT:0` | `sdk-fits.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** | job report |
| dialect gate | `python3 ports/tools/check_261_dialect.py evilcraft.hmod` | unchanged: slice 1's one `"rolls": 1.0`; no new data file this slice | job report |
| artifact record | `sdk-artifact-0.2.6.txt` | bytes/sha/entries/manifest/runtime+stain sha, check and fits lines, the packed `data/` list | `sdk-artifact-0.2.6.txt` |

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`ports/tools/launcher-game.sh build evilcraft` → `native-0a875da-0d2d381f7c4f`, with the log line
`Compiling evilcraft (1 of 1)`; the export's `src/`, `data/` and `horizon-mod.toml` are byte-identical
to the port (`diff -r`/`cmp` empty, `version = "0.2.6"`), so the game ran the sources this package is
built from.

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` (with `OLD=1`, the 0.2.3 export) | **`PASS` + `EXIT:0`** (A, A2, B–F, H–W) | `e2e-launcher.log` |
| control (no package at all) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control.log` |
| selftest (slice 1) | `SELFTEST=1` | **`FAIL` + `EXIT:1`** at C (*the pickaxe was not repaired … damage 217*) | `e2e-launcher-selftest.log` |
| selftest (this slice) | `SELFTEST=fall` | **`FAIL` + `EXIT:1`** at V (*the fall left a stain holding 0 mB, expected 20 x 20 = 400*) | `e2e-launcher-selftest-fall.log` |
| selftest (slices 2–5, history) | `SELFTEST=infuser|tank|blood|stain` | `FAIL` + `EXIT:1` — kept as history | `e2e-launcher-selftest-*.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=8 ok=8 missing-exit=0
bad-exit=0` (exit 0).

Transcript of the new phases (verbatim from `e2e-launcher.log`):

```
== V: a mob's fall death leaves a Blood Stain holding its blood ==
  Blood Stain [204, 101, -6]: tank 400/5000 mB, t=9625
  204, 101, -6 has the following block data: 400
  the 20 HP zombie died of its fall and left evilcraft:blood_stain at 204,101,-6 holding 400 mB
== X: a second fall death on the same cell tops the stain up to 800 mB ==
  Blood Stain [204, 101, -6]: tank 800/5000 mB, t=9682
  204, 101, -6 has the following block data: 800
  a second fall death on the same cell: 400 -> 800 mB in one stain, no second block
== W: the same mob killed with a sword leaves the cell empty (the death's differential) ==
  the same cell after a sword kill is minecraft:air (no stain)
```

**Fail-capable, four ways.** (1) `SELFTEST=fall` inverts V's own assertion and exits 1. (2) X is the
counterfactual: the same cell, the same mob, a second fall — 400 → 800 in the *same* block, and the cell
above stays air, so a "second stain instead of a top-up" would fail. (3) W is the death's differential:
the same cell and the same zombie killed with a diamond sword leave `minecraft:air`, so the blood in V
and X can only come from the fall's damage type. (4) The whole-package control leaves every id unknown,
so V cannot even place a stain.

### The probe that found the two harness traps (kept as `probe-fall.sh`, not a verdict)

The first full run failed at V with *a fall death left 'minecraft:air'*. A diagnostic build (chat lines
from each step of `on_death`) and a throwaway probe showed the mod was never reached because the zombie
was not dying of a fall at all: summoned into a **one-cell** stone shaft, it died with
`type="minecraft:in_wall"` before it fell. With the shaft three cells wide the same run printed
`death type="minecraft:fall"`, `cell=[204, 101, -6]`, `health=20`, `own=Free`, `set_block … -> Ok(true)`,
`merge Ok(true) tank=400`, and a second drop `own=Stain(400) -> tank=800`. The diagnostics were removed
before the package was rebuilt; the probe stays as `ports/_shared/evidence/evilcraft-e2e/probe-fall.sh`
(its own `EXIT:0` is a probe, not this slice's evidence).

### Harness facts learned here (record these before the next fall/placement slice pays for them again)

1. **A mob summoned into a one-cell shaft dies of `minecraft:in_wall`, not of the fall.** Three cells of
   air inside the shaft is enough; the stone shell can be five cells wide.
2. **`HurtSource.position` is `None` for a fall death** (measured: `type="minecraft:fall" causing=0
   direct=0 pos=None`). The victim's own `EntityRef::block_position` is the cell upstream reads, and it
   is exact at `living_death` (the mob is still in the level).
3. **`"$z.5"` for `z=-6` is `-6.5`, the centre of cell -7** — the same half-cell trap slice 5 paid for.
   The summon point is computed with `awk` (`x + 0.5`), and the run asserts the cell the blood landed in.
4. **A 1 HP zombie still has 20 max health**, so `{Health:1.0f}` makes a six-block drop lethal while the
   stain's 400 mB proves the *max* health is the field upstream multiplies (a current-health reading
   would give 20).
5. **The launcher's `native-build` is content-addressed and says *Up to date (no build needed)* when the
   sources match an existing build** — and `launcher-game.sh`'s `built_tag` fallback then picks the
   **newest** tag with a byte-identical *manifest*, which can be a different (stale) build of the same
   version. Always `diff -r` the export against the port after a build (this run caught a diagnostic
   build being exported that way) and delete the stale tag rather than trusting the printed tag.
6. **`/evilcraft stain` reads the block entity's clamp, `/data get block … fluids` reads the saved
   compound** — both were asserted (400 and 800 in each), so a readout that disagreed with the save
   would fail.

### Deviations this slice adds

1. **The stain is placed at the death, not one tick later.** Upstream defers the write because Forge's
   fall handler caches the landed block; at this pin `living_death` is the engine's own event and the
   write lands where the mob died (measured in V/X). The rule and the numbers are unchanged.
2. **`canSurvive` is the carpet template's rule**: the cell must be air and the block below a sturdy
   face. Upstream additionally refuses a block below that has a block entity (`spawnOnBlockEntities =
   false`) and accepts a hopper (`blockstate.getBlock() == HOPPER`); slice 5's deviation 4 already
   records that a stain on a hopper cannot survive here, and the block-entity case is accepted by the
   pin's rule where upstream refuses it.
3. **The `tconstruct:.*` spawn blacklist is not carried**: Tinkers' Construct is not in this port's
   carried set, so no block the port ships can match it.
4. **The vengeance-spirit exclusion is not modelled**: `EntityVengeanceSpirit` is not carried.
5. **Max health is read at the death** (the mob is still alive at `living_death`), through the same
   helper the extractor fill uses — no stored "last health", no extra hook.

### Upstream defects fixed

None new. (`copy_tank_data`'s applier, the shadowed leather recipe, the 25,000 mB recipe and the missing
pickaxe tag are the earlier slices'.)

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| a mob's **fall death** leaves a stain, `bloodMBPerHP = 20` × max health | **tested** | V: a 20 HP zombie's fall → `evilcraft:blood_stain` at `204,101,-6`, `400/5000` mB in the readout **and** in the saved `fluids` |
| a second fall on the same cell **tops the stain up** | **tested** | X: `400 → 800` in the same block, `minecraft:air` above it (no second stain) |
| a death that is **not** a fall leaves no stain | **tested** | W: the same zombie killed with a diamond sword leaves the cell `minecraft:air` |
| the tank's 5,000 mB cap | **tested (unit + in game)** | `a_fall_never_fills_a_stain_past_its_five_buckets`; every in-game read is against `5000` |
| a fall with no cell to stain | **tested (unit)** | `a_fall_with_no_cell_to_stain_leaves_the_level_alone` |
| the `tconstruct:.*` spawn blacklist, `spawnOnBlockEntities`, the vengeance-spirit exclusion | not ported | deviations 3–4 (none of the three is in this port's carried set) |

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 7 — the Colossal Blood Chest (`BlockColossalBloodChest`, `BlockEntityColossalBloodChest`) (2026-11-23)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.7**.
The registry entry, the PR and the ledger stay the orchestrator's.

### The gap this slice closes, and why this family

Slice 1's gap 7, unchanged since (quoted as slice 2's coverage row):

> No blood stain, **colossal chest**, purifier, … — the rest of the jar's machinery (gap 7).

It is the third machine of the blood economy the port already ships, its numbers are the Blood
Chest's own, and it is a **multiblock** — the family the parity rule names explicitly ("every
multiblock is built from the mod's own blocks, asserted to form, and one operation run"). The
assertion is a `formed` bit plus the repair rate, both readable through `/evilcraft colossal`.

**Tier:** `deep` still governs the port; this slice is a `machines`/`deep` family inside it — a
block entity with 45 repair slots, a 50-slot menu and a screen, a tank, and a structure rule read
from the world. No entity, renderer or dimension.

### Upstream source read (analysis only, not copied)

<https://github.com/CyclopsMC/EvilCraft>, clone at `ports/_shared/upstream/evilcraft` (tag
`1.21.1-1.2.100`, commit `aa81220`, read 2026-11-23):
`block/BlockColossalBloodChest.java`, `block/BlockColossalBloodChestConfig.java`,
`block/BlockReinforcedUndeadPlank.java`, `blockentity/BlockEntityColossalBloodChest.java`,
`blockentity/BlockEntityColossalBloodChestConfig.java`,
`inventory/container/ContainerColossalBloodChest.java` (+`Config`),
`blockentity/tickaction/bloodchest/BulkRepairItemTickAction.java`,
`blockentity/tickaction/EmptyFluidContainerInTankTickAction.java`,
`blockentity/tickaction/EmptyInTankTickAction.java`,
`core/blockentity/BlockEntityWorking.java`; plus the jar's own
`assets/evilcraft/{blockstates,models}/…colossal…`, `data/evilcraft/loot_table/blocks/…`,
`data/minecraft/tags/block/mineable/axe.json` and the lang keys.

### What the artefact says the family is (read, not guessed)

`BlockColossalBloodChest`, `BlockEntityColossalBloodChest`, `BlockReinforcedUndeadPlank`
(upstream clone at tag `1.21.1-1.2.100`, commit `aa8122019`), plus CyclopsCore's
`HollowCubeDetector`/`ExactSizeValidator`/`ExactBlockCountValidator` and the jar's own
`assets/`/`data/` files:

- **Structure:** `HollowCubeDetector` + `AllowedBlock[]` = reinforced undead planks (any count)
  + **exactly one** `colossal_blood_chest` (`ExactBlockCountValidator(1)`), with
  `ExactSizeValidator(new Vec3i(2, 2, 2))` → a **3×3×3 outer cube whose 27th cell is air**: 25
  planks plus one controller on the shell, the middle hollow. The jar's own lang says it too:
  *"make a **hollow** 3x3x3 structure of Reinforced Undead Planks … exactly one Colossal Blood
  Chest block somewhere in the structure wall, … not … in the middle of the structure"*.
  **The brief's "27 controllers in a cube" is not what the mod builds; the artefact wins and
  this is the shape that ships.**
- **Machine:** 45 repair slots (`ContainerColossalBloodChest.CHEST_INVENTORY_ROWS 5` ×
  `COLUMNS 9`), one container slot (`SLOT_CONTAINER`), four upgrade slots
  (`BlockEntityWorking.INVENTORY_SIZE_UPGRADES`), a 10,000 mB tank (`LIQUID_PER_SLOT`), the
  Blood Chest's `baseMBPerDamage = 5` and `ticksPerDamage = 2`, and an anvil step of
  `25 × 5 = 125 mB`. `BulkRepairItemTickAction.canTick` asks `tile.canWork()` first, and
  `canWork()` is `getSize() == ExactSizeValidator(2,2,2)` — an open shell repairs nothing. The
  container slot's `EmptyFluidContainerInTankTickAction.canTick` does **not** ask `canWork`, so
  a filled extractor still empties into the tank while the cube is open.
- **Block:** `requiresCorrectToolForDrops`, `strength(5.0)`, `SoundType.WOOD`, `noOcclusion`;
  the plank is `strength(5.0)`, `SoundType.WOOD`, `noOcclusion`, and both are in the jar's
  `minecraft:mineable/axe` tag. The chest's loot table runs `minecraft:copy_name` +
  `evilcraft:copy_tank_data`.

### What is in it

| Half | What | Source |
|---|---|---|
| Structure rule | `runtime::colossal_formed`: flood-fill of the mod's two blocks out from the controller (`HollowCubeDetector`), the region must be exactly the 26 cells of a 3×3×3 shell, the middle cell air (`ExactSizeValidator(2,2,2)`), and exactly one chest — this one (`ExactBlockCountValidator(1)`) | `getCubeDetector`, the lang |
| Block | `evilcraft:colossal_blood_chest` (template `minecraft:smithing_table` — a full cube with no state properties whose *class* is a container, see harness fact 1) and `evilcraft:reinforced_undead_planks` (template `minecraft:stone`) | `BlockColossalBloodChestConfig`, `BlockReinforcedUndeadPlankConfig` |
| Block entity | 50 slots (45 repair, the container slot at 45, four upgrade slots), the tick, the tank | `BlockEntityColossalBloodChest` (`SLOTS_CHEST`, `SLOT_CONTAINER`, `SLOTS`, `LIQUID_PER_SLOT`) |
| Menu | `evilcraft:colossal_blood_chest_menu` — 50 slots, 2 data slots (tank, capacity) | `ContainerColossalBloodChest` |
| Repair | the chest's own numbers: one damage point every two ticks for 5 mB, `minecraft:stick` never, a broken anvil 125 mB a step | `BulkRepairItemTickAction`, `BloodChestRepairActionRegistry` |
| Tank drop | the third `tank::Machine`: a broken controller's own item carries `minecraft:block_entity_data` with the tank, and placing it back clamps it to 10,000 mB | the chest's `copy_tank_data` route (slice 3) |
| Command | `/evilcraft colossal <pos>` (`formed`, tank, repair-slot count, slots, container, slots' damage); `/evilcraft blood` and `/evilcraft damage|load` now reach it | harness only (upstream has no commands) |

### TDD: the red proof, before the implementation

`sdk-test-red-slice7.log` (the eleven tests written; `colossal_formed` stubbed to `None`, the
rule not implemented). The two that assert a structure *forms* fail; the ones that assert a
wrong arrangement is refused pass against a stub by construction — they are the boundary a
*wrong* implementation breaks, and the in-game counterfactual (Z) is their leg:

```
test result: FAILED. 54 passed; 2 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s

---- runtime::tests::a_missing_shell_block_breaks_the_structure stdout ----
thread '…' panicked at src/runtime.rs:906:13:
assertion `left == right` failed: putting the plank back at [10, 103, -20] forms the cube again
  left: None
 right: Some([10, 101, -20])

---- runtime::tests::every_shell_cell_of_the_cube_can_be_the_controller stdout ----
thread '…' panicked at src/runtime.rs:882:21:
assertion `left == right` failed: a chest at [10, 101, -20] is a shell cell of the cube
  left: None
 right: Some([10, 101, -20])

test result: FAILED. 54 passed; 2 failed; …
EXIT:101
```

**A red run that changed the rule.** The first draft of `colossal_anchor` walked one cell out
of the controller on each axis (`CubeDetector.navigateToBorder`'s shape) and derived the cube's
corner from what it found. `every_shell_cell_of_the_cube_can_be_the_controller` proved that
wrong for a **hollow** cube: a shell cell whose inner neighbour is the middle cell sees *air*
behind it and is mistaken for the cube's edge, so a controller at a corner next to the hollow
(e.g. `[11, 102, -18]`) read `None`. The rule became the flood fill `HollowCubeDetector`
actually is; the red log above is the run against the stub of *that* rule, and the same test
went green with it.

Green: `sdk-test.log` — **56 passed, 0 failed** (45 before the slice + 11 new: the structure
constants, every shell cell as the controller, a missing plank, a filled middle, a second
chest, a chest in the middle, a lone chest/wall, a cube that is not exactly three wide, the
slot layout, the formed repair rate, the unformed gate). `sdk-clippy.log` — `cargo fmt --check`
clean, `cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (`build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, no `--target-dir`)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` | **FAILED 2/56** (`EXIT:101`) | `sdk-test-red-slice7.log` |
| tests (green) | `cargo test` | **56 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 518 API uses, 16 hooks, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **199,156 B**, sha256 `71f78499…b6d9f1`, `CMP-IDENTICAL`, 92 entries, no `Cargo.lock` | `sdk-build.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `EXIT:0` | `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits evilcraft.hmod --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, `EXIT:0` | `sdk-fits.log` |
| fits, another build | `… --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, `EXIT:0` | `sdk-fits.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** (56 tests, 0 clippy warnings, runtime byte-identical, check + fits, Skills line) | job report |
| dialect gate | `python3 ports/tools/check_261_dialect.py evilcraft.hmod` | 13 recipe/loot files; unchanged slice 1 `"rolls": 1.0`; **both new loot tables `ok`** | job report |
| artifact record | `sdk-artifact-0.2.7.txt` | bytes/sha/entries/manifest/runtime+colossal sha, check and fits lines, the packed data list | `sdk-artifact-0.2.7.txt` |

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`ports/tools/launcher-game.sh build evilcraft` → `native-0a875da-e9c9da9cf9df`, with the log
line `Compiling evilcraft (1 of 1)`; the export's `src/`, `data/` and `horizon-mod.toml` are
byte-identical to the port (`diff -r`/`cmp` empty, `version = "0.2.7"`), so the game ran the
sources this package is built from. (Two earlier builds were deleted, not exported: the first
had a `minecraft:stone` controller whose menu never opened, see harness fact 1.)

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` (with `OLD=1`, the 0.2.3 export) | **`PASS` + `EXIT:0`** (A, A2, B–F, H–W, **Y, Z, AA, AB**) | `e2e-launcher.log` |
| control (no package) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control.log` |
| selftest (slice 1) | `SELFTEST=1` | **`FAIL` + `EXIT:1`** at C | `e2e-launcher-selftest.log` |
| selftest (this slice) | `SELFTEST=colossal` | **`FAIL` + `EXIT:1`** at Y (*the hollow 3x3x3 shell … is not formed (formed=true)*) | `e2e-launcher-selftest-colossal.log` |
| selftest (slices 2–6, history) | `SELFTEST=infuser|tank|blood|stain|fall` | `FAIL` + `EXIT:1` — kept as history | `e2e-launcher-selftest-*.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=9 ok=9 missing-exit=0
bad-exit=0` (exit 0): the eight earlier legs stay green and the ninth is this slice's.

Transcript of the new phases (verbatim from `e2e-launcher.log`):

```
== Y: a hollow 3x3x3 shell forms one Colossal Blood Chest, which repairs one point a two ticks ==
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 0/10000 mB, repair 45, slots 46, container empty@0, [], t=9854
  a hollow 3x3x3 of evilcraft:reinforced_undead_planks around one controller: formed=true, 45 repair slots, 46 slots
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 955/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@241], t=9910
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 820/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@214], t=9964
  54 ticks: damage 241 -> 214 (27 points), tank 955 -> 820 (-135 mB)
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 970/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@243], t=9986
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 0/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@49], t=10455
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 0/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@49], t=10503
  the tank emptied: damage 243 -> 49 for 970 mB (194 points at 5 mB), and 40 more ticks repair nothing
== Z: open the shell and the machine stops (the counterfactual) ==
  Colossal Blood Chest [198, 101, -10]: formed=false, tank 0/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@49], t=10522
  Colossal Blood Chest [198, 101, -10]: formed=false, tank 1000/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@250], t=10542
  Colossal Blood Chest [198, 101, -10]: formed=false, tank 1000/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@250], t=10590
  one shell block out: formed=false, damage 250 and tank 1000 unchanged over 48 ticks
  Colossal Blood Chest [198, 101, -10]: formed=false, tank 1000/10000 mB, repair 45, slots 46, container evilcraft:blood_extractor@0, [0:minecraft:diamond_pickaxe@250], t=10682
  the menu lists 50 slots, and an extractor of 1,000 mB empties into the open machine's tank (1000 mB, container 0 mB)
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 930/10000 mB, repair 45, slots 46, container evilcraft:blood_extractor@0, [0:minecraft:diamond_pickaxe@242], t=10722
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 795/10000 mB, repair 45, slots 46, container evilcraft:blood_extractor@0, [0:minecraft:diamond_pickaxe@215], t=10775
  the plank back: formed=true, damage 242 -> 215 in 40 ticks again
== AA: the same pickaxe in a plain Blood Chest repairs at the same rate (the differential) ==
  Blood Chest [198, 101, -12]: tank 965/10000 mB, container empty@0, slots [0:minecraft:diamond_pickaxe@243], t=10838
  Blood Chest [198, 101, -12]: tank 825/10000 mB, container empty@0, slots [0:minecraft:diamond_pickaxe@215], t=10894
  plain chest: 56 ticks, damage 243 -> 215 (28 points), tank -140 mB — one point a 2 ticks for 5 mB, as the colossal chest's 27
== AB: the controller breaks into itself carrying its tank, and a plank drops itself ==
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 4000/10000 mB, repair 45, slots 46, container evilcraft:blood_extractor@0, [], t=11020
  break: {"block":"minecraft:air","drops":{"evilcraft:reinforced_undead_planks":1},"picked_up":{},"items_left_on_ground":1}
  a plank of the shell drops itself with an axe
  break: {"block":"minecraft:air","drops":{"evilcraft:blood_extractor":1,"evilcraft:colossal_blood_chest":1},"picked_up":{},"items_left_on_ground":2}
  the dropped evilcraft:colossal_blood_chest: Player66689 has the following entity data: {components: {"minecraft:block_entity_data": {id: "evilcraft:colossal_blood_chest", fluids: [{Amount: 4000, Fluid: "evilcraft:blood"}]}}, count: 1, id: "evilcraft:colossal_blood_chest"}
  the controller broke into itself carrying 4000 mB of evilcraft:blood
```

**Fail-capable, four ways.** (1) `SELFTEST=colossal` inverts Y's `formed` assertion and exits 1
(log above). (2) Z is the counterfactual: the *same* machine, the same damage-250 pickaxe and the
same 1,000 mB repair **nothing** over 48 ticks once one shell block is out, and the repair resumes
when the plank is back — a machine that ignored `canWork` would repair in both windows. (3) AA is
the differential: the same pickaxe, the same 1,000 mB and the same window in a plain
`evilcraft:blood_chest` cure the same number of points for the same 5 mB each, so the rate Y
measures is the Blood Chest's rule and not a colossal-specific one. (4) The whole-package control
leaves every id unknown, so Y cannot even place the controller.

### Harness facts learned here

1. **A mod container's menu opens only if the block's *template class* is one of the container
   classes.** `horizon-world/src/level/interact.rs` emits `PlayerEffect::OpenMenu` for
   `Class::AbstractFurnace | Anvil | Barrel | Beacon | BrewingStand | CartographyTable | Chest |
   … | SmithingTable | Stonecutter | TrappedChest | Lectern`, and nothing for `Class::Block`. A
   `minecraft:stone` controller therefore never opens its 50-slot menu: the click is accepted and
   `screen` stays `playing`, with **no error anywhere** (measured: the container was there — a
   stack in slot 0 spilled on break — and `/evilcraft colossal` read it fine). The other two
   machines hid this because they use `minecraft:furnace`. The colossal now uses
   `minecraft:smithing_table`: a full cube with **no state properties** whose class is a container,
   which keeps the blockstate a single `""` variant. The probe that found it is kept as
   `tools/probe-colossal.sh` (a diagnostic, not this slice's evidence).
2. **The `id:id` command argument namespaces a bare word.** `/evilcraft load … 0 empty` arrives as
   `minecraft:empty`, so the documented "`empty` clears the slot" never ran (it answered *"is not
   an item this game has"*). The command accepts both spellings now; AB's tank assertion depends
   on it (without the clear, the machine spent 110 mB repairing the pickaxe before the break and
   the dropped item carried 3,890 instead of 4,000).
3. **`ctl break` needs line of sight.** A far corner of the cube is behind the cube's own wall:
   `ctl break 200 103 -8` from outside reported *did not break*. Break a shell block on the near
   face (`198, 101, -8` here), and the controller on the same face.
4. **The machine repairs between a harness write and the readout.** `damage … 250` then a
   `colossal` read (which polls up to 160 ticks for a fresh line) shows `@241`, tank `955`. So the
   setup assertions are bounds (`≤ 250`, `≥ 900 mB`) and the *rate* is measured between two
   readouts, using the readout's own `t=` for the window (54 ticks → 27 points; 55 → 28).
5. **The tank-empty leg is one invariant, not two constants.** With 970 mB in the tank at the
   read, exactly 194 more points are payable: assert `damage_end == damage_start - tank/5` and
   `tank == 0`, never a literal damage value.
6. **The launcher is content-addressed and every source change is a new tag** (`…-2393d4c982cf`,
   `…-7c89aa82cc5d`, `…-e9c9da9cf9df` for 0.2.7's three builds), each with `Compiling evilcraft
   (1 of 1)` and the export `diff -r`-identical to the port. An old tag stays on disk and must not
   be mistaken for this build.

### Deviations this slice adds

1. **The efficiency discount is not modelled.** `BulkRepairItemTickAction.getRequiredFluid` scales
   the cost down by an `efficiency` that rises one per repaired point (capped 200) and decays by
   `baseConcurrentItems` each repair tick, so a large batch costs less than 5 mB a point upstream.
   The port charges the base 5 mB a point, as the brief asks ("reuse the existing
   `RepairItemTickAction` numbers, invent no new rule"). The measured rate (27 points for 135 mB,
   194 for 970) is therefore the *base* price; upstream's would drift below it on a long run.
2. **The four upgrade slots are storage only.** Upstream's `getUpgrades()` lists efficiency, speed
   and tier 1–3; none of their effects is modelled (no cheaper blood, no faster ticks, no tank
   multiplier). This matches the infuser's deviation 2/3; the slots exist so a carried promise can
   sit in them as upstream's GUI allows.
3. **The menu's slot order is the block entity's, not upstream's.** Upstream's container adds the
   container slot first and the 45 chest slots after it; the pin maps menu slot *n* to inventory
   slot *n*, so the port's screen lists the 45 repair slots (0–44), then the container (45), then
   the four upgrades (46–49). The container slot is menu slot 345 in `ctl` terms, not 300. The
   slot *counts* are upstream's.
4. **The structure is derived from the world on every tick, not saved.** Upstream saves a `size`
   and a detector re-runs it on place/destroy; the port's tick reads the 26 shell cells each time
   (a block entity's tick carries only its position, so the level is found among
   `Levels::list_levels` by the controller's own block). The rule and its answer are the same; a
   chunk unload of a shell cell unforms the machine until the chunk is back, where upstream's
   saved size would keep it formed.
5. **No `active` blockstate and no BER.** Upstream's `active` property selects between the chest
   model and an invisible one, and the animated chest is drawn by a block entity renderer. The
   port has no renderer (same class as the Blood Chest's cube), so the block is always the jar's
   `colossal_blood_chest` texture on a cube and no state property is declared.
6. **The block has no inventory faces.** Upstream's `ItemHandlerSlotMasked` exposes the container
   slot to every face and the repair slots to all but the bottom; the port declares no faces, as
   the Blood Chest and Infuser do, so a pipe or hopper moves nothing in or out. The menu and the
   tick are the routes.
7. **`copy_tank_data` reaches the third machine through the same `block_drops` route as the other
   two** (`minecraft:block_entity_data`), not through a loot function; the chest's `copy_name` is
   carried in the loot file and the tank is the listener's.

### Upstream defects fixed

None new. (`copy_tank_data`'s applier, the shadowed leather recipe, the 25,000 mB recipe and the
missing pickaxe tag are the earlier slices'.) One upstream oddity is recorded, not "fixed": the
jar's `blockstates/colossal_blood_chest.json` maps `active=false` to the *visible* model and
`active=true` to the invisible one, which is the inverse of what reading the property suggests;
the port draws the visible model in every state (deviation 5).

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `colossal_blood_chest` block, item, blockstate, model, texture, lang, creative row | **tested** | Y: placed from the game's own `/fill` + `/setblock`, read back at `198,101,-10` |
| the 3×3×3 hollow shell (`HollowCubeDetector` + `ExactSizeValidator(2,2,2)` + `ExactBlockCountValidator(1)`) | **tested** | Y: `formed=true` with 25 planks and one controller, middle air; unit tests for every shell cell, a missing plank, a filled middle, a second chest, a lone chest and an oversized cube |
| one shell block out → not formed | **tested** | Z: `formed=false` and no repair over 48 ticks; the unit `a_missing_shell_block_breaks_the_structure` |
| 45 repair slots, the container slot, the four upgrade slots | **tested** | Y/Z: `repair 45`, `slots 46`, the menu lists **50** slots (phase Z opens it) |
| the repair tick (`baseMBPerDamage 5`, `ticksPerDamage 2`, the anvil step) | **tested** | Y: 27 points / 135 mB in 54 ticks; AA: the plain chest 28 / 140 in 56; the anvil path is the shared `runtime::anvil_step` (slice 1's phase D) |
| the tank's 10,000 mB and the "until it empties" rule | **tested** | Y: 970 mB → 194 points → tank 0, 40 more ticks repair nothing |
| the container slot emptying a filled extractor **while unformed** | **tested** | Z: 1,000 mB extractor → tank 1,000, container 0 |
| `copy_tank_data` on the colossal chest (the tank in the dropped controller) | **tested** | AB: 4,000 mB broken, carried, read back from the dropped item's `minecraft:block_entity_data` |
| loot tables + `minecraft:mineable/axe` for both blocks | **tested** | AB: a plank drops itself, the controller drops itself, both with a diamond axe in survival |
| `/evilcraft colossal`, and `blood`/`damage`/`load` reaching the machine | **tested** | every readout above |
| the efficiency discount (`MAX_EFFICIENCY`, `baseConcurrentItems`) | not ported | deviation 1 |
| efficiency/speed/tier upgrades in the four upgrade slots | not ported | deviation 2 (the slots exist as storage) |
| the `active` blockstate and the animated BER chest | not ported | deviation 5 (no renderer at this tier's shape) |
| the jar's `colossal_blood_chest` / `reinforced_undead_planks` recipes | not ported | their ingredients (`blood_infusion_core`, `undead_planks`) are not carried — gap 1 |

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 8 — the Purifier is blocked; the Dark Tank (`BlockDarkTank`, `BlockEntityDarkTank`) (2026-11-23)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.8**.
The registry entry, the PR and the ledger stay the orchestrator's.

### The purifier: `blocked(no-purifier-action-table)` — measured, not guessed

The brief's first pick was the Purifier (`evilcraft:purifier`, the consumer of the Blood Chest's
curse roll), with a stop condition: *if the jar's purifier binds to items this package does not
carry (its actions are Java classes with no `data/evilcraft/recipe/purifier/`), stop and take the
`dark_tank`.* The artefact meets it:

- `unzip -l evilcraft-1.21.1-neoforge-1.2.100.jar | grep data/evilcraft | grep -i purif` → only
  `data/evilcraft/loot_table/blocks/purifier.json` and `data/evilcraft/recipe/crafting/purifier.json`;
  there is **no** `data/evilcraft/recipe/purifier/`. The behaviour is four Java classes registered in
  code (`blockentity/tickaction/purifier/PurifierActionRegistry.java`, upstream tag `1.21.1-1.2.100`,
  commit `aa81220`):
  - `ToolBadEnchantPurifyAction` — removes curses from any item (self-contained);
  - `DisenchantPurifyAction` — binds **`evilcraft:blook`** (`ALLOWED_BOOK`), an item this package
    does **not** carry (`data/evilcraft/horizon/item/` holds the extractor and the three promises; the
    blook's own recipe is a blood infusion of a book);
  - `CollectPotionPurifyAction` — binds `minecraft:glass_bottle` **and a `LivingEntity` in the
    block's AABB** (`getEntitiesOfClass(LivingEntity.class, new AABB(pos, pos+(1,2,1)))`);
  - `MobHeadDowngradePurifyAction` — vanilla heads, meaningful only with the Blood Infuser's head
    progression (which only this action consumes).
- A purifier that ships one of its four actions is an inert machine for the other three; the
  campaign's rule is that a stopped report naming the gap is the complete result (`mifa`'s precedent).
  The purifier is **not ported**: `blocked(no-purifier-action-table)`, needing `evilcraft:blook`
  (item + its infusion recipe), the entity query the potion action needs, and the head progression.

### The gap this slice closes, and why this family

Slice 1's gap 7, quoted as slice 7's coverage row:

> `blood_stain`, `colossal_blood_chest`, `purifier`, `spirit_*`, **`dark_tank`**, `display_stand`,
> `environmental_accumulator`, … | not ported | the rest of the jar's machinery (gap 7).

It is the brief's own fallback, it is a **tank** family (the port already carries four tanks and the
`copy_tank_data` drop route), and it gives the extractor a second sink in the field — the gesture the
Blood Stain already uses, in the other direction. **Tier:** the port is `deep`; this slice is a
`machines`-shaped family inside it (a block entity with one tank, an item Part, a command). No
entity, renderer or dimension.

### What the artefact says the family is (read, not guessed)

`BlockDarkTank`, `BlockDarkTankConfig`, `BlockEntityDarkTank` (upstream clone at tag `1.21.1-1.2.100`,
commit `aa81220`), plus the jar's own `assets/evilcraft/{blockstates,models}/dark_tank.json`,
`data/evilcraft/loot_table/blocks/dark_tank.json`, `data/evilcraft/recipe/crafting/dark_tank.json`
and the lang keys:

- **Tank:** `BlockEntityDarkTank.BASE_CAPACITY = 16000` mB, one tank, **no slots and no menu**
  (`BlockEntityTankInventory` with `0, 0` slots).
- **Click:** `BlockDarkTank.useItemOn` → `FluidUtil.interactWithFluidHandler(player, hand, world, pos, UP)`:
  a held fluid container empties into the tank; a click **without** a container toggles `enabled` and
  prints `amount / capacity mB` in the action bar. `enabled` gates the server ticker, which pushes the
  tank down into a handler below, or fills container items/players standing under it.
- **Block:** `strength(0.5)`, `SoundType.GLASS`, a 14/16 shape (`Block.box(2, 0.02, 2, 14, 15.98, 14)`);
  the model is a custom `evilcraft:dark_tank` loader that renders the fluid — not expressible as
  content, so the port draws a cube over the jar's own two textures (deviation 2).
- **Item:** `ItemBlockFluidContainer` — a block item carrying its tank and capacity; the loot table
  runs `copy_name` + `copy_tank_data`.
- **Recipe:** `dark_gem` + `c:ingots/iron` + `c:glass_blocks`; `dark_gem` is not carried (gap 1), so
  the recipe is not either. The three `special/` recipes (combine, clear, large) are crafting-special
  recipes — gap 1 again.

### What is in it

| Half | What | Source |
|---|---|---|
| Block | `evilcraft:dark_tank`, template `minecraft:glass` (full cube, no state properties, no tool needed), `hardness 0.5`, `sounds minecraft:glass` | `BlockDarkTankConfig` |
| Block entity | one 16,000 mB tank, saved as the pin's `fluids` list; no tick, no slots, no menu | `BlockEntityDarkTank` |
| Click | a **crouching** right-click with a filled Blood Extractor pours as much as fits and keeps the rest in the item | `BlockDarkTank.useItemOn` → `FluidUtil`, through the port's own container |
| Tank drop | a broken tank's own item carries `minecraft:block_entity_data` with the tank, clamped to 16,000 on placement | the chest's `copy_tank_data` route (slice 3) |
| Command | `/evilcraft darktank <pos>` (`tank`, capacity) and `/evilcraft blood` reaching the 16,000 tank | harness only (upstream has no commands) |

### TDD: the red proof, before the implementation

`sdk-test-red-slice8.log` (seven tests written, the rules stubbed: `tank_fill` returning zeros,
`drain_container_into` returning `(0, 0)`, `carried_tank_with`/`restored_tank_with` returning
`None`/`0`, `Machine::DarkTank.capacity()` returning the machines' 10,000):

```
test result: FAILED. 57 passed; 6 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s

---- runtime::tests::a_filled_extractor_empties_into_a_dark_tank stdout ----
thread '…' panicked at src/runtime.rs:1214:9:
assertion `left == right` failed: a 5,000 mB extractor fits a fresh 16,000 mB tank whole
  left: (0, 0, 0)
 right: (5000, 5000, 0)

---- runtime::tests::a_dark_tank_takes_only_its_room_and_the_extractor_keeps_the_rest stdout ----
thread '…' panicked at src/runtime.rs:1224:9:
assertion `left == right` failed: the tank had room for 2,000 mB
  left: 0
 right: 2000

---- tank::tests::a_dark_tank_carries_its_sixteen_buckets stdout ----
thread '…' panicked at src/tank.rs:314:9:
assertion `left == right` failed
  left: 10000
 right: 12000

failures:
    runtime::tests::a_dark_tank_payload_carries_sixteen_buckets_and_comes_back_clamped
    runtime::tests::a_dark_tank_takes_only_its_room_and_the_extractor_keeps_the_rest
    runtime::tests::a_doctored_dark_tank_is_read_at_its_own_capacity
    runtime::tests::a_filled_extractor_empties_into_a_dark_tank
    runtime::tests::a_full_dark_tank_or_an_empty_extractor_moves_nothing
    tank::tests::a_dark_tank_carries_its_sixteen_buckets

test result: FAILED. 57 passed; 6 failed; …
EXIT:101
```

The seventh new test (`a_dark_tank_holds_sixteen_buckets`, the two constants) passed against the
stubs by construction; it is the boundary a wrong capacity breaks (the in-game `0/16000` readout is
its leg). Green: `sdk-test.log` — **63 passed, 0 failed** (56 before + 7). `sdk-clippy.log` —
`cargo fmt --check` clean, `cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (`build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, no `--target-dir`)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` | **FAILED 6/63** (`EXIT:101`) | `sdk-test-red-slice8.log` |
| tests (green) | `cargo test` | **63 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 519 API uses, 16 hooks, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **206,244 B**, sha256 `4d8f7f67…1de410`, `CMP-IDENTICAL`, 100 entries, no `Cargo.lock` | `sdk-build.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `EXIT:0` | `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits evilcraft.hmod --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, `EXIT:0` | `sdk-fits.log` |
| fits, another build | `… --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, `EXIT:0` | `sdk-fits.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** (63 tests, 0 clippy warnings, runtime byte-identical, check + fits, Skills line) | job report |
| dialect gate | `python3 ports/tools/check_261_dialect.py evilcraft.hmod` | 14 recipe/loot files; unchanged slice 1 `"rolls": 1.0`; **the new loot table `ok`** | job report |
| artifact record | `sdk-artifact-0.2.8.txt` | bytes/sha/entries/manifest/runtime+dark_tank sha, check and fits lines, the packed list | `sdk-artifact-0.2.8.txt` |

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`ports/tools/launcher-game.sh build evilcraft` → `native-0a875da-2a04e567b6f4`, with the log line
`Compiling evilcraft (1 of 1)`; the export's `src/`, `data/`, `assets/` and `horizon-mod.toml` are
byte-identical to the port (`diff -r`/`cmp` empty, `version = "0.2.8"`), so the game ran the sources
this package is built from (`e2e-export-check-0.2.8.log`).

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `launcher-game.sh run evilcraft` (with `OLD=1`, the 0.2.3 export) | **`PASS` + `EXIT:0`** (A, A2, B–F, H–W, Y, Z, AA, AB, **AC, AD, AE**) | `e2e-launcher.log` |
| control (no package) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control.log` |
| selftest (slice 1) | `SELFTEST=1` | **`FAIL` + `EXIT:1`** at C | `e2e-launcher-selftest.log` |
| selftest (this slice) | `SELFTEST=darktank` | **`FAIL` + `EXIT:1`** at AC (*the crouching click poured 0 mB into the tank, expected the 2,000 mB room it had*) | `e2e-launcher-selftest-darktank.log` |
| selftest (slices 2–7, history) | `SELFTEST=infuser|tank|blood|stain|fall|colossal` | `FAIL` + `EXIT:1` — kept as history | `e2e-launcher-selftest-*.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=10 ok=10 missing-exit=0
bad-exit=0` (exit 0): the nine earlier legs stay green and the tenth is this slice's.

Transcript of the new phases (verbatim from `e2e-launcher.log`):

```
== AC: a Dark Tank holds sixteen buckets, and a filled extractor's crouching click fills it ==
  Dark Tank [204, 101, 6]: tank 0/16000 mB, t=11077
  a fresh evilcraft:dark_tank at 204,101,6 reads 0/16000 mB
  Dark Tank [204, 101, 6]: tank 14000/16000 mB, t=11094
  Blood Extractor held: 5000/5000 mB, t=11122.
  crouch + right-click on 204,101,6 (aim on evilcraft:dark_tank)
  Dark Tank [204, 101, 6]: tank 16000/16000 mB, t=11162
  Blood Extractor held: 3000/5000 mB, t=11169.
  extractor 5000 -> 3000 mB, dark tank 14000 -> 16000 mB (the 2,000 mB room, the rest kept)
  the dark tank's saved tank: 204, 101, 6 has the following block data: [{Amount: 16000, Fluid: "evilcraft:blood"}]
== AD: a standing click pours nothing, and neither does a crouching click on stone ==
  Dark Tank [204, 101, 6]: tank 0/16000 mB, t=11200
  right-click on 204,101,6 (aim on evilcraft:dark_tank)
  Dark Tank [204, 101, 6]: tank 0/16000 mB, t=11224
  Blood Extractor held: 5000/5000 mB, t=11232.
  standing: extractor 5000 mB, dark tank 0 mB (nothing moved)
  crouch + right-click on 204,101,8 (aim on minecraft:stone)
  Blood Extractor held: 5000/5000 mB, t=11279.
  the same crouching click on minecraft:stone: extractor still 5000 mB
  crouch + right-click on 204,101,6 (aim on evilcraft:dark_tank)
  Dark Tank [204, 101, 6]: tank 5000/16000 mB, t=11319
  Blood Extractor held: 0/5000 mB, t=11327.
  crouching on the tank: extractor 5000 -> 0 mB, dark tank 0 -> 5000 mB
== AE: the broken tank drops itself carrying its blood, and places back full ==
  Dark Tank [204, 101, 6]: tank 12000/16000 mB, t=11356
  break: {"block":"minecraft:air","drops":{"evilcraft:dark_tank":1},"picked_up":{},"items_left_on_ground":1}
  the dropped evilcraft:dark_tank: Player81900 has the following entity data: {components: {"minecraft:block_entity_data": {id: "evilcraft:dark_tank", fluids: [{Amount: 12000, Fluid: "evilcraft:blood"}]}}, count: 1, id: "evilcraft:dark_tank"}
  Dark Tank [204, 101, 6]: tank 12000/16000 mB, t=11544
  the dark tank broke into itself carrying 12000 mB of evilcraft:blood, and places back at 12000/16000 mB
```

**Fail-capable, four ways.** (1) `SELFTEST=darktank` inverts AC's pour assertion and exits 1 (log
above). (2) AD is the counterfactual: the *same* tank, the *same* full extractor and the *same*
click **standing** pour nothing, and the same crouching click on `minecraft:stone` pours nothing,
while the same crouching click on the tank pours the whole 5,000 — a Part that ignored either the
crouch or the block would pour in one of those windows. (3) AC's clamp is its own differential: with
14,000 mB in the tank only 2,000 moves and the extractor keeps 3,000, so a click that drained the
whole container would fail. (4) The whole-package control leaves every id unknown, so AC cannot even
place the tank.

### Harness facts learned here

1. **The launcher's export carries every mod of its instance, not just this port's** — the game's
   `horizon-native-mods/` in `~/.cache/horizon-e2e/0a875da/evilcraft/` lists other ports' libs. The
   export check therefore compares this port's own directory (`horizon-native-mods/evilcraft/`)
   against the port, not the export root.
2. **A subagent's outer `echo EXIT:$?` wrapper swallows the leg's status.** `e2e-guard.sh` prints its
   own `EXIT:<rc>` from `wait "$child"`, so a `bash -c '…; echo EXIT:$?'` around the leg made a
   FAILing control look like `EXIT:0` (measured 2026-11-23: the first control log ended
   `EXIT:1 / EXIT:1 / EXIT:0`). Run the leg directly (`env CONTROL=1 … bash tools/e2e.sh`) and let
   its own trap and the guard report the status; `check-e2e-logs.py` reads the last `EXIT:` line.
3. **A `minecraft:glass` template block is a plain full cube** and drops through its own loot table
   with any tool (`requires_tool` unset): a diamond pickaxe breaks it in survival and `ctl break`
   reports the drop.
4. **`aim_at`/`crouch_click` work on a full-cube mod block at `h=0.5`** with the block's own id as
   the expected crosshair state (`evilcraft:dark_tank`); the stain's `h=0.03` is only for its
   one-pixel shape.

### Deviations this slice adds

1. **The click's gesture and its container are the port's own.** Upstream takes *any* right-click
   with any fluid-container item through the item fluid capability; this pin's capability items carry
   water and lava only, so the port's container is the extractor (custom data, as everywhere else) and
   its gesture is the crouching click the stain already uses. A standing click pours nothing (phase AD
   asserts it).
2. **The block is a cube over the jar's two textures.** Upstream's model is a custom
   `evilcraft:dark_tank` loader that draws the fluid inside a 14/16 block with a 14/16 shape; a content
   block cannot (same class as the Blood Chest's cube deviation), so the port's block is the full cube
   of the template with `dark_tank_side`/`dark_tank_up`.
3. **The auto-supply half is not carried.** `enabled`, the right-click readout in the action bar, the
   downward auto-fill into a handler or container items/players below, the in-inventory auto-fill
   (`autoFillBuckets`), the item's tank tooltip and the light emission are all part of
   `BlockEntityDarkTank.TickerServer` / `ItemBlockFluidContainer`; none is in this slice. The tank's
   own pipe faces are declared as outputs only (the machines' gap 6: no
   `block_entity_accepts_fluid` at this pin, so the tank would hold a foreign fluid and read 0).
4. **The block entity has no tick.** Upstream's ticker only drives deviation 3's auto-supply, so with
   it gone there is nothing to tick; the click writes the tank and the engine saves it.
5. **The recipe is not carried** (gap 1): `dark_gem` is not in the port, and the three `special/`
   recipes are crafting-special handlers this pin does not express as content.
6. **The creative tab lists the tank empty.** Upstream fills the tab with a tank per fluid, including a
   blood tank at every capacity step (`capacity << 2` up to `maxTankCreativeSize`); the port's tab
   holds the one plain block, and the blood is put in with the extractor.

### Upstream defects fixed

None new. (`copy_tank_data`'s applier, the shadowed leather recipe, the 25,000 mB recipe and the
missing pickaxe tag are the earlier slices'.) One upstream oddity is recorded, not "fixed": the
`dark_tank` model's `down` face uses `#up`, so both ends of the upstream tank show the top texture —
the port's cube keeps that (`cube_bottom_top` with `bottom` = `dark_tank_up`).

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `dark_tank` block, item, blockstate, model, texture, lang, creative row | **tested** | AC: placed from its own item at `204,101,6`, read back `0/16000 mB`; AE: broken and placed back |
| the 16,000 mB tank (`BlockEntityDarkTank.BASE_CAPACITY`) | **tested (unit + in game)** | the unit `a_dark_tank_holds_sixteen_buckets`; AC's `0/16000`, `14000/16000`, `16000/16000` reads; `/data get block … fluids` |
| a filled extractor pours in, keeping what does not fit | **tested** | AC: 14,000 + 5,000 → tank 16,000, extractor 3,000; AD: fresh tank 0 + 5,000 → 5,000, extractor 0 |
| a standing click pours nothing; a crouching click on stone pours nothing | **tested** | AD, both directions |
| the saved tank survives in the block entity's own compound | **tested** | AC: `204, 101, 6 has the following block data: [{Amount: 16000, Fluid: "evilcraft:blood"}]` |
| `copy_tank_data` on the tank (the tank in the dropped item) | **tested** | AE: 12,000 mB broken, carried, placed back at 12,000/16,000 |
| `/evilcraft darktank`, and `/evilcraft blood` reaching the 16,000 tank | **tested** | every readout and the harness set in AC/AE |
| the auto-supply toggle, the downward/held auto-fill, the item tooltip, the light emission | not ported | deviations 1, 3 (the container item capability the pin lacks) |
| the fluid-rendering model and the 14/16 shape/outline | not ported | deviation 2 (no block-entity renderer at this tier's shape) |
| the jar's `dark_tank` recipe and its three `special/` recipes | not ported | gap 1 (`dark_gem` not carried; crafting-special not expressible) |
| the purifier (`BlockPurifier` + `BlockEntityPurifier`) | **carried by slice 9** | the curse action, the blook and the two clicks; the other three actions are `blocked(…)` rows in slice 9's coverage table |

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Slice 9 — the Blook, and the Purifier's curse action (`ToolBadEnchantPurifyAction`) (2026-11-23)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.9**.
The registry entry, the PR (#1680, retained: the publisher appends to it) and the ledger stay the
orchestrator's.

### The two steps, and why this family

Slice 8's row, verbatim:

> | the purifier (`BlockPurifier` + `BlockEntityPurifier`) | **blocked(no-purifier-action-table)** | the four
> `IPurifierAction` classes; needs `evilcraft:blook`, the potion entity query and the head progression |

The brief splits that row: **first** carry `evilcraft:blook` (the item, its model and texture, and
its own infusion recipe), because it is what the disenchant action binds to and the one piece the
package lacked; **then** carry the purifier with the single action of the four that is
self-contained, `ToolBadEnchantPurifyAction` — the curse remover. The other three stay named rows
below: `DisenchantPurifyAction` needs the blook **and** a full tank plus a random enchantment
generator over the item's component, `CollectPotionPurifyAction` needs a living-entity query in the
block's AABB, and `MobHeadDowngradePurifyAction` needs the Blood Infuser's head progression.

**Tier:** `deep` still governs the port; this slice is a `machines` family inside it — a block
entity with two slots and a three-bucket tank, a content menu (none: upstream has no GUI), a tick,
an action clock, and two click paths. No entity, renderer or dimension.

### Upstream source read (analysis only, not copied)

`ports/_shared/upstream/evilcraft`, tag `1.21.1-1.2.100`, commit `aa81220`:

- `block/BlockPurifier.java`, `block/BlockPurifierConfig.java`
- `blockentity/BlockEntityPurifier.java`, `BlockEntityPurifierConfig.java`
- `blockentity/tickaction/purifier/{PurifierActionRegistry,ToolBadEnchantPurifyAction,DisenchantPurifyAction,CollectPotionPurifyAction,MobHeadDowngradePurifyAction}.java`
- `item/ItemBlookConfig.java`
- plus the jar's own `assets/evilcraft/{blockstates,models,textures}/…purifier…`, `…blook…`,
  `data/evilcraft/recipe/blood_infuser/base/blook.json`, `data/evilcraft/loot_table/blocks/purifier.json`,
  `data/minecraft/tags/block/mineable/pickaxe.json` and the lang keys.

The rule as the files state it: the registry is a **list of four actions** (`canWork` returns the
first index that applies, `work(i)` runs it); `ToolBadEnchantPurifyAction` takes any item in
`SLOT_PURIFY` carrying a `#minecraft:curse` enchantment, needs `getBucketsFloored() > 0`, counts to
`PURIFY_DURATION = 60`, and then sets each curse's level to `level - 1` and calls
`setBuckets(getBucketsFloored() - 1, getBucketsRest())` — **one bucket (1,000 mB) per curse**. The
block entity is `SLOTS = 2` (`SLOT_PURIFY = 0`, `SLOT_ADDITIONAL = 1`) with
`MAX_BUCKETS = 3`, and the block has **no menu**: `BlockPurifier.useItemOn` fills the slot from the
held item, `useWithoutItem` hands it back, and `FluidUtil` fills the tank from a blood container.

### What is in it

| Half | What | Source |
|---|---|---|
| Blook | `evilcraft:blook` (item, model, item model, the jar's own texture, lang, creative row) and its infusion `minecraft:book` → blook for 500 mB in 500 ticks at tier 1 | `ItemBlookConfig`, the jar's `base/blook.json` |
| Block | `evilcraft:purifier` — template `minecraft:stone` (`requires_tool`, `hardness`/resistance 2.5, `SoundType.STONE`), the jar's `minecraft:mineable/pickaxe` entry, its loot table, the three textures on a cube | `BlockPurifierConfig`, the jar's files |
| Block entity | two slots and a **3,000 mB** tank, one saved `fluids` list | `BlockEntityPurifier.SLOTS`/`MAX_BUCKETS` |
| Click in | a standing right-click puts **one** item (components and damage included) into `SLOT_PURIFY` when it is empty, taking it from the hand | `BlockPurifier.useItemOn` |
| Click out | an empty-hand right-click hands the purge slot's stack back, then the additional slot's | the same, `isEmpty()` branches |
| Blood in | a **crouching** click with a filled Blood Extractor pours into the tank, keeping what does not fit | `FluidUtil.interactWithFluidHandler`, this port's gesture (the dark tank's) |
| Action | `runtime::purify_tick` + `runtime::purified`: 60 ticks, every curse loses one level, one bucket each, `canWork` refusing with no curse or under one bucket | `ToolBadEnchantPurifyAction` |
| Tank drop | a broken purifier's own item carries its tank (`copy_tank_data`'s route, slice 3) | the jar's loot table + `tank::Machine::Purifier` |
| Command | `/evilcraft purifier <pos>` (tank, both slots, `ench`, `curses`, `tick`), and `blood`/`load` reaching the machine | harness only (upstream has none) |

`runtime.rs` holds the rules (`PURIFIER`, `PURIFIER_TANK`, `PURIFY_DURATION`, `CURSES`,
`is_curse`, `purify_tick`, `purified`), `src/purifier.rs` the game side, and the tank's capacity is
in `tank::Machine::Purifier.capacity()`.

### TDD: the red proof, before the implementation

The four rules were stubbed (`is_curse` → `false`, `purify_tick` → `None`, `purified` → unchanged,
no curses) and their tests written; `sdk-test-red-slice9.log`:

```
test result: FAILED. 66 passed; 4 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s

---- runtime::tests::a_clean_stack_or_a_tank_under_one_bucket_never_works stdout ----
thread '…' panicked at src/runtime.rs:1407:9:
assertion `left == right` failed
  left: None
 right: Some((11, false))

---- runtime::tests::a_curse_takes_sixty_ticks_and_one_bucket_of_blood stdout ----
thread '…' panicked at src/runtime.rs:1392:9:
assertion `left == right` failed
  left: None
 right: Some((1, false))

---- runtime::tests::a_finished_purify_strips_one_level_of_every_curse_and_keeps_the_rest stdout ----
thread '…' panicked at src/runtime.rs:1418:9:
assertion `left == right` failed
  left: [("minecraft:vanishing_curse", 1), ("minecraft:sharpness", 3)]
 right: [("minecraft:sharpness", 3)]

---- runtime::tests::only_vanillas_two_curses_are_curses stdout ----
thread '…' panicked at src/runtime.rs:1439:9:
assertion failed: is_curse("minecraft:vanishing_curse")
```

The two data tests (`a_book_becomes_a_blook_for_five_hundred_mb` and
`every_carried_recipe_names_items_this_package_or_the_game_has`) pass against the delivered data —
they are the *keys resolve* gate the brief asks for: every carried infusion's input and product is
`minecraft:` or one of `runtime::CARRIED_ITEMS` (the extractor, the blook, the three promises), so
no recipe can name an id nobody registers.

Green: `sdk-test.log` — **71 passed, 0 failed** (63 before + 8), `sdk-clippy.log` — `cargo fmt
--check` clean, `cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (`build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, no `--target-dir`)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` | **FAILED 4/70** (66 passed, 4 failed) (`EXIT:101`) | `sdk-test-red-slice9.log` |
| tests (green) | `cargo test` | **71 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 558 API uses, **18 hooks**, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **221,406 B**, sha256 `e1266a7f…1568f`, `CMP-IDENTICAL`, 113 entries, no `Cargo.lock` | `sdk-build.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `EXIT:0` | `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits evilcraft.hmod --build 0a875da91…` | `0a875da  made for`, `EXIT:0` | `sdk-fits.log` |
| fits, another build | `… --build 0b14f8ac…` | `0b14f8a  fits`, `EXIT:0` | `sdk-fits.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** (71 tests, 0 clippy warnings, runtime byte-identical, check + fits, Skills line) | job report |
| dialect gate | `python3 ports/tools/check_261_dialect.py evilcraft.hmod` | 16 recipe/loot files: slice 1's one unverified `"rolls": 1.0`; **the new purifier table and the blook recipe `ok`** | job report |
| artifact record | `sdk-artifact-0.2.9.txt` | bytes/sha/entries/manifest, each packed `src/` file's sha, check and fits lines, the packed tree | `sdk-artifact-0.2.9.txt` |

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`ports/tools/launcher-game.sh build evilcraft` → `native-0a875da-a1c6103432dc`, log line
`Compiling evilcraft (1 of 1)`; the export's `src/`, `data/`, `assets/` and `horizon-mod.toml` are
byte-identical to the port (`diff -r`/`cmp` empty, `version = "0.2.9"`, `sdk-export-check-0.2.9.log`).

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` (with `OLD=1`, the 0.2.3 export) | **`PASS` + `EXIT:0`** (A, A2, B–F, H–W, Y, Z, AA, AB, AC, AD, AE, **AF–AI**) | `e2e-launcher.log` |
| control (no package) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control.log` |
| selftest (slice 1) | `SELFTEST=1` | **`FAIL` + `EXIT:1`** at C | `e2e-launcher-selftest.log` |
| selftest (this slice) | `SELFTEST=purifier` | **`FAIL` + `EXIT:1`** at AG (*the pickaxe still carries 1 curse(s) after 140 ticks*) | `e2e-launcher-selftest-purifier.log` |
| selftest (slices 2–8, history) | `SELFTEST=infuser|tank|blood|stain|fall|colossal|darktank` | `FAIL` + `EXIT:1` — kept as history | `e2e-launcher-selftest-*.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=11 ok=11 missing-exit=0
bad-exit=0` (exit 0): the ten earlier legs stay green and the eleventh is this slice's.

Transcript of the new phases (verbatim from `e2e-launcher.log`):

```
== AF: a cursed tool goes into the Purifier's purge slot by a click ==
  Purifier [206, 101, -10]: tank 0/3000 mB, purge empty@0, add empty@0, ench 0, curses 0, tick 0, t=12270
  a fresh evilcraft:purifier at 206,101,-10 reads 0/3000 mB, purge empty
  right-click on 206,101,-10 (aim on evilcraft:purifier)
  Purifier [206, 101, -10]: tank 0/3000 mB, purge minecraft:diamond_pickaxe@1, add empty@0, ench 1, curses 1, tick 0, t=12340
  206, 101, -10 has the following block data: {components: {"minecraft:enchantments": {"minecraft:vanishing_curse": 1}}, count: 1, Slot: 0b, id: "minecraft:diamond_pickaxe"}
  the saved pickaxe carries the curse
== AG: sixty ticks of the action strip the curse for exactly one bucket ==
  Purifier [206, 101, -10]: tank 3000/3000 mB, purge minecraft:diamond_pickaxe@1, add empty@0, ench 1, curses 1, tick 18, t=12382
  Purifier [206, 101, -10]: tank 2000/3000 mB, purge minecraft:diamond_pickaxe@1, add empty@0, ench 0, curses 0, tick 0, t=12536
  206, 101, -10 has the following block data: {count: 1, Slot: 0b, id: "minecraft:diamond_pickaxe"}
  the curse is gone from the saved pickaxe and the tank fell 3000 -> 2000 mB (one bucket)
  right-click on 206,101,-10 (aim on evilcraft:purifier)
  Purifier [206, 101, -10]: tank 2000/3000 mB, purge empty@0, add empty@0, ench 0, curses 0, tick 0, t=12588
  the empty hand took the purified pickaxe back out of the purge slot
== AH: the same cursed pickaxe in a Blood Chest keeps its curse (the differential) ==
  Blood Chest [206, 101, -12]: tank 1000/10000 mB, container empty@0, slots [0:minecraft:diamond_pickaxe@0], t=12704
  Blood Chest [206, 101, -12]: tank 1000/10000 mB, container empty@0, slots [0:minecraft:diamond_pickaxe@0], t=12864
  206, 101, -12 has the following block data: {components: {"minecraft:enchantments": {"minecraft:vanishing_curse": 1}}, count: 1, Slot: 0b, id: "minecraft:diamond_pickaxe"}
  a Blood Chest for 140 ticks: the pickaxe still carries the curse
== AI: a standing extractor click loads the slot, the empty hand takes it back, the crouch pours ==
  Blood Extractor held: 5000/5000 mB, t=12972.
  right-click on 206,101,-10 (aim on evilcraft:purifier)
  Purifier [206, 101, -10]: tank 2000/3000 mB, purge evilcraft:blood_extractor@1, add empty@0, ench 0, curses 0, tick 0, t=13010
  standing: the extractor went into the purge slot and the tank stayed at 2000 mB
  right-click on 206,101,-10 (aim on evilcraft:purifier)
  Purifier [206, 101, -10]: tank 2000/3000 mB, purge empty@0, add empty@0, ench 0, curses 0, tick 0, t=13048
  Blood Extractor held: 5000/5000 mB, t=13060.
  Blood Extractor held: 5000/5000 mB, t=13108.
  crouch + right-click on 206,101,-10 (aim on evilcraft:purifier)
  Purifier [206, 101, -10]: tank 3000/3000 mB, purge empty@0, add empty@0, ench 0, curses 0, tick 0, t=13158
  Blood Extractor held: 4000/5000 mB, t=13170.
  206, 101, -10 has the following block data: 3000
  extractor 5000 -> 4000 mB, purifier tank 2000 -> 3000 mB (the 1,000 mB room, the rest kept)
```

and, in the same run's phase L: `minecraft:book -> evilcraft:blook x1 for 500 mB in 500 ticks` /
`took 1 x evilcraft:blook out of the result slot into inventory slot 10` — the blook is crafted
through the Blood Infuser with the jar's own recipe, which is also what proves its keys resolve.

**Fail-capable, four ways.** (1) `SELFTEST=purifier` inverts AG's curse-gone assertion and exits 1
(log above). (2) AH is the differential: the *same* cursed pickaxe, the same 140 ticks and a
working Blood Chest leave the curse on the item — read from the chest's own saved `Items[0]` — and
spend nothing, so AG's result can only be the purifier's action. (3) AF is AG's positive control:
the same pickaxe's saved stack carries `minecraft:enchantments` *before* the action, so "no
enchantments" afterwards is not a stack that never had one. (4) The whole-package control leaves
every id unknown, so AF cannot even place the purifier.

### What the game measured, and the four API/harness facts it cost

1. **26.3's `minecraft:enchantments` component is the bare map.** The 1.21.1 shape
   `{levels: {"minecraft:vanishing_curse": 1}}` is **refused by this build's `/give`**:
   *"Malformed 'minecraft:enchantments' component: 'Not a number; Failed to get element
   minecraft:levels from registry minecraft:enchantment'"*. The accepted and written shape is
   `{"minecraft:vanishing_curse": 1}` (`horizon-items`' `levels_tag` writes it and its
   `read_levels` still *reads* the old wrapper). The brief's assertion syntax uses the old shape;
   the artefact wins, and this port reads both and writes 26.3's.
2. **SNBT's unquoted keys may not contain a colon** (`Reader::is_allowed_in_unquoted`), so an
   enchantment id inside a component is written `{"minecraft:vanishing_curse":1}`, never
   `{minecraft:vanishing_curse:1}`.
3. **A right-click reaches `use_item_on` twice, and the second one is the off hand.** This hook is
   server-only, so the clicking client cannot predict it: its main-hand attempt passes and it sends
   a second click for the off hand, which took the item straight back out of the slot the first
   click had filled (measured: `use_item_on held=minecraft:diamond_pickaxe hand=Main` then
   `use_item_on held=none hand=Off` in the same tick). The block Part therefore answers for
   `Hand::Main` only.
4. **`None` from `use_item_on` means `TRY_WITH_EMPTY_HAND`, not `Pass`.** A refused insert that
   answered `None` made the engine run `use_without_item`, which handed the *occupant* of the slot
   into the player's hand, overwriting what they held. A held-item click this machine declines must
   answer `Some(Pass)`.
5. **A crouching right-click reaches an item Part, not a block Part.** The purifier's pour worked
   only once it moved to an `ItemPart` on the extractor, as the stain's draw and the dark tank's
   fill already were: a crouching click ran **no** block hook at all (measured: the pour's probe
   printed nothing while the item Part's printed `crouching=true blood=5000`).
6. **An item Part that declines must answer `None`, not `Pass`.** The first Part to answer wins,
   so the purifier's `Pass` stopped the stain's Part from drawing (phase S went red until it
   returned `None`).

Three harness facts learned here too:

1. **`clear @s` leaves the clicking client's held stack stale**, and a right-click with a stale
   stack sends no use packet at all: `empty_hand` clears, then selects another hotbar slot, and
   fails if the hand still reads occupied.
2. **A click that follows the machine's own write to the player's hand carries the client's older
   stack** (the same crouching click poured 0 mB straight after the take-back), so a pour is
   measured with an extractor the command gave, as phase AC does.
3. **`open_menu` stands the player at `$z.5`, which for a negative `z` is the cell *south* of the
   block** — a chest on the arena's edge (z = -14) put the player in the void, and the click missed.
   The differential chest sits two cells from the purifier for that reason.
4. Two pre-existing flakes were made deterministic in the shared helpers: `place_chest` now clears
   non-player entities within 8 blocks (an End enderman in the cell refuses the placement) and
   retries the click three times before falling back to a plain right-click (a dropped click reads
   as "the block did not change"); the arena floor runs six cells west of X0, because
   `break_survival` stands at `x - 3` and the Colossal Blood Chest's breaks were made from outside
   it; and phase R counts zombies within 30 blocks, since its target is summoned 19.9 blocks from
   where the player stands.

### Deviations this slice adds

1. **No menu, and no per-slot filter.** Upstream's purifier has no GUI — the click is its whole
   interface — and the pin's content container has no per-slot placement rule, so the purge slot
   takes one item of any kind and the machine only *acts* on a cursed one. Upstream's registry
   answers `isItemValidForMainSlot` for any item too (through `DisenchantPurifyAction.isAllowed`),
   so no player is blocked; what is missing is the disenchant *effect* (row below).
2. **The additional slot is never filled by a click.** Only the three actions this package does not
   carry accept an item there (a Blook, a glass bottle, a head), so the slot exists (upstream's
   `SLOTS = 2`) and the readout prints it, but nothing puts anything in it except `/evilcraft load`.
3. **The gestures are the port's.** Blood goes in by a crouching extractor click (the dark tank's
   and the stain's container gesture, since this pin's capability items carry water and lava only),
   and the item goes in and out by a standing click. Upstream hands the tank to `FluidUtil` on any
   right-click with a fluid container.
4. **The block is a cube over the jar's textures**, not upstream's cauldron-shaped model and
   outline: a content block cannot declare per-state shapes without a state property, and a
   cauldron *template* would bring the cauldron's own water interactions with it.
5. **The curses are the two vanilla ids, named as constants.** `EnchantmentTags.CURSE` is a
   `#minecraft:curse` enchantment tag, and the pin's tag reads cover the block, item and fluid
   registries only (`Tags`), so a data pack that tags another enchantment as a curse is not heard.
   `horizon-mod-vocab`'s `ItemEnchantments` is the `get_enchantment_level` event's mutable view, not
   a component reader, so the component is read as the compound it is.
6. **The item's component is read from its own patch.** An enchantment that lived in an *item
   default* rather than the stack's patch would not be seen — no vanilla tool ships one, and the
   purifier's whole input is a `/give`n or found stack.
7. **No particles, no action-bar readout, no comparator signal.** `showEffect`/`showEnchantedEffect`,
   the `enabled` toggle and `getAnalogOutputSignal` are client or redstone surfaces this port does
   not carry for any machine.

### Upstream defects fixed

None new. (The shadowed leather recipe, the 25,000 mB recipe, the missing pickaxe tag and
`copy_tank_data`'s applier are the earlier slices'.) One thing recorded rather than "fixed": the
purifier's registry comment in `BlockPurifierConfig` says the enchantment blacklist disqualifies
curses from purification, and it is empty by default — the port carries no blacklist, which is the
same behaviour with the shipped defaults.

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `evilcraft:blook` item, model, item model, texture, lang, creative row | **tested** | L: crafted in the Blood Infuser and taken out of the result slot |
| the blook's own infusion (`base/blook.json`: book → blook, 500 mB, 500 ticks, tier 1) | **tested** | L (`minecraft:book -> evilcraft:blook x1 for 500 mB in 500 ticks`) + the unit `a_book_becomes_a_blook_for_five_hundred_mb` |
| every carried recipe's keys resolve to an item the game or this package registers | **tested** | unit `every_carried_recipe_names_items_this_package_or_the_game_has`; in game, `recipes 10/10` in force and the blook crafted |
| `purifier` block, item, blockstate, model, textures, lang, creative row, loot table, `minecraft:mineable/pickaxe` | **tested** | AF places it from its own item (`ctl place`) and reads it back at `0/3000 mB` |
| the two slots and the **3,000 mB** tank | **tested** | AF/AG/AI readouts (`0/3000`, `3000/3000`, `2000/3000`); `/data get block … fluids` reads 3000 |
| a standing click puts one item in the empty purge slot, components included | **tested** | AF: the cursed pickaxe, its saved `Items[0]` carrying `minecraft:vanishing_curse`; AI: a filled extractor |
| an empty-hand click hands the item back | **tested** | AG: `purge empty@0` and the pickaxe back in the hand; AI: the extractor with its 5,000 mB intact |
| `ToolBadEnchantPurifyAction` — 60 ticks, one level per curse, one bucket each | **tested** | AG: curse gone, tank 3,000 → 2,000; the unit `a_curse_takes_sixty_ticks_and_one_bucket_of_blood` |
| a level-2 curse loses one level and stays | **tested (unit)** | `a_finished_purify_strips_one_level_of_every_curse_and_keeps_the_rest` |
| `canWork`: no curse, or under one bucket, does nothing | **tested (unit)** | `a_clean_stack_or_a_tank_under_one_bucket_never_works` |
| the tank filled by a crouching extractor click, keeping the rest | **tested** | AI: 2,000 → 3,000, extractor 5,000 → 4,000, `/data get block … fluids` 3000 |
| `copy_tank_data` on the purifier (the tank in the dropped block) | **tested (unit)** | `tank::tests::a_purifier_carries_its_three_buckets`; the in-game route is the two machines' and the dark tank's (O/P/AE) |
| `DisenchantPurifyAction` (a Blook in the additional slot, full tank, one enchantment moved) | **blocked(no-disenchant-generator)** | needs the blook (now carried) **and** the random-enchantment generator over `DataComponents.ENCHANTMENTS` plus a full-tank gate; not expressible as this port's single action |
| `CollectPotionPurifyAction` (a glass bottle and a living entity in the block's AABB) | **blocked(no-entity-aabb-query)** | the pin's `living` helpers carry no "entities in a box" query in a block tick |
| `MobHeadDowngradePurifyAction` (the head progression, full tank) | **blocked(no-head-progression)** | meaningful only with the Blood Infuser's head recipes this package does not carry |
| `ItemVengeancePickaxe` immunity | not ported | the item is not carried, so no stack can match it |
| the `enchantmentIdBlacklist` config | not ported | empty upstream by default; no config surface in a content mod |
| particles, action bar, comparator signal | not ported | deviations 7 |

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 10 — the three review findings, and two data-loss bugs fixed (0.2.10)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.10**
on top of the published 0.2.9 (the publisher appends to the retained PR #1680; the registry entry,
the PR and the ledger are the orchestrator's).

This slice is a **review fix**, not a new family: three findings, the first two data-loss bugs in
shipped versions (0.2.5–0.2.8). No tier question arises — the port stays **content / deep**, and
the fixes are inside families already carried (the repair action, the extractor's stack shape).

### Finding 1 — the anvil step replaced the whole stack (`src/colossal.rs:100-117`, 0.2.7–0.2.8)

`AnvilRepairAction.repair` answers `new ItemStack(anvil)`: **one** item, whatever the stack held,
and `RepairItemTickAction` writes that answer back into the slot. The Java mod therefore turns a
stack of N broken anvils into one anvil and drops the other N−1 items *and every component of the
stack* (a custom name included) — and 0.2.7/0.2.8 reproduced it in `colossal.rs`, with the same
code in `blood.rs` for the plain Blood Chest.

**Rule adopted: preserve the count and components, and charge per item.** A stack of N broken
anvils becomes N of the next anvil state for **N × 125 mB**, its component patch copied over, and
a tank that cannot pay for all N leaves the stack **untouched** — no partial replacement, no lost
anvil. `runtime::anvil_stack_step(item, count, tank)` is the rule (`anvil_step` now delegates with
count 1, so the upstream price is unchanged); `blood::anvil_stack` builds the new stack with
`set_count` + `set_components(from.components().as_nbt())`. Both machines call it.

Anvils stack to 64 in vanilla, so this is a stack a player really has; a stack of two *pickaxes*
cannot exist at any legal stack limit (tools are max 1), which is why the in-game proof uses the
legal case (a custom-named chipped-anvil stack) plus an enchanted pickaxe for the component half.

### Finding 2 — the extractor was stackable (`src/stain.rs:229-246`, 0.2.5–0.2.8)

The amount is stored **once per stack** (`minecraft:custom_data.evilcraft:blood`), so a drain on a
stack of N debited the source once and wrote the result onto all N items; the next split of that
stack copied the amount onto each item (duplication), and a fill was counted once for N (loss). The
Java item declared no stack limit either, so upstream shares the defect.

**Rules adopted:**

1. **The item is unstackable**: `data/evilcraft/horizon/item/blood_extractor.json` declares
   `"max_stack_size": 1`.
2. **A legacy stack is resolved deterministically** (`runtime::legacy_extractors(count, blood)`):
   the **first** extractor keeps the whole stored amount (clamped to the item's 5,000 mB) and the
   others are empty. The sum equals what the stack stored and the item count is unchanged, so
   nothing is duplicated and nothing is lost. The stack's other components (a custom name) travel
   on each resolved item, as a vanilla split copies them.
3. **No drain path writes onto a stack of more than one** (`runtime::one_extractor(count)`): the
   stain draw, the dark tank pour, the purifier pour, the three machines' container slot and the
   purifier's insert all refuse one, and `fill_for` resolves before it fills.
4. **Where the stack is resolved**: the extractor's `ItemPart::inventory_tick` (server, per carried
   stack) writes the kept extractor back into its slot and `/give`s the empty extras back to the
   player (`PlayerRef::give_stack`, overflow dropped at their feet). A machine's container slot
   leaves a stacked extractor alone — the player takes it out and their inventory resolves it.

Cost: the tick Part runs only for stacks of this item, and returns after one count check for the
normal single extractor.

### Finding 3 — attribution of the carried infusion recipes

0.2.8's `LICENSE-NOTICE.md` credited the carried textures only; the **nine** carried
`convenience/` infusion recipes (the finding's count at 0.2.8) and the `base/blook.json` 0.2.9
added were uncredited. The notice now names **all ten** files, each verified `cmp`-identical to
`evilcraft-1.21.1-neoforge-1.2.100.jar`, and states the only change (the `convenience/` directory
flattened into `recipe/blood_infuser/`). The same pass added the Blook's and the Purifier's
textures, the `purifier` blockstate and the `dark_tank` item model to the "carried unchanged" list
(same class of omission).

### TDD: the red proof, before the implementation

`src/runtime.rs` gained both rules as stubs holding the old behaviour (`anvil_stack_step` charged
one item whatever the stack held; `legacy_extractors` → `None`; `one_extractor` → true for every
count) and the two tests. `sdk-test-red-slice10.log` (test step exit 101):

```
test result: FAILED. 71 passed; 2 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s

---- runtime::tests::a_legacy_stack_of_extractors_resolves_to_the_first_holding_all_the_blood stdout ----
thread 'runtime::tests::a_legacy_stack_of_extractors_resolves_to_the_first_holding_all_the_blood' (1088259) panicked at src/runtime.rs:1550:51:
a stack of two resolves

---- runtime::tests::a_stack_of_broken_anvils_is_repaired_whole_for_one_hundred_twenty_five_mb_each stdout ----
thread 'runtime::tests::a_stack_of_broken_anvils_is_repaired_whole_for_one_hundred_twenty_five_mb_each' (1088269) panicked at src/runtime.rs:1521:9:
assertion `left == right` failed: two chipped anvils become two anvils for 250 mB
  left: Some(("minecraft:anvil", 125))
 right: Some(("minecraft:anvil", 0))

failures:
    runtime::tests::a_legacy_stack_of_extractors_resolves_to_the_first_holding_all_the_blood
    runtime::tests::a_stack_of_broken_anvils_is_repaired_whole_for_one_hundred_twenty_five_mb_each
```

Green: `sdk-test.log` — **73 passed, 0 failed** (71 + 2); `sdk-clippy.log` — `cargo fmt --check`
clean, `cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (`build-slot.sh` leases, `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, no `--target-dir`)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` | **FAILED 2/73** (71 passed, 2 failed), exit 101 | `sdk-test-red-slice10.log` |
| tests (green) | `cargo test` | **73 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 573 API uses, **19 hooks**, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **225,856 B**, sha256 `dbbdf5d8…4013ef`, **`CMP-IDENTICAL`**, 113 entries, no `Cargo.lock` | `sdk-build.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `EXIT:0` | `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits evilcraft.hmod --build 0a875da` | `0a875da  made for`, `EXIT:0` | `sdk-fits.log` |
| fits, another build | `… --build 0b14f8a` | `0b14f8a  fits`, `EXIT:0` | `sdk-fits.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** (73 tests, 0 clippy warnings, runtime byte-identical, package matches the tree, check + fits, Skills line) | job report |
| artifact record | `sdk-artifact-0.2.10.txt` | bytes/sha/entries/manifest, every packed `src/` file's sha, check and fits lines, the packed tree | `sdk-artifact-0.2.10.txt` |

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`ports/tools/launcher-game.sh build evilcraft` → tag `native-0a875da-f804bd58891f`, log line
`Compiling evilcraft (1 of 1)`; the export's `src/`, `data/`, `assets/` and `horizon-mod.toml` are
byte-identical to the port (`diff -r`/`cmp` empty, `version = "0.2.10"`,
`sdk-export-check-0.2.10.log`).

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` (with `OLD=1` for 0.2.3 and `LEGACY=1` for 0.2.9) | **`PASS` + `EXIT:0`** (the 0.2.3 and 0.2.9 legs, A, A2, B–F, **D2**, **D3**, **E2**, H–W, Y, **Y2**, Z, AA–AI) | `e2e-launcher-0.2.10.log` |
| control (no package) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control-0.2.10.log` |
| selftest (slice 1) | `SELFTEST=1` | **`FAIL` + `EXIT:1`** at C (*the pickaxe was not repaired in 59 ticks*) | `e2e-launcher-selftest-0.2.10.log` |
| selftest (finding 1) | `SELFTEST=anvil` | **`FAIL` + `EXIT:1`** at D2 (*the repaired stack … count only 1*) | `e2e-launcher-selftest-anvil-0.2.10.log` |
| selftest (finding 2) | `SELFTEST=extractor` | **`FAIL` + `EXIT:1`** at E2 (*the legacy stack reads as 1 extractor slot(s)*) | `e2e-launcher-selftest-extractor-0.2.10.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=16 ok=16 missing-exit=0
bad-exit=0` (exit 0): the ten earlier legs stay green, and the four new logs are this slice's.

The **legacy save** is written by the 0.2.9 export (`legacy_leg`, a separate launch on the same
scratch world): 0.2.9's item declared no `max_stack_size`, so `/item replace … 2` + `/evilcraft
held 4000` leave one stack of two extractors carrying the amount once — exactly what an old save
holds. The main 0.2.10 launch continues that world, so the resolution under test is the real one.

Transcript of the new phases (verbatim from `e2e-launcher-0.2.10.log`):

```
== the previous package (0.2.9): a save with one stack of two Blood Extractors ==
  Blood Extractor held: 4000/5000 mB, t=96.
  0.2.9 save: one stack of 2 extractors carrying 4,000 mB once
== D2: a stack of broken anvils is repaired whole, one price each (review finding 1) ==
  Blood Chest [202, 101, 0]: tank 0/10000 mB, container empty@0, slots [0:minecraft:diamond_pickaxe@0 1:minecraft:anvil@0 2:minecraft:chipped_anvil@0], t=591
  Blood Chest [202, 101, 0]: tank 125/10000 mB, container empty@0, slots [0:minecraft:diamond_pickaxe@0 1:minecraft:anvil@0 2:minecraft:chipped_anvil@0], t=625
  202, 101, 0 has the following block data: {components: {"minecraft:custom_name": '"Two anvils"'}, count: 2, Slot: 2b, id: "minecraft:chipped_anvil"}
  125 mB: the stack of two chipped anvils is untouched
  Blood Chest [202, 101, 0]: tank 0/10000 mB, container empty@0, slots [0:minecraft:diamond_pickaxe@0 1:minecraft:anvil@0 2:minecraft:anvil@0], t=665
  202, 101, 0 has the following block data: {components: {"minecraft:custom_name": '"Two anvils"'}, count: 2, Slot: 2b, id: "minecraft:anvil"}
  two anvils for 250 mB: count 2
  the custom name travelled with both anvils
== D3: a damaged enchanted pickaxe is repaired, and keeps its enchantment ==
  Blood Chest [202, 101, 0]: tank 970/10000 mB, container empty@0, slots [0:minecraft:diamond_pickaxe@0 1:minecraft:anvil@0 2:minecraft:anvil@0 3:minecraft:diamond_pickaxe@244], t=730
  Blood Chest [202, 101, 0]: tank 835/10000 mB, container empty@0, slots [0:minecraft:diamond_pickaxe@0 1:minecraft:anvil@0 2:minecraft:anvil@0 3:minecraft:diamond_pickaxe@217], t=783
  202, 101, 0 has the following block data: {components: {"minecraft:enchantments": {"minecraft:sharpness": 3}, "minecraft:damage": 211}, count: 1, Slot: 3b, id: "minecraft:diamond_pickaxe"}
  one pickaxe, repaired from damage 244 to 217
  the enchantment survived the repair
== E2: a legacy stack of two extractors is split before any drain (review finding 2) ==
  the 0.2.9 stack of two resolved into 2 single extractors (2 items)
  Blood Extractor held: 4000/5000 mB, t=815.
  Blood Extractor held: 0/5000 mB, t=825.
  placed evilcraft:blood_stain at 204,101,4
  crouch + right-click on 204,101,4 (aim on evilcraft:blood_stain)
  Blood Stain [204, 101, 4]: tank 2500/5000 mB, t=902
  Blood Extractor held: 5000/5000 mB, t=908.
  Blood Extractor held: 0/5000 mB, t=917.
  the crouching click drew 1,000 mB into one extractor (4,000 -> 5,000); the other still holds 0 mB
...
== Y2: the Colossal Blood Chest repairs a whole anvil stack, one price each ==
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 125/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@0 1:minecraft:chipped_anvil@0], t=11911
  198, 101, -10 has the following block data: {components: {"minecraft:custom_name": '"Colossal pair"'}, count: 2, Slot: 1b, id: "minecraft:chipped_anvil"}
  125 mB: the colossal's stack of two is untouched
  Colossal Blood Chest [198, 101, -10]: formed=true, tank 0/10000 mB, repair 45, slots 46, container empty@0, [0:minecraft:diamond_pickaxe@0 1:minecraft:anvil@0], t=11947
  198, 101, -10 has the following block data: {components: {"minecraft:custom_name": '"Colossal pair"'}, count: 2, Slot: 1b, id: "minecraft:anvil"}
  the colossal converted both anvils (count 2)
  the custom name travelled with both anvils
```

**Fail-capable, four ways.** (1) `SELFTEST=anvil` inverts D2's count and exits 1 — the log above;
the same inversion of any single-item step would pass (a tank of 125 leaves the stack alone, which
the same phase asserts, so a one-item implementation cannot satisfy both). (2) `SELFTEST=extractor`
inverts E2's split and exits 1. (3) E2's drain is the differential for "not onto a second": the same
click fills one extractor to 5,000 and the other still reads 0. (4) The whole-package control has no
extractor, anvil or stain, so none of the phases can even run.

### Upstream defects fixed

1. **`AnvilRepairAction` destroys a stack of anvils** (one item returned for N, components lost) —
   proved from the class (`return Pair.of(25F, new ItemStack(itemStack.getItem() == Items.CHIPPED_ANVIL
   ? Items.ANVIL : Items.CHIPPED_ANVIL));`) and from `RepairItemTickAction.onTick`, which writes
   the answer back into the slot. The port keeps the count and the components and charges 125 mB
   each; a user notices that a stack of anvils is no longer swallowed. Worth an upstream report.
2. **The Blood Extractor stacks and shares one amount** (`ItemBloodExtractor`'s `Item.Properties()`
   sets no `stacksTo`; NeoForge's per-stack fluid handler then fills the whole stack once). The port
   makes the item unstackable and resolves a legacy stack losslessly; a user notices two extractors
   instead of one stack, and never a second extractor carrying the first one's blood.

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| the Blood Chest's anvil step on a **stack** | tested | D2: 2 chipped anvils → 2 anvils for 250 mB, custom name kept; 125 mB leaves them; unit `a_stack_of_broken_anvils_is_repaired_whole_for_one_hundred_twenty_five_mb_each` |
| the Colossal Blood Chest's anvil step on a stack | tested | Y2: the same pair on the machine the finding names (the two machines are separate code paths) |
| a damaged stack's repair keeps count and components | tested | D3: a count-1 enchanted pickaxe keeps `minecraft:enchantments` (sharpness 3) through 27 damage points; D2 keeps the anvil stack's count and `custom_name` |
| the extractor's stack shape | tested | the item declares `max_stack_size: 1`; E2's resolution and the 0.2.9 save that produced the stack |
| a legacy extractor stack (a pre-fix save) | tested | E2: 2 singles, 4,000 + 0, then a drain into one (5,000) leaves the other at 0; unit `a_legacy_stack_of_extractors_resolves_to_the_first_holding_all_the_blood` |
| the carried infusion recipes' attribution | tested (file bytes) | `LICENSE-NOTICE.md` names the ten files; each `cmp`-identical to the 1.2.100 jar |
| the extractor in a machine container slot | **refused, not split** | deviation 1 below: the player takes it out and the inventory resolves it (unit `one_extractor`) |

### Deviations this slice adds

1. **A machine's container slot does not resolve a legacy stack.** It has no player to hand the
   extra items to, and it must not read the one amount as N items; it leaves the stack alone (no
   blood moves) until the player takes it out. Upstream had no legacy state to handle at all.
2. **The resolution's extras are `/give`n**, so a full inventory drops them at the player's feet
   (vanilla's `/give` overflow) rather than somewhere the port invents.

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

### Changelog for the record (0.2.10, verbatim)

> 0.2.10 — review fixes on top of 0.2.9. The Blood Chest and the Colossal Blood Chest no longer
> replace a stack of broken anvils with one anvil: a stack of N becomes N anvils for 125 mB each,
> with its components kept, and a tank that cannot pay for all N leaves the stack untouched. The
> Blood Extractor is unstackable (`max_stack_size: 1`); a stack from an older save is resolved
> before any drain — the first extractor keeps the whole stored amount, the others are empty and
> handed back — so no blood is duplicated and no item is lost, and no drain path ever writes onto
> a stack of more than one. `LICENSE-NOTICE.md` now credits all ten carried upstream Blood Infuser
> recipe files (nine `convenience/` files, their directory flattened, and `base/blook.json`), each
> byte-identical to the jar, and the Blook's and Purifier's textures and two more upstream
> blockstates/models. 73 tests, two identical builds, the in-game leg green (two new phases on the
> anvil stack and the legacy extractor stack, plus two selftests that fail as they must).

## Slice 11 — the Vengeance Pickaxe's purifier immunity (0.2.11)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.11**
on top of the published 0.2.10 (an Update of our own entry; the registry entry, the PR and the
ledger are the orchestrator's). The full design, including the alternative slices considered, is
in `tools/slice11-plan.md`.

### The gap this slice closes — and a correction to the brief

From slice 9's coverage table:

> | `ItemVengeancePickaxe` immunity | not ported | the item is not carried, so no stack can match it |

The dispatch note guessed a damage-source immunity ("a named attacker wearing/holding it is
immune to the pickaxe's revenge damage") and suggested naming a missing damage-source symbol.
**The artefact disagrees, and wins.** Read from the upstream clone
(`ports/_shared/upstream/evilcraft`, tag `1.21.1-1.2.100`, `ToolBadEnchantPurifyAction.java:40,73`),
`canWork` and `work` both guard every curse with
`enchantment.is(EnchantmentTags.CURSE) && !(purifyItem.getItem() instanceof ItemVengeancePickaxe)`:
the immunity is **the Purifier's curse action refusing to strip curses from the Vengeance Pickaxe**.
`ItemVengeancePickaxe.java` only sets a 1.25× destroy speed and the enchanted stack it is crafted
as (`minecraft:fortune` 5 + `evilcraft:vengeance` 3); `evilcraft:vengeance` is in the jar's
`data/minecraft/tags/enchantment/curse.json`. So no damage hook, HurtSource query or entity is
needed — none was invented, and no `blocked(<symbol>)` applies.

**Tier:** `deep` still governs the port; this slice is a `logic` family inside it — one carried
item and one rule on the machine slice 9 already ships. No block entity, entity, renderer or
dimension added.

### What is in it

| Half | What | Source |
|---|---|---|
| Item | `evilcraft:vengeance_pickaxe`, template `minecraft:diamond_pickaxe`, its 101 B item model and 254 B texture carried byte for byte, two lang keys, creative row | jar `assets/evilcraft/models/item/vengeance_pickaxe.json`, `textures/item/vengeance_pickaxe.png`, `en_us.json`; `ItemVengeancePickaxe` |
| Rule | `runtime::purifiable_curses(item, levels)` and `purified_for(item, levels)`: a Vengeance Pickaxe has **zero** purifiable curses, so `canWork` resets the clock and spends no blood, and `work` would keep every enchantment | `ToolBadEnchantPurifyAction.canWork`/`work` |
| Glue | the purge slot stack's id is read through `stack.item().id(host)` in the block-entity tick and passed to both rules; the harness readout still shows the real enchantment/curse count, so the immunity is visible | `src/purifier.rs` |

Nothing else changed: the curse action's 60-tick duration, 1,000 mB bucket and the two vanilla
curses are slice 9's. The crafting recipe is **not** carried (gap 1): it needs
`evilcraft:hardened_blood_shard` and `evilcraft:dark_stick`, which this port does not have.

### TDD: the red proof, before the implementation

`sdk-test-red-slice11.log` (the two tests written, `purifiable_curses`/`purified_for` stubs
ignoring the item id — the old behaviour):

```
test result: FAILED. 74 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s

---- runtime::tests::a_vengeance_pickaxes_curse_is_immune_to_the_purifier stdout ----
thread 'runtime::tests::a_vengeance_pickaxes_curse_is_immune_to_the_purifier' (165696) panicked at src/runtime.rs:1524:9:
assertion `left == right` failed
  left: 1
 right: 0
```

The differential test (`the_immunity_is_only_for_the_vengeance_pickaxe`) passed against the stub
by construction — it is the boundary a *wrong* implementation breaks, not one the stub breaks.
Green: `sdk-test.log` — **75 passed, 0 failed**; `sdk-clippy.log` — `cargo fmt --check` clean,
`cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (`build-slot.sh` leases, job `G12-evilcraft`, no `BUILD_LOCAL=1`, no `--target-dir`)

Compile steps were forwarded: `build-slot: forwarding test for ports/evilcraft to the remote
runner`, slot 1/5 / slot 2/5, remote box **AdLf-PC** (`/home/deepseek/atm10`, rust 1.95).
The e2e legs stay local: `--step e2e` is not a forwarded step, and the launcher's game export
needs the prepared 26.3 resources on this box.

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` | **FAILED 1/75** (`EXIT:101`) | `sdk-test-red-slice11.log` |
| tests (green) | `cargo test` | **75 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| launcher game | `ports/tools/launcher-game.sh build evilcraft` | `native-0a875da-93e85970f01e`, `Compiling evilcraft (1 of 1)`; export `src/`, `data/`, `assets/`, `horizon-mod.toml` byte-identical to the port | `launcher-build-0.2.11.log` |
| default leg | `tools/e2e.sh` (`OLD=1`, `LEGACY=1`) | **`PASS` + `EXIT:0`** — every earlier phase plus AJ | `e2e-launcher-0.2.11.log` |
| control | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — no chest item | `e2e-launcher-control-0.2.11.log` |
| selftest | `SELFTEST=vengeance` | **`FAIL` + `EXIT:1`** at AJ — *the Vengeance Pickaxe carries 0 curse(s), expected its curse kept* | `e2e-launcher-selftest-vengeance-0.2.11.log` |
| strict logs | `python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` | `logs=19 ok=19 missing-exit=0 bad-exit=0`, exit 0 | job report |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **228,363 B**, sha256 `e80f46bf…25d`, **`CMP-IDENTICAL`**, 117 entries, no `Cargo.lock` | `sdk-build.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, exit 0 | `sdk-check-fits.log` |
| fits, the pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-check-fits.log` |
| fits, another build | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-check-fits.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** (75 tests, 0 warnings, runtime byte-identical, package matches the tree, R9, no lock, check + fits, Skills line) | `sdk-artifact-0.2.11.txt` |

### The in-game transcript (verbatim, `e2e-launcher-0.2.11.log`)

```
== AJ: a Vengeance Pickaxe's curse is immune to the Purifier's action ==
  evilcraft:no_such_item is not an item this game has.
  Purifier [206, 101, -10]: tank 3000/3000 mB, purge empty@0, add empty@0, ench 0, curses 0, tick 0, t=14387
  the carried evilcraft:vengeance_pickaxe reads back in hand
  Purifier [206, 101, -10]: tank 3000/3000 mB, purge evilcraft:vengeance_pickaxe@1, add empty@0, ench 1, curses 1, tick 0, t=14445
  the saved Vengeance Pickaxe carries the curse
  Purifier [206, 101, -10]: tank 3000/3000 mB, purge evilcraft:vengeance_pickaxe@1, add empty@0, ench 1, curses 1, tick 0, t=14613
  the Vengeance Pickaxe kept its curse and the tank stayed 3000/3000 mB after 140 ticks
  Purifier [206, 101, -10]: tank 3000/3000 mB, purge minecraft:diamond_pickaxe@1, add empty@0, ench 1, curses 1, tick 20, t=14765
  Purifier [206, 101, -10]: tank 2000/3000 mB, purge minecraft:diamond_pickaxe@1, add empty@0, ench 0, curses 0, tick 0, t=14919
  the same curse on a vanilla pickaxe was stripped for one bucket (the item is the difference)
```

`SELFTEST=vengeance` ends `EXIT:1` at AJ (*after 140 ticks the Vengeance Pickaxe carries 0
curse(s), expected its curse kept*); the whole-package control ends `EXIT:1` when the chest item
does not register. The vanilla half of AJ is the differential: the same machine, tank and
140 ticks strip the curse from an ordinary pickaxe and spend 1,000 mB.

**A harness trap fixed while writing this phase:** the first AJ draft called `saved_item`
after the 140-tick wait, but that helper waits for a *changing* `/data get` reply — an immune
stack's saved bytes deliberately never change, so it timed out (`no data get reply for Items[0]`)
even though the product behaviour was already correct (`tank 3000`, `curses 1`, `ench 1`, `tick 0`).
The phase now reads the server-side `/evilcraft purifier` readout after the wait, which is the
same saved data and does change its `t=` suffix. The first `saved_item` call still proves the
curse is on the stack before the wait.

### Changelog for the record (0.2.11, verbatim)

> 0.2.11 — the Vengeance Pickaxe is carried (the jar's own model, texture and lang) and its
> immunity is honoured: upstream's Purifier curse action refuses that item, so a cursed pickaxe in
> the Purifier keeps its curse, its full 3,000 mB tank and a reset action clock over 140 ticks,
> while the same curse on a vanilla pickaxe is stripped for one bucket. The dispatch note's guess
> of a damage-source immunity was corrected from the artefact: the real rule is an item-id guard
> in `ToolBadEnchantPurifyAction`, so no damage hook or HurtSource query is needed. 75 tests, two
> identical builds, the in-game leg green with a new fail-capable phase AJ plus a control and a
> `SELFTEST=vengeance` that end `EXIT:1`.

### Coverage table — the row this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `ItemVengeancePickaxe` immunity | **tested** | AJ: a full purifier and 140 ticks leave the pickaxe with 1 enchantment, 1 curse, the tank at 3,000/3,000 and the clock at 0; the same cursed vanilla pickaxe loses its curse and spends one bucket; unit `a_vengeance_pickaxes_curse_is_immune_to_the_purifier` |
| `evilcraft:vengeance_pickaxe` item | **tested** | AJ: given from its own id, read back in hand, inserted by a click and read from the saved `Items[0]` |
| the jar's `vengeance_pickaxe` recipe | not ported | gap 1: its ingredients (`hardened_blood_shard`, `dark_stick`) are not carried |
| the `evilcraft:vengeance` enchantment and its spirit-summoning effect | not ported | Java entity effect, not expressible as content; the immunity is an item-id rule, so the in-game proof uses a vanilla curse |
| particles, action bar | not ported | deviation 7 of slice 9 (unchanged) |

### Deviations this slice adds

1. **The item's 1.25× destroy speed and its `evilcraft:vengeance` enchantment are not carried.**
   A content item with the `minecraft:diamond_pickaxe` template cannot set either; the jar's
   model and texture are carried faithfully, and the in-game proof puts a vanilla curse on it so
   the Purifier's own curse path runs. The immunity itself is the jar's item-id check.
2. **A re-set of an equal tank value answers `has no blood tank` at this pin** (a `merge_data`
   no-op), so the scenario relies on the tank already being full from phase AI rather than
   re-setting it; the readout asserts it is 3,000 before and after the wait.

### Upstream defects fixed

None new. (`copy_tank_data`'s applier, the shadowed leather recipe, the 25,000 mB recipe, the
missing pickaxe tag and the two slice-10 data-loss fixes are the earlier slices'.)

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 12 — the tank blocks' analogue (comparator) output (0.2.12)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher 0.2.92) +
mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3. Package **0.2.12**
on top of 0.2.11 (an Update of our own entry; the registry entry, the PR and the ledger are the
orchestrator's). The design and the alternative considered are in `tools/slice12-plan.md`.

### The gap this slice closes, and why this family

Slice 9's coverage table, verbatim:

> | particles, action bar, comparator signal | not ported | deviations 7 |

The **comparator signal** half of that row is the one expressible at this pin: `BlockPart::has_analog_output`
and `BlockPart::analog_output` exist in SDK `0a875da`, and powah 0.2.14/0.2.15 proved the route in
game at this exact pin. The two other halves are client surfaces (a particle spawn and an action-bar
readout) that a content mod with no renderer cannot express; they remain `not ported`. No new block,
block entity, entity or renderer is needed, so the slice stays inside tier **deep** — it is the
`logic`/redstone half of machines already carried.

### The fraction rule, read from the artefact (and a correction to the brief)

Upstream clone `ports/_shared/upstream/evilcraft`, tag `1.21.1-1.2.100`, commit `aa81220`:

- `block/BlockPurifier.java:120-124`, `block/BlockDarkTank.java:87-91` and
  `core/block/BlockWithEntityGuiTank.java:48-52` (the Blood Chest's, Infuser's and Colossal's base)
  all read the block entity's tank and answer
  `(int)Math.ceil(MinecraftHelpers.COMPARATOR_MULTIPLIER * amount / capacity)`.
- CyclopsCore `MinecraftHelpersCommon.getComparatorMultiplier()` returns **15** (read from
  `CyclopsMC/CyclopsCore`, branch `master-26-lts`, `loader-common/.../helper/MinecraftHelpersCommon.java`),
  confirming the multiplier.

So the rule is **`ceil(15 × stored / capacity)`**, clamped into 0..=15 and 0 for an empty or
invalid tank: a full Purifier (3,000/3,000) reads **15**, 2,000/3,000 reads **10**, 1,800/3,000
reads **9**, 6,000/10,000 reads 9, an empty tank reads 0.

**The dispatch note says 2,000 mB reads 9. The artefact disagrees and wins** (AGENTS.md: when a
brief and the artefact disagree, the artefact wins and the agent reports it): 15 × 2,000/3,000 is
exactly 10, so `ceil` is 10, not 9. The port carries the artefact's rule; the 9 is still exercised
in game at 1,800/3,000 mB, where the same rule really gives 9.

### The cache / update route

The comparator hooks receive only a read-only `LevelHost`, which cannot reach a block entity, so
the reading cannot be computed live there (the same gap powah 0.2.14 recorded):

1. `src/runtime.rs::comparator_strength(stored, capacity)` is the pure arithmetic; it has three
   new unit tests and no game types.
2. `src/redstone.rs` keeps a `(LevelKey, [i32;3]) → i32` **cache** of the last strength per world
   and position, and a `LevelRef → BTreeSet<pos>` **queue** of machine ticks. A static
   `OnceLock<Mutex<…>>` holds each, cleared by `world_lifecycle` so no reading outlives a world.
3. Each ticking machine's `block_entity_tick` (chest, infuser, colossal, purifier) queues its
   position. `Hooks::level_tick_post` drains the queue where every machine is back in the world,
   reads its saved tank, records the strength, and on a change calls
   `LevelRef::update_neighbors(host, pos, state, NeighbourUpdate::OutputSignal)` — vanilla's
   `setChanged` → `updateNeighbourForOutputSignal`, which a tank changing without a block-state
   change does not get on its own.
4. The harness `/evilcraft blood` setter and the dark tank's / purifier's crouching pours publish
   immediately, since they change a tank outside a block-entity tick.
5. `has_analog_output`/`analog_output` are added to the existing `BlockPart`s of the five tank
   blocks (chest, infuser, colossal, purifier, dark tank); the answer comes from the cache. The
   blood stain is deliberately not a comparator block upstream.

### TDD: the red proof, before the implementation

`sdk-test-red-slice12.log` (the three rule tests written with `comparator_strength` stubbed to `0`):

```
test result: FAILED. 75 passed; 3 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s

---- runtime::tests::a_doctored_tank_reading_is_clamped_into_zero_to_fifteen stdout ----
thread 'runtime::tests::a_doctored_tank_reading_is_clamped_into_zero_to_fifteen' (284655) panicked at src/runtime.rs:1690:9:
assertion `left == right` failed
  left: 0
 right: 15

---- runtime::tests::a_full_tank_reads_fifteen_and_an_empty_one_reads_zero stdout ----
thread 'runtime::tests::a_full_tank_reads_fifteen_and_an_empty_one_reads_zero' (284666) panicked at src/runtime.rs:1672:9:
assertion `left == right` failed
  left: 0
 right: 15

---- runtime::tests::the_comparator_rounds_up_the_tank_fraction stdout ----
thread 'runtime::tests::the_comparator_rounds_up_the_tank_fraction' (284699) panicked at src/runtime.rs:1681:9:
assertion `left == right` failed
  left: 0
 right: 10
```

Green: `sdk-final-check-0.2.12.log` — **80 passed, 0 failed** (75 + 3 rule tests + 2 cache tests),
`cargo fmt --check` clean and `cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (`build-slot.sh` leases; compile steps forwarded to **AdLf-PC**, game legs local)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` (rule stubbed to 0) | **FAILED 3/78** (`EXIT:101`) | `sdk-test-red-slice12.log` |
| tests (green) | `cargo test` | **80 passed, 0 failed** | `sdk-final-check-0.2.12.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-final-check-0.2.12.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, **629 API uses, 23 hooks**, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **234,814 B**, sha256 `d203fad4…b4e78`, **`CMP-IDENTICAL`**, 118 entries, no `Cargo.lock` | `sdk-build-check-fits-0.2.12.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `EXIT:0` | `sdk-build-check-fits-0.2.12.log` |
| fits, the pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, `EXIT:0` | `sdk-build-check-fits-0.2.12.log` |
| fits, another build | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, `EXIT:0` | `sdk-build-check-fits-0.2.12.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1 package(s) verified** (runtime byte-identical, package matches the tree, R9, no lock, check + fits, Skills line) | `sdk-gate-0.2.12.log` |

### The in-game leg (`evidence/evilcraft-e2e/`, launcher-built game at the pin)

`ports/tools/launcher-game.sh build evilcraft` → tag **`native-0a875da-ddf8ad0a3724`**, log line
`Compiling evilcraft (1 of 1)`; the export's `src/`, `data/`, `assets/` and `horizon-mod.toml` are
byte-identical to the port (`diff -r`/`cmp` empty, `version = "0.2.12"`).

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` (`OLD=1` for 0.2.3, `LEGACY=1` for 0.2.9) | **`PASS` + `EXIT:0`** — every earlier phase plus **AK** | `e2e-launcher-0.2.12.log` |
| control (no package) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control-0.2.12.log` |
| selftest (this slice) | `SELFTEST=comparator` | **`FAIL` + `EXIT:1`** at AK — *SELFTEST flipped: the comparator read 10 at 2,000 mB, as it should* | `e2e-launcher-selftest-comparator-0.2.12.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=22 ok=22 missing-exit=0
bad-exit=0` (exit 0): the 19 earlier legs stay green and the three 0.2.12 logs are this slice's.

Transcript of the new phase (verbatim from `e2e-launcher-0.2.12.log`):

```
== AK: a comparator reads the Purifier's tank fraction (the analogue output) ==
  right-click on 206,101,-10 (aim on evilcraft:purifier)
  Purifier [206, 101, -10]: tank 2000/3000 mB, purge empty@0, add empty@0, ench 0, curses 0, tick 0, t=14776
  Purifier [206, 101, -10]: tank 3000/3000 mB, purge empty@0, add empty@0, ench 0, curses 0, tick 0, t=14804
  purifier 3000/3000 mB: comparator powered=true, wire reads 15
  Purifier [206, 101, -10]: tank 2000/3000 mB, purge empty@0, add empty@0, ench 0, curses 0, tick 0, t=14882
  purifier 2000/3000 mB: wire reads 10 (ceil(15 x 2000 / 3000) = 10)
  purifier 1800/3000 mB: wire reads 9 (ceil(15 x 1800 / 3000) = 9)
== AK: a comparator facing vanilla stone reads 0 (the vanilla differential) ==
  stone: comparator powered=false, wire reads 0
```

**Fail-capable, three ways.** (1) `SELFTEST=comparator` inverts AK's 2,000 mB equality and exits 1.
(2) The stone half is the vanilla differential on the same rig: a comparator facing a block with
no analogue output stays unpowered and its wire reads 0. (3) The whole-package control has no
purifier, so AK cannot even place one. The 15 → 10 → 9 sequence is also the counterfactual for a
stale cache: without the `OutputSignal` notification the wire would keep reading 15 after the
harness changed the tank (the first draft's helper-position bug showed the opposite failure —
empty readings — and was fixed in the harness, not the mod).

### A harness trap this slice cost

The first draft's `cmp_signal`/`cmp_powered` took the **comparator's** position (powah's
convention), while AK passes the **machine's**; the result was empty `powered`/`power` values and
`EXIT:1` at AK. The helpers now explicitly take the machine position (wire at z−2, comparator at
z−1) and the comment at their definition records the difference. The mod's first run otherwise
reached AK with all 36 earlier phases green.

### Coverage table — the row this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `hasAnalogOutputSignal` on the five tank blocks | tested | AK: a comparator beside the Purifier is `powered=true`; beside `minecraft:stone` it is not |
| `getAnalogOutputSignal` = `ceil(15 × amount/capacity)` | tested | AK: 15 at 3,000/3,000, 10 at 2,000/3,000, 9 at 1,800/3,000; unit `the_comparator_rounds_up_the_tank_fraction` |
| the changed-reading notification (`updateNeighbourForOutputSignal`) | tested | AK: 15 → 10 → 9 re-read on the wire with no nudge between the readings |
| the vanilla differential | tested | AK: the same comparator rig facing `minecraft:stone` reads 0 |
| particles and the action-bar readout (the other halves of gap 7) | not ported | client surfaces a content mod with no renderer cannot express |

### Deviations this slice adds

1. **The reading is a published cache, not a live read.** Upstream reads the block entity inside
   `getAnalogOutputSignal`; the SDK hook cannot, so a strength is published from the tick (and the
   harness setter/pours) and a changed value notifies the neighbours. A machine whose tank changes
   through a path this port does not own (a foreign pipe, an explosion) keeps its last published
   strength until one of the published paths runs — blood tanks are not world fluids here, so no
   such path is reachable from the carried content.
2. **The blood stain declares no comparator output**, matching upstream (only `BlockPurifier`,
   `BlockDarkTank` and `BlockWithEntityGuiTank`'s subclasses override the two methods).

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 13 (0.2.13) — the Blood Chest's curse roll on repair

Pin `0a875da91dbb0fdcb7ba8c42c11341aa229af51a` + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`,
game 26.3. The registry entry, the PR and the ledger stay the orchestrator's.

### The gap this slice closes, and why this family

Slice 1's gap list, item 2, verbatim:

> **The curse roll is not applied.** `randomBadEnchants = true`,
> `randomBadEnchantsChance = 10000` is recorded in `runtime.rs` (`BAD_ENCHANT_CHANCE`) but adding
> an enchantment component is not implemented.

**Tier:** `deep` still governs the port; this slice is one pure `logic` rule inside it — a
1-in-10,000 boundary and an enchantment-component write on a stack the chest already repairs.
No block, machine, entity, renderer or dimension is added.

### The roll condition, read from the artefact (not the constant)

`ports/_shared/upstream/evilcraft/src/main/java/org/cyclops/evilcraft/blockentity/tickaction/bloodchest/DamageableItemRepairAction.java`
lines 34–55, after `setDamageValue(getDamageValue() - 1)`. The gate is **four** conditions:

```java
if (!isBulk
    && BlockBloodChestConfig.addRandomBadEnchants          // = true
    && BlockBloodChestConfig.randomBadEnchantsChance >= 0  // = 10000
    && random.nextInt(BlockBloodChestConfig.randomBadEnchantsChance) == 0) { … }
```

1. `!isBulk` — the ordinary Blood Chest's `RepairItemTickAction` passes `false`; the Colossal
   Blood Chest's `BulkRepairItemTickAction` passes `true` and **never** curses. The port applies the
   curse only in `blood.rs`'s chest path, never in `colossal.rs`.
2. `addRandomBadEnchants == true` and 3. `chance >= 0` are the config constants.
4. `random.nextInt(chance) == 0`: `nextInt` is bounded to `[0, chance)`, so the curse is added on
   **roll 0 only** (1/10,000), not on any roll below the chance. `runtime::curse_roll_domain`
   pins `roll < BAD_ENCHANT_CHANCE`, `bad_enchant_roll` pins `roll == 0` inside it.

The enchantment is **not** a hardcoded `minecraft:vanishing_curse`. Upstream lists every element of
the `EnchantmentTags.CURSE` (`#minecraft:curse`) registry tag and picks one with
`random.nextInt(curses.size())`; at this pin that is vanilla's two curses, already in
`runtime::CURSES` from slice 9 — `minecraft:binding_curse` and `minecraft:vanishing_curse`. The
level is `minLevel + nextInt(maxLevel - minLevel + 1) - 1`; both curses declare `min == max == 1`,
so it is always 1 (one index draw and one level draw upstream, as `curse_level` documents). The
in-game phase forces index 1, the artefact's `minecraft:vanishing_curse`, so the saved stack can be
asserted exactly.

### TDD: the red proof, before any glue

`sdk-test-red-slice13.log` (the four tests written, the rules stubbed to `false`/`None`/`0`):

```
---- runtime::tests::a_roll_of_zero_is_the_only_one_in_ten_thousand_that_curses stdout ----
thread '…' panicked at src/runtime.rs:1727:9:
upstream's nextInt(randomBadEnchantsChance) == 0
---- runtime::tests::the_roll_is_bounded_by_bad_enchant_chance stdout ----
thread '…' panicked at src/runtime.rs:1740:9:
assertion failed: curse_roll_domain(0)
---- runtime::tests::the_rolled_curse_is_a_vanilla_curse_tag_entry_at_level_one stdout ----
thread '…' panicked at src/runtime.rs:1751:9:
assertion `left == right` failed
  left: None
 right: Some("minecraft:binding_curse")
---- runtime::tests::a_roll_of_zero_adds_the_curse_to_a_clean_stack stdout ----
thread '…' panicked at src/runtime.rs:1762:9:
assertion `left == right` failed
  left: [("minecraft:sharpness", 3)]
 right: [("minecraft:sharpness", 3), ("minecraft:vanishing_curse", 1)]

test result: FAILED. 80 passed; 4 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s
```

Green: `sdk-test.log` — **84 passed, 0 failed**; `sdk-clippy.log` — `cargo fmt --check` clean,
`cargo clippy --all-targets -- -D warnings` 0 warnings.

### What is in it

| Half | What | Source |
|---|---|---|
| Rules | `runtime::{curse_roll_domain, bad_enchant_roll, rolled_curse, curse_level, add_curse}` | `DamageableItemRepairAction.repair` |
| Chest tick | on a **non-bulk** damage repair only, after `write_damage`: draw the roll (and on a win the curse index) from the level's `RandomSource`, then write the enchantment onto the stack | same file, `RepairItemTickAction`'s `isBulk = false` |
| Writer | `purifier`'s `Enchantments` component, now `pub(crate)` — the same 26.3 bare-map path slice 9 proved in game | `DataComponents.ENCHANTMENTS` |
| Harness | `/evilcraft curse <pos> <roll> <index>` arms a sticky draw for one chest position, `-1` clears; unarmed ticks use the real level random | harness only (upstream has no commands) |
| Parser | `tools/parse_enchants.py` reads the `minecraft:enchantments` map out of `data get block … Items[0]` | harness only |

A failed random draw falls back to the chance itself (never to roll 0), so a machine with no
random stream cannot spontaneously curse a tool.

### Ladder (all through `build-slot.sh`, no `BUILD_LOCAL=1`; compile steps forwarded to AdLf-PC)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` (rules stubbed) | **FAILED 4/84** | `sdk-test-red-slice13.log` |
| tests (green) | `cargo test` | **84 passed, 0 failed** | `sdk-test.log` |
| fmt / clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |

The remaining ladder rows, the artifact, the in-game transcript and the gates are recorded in
`VALIDATION.md` § Slice 13.

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `addRandomBadEnchants` 1/10,000 gate (`roll < chance`, win on 0) | tested | unit `a_roll_of_zero_is_the_only_one_in_ten_thousand_that_curses`, `the_roll_is_bounded_by_bad_enchant_chance`; AL roll 0 vs 9,999 |
| `#minecraft:curse` tag entry and level 1 | tested | unit `the_rolled_curse_is_a_vanilla_curse_tag_entry_at_level_one`; AL reads `minecraft:vanishing_curse@1` |
| the enchantment-component write on a repaired stack | tested | unit `a_roll_of_zero_adds_the_curse_to_a_clean_stack`; AL's `data get block … Items[0]` component map |
| `!isBulk` (the Colossal's bulk repair never curses) | tested | code path: the write lives only in `blood.rs`; `colossal.rs` is untouched, and the Y2/AA legs still read an uncursed stack |

### Deviations this slice adds

1. **The harness's armed draw is sticky per position**, not a one-shot. Upstream draws every
   repair; arming a draw for one chest position lets a scenario reach the rare branch. With no
   draw armed the code uses the level's random exactly as upstream does, so the shipped behaviour
   is unchanged outside a scenario.
2. **The level roll is only a boundary in the pure rule.** `curse_level` ignores its draw because
   both vanilla curses are level 1; the port does not spend a third random on a value upstream's
   `nextInt(1)` always returns as 0. No observable behaviour differs.

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 14 — the Undead Wood set (0.2.14)

Pin `0a875da91dbb0fdcb7ba8c42c11341aa229af51a` + mixins `e59da909…`, game 26.3, launcher 0.2.92.
The registry entry, the PR and the ledger stay the orchestrator's. The full design and the
alternatives considered are in `tools/slice14-plan.md`.

### The gap this slice closes, and why this family

Slice 1's gap 7, verbatim:

> No blood stain, colossal chest, purifier, dark ore, **undead wood**, spirits/vengeance,
> werewolves, promises/bowls, brooms, or the environmental accumulator — the rest of the jar.

**Tier:** `deep` still governs the port; this slice is the `data`/`content` half of it — eleven
block registrations, the jar's models, textures, tags, self-drop loot tables and its own seven
crafting recipes, in 26.3's data dialect. No block entity, machine, renderer, entity or
dimension; `reinforced_undead_planks` is already carried for the Colossal shell and is **not**
duplicated. Self-contained, no parent mod, no new hook.

### The jar's id inventory (enumerated from the jar, not the brief)

`unzip -l evilcraft-1.21.1-neoforge-1.2.100.jar | grep -i undead`: every id the brief names
is present. The eleven carried blocks: `undead_log`, `undead_log_stripped`, `undead_wood`,
`undead_wood_stripped`, `undead_planks`, `undead_planks_stairs`, `undead_slab`, `undead_fence`,
`undead_fence_gate`, `undead_leaves`, `undead_sapling`. The jar also contains
`reinforced_undead_planks_stairs` (not in the brief — left for the shell's later slice) and
`data/evilcraft/worldgen/configured_feature/tree_undead.json` (worldgen is inert at this pin).
The jar's `data/evilcraft/tags/{block,item}/undead_logs.json` (four logs each) and its
`minecraft:mineable/axe` list name these blocks; both are carried.

### What is in it

The jar's own **eleven blockstates**, its **block and item models** (the Sapling's item model
alone has its absent `cyclopscore:item/flat` parent changed to `minecraft:item/generated`),
its **seven block textures**, the two `undead_logs` tags and the `undead_*` entries of its
`mineable/axe` tag — all byte for byte. The jar's **seven crafting recipes**, with only the
1.21.1 ingredient objects flattened to 26.3's bare strings:

| file | shape and ingredient | output |
|---|---|---|
| `undead_planks` | shapeless, `#evilcraft:undead_logs` | 4 |
| `undead_wood` / `undead_wood_stripped` | shapeless, 4 of the matching log | 3 each |
| `undead_planks_stairs` | shaped, 6 planks | 4 |
| `undead_slab` | shaped, 3 planks | 6 |
| `undead_fence` | shaped, 2 planks + 2 sticks | 3 |
| `undead_fence_gate` | shaped, 2 planks + 2 sticks | 1 |

The jar's other undead recipes (`base/undead_sapling`, `base/reinforced_undead_planks`,
`broom_part_rod_undead`) are an infusion and an add-on-family recipe, not this slice's
crafting set, and are not carried.

### TDD: the red proof, before the implementation

`sdk-test-red-slice14.log` (four rules stubbed to empty/`None`):

```
test result: FAILED. 84 passed; 4 failed; 0 ignored; 0 measured; 0 filtered out
---- runtime::tests::every_carried_wood_recipe_yields_its_jar_count stdout ----
  left: None  right: Some(("evilcraft:undead_planks", 4))
---- runtime::tests::the_planks_recipe_yields_four_from_one_log stdout ----
  left: None  right: Some(("evilcraft:undead_planks", 4))
---- runtime::tests::the_undead_logs_tag_names_exactly_the_four_logs stdout ----
  left: []  right: ["evilcraft:undead_log", "evilcraft:undead_wood", "evilcraft:undead_log_stripped", "evilcraft:undead_wood_stripped"]
---- runtime::tests::the_wood_set_adds_eleven_ids_and_no_reinforced_planks_duplicate stdout ----
  left: 0  right: 11
```

Green: `sdk-test.log` — **88 passed, 0 failed** (84 + 4); `sdk-clippy.log` —
`cargo fmt --check` clean, `cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (build-slot leases; compile steps forwarded to AdLf-PC, game legs local)

All ladders rows, the artifact and the in-game legs are recorded in `VALIDATION.md` § Slice 14.

### The in-game leg (fail-capable)

`ports/tools/launcher-game.sh build evilcraft` → `native-0a875da-1bac1c969e7b`, log line
`Compiling evilcraft (1 of 1)`; the export's `src/`, `data/`, `assets/` and `horizon-mod.toml`
are byte-identical to the port (`diff -r`/`cmp` empty). New phases **AM** and **AN**:

```
== AM: the undead log is given, placed with its axis from the clicked face, and an unknown id is refused ==
  evilcraft:undead_log given 1: the parsed inventory count is 1
  placed at 200,101,0: name 'evilcraft:undead_log', axis 'y'
  the same item against an east face: name 'evilcraft:undead_log', axis 'x'
  {"error":"unknown item evilcraft:no_such_wood"}
== AN: every carried undead-wood recipe is crafted the way its jar file declares ==
  -- undead_planks --
  recipe undead_planks.json: crafting_shapeless -> {"count": 4, "item": "evilcraft:undead_planks", "slot": 200}
    the result reached the inventory (4 evilcraft:undead_planks), the grid emptied, and evilcraft:undead_log was consumed
  vanilla control: {… "drops": {"minecraft:crafting_table": 1} …}
  evilcraft:undead_log: {… "drops": {"evilcraft:undead_log": 1}, "block_before": "evilcraft:undead_log[axis=y]" …}
  -- undead_wood .. undead_fence_gate --
  each recipe: the declared id/count, the grid emptied, the ingredient consumed
```

**Fail-capable three ways.** (1) `SELFTEST=wood` inverts AM's block-name equality and exits 1
(*SELFTEST flipped: the block name is evilcraft:undead_log, as it should*). (2) AM's two
placements are the face differential: the same item on the floor's down face reads `axis=y`,
against a west neighbour's face it reads `axis=x` (a log's RotatedPillarBlock axis follows the
clicked face). (3) The whole-package control has no undead log at all, so AM cannot give it.
The seven recipes are each proved through a real crafting table by the campaign's
`check_261_dialect.py prove` harness, which asserts the output id and count, that the grid
emptied and that the declared ingredient was consumed; the planks proof also breaks a log with
a vanilla crafting-table control beside it.

### Harness facts learned here

1. **`ctl place` chooses the face itself.** It aims at the first solid neighbour in the
   agent's `down, up, north, south, west, east` order (`horizon-client/game/agent.rs`), not at
   the crosshair. The arena floor under every cell wins with the down face (`axis=y`); to prove
   the horizontal axis, clear the floor under the target and leave only a side neighbour.
2. **A shapeless recipe's tag ingredient resolves in the proof spec's `items` map**, not
   `tag_items` (the latter is only consulted for a shaped recipe's `key`). The spec uses
   `{"items": {"0": "evilcraft:undead_log"}}` for `undead_planks`.
3. **The default leg flaked four times under load** — Q's bow kill twice, AE's dark-tank break
   once and the first AM side placement once. Each flake log is kept beside the green one
   (`e2e-launcher-0.2.14-attempt{1..5}.log`); no assertion was weakened. The sixth run was green.
4. **The launcher's global native-build lock** (`.build.lock` under `horizon-launcher/`) is held
   by other agents' builds; the build waited for both launcher locks with `flock -n` before
   invoking `launcher-game.sh build` (the campaign's "retry against `flock -n`" rule).

### Deviations this slice adds

1. **Self-drop loot tables, not the jar's conditional ones.** The jar's leaves table uses 1.21.1
   `conditions` arrays (shears/silk-touch alternatives, fortune chances), the slab uses a
   `conditions` array inside `set_count`, and the fence uses `survives_explosion` — all fatal in
   26.3's dialect. Each is replaced by the minimal single-pool self-drop the checker accepts;
   the leaves no longer drop dead bushes/sticks and a double slab drops one. The jar's byte
   inventory, the converted recipe bytes and this deviation are recorded in `LICENSE-NOTICE.md`.
2. **No undead tree worldgen.** `tree_undead` is a configured feature upstream; worldgen is
   inert at this pin. The sapling's `random_ticks` is off (the jar's leaves likewise do not
   decay) so neither block performs a tree/growth tick it cannot complete.
3. **Templates approximate the Java class.** Logs/wood use `minecraft:oak_log` (the jar's
   `RotatedPillarBlock` with `axis`), planks use `minecraft:stone`, stairs/slab/fence/gate use the
   vanilla stone-stairs/slab, oak-fence and oak-fence-gate templates, leaves `minecraft:oak_leaves`
   and the sapling `minecraft:poppy`; each with the jar's hardness, resistance, sounds and
   map colour. Fire spread, flammability, compostability and the axe-strip listener have no
   content surface here.
4. **The sapling's item model parent changed** from the jar's absent `cyclopscore:item/flat` to
   `minecraft:item/generated`; the texture is the jar's own.

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| 11 undead wood blocks, items, blockstates, models, textures, lang, creative tab | tested | AM: `ctl give` + `ctl place` read back `evilcraft:undead_log` with `axis=y` and `axis=x` |
| `minecraft:mineable/axe` for all 11 | tested | the planks proof's log breaks with an iron pickaxe, with a vanilla-table control |
| seven crafted recipes (`undead_planks`, `undead_wood`, `undead_wood_stripped`, stairs, slab, fence, gate) | tested | AN: each output id/count, grid emptied, ingredient consumed through `check_261_dialect.py prove` |
| `evilcraft:undead_logs` block and item tags | tested | AN: the shapeless planks recipe resolves the tag to the carried log |
| 11 self-drop loot tables | tested (log) | AN: `evilcraft:undead_log` self-drops beside the vanilla control; the other ten use the same data shape |
| `evilcraft:no_such_wood` refusal | tested | AM: `{"error":"unknown item evilcraft:no_such_wood"}` |
| axe-strip (log/wood → stripped), fire spread, compostability | not ported | no content surface; deviation 3 |
| `tree_undead` configured feature / sapling growth | not ported | worldgen inert at this pin; deviation 2 |
| jar's conditional leaves/slab/fence loot functions | not ported (converted) | deviation 1; 26.3 dialect gate |
| jar's `base/undead_sapling`, `base/reinforced_undead_planks` recipes | **carried by slice 15** | AO: the readout goes 10/10 → 12/12 and both infusions run in game |
| jar's `broom_part_rod_undead` recipe | not ported | an add-on-family recipe; the broom family is not carried |

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Slice 15 — the two undead-tree Blood Infuser recipes (0.2.15)

**Pin:** Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** (Nightly 2026-11-20, launcher
0.2.92) + mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, `api = "0.2"`, game 26.3.
Package **0.2.15** on top of 0.2.14 (an Update of our own entry; the registry entry, the PR and
the ledger stay the orchestrator's). The design and the alternative considered are in
`tools/slice15-plan.md`.

### The gap this slice closes, and why this family

Slice 14's coverage row, verbatim:

> | jar's `base/undead_sapling`, `base/reinforced_undead_planks`, `broom_part_rod_undead` recipes |
>   not ported | add-on/infuser families outside this slice's crafting set |

The two `base/` files are **Blood Infuser** recipes — the machine this port has carried since
0.2.2 — and every id they name is carried now: `minecraft:dead_bush` (vanilla),
`evilcraft:undead_planks` and `evilcraft:undead_sapling` (slice 14), and
`evilcraft:reinforced_undead_planks` (slice 7). They close the loop 0.2.14 opened.
`broom_part_rod_undead` stays a gap: the broom family is not carried, so carrying its recipe
would be the dead data this port's `every_carried_recipe_names_items_this_package_or_the_game_has`
test refuses.

**Tier:** `deep` still governs the port; this slice is `logic`/`data` inside it — two data files,
their `CARRIED` declarations and the item ids they name. No block, block entity, entity,
renderer, hook or worldgen, and no parent mod outside the registry.

### The numbers, read from the jar (not the brief)

`ports/_shared/licence-cache/evilcraft-1.21.1-neoforge-1.2.100.jar`, both files carried byte for
byte at `data/evilcraft/recipe/blood_infuser/base/<name>.json` (260 B and 288 B; `cmp` against the
jar empty, exactly as `base/blook.json` was):

| jar file | input | blood | output | count | duration | tier |
|---|---|---:|---|---:|---:|---:|
| `base/undead_sapling.json` | `minecraft:dead_bush` | **800 mB** | `evilcraft:undead_sapling` | 1 | **200 t** | **omitted → 0** |
| `base/reinforced_undead_planks.json` | `evilcraft:undead_planks` | **1,000 mB** | `evilcraft:reinforced_undead_planks` | 1 | **250 t** | **2** |

The dispatch prose named a "tier-3" recipe for the planks; the artefact says **tier 2**, which a
tier-3 Promise also satisfies, so the port carries 2 and the in-game assertion proves both that
tier 0 refuses it and that tier 3 runs it. The sapling file omits `tier`, which upstream's
`RecipeSerializerBloodInfuser` reads as 0 — so the existing
`every_carried_recipe_fits_its_tank_and_names_a_tier` range moved from `1..=3` to `0..=3`, and
`CARRIED_ITEMS` gained the three undead ids so a carried file may name them.

### TDD: the red proof, before the carry

`sdk-test-red-slice15.log` (the three new tests written, the two files and their `CARRIED`
entries not added yet):

```
test result: FAILED. 88 passed; 3 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s

---- runtime::tests::a_dead_bush_becomes_an_undead_sapling_at_tier_zero stdout ----
thread 'runtime::tests::a_dead_bush_becomes_an_undead_sapling_at_tier_zero' (834747) panicked at src/runtime.rs:1620:14:
a dead bush is infused at tier 0

---- runtime::tests::the_infuser_carries_twelve_recipes stdout ----
thread 'runtime::tests::the_infuser_carries_twelve_recipes' (834801) panicked at src/runtime.rs:1610:9:
assertion `left == right` failed
  left: 10
 right: 12

---- runtime::tests::undead_planks_become_reinforced_planks_at_tier_two stdout ----
thread 'runtime::tests::undead_planks_become_reinforced_planks_at_tier_two' (834813) panicked at src/runtime.rs:1637:14:
undead planks are infused at tier 2
```

Green: `sdk-test.log` — **91 passed, 0 failed** (88 + 3), regenerated after the final build;
`sdk-clippy.log` — `cargo fmt --check` clean, `cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (build-slot leases; compile steps forwarded to AdLf-PC, game legs local)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` (files not carried) | **FAILED 3/91** (`EXIT:101`) | `sdk-test-red-slice15.log` |
| tests (green) | `cargo test` | **91 passed, 0 failed** | `sdk-test.log` |
| fmt + clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 629 API uses, 23 hooks, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **269,193 B**, sha256 `2a76e9eb…65adbc6`, **`CMP-IDENTICAL`**, 211 entries, no `Cargo.lock` | `sdk-build-a/b/cmp-0.2.15.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `CHECK_EXIT:0` | `sdk-check-fits-0.2.15.log` |
| fits, the pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, `FIT_PIN_EXIT:0` | `sdk-check-fits-0.2.15.log` |
| fits, another build | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, `FIT_OTHER_EXIT:0` | `sdk-check-fits-0.2.15.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1** — 91 tests, 0 clippy warnings, runtime byte-identical, **package matches the tree**, R9 clean, check + fits, Skills gate PASS | `sdk-gate-0.2.15.log` |
| dialect gate | `python3 ports/tools/check_261_dialect.py evilcraft.hmod` | 36 recipe/loot files; both new recipes `ok`; unchanged slice-1 `"rolls": 1.0` | `sdk-dialect-0.2.15.log` |
| artifact record | `sdk-artifact-0.2.15.txt` | bytes/sha/entries/manifest/runtime sha, check and fits lines | `sdk-artifact-0.2.15.txt` |
| launcher game | `ports/tools/launcher-game.sh build evilcraft` | `native-0a875da-5b295a50ac7b`, `Compiling evilcraft (1 of 1)`; export `src/`, `data/`, `assets/`, `horizon-mod.toml` byte-identical to the port | `launcher-build-0.2.15.log`, `sdk-export-check-0.2.15.log` |

`LICENSE-NOTICE.md` was edited **before** the final build (the twelve recipes are credited) and
`tools/stamp_license.py` re-run, so the gate's "package matches the tree" is green. No stale
`native-*` tag with a 0.2.15 manifest existed before the build; the launcher produced exactly one.

### The in-game leg (fail-capable)

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` (`OLD=1`, `LEGACY=1`, `OLD14=1`) | **`PASS` + `EXIT:0`** — every earlier phase plus the 0.2.14 leg and **AO** | `e2e-launcher-0.2.15.log` |
| control (no package) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control-0.2.15.log` |
| selftest (this slice) | `SELFTEST=undeadinfuse` | **`FAIL` + `EXIT:1`** at AO — *SELFTEST flipped: the dead bush became evilcraft:undead_sapling, as it should* | `e2e-launcher-selftest-undeadinfuse-0.2.15.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=37 ok=37
missing-exit=0 bad-exit=0` (exit 0): all 34 earlier legs stay green and the three 0.2.15 logs
are this slice's. No flake occurred on this run.

Transcript of the new legs (verbatim from `e2e-launcher-0.2.15.log`):

```
== the previous package (0.2.14): the infuser reads 10/10 recipes ==
  Blood Infuser [206, 101, 0]: tank 0/10000 mB, tier 0, cont empty@0, in empty@0, out empty@0, progress 0, recipes 10/10 t=150
  0.2.14: 10/10 recipe files (no undead_sapling or reinforced_undead_planks)
== H: the Blood Infuser's own recipe files load, and an unknown id is refused ==
  Blood Infuser [206, 101, 0]: tank 0/10000 mB, tier 0, cont empty@0, in empty@0, out empty@0, progress 0, recipes 12/12 t=1284
  block evilcraft:blood_infuser, 12/12 recipe files in force
== AO: the two undead-tree infusions (the loop 0.2.14 opened) ==
  infuser reads 12/12 recipe files (the two undead-tree files included)
  Blood Infuser [206, 101, 0]: tank 9500/10000 mB, tier 0, cont empty@0, in empty@0, out empty@0, progress 0, recipes 12/12 t=9073
  Blood Infuser [206, 101, 0]: tank 9200/10000 mB, tier 0, cont empty@0, in empty@0, out evilcraft:undead_sapling@1, progress 0, recipes 12/12 t=9374
  tier 0: dead_bush -> undead_sapling@1 for 800 mB in 200 ticks, tank 9200
  took 1 x evilcraft:undead_sapling out of the result slot into inventory slot 12
  Blood Infuser [206, 101, 0]: tank 10000/10000 mB, tier 0, cont empty@0, in evilcraft:undead_planks@1, out empty@0, progress 0, recipes 12/12 t=9760
  330 ticks at tier 0: the planks are untouched, no product, 10000 mB left
  Blood Infuser [206, 101, 0]: tank 10000/10000 mB, tier 3, cont empty@0, in evilcraft:undead_planks@1, out empty@0, progress 23, recipes 12/12 t=9790
  Blood Infuser [206, 101, 0]: tank 9000/10000 mB, tier 3, cont empty@0, in empty@0, out evilcraft:reinforced_undead_planks@1, progress 0, recipes 12/12 t=10129
  tier 3: undead_planks -> reinforced_undead_planks@1 for 1,000 mB in 250 ticks, tank 9000
  took 1 x evilcraft:reinforced_undead_planks out of the result slot into inventory slot 13
```

**Fail-capable four ways.** (1) `SELFTEST=undeadinfuse` inverts AO's first output equality and
exits 1. (2) The tier-0 window is the differential on the same machine, the same full tank and
the same undead-planks input: 330 ticks with no promise consume nothing and spend nothing; the
same input with a tier-3 Promise yields one plank for 1,000 mB. (3) The 0.2.14 leg is the
readout's differential on the same rig: 10/10 before the carry, 12/12 after. (4) The whole-package
control has no infuser, so AO cannot even place one. The sapling's tier-0 run is its own
counterfactual against the tier-2 recipe (the same machine ran both).

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `base/undead_sapling` (`dead_bush` → sapling, 800 mB, 200 t, tier 0) | **tested** | AO: `out evilcraft:undead_sapling@1`, tank 10,000 → 9,200, input consumed, at tier 0; unit `a_dead_bush_becomes_an_undead_sapling_at_tier_zero` |
| `base/reinforced_undead_planks` (`undead_planks` → reinforced, 1,000 mB, 250 t, tier 2) | **tested** | AO: 330 t at tier 0 do nothing, then one block for 1,000 mB at tier 3; unit `undead_planks_become_reinforced_planks_at_tier_two` |
| `recipes 10/10 → 12/12` | **tested** | the 0.2.14 leg reads `10/10`, H and AO read `12/12`; unit `the_infuser_carries_twelve_recipes` |
| tier 0 is a legal carried tier | **tested** | `every_carried_recipe_fits_its_tank_and_names_a_tier` now pins `0..=3`; AO runs the tier-0 file in game |
| `broom_part_rod_undead` and the broom family | not ported | no broom family is carried; it would be dead data |

### Deviations this slice adds

1. **The two files are carried byte for byte**, including the jar's 1.21.1 object ingredient
   shapes; `decode_infusion` already reads them, and `check_261_dialect.py` accepts them as this
   mod's own recipe type. No ingredient flattening was needed (unlike the wood recipes).
2. **The tier range widened to 0..=3**, not a relaxation: the sapling file genuinely omits
   `tier`, so upstream reads 0, and a tier-0 machine must run it. The reinforced file declares 2,
   which a tier-3 Promise satisfies; the port does not police which promise slot holds it.

### Upstream defects fixed

None new. The dispatch note's "tier-3" for `reinforced_undead_planks` was corrected from the
artefact (tier 2); this is a correction to the brief, not a change to the mod.

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

### Changelog for the record (0.2.15, verbatim)

> 0.2.15 — the two undead-tree Blood Infuser recipes from the 1.2.100 jar are carried byte for
> byte: a dead bush becomes one Undead Sapling for 800 mB in 200 ticks with no promise (the file
> omits `tier`), and Undead Planks become one Reinforced Undead Plank for 1,000 mB in 250 ticks
> at tier 2. The infuser now reads 12/12 recipe files where 0.2.14 read 10/10. 91 tests, two
> identical builds, the in-game leg green with a new fail-capable phase AO, a 0.2.14 readout
> differential, a package-less control and a `SELFTEST=undeadinfuse` that ends `EXIT:1`.

## Next slice (the 2026-11-24 dispatch note — resolved by the gate section below)

**Family:** the jar's `broom_part_rod_undead` and the rest of the promises/bowls progression —
specifically `evilcraft:bowl_of_promises_*` and the three `promise_acceptor_*` blocks, the next
named row in the coverage table that still fits `data`/`logic` inside `deep`. **Gap line:** slice
2's coverage row, "`promise/bowl family (`bowl_of_promises_*`, `promise_acceptor_*`, speed/efficiency
promises) | not ported | the promise items are carried as machine upgrades only; their crafting
chain is a later slice`", and slice 1's gap 7 ("...promises/bowls... the rest of the jar").
**Why it fits:** the three tier promises are already carried as infuser upgrades, so this is the
progression that makes them craftable rather than a new machine or entity; the infuser can run
the chain's own `base/` recipes as data. **In-game assertion:** after carrying the jar's bowl and
acceptor recipes, build one acceptor in the arena, insert the artefact's declared input through
`/evilcraft load`, and read the parsed `/evilcraft infuser` and acceptor readout: the bowl recipe
must be `recipes 14/14` (or its carried count) and yield one bowl for the jar's fluid amount and
ticks at the declared tier, while the same input at tier 0 produces nothing — with a
`SELFTEST=promises` inversion ending `EXIT:1`. Stop and report `blocked(<symbol>)` first if the
jar's acceptor behaviour is a Java class with no data table and no placeable surface at this pin.

## Slice 16 — the promises/bowls gate: `blocked(no-placeable-acceptor-surface)` (2026-11-24)

Pin `0a875da91dbb0fdcb7ba8c42c11341aa229af51a` + mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3. **No package was built: 0.2.15 remains the
delivered version.** The brief's gate fires; this is a complete stopped result, not a failed slice.
No TDD, build, `fits` or e2e was run, so there is no new sha to record.

### Gate evidence (read from the artefact and the upstream clone, analysis only)

1. **`promise_acceptor_*` is an item, not a block — no placeable surface.** The jar's only
   acceptor entries are `org/cyclops/evilcraft/item/ItemPromiseAcceptor*.class` (4), three
   `data/evilcraft/recipe/blood_infuser/core/promise_acceptor_*.json`, three
   `assets/evilcraft/models/item/promise_acceptor_*.json` and one
   `textures/item/promise_acceptor.png`. There is no `BlockPromiseAcceptor`, no blockstate and no
   block model (grep of `unzip -Z1 … | grep -i accept` and of `blockstates` is exhaustive). Upstream
   `ItemPromiseAcceptor.java` (clone tag `1.21.1-1.2.100`, commit `aa81220`) extends plain `Item`;
   its only methods are `isFoil` (client glint), `getColor` (client tint) and `getType`. It has **no
   server behaviour** — no use/place/break/tick, no menu, no tank, no data table driving behaviour
   (its config class only registers a colour handler). It is a "blood reactant": an infusion
   *ingredient*, nothing else.
2. **The brief's required in-game assertion cannot be made.** It says "place one acceptor … read the
   parsed infuser/**acceptor** readout". There is no acceptor block to place and no acceptor readout
   in any command the port ships. The artefact disagrees with the dispatch prose; per `AGENTS.md`
   the artefact wins and the agent reports.
3. **The bowl/acceptor recipes are data tables, but their root is not carried.** Of the jar's 40
   infuser files, the 7 named here (4 `core/bowl_of_promises_tier*`, 3
   `core/promise_acceptor_*`) and the 7 crafting files below are all data. But
   `bowl_of_promises_empty` needs `evilcraft:dark_power_gem` and `bowl_of_promises_dusted` needs
   `evilcraft:dark_gem_crushed`; both root in `dark_block`/`dark_ore`, whose configured feature is
   **inert at this pin** (the standing `blocked(configured-feature-not-registered)` row). Carrying
   them would be dead data refused by
   `runtime::every_carried_recipe_names_items_this_package_or_the_game_has`.
4. **Two acceptor infusions are unreachable against the shipped tank.** `promise_acceptor_iron`
   asks 10,000 mB, `…gold` 40,000 and `…diamond` **160,000 mB** against the port's 10,000 mB infuser
   tank (slice 2 deviation 3 deliberately omits the tier tank multiplier) — the diamond file is
   16× the tank, the same class as the 25,000 mB defect of slice 2.
5. **The bowl's only behaviour is Java-only with no surface.** `ItemBowlOfPromises.getCraftingRemainingItem`
   returns an empty bowl (the active bowls are "Not used up in crafting", the jar's own lang). No
   data table drives it and `grep -rliE 'crafting_remaining|crafting_remainder|remaining_item'
   ports/_shared/sdk/0a875da/api-source/` finds **no** SDK hook for a crafting remainder, so that
   behaviour cannot be carried either.
6. **The crafting recipes are 1.21.1 shapes.** Each uses `{"item": …}` ingredient objects and
   nested `[[ … ]]` alternative arrays; `check_261_dialect.py` rejects `{"item": …}` in vanilla
   crafting (slice 14 had to flatten seven such recipes), and nested alternatives are not a 26.3
   vanilla crafting shape.

### The recipes as read (source: `evilcraft-1.21.1-neoforge-1.2.100.jar`, read-only `unzip -p`)

`data/evilcraft/recipe/blood_infuser/core/` — all `"type": "evilcraft:blood_infuser"`, input fluid
`evilcraft:blood`, `xp` recorded but not awarded (slice 2 deviation 1):

| file | input | blood | output | duration | tier |
|---|---|---:|---|---:|---:|
| `bowl_of_promises_tier0.json` | `bowl_of_promises_dusted` | 5000 | `bowl_of_promises_tier0` | 1000 | 0 |
| `bowl_of_promises_tier1.json` | `bowl_of_promises_dusted` | 5000 | `bowl_of_promises_tier1` | 1000 | 1 |
| `bowl_of_promises_tier2.json` | `bowl_of_promises_dusted` | 5000 | `bowl_of_promises_tier2` | 1000 | 2 |
| `bowl_of_promises_tier3.json` | `bowl_of_promises_dusted` | 5000 | `bowl_of_promises_tier3` | 1000 | 3 |
| `promise_acceptor_iron.json` | `minecraft:iron_block` | 10000 | `promise_acceptor_iron` | 500 | 0 |
| `promise_acceptor_gold.json` | `minecraft:gold_block` | 40000 | `promise_acceptor_gold` | 2000 | 1 |
| `promise_acceptor_diamond.json` | `minecraft:diamond_block` | 160000 | `promise_acceptor_diamond` | 5000 | 2 |

`data/evilcraft/recipe/crafting/` (all 26.3-incompatible shapes, see evidence 6):
`bowl_of_promises_empty` (3× `dark_power_gem`, shaped `G G`/` G `); `bowl_of_promises_dusted`
(bowl_empty + 2× `dark_gem_crushed`); `promise_tier_1` (bowls tier0–3 + iron acceptor +
`minecraft:spider_eye`); `promise_tier_2` (bowls tier1–3 + gold acceptor + `c:ender_pearls`);
`promise_tier_3` (bowls tier2–3 + diamond acceptor + `minecraft:ender_eye`); `promise_speed_0`
(bowls tier1–3 + iron acceptor + `c:storage_blocks/redstone`); `promise_efficiency_0` (bowls
tier1–3 + iron acceptor + `c:storage_blocks/lapis`).

### Coverage rows this result closes

| Family (jar) | Status | Proof |
|---|---|---|
| `promise_acceptor_{iron,gold,diamond}` items | blocked(no-placeable-acceptor-surface) | item-only Java class, no block/blockstate/use/tick; evidence 1–2 |
| `bowl_of_promises_*` crafting chain | blocked(inert-worldgen-dark-gem-root) | evidence 3, 6 (`dark_power_gem`/`dark_gem_crushed` root in inert `dark_ore`) |
| `bowl_of_promises_tier*` infuser recipes | blocked(inert-worldgen-dark-gem-root) | evidence 3 (4 data tables, input bowl is unobtainable in survival at this pin) |
| `promise_{speed,efficiency}_0` and tier-1..3 promise crafting | blocked(inert-worldgen-dark-gem-root) | evidence 3, 6 |
| `broom_part_rod_undead` / broom family | not ported | no broom family (unchanged) |

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change — the gate stopped the slice before implementation)

## Next slice

**Family:** the remaining vanilla-keyed Blood Infuser recipes the port has not carried — from
slice 2's coverage row "`31 of the jar's 40 infuser recipes | not ported | their input or output is
an evilcraft item this package does not carry`". Audit `data/evilcraft/recipe/blood_infuser/{base,convenience}/`
(40 files, 12 carried) and carry the next file whose input and output are both vanilla ids or ids
this package already registers — `runtime::every_carried_recipe_names_items_this_package_or_the_game_has`
is the gate, exactly as it was for `base/blook.json` and the two undead files. The bowl/acceptor
`core/` files are **not** candidates (blocked above).
**Why it fits:** `data`/`logic` inside tier `deep`; the Blood Infuser is already carried, so this is
one more data file plus its `CARRIED` declaration and item ids — no new machine, block, entity,
renderer or worldgen.
**In-game assertion:** `/evilcraft infuser <pos>` must read `recipes 12/12+N` (the count rises by the
number carried, as 10/10 → 12/12 did in slice 15); `/evilcraft load <pos> 1 <input-id>` and
`/evilcraft blood <pos> <amount>` then N ticks must make the readout show `out <output-id>@<count>`
and a tank drop of exactly the jar's `input_fluid.amount`, over the jar's `duration`, at the jar's
`duration`'s declared `tier`; a tier below the declared one (tier 0 where the file says ≥1) must
leave the input untouched and spend nothing, as AO's undead-planks window did; `SELFTEST=<name>`
inverts one output equality and ends `EXIT:1`.
**Stop condition:** if no remaining file names only registered ids, report `blocked(<symbol>)`
rather than inventing an item or reviving inert worldgen.

## Slice 16 (0.2.16) — the remaining vanilla-keyed Blood Infuser recipe

Pin `0a875da91dbb0fdcb7ba8c42c11341aa229af51a` + mixins `e59da909…`, game 26.3, launcher 0.2.92.
Compile steps through `build-slot.sh run --job W1-evilcraft --port ports/evilcraft` forwarded to
**AdLf-PC** (`build-slot: forwarding … to the remote runner`); the launcher build and the e2e legs
stayed local. `CARGO_INCREMENTAL=0`, no `--target-dir`, no `BUILD_LOCAL=1`, no raised slots.
Licence **CC BY 4.0** for code and images (MIT also declared), rank 0. **Update to 0.2.16**: the
entry on `main` is ours, so the PR is `Update evilcraft 0.2.16` (0.2.15 staged on #1862); the
registry entry, the PR and the ledger are the orchestrator's.

### Candidate audit (the 40 jar files, parsed from `input_item`/`output_item`)

The gap line is slice 2's coverage row, quoted verbatim in the preceding `## Next slice`:
*"31 of the jar's 40 infuser recipes | not ported | their input or output is an evilcraft item
this package does not carry"*. All 40 `data/evilcraft/recipe/blood_infuser/` files were dumped and
each file's input and output id classified against `runtime::CARRIED_ITEMS` + `minecraft:`:

- **12 already carried** (9 `convenience/`, `base/blook`, the two undead `base/`).
- **7 `core/` files** are excluded by the slice-16 promises gate (`blocked(...)`: no placeable
  acceptor surface, inert dark-ore root, tank over-capacity) — not candidates.
- **20 of the remaining 21 `base/`+`convenience/` files fail**: 17 name an un-carried evilcraft
  id (`blood_orb_empty`, `dark_gem`, `potentia_sphere`, `ender_tear`, `dull_dust`,
  `flesh_humanoid`, …); `evilcraft_blood_waxed_coal.json` uses the `minecraft:coals` **tag** and an
  un-carried output; `minecraft_leather.json` is both ids vanilla but is the **upstream defect**
  of slice 2 (rotten flesh at tier 1 always loses to the carried tier-2 spider-eye file, so it is
  unreachable dead data — `a_rotten_flesh_makes_eight_spider_eyes`); `minecraft_wither_skeleton_skull.json`
  is both ids vanilla but asks **25,000 mB** of the 10,000 mB tank (the other slice-2 defect,
  refused by `every_carried_recipe_fits_its_tank_and_names_a_tier`).
- **The one qualifying file** is `convenience/minecraft_fermented_spider_eye.json`:
  `minecraft:spider_eye` → `minecraft:fermented_spider_eye@1`, **1,500 mB**, **500 ticks**, **tier 2**.
  Both ids are vanilla, the cost fits the tank, the tier is in `0..=3`, and no other carried recipe
  uses spider_eye as an *input*, so there is no highest-tier conflict. It is the **cheapest honest**
  file: one data file + one `CARRIED` entry + one rule test + one in-game phase.

**Tier:** `deep` still governs the port; this slice is `data`/`logic` inside it — one data file,
its declaration and the ids it names. No block, block entity, item, entity, renderer, hook or
worldgen. The file is carried byte for byte at
`data/evilcraft/recipe/blood_infuser/minecraft_fermented_spider_eye.json` (the other convenience
files were flattened the same way); the 26.3 dialect checker reads it `ok`.

### TDD: the red proof, before the carry

`sdk-test-red-slice16.log` (the count test renamed to thirteen and the new rule written, with no
data file and no `CARRIED` entry yet):

```
test result: FAILED. 90 passed; 2 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s

---- runtime::tests::a_spider_eye_becomes_a_fermented_spider_eye_at_tier_two stdout ----
thread 'runtime::tests::a_spider_eye_becomes_a_fermented_spider_eye_at_tier_two' (972817) panicked at src/runtime.rs:1627:14:
a spider eye is infused at tier 2

---- runtime::tests::the_infuser_carries_thirteen_recipes stdout ----
thread 'runtime::tests::the_infuser_carries_thirteen_recipes' (972844) panicked at src/runtime.rs:1610:9:
assertion `left == right` failed
  left: 12
 right: 13

error: test failed, to rerun pass `--lib`
```

Green: `sdk-test.log` — **92 passed, 0 failed** (regenerated after the final build); `sdk-clippy.log`
— `cargo fmt --check` clean, `cargo clippy --all-targets -- -D warnings` 0 warnings.

### The ladder (all in `build-slot.sh` leases, forwarded to AdLf-PC)

| Step | Command | Result | Log |
|---|---|---|---|
| tests (red) | `cargo test` (file not carried) | **FAILED 2/92** | `sdk-test-red-slice16.log` |
| tests (green) | `cargo test` | **92 passed, 0 failed** | `sdk-test.log` |
| fmt / clippy | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | clean, 0 warnings | `sdk-clippy.log` |
| project check | `cargo horizon-mod check` | `Made for 0a875da`, 629 API uses, 23 hooks, `EXIT:0` | `sdk-project-check.log` |
| package ×2 | `rm -f Cargo.lock && cargo horizon-mod build`, twice | **269,898 B** `d3dd3c59…0546`, **`CMP-IDENTICAL`**, 212 entries, no `Cargo.lock` | `sdk-build-a/b/cmp-0.2.16.log` |
| package check | `cargo horizon-mod check evilcraft.hmod` | `native-mod, format native-1/0a875da…/e59da909…, for 26.3`, same sha, `CHECK_EXIT:0` | `sdk-check-fits-0.2.16.log` |
| fits, the pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, `FIT_PIN_EXIT:0` | `sdk-check-fits-0.2.16.log` |
| fits, another build | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, `FIT_OTHER_EXIT:0` | `sdk-check-fits-0.2.16.log` |
| SDK gate | `python3 ports/tools/verify-sdk-package.py evilcraft` | **1/1** — 92 tests, 0 warnings, runtime byte-identical, **package matches the tree**, R9 clean, check + fits, Skills gate PASS | `sdk-gate-0.2.16.log` |
| dialect gate | `python3 ports/tools/check_261_dialect.py evilcraft.hmod` | 37 recipe/loot files; the new recipe `ok`; unchanged slice-1 `"rolls": 1.0` | job report |
| artifact record | `sdk-artifact-0.2.16.txt` | bytes/sha/entries/manifest, check and fits lines | `sdk-artifact-0.2.16.txt` |
| launcher game | `ports/tools/launcher-game.sh build evilcraft` | `native-0a875da-ded928b49a05`, `Compiling evilcraft (1 of 1)`; export `src/`, `data/`, `assets/` and manifest byte-identical to the port | `launcher-build-0.2.16.log`, `sdk-export-check-0.2.16.log` |

`LICENSE-NOTICE.md` credits all thirteen recipes (and `tools/stamp_license.py` was re-run) **before**
the final build, so the gate's "package matches the tree" is green; `sdk-test.log` was regenerated
as the last remote step, after the builds had pulled evidence back.

### The in-game leg (`ports/_shared/evidence/evilcraft-e2e/`)

| Leg | Command | Verdict | Log |
|---|---|---|---|
| default | `tools/e2e.sh` (`OLD=1`, `LEGACY=1`, `OLD14=1`, `OLD15=1`) | **`PASS` + `EXIT:0`** — every earlier phase plus the 0.2.14 (10/10) and 0.2.15 (12/12) readouts and AP | `e2e-launcher-0.2.16.log` |
| control (no package) | `CONTROL=1 GAME=$CONTROL_GAME` | **`FAIL` + `EXIT:1`** — the chest item does not register | `e2e-launcher-control-0.2.16.log` |
| selftest (this slice) | `SELFTEST=fermented` | **`FAIL` + `EXIT:1`** at AP — *SELFTEST flipped: the spider eye became minecraft:fermented_spider_eye, as it should* | `e2e-launcher-selftest-fermented-0.2.16.log` |
| flakes (kept) | default attempts 1 and 2 | `EXIT:1` at AM's face placement (an entity in the target cell) and N's survival break | `e2e-launcher-0.2.16-attempt{1,2}.log` |

`python3 ports/tools/check-e2e-logs.py evilcraft-e2e --strict` → `logs=42 ok=42 missing-exit=0
bad-exit=0` (exit 0): all 37 earlier legs stay green and the three 0.2.16 verdict legs plus the two
kept flakes end in `EXIT:<n>`.

Transcript of the new phase (verbatim from `e2e-launcher-0.2.16.log`):

```
== AP: a spider eye is infused for 1,500 mB over 500 ticks at tier 2 ==
  Blood Infuser [206, 101, 0]: tank 10000/10000 mB, tier 0, cont empty@0, in minecraft:spider_eye@1, out empty@0, progress 0, recipes 13/13 t=10443
  560 ticks at tier 0: the spider eye is untouched, no product, 10000 mB left
  Blood Infuser [206, 101, 0]: tank 10000/10000 mB, tier 2, cont empty@0, in minecraft:spider_eye@1, out empty@0, progress 25, recipes 13/13 t=10475
  Blood Infuser [206, 101, 0]: tank 8500/10000 mB, tier 2, cont empty@0, in empty@0, out minecraft:fermented_spider_eye@1, progress 0, recipes 13/13 t=11043
  tier 2: spider_eye -> fermented_spider_eye@1 for 1,500 mB in 500 ticks, tank 8500
  took 1 x minecraft:fermented_spider_eye out of the result slot into inventory slot 13
```

**Fail-capable four ways.** (1) `SELFTEST=fermented` inverts AP's own output equality and exits 1
(log above). (2) The tier-0 window is the differential on the same machine, tank and input: 560
ticks consume and spend nothing without a promise, while the same input yields one fermented eye
for 1,500 mB at tier 2 (the file's declared tier). (3) The 0.2.15 leg reads 12/12 on the same rig
where H and AP read 13/13 (and the 0.2.14 leg reads 10/10). (4) The whole-package control has no
infuser to place. The tank assertion is exact — 10,000 → 8,500, exactly the file's
`input_fluid.amount`, not a bound.

Harness stabilization: the AM phase now clears non-player entities within eight blocks before each
`ctl place` (the End spawns endermen into the arena as ticks pass; one in the target cell makes
`ctl place` answer *"the block did not change (blocked by an entity)"*, the slice-14 AM flake).
This changes no assertion — only the setup of a phase already in the suite.

### Coverage row this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `convenience/minecraft_fermented_spider_eye.json` | **tested** | AP: 13/13 readout; spider eye inert at tier 0 over 560 ticks, one `minecraft:fermented_spider_eye@1` for exactly 1,500 mB in 500 ticks at tier 2, input consumed, product taken |
| the carried-id gate for the new file | **tested** | `every_carried_recipe_names_items_this_package_or_the_game_has` (both ids vanilla), `every_carried_recipe_fits_its_tank_and_names_a_tier` (1,500 ≤ 10,000, tier 2) |
| `minecraft_leather.json`, `minecraft_wither_skeleton_skull.json` (the two vanilla-keyed but defective files) | not ported | upstream defects of slice 2: shadowed by the tier-2 spider-eye file / 25,000 mB > 10,000 mB tank; carrying them would be dead data |
| the other 18 un-carried `base`/`convenience` files | not ported | their input or output is an evilcraft item this package does not carry |

### Changelog for the record (0.2.16, verbatim)

> 0.2.16 — the final vanilla-keyed Blood Infuser recipe from the 1.2.100 jar is carried byte for
> byte: a Spider Eye becomes one Fermented Spider Eye for exactly 1,500 mB in 500 ticks at tier 2.
> The infuser now reads 13/13 recipe files where 0.2.15 read 12/12 (0.2.14: 10/10). 92 tests, two
> identical builds, the in-game leg green with a new fail-capable phase AP, a tier-0 differential,
> a package-less control and a `SELFTEST=fermented` that ends `EXIT:1`.

### Skills

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**Family:** the remaining un-carried infuser files all name an evilcraft item this package does
not register (`blood_orb_empty`, `dark_gem`, `potentia_sphere`, `ender_tear`, `dull_dust`,
`flesh_humanoid`, …), and the two that are vanilla-keyed are the recorded upstream defects
(shadowed `minecraft_leather.json`, over-capacity `minecraft_wither_skeleton_skull.json`). The
`core/` bowl/acceptor files remain `blocked(no-placeable-acceptor-surface)` /
`blocked(inert-worldgen-dark-gem-root)` from slice 16. **There is no remaining file that passes
`every_carried_recipe_names_items_this_package_or_the_game_has`.** The next *implementable* family
is therefore outside the infuser recipe list: the port's own documented gaps — e.g. the
`spirit_furnace`/`spirit_reanimator` machines or the environmental accumulator — but each of those
needs a new machine/block entity and a parent surface this package does not carry, so the gate says
to **stop** rather than invent an item or revive inert worldgen. The correct next action is a
different port from `port_queue.py`, not another evilcraft slice at this pin; if a future slice
carries those parent items, re-audit the 18 files with the same gate first.

## Slice 18 (0.2.18) — recut to 7ec3f5b + three template-output infuser recipes (2026-12-15)

**Gate (first, logged in `ports/_shared/evidence/evilcraft-topup/gate-0.2.18.log`).** The tail
`## Next slice` above is quoted there verbatim. Re-gate at the campaign pin found its premise
stale in one place: slice 17 (0.2.17, in tree at the retired pin `11cd443`, delivered sha
`c9689f1d…`, 274,365 B) had already relaxed the carried-id gate — an output item may be
*registered by this package* (a `horizon/item/<id>.json` template file), not only already
carried. Auditing all 36 jar `blood_infuser/` files against that gate leaves three files whose
vanilla input, tank-fitting cost and registrable output pass, and they are this slice:

| File (jar bytes, unedited) | Input | Output (registered here) | Blood | Ticks | Tier |
|---|---|---|---:|---:|---:|
| `base/bloody_cobblestone.json` | `minecraft:mossy_cobblestone` | `evilcraft:bloody_cobblestone` (block, cobblestone template) | 500 | 250 | (none → 0) |
| `base/corrupted_tear.json` | `minecraft:ghast_tear` | `evilcraft:corrupted_tear` (ghast-tear template) | 10,000 | 500 | 3 |
| `core/promise_acceptor_iron.json` | `minecraft:iron_block` | `evilcraft:promise_acceptor_iron` (iron-ingot template) | 10,000 | 500 | 0 |

**Per-part verdicts for the rest of the scoped family.** `minecraft_leather.json`:
`blocked(shadowed-upstream-defect)` (slice 2). `minecraft_wither_skeleton_skull.json`:
`blocked(25000mB>10000mB-tank)`. `promise_acceptor_{gold,diamond}`:
`blocked(40000/160000mB>10000mB-tank)`. `bowl_of_promises_tier*`: `blocked(bowl-of-promises-dusted-unregistered)`
(its crafting root, `dark_gem_crushed`/`dark_power_gem`, is the inert dark-ore worldgen).
`blood_orb_filled`, `dark_blood_brick`, `dark_power_gem{,_block}`, `garmonbozia`
(50,000 mB), `minecraft_ender_pearl`, `minecraft_ghast_tear`, `minecraft_leather_from_humanoid`,
`minecraft_redstone`: `blocked(uncarried-evilcraft-input:<id>)` per file.
`spirit_furnace`/`spirit_reanimator`/environmental accumulator:
`blocked(no-spirit-parent-surface)` — a new machine family whose spirit inputs this package does
not register; not invented here. Dark-ore worldgen: `register_feature_type` is present in the
`7ec3f5b` surface, so the old `blocked(configured-feature-not-registered)` symbol no longer
holds at this pin; the family (dark block/ore/gem items, drops, placed features) is its own
slice, proposed below.

**Recut.** The manifest named the retired `11cd443`; `repin-port.sh evilcraft --bump patch
--apply` moved it to `7ec3f5b46c…` + `e59da909…` and version `0.2.17 → 0.2.18` (unused on
registry `main`, whose head is 0.2.16, ours — the Update route; `licence-gate` and
`dispatch-gate` both exit 0, CC BY 4.0 rank 0). No pin-breakage fix was needed: the hosted
ladder at the new pin is green as carried (below).

**TDD.** Red first (`sdk-test-red-0.2.18.log`): `94 passed; 4 failed` — the three new rules
plus the count test (`left: 16, right: 19`). Green: **98 passed, 0 failed**
(`sdk-test-green-0.2.18.log`); `cargo fmt --check` clean (one pre-existing reformat taken with
it); clippy clean hosted. Baseline from the notes (92 tests at 0.2.16, slice 17's waxed/potash
tests after it) intact — no test removed, the count test renamed 16 → 19.

**Package.** `cargo horizon-mod build` ×2 byte-identical (`CMP-IDENTICAL`), deployed to the
port root: **0.2.18, 277,682 B, sha256 `c1810c89bc6a8bfbf40adc08a35b17ddcfb0e621696744ee4230ce49678ed81b`**;
`check` exit 0 (`7ec3f5b46c…/e59da909…`, `for 26.3`), `fits --build 7ec3f5b…` → `made for`;
dialect checker: 44 recipe/loot files, the three new files `ok`, the one standing slice-1
`"rolls": 1.0` offender unchanged.

**Hosted leg.** Tier G via `ports/tools/gh-slice.sh` on `AdLf0208/evilcraft`
(`test/github-actions-evilcraft`); `ROUTE_DECISION backend=github kind=full` (GH core 86%,
Circle ledger 29631/30000). Attempts: run `49665255585` — ladder green, e2e failed at phase A
(`$PORT` layout: the harness needed the literal `CLONE=/home/…` + `PORT=$CLONE/ports/<mod>`
form the gh-slice adaptation rewrites; fixed in the harness, plus the vendored dialect prover
and previous-package legs gated on their exports existing). Run `49666351643` — ladder green,
e2e failed at E2 (the legacy-stack phase needs the 0.2.9 save; now gated on `LEGACY=1` like
the leg that writes it). Run `49667901815` — phases through AS's infusion green, AS's place
step failed (`ctl place` needs the taken block in the hotbar, not the main inventory). Run
`49676585429` — place targeting failed in an unloaded chunk east of the arena. Run
`49679092359` — AS green; AT failed on a stale `$TANK` captured before the refill readout.
Run `49681748267` — AR/AS/AT all green in game; Q failed (bow-killed zombie read 0 mB: the
206.5,10.5 corner cell is 1.5 blocks from the floor edge, and on the hosted tick rate the
knockbacked zombie died in the void credited to nobody; the summon moved to the arena
centre, assertion unchanged). Run `49685915867` — Q green at the centre cell; R failed (the
skeleton-owned arrow flew the line the wandering zombie had just left; R now re-pins and
re-fires, assertion unchanged). Run **`49688691446` — success**: ladder fmt/unit/clippy/
native-build all `EXIT:0` (unit `98 passed; 0 failed`), e2e default `PASS` + `EXIT:0` with
AR `ghast_tear -> corrupted_tear@1, tank 0`, AS `mossy_cobblestone -> bloody_cobblestone@1,
tank 9500` + `placed at 204,101,0: name 'evilcraft:bloody_cobblestone'`, AT
`iron_block -> promise_acceptor_iron@1, tank 0`, all reading `recipes 19/19`; inverted
SELFTEST leg `FAIL: the pickaxe was not repaired in 52 ticks (damage 218)` + `EXIT:1`. No
`e2e-shots` artifact was exported (the harness captured no frames), so the visual form is
text-transcript only — no visual claim is made. Logs mirrored at
`ports/_shared/evidence/github-actions-probes/evilcraft/run-49688691446/` and filed under
`ports/_shared/evidence/evilcraft/repin-7ec3f5b/`; `check-e2e-logs.py --strict` 44/44 and
`check-slice.py --strict` green on the final bytes.

**Harness changes (no assertion weakened).** `tools/e2e.sh`: literal CLONE/PORT lines (the
hosted-layout adaptation form proven ports use); `REGFILTER_SELFTEST` accepted as the
`SELFTEST` spelling (the template's inverted-leg trigger); previous-package legs
(0.2.3/0.2.9/0.2.14/0.2.15) and phase E2 run only when their export sits beside `GAME`
(hosted exports carry current+control only); phases AR/AS/AT added for this slice with
`SELFTEST=corrupted|bloody|acceptor` inversions and in-scenario differentials (tier 0 for AR,
plain cobblestone for AS). `tools/check_261_dialect.py` vendored byte-identical from
`ports/tools/` so the hosted root can run phase AN.

### Coverage rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `base/bloody_cobblestone.json` | **tested** | AS: mossy → `bloody_cobblestone@1` for 500 mB/250 ticks at tier 0, input consumed, placed block reads back; plain cobblestone differential untouched |
| `base/corrupted_tear.json` | **tested** | AR: tier-0 window untouched over 560 ticks, then `corrupted_tear@1` for exactly 10,000 mB/500 ticks at tier 3 |
| `core/promise_acceptor_iron.json` | **tested** | AT: iron block → `promise_acceptor_iron@1` for exactly 10,000 mB/500 ticks at tier 0 |
| `promise_acceptor_*` items (slice-16 row) | partially lifted | iron carried as an infuser output item; the slice-16 `blocked(no-placeable-acceptor-surface)` stands for placing an acceptor block (none exists upstream) and for gold/diamond (tank) |
| the other 14 un-carried infuser files | blocked (per-file symbols above) | re-audit at this pin, jar dump in the gate log |
| recipe count | **19/19** | phases H/AO read `recipes 19/19` |

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Slice 19 (0.2.19) — dark-ore worldgen: the feature generates, the ore drops Dark Gems (2026-12-16)

**Gate (first, logged in `ports/_shared/evidence/evilcraft-darkore/gate-0.2.19.log`).** The
preceding `## Next slice` is quoted there verbatim. Licence CC BY 4.0 rank 0 (`licence-gate`
exit 0); `dispatch-gate` exit 0 (ours on main → Update; PR #2452 open carrying 0.2.18, main
head 0.2.16, so **0.2.19** is the unused bump). Manifest re-measured 0.2.18/`7ec3f5b`/
`c1810c89…` 277,682 B, as expected.

**Jar census.** `worldgen/configured_feature/ore_dark.json`: type `minecraft:ore` (vanilla),
size 4, targets `stone_ore_replaceables`→`dark_ore` and `deepslate_ore_replaceables`→
`dark_ore_deepslate`, states carrying `glowing:false`. Placed `ore_dark` (count 12, uniform
above_bottom 0..absolute 66) and `ore_dark_lower` (count 6, trapezoid ±32). Biome entry is
NeoForge's `add_feature_dark_ore.json` (`neoforge:add_features`, `#minecraft:is_overworld`,
step `underground_ores`). Loot: silk touch → the ore block; otherwise 4–5 `dark_gem`
(uniform + Fortune `uniform_bonus_count`); a second Fortune-only pool drops
`dark_gem_crushed`.

**Pin surface (the re-measure).** No custom `FeatureType` is needed: the pin's content docs
(`docs/modding/src/how-to/content-mods.md` §1039–1046) carry a mod's own configured features
(`data/<ns>/worldgen/feature/`, 26.3's folder — the 1.21.1 `configured_feature/` folder is
*not* admitted, the actuallyadditions slice-4 lesson) and placed features, and
`neoforge:add_features` appends its features to a generation step of every named biome. The
precedent carried end-to-end (actuallyadditions black-quartz ore) was mirrored shape for
shape, including its in-game rig.

**What landed.** `worldgen/feature/ore_dark.json` (26.3 top-level fields; bare-string states
— see deviation), both placed features byte-for-byte, the biome modifier byte-for-byte, both
ore blocks (`glowing` boolean state property declared, jar blockstate/model/texture assets
carried), `dark_gem`/`dark_gem_crushed` items (template registrations + jar models/textures,
flat-parent renamed as slice 14's Sapling), both loot tables converted to 26.3 shapes
(`can_silk_touch` alternative; Fortune pool as a `conditions` list of `match_tool`
enchantment predicates), `evilcraft:dark_ores` and `c:ores/dark_gem` tags, pickaxe-mineable
membership, lang entries, `CARRIED_ITEMS` +4. Dialect checker: the two new loot tables are
flagged only for the `can_silk_touch` string form actuallyadditions/deeperdarker ship at this
pin (game-proven), beside the standing slice-1 `rolls: 1.0`.

**Deviation.** Generated ore carries the `glowing` property's default (`false`): the 26.3
configured-feature state is a bare block id (the 1.21.1 `{"Name","Properties"}` object is
refused — `missing block identifier`, run 49698032990's log), and the jar's own blockstate
maps every variant to one model, so nothing observable changes.

**TDD.** Red: `the_dark_ore_family_is_carried` FAILED (sdk-test-red-0.2.19.log). Green:
**99 passed** hosted. Package ×2 byte-identical: **0.2.19, 287,105 B, sha256
`6b2c8183e4a7f0a2a14a1ce4037526d2af8b2a8bf657332c7d50c20a4bf9db31`**; check/fits exit 0.

**Hosted leg.** `ROUTE_DECISION backend=circle kind=full` (spend-Circle-first, 28315/30000);
Circle dispatch answered HTTP 401 (recorded), so the GH push leg on the same branch/bytes
carried acceptance. Run `49698032990` failed at launch (the loot `condition` array — fixed
to a `conditions` list, and the feature-state object above). Run `49699171516` launched and
passed everything except AU generation: `/place feature` into a stone box built in the End
arena generated 0 ore (the feature declines an origin above the column's ocean-floor
height — the actuallyadditions rig note), so AU moved to its proven overworld-underground
rig. Run **`49704024746` — success**: ladder fmt/unit/clippy/native-build `EXIT:0` (unit
`99 passed`), e2e `PASS` + `EXIT:0`, inverted SELFTEST `FAIL: the pickaxe was not repaired
in 53 ticks (damage 217)` + `EXIT:1`. AU exact lines: `find-block generated dark ore:
{"block":"evilcraft:dark_ore","count":14,…}` (14 in radius 16 exceeds one size-4 vein —
the biome modifier's generation in freshly generated chunks fired as well as the explicit
placement), `block(8,40,-177) = evilcraft:dark_ore`, `break (generated dark ore):
{"drops":{"evilcraft:dark_gem":4},…}`, deepslate `count 16` + cell reads
`evilcraft:dark_ore_deepslate`, Fortune `{"drops":{"evilcraft:dark_gem":8,
"evilcraft:dark_gem_crushed":4}}`, silk `{"drops":{"evilcraft:dark_ore":1}}`, stone
differential cobblestone/no gems. No screenshot artifact exported (text only).

### Coverage rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `ore_dark` configured + both placed features + biome modifier | **tested** | AU: generation in fresh overworld chunks (stone + deepslate targets), cell readbacks |
| `dark_ore` / `dark_ore_deepslate` blocks + loot | **tested** | AU: generated ore mined → 4 Dark Gems (jar uniform 4..5); Fortune → crushed pool; silk → the ore block |
| `dark_gem` / `dark_gem_crushed` items | **tested** | AU drop records above |
| `dark_block`, `dark_power_gem{,_block}`, bowl/promise crafting chain | not ported | next slice (root now carried) |
| `ore_infested_*`, `tree_undead`, `evil_dungeon_default`, dark temple structure | not ported | outside this slice's scope |

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**Family:** the dark-gem consumption chain the ore root unlocks — `dark_power_gem` (infuser:
`dark_gem` → `dark_power_gem`, 250 mB/200 t) and the `bowl_of_promises_*` crafting/infusion
chain. **Gap line:** slice 16's `blocked(inert-worldgen-dark-gem-root)` rows (now lifted for
`dark_gem`/`dark_gem_crushed`; `dark_block` for the 9-gem block recipe is the remaining root).
**Why it fits:** `data`/`logic` inside tier `deep`; the infuser and the gem items are carried.
**In-game assertion:** `/evilcraft infuser <pos>` reads `recipes 20/20` after the
`dark_power_gem` file; load `dark_gem`, run 200 ticks at tier 0, readout shows
`out evilcraft:dark_power_gem@1` with tank −250 mB; `SELFTEST=powergem` inverts that output
equality (`EXIT:1`). Stop and report the precise symbol for any bowl file whose crafting
shape still has no 26.3 form.

## Slice 20 (0.2.20) — the dark-gem chain's root: the Dark Power Gem infusion (2026-12-16)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.20** on top of the published 0.2.19 (an Update of our own entry; the registry
entry, the PR and the ledger are the orchestrator's).

### Gate (first, logged in `ports/_shared/evidence/evilcraft-topup/gate-0.2.20.log`)

The tail `## Next slice` (quoted verbatim in the gate log) proposes the dark-gem consumption
chain. Re-gated at this pin, per part:

- `base/dark_power_gem.json` (dark_gem -> dark_power_gem, **250 mB / 200 ticks**, no `tier`):
  **expressible** and carried here. Input `evilcraft:dark_gem` is carried (0.2.19), the output
  registers as an item template, 250 mB fits the 10,000 mB tank, and no tier means a
  promise-less machine runs it.
- `base/dark_power_gem_block.json`: `blocked(uncarried-evilcraft-input:dark_block)` — needs
  the dark_block block family (block, loot, assets, the 9-gem crafting pair) first.
- `core/bowl_of_promises_tier0..3.json`: `blocked(uncarried-evilcraft-input:bowl_of_promises_dusted)`
  — the bowl chain (6 bowl items, 2 crafting files) is the next slice; this one registers its
  root, `dark_power_gem`.
- `dark_block` / `dark_power_gem_block` blocks: `blocked(uncarried-evilcraft-input:<block>)` per
  block; their own slice.

**Recut verdict: none.** The manifest already names `7ec3f5b` (version 0.2.19, package
287,105 B sha256 `6b2c8183…`), so `repin-port.sh` was not run and the gate made no version
bump; the bump to 0.2.20 belongs to the landed product below. Merge state at the gate: #2452
(0.2.18) and #2480 (0.2.19) merged, **no open evilcraft PR**, main head 0.2.19 (ours, sha
`6b2c8183…`) => 0.2.20 is the next unused Update. Licence `CC-BY-4.0` rank 0
(`licence-gate` exit 0), `dispatch-gate` exit 0 (OURS on main -> Update).

### What is in it

| Half | What | Source |
|---|---|---|
| Item | `evilcraft:dark_power_gem` — an item template (`minecraft:emerald`, as dark_gem), the jar's own item model and texture, a 26.3 item definition, the lang key | `ItemDarkPowerGemConfig`, the jar's assets |
| Recipe | `evilcraft:blood_infuser` `base/dark_power_gem.json`, the jar's bytes unedited: a Dark Gem and 250 mB become one Dark Power Gem in 200 ticks, no tier | `RecipeSerializerBloodInfuser` |
| Registration | `CARRIED_ITEMS` gains the id (the carried-id gate), `DARK_POWER_GEM` names it, `infuser::CARRIED` carries the file, the count test (renamed `the_infuser_carries_twenty_recipes`) reads 20 | |

### TDD: the red proof (hosted, run 49783638601)

The rule's test was written first (`a_dark_gem_becomes_a_dark_power_gem_for_two_hundred_and_fifty_mb`),
with no recipe carried yet; the hosted ladder ran it and failed on it alone:

```
test result: FAILED. 99 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s
---- runtime::tests::a_dark_gem_becomes_a_dark_power_gem_for_two_hundred_and_fifty_mb stdout ----
thread '…' panicked at src/runtime.rs:2236:67:
a dark gem is infused
```

The 99 are the slice-19 baseline, intact. Its e2e job was still green (the old harness on the
old bytes), which is the baseline the green run's AV extends.

### The ladder (hosted, run 49793803065, branch `test/github-actions-evilcraft` @ `4ae6dad`)

| Step | Result | Log |
|---|---|---|
| `cargo fmt --check` | `EXIT:0` | `fmt.log` |
| `cargo test` | **100 passed, 0 failed**, `EXIT:0` | `unit.log` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` | `clippy.log` |
| native build (the game from this package) | `native-7ec3f5b-0e94128e996b built and selected`, `EXIT:0` | `native-build.log` |
| package ×2 | `cargo horizon-mod build` twice, `CMP-IDENTICAL`, **289,022 B** sha256 `96396bf3…`, 255 entries, no Cargo.lock | this section |
| package check | `evilcraft 0.2.20 (native-mod, format native-1/7ec3f5b…/e59da909…, for 26.3)` 289,022 B sha256 `96396bf3…`, `EXIT:0` | `sdk-check-fits-0.2.20.txt` |
| fits | `7ec3f5b  made for`, `EXIT:0` | `sdk-check-fits-0.2.20.txt` |
| SDK gate | `verify-sdk-package.py evilcraft` -> **1/1 package(s) verified** | job report |
| dialect gate | `check_261_dialect.py evilcraft.hmod` -> the new recipe file `ok`; the five standing offenders are slice-1's `"rolls": 1.0` and slice-19's dark-ore loot tables (game-proven in AU) | job report |

### The in-game leg (hosted, run 49793803065)

`e2e-human.log`: **`PASS` + `EXIT:0`**; `e2e-selftest.log`: the template's inverted leg
`SELFTEST=1` -> **`FAIL: the pickaxe was not repaired in 51 ticks (damage 218)` + `EXIT:1`**.
The AV transcript, verbatim:

```
== AV: a Dark Gem is infused into a Dark Power Gem for 250 mB in 200 ticks (0.2.20) ==
  Blood Infuser [206, 101, 0]: tank 9750/10000 mB, tier 0, cont evilcraft:blood_extractor@0, in empty@0, out evilcraft:dark_power_gem@1, progress 0, recipes 20/20 t=23884
  tier 0: dark_gem -> dark_power_gem@1 for 250 mB in 200 ticks, tank 9750
  took 1 x evilcraft:dark_power_gem out of the result slot into inventory slot 4
  Blood Infuser [206, 101, 0]: tank 10000/10000 mB, tier 0, cont evilcraft:blood_extractor@0, in minecraft:stick@1, out empty@0, progress 0, recipes 20/20 t=24240
  280 ticks: a stick matches no recipe, it stays and the tank stays 10000 mB
```

**Fail-capable.** (1) The stick is the differential: the same machine, tank and window leave an
item no file names untouched, so an implementation matching by anything but the input would
fail. (2) The harness's `SELFTEST=powergem` branch inverts AV's output equality; the hosted
inverted leg is the template's `SELFTEST=1` (phase C), as in slice 19's record. (3) The
whole-package control is the same Nightly without the package. The readout's `recipes 20/20` is
asserted in AV itself.

### Harness repair in the same run: phase R

The first green attempt (run 49789376283) failed at R, not at this slice: all three
pin-then-fire attempts missed the wandering AI zombie (the arrow was summoned 4 blocks away and
a command round trip is tens of ticks on the hosted tick rate, while the zombie walks ~0.23
blocks a tick toward the player). The arrow is now summoned by
`execute at @e[type=minecraft:zombie,limit=1] run summon minecraft:arrow ~1.5 ~0.5 ~ …`, so it
starts 1.5 blocks behind wherever the zombie stands; the assertion is unchanged (a
skeleton-owned arrow kills it, the extractor stays 0) and run 49793803065 prints
`the skeleton's arrow killed the zombie and the extractor stayed at 0 mB`.

### Deviations this slice adds

1. **The model's parent is rewritten.** The jar's `models/item/dark_power_gem.json` parents
   `cyclopscore:item/flat`, which this package does not carry; the port uses
   `minecraft:item/generated`, the flat item parent the other carried item models use.
2. **The item definition is this port's.** 26.3 reads `assets/<ns>/items/<id>.json`; the jar
   (1.21.1) has only the model, so the definition naming it is written here, as the Blook's
   and the Vengeance Pickaxe's were. (`dark_gem` still has none; not this slice's row.)
3. **No creative-tab row.** `dark_gem`/`dark_gem_crushed` are not in the tab either; the item
   is reached by `/give` and by the infusion, and the tab is a later audit.

### Upstream defects fixed

None new. (The shadowed leather recipe, the 25,000 mB recipe, the missing pickaxe tag,
`copy_tank_data`'s applier and the two slice-10 data-loss fixes are the earlier slices'.)

### Coverage table

| Family (jar) | Status | Proof |
|---|---|---|
| `base/dark_power_gem.json` (dark_gem -> dark_power_gem, 250 mB, 200 ticks, tier 0) | **tested** | AV: `recipes 20/20`, `dark_gem -> dark_power_gem@1`, tank 9750, input consumed; unit `a_dark_gem_becomes_a_dark_power_gem_for_two_hundred_and_fifty_mb` |
| `evilcraft:dark_power_gem` item, model, texture, lang, item definition | **tested** | AV: the readout names it as the product, `take_output` takes one into the inventory |
| a non-input (stick) in the same machine and window | **tested** | AV: untouched, tank unchanged |
| `base/dark_power_gem_block.json` | blocked(uncarried-evilcraft-input:dark_block) | the dark_block family is not carried |
| `core/bowl_of_promises_tier0..3.json` + the bowl crafting chain | blocked(uncarried-evilcraft-input:bowl_of_promises_dusted) | next slice; the root (`dark_power_gem`) is now carried |
| `dark_block` / `dark_power_gem_block` blocks and their crafting pair | blocked(uncarried-evilcraft-input:<block>) | own slice |

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Changelog for the record (0.2.20, verbatim)

> 0.2.20 — the dark-gem chain's root: a Dark Gem infused with 250 mB of blood becomes a Dark
> Power Gem in 200 ticks at tier 0, from the jar's own recipe file unchanged, with the item's
> jar model and texture carried. 100 tests, two identical builds, the hosted leg green with a
> new fail-capable phase AV (its stick differential in the same run) and the inverted SELFTEST
> leg ending EXIT:1; the flaky skeleton-arrow phase R is made deterministic in the same run.

## Next slice

**Family:** the bowl chain the new root opens — `bowl_of_promises_empty` (shaped 3×
`dark_power_gem`) -> `bowl_of_promises_dusted` (empty + 2× `dark_gem_crushed`) -> the four
`core/bowl_of_promises_tier0..3` infusions (5,000 mB / 1,000 ticks, tiers 0..3).
**Gap line:** this slice's `blocked(uncarried-evilcraft-input:bowl_of_promises_dusted)` row.
**Why it fits:** `logic` inside tier `deep`; the infuser, the gem items and now the root are
carried; six items and six recipe files. Gate the two crafting files' 26.3 form first (slice 16
recorded 1.21.1 shapes it rejected).
**In-game assertion:** `/evilcraft infuser <pos>` reads `recipes 24/24`; craft the empty bowl
from three Dark Power Gems, dust it with two Crushed Dark Gems, then infuse it at tier 3 into
`bowl_of_promises_tier3@1` for exactly 5,000 mB over 1,000 ticks; `SELFTEST=bowl` inverts that
output equality (`EXIT:1`). Stop and report the precise symbol if any bowl file still has no
26.3 form.


## Slice 21 (0.2.21) — the bowl chain: the two crafting files and the four tier infusions (2026-12-16)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.21** on top of the published 0.2.20 (an Update of our own entry; the registry
entry, the PR and the ledger are the orchestrator's).

### Gate (first, logged in `ports/_shared/evidence/evilcraft-topup/gate-0.2.21.log`)

The tail `## Next slice` (quoted verbatim in the gate log) proposes the bowl chain. Re-gated at
this pin, per part:

- `crafting/bowl_of_promises_empty.json` (shaped `G G`/` G `, 3× `dark_power_gem`):
  **expressible** once converted to the 26.3 dialect (bare item strings, `result.id`/`count`);
  `dark_power_gem` is carried (0.2.20).
- `crafting/bowl_of_promises_dusted.json` (shapeless, empty bowl + 2× `dark_gem_crushed`):
  **expressible**, same conversion; `dark_gem_crushed` is carried (0.2.19) and the empty bowl
  registers here.
- `core/bowl_of_promises_tier{0,1,2,3}.json` (dusted bowl → tier N bowl, 5,000 mB, 1,000 ticks,
  tier N): **expressible x4**; the input registers here, each output registers as an item
  template, 5,000 mB fits the 10,000 mB tank, and tiers 0..3 are inside the carried range.
- Not in this slice: `promise_tier_{1,2,3}`, `promise_speed_0`, `promise_efficiency_0` crafting
  (`blocked(no-crafting-remainder-hook)`: an active bowl's `getCraftingRemainingItem` returns an
  empty bowl, and the pin has no crafting-remainder hook — slice 16 evidence 5); the active
  bowls' client tint (`not ported`, client colour handler); `bowl_of_promises_tier*` used as
  ingredients beyond the infuser.

**Recut verdict: none.** The manifest already named `7ec3f5b` (0.2.20, package 289,022 B sha256
`96396bf3…`), so `repin-port.sh` was not run. Merge state at the gate: PR #2556 (Update
evilcraft 0.2.20) **merged**, no open evilcraft PR, registry `main` head 0.2.20 (ours, sha
`96396bf3…`) => **0.2.21** is the next unused Update. Licence `CC-BY-4.0` rank 0
(`licence-gate` exit 0), `dispatch-gate` exit 0 (OURS on main -> Update). `precheck-mod.py`
exits 3 with *"already ported - not a new dispatch"*, which is the continuation case, not a
licence block.

### What is in it

| Half | What | Source |
|---|---|---|
| Items | `evilcraft:bowl_of_promises_{empty,dusted,tier0,tier1,tier2,tier3}` — six item templates on `minecraft:bowl`, the jar's own item models (parent rewritten to `minecraft:item/generated`), its four textures (the active pair shared by the four tier bowls, with the overlay's `.mcmeta` animation), six 26.3 item definitions and six lang keys | `ItemBowlOfPromisesConfig`, the jar's assets |
| Crafting x2 | `bowl_of_promises_empty` (3× Dark Power Gem) and `bowl_of_promises_dusted` (empty + 2× Crushed Dark Gem), the jar's ingredients/pattern/counts in the 26.3 dialect | the jar's `recipe/crafting/` files |
| Infusions x4 | `core/bowl_of_promises_tier0..3.json`, the jar's bytes unedited: a dusted bowl and 5,000 mB become the bowl of tier N in 1,000 ticks | `RecipeSerializerBloodInfuser`, `BlockEntityBloodInfuser` |
| Registration | `CARRIED_ITEMS` gains the six ids (the carried-id gate), the constants `BOWL_OF_PROMISES_*`, `infuser::CARRIED` gains the four files, the count test (renamed `the_infuser_carries_twenty_four_recipes`) reads 24 | |

### TDD: the red proof (hosted, CircleCI pipeline 9, workflow `0849bbcc-4e50-4cb9-961b-d330c7b6d766`)

The rule's test was written first (`a_dusted_bowl_becomes_the_bowl_of_its_tier`), with no bowl
recipe carried yet; the hosted ladder ran it and failed on it alone:

```
test result: FAILED. 100 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s
---- runtime::tests::a_dusted_bowl_becomes_the_bowl_of_its_tier stdout ----
thread '…' panicked at src/runtime.rs:2263:18:
a dusted bowl is infused
```

The 100 are the 0.2.20 baseline, intact. Green: **101 passed, 0 failed**.

### The ladder (hosted, GitHub run 49832580575, branch `test/github-actions-evilcraft` @ `dd6d959`)

| Step | Result | Log |
|---|---|---|
| `cargo fmt --check` | `EXIT:0` | `fmt.log` |
| `cargo test` | **101 passed, 0 failed**, `EXIT:0` | `unit.log` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` | `clippy.log` |
| native build (the game from this package) | `EXIT:0` | `native-build.log` |
| package ×2 (local package duty, bare `cargo horizon-mod`) | `cargo horizon-mod build` twice, `CMP-IDENTICAL`, **298,560 B** sha256 `fd50fa6743f461a9b52ecec7c04dcfd76b96ba33c2d704a7ae52c998a2d3d976`, deployed to the port root | this section |
| package check | `evilcraft 0.2.21 (native-mod, format native-1/7ec3f5b46c…/e59da909…, for 26.3)` 298,560 B, `EXIT:0` | `sdk-check-fits-0.2.21.txt` |
| fits | `7ec3f5b  made for`, `EXIT:0` | `sdk-check-fits-0.2.21.txt` |
| SDK gate | `verify-sdk-package.py evilcraft` -> **1/1 package(s) verified** | job report |
| dialect gate | `check_261_dialect.py evilcraft.hmod` -> both bowl crafting files and all four bowl infusions `ok`; the five standing offenders are slice 1's `"rolls": 1.0` and slice 19's dark-ore loot tables (game-proven in AU) | job report |

### The in-game leg (hosted, GitHub run 49832580575)

`e2e-human.log`: **`PASS` + `EXIT:0`**; `e2e-selftest.log`: the template's inverted leg
`SELFTEST=1` -> **`FAIL: the pickaxe was not repaired in 53 ticks (damage 217)` + `EXIT:1`**.
No `e2e-shots` artifact was exported (the harness captured no frames), so the visual form is
text-transcript only — no visual claim is made. The AW transcript, verbatim:

```
== AW: the bowl chain - craft, dust, infuse at tier 3 (0.2.21) ==
  -- bowl_of_promises_empty --
  recipe bowl_of_promises_empty.json: crafting_shaped -> {"count": 1, "item": "evilcraft:bowl_of_promises_empty", "slot": 200}
    the result reached the inventory (1 evilcraft:bowl_of_promises_empty), the grid emptied, and evilcraft:dark_power_gem was consumed
  -- bowl_of_promises_dusted --
  recipe bowl_of_promises_dusted.json: crafting_shapeless -> {"count": 1, "item": "evilcraft:bowl_of_promises_dusted", "slot": 200}
    the result reached the inventory (1 evilcraft:bowl_of_promises_dusted), the grid emptied, and evilcraft:bowl_of_promises_empty was consumed
  both bowl crafting files: declared output, count and consumed ingredients
  Blood Infuser [206, 101, 0]: tank 10000/10000 mB, tier 3, cont evilcraft:blood_extractor@0, in empty@0, out empty@0, progress 0, recipes 24/24 t=24610
  Blood Infuser [206, 101, 0]: tank 5000/10000 mB, tier 3, cont evilcraft:blood_extractor@0, in empty@0, out evilcraft:bowl_of_promises_tier3@1, progress 0, recipes 24/24 t=25760
  tier 3: dusted bowl -> bowl_of_promises_tier3@1 for 5,000 mB in 1,000 ticks, tank 5000
  took 1 x evilcraft:bowl_of_promises_tier3 out of the result slot into inventory slot 0
  Blood Infuser [206, 101, 0]: tank 5000/10000 mB, tier 0, cont evilcraft:blood_extractor@0, in empty@0, out empty@0, progress 0, recipes 24/24 t=25846
  Blood Infuser [206, 101, 0]: tank 5000/10000 mB, tier 0, cont evilcraft:blood_extractor@0, in empty@0, out evilcraft:bowl_of_promises_tier0@1, progress 0, recipes 24/24 t=26996
  tier 0: the same dusted bowl -> bowl_of_promises_tier0@1 for 5,000 mB (the tier selection)
```

**Fail-capable, three ways.** (1) The tier-0 run is the four-way selection's differential: the
same dusted bowl, tank and window produce `bowl_of_promises_tier0`, not the tier-3 bowl, so an
implementation that ignored the tier would fail. (2) The harness's `SELFTEST=bowl` branch
inverts AW's tier-3 output equality; the hosted inverted leg is the template's `SELFTEST=1`
(phase C), as in slices 19/20. (3) The prover's crafting assertions can fail on the declared
output, the count, an unemptied grid or an unconsumed ingredient, and the whole-package
control is the same Nightly without the package.

### Runs this slice cost before the green one (all preserved)

| Run | Verdict | Cause / fix |
|---|---|---|
| Circle ladder `0849bbcc` (pipeline 9) | failed | the red unit test (the TDD proof above) |
| Circle full `7f4d1138` (pipeline 10) | failed at H | the H phase's own `CARRIED = 20` line was missed when AO's was raised to 24 — a harness bug of this slice, fixed (H now expects 24) |
| GitHub `49818921789` | failed | the e2e job's *Apt deps* step (hosted runner), never reached the harness |
| Circle full `720a27b3` (pipeline 12) | failed at AR | `ctl` exit 3 (game unreachable) right after AQ; no panic line in the game log, the same bytes ran past AR on GitHub — a CircleCI machine resource hang, not the package |
| GitHub `49826522321` | failed in AW | the crafting prover leaves its table screen open, so AW's first `take_output` click went to that screen ("the click did not open the chest") — fixed with a `ctl close` after the proofs |

### Deviations this slice adds

1. **No client tint on the active bowls.** `ItemBowlOfPromises.ItemColor` greys the four tier bowls by tier; the pin carries no item-colour hook for content, so the shared texture draws untinted.
2. **No crafting remainder for the active bowls.** Upstream returns an empty bowl when an active bowl is used in crafting; the pin has no crafting-remainder hook (slice 16, evidence 5), so the promise crafting recipes stay uncarried.
3. **The two crafting files are converted, not byte-carried.** The jar's 1.21.1 shapes (`{"item": …}` objects) are rejected by 26.3 (slice 16, evidence 6); the port keeps the pattern, ingredient ids and result counts and writes the 26.3 dialect. The four infusions are the jar's bytes.
4. **No creative-tab row** for the six bowl items (the dark-gem items have none either); they are reached by `/give`, the crafting chain and the infuser.

### Upstream defects fixed

None new. (The shadowed leather recipe, the 25,000 mB recipe, the missing pickaxe tag, `copy_tank_data`'s applier and the two slice-10 data-loss fixes are the earlier slices'.)

### Coverage table

| Family (jar) | Status | Proof |
|---|---|---|
| `bowl_of_promises_empty` crafting (3× dark power gem) | **tested** | AW prover: output, count, emptied grid, 3 gems consumed |
| `bowl_of_promises_dusted` crafting (empty + 2× crushed) | **tested** | AW prover: output, count, emptied grid, empty bowl consumed |
| `core/bowl_of_promises_tier0..3` infusions | **tested** | AW: tier-3 bowl for exactly 5,000 mB over 1,000 ticks and the tier-0 bowl in a promise-less machine; unit `a_dusted_bowl_becomes_the_bowl_of_its_tier` |
| the six bowl items, models, textures, lang | **tested as ids** | the prover's crafted outputs and AW's infused outputs name them; the active overlay's animation is carried |
| recipe count | **24/24** | phase H and AW read `recipes 24/24`; unit `the_infuser_carries_twenty_four_recipes` |
| `promise_tier_{1,2,3}`, `promise_speed_0`, `promise_efficiency_0` crafting | blocked(no-crafting-remainder-hook) | slice 16 evidence 5; the active bowls are "not used up in crafting" |
| active bowls' tier tint | not ported | deviation 1 |
| `dark_block` / `dark_power_gem_block` blocks and their infusions | blocked(uncarried-evilcraft-input:<block>) | own slice |
| `promise_acceptor_{gold,diamond}` infusions | blocked(40000/160000mB>10000mB-tank) | unchanged |

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Changelog for the record (0.2.21, verbatim)

> 0.2.21 - the bowl chain: three Dark Power Gems craft an empty Bowl of Promises and two
> Crushed Dark Gems dust it (the jar's crafting files in the 26.3 dialect), and the Blood
> Infuser turns a dusted bowl into the bowl of its machine's tier for 5,000 mB over 1,000
> ticks, so it now reads 24/24 recipe files. 101 tests, two identical builds, the hosted leg
> green with a new fail-capable phase AW (its tier-0 differential in the same run) and the
> inverted SELFTEST leg ending EXIT:1.

## Next slice

**Family:** the dark-gem block pair the bowl chain leaves blocked - `evilcraft:dark_block`
(the 9-gem block, its loot and mineable tag) and `evilcraft:dark_power_gem_block`, with the
`base/dark_power_gem_block.json` infusion once both blocks exist. **Gap line:** this slice's
`blocked(uncarried-evilcraft-input:dark_block)` rows. **Why it fits:** `data`/`logic` inside
tier `deep`; the gem items are carried, the block is a template registration, and it is the
last root between the promise chain and a craftable acceptor. **In-game assertion:** give 9
Dark Gems, craft the Dark Block, place it and read it back, mine it in survival and read 9
gems; then `/evilcraft infuser <pos>` reads `recipes 25/25` after the Dark Power Gem block
infusion (9 Dark Power Gems for the jar's cost); `SELFTEST=darkblock` inverts the 9-gem drop
equality (`EXIT:1`). Stop and report the precise symbol if the block template or the
crafting pair has no 26.3 form.
## Slice 22 (0.2.22) - the dark-gem block pair and the Dark Power Gem Block infusion (2026-12-16)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.22** on top of the published 0.2.21 (an Update of our own entry; the registry
entry, the PR and the ledger are the orchestrator's).

### Gate (first, logged in `ports/_shared/evidence/evilcraft-topup/gate-0.2.22.log`)

The tail `## Next slice` (quoted verbatim in the gate log) proposes the dark-gem block pair.
Re-gated at this pin, per part:

- `dark_block` / `dark_power_gem_block` blocks: **expressible** - upstream
  `BlockDarkConfig.java:22-24` and `BlockDarkPowerGemConfig.java:22-24` are
  `Block.Properties.of().requiresCorrectToolForDrops().strength(5.0F).sound(SoundType.METAL)`,
  and the port's `horizon/block/*.json` writes hardness 5.0, explosion resistance 5.0,
  `requires_tool` and the iron-block template/sounds. The jar's blockstate, block/item model
  and texture files are byte-identical in the port; the loot tables are the jar's bytes; the
  `minecraft:mineable/pickaxe` tag carries both ids.
- the four crafting files (`crafting/dark_block.json`, `dark_gem.json`,
  `dark_power_gem_block.json`, `dark_power_gem.json`): **expressible** once converted to the
  26.3 dialect (bare item strings, `result.id`/`count`); the ingredients are carried
  (`dark_gem` 0.2.19, `dark_power_gem` 0.2.20).
- `base/dark_power_gem_block.json` (dark_block + 2,250 mB -> dark_power_gem_block, 1,800
  ticks, no tier): **expressible** - both ids are carried by this slice, 2,250 mB fits the
  10,000 mB tank, and it names no tier. Its `xp: 5` is recorded but not awarded (slice 2
  deviation 1: no slot-take hook).
- Not in this slice: `promise_acceptor_{gold,diamond}` (`blocked(40000/160000mB>10000mB-tank)`),
  the spirit machines (`blocked(no-spirit-parent-surface)`), and the jar blocks with no
  carried parent surface.

**Recut verdict: none.** The manifest already named `7ec3f5b`. Merge state: at the gate, PR
#2617 (Update evilcraft 0.2.21) was **OPEN** and the registry `main` head was 0.2.20 (ours,
sha `96396bf3…`) => **0.2.22** unused. #2617 has since **merged**
(`2026-12-16T16:34:23Z`), so `main` head is now 0.2.21 (ours) and 0.2.22 remains the next
unused Update. Licence `CC-BY-4.0` rank 0 (`licence-gate` exit 0), `dispatch-gate` exit 0
(OURS on main -> Update). `precheck-mod.py` exits 3 (*"already ported - not a new
dispatch"*), the continuation case, not a licence block.

### What is in it

| Half | What | Source |
|---|---|---|
| Blocks x2 | `evilcraft:dark_block`, `evilcraft:dark_power_gem_block` - iron-block template, `item: true`, hardness/explosion 5.0, `requires_tool`, iron sounds; the jar's blockstate, block/item model, texture and lang for each (assets byte-identical) | `BlockDarkConfig`, `BlockDarkPowerGemConfig`, the jar's assets |
| Loot x2 | the jar's self-drop block loot tables, byte-carried | the jar's `loot_table/blocks/` |
| Tag | `minecraft:mineable/pickaxe` gains both ids | the jar's `data/minecraft/tags/block/mineable/pickaxe.json` |
| Crafting x4 | `dark_block` (3x3 `dark_gem`), `dark_gem` (block -> 9), `dark_power_gem_block` (3x3 `dark_power_gem`), `dark_power_gem` (block -> 9): the jar's patterns, ingredients and counts in the 26.3 dialect | the jar's `recipe/crafting/` |
| Infusion x1 | `base/dark_power_gem_block.json`, the jar's bytes unedited: dark_block + 2,250 mB -> dark_power_gem_block in 1,800 ticks, no tier | `RecipeSerializerBloodInfuser` |
| Registration | `CARRIED_ITEMS` gains the two block ids; the constants `DARK_BLOCK`/`DARK_POWER_GEM_BLOCK`; the `DARK_GEM_PAIRS` table with `GEMS_PER_BLOCK`, `packed_block`/`unpacked_gem`; `infuser::CARRIED` gains the file; the count test (renamed `the_infuser_carries_twenty_five_recipes`) reads 25 | |

### TDD: the red proof (hosted, GitHub run 49907468674)

The original session's red leg was not preserved - its runs after 0.2.21 were all
green unit legs, so no hosted red exists from it. After the respawn it was reconstructed
on the hosted pipeline: the slice tree with the five new rules reverted
(`DARK_GEM_PAIRS` empty, the two block ids out of `CARRIED_ITEMS`, the infusion out of
`infuser::CARRIED`) and every test kept, pushed to `test/github-actions-evilcraft` at
`e3fbf2f`. The ladder ran:

```
test runtime::tests::a_dark_block_becomes_a_dark_power_gem_block_for_two_and_a_quarter_buckets ... FAILED
test runtime::tests::a_dark_block_packs_nine_gems_and_unpacks_to_nine ... FAILED
test runtime::tests::the_block_pair_adds_two_ids_to_the_carried_items ... FAILED
test runtime::tests::the_infuser_carries_twenty_five_recipes ... FAILED
test runtime::tests::the_power_gem_block_is_the_other_nine_to_one_pair ... FAILED
test result: FAILED. 100 passed; 5 failed; 0 ignored; 0 measured; 0 filtered out
```

The 100 are the 0.2.21 baseline intact (the count test is one of the five: the 0.2.21
test updated from 24 to 25). Green on the final bytes: GitHub run 49888657721,
**105 passed, 0 failed**. The branch was then restored to the slice bytes (`3e03a73`,
`[skip ci]`); the two src files were sha256-verified against the pre-red snapshot
(`runtime.rs da415d8d…`, `infuser.rs 07e0160d…`) and the deployed package re-verified
(`1/1 package(s) verified`).

### The ladder (hosted, GitHub run 49888657721, branch `test/github-actions-evilcraft` @ `bd22559`)

| Step | Result | Log |
|---|---|---|
| `cargo fmt --check` | `EXIT:0` | `fmt.log` |
| `cargo test` | **105 passed, 0 failed**, `EXIT:0` | `unit.log` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` | `clippy.log` |
| native build (the game from this package) | `native-7ec3f5b-4313f028ae48 built and selected`, `EXIT:0` | `native-build.log` |
| package x2 (local package duty, bare `cargo horizon-mod`) | `cargo horizon-mod build` twice, `CMP-IDENTICAL`, **306,227 B** sha256 `38d7ef77d557b080f28ca0afffb5e5e1808526192bf2df686ce8e740161544f5`, deployed to the port root | this section |
| package check | `evilcraft 0.2.22 (native-mod, format native-1/7ec3f5b46c…/e59da909…, for 26.3)` 306,227 B, `EXIT:0` | `sdk-check-fits-0.2.22.txt` |
| fits | `7ec3f5b  made for`, `EXIT:0` | `sdk-check-fits-0.2.22.txt` |
| SDK gate | `verify-sdk-package.py evilcraft` -> **1/1 package(s) verified** | job report |
| dialect gate | `check_261_dialect.py evilcraft.hmod` -> **exit 1 with the five standing offenders** (slice 1's blood-chest `"rolls": 1.0` and slice 19's two dark-ore loot tables, game-proven in AU), the four crafting files of this slice `ok` (bare item/tag strings), 57 of 60 recipe/loot files ok | job report |

### The in-game leg (hosted, GitHub run 49888657721)

`e2e-human.log`: **`PASS` + `EXIT:0`**; `e2e-selftest.log`: the template's inverted leg
`SELFTEST=1` -> **`FAIL: the pickaxe was not repaired in 53 ticks (damage 218)` + `EXIT:1`**
(phase C, as in slices 19-21; the harness's own `SELFTEST=darkblock` inversion is AX's
branch, below). The AX transcript, verbatim:

```
== AX: the dark-gem block pair - nine gems <-> one block, and the Dark Power Gem Block infusion (0.2.22) ==
  -- dark_block: nine Dark Gems -> one Dark Block --
== the converted recipe crafts as declared ==
  recipe dark_block.json: crafting_shaped -> {"count": 1, "item": "evilcraft:dark_block", "slot": 200}
    the result reached the inventory (1 evilcraft:dark_block), the grid emptied, and evilcraft:dark_gem was consumed
== the converted loot table drops the block ==
  n/a: this port's loot tables were already in the 26.3 form
  placed at 203,101,6: name 'evilcraft:dark_block'
  break: {"block":"minecraft:air","drops":{"evilcraft:dark_block":1},"picked_up":{},"items_left_on_ground":1}
  -- dark_gem: the mined Dark Block -> nine Dark Gems --
== the converted recipe crafts as declared ==
  recipe dark_gem.json: crafting_shapeless -> {"count": 9, "item": "evilcraft:dark_gem", "slot": 200}
    the result reached the inventory (9 evilcraft:dark_gem), the grid emptied, and evilcraft:dark_block was consumed
== the converted loot table drops the block ==
  n/a: this port's loot tables were already in the 26.3 form
  nine gems -> one block -> mined back -> 9 gems
  -- dark_power_gem_block: nine Dark Power Gems -> one block, and back --
== the converted recipe crafts as declared ==
  recipe dark_power_gem_block.json: crafting_shaped -> {"count": 1, "item": "evilcraft:dark_power_gem_block", "slot": 200}
    the result reached the inventory (1 evilcraft:dark_power_gem_block), the grid emptied, and evilcraft:dark_power_gem was consumed
== the converted loot table drops the block ==
  n/a: this port's loot tables were already in the 26.3 form
== the converted recipe crafts as declared ==
  recipe dark_power_gem.json: crafting_shapeless -> {"count": 9, "item": "evilcraft:dark_power_gem", "slot": 200}
    the result reached the inventory (9 evilcraft:dark_power_gem), the grid emptied, and evilcraft:dark_power_gem_block was consumed
== the converted loot table drops the block ==
  n/a: this port's loot tables were already in the 26.3 form
  Blood Infuser [206, 101, 0]: tank 7750/10000 mB, tier 0, cont evilcraft:blood_extractor@0, in empty@0, out evilcraft:dark_power_gem_block@1, progress 0, recipes 25/25 t=30687
  evilcraft:dark_block -> evilcraft:dark_power_gem_block x1 for 2250 mB in 1800 ticks
  took 1 x evilcraft:dark_power_gem_block out of the result slot into inventory slot 0
  placed at 203,101,8: name 'evilcraft:dark_power_gem_block'
  shot: /home/runner/work/evilcraft/evilcraft/e2e-shots/dark-gem-block-pair.png (the Dark Power Gem Block at 203,101,8, the Dark Block behind it at 203,101,6)
```

**Fail-capable.** The `SELFTEST=darkblock` branch inverts AX's nine-gem equality
(`[ "$GEMS" != 9 ]` must fail when the block really unpacked into 9), and the prover's
crafting assertions can fail on the declared output, the count, an unemptied grid or an
unconsumed ingredient; the whole-package control is the same Nightly without the package.

Visual: screenshots read-open 1 frame(s), sha256 fa4f22893cecc990d5827e0ae51152c633bcb7225efef69e1c85025e493d6fff, verdict recorded, PNGs deleted
The `e2e-shots` artifact carried `dark-gem-block-pair.png`; read-open verdict: a dark first-person
frame in The End where the two dark-textured blocks are not distinguishable from the dark
background at this exposure - no contradiction with the parsed `ctl block` read-backs (both
placed ids), but no positive visual identification either. The verdict text is kept at
`ports/_shared/evidence/evilcraft/shots-49888657721/VERDICT.txt`; the PNG was deleted locally.

### Runs this slice cost before the green one (all preserved)

| Run | Verdict | Cause / fix |
|---|---|---|
| GitHub `49851774374` | failed | AX: `ctl place evilcraft:dark_block` refused - *"the inventory screen is open; close it first"* (the crafting prover leaves its screen open; fixed with a `ctl close` after the proofs) |
| GitHub `49859490681` | success | an intermediate head (`d70a175`), superseded by later fixes |
| GitHub `49874782313` | failed | an existing phase: *"a bow kill filled 0 mB, expected at least 100"* |
| GitHub `49878904814` | failed | AX: *"the dark_gem unpacking proof failed"* |
| GitHub `49888657721` | success | final bytes (`bd22559`) |

### Deviations this slice adds

1. **The four crafting files are converted, not byte-carried.** The jar's 1.21.1 shapes
   (`{"item": …}` objects) are rejected by 26.3 (slice 16, evidence 6); the port keeps the
   pattern, ingredient ids and result counts and writes the 26.3 dialect. The two loot tables
   and the infusion are the jar's bytes.
2. **No creative-tab row** for the two blocks (the dark-gem items have none either); they are
   reached by `/give`, the crafting pair and the infuser.
3. **`xp: 5` on the infusion is recorded but not awarded** (slice 2 deviation 1).

### Upstream defects fixed

None new. The four crafting files and the infusion match the jar's declared behaviour; no
internal inconsistency was found in them.

### Coverage table

| Family (jar) | Status | Proof |
|---|---|---|
| `dark_block` block, item, blockstate, models, texture, lang | **tested** | AX prover crafts it; AX places it at 203,101,6 and `ctl block` reads `evilcraft:dark_block` back |
| `dark_power_gem_block` block, item, blockstate, models, texture, lang | **tested** | AX prover crafts it; AX places it at 203,101,8 and reads it back; the infused block also places and reads back |
| `dark_block` loot + `mineable/pickaxe` tag | **tested** | AX mines it in survival with an iron pickaxe; the loot drops the block itself |
| the 9-gem pair (`dark_block`/`dark_gem`) | **tested** | AX prover x2 (output, count, emptied grid, consumed ingredient) and the 9-gem inventory equality after mining |
| the 9-gem pair (`dark_power_gem_block`/`dark_power_gem`) | **tested** | AX prover x2 |
| `base/dark_power_gem_block` infusion | **tested** | AX: `dark_block -> dark_power_gem_block x1 for 2250 mB in 1800 ticks` at tier 0; `recipes 25/25` |
| recipe count | **25/25** | phase H and AX read `recipes 25/25`; unit `the_infuser_carries_twenty_five_recipes` |
| creative-tab rows for the two blocks | not ported | deviation 2 |
| `xp` on the infusion | not ported | deviation 3 |

### Skills

Skills: superpowers/using-superpowers,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### CI

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

### Changelog for the record (0.2.22, verbatim)

> 0.2.22 - the dark-gem block pair: nine Dark Gems pack into a Dark Block and nine Dark Power
> Gems into their block (the jar's four crafting files in the 26.3 dialect), both blocks carry
> the jar's registration, self-drop loot and mineable/pickaxe tag, and the Blood Infuser turns
> a Dark Block into a Dark Power Gem Block for 2,250 mB over 1,800 ticks, so it now reads
> 25/25 recipe files. 105 tests, two identical builds, the hosted leg green with a new
> fail-capable phase AX and the inverted SELFTEST leg ending EXIT:1.

## Next slice

**Family:** the dark brick block set - `evilcraft:dark_brick`, `dark_brick_stairs`,
`dark_blood_brick`, `dark_blood_brick_stairs` - with their jar loot tables, the crafting and
stonecutting recipes and the `base/dark_blood_brick.json` infusion. **Gap line:** this slice's
coverage row "the jar blocks with no carried parent surface" (their recipe roots are now
carried: `crafting/dark_brick.json` is stone bricks + a Dark Block, and this slice carries it).
**Why it fits:** `data`/`logic` inside tier `deep`: four template blocks, their own recipes,
and one infusion the port's Blood Infuser already runs - the same shape as this slice, no new
machine. **In-game assertion:** craft a Dark Brick (stone bricks + Dark Block), place it and
read it back, mine it, craft the stairs from it and read the stairs id; infuse a Dark Brick
with a tier-2 Promise into a Dark Blood Brick for exactly 1,000 mB in 250 ticks and read
`recipes 26/26`; `SELFTEST=darkbrick` inverts the crafted-count equality (`EXIT:1`). Stop and
report the precise symbol if the stairs template or the stonecutting recipe has no 26.3 form.

## Slice 23 (0.2.23) - the dark brick set and the Dark Blood Brick infusion (2026-12-17)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.23** on top of the published 0.2.21 (0.2.22 is on the open PR #2686; an Update
of our own entry - the registry entry, the PR and the ledger are the orchestrator's).

### Gate (logged in `ports/_shared/evidence/evilcraft-topup/gate-0.2.23.log`)

The tail `## Next slice` of 0.2.22 (quoted verbatim in the gate log) proposes the dark brick
set. Re-gated at this pin, per part:

- `dark_brick` / `dark_brick_stairs` / `dark_blood_brick` / `dark_blood_brick_stairs`
  blocks: **expressible** - upstream `BlockDarkBrickConfig.java:20-23`,
  `BlockDarkBrickStairsConfig.java:23-25`, `BlockDarkBloodBrickConfig.java:20-22` and
  `BlockDarkBloodBrickStairsConfig.java:23-25` are `requiresCorrectToolForDrops()`,
  `strength(5.0F)`, `SoundType.STONE` (the brick also `isValidSpawn(...) -> false`), and the
  port declares hardness/explosion 5.0, `requires_tool`, stone sounds, on a
  `minecraft:stone` cube and a `minecraft:stone_stairs` stairs. `dark_blood_brick` declares
  the jar's own `active` boolean (`BlockDarkBloodBrick.java:31`, default false at `:37`),
  which the pin expresses as `state_properties`/`default_state` (the `mekanismgenerators`
  pattern).
- The four jar loot tables, the jar blockstates/models/textures and the
  `minecraft:mineable/pickaxe` membership: **expressible**, byte-carried.
- `crafting/dark_brick.json` (4 stone bricks around a Dark Block -> 4), `dark_brick_stairs`
  and `dark_blood_brick_stairs` (6 -> 4), the two `stonecutting/` files (1): **expressible**
  once converted to the 26.3 dialect (bare ingredient strings); every ingredient is
  carried or vanilla.
- `base/dark_blood_brick.json` (dark_brick + 1,000 mB -> dark_blood_brick, 250 ticks,
  tier 2): **expressible** - both bricks are carried by this slice, 1,000 mB fits the
  10,000 mB tank, and a tier-2 Promise runs it. Its `xp: 1.2` is recorded but not awarded
  (slice 2 deviation 1: no slot-take hook).

**Recut verdict: none.** The manifest already named `7ec3f5b`. Merge state: PR **#2686**
(Update evilcraft 0.2.22) is **OPEN, not merged** (`gh pr view 2686` ->
`{"mergedAt":null,"state":"OPEN","title":"Update evilcraft 0.2.22"}`), registry `main`
head is **0.2.21** (ours, sha `fd50fa67...`) => **0.2.23** is the next unused Update.
Licence `CC-BY-4.0` rank 0 (`licence-gate` exit 0), `dispatch-gate` exit 0 (OURS on main
-> Update). `precheck-mod.py` exits 3 ("already ported - not a new dispatch"), the
continuation case, not a licence block. Author repo `AdLf0208/evilcraft`, branch
`test/github-actions-evilcraft`.

### What is in it

| Half | What | Source |
|---|---|---|
| Blocks x4 | `evilcraft:dark_brick`, `dark_brick_stairs`, `dark_blood_brick` (the jar's `active` boolean), `dark_blood_brick_stairs` - stone cube / stone-stairs templates, hardness/explosion 5.0, `requires_tool`, stone sounds; the jar's blockstates, block models and textures | `BlockDarkBrick*Config`, `BlockDarkBloodBrick*Config`, the jar's assets |
| Loot x4 | the jar's self-drop block loot tables, byte-carried | the jar's `loot_table/blocks/` |
| Tag | `minecraft:mineable/pickaxe` gains all four ids | the jar's `data/minecraft/tags/block/mineable/pickaxe.json` |
| Crafting x3 | `dark_brick` (stone bricks + Dark Block -> 4), `dark_brick_stairs` (6 -> 4), `dark_blood_brick_stairs` (6 -> 4): the jar's patterns in the 26.3 dialect | the jar's `recipe/crafting/` |
| Stonecutting x2 | `dark_brick_stairs` (1), `dark_blood_brick_stairs` (1): converted | the jar's `recipe/stonecutting/` |
| Infusion x1 | `base/dark_blood_brick.json`, the jar's bytes unedited: dark_brick + 1,000 mB -> dark_blood_brick in 250 ticks at tier 2 | `RecipeSerializerBloodInfuser` |
| Registration | `CARRIED_ITEMS` gains the four ids; the constants `DARK_BRICK`/`DARK_BRICK_STAIRS`/`DARK_BLOOD_BRICK`/`DARK_BLOOD_BRICK_STAIRS`; `BRICK_STAIRS` with `stairs_for_brick`; `infuser::CARRIED` gains the file; the count test (renamed `the_infuser_carries_twenty_six_recipes`) reads 26 | |

### TDD: the red proof (hosted, GitHub run 49919155588)

The slice tree with the new rules reverted (`stairs_for_brick` -> `None`, the four block ids
out of `CARRIED_ITEMS`, the infusion out of `infuser::CARRIED`) and every test kept, pushed
to `test/github-actions-evilcraft` at `a7abd33`. The ladder ran:

```
test runtime::tests::a_dark_brick_becomes_a_dark_blood_brick_for_one_bucket_in_two_hundred_ticks ... FAILED
test runtime::tests::a_dark_brick_makes_its_stairs_and_the_blood_brick_its_own ... FAILED
test runtime::tests::the_brick_set_adds_four_ids_to_the_carried_items ... FAILED
test runtime::tests::the_infuser_carries_twenty_six_recipes ... FAILED
test result: FAILED. 104 passed; 4 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

and the e2e leg failed on the same gap: `FAIL: the package claims 25 carried recipes,
expected 26` (`EXIT:1`). The 104 are the 0.2.22 baseline intact. Green on the final bytes
(run 49923152522): **108 passed, 0 failed**. The branch was restored to the slice bytes
(`d36c4ea`); the two src files are sha256-verified against the pre-red snapshot
(`runtime.rs 5e8d97ea...`, `infuser.rs ff6f612d...`) and the deployed package re-verified
(`1/1 package(s) verified`).

### The ladder (hosted, GitHub run 49923152522, branch `test/github-actions-evilcraft` @ `d36c4ea`)

| Step | Result | Log |
|---|---|---|
| `cargo fmt --check` | `EXIT:0` | `fmt.log` |
| `cargo test` | **108 passed, 0 failed**, `EXIT:0` | `unit.log` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` | `clippy.log` |
| native build (the game from this package) | `native-7ec3f5b-293086f640e8 built and selected`, `EXIT:0` | `native-build.log` |
| package x2 (local package duty, bare `cargo horizon-mod`) | `cargo horizon-mod build` twice, `CMP-IDENTICAL`, **318,837 B** sha256 `6f9b76379ea12cec223c09dcb091753c69ff1b54c287bfc908e2608289f3e27e`, deployed to the port root | this section |
| package check | `evilcraft 0.2.23 (native-mod, format native-1/7ec3f5b46c.../e59da909..., for 26.3)` 318,837 B, `EXIT:0` | `sdk-check-fits-0.2.23.txt` |
| fits | `7ec3f5b  made for`, `EXIT:0` | `sdk-check-fits-0.2.23.txt` |
| SDK gate | `verify-sdk-package.py evilcraft` -> **1/1 package(s) verified** | job report |
| dialect gate | `check_261_dialect.py` on the port data: the five standing offenders only (slice 1's blood-chest `"rolls": 1.0`, slice 19's two dark-ore loot tables - game-proven in AU); this slice's three crafting files and two stonecutting files are `ok` | job report |

### The in-game leg (hosted, GitHub run 49923152522)

`e2e-human.log`: **`PASS` + `EXIT:0`**; `e2e-selftest.log`: the template's inverted leg
`SELFTEST=1` -> **`FAIL: the pickaxe was not repaired in 53 ticks (damage 217)` + `EXIT:1`**
(phase C, as in slices 19-22; the harness's own `SELFTEST=darkbrick` inversion is AY's
branch, below). The AY transcript, verbatim:

```
== AY: the dark brick set - craft, place, mine, stairs, and the Dark Blood Brick infusion (0.2.23) ==
  -- dark_brick: 4 stone bricks + a Dark Block -> 4 Dark Bricks --
  recipe dark_brick.json: crafting_shaped -> {"count": 4, "item": "evilcraft:dark_brick", "slot": 200}
    the result reached the inventory (4 evilcraft:dark_brick), the grid emptied, and evilcraft:dark_block was consumed
  the dark_brick recipe made 4 Dark Bricks, the ingredients consumed
  placed at 203,101,-6: name 'evilcraft:dark_brick'
  break: {"block":"minecraft:air","drops":{"evilcraft:dark_brick":1},"picked_up":{},"items_left_on_ground":1}
  -- dark_brick_stairs: 6 Dark Bricks -> 4 stairs --
  recipe dark_brick_stairs.json: crafting_shaped -> {"count": 4, "item": "evilcraft:dark_brick_stairs", "slot": 200}
    the result reached the inventory (4 evilcraft:dark_brick_stairs), the grid emptied, and evilcraft:dark_brick was consumed
  placed at 203,101,-8: name 'evilcraft:dark_brick_stairs'
  Blood Infuser [206, 101, 0]: tank 9000/10000 mB, tier 2, cont evilcraft:blood_extractor@0, in empty@0, out evilcraft:dark_blood_brick@1, progress 0, recipes 26/26 t=31253
  evilcraft:dark_brick -> evilcraft:dark_blood_brick x1 for 1000 mB in 250 ticks
  took 1 x evilcraft:dark_blood_brick out of the result slot into inventory slot 0
  placed at 203,101,-10: name 'evilcraft:dark_blood_brick'
  break: {"block":"minecraft:air","drops":{"evilcraft:dark_blood_brick":1},"picked_up":{},"items_left_on_ground":1}
  -- dark_blood_brick_stairs: 6 Dark Blood Bricks -> 4 stairs --
  recipe dark_blood_brick_stairs.json: crafting_shaped -> {"count": 4, "item": "evilcraft:dark_blood_brick_stairs", "slot": 200}
    the result reached the inventory (4 evilcraft:dark_blood_brick_stairs), the grid emptied, and evilcraft:dark_blood_brick was consumed
```

**Fail-capable.** (1) The `SELFTEST=darkbrick` branch inverts AY's four-brick equality
(`[ "$BRICK_COUNT" != 4 ]` must fail when the recipe really made 4), as `SELFTEST=darkblock`
does AX's; the hosted inverted leg is the template's `SELFTEST=1` (phase C), recorded
honestly. (2) The prover's crafting assertions fail on the declared output, the count, an
unemptied grid or an unconsumed ingredient. (3) The survival break fails if the loot table
or the pickaxe tag is missing (the slice-2 defect). (4) The whole-package control is the
same Nightly without the package. (5) The infusion is the port's own tier gate: no promise,
no product (phase I).

Visual: screenshots read-open 2 frame(s), sha256 990a14dc505dbb42aa8c04ad8ed2d8b537315b2d45e2e325c298e9f8b825c1db,049673a13aa6c7b1d031b307157868dda66b17d56b883a54fd98a08c59ead08a, verdict recorded, PNGs deleted
The `e2e-shots` artifact carried `dark-brick-set.png` (this slice) and `dark-gem-block-pair.png`
(AX, captured in the same run). Read-open verdicts: both are dark first-person frames in The
End where the dark-textured blocks cannot be positively identified against the dark
background at this exposure - no contradiction with the parsed `ctl block` read-backs (every
placed id was read back), but no positive visual identification either. The verdict text is
kept at `ports/_shared/evidence/evilcraft/shots-49923152522/VERDICT.txt`; the PNGs were
deleted locally.

### Deviations this slice adds

1. **`dark_brick` refuses mob spawns upstream** (`isValidSpawn(...) -> false`); the pin's
   `BlockProperties` has no spawn-veto field, so a mob may spawn on it here.
2. **`dark_blood_brick`'s `active` state never flips.** The property and the jar's on/off
   models and blockstate are carried, but upstream sets it from the Spirit Furnace's cube
   detector, which this port does not carry.
3. **The stairs' base state is the template's** (`minecraft:stone_stairs`), not the brick's
   default state as upstream's `StairBlock(base)` takes it; the shape, states and models
   are the jar's.
4. **The two stonecutting recipes are carried but not driven in game.** The dialect prover
   crafts table recipes only, and the stonecutter's recipe-selection UI is not automated by
   this harness; the crafting stairs (same pairs, count 4) are proven in AY.
5. **The stairs' loot tables are carried but not individually broken.** They use the same
   template and the same pickaxe tag as the `dark_brick` broken in AY, whose drop is proven.
6. **`xp: 1.2` on the infusion is recorded but not awarded** (slice 2 deviation 1).

### Upstream defects fixed

None new. The recipes, the infusion and the blocks match the jar's declared behaviour; no
internal inconsistency was found in this family. (`copy_tank_data`'s applier, the shadowed
leather recipe, the 25,000 mB recipe and the missing pickaxe tag are the earlier slices'.)

### Coverage table

| Family (jar) | Status | Proof |
|---|---|---|
| `dark_brick` block, item, blockstate, model, texture, lang | **tested** | AY prover crafts it; AY places it at 203,101,-6 and `ctl block` reads `evilcraft:dark_brick` back |
| `dark_brick_stairs` block, item, blockstate, models, texture, lang | **tested** | AY prover crafts 4; AY places it at 203,101,-8 and reads it back |
| `dark_blood_brick` block, item, blockstate, models, texture, lang | **tested** | AY: the infusion's product, placed at 203,101,-10 and read back |
| `dark_blood_brick_stairs` block, item, blockstate, models, texture, lang | **tested** | AY prover crafts 4 from the infused brick |
| `dark_brick` loot + `mineable/pickaxe` | **tested** | AY mines it in survival with an iron pickaxe; the loot drops the block itself |
| `dark_blood_brick` loot + `mineable/pickaxe` | **tested** | AY mines it in survival after placing it |
| `dark_brick_stairs` / `dark_blood_brick_stairs` loot | carried; not individually broken | deviation 5 (same template and tag as the proven brick break) |
| `crafting/dark_brick` (Dark Block root) | **tested** | AY prover (output, count 4, emptied grid, consumed Dark Block) |
| `crafting/dark_brick_stairs`, `dark_blood_brick_stairs` | **tested** | AY provers x2 |
| `stonecutting/dark_brick_stairs`, `dark_blood_brick_stairs` | carried, not driven | deviation 4 |
| `base/dark_blood_brick` infusion | **tested** | AY: `dark_brick -> dark_blood_brick x1 for 1000 mB in 250 ticks` at tier 2; `recipes 26/26` |
| recipe count | **26/26** | phase AY reads `recipes 26/26`; unit `the_infuser_carries_twenty_six_recipes` |
| `dark_blood_brick` `active` state (Spirit Furnace) | not ported | deviation 2 (no Spirit Furnace surface) |
| `isValidSpawn(false)` on `dark_brick` | not ported | deviation 1 (no pin field) |
| `xp` on the infusion | not ported | deviation 6 |

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### CI

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

### Changelog for the record (0.2.23, verbatim)

> 0.2.23 - the dark brick set: four stone bricks around a Dark Block make four Dark Bricks,
> six bricks make four stairs (the jar's crafting files in the 26.3 dialect, plus its two
> stonecutting files), the Dark Brick and Dark Blood Brick blocks carry the jar's
> registration, self-drop loot and mineable/pickaxe tag, and the Blood Infuser turns a Dark
> Brick into a Dark Blood Brick for 1,000 mB over 250 ticks at tier 2, so it now reads 26/26
> recipe files. 108 tests, two identical builds, the hosted leg green with a new
> fail-capable phase AY and the inverted SELFTEST leg ending EXIT:1.

## Next slice

**Family:** the Entangled Chalice (`evilcraft:entangled_chalice`, `BlockEntangledChalice`, its
block entity and the two chalice-copying crafting serializers). **Gap line:** slice 2's
coverage row `blood_stain, colossal_blood_chest, purifier, spirit_*, dark_tank, display_stand,
environmental_accumulator, box_of_eternal_closure, entangled_chalice | not ported | the rest
of the jar's machinery (gap 7)`. **Why it fits:** `machines`/`logic` inside tier `deep` - two
block entities holding a link, a click path and a teleport; no entity, renderer or dimension
needed (the BER model is a deviation like the chest's). **In-game assertion:** place two
chalices at known cells, link them the way the jar's click declares, stand on one and read
`ctl state` before/after - the player's position must move to the other chalice, while a
third unlinked chalice moves nothing; `SELFTEST=chalice` inverts the position equality
(`EXIT:1`). Stop and report the precise symbol if the teleport has no pin surface.

## Slice 24 (0.2.24) - the Entangled Chalice (2026-12-17)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.24** on top of the published 0.2.21 (0.2.22 and 0.2.23 are on the open PR
#2686; an Update of our own entry - the registry entry, the PR and the ledger are the
orchestrator's).

### Gate (the tail re-derived from the artefact)

The 0.2.23 tail proposed:

> **Family:** the Entangled Chalice (`evilcraft:entangled_chalice`, `BlockEntangledChalice`,
> its block entity and the two chalice-copying crafting serializers). ... **In-game
> assertion:** place two chalices at known cells, link them the way the jar's click
> declares, stand on one and read `ctl state` before/after - the player's position must
> move to the other chalice, while a third unlinked chalice moves nothing;
> `SELFTEST=chalice` inverts the position equality (`EXIT:1`).

Read from the jar and the upstream clone (tag `1.21.1-1.2.100`, commit `aa81220`), the
teleport half of that assertion **does not exist**: `BlockEntangledChalice` has no
teleport; the family is a **world-shared tank keyed by a string id**. The jar's inventory:
`BlockEntangledChalice`, `BlockEntityEntangledChalice`, `ItemEntangledChalice`,
`WorldSharedTank`/`WorldSharedTankCache`, `LootFunctionCopyEntangledChaliceData`, the two
`RecipeSerializerCraftingShapedCustomOutputEntangledChalice*Config`, plus the blockstate,
the block models, the texture, the loot table and the two `special/` recipes. The
assertion was re-derived from them: two chalices carrying one id read one tank, a chalice
of another id reads nothing.

Per part at the pin:

- **The block and its block entity:** expressible - a content block (the jar's own
  blockstate/models/texture; the 12x16x12 outline and collision are declared on a
  `minecraft:stone` template with `occludes: false`), a block entity type whose saved
  compound holds the tank id and the mirrored tank.
- **The world-shared tank:** expressible - upstream's `WorldSharedTankCache` is a
  world-level map saved by `WorldSharedTank.TankData`; the pin's level **attachment**
  (`AttachmentType` with a mod codec on `Holder::Level`) is that storage, saved with the
  world.
- **The item's id:** expressible - a string in `minecraft:custom_data` (the port's
  convention for a mod component), read and written by the item Part.
- **The two crafting serializers:** expressible - `register_crafting_recipe_serializer`
  with a `CraftingRecipeKind` whose `assemble` receives the grid.
- **The loot function `copy_entangled_chalice_data`:** expressible - `block_drops` reads
  the block entity's saved data and writes the id onto the dropped item.
- **The click:** expressible - `use_item_on` (an extractor moves blood both ways) and
  `use_without_item` (the id's name, broadcast; the pin has no action-bar service).
- **The item autofill** (a carried chalice filling the inventory's containers): **not
  ported** - `ItemPart::inventory_tick`'s event names no player in its contract (the
  recorded API gap); a later slice may revisit it.
- **The BER fluid renderer and the fill-ratio light:** not ported - client render only,
  and blood carries no light level.

Merge state: PR **#2686** (`Update evilcraft 0.2.23`) is **OPEN, not merged**
(`gh pr view 2686 --json state,mergedAt` -> `{"mergedAt":null,"state":"OPEN"}`), the
registry `main` head is **0.2.21** (ours), so **0.2.24** is the next unused Update.
Licence `CC-BY-4.0` rank 0 (`licence-gate.py` exit 0), `dispatch-gate.py` exit 0 (OURS on
main -> Update). Author repo `AdLf0208/evilcraft`, branch `test/github-actions-evilcraft`.

### What is in it

| Half | What | Source |
|---|---|---|
| Block | `evilcraft:entangled_chalice` - stone template, hardness/explosion 2.5, `requires_tool`, stone sounds, `occludes: false`, the 12x16x12 outline and collision, the jar's blockstate/models/texture | `BlockEntangledChalice`, `BlockEntangledChaliceConfig` |
| Block entity | the tank id (`tank`), the mirrored `fluids`, the mirrored amount (`last`), one server tick that reconciles the mirror with the world store and writes it back | `BlockEntityEntangledChalice` |
| World store | `AttachmentType<BTreeMap<String, SharedTank>>` `evilcraft:world_shared_tanks` on the level, and `evilcraft:chalice_next_id` for the id counter | `WorldSharedTankCache`, `WorldSharedTank.TankData` |
| Tank capability | one 4,000 mB tank, every face, in and out | `BlockEntityEntangledChalice.BASE_CAPACITY` |
| Item | the id in `minecraft:custom_data` (`evilcraft:tank`), its tooltip, the placement that puts it on the block entity (and mints an id-less one's id) | `ItemEntangledChalice` |
| Drop | `block_drops` writes the block entity's id onto the dropped chalice | `LootFunctionCopyEntangledChaliceData` |
| Crafting x2 | `evilcraft:crafting_shaped_custom_output_entangled_chalice_new` (a pair, no id) and `_copy` (the center chalice's id, a pair), the jar's two recipe files (bare 26.3 ingredients) | the two `RecipeSerializer...Config` |
| Commands | `/evilcraft chalice <pos>` readout, `/evilcraft blood <pos> <amount>` reaching the shared tank | harness only (upstream has none) |

The rules are [`crate::runtime`]: `tank_name`, `SharedTank`, `reconciled`,
`chalice_transfer`, `next_chalice_id`, `shaped_matches`; the glue is [`crate::chalice`].

### TDD: the red proof (hosted, GitHub run 49945175746)

The slice tree with the five new rules reverted to stubs (`tank_name` empty,
`reconciled` none, `chalice_transfer` unchanged, `next_chalice_id` empty,
`shaped_matches` false) and every test kept, pushed to `test/github-actions-evilcraft`
at `812d624`. The ladder ran:

```
test runtime::tests::a_chalice_click_moves_exactly_the_room ... FAILED
test runtime::tests::a_first_mirror_seeds_the_shared_tank_clamped ... FAILED
test runtime::tests::a_new_chalice_id_is_the_counter_and_saturates ... FAILED
test runtime::tests::a_shaped_pattern_matches_only_its_own_arrangement ... FAILED
test runtime::tests::a_tank_id_names_three_words_and_a_non_number_names_itself ... FAILED
test runtime::tests::an_external_fill_moves_the_shared_tank_by_its_delta ... FAILED
test runtime::tests::another_chalices_write_reaches_this_mirror ... FAILED
test result: FAILED. 109 passed; 7 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

`fmt.log` is `EXIT:0` (an earlier attempt had failed at fmt before the tests, which is not
a red proof; it was re-run). The 109 are the 0.2.23 baseline (108) plus
`a_foreign_fluid_is_left_alone`, which passes against a stub by construction - it is the
boundary a wrong implementation would break.

### Three defects the in-game leg found (all fixed here)

1. **`shaped_matches` matched an EMPTY grid.** The first rule refused only grid cells
   that mismatched a pattern cell, so a consumed grid still matched every pattern and the
   take loop re-crafted until the inventory filled (the hosted leg read 2240 chalices).
   It now checks both directions, as vanilla's `ShapedRecipe.matches` does (every pattern
   cell present and accepted, every other cell empty), pinned by an empty grid, a missing
   ingredient and a stray item in `a_shaped_pattern_matches_only_its_own_arrangement`.
2. **`assemble` must be deterministic for one shown craft.** The menu compares the shown
   result with a re-assembled one before a take
   (`crates/horizon-client/src/menu/crafting_take.rs`, `crafting_result_is_current`), so a
   serializer that minted a fresh id on every call (the jar's `setNextTankID`) had its
   take silently refused. A per-grid mint cache did not help either: the client's
   predicted take and the server's recheck share the handler. The port keeps `assemble`
   deterministic (the `_new` pair carries no id, `_copy` the center chalice's) and mints
   the id on the first placement, stamping the held stack so the pair stays entangled.
3. **An emptied shared tank must stay an entry.** Removing the id made the twin's tick
   read a missing id as "never seen" and re-seed the tank from its own stale mirror; a 0
   mB entry is kept instead.

### The ladder (hosted, GitHub run 50035392431)

| Step | Result | Log |
|---|---|---|
| `cargo fmt --check` | `EXIT:0` | `fmt.log` |
| `cargo test` | **116 passed, 0 failed**, `EXIT:0` | `unit.log` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` | `clippy.log` |
| package x2 (local package duty, bare `cargo horizon-mod`) | `cargo horizon-mod build` twice, `CMP-IDENTICAL`, **338,416 B** sha256 `c6dc37a90c964aa9ea1661941ea77c016ae4600b9e3902c730f0d11a440c3e41`, deployed to the port root, `Cargo.lock` stripped from the archive | this section |
| package check + fits | `evilcraft 0.2.24 (native-mod, format native-1/7ec3f5b46c.../e59da909..., for 26.3)`, `7ec3f5b  made for`, `EXIT:0` | `sdk-check-fits-0.2.24.log` |
| SDK gate | `verify-sdk-package.py evilcraft` -> **1/1 package(s) verified** | job report |
| dialect gate | `check_261_dialect.py evilcraft.hmod`: the five standing offenders only (slice 1's blood-chest `"rolls": 1.0`, slice 19's two dark-ore loot tables - game-proven in AU); this slice's two recipe files are `ok` | job report |

The archive's `Cargo.lock` is stripped after the build: R10 accepts only the previous
release's lock, and an SDK-only package needs none.

### The in-game leg (hosted, GitHub run 50035392431)

`e2e-human.log`: **`PASS` + `EXIT:0`**; the inverted SELFTEST leg was **accepted**
(`SELFTEST=1` -> `FAIL` at phase C + `EXIT:1`, the template's marker `(selftest, must fail)`
printed by the harness). The AZ transcript, verbatim:

```
== AZ: the Entangled Chalice - one tank shared by id (0.2.24) ==
  -- the new recipe: a pair with no id yet --
  recipe entangled_chalice_new.json: crafting_shaped -> {"count": 2, "item": "evilcraft:entangled_chalice", "slot": 200}
    the result reached the inventory (2 evilcraft:entangled_chalice), the grid emptied, and evilcraft:corrupted_tear was consumed
  placed at 205,101,-10: name 'evilcraft:entangled_chalice'
  Entangled Chalice [205, 101, -10]: tank '0' (dusk fern heron), shared 0/4000 mB, saved 0 mB, t=31715
  the placed chalice minted tank id '0'
  -- the copy recipe: the center chalice's id --
  recipe entangled_chalice_copy.json: crafting_shaped -> {"components": "{\"minecraft:custom_data\":{\"evilcraft:tank\":\"0\"}}", "count": 2, "item": "evilcraft:entangled_chalice", "slot": 200}
    the result reached the inventory (3 evilcraft:entangled_chalice), the grid emptied
  copied pair: Player13261 has the following entity data: {components: {"minecraft:custom_data": {"evilcraft:tank": "0"}}, count: 3, id: "evilcraft:entangled_chalice"}
  the copy recipe kept the id '0'
  placed at 205,101,-12: name 'evilcraft:entangled_chalice'
  Entangled Chalice [205, 101, -10]: tank '0' (dusk fern heron), shared 2500/4000 mB, saved 2500 mB, t=32089
  Entangled Chalice [205, 101, -12]: tank '0' (dusk fern heron), shared 2500/4000 mB, saved 2500 mB, t=32101
  the first chalice holds 2500; its twin reads 2500 mB (saved 2500)
  placed at 205,101,-14: name 'evilcraft:entangled_chalice'
  Entangled Chalice [205, 101, -14]: tank '1' (ember ivory umber), shared 0/4000 mB, saved 0 mB, t=32199
  empty-hand click: Entangled Chalice: dusk fern heron (0), 2500/4000 mB
  break: {"block":"minecraft:air","drops":{"evilcraft:entangled_chalice":1},"picked_up":{},"items_left_on_ground":1}
  the dropped evilcraft:entangled_chalice: Player13261 has the following entity data: {components: {"minecraft:custom_data": {"evilcraft:tank": "0"}}, count: 1, id: "evilcraft:entangled_chalice"}
  placed at 205,101,-12: name 'evilcraft:entangled_chalice'
  Entangled Chalice [205, 101, -12]: tank '0' (dusk fern heron), shared 2500/4000 mB, saved 2500 mB, t=32535
  Blood Extractor held: 2500/5000 mB, t=32599.
  Entangled Chalice [205, 101, -12]: tank '0' (dusk fern heron), shared 0/4000 mB, saved 0 mB, t=33428
  the extractor took 2,500 mB; the twin now reads 0 mB
  shot: .../entangled-chalice.png
```

**Fail-capable, four ways.** (1) The `SELFTEST=chalice` branch inverts the twin's
`2,500` equality (the hosted inverted leg is the template's `SELFTEST=1`, phase C,
recorded honestly). (2) The differential: a fresh chalice mints its own id and reads 0
while the pair reads 2,500. (3) The prover's crafting assertions fail on a wrong output id
or count, an unemptied grid or an unconsumed ingredient, and the copy read-back fails if
the id is not copied. (4) The drop/place round trip fails if the loot function or the
placement loses the id, and the extractor step fails if the tank is not the shared one.

Visual: screenshots read-open 3 frame(s), sha256 e5532dad0e48c18dc47107cd9ae532d30bef2d26f3e1af2e11f01992ca8ef220, 1cb4f48df4f626c33b6fb16cd67dc84a3ceeac46689cd937a42c630464fc38b5, 87fd18a05d884d5dfc7314bafe8e138d0e2c84a584ad727f6110f134f4bb5ced, verdict recorded, PNGs deleted
The three frames are dark first-person views in The End; the dark-textured blocks cannot
be positively identified against the dark background at this exposure - no contradiction
with the parsed `ctl` read-backs, but no positive visual identification either. The
verdict text is kept at `ports/_shared/evidence/evilcraft/shots-50035392431/VERDICT.txt`;
the PNGs were deleted locally.

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

### Deviations this slice adds

1. **The id is minted on the first placement**, not at the craft: the crafted `_new` pair
   carries no id until one of it is placed, and that placement stamps the held stack so
   the pair stays entangled (the pin's `assemble` must be deterministic; see the defect
   above). Upstream mints in the serializer.
2. **The shared tank is a level attachment** (saved with the world) instead of upstream's
   `WorldStorage` file; the same contents, the same lifetime.
3. **The tank's display goes to the chat** (broadcast) instead of the clicker's action
   bar: the pin has no per-player message service.
2. **The tank id's display name uses the port's own word list**, so the names differ
   from the jar's (the three-word arithmetic is upstream's).
5. **No autofill** from a carried chalice into the inventory (the `inventory_tick` event
   names no player - the recorded gap).
6. **No BER fluid render and no fill-ratio light** (client render; blood carries no
   light).
7. **The item is not a fluid-handler capability**: blood lives in its `custom_data`
   (`evilcraft:tank`), as the extractor's does.
8. **A pipe's write is reconciled on the tick**, not intercepted: the tank capability is
   the block entity's saved `fluids`, and the tick merges an external delta into the
   shared store (the pin has no per-operation fluid callback).

### Upstream defects fixed

None new. (The internal inconsistency the slice did find is the pin's pure-assemble
contract vs the jar's minting serializer - a platform note, not an upstream EvilCraft
defect. The chalice's own data is consistent.)

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `entangled_chalice` block, item, blockstate, models, texture, lang | **tested** | AZ: crafted, placed at three cells, `ctl block` reads it back |
| the block entity's shared tank and its saved mirror | **tested** | AZ: 2,500 written through one chalice, the twin's `shared` and `saved` both read 2,500 |
| the world-shared store by id | **tested** | AZ: the pair (id 0) reads 2,500, a fresh chalice (id 1) reads 0; the store survives the twin's break |
| `ItemEntangledChalice` id on the item | **tested** | AZ: read off the held stack (`evilcraft:tank`), carried by the drop, restored on placement |
| `_new` crafting serializer | **tested** | AZ prover: 2 chalices, grid emptied, tear consumed |
| `_copy` crafting serializer | **tested** | AZ prover: the center chalice's id on both outputs |
| `copy_entangled_chalice_data` loot function | **tested** | AZ: the survival break drops an item with the id, the replaced chalice reads 2,500 |
| the extractor click (tank both ways) | **tested** | AZ: 2,500 into the extractor, the twin 2,500 -> 0 |
| the empty-hand id display | **tested** | AZ: the chat line names the tank and its 2,500 mB |
| item autofill | not ported | deviation 5 |
| BER fluid render, fill-ratio light | not ported | deviation 6 |

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Changelog for the record (0.2.24, verbatim)

> 0.2.24 - the Entangled Chalice: one four-bucket tank shared by every chalice carrying the
> same id, the id carried on the item and stored in the world. The jar's two special
> crafting files make a pair (a fresh id, minted on the first placement, or the center
> chalice's id copied), the block's own item carries the id through a break, and the
> extractor click moves blood both ways. 116 tests, two identical builds, a hosted leg
> green with a new fail-capable phase AZ and the inverted SELFTEST leg accepted.

## Next slice

**Family:** the chalice's **autofill** - a carried chalice topping up the fluid containers in the player's inventory from its shared tank (`ItemEntangledChalice.autofill`, upstream's `ItemBlockFluidContainer` inventory tick). **Gap line:** this slice's deviation 5, `item autofill | not ported | the inventory_tick event names no player`, and the item's own fluid-handler half (deviation 7). **Why it fits:** `logic` inside tier `deep` - one item Part and one inventory walk, no block, machine or entity. The pin surface is there: `ItemPart::inventory_tick` plus `host.players().acting_player()` (which `blood.rs`'s `Extractor::inventory_tick` already uses), `player.inventory_slots(host)` and `PlayerRef::set_inventory_slot`. **In-game assertion:** give a chalice of an id holding 2,000 mB and an empty extractor, tick once and read `Blood Extractor held: 2000/5000 mB` with the chalice's shared tank at 0; a chalice of another id leaves the extractor empty; `SELFTEST=autofill` inverts the extractor's amount (`EXIT:1`).

## Slice 25 (0.2.25) - the chalice's autofill (2026-12-17)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.25** on top of the published 0.2.21 (0.2.22-0.2.24 are on the open PR
#2686; an Update of our own entry - the registry entry, the PR and the ledger are the
orchestrator's).

### Gate (the tail re-derived from the artefact)

The 0.2.24 tail proposed:

> **Family:** the chalice's **autofill** - a carried chalice topping up the fluid
> containers in the player's inventory from its shared tank (`ItemEntangledChalice.autofill`,
> upstream's `ItemBlockFluidContainer` inventory tick). ... **In-game assertion:** give a
> chalice of an id holding 2,000 mB and an empty extractor, tick once and read
> `Blood Extractor held: 2000/5000 mB` with the chalice's shared tank at 0; a chalice of
> another id leaves the extractor empty; `SELFTEST=autofill` inverts the extractor's amount
> (`EXIT:1`).

Read from the clone (`ports/_shared/upstream/evilcraft`, tag `1.21.1-1.2.100`, commit
`aa81220`), the tail's "tick once -> 2,000" is **wrong**: the transfer is capped per
container per tick, so the assertion was re-derived:

- `core/item/ItemBlockFluidContainer.java:96-101` - the autofill runs only when the block
  is activatable **and** the stack is activated;
- `block/BlockEntangledChalice.java:134-137,140-147,152-154`, `core/helper/ItemHelpers.java:33-46`
  and `RegistryEntries.java:260` - the activation is the `evilcraft:activated` component,
  toggled by a **crouching right-click**;
- `item/ItemEntangledChalice.java:48-67` - the chalice's override walks the **whole extended
  inventory**, fills every non-empty **count-1** fluid container, writes each filled stack
  back to its slot, and loops while the tank has fluid;
- `core/helper/ItemHelpers.java:89-101` (with `GeneralConfig.java:40`, `mbFlowRate = 100`)
  - at most **100 mB per container per tick** (1,000 for buckets), refused while the player
  is using an item, fill `min(maxFill, tank amount)`;
- `item/ItemEntangledChalice.java:98-140` - the item fluid handler's tank **is** the
  world-shared tank, so the autofill drains the shared store.

Corrected in-game assertion: an unactivated chalice moves nothing; a crouching click
activates it; it then fills a carried extractor 100 mB a tick until the shared tank is
empty; a chalice of another id fills nothing while the first id's tank holds blood.

Merge state: PR **#2686** (`Update evilcraft 0.2.24`, branch `submit/evilcraft-0.2.22`) is
**OPEN, not merged** (`gh pr view 2686 --json state,mergedAt` ->
`{"headRefName":"submit/evilcraft-0.2.22","mergedAt":null,"state":"OPEN","title":"Update evilcraft 0.2.24"}`),
the registry `main` head is **0.2.21** (ours), so **0.2.25** is the next unused Update.
Licence `CC-BY-4.0` rank 0 (`licence-gate.py` exit 0), `dispatch-gate.py` exit 0 (OURS on
main -> Update). Author repo `AdLf0208/evilcraft`, branch `test/github-actions-evilcraft`.
Delivered package at the gate: 0.2.24, 338,416 B, sha256 `c6dc37a9…`.

### What is in it

| Half | What | Source |
|---|---|---|
| Activation | the `evilcraft:activated` flag under `minecraft:custom_data`, toggled by a crouching right-click on the held chalice (`ChaliceItem::use_item`) | `BlockEntangledChalice.toggleActivation`, `ItemHelpers.isActivated/toggleActivation` |
| Inventory tick | `ChaliceItem::inventory_tick`: an activated chalice fills every count-1 Blood Extractor the player carries from its shared tank, 100 mB per container per tick, refused while `living.used_item_hand` is set | `ItemEntangledChalice.autofill`, `ItemHelpers.tryFillContainerForPlayer` |
| Rule | `runtime::autofill(active, tank, containers, per_tick)` and `AUTOFILL_PER_TICK = 100` | the same |

The pin surface is the one the tail predicted: `ItemPart::inventory_tick`,
`ItemPart::use_item`, `host.players().acting_player()`, `PlayerRef::{inventory_slots,
set_inventory_slot}`, `LivingRef::used_item_hand` and `EntityRef::is_crouching` - all
stamped at 7ec3f5b.

### TDD: the red proof (hosted, GitHub run 50054726099)

The slice tree with `runtime::autofill` stubbed (the tank and every container unchanged)
and its five tests kept, on `test/github-actions-evilcraft` at `0793e2e`:

```
test runtime::tests::a_chalice_fills_a_container_by_the_tick_rate ... FAILED
test runtime::tests::a_chalice_fills_every_container_it_can_reach ... FAILED
test runtime::tests::a_chalice_stops_when_its_tank_is_empty ... FAILED
test result: FAILED. 119 passed; 3 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

The 0.2.24 baseline is 116; the three boundary tests (`an_inactive_chalice_fills_nothing`,
`a_full_container_takes_nothing`, `a_chalice_never_moves_another_fluid`) pass against an
identity stub by construction - they are the boundaries a wrong implementation breaks.
`fmt.log` `EXIT:0`; the e2e of the unchanged harness was green in the same run, as it
should be (nothing but the tests was red).

### The in-game leg (hosted)

The first hosted legs found two harness bugs of this slice's own (both fixed here, never
in the port's behaviour):

1. the walk read the extractor's blood from `ctl inventory`'s components string, which is
   empty for an extractor with no blood - the message "no Blood Extractor" hid the real
   state. Replaced by the proven `/evilcraft held` readout after selecting the extractor.
2. the walk's tank was refilled while the **previous, full extractor was still carried**:
   it drank the 1,000 mB before the new extractor existed, so the walk looked broken when
   it was the setup. The extractors are now cleared **before** the tank is refilled, and
   the tank is read before and after each walk (`walk[chalice held]: tank 1000 -> 0,
   extractor 1000 mB`, `walk[nothing held]: tank 1000 -> 0, extractor 1000 mB`).

Green run **50107725246** (GitHub-hosted, `ROUTE_DECISION backend=github kind=full
runner_label=ubuntu-24.04`): `e2e-human.log` **PASS + `EXIT:0`**; the inverted SELFTEST=1
leg was accepted (`EXIT:1`). The BA transcript, verbatim:

```
== BA: the chalice's autofill - a carried chalice tops up a carried extractor (0.2.25) ==
  placed at 205,101,6: name 'evilcraft:entangled_chalice'
  Entangled Chalice [205, 101, 6]: tank '2' (fern lumen ivory), shared 4000/4000 mB, saved 4000 mB, t=33146
  the carried twin: ... {components: {"minecraft:custom_data": {"evilcraft:tank": "2"}}, count: 2, id: "evilcraft:entangled_chalice"}
  Blood Extractor held: 0/5000 mB, t=33186.
  Blood Extractor held: 0/5000 mB, t=33220.
  unactivated: the extractor stays 0 mB after twenty ticks
  the activated chalice: ... {"evilcraft:activated": 1b, "evilcraft:tank": "2"} ...
  the crouching click activated the chalice
  Blood Extractor held: 4000/5000 mB, t=33360.
  Entangled Chalice [205, 101, 6]: ... shared 0/4000 mB, saved 0 mB, ...
  Entangled Chalice [205, 101, 6]: ... shared 1000/4000 mB, saved 1000 mB, ...
  Entangled Chalice [205, 101, 6]: ... shared 0/4000 mB, saved 0 mB, ...
  Blood Extractor held: 1000/5000 mB, t=33482.
  walk[chalice held]: tank 1000 -> 0, extractor 1000 mB
  Entangled Chalice [205, 101, 6]: ... shared 1000/4000 mB, saved 1000 mB, ...
  Entangled Chalice [205, 101, 6]: ... shared 0/4000 mB, saved 0 mB, ...
  Blood Extractor held: 1000/5000 mB, t=33592.
  walk[nothing held]: tank 1000 -> 0, extractor 1000 mB
  an extractor the player did not hold took the 1,000 mB too
  Entangled Chalice [205, 101, 6]: ... shared 1000/4000 mB, saved 1000 mB, ...
  placed at 205,101,10: name 'evilcraft:entangled_chalice'
  the other id's twin: ... {"evilcraft:tank": "3"} ...
  the other id's twin: ... {"evilcraft:activated": 1b, "evilcraft:tank": "3"} ...
  Blood Extractor held: 0/5000 mB, t=33824.
  Entangled Chalice [205, 101, 6]: ... shared 1000/4000 mB, saved 1000 mB, ...
```

**Fail-capable, five ways.** (1) The activation gate: 0 mB after twenty ticks while the
placed tank holds 4,000. (2) The end state: the extractor 4,000 and the shared tank 0
(the rate is `runtime`'s, pinned by `a_chalice_fills_a_container_by_the_tick_rate`).
(3) The walk: a fresh extractor fills to exactly 1,000 while the chalice (or nothing) is
held - a fill-the-held-only implementation moves nothing there. (4) The differential: a
chalice of id 3, activated, leaves the extractor at 0 while id 2's tank holds 1,000.
(5) `SELFTEST=autofill` inverts the 4,000 equality in the family run below.

The family inversion, run **50119198960** (a `gh workflow run test-pipeline.yml -f
selftest_name=autofill` on the same branch head, so the template's own inverted leg ran
`SELFTEST=autofill`): the default leg PASS + `EXIT:0` and the inverted leg

```
  (selftest: must fail) asserting the extractor did not take the 4,000 mB
FAIL: SELFTEST flipped: the extractor took the 4,000 mB, as it should
EXIT:1
```

(One intermediate attempt ran on the Sengi tier, run 50075433520, and failed on harness
bug 2 above - not a backend failure; every accepted evidence run is GitHub-hosted.)

### The ladder (hosted, GitHub run 50107725246)

| Step | Result | Log |
|---|---|---|
| `cargo fmt --check` | `EXIT:0` | `fmt.log` |
| `cargo test` | **122 passed, 0 failed**, `EXIT:0` | `unit.log` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` | `clippy.log` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = 1f1b6dab…`, `BUILD_CMP=identical`, 342,412 B, 351 entries | `package-manifest.txt` |
| package check + fits | `evilcraft 0.2.25 (native-mod, format native-1/7ec3f5b46c…/e59da909…, for 26.3)`, `7ec3f5b  made for`, `EXIT:0` | `package-check.log`, `package-fits.log` |
| e2e | **PASS + `EXIT:0`**; inverted `SELFTEST=1` `EXIT:1` | `e2e-human.log` |
| family inversion | `SELFTEST=autofill` FAIL + `EXIT:1` | `e2e-selftest.log` (run 50119198960) |
| SDK gate | `verify-sdk-package.py evilcraft` -> **1/1 package(s) verified**, exit 0 | job report |

The delivered package is the hosted artifact with two packaging corrections (no code
changed; the gate reads `runtime byte-identical`): its packed `Cargo.lock` removed (R10 -
an SDK-only package carries none) and `README.md`/`LICENSE-NOTICE.md` refreshed from the
tree (`prepare` copies neither, so the archive had the author repo's older copies). Final:
**340,532 B**, sha256 `1cabffd7fb4bbbc3410f9fa0ca1ee8d1503116cbe6f011a194e824f0ade845b5`,
350 entries; provenance at `ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.25.txt`.

### Deviations this slice adds

1. Only the Blood Extractor is fillable: the port carries no bucket of blood (blood is a
   tank id, not a world fluid) and no foreign item fluid-handler capability exists at this pin.
2. The glint upstream shows on an activated chalice (`isFoil`) is not carried (cosmetic).
3. The activation flag is the port's NBT under `minecraft:custom_data`, not a registered
   data component (the port's convention for mod data on items).
4. `mbFlowRate` is upstream's default 100; the port has no config to change it.

### Upstream defects fixed

None new. (The tail's "tick once -> 2,000" was a wrong reading of upstream, not an upstream
defect; the 100 mB cap is `GeneralConfig.mbFlowRate`'s default.)

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `evilcraft:activated` component + crouching toggle | **tested** | BA: the toggle read back on the held stack, and the unactivated differential |
| the autofill inventory walk (count-1 containers, 100 mB/tick each) | **tested** | BA: two walks (chalice held, nothing held) each filling an unheld extractor to exactly 1,000 mB; the rate unit-pinned |
| the shared tank as the source | **tested** | BA: shared 4,000 -> 0 over the fill, and the id-3 differential leaves id 2's 1,000 mB untouched |
| item autofill | **tested** | (this slice; 0.2.24's deviation 5 is closed) |
| the activation glint (`isFoil`) | not ported | deviation 2 |
| buckets / foreign fluid containers as autofill targets | not ported | deviation 1 |

Visual: screenshots read-open 4 frame(s), sha256 0fa045a10a1d0eb374e434eee54f5aaa0209f9a54fa2136445f1160b99577f62, c9b920410d0938dc1a0d261f64e82445741f6fb32709931cbda98f84157d38c2, 946a9065cbf59d3962f7d5c1ee842465053606972969930f977db0d2e98a5c0c, 7294aa124b17ebe926a9c8d9290768977cd62fbe066fa5d6fd46acc11fd08272, verdict recorded, PNGs deleted
The frames are dark first-person views in The End; the small dark-textured blocks cannot
be positively identified against the dark background - no contradiction with the parsed
`ctl` read-backs, no positive visual identification. The verdict text is kept at
`ports/_shared/evidence/evilcraft/shots-50107725246/VERDICT.txt`; the PNGs were deleted.
The family-inversion run's frames repeat the same phases from the same package bytes and
are not separately claimed (`shots-50119198960/VERDICT.txt`).

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Changelog for the record (0.2.25, verbatim)

> 0.2.25 - the Entangled Chalice's autofill: a carried chalice tops up every Blood
> Extractor in its bearer's inventory from its shared tank, 100 mB a tick each, once a
> crouching right-click has activated it (upstream's `evilcraft:activated` component).
> 122 tests, two identical hosted builds, a hosted leg green with a new fail-capable
> phase BA, the inverted SELFTEST=1 leg and the SELFTEST=autofill family inversion both
> accepted.

## Next slice

**Family:** the chalice's **item fluid-handler half** - the extractor/pipe routes that
treat the chalice item as a fluid container (upstream's `ItemEntangledChalice.FluidHandler`
is a full `IFluidHandlerItem` over the shared tank, so any mod's container interaction with
the *item* moves blood). **Gap line:** this slice's deviation 1 (`only the extractor is
fillable`) and slice 24's deviation 7 (`the item is not a fluid-handler capability`). **Why
it fits:** `logic` inside tier `deep` - the item Part plus the pin's item fluid-handler
helper, no block or entity. The pin surface to check first: `item_fluid_handler` at
7ec3f5b (slice 1 recorded that the item fluid helpers carried only water and lava - API
147 - so the gate is whether an arbitrary tank id can be exposed, and a `blocked(<symbol>)`
stop is the honest shape if it cannot). **In-game assertion:** give a chalice of an id
holding 1,000 mB, put it through the same container interaction the extractor uses
(a pipe or a right-click exchange), and read the moved blood out of the shared tank in
`/evilcraft chalice <pos>`; a chalice of another id moves nothing; `SELFTEST=chalicehandler`
inverts the moved amount (`EXIT:1`).

## Slice 26 (0.2.26) - the chalice item as a fluid container (2026-12-18)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.26** on top of the merged 0.2.25 (registry `main` head is 0.2.25, PR #2735
merged 2026-12-17; no open evilcraft PR - an Update of our own entry, and the registry
entry, the PR and the ledger are the orchestrator's).

### Gate (the tail re-derived from the artefact)

The 0.2.25 tail proposed:

> **Family:** the chalice's **item fluid-handler half** - the extractor/pipe routes that
> treat the chalice item as a fluid container (upstream's `ItemEntangledChalice.FluidHandler`
> is a full `IFluidHandlerItem` over the shared tank, so any mod's container interaction with
> the *item* moves blood). **Gap line:** this slice's deviation 1 (`only the extractor is
> fillable`) and slice 24's deviation 7 (`the item is not a fluid-handler capability`). ...
> **In-game assertion:** give a chalice of an id holding 1,000 mB, put it through the same
> container interaction the extractor uses (a pipe or a right-click exchange), and read the
> moved blood out of the shared tank in `/evilcraft chalice <pos>`; a chalice of another id
> moves nothing; `SELFTEST=chalicehandler` inverts the moved amount (`EXIT:1`).

Read from the clone (`ports/_shared/upstream/evilcraft`, tag `1.21.1-1.2.100`, commit
`aa81220`), the parts:

- `block/BlockEntangledChalice.java:103-106` - `useItemOn` first calls
  `FluidUtil.interactWithFluidHandler(pPlayer, pHand, pLevel, pPos, Direction.UP)` and
  answers SUCCESS when it moved something, before the chalice's own click logic;
- `item/ItemEntangledChalice.java:48-67` - `FluidHandler extends
  FluidContainerItemWrapperWithSimulation` with the block's capacity: `getFluid()` is
  `WorldSharedTankCache.getTankContent(getTankID())`, `setFluid` writes the same cache,
  `setContainerToEmpty` empties it - the item stack itself is never rewritten by a
  fill/drain;
- `item/ItemEntangledChalice.java:98-140` - `getTankID` reads the id component
  (`:126-129`), and the tank of the handler is the world-shared one;
- `core/fluid/FluidContainerItemWrapperWithSimulation.java:15-75` - the wrapper is a
  normal `IFluidHandlerItem` (`fill`/`drain`/`getFluidInTank`/`getTankCapacity`) with one
  tank; the simulate dance is upstream's workaround for `FluidUtil` probing a copy.

The tail's "another id moves nothing" is **wrong** and is corrected here: the handler is
keyed by the **item's own id**, so a chalice of another id clicked on a filled block takes
that block's blood into *its own* tank (the `WorldSharedTankCache` entry of its id). What
stays untouched is the first id's tank. Re-derived in-game assertion: a chalice item of an
id holding 1,000 mB, right-clicked on a chalice block of another id, moves the 1,000 into
that block's tank and its own id then reads 0; the reverse click fills it back; a third
id's chalice takes the block's blood into its own tank while the first keeps its 1,000;
`SELFTEST=chalicehandler` inverts the first moved amount (`EXIT:1`).

**Pin surface (checked first, as the tail asked):** the game's own `ITEM_FLUIDS` provider
carries only its three buckets (water and lava; API 147), but a mod answers the same
capability key with its own handler through `Registrar::item_capability` - that is the
surface this slice uses, so there is **no `blocked(<symbol>)` stop**. The other stamped
items: `Registrar::declare_fluid`, `fluid_util::interact_with_handler`,
`ResourceHandler<FluidResource>` (`size/resource/amount/capacity/insert/extract`),
`FluidStack::new`, `Host::fluid_key`, `ItemPlace::stack`, `FLUIDS`.

Merge state: registry `main` head **0.2.25** (ours); PR **#2735** (`Update evilcraft
0.2.25`) **MERGED 2026-12-17T19:21:32Z** (`gh pr view 2735 --json state,mergedAt` ->
`{"headRefName":"submit/evilcraft-0.2.25","mergedAt":"2026-12-17T19:21:32Z","state":"MERGED","title":"Update evilcraft 0.2.25"}`);
no open evilcraft PR; **0.2.26** is the next unused Update. Licence `CC-BY-4.0` rank 0
(`licence-gate.py` exit 0), `dispatch-gate.py` exit 0 (OURS on main -> Update). Author repo
`AdLf0208/evilcraft`, branch `test/github-actions-evilcraft`. Delivered package at the
gate: 0.2.25, 340,532 B, sha256 `1cabffd7…`.

### What is in it

| Half | What | Source |
|---|---|---|
| Fluid declaration | `r.declare_fluid("blood")`: `evilcraft:blood` is a tank-only fluid, so an arbitrary tank id resolves as a `FluidResource` (the pin's water/lava-only default is the *game's* bucket provider, not a mod's) | `ItemEntangledChalice.FluidHandler` returning blood stacks |
| Item capability | `r.item_capability(&ITEM_FLUIDS, "evilcraft:entangled_chalice", ...)` answering with `ChaliceFluidHandler`, one tank over the world-shared store: `resource`/`amount`/`capacity` read it, `insert`/`extract` write it; the stack is never rewritten | `ItemEntangledChalice.FluidHandler` over `WorldSharedTankCache` |
| Block click | `Chalice::use_item_on` runs `fluid_util::interact_with_handler` with the block's `FLUIDS` capability before the extractor path | `BlockEntangledChalice.useItemOn:103` |
| Rule | `runtime::{handler_insert, handler_extract}` with `CHALICE_TANK` | `IFluidHandlerItem` one-tank semantics |

### TDD: the red proof (hosted, GitHub run 50140969120)

The slice tree with `runtime::{handler_insert, handler_extract}` stubbed (identity, 0 moved)
and the six tests in place, on `test/github-actions-evilcraft` at `157e9dd`:

```
test runtime::tests::a_chalice_handler_fills_an_empty_shared_tank ... FAILED
test runtime::tests::a_chalice_handler_insert_is_bounded_by_the_tanks_room ... FAILED
test runtime::tests::a_chalice_handler_never_overfills ... FAILED
test runtime::tests::a_chalice_handler_refuses_another_fluid ... FAILED
test runtime::tests::a_chalice_handler_extracts_what_it_holds ... FAILED
test result: FAILED. 123 passed; 5 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

The assertions (not compile errors) were the failures, e.g.
`left: SharedTank { fluid: "evilcraft:blood", amount: 0 } right: ... amount: 1000`.
The 0.2.25 baseline is 122; `a_chalice_handler_extract_refuses_another_fluid` passes
against an identity stub by construction (it asserts nothing moves). The e2e was
skipped by the `needs: ladder` gate, as it should be.

### The in-game leg (hosted)

Four hosted legs were needed; each is recorded because every one of them taught the
port something:

1. **50145455955** (red): the first BB click left the block's tank at **2,000**, not
   1,000. The item handler had moved 1,000 correctly; the chalice block's mirror
   reconciliation then **applied the same external delta twice**: it copied the mirror
   into the store but never recorded the mirror as seen (`last`), so the next tick added
   the delta again. Fixed in `runtime::reconciled`'s contract (the second value is now
   the mirror's settled amount, persisted as `last` every tick) with
   `an_external_write_is_counted_once`.
2. **50155748537** (red): the first move now read exactly 1,000, and the reverse click
   stayed at 1,000. A diagnostic run (**50166368532**) dumped the block entity:
   `{last: 1000, tank: "5", fluids: [{Amount: 0, Fluid: "minecraft:empty"}]}` - a drained
   block writes `minecraft:empty`, and the foreign-fluid guard read that as another
   mod's fluid, refusing to drain the store. Fixed by treating an amount-0 mirror as our
   own empty, with `an_emptied_mirror_drains_the_shared_tank`.
3. **50192420948** (green, backend groundbox): ladder + full e2e PASS, inverted
   `SELFTEST=1` leg `EXIT:1`. The BB transcript, abbreviated:

```
== BB: the chalice item is a fluid container - its one tank is the shared store (0.2.26) ==
  Entangled Chalice [207, 101, -6]: tank '4' ..., shared 1000/4000 mB, saved 1000 mB
  Entangled Chalice [207, 101, -4]: tank '5' ..., shared 0/4000 mB, saved 0 mB
  Entangled Chalice [207, 101, -6]: ... shared 0/4000 mB, saved 0 mB
  Entangled Chalice [207, 101, -4]: ... shared 1000/4000 mB, saved 1000 mB
  after the click: id '4' 0 mB, id '5' 1000 mB
  [B after the item gave 1,000] ... {last: 1000, tank: "5", fluids: [{Amount: 1000, Fluid: "evilcraft:blood"}]}
  [B after the reverse click] ... {last: 0, tank: "5", fluids: [{Amount: 0, Fluid: "minecraft:empty"}]}
  Entangled Chalice [207, 101, -4]: ... shared 0/4000 mB, saved 0 mB
  Entangled Chalice [207, 101, -6]: ... shared 1000/4000 mB, saved 1000 mB
  Entangled Chalice [207, 101, -2]: tank '6' ..., shared 1000/4000 mB, saved 1000 mB
  the third id '6' took the 1,000 mB; '4' still holds its own 1,000
```

4. **The family inversion**: the first dispatch (**50197194962**) died early in the
   *default* leg on the unrelated flaky bow-kill phase Q (`FAIL: a bow kill filled 0 mB,
   expected at least 100`) before the inverted leg ran - no family verdict, recorded as
   a flake, not a backend failure. The re-run **50200441379** (GitHub-hosted,
   `ROUTE_DECISION backend=github kind=full`) was green with the inverted leg

```
  (selftest: must fail) asserting the item did not give its 1,000 mB
FAIL: SELFTEST flipped: the item gave the 1,000 mB, as it should
EXIT:1
```

**Fail-capable, four ways.** (1) The main move: the block's tank goes 0 -> 1,000 while the
item's id goes 1,000 -> 0; without the item capability nothing moves. (2) The reverse
move: the block goes back to 0 and the item to 1,000. (3) The id keying: a third id's
chalice takes the block's blood into its own tank while the first id's 1,000 is untouched
- a handler that ignored the stack's id could not produce this. (4) The family inversion
above inverts the first amount (`EXIT:1`).

### The ladder (hosted, groundbox run 50192420948)

| Step | Result | Log |
|---|---|---|
| `cargo fmt --check` | `EXIT:0` | `fmt.log` |
| `cargo test` | **130 passed, 0 failed**, `EXIT:0` | `unit.log` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` | `clippy.log` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = daa5f2ce…`, `BUILD_CMP=identical`, 345,714 B | `package-manifest.txt` |
| package check + fits | `evilcraft 0.2.26 (native-mod, format native-1/7ec3f5b46c…/e59da909…, for 26.3)`, `7ec3f5b  made for`, `EXIT:0` | `package-check.log`, `package-fits.log` |
| e2e | **PASS + `EXIT:0`**; inverted `SELFTEST=1` `EXIT:1` | `e2e-human.log` |
| family inversion | `SELFTEST=chalicehandler` FAIL + `EXIT:1` | `e2e-selftest.log` (run 50200441379) |
| SDK gate | `verify-sdk-package.py evilcraft` -> **1/1 package(s) verified**, exit 0 | job report |

The hosted artifact is **345,714 B**, sha256
`daa5f2ce8be53be42c1887a83a8bfb124dba2197dff8821df3fee45aaac98767` (`gh-slice.sh mirror`
verified it against `package-manifest.txt`). The delivered package is that artifact with
the same two post-mirror packaging corrections 0.2.25 needed (no code changed; the gate
reads `runtime byte-identical`): the packed `Cargo.lock` removed (R10 - an SDK-only
package carries none) and `README.md`/`LICENSE-NOTICE.md` refreshed from the tree
(`prepare` copies neither, so the archive had the author repository's older copies).
Exactly three entries changed; the other 348 are byte-identical. Final delivered:
**344,063 B**, sha256
`d041c12a046f084baca412c8846758625969161b106ab6879f49aeb97259e0df`; provenance at
`ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.26.txt`.

### Deviations this slice adds

1. An empty shared tank takes **blood only** from the item side: the pin has no
   `FluidKey` -> id read (`KeysHost::fluid_key_id` is a hidden backend method), so the
   port can name only the one fluid it declares. A tank already holding any registered
   fluid still fills and drains normally.
2. No one-container split: the item stack is never rewritten (the tank is world data),
   so a stacked chalice moves the tank whole; upstream splits one container off.
3. The chalice item answers `ITEM_FLUIDS`; the other carried containers (the extractor)
   keep their `minecraft:custom_data` tank (the campaign's tank-id convention).

### Port defects found and fixed

1. `reconciled` copied an external mirror delta into the store but did not record the
   mirror as seen, so the next tick applied the same delta again (measured in game:
   1,000 read as 2,000). Now the mirror's settled amount is persisted as `last`.
2. The foreign-fluid guard treated a drained mirror (`minecraft:empty`, amount 0) as
   another mod's fluid and refused to drain the store. Now only a non-empty foreign
   fluid is left alone.

### Upstream defects fixed

None new. (Both defects above are the port's own, not EvilCraft's; upstream's
`WorldSharedTankCache` handler has no mirror to reconcile.)

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `ItemEntangledChalice.FluidHandler` (item tank over the shared store) | **tested** | BB: 1,000 moved into the clicked block, 0 left on the item, back again; unit `a_chalice_handler_*` |
| `BlockEntangledChalice.useItemOn`'s `FluidUtil` interaction | **tested** | BB: three right-clicks (give, take back, third id) |
| foreign fluid refused by the item tank | **tested** | unit `a_chalice_handler_refuses_another_fluid`, `a_chalice_handler_extract_refuses_another_fluid` |
| the extractor as an `ITEM_FLUIDS` container | not ported | deviation 3 (its tank stays in `custom_data`) |
| a foreign fluid starting an empty shared tank from the item | not ported | deviation 1 |

Visual: screenshots read-open 5 frame(s), sha256 bf6e8175f7f8e9d6462cec8341ee266b031adf8385939fa07895e46df1ef0d07, 6b0eb0565ba4c4e39e59c964195808ecf9b944a716fb11617e034e71fb02d2b8, 4ebbd4810f79eca0794e68f41459c0fadff9007d3b2ff5bcfeebeda81d748bbf, 6740e29f337c4322452f908c691175944f94d0c81febb7b00c9feba8df325618, 5a098cab77863004d3d578b4482342eaa17584b9f01204e2d11655c27c15a8ec, verdict recorded, PNGs deleted
The frames are dark first-person views in The End; the chalice shapes and the infuser
readout are visible, and each frame's chat overlay agrees with its parsed assertion
(chalice-handler: the three BB readouts; chalice-autofill: the BA differential;
entangled-chalice: the AZ 2,500 fill and drain; the brick and gem-block frames show their
blocks). The blocks cannot always be positively identified against the dark background -
no contradiction with the parsed read-backs. The verdict text is kept at
`ports/_shared/evidence/evilcraft/shots-50192420948/VERDICT.txt`; the PNGs were deleted
(and the failed runs' residuals swept into
`ports/_shared/evidence/SCREENSHOT-HASHES.txt`).

CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-2vcpu-ubuntu-2404); single backend: no other backend tried

(The family inversion re-run 50200441379 was dispatched separately by the router on
`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`; no backend was tried
and then replaced by another - the earlier family attempt failed on a flaky game phase,
not on the backend.)

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Changelog for the record (0.2.26, verbatim)

> 0.2.26 - the Entangled Chalice item is a fluid container: it answers the pin's
> item-fluid-handler capability with one tank over its world-shared store (upstream's
> `ItemEntangledChalice.FluidHandler`), and a chalice block's click moves blood between a
> held chalice and the block's tank as it does for any container. The shared-tank mirror
> now counts an external write once and follows a drained tank down. 130 tests, two
> identical hosted builds, a hosted leg green with a new fail-capable phase BB, and both
> the inverted SELFTEST=1 leg and the SELFTEST=chalicehandler family inversion accepted.

## Next slice

**Family:** the chalice's **client half** - the BER fluid render (the tank's level drawn in
the chalice's bowl) and the fill-ratio light. **Gap line:** slice 24's deviation 6
(`BER fluid render, fill-ratio light | not ported`) - the last chalice gap. **Why it fits:**
`client` inside tier `deep` - a render Part and a light read, no new mechanics. The pin
surface to check first: the render hooks (`native_world_drawn`/`native_visuals`) and
`BlockPart::light` emission for a block state; if the fill-ratio light has no block-state
writer at the pin, a `blocked(<symbol>)` stop is the honest shape. **In-game assertion:** a
chalice with 2,000 mB in its tank renders its bowl half full in an `--offscreen` frame
(read-open against a 0 mB frame: the fluid quad's height differs), and a light query on the
filled block reads the fill-ratio value while an empty one reads 0.

## Slice 27 (0.2.27) - the chalice's BER fluid render; the fill-ratio light re-gated (2026-12-19)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.27** on top of the merged 0.2.26 (registry `main` head 0.2.26, ours; no open
evilcraft PR - an Update of our own entry; the registry entry, the PR and the ledger are the
orchestrator's).

### The gate

- `licence-gate.py evilcraft` -> `evilcraft: CC-BY-4.0  status=ported -> dispatchable`, exit 0.
- `dispatch-gate.py evilcraft` -> `OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head 0.2.26 (ours, sha `d041c12a...`); `gh pr list --state open --search evilcraft` -> none;
  **0.2.27 unused**.
- Delivered package at the gate: 0.2.26, 344,063 B, sha256
  `d041c12a046f084baca412c8846758625969161b106ab6879f49aeb97259e0df`; manifest already 0.2.27.
- Author repo `AdLf0208/evilcraft`, branch `test/github-actions-evilcraft`.

### The gap this slice closes, and why this family

Slice 24's deviation 6 and its coverage row:

> **No BER fluid render and no fill-ratio light** (client render; blood carries no light).

> | BER fluid render, fill-ratio light | not ported | deviation 6 |

It is the last chalice gap, and it is a `client` family inside tier `deep` (a render Part and a
light read; no new mechanics).

### Pin surface (checked first)

- **The BER:** `BlockEntityPart::block_entity_submit` is stamped, with `BlockEntityDrawContext`
  (`cube`, `quad`, `light`, `partial`, `model`, ...) drawing under the block's pose. No
  `blocked(<symbol>)` stop.
- **The render's input:** `BlockEntityPart::block_entity_update_tag` +
  `ModBlockEntityView::set_client_update_fields` + `Host::block_entity_sync`: the client copy of the
  tank mirror.
- **The light:** `BlockPart::light_emission` (part:block), `BlockProperties.dynamic_light` and
  `LevelRef::check_light` all exist at this pin. The surface is there - but see below.

### The light half - why it is recorded, not drawn

Upstream `BlockEntangledChalice.getLightEmission`:

```java
return (int) Math.min(15, tank.getFillRatio() * fluidType.getFluidType().getLightLevel());
```

Blood's `FluidType` is built by CyclopsCore's `getDefaultFluidProperties` and EvilCraft's
`BloodConfig` sets no light level on it (`fluid/BloodConfig.java`, read: density, viscosity,
temperature, rarity, description id, boating, hydration and sounds only); NeoForge's
`FluidType.Properties` default light level is **0**. So the formula is identically 0 for this
mod's only fluid, and the pin has no fluid light-level read anyway
(`FluidKey` exposes no properties). A `light_emission` Part would always answer 0 and the
assertion "filled reads the fill-ratio value, empty reads 0" would be `0 == 0` - it cannot fail,
and the parity rule forbids recording it. Recorded as
**`blocked(no-observable-light-value)`**: no invented brightness, no dead Part.
(`dynamic_light` is not declared on the chalice either, for the same reason: a declaration with
no behaviour is dead content.)

### What is in it

| Half | What | Source |
|---|---|---|
| Rule | `runtime::chalice_surface(amount, capacity) -> Option<f32>`: `min(0.95, amount / capacity) * 0.1875 + 0.8125`, `None` at 0 - the height in blocks of the drawn surface | `RenderBlockEntityEntangledChalice` (the same formula as the dynamic model's `getFluidQuads`) |
| BER | `Chalice::block_entity_submit`: one up-facing surface spanning the bowl, from (3,13,3) to (13, 16 x height, 13), `evilcraft:block/blood_still` with the full-sprite UV, white tint (the default fluid tint); nothing when the mirror is empty | `RenderBlockEntityEntangledChalice` |
| Client data | `Chalice::block_entity_update_tag` sends `tank`/`fluids`/`last`; the tick's own write (no block change) is sent with `set_client_update_fields` + `block_entity_sync` when the mirror moves | `BlockEntity.getUpdateTag` |
| Readout | `/evilcraft chalice <pos>` now ends `surface <texels> texels` (the drawn height x 16) | harness only |
| Frames | `tools/e2e.sh` phase BC + `tools/fluid_frames.py` | harness only |

### TDD: the red proof (hosted, run 50373390317)

The slice tree with `chalice_surface` stubbed to `None` and the three tests in place:

```
test result: FAILED. 131 passed; 2 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

Only the two tests a `None` stub breaks: `a_chalice_surface_rises_with_its_fill` and
`a_chalice_surface_stops_at_the_ratio_cap`. The third, `a_chalice_draws_nothing_with_an_empty_tank`,
passes against the stub by construction (it is the boundary a wrong implementation breaks); the 0.2.26
baseline is 130. `fmt.log` is `EXIT:0`; the e2e job was skipped by the `needs: ladder` gate.

### Green (hosted, run 50440648490, Groundbox-managed runner)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **133 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = 701a2761...`, `BUILD_CMP=identical`, 351,973 B |
| check + fits | `evilcraft 0.2.27 (native-mod, format native-1/7ec3f5b46c.../e59da909..., for 26.3)`, `7ec3f5b  made for`, `EXIT:0` |
| e2e | **PASS + `EXIT:0`** (phase BC included) |
| inverted `SELFTEST=1` | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 52 ticks (damage 218)`, `EXIT:1` |
| SDK gate | `verify-sdk-package.py evilcraft` -> 1/1 package(s) verified |

The same package bytes were built by three hosted runs (50424281115, 50429530380, 50440648490:
351,973 B, `701a2761...` each), so the two-build equality is repeatable across machines.
Delivered after the single post-mirror correction: the packed `Cargo.lock` removed (R10). Final:
**349,318 B**, sha256
`66c872667f1fcf5f72c2ccc25a84c829b60f4765b1560b989f687c9e9a3e7030`; provenance
`ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.27.txt`.

### The in-game leg (hosted, run 50440648490)

Phase BC, verbatim from `e2e-human.log`:

```
== BC: the chalice's BER - the tank's level drawn in its bowl (0.2.27) ==
  placed at 230,101,-40: name 'evilcraft:entangled_chalice'
  shot: .../ber-0-empty.png
  Entangled Chalice [230, 101, -40]: tank '7' (kelp birch yarrow), shared 0/4000 mB, saved 0 mB, surface none texels, t=34669
  shot: .../ber-0-half.png
  Entangled Chalice [230, 101, -40]: tank '7' (kelp birch yarrow), shared 2000/4000 mB, saved 2000 mB, surface 14.500 texels, t=34715
  shot: .../ber-0-full.png
  Entangled Chalice [230, 101, -40]: tank '7' (kelp birch yarrow), shared 4000/4000 mB, saved 4000 mB, surface 15.850 texels, t=34761
  half_top=340 half_pixels=1974
  full_top=323 full_pixels=4251
  the drawn surface: 14.500 texels at 2,000 mB (row 340), 15.850 at 4,000 mB (row 323)
```

**Fail-capable, four ways.** (1) The inverted `SELFTEST=1` leg (`EXIT:1` above) is the harness
counterfactual. (2) The frame parser **really failed once**: run 50434043983, `FAIL: the full
tank's surface row 255 is not above the half tank's 255` - the assertion is not vacuous. (3)
The differential inside the frames: 0 mB shows no surface at all, 2,000 and 4,000 do, and the
full one sits above the half (row 323 vs 340); a BER that drew nothing or a fixed height fails.
(4) The readout's parsed `surface` value is the formula's own answer, independent of the pixels.

### Three runs that taught the harness (all preserved)

1. **50424281115** (GitHub): failed in AX, `the block unpacked into 14 Dark Gems, expected 9` -
   five gems from the dark-ore phase lay on the floor and `ctl collect` picked them up. AX now
   asserts the **delta** it unpacks (`GEMS_BEFORE`/`GEMS_AFTER`).
2. **50429530380** (Groundbox): e2e green, but the read-open showed the BER frames were **not**
   about the bowl: the held chalice item has no resolvable item texture (a pre-existing cosmetic
   gap) and its untextured model filled the view, and the growing chat overlay supplied the
   changed rows. The phase now takes the item out of the hand, hides the HUD (F1) and aims with
   `ctl look-at`. This is a **false pass caught by the frame read-open**, not by the parser.
3. **50434043983** (GitHub): `half_top=255 full_top=255` - a background chalice of an earlier
   phase animated in both frames. The phase now builds its own platform at 230,101,-40, far from
   every earlier chalice, and the parser reads only the central window around the aimed bowl.

### Harness facts learned here

1. **`ctl key f1 tap` hides the HUD** (chat, crosshair, hotbar, tutorial box) for a screenshot;
   the world keeps rendering. `ctl key f1 tap` again restores it.
2. **The held item is drawn even under a view-only camera**, and the chalice item's model has no
   resolvable item texture (its hotbar icon is the missing-texture checker): select an empty
   hotbar slot before any screenshot whose pixels matter.
3. **`ctl look-at <x> <y> <z>` with a computed centre aims exactly**; `place_chalice`'s
   `$BC_Z.5`-style concatenation is wrong for a negative cell (the stain slice's lesson, paid
   again here in the comment only).
4. **A screenshot assertion must read a window that contains only the subject**: the full-frame
   diff passed on chat text before the window was tightened.

### Deviations this slice adds

1. **The BER draws one up-facing surface**, not upstream's full `renderFluidContext` (which
   also sets brightness from the fluid's light and the fluid's tint). Blood's light level is 0
   and its tint is the default white, so the drawn result is the same; the pin's `cube` takes
   the sprite, the UV and the tint, not a per-vertex light.
2. **The dynamic block model's fluid quads are not carried separately.** Upstream has two
   drawers of the same formula (the BER and the baked model's `getFluidQuads`); the port draws
   the one surface from the block entity Part, which is what both compute.
3. **The light is not drawn**: `blocked(no-observable-light-value)` (above).

### Upstream defects fixed

None new. (The earlier slices' list stands.)

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `RenderBlockEntityEntangledChalice` (the tank's level in the bowl) | **tested** | BC: frames at 0/2,000/4,000 mB read-open - empty, half, higher full; rows 340 vs 323 |
| the dynamic model's fluid quads (same formula) | **tested** (deviation 2) | the unit test pins the formula both use |
| the client copy of the mirror (`getUpdateTag`) | **tested** | BC draws from it; the tick's `set_client_update_fields` path is what sends a moved mirror |
| fill-ratio light (`getLightEmission`) | blocked(no-observable-light-value) | blood's `FluidType` light level is 0, so every fill reads 0 and no assertion can fail |

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 8 frame(s), sha256 678660ea2ce83f94804c3abbeb7f2108a067422af3a50be8396fa4d3d3edb06d, f40423aa893e1f28a8bb6d316ceb65a871581fba9bd17c509f6805fd743a652e, 21af360a28ab57f5de898c08cd08bed2367171cc85e815af6f51e4867082a5f0, 71c7cd2dc1d94cedf01209eba503216a38f9448ff0ca21c18155a9065b1db410, a476eb6f23dd42135a5470ae96c29c79d28a3823d9b0f664a3f4266926336710, a9b7752c4fd11dc9e7d53105cb82f3bc024bfc2c0dc936cb6377d604350da311, 0866250d9e894b16c985331bb5fbe24c712e8ca807346ed154d3509cba0bb639, cd9323808d39f6e78130d144345bc5cca35291843b4d1f528ebe30e40a38da69, verdict recorded, PNGs deleted
The eight frames of run 50440648490 were read one by one: the three BER frames show the bowl empty at 0 mB, a red surface below the rim at 2,000 and a higher one at 4,000; the other five agree with their phases' parsed readouts (BA's activated chalice, BB's three ids, AX's 7,750 mB infuser, AZ's 2,500 fill and drain). Verdict text kept at `ports/_shared/evidence/evilcraft/shots-50440648490/VERDICT.txt`; the PNGs were deleted.

CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-2vcpu-ubuntu-2404); single backend: no other backend tried

(The earlier failed legs were routed separately - 50424281115 and 50434043983 on GitHub-hosted, 50429530380 on Groundbox - but no backend was tried and then replaced because of a backend failure: each red run failed on this port's own harness, and the final run's backend was chosen by the router's queue state.)

### Changelog for the record (0.2.27, verbatim)

> 0.2.27 - the Entangled Chalice draws its tank in its bowl: the block entity renderer draws
> the fluid surface at upstream's formula (min(0.95, amount/capacity) * 0.1875 + 0.8125), fed by
> the client copy of the mirror the tick now syncs. The fill-ratio light stays
> blocked(no-observable-light-value): blood's fluid type has light level 0, so upstream's
> formula is identically 0 and no assertion could fail. 133 tests, two identical hosted builds,
> a hosted leg green with a new fail-capable phase BC, and the inverted SELFTEST leg accepted.

## Slice 28 (0.2.28) - the Environmental Accumulator (2026-12-19)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.28** on top of the merged 0.2.27 (registry `main` head 0.2.27, ours; no open
evilcraft PR - an Update of our own entry; the registry entry, the PR and the ledger are the
orchestrator's).

### The gate

- `licence-gate.py evilcraft` -> `evilcraft: CC-BY-4.0  status=ported -> dispatchable`, exit 0.
- `dispatch-gate.py evilcraft` -> `OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head 0.2.27 (ours, sha `66c87266...`); `gh pr list -R horizon-rust/horizon-mods
  --state open --search evilcraft` -> none; **0.2.28 unused**.
- Delivered package at the gate: 0.2.27, 349,318 B, sha256
  `66c872667f1fcf5f72c2ccc25a84c829b60f4765b1560b989f687c9e9a3e7030`; manifest at the gate 0.2.27.
- The carried jar re-read at the gate: `evilcraft-1.21.1-neoforge-1.2.100.jar`, sha256
  `48843165e7b4d4ecb2bd3b854c272305d60469a5409e8f35f47f5f15e2a6db20`; its accumulator entries:
  the block's blockstate/model/item model/three block textures, `weather_container` and
  `environmental_accumulation_core` item models/textures, the two blocks' loot tables, and the
  seven `data/evilcraft/recipe/environmental_accumulator/*.json` files.

### The brief vs the artefact

The brief describes the family as "a block entity with slots and a tank" and asks for an
assertion "its tank rose by exactly the recipe's amount in rain and by nothing in clear
weather". The artefact says otherwise:

- `BlockEntityEnvironmentalAccumulator` extends `BlockEntityBeacon`: **one internal item
  slot, no tank**. It scans the dropped item entities in the cell above itself, takes one
  whose recipe matches the level's weather, carries it for the recipe's duration, drops the
  assembled product and **changes the level's weather** to the recipe's output; a cooldown
  follows and each one raises `degradation`.
- the **tank** machine is the other block, `sanguinary_environmental_accumulator`
  (`BlockEntitySanguinaryEnvironmentalAccumulator`: two slots, a virtual tank over eight
  surrounding blood tanks, a menu and a screen) - and it **drains** blood; nothing makes its
  tank rise in rain.

So this slice ports the block the brief names as the artefact defines it, and the in-game
differential is the weather the machine really reads: the same dropped Weather Container is
captured as `CLEAR` in clear weather (and brings rain), as `RAIN` in rain (and clears the
sky), and as `LIGHTNING` in a thunderstorm (and leaves rain), with `SELFTEST=accumulator`
inverting the first captured type. The tank half of the brief is the sanguinary variant,
which is the `## Next slice` below. (The brief's own gap line listed
`environmental_accumulator` among the unported machinery; the artefact's machine is what
was ported.)

### Pin surface (checked first)

- The tick: `block_entity_tick`, `block_entity_ticks`, `block_entity_part`,
  `block_entity_type` - the same declarations the other five machines use.
- The beam's items: `LevelRef::entities_in` + `Host::item_entity` + `ItemEntityRef::stack`
  (`set_stack` to shrink) and `EntityRef::discard` to take one (`actuallyadditions`' collector
  proves the same route at this pin).
- The product: `LevelRef::spawn_item(x, y, z, stack, pickup_delay)` (`actuallyadditions`'
  breaker/placer uses it).
- The weather: `LevelRef::is_raining` / `is_thundering` (the booleans `WeatherType.isActive`
  reads) and `LevelRef::set_weather` (the pin's only weather write; `rootsclassic` uses it).
- The recipes: `register_recipe_type` + `register_raw_recipe_serializer` (the infuser's own
  two lines) and `Host::recipes_of_type`.
- The analogue output: `has_analog_output` / `analog_output` through the slice-12 cache.
- No `blocked(<symbol>)` stop for the core loop.

### What is in it

| Half | What | Source |
|---|---|---|
| Block | `evilcraft:environmental_accumulator`: template `minecraft:iron_block`, hardness 50, resistance 6,000,000, the jar's blockstate, element model, item model and three textures | `BlockEnvironmentalAccumulatorConfig` |
| Item | `evilcraft:environmental_accumulation_core`, the block's drop, and `evilcraft:weather_container` with its type line | jar loot table, `ItemWeatherContainer` |
| Recipe type | `evilcraft:environmental_accumulator`, the full serializer codec (`input_item` item or tag, `input_weather`, `output_item` + `count` + `components`, `output_weather`, `duration`, `cooldown_time`, `processing_speed`) | `RecipeEnvironmentalAccumulator`, `RecipeSerializerEnvironmentalAccumulatorAbstract` |
| Recipes | the jar's three weather-container files, byte for byte | `data/evilcraft/recipe/environmental_accumulator/` |
| Machine | the four-state clock (`idle -> processing -> finished -> cooldown`), the beam scan and one-item consume, the product drop at +2.5, the weather flip on completion, the saved recipe id and degradation counter | `BlockEntityEnvironmentalAccumulator.Ticker` |
| Weather rules | `Weather::{Clear,Rain,Lightning,Any}` `is_active`/`activate`/`deactivate` and the completion's `deactivate(input); activate(output)` | `core/weather/WeatherType*` |
| Component carrier | the container's type in `minecraft:custom_data` under upstream's own key, because the pin has no route to register a component (the chalice's id precedent) | `DataComponentWeatherContainerTypeConfig` |
| Analogue output | 15 while idle, else 0, through the slice-12 comparator cache | `BlockEnvironmentalAccumulator.getAnalogOutputSignal` |
| Readout | `/evilcraft accumulator <pos>`: state, tick, recipe, slot, weather, degradation, the dropped items around it | harness only |

### TDD: the red proof (hosted, run 50447073495)

The tree with the rules' API, its tests and the rule bodies stubbed (`is_active` false,
`weather_after` unchanged, `Clock::step` always `Scan`, `accumulation_for` none):

```
test result: FAILED. 133 passed; 5 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

Only the five new tests failed (`clear_rain_and_lightning_follow_upstreams_is_active`,
`a_weather_change_follows_upstreams_deactivate_then_activate`,
`the_accumulator_clock_walks_idle_processing_finished_cooldown`,
`a_dropped_container_is_accumulated_only_in_the_weather_it_names`,
`a_tag_keyed_accumulation_asks_the_game_for_membership`); the 0.2.27 baseline is 133.
`fmt.log` is `EXIT:0`; the e2e job was skipped by the `needs: ladder` gate.

### The runs that came before the accepted one

- **50448835767** (GitHub): cancelled by hand after a minute - the harness frame was
  added to the phase after it was dispatched, so its bytes were no longer the tree's.
- **50449079635** (GitHub): the ladder's `fmt --check` was red with six formatting diffs in
  `src/accumulator.rs` and `src/runtime.rs` (`EXIT:1`), so `cargo test` never ran. They were
  applied exactly as rustfmt printed them.

### Deviations this slice adds

1. **The container's type lives in `minecraft:custom_data` under upstream's key**
   (`evilcraft:weather_container_type`), not in its own registered component: the pin has
   no route to register a data component (the Entangled Chalice's id has the same
   deviation). The recipe's `assemble` copies every input component except that type and
   stamps the output's - `capture_patch` states the merge, and its test pins it.
2. **The item model is `minecraft:item/generated` with the base at layer0 and the overlay
   at layer1.** The jar's model parents `cyclopscore:item/flat` (not carried) and lists the
   overlay first; the drawn result is the same two layers. The jar's per-type item tint
   (`ItemColor`) is a client colour handler and is not ported: the container draws in its
   base colours.
3. **The weather write is `/weather`-shaped.** Upstream flips one boolean
   (`setRaining`/`setThundering`) and the lightning activation sets its own timers. The pin
   exposes only `LevelRef::set_weather(clear_ticks, weather_ticks, raining, thundering)`, so
   the port writes `clear_ticks = 0`, `weather_ticks = 6,000` and the target booleans: the
   booleans the machine reads (`is_raining`/`is_thundering`) are exact, the cycle's timer
   restarts instead of keeping its remaining time.
4. **The beam render and its particles are not ported** (client render; the block is the
   jar's own static model).
5. **The accumulating item's rise is not drawn**: the machine's `getMovingItemY` /
   `processing_speed` are kept in the rule (the `speed` field and its default) but a
   content block has no per-tick entity render.
6. **The degradation executor's random area effects are not run.** Its counter is saved and
   raised per completed cycle (as upstream's `activateCooldownState` does), but the effect
   registry (damage, mob effects, explosions around the machine) is a separate subsystem
   for a later slice.
7. **The boss bar is not ported.** Upstream shows a transient `ServerBossEvent` per block
   entity; the pin's boss bars are **custom boss events** (`/bossbar`-visible, saved in the
   world's `CustomBossEvents`), which is a different object - a bar created for one machine
   would outlive it as saved world data. Recorded rather than faked.
8. **The weather container's thrown use is `blocked(no-item-projectile-spawn)`**: the pin
   cannot spawn a mod's throwable item entity (`EntityWeatherContainer`), so the container
   is an accumulator ingredient and product only; its `onUse`/`onFill` weather activation
   has no route.
9. **Four of the jar's seven accumulator recipes are not carried**: the three empowered ones
   need `exalted_crafter`/`exalted_crafter_wooden`/`inverted_potentia` (and their empowered
   outputs), and the biome-extract one needs the biome extract item and a second recipe
   serializer (`evilcraft:environmental_accumulator_biome_extract`). Their items are later
   slices.
10. **The two dropped blocks' item forms are the engine's**: the accumulator's loot table
    drops the core (the jar's own table), and the core is a plain item.

### Upstream defects fixed

None new. (The earlier slices' list stands.)

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `environmental_accumulator` block, item, blockstate, model, three textures, lang, loot table (drops the core) | **tested** | BD 1-5: placed from its own item and read back; the loot table gives exactly one core |
| `environmental_accumulation_core` item | **tested** | BD 5: given and read back in the inventory |
| `weather_container` item, its type carrier and tooltip | **tested** (deviation 1) | BD 1-3: three captures, each read back by type |
| `evilcraft:environmental_accumulator` recipe type + the three carried files | **tested** | BD 1-3 (one file each: CLEAR, RAIN, LIGHTNING) |
| the machine's clock, beam scan, product drop, weather flip, cooldown, degradation counter | **tested** | BD 1-4: 133-tick windows; comparator 15 idle / 0 cooling; stick never taken |
| the analogue output (15 idle, else 0) | **tested** | BD 1: comparator wire reads 15, then 0 |
| `weather_container` thrown use (`EntityWeatherContainer`, `onUse`/`onFill`) | blocked(no-item-projectile-spawn) | the pin cannot spawn a mod's throwable item entity |
| the accumulator beam render + particles, the item rise | not ported | deviations 4-5 (client) |
| degradation executor effects | not ported | deviation 6 |
| boss bar | not ported | deviation 7 |
| the four other accumulator recipe files | not carried | deviation 9 (their items are not carried) |
| `sanguinary_environmental_accumulator` (the tank machine, menu, screen) | not ported | the next slice |

### Green (hosted, run 50462433177, GitHub-hosted ubuntu-24.04, dispatched with `selftest_name=accumulator`)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **142 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = 8d2824f2...`, `BUILD_CMP=identical`, 373,019 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` |
| e2e | **PASS + `EXIT:0`** (phase BD included) |
| inverted `SELFTEST=accumulator` | `(selftest: must fail) asserting the container did not capture CLEAR` -> `FAIL: in clear weather the drops read 'evilcraft:weather_container@1 type CLEAR', expected one weather container of type RAIN`, `EXIT:1` |

Delivered after the post-mirror packaging correction (no code changed): the packed
`Cargo.lock` removed (R10) and `README.md`/`LICENSE-NOTICE.md` refreshed from the tree
(`prepare` copies neither). Final: **371,614 B**, sha256
`4f794ce5a48fbf3b9ada4d23be9abc87af4fe99bfcdc134a6aa50ce1d97eb542`; provenance
`ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.28.txt`. `verify-sdk-package.py
evilcraft` -> 1/1 package(s) verified, `runtime byte-identical`, `package matches the tree`.

### The in-game leg (hosted, run 50462433177)

The BD transcript, verbatim from `e2e-human.log` (the Overworld, the platform at y=119):

```
== BD: the Environmental Accumulator accumulates the weather into a container (0.2.28) ==
  Environmental Accumulator [220, 120, 60]: state idle, tick 0, recipe none, slot empty@0, weather clear (rain false, thunder false), degradation 0, drops [], t=34536
  shot: .../e2e-shots/accumulator-beam.png (the carried item over the accumulator at 220,120,60)
  Environmental Accumulator [220, 120, 60]: state cooldown, tick 1132, recipe none, slot empty@0, weather rain (rain true, thunder false), degradation 1, drops [evilcraft:weather_container@1 type CLEAR], t=34754
  Environmental Accumulator [220, 120, 60]: state cooldown, tick 998, recipe none, slot empty@0, weather rain (rain true, thunder false), degradation 1, drops [evilcraft:weather_container@1 type CLEAR], t=34888
  Environmental Accumulator [230, 120, 60]: state idle, tick 0, recipe none, slot empty@0, weather rain (rain true, thunder false), degradation 0, drops [], t=34948
  Environmental Accumulator [230, 120, 60]: state cooldown, tick 1160, recipe none, slot empty@0, weather rain (rain true, thunder false), degradation 1, drops [evilcraft:weather_container@1 type RAIN], t=35100
  Environmental Accumulator [230, 120, 60]: state cooldown, tick 1026, recipe none, slot empty@0, weather clear (rain false, thunder false), degradation 1, drops [evilcraft:weather_container@1 type RAIN], t=35234
  Environmental Accumulator [240, 120, 60]: state idle, tick 0, recipe none, slot empty@0, weather lightning (rain true, thunder true), degradation 0, drops [], t=35416
  Environmental Accumulator [240, 120, 60]: state cooldown, tick 1160, recipe none, slot empty@0, weather rain (rain true, thunder false), degradation 1, drops [evilcraft:weather_container@1 type LIGHTNING], t=35568
  Environmental Accumulator [240, 120, 60]: state cooldown, tick 1026, recipe none, slot empty@0, weather rain (rain true, thunder false), degradation 1, drops [evilcraft:weather_container@1 type LIGHTNING], t=35702
  Environmental Accumulator [250, 120, 60]: state idle, tick 0, recipe none, slot empty@0, weather rain (rain true, thunder false), degradation 0, drops [], t=35760
  Environmental Accumulator [250, 120, 60]: state idle, tick 0, recipe none, slot empty@0, weather rain (rain true, thunder false), degradation 0, drops [minecraft:stick@1], t=35912
```

**Fail-capable, four ways.** (1) The inverted `SELFTEST=accumulator` leg (`EXIT:1` above) is the
harness counterfactual. (2) The differential inside the three captures: the same drop is
captured as `CLEAR` in clear weather (and makes it rain), as `RAIN` in rain (and clears the
sky) and as `LIGHTNING` in a thunderstorm (and leaves rain) - a machine that ignored the
weather, or that always captured one type, fails. (3) The stick in the beam is never taken
(state stays idle, the drop stays) - the ingredient test. (4) The comparator reads 15 while
idle and 0 while cooling, the parsed state.

A pin fact this phase had to respect: the pin's `is_raining`/`is_thundering` are the weather
**levels** (`weather_flags`: rain > 0.2, thunder > 0.9) and the End forces both to 0
(`weather_for_level`), so the phase runs in the Overworld and gives every weather change
120 ticks to settle.

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 4 frame(s), sha256 84ddc3d86ab7160c380687737b13d3bd69e06d2e7464533d8a2ae4687f4972b9, 678660ea2ce83f94804c3abbeb7f2108a067422af3a50be8396fa4d3d3edb06d, 93ac357f5951d8d7c1811dd9d506170b337242a82f98f3e7fbe337269d825a57, 4967a6d496e08aee227309ea1599cadebb657c9a2ee763907b8b07d085fa6ecc, verdict recorded, PNGs deleted

The accumulator frame shows the placed machine and its comparator rig (the carried item is not discernible - no claim about it); the three chalice frames show the empty bowl, a low red surface at 2,000 mB and a fuller, brighter one at 4,000 mB, agreeing with the parsed 14.5/15.85 texels. Verdict text kept at `ports/_shared/evidence/evilcraft/shots-50462433177/VERDICT.txt`; the PNGs were deleted.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04 for the red run's dispatch; the accepted run 50462433177 was dispatched with gh workflow run -f selftest_name=accumulator after a GitHub Actions API 403 window); single backend: no other backend tried

(The earlier legs of this slice also ran on GitHub-hosted runners; the dispatch at 07:56 ran with `selftest_name=accumulator`, after the Actions API's brief 403 window had cleared. Groundbox was not used because no backend was tried and then replaced for a backend failure.)

### Changelog for the record (0.2.28, verbatim)

> 0.2.28 - the Environmental Accumulator: the weather beam machine of the jar. A dropped
> item whose `evilcraft:environmental_accumulator` recipe matches the level's weather is
> carried for the recipe's duration, then dropped back transformed while the weather flips
> to the recipe's output; a cooldown follows, the degradation counter rises, and a
> comparator reads 15 while it is idle. The three carried weather-container recipes capture
> CLEAR, RAIN or LIGHTNING and leave rain, clear or rain; the container's type travels in
> minecraft:custom_data (the pin has no component registration). 142 tests, two identical
> hosted builds, a hosted leg green with the new fail-capable phase BD, and the
> SELFTEST=accumulator family inversion accepted.

## Slice 29 (0.2.29) - the Sanguinary Environmental Accumulator (2026-12-20)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.29** on top of the merged 0.2.28 (registry `main` head 0.2.28, ours; no open
evilcraft PR - an Update of our own entry; the registry entry, the PR and the ledger are the
orchestrator's).

### The gate

- `licence-gate.py evilcraft` -> `evilcraft: CC-BY-4.0  status=ported -> dispatchable`, exit 0.
- `dispatch-gate.py evilcraft` -> `OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head 0.2.28 (ours); `gh pr list -R horizon-rust/horizon-mods --state open --search
  evilcraft` -> none; **0.2.29 unused**. The port tree at the gate was already 0.2.29 with an
  unrecorded built package (385,338 B, sha256 `7e532f6c...`) from the earlier in-flight runs.
- The carried jar re-read at the gate: `evilcraft-1.21.1-neoforge-1.2.100.jar`, sha256
  `48843165e7b4d4ecb2bd3b854c272305d60469a5409e8f35f47f5f15e2a6db20`; its sanguinary entries:
  the blockstate, the on/off block models, the item model, four block textures (`up_off`,
  `up_on`, `side`, `down`), the GUI and infobook textures, the loot table and the crafting
  recipe (`data/evilcraft/recipe/crafting/sanguinary_environmental_accumulator.json`).

### What is in it

| Half | What | Source |
|---|---|---|
| Block | `evilcraft:sanguinary_environmental_accumulator`: template `minecraft:smithing_table` (see deviation 1), hardness 5, resistance 5, stone sounds, requires tool, the jar's blockstate/off model/three textures/lang/creative row, its self-drop loot table | `BlockSanguinaryEnvironmentalAccumulatorConfig` |
| Block entity | the type and Part: 6 slots (accumulate 0, result 1, four upgrades 2-5), the menu `evilcraft:sanguinary_environmental_accumulator_menu` (4 data slots), the screen | `BlockEntitySanguinaryEnvironmentalAccumulator` |
| Virtual tank | the eight children at `tankOffsets` (-3,0,±1) (±3,0,-1) ... : amount = smallest non-empty child x 8, the ring whole only when all eight hold blood, drain spread evenly | `core/fluid/VirtualTank`, `getVirtualTankChildren` |
| Machine tick | recipe match on the input item and the level's weather, `duration` progress, `cooldown x baseUsage` = 60,000 mB per operation, result-slot fit, one input consumed, progress reset when it cannot run | `AccumulateItemTickAction`, `TickComponent`, `BlockSanguinaryEnvironmentalAccumulatorConfig.baseUsage = 50` |
| Readout | `/evilcraft sanguinary <pos>`: virtual amount/capacity, valid tanks, state, progress/duration, slots, weather, base usage - harness only | this port |

### The brief vs the artefact

The brief's in-game assertion is what the slice proves, with one correction it paid for: the
weather is the level's at the moment the recipe is matched, and the leftover accumulator
machines of the slice-28 phase were still able to re-capture their own dropped containers and
flip the sky mid-window (measured: rain -> clear during a menu wait, and CLEAR produced where
the harness believed rain). The BE phase now clears those leftover items and re-asserts the
weather before its window.

### Pin surface (checked first)

- `block_entity`, `block_entity_ticks`, `block_entity_tick`, `block_entity_part`,
  `block_entity_type`, `block_container` (menu), `BlockEntityPart::{screen, screen_draw}`,
  `Host::recipes_of_type`, `LevelRef::{is_raining, is_thundering, block, game_time}`,
  `BlockEntityRef::{data, merge_data, item_slot}`, `host.block_entity(level, pos)`.
- No new registrar trait; no `blocked(<symbol>)` stop for the core loop.

### TDD: the red proof (hosted, run 50475894207)

The tree with the rules' API, its tests and the rule bodies stubbed:

```
test result: FAILED. 142 passed; 6 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

Only the six new tests failed (`the_virtual_tank_is_its_smallest_nonempty_child_times_eight`,
`a_sixty_thousand_mb_drain_takes_seventy_five_hundred_from_each_tank`,
`an_uneven_drain_spreads_its_remainder_without_losing_a_mb`,
`one_operation_costs_the_cooldown_times_fifty_mb`,
`the_accumulate_clock_completes_on_its_hundredth_tick`,
`the_result_slot_takes_the_product_only_when_it_fits`); the 0.2.28 baseline is 142.
`fmt.log` is `EXIT:0`; the e2e job was skipped by the `needs: ladder` gate.

### The runs that came before the accepted one

| Run | Result | What it taught |
|---|---|---|
| 50474322837 | `fmt --check` `EXIT:1` | formatting diffs in the in-flight tree |
| 50476768585 | 148 tests green, clippy red | one clippy error in the new code |
| 50477213361 | e2e red at BC | the chalice BER frame was an unconverged baseline (fixed by a 60-tick settle) |
| 50484988370 | e2e red at BE | `open_menu` clicked in the End while the machine stood in the Overworld; the helper now takes the dimension |
| 50498485882 | e2e red at BE | the click reached the block but no menu opened |
| 50529732721 | e2e red at BE | a control proved it: the Blood Chest's menu opens in the Overworld, the sanguinary's does not |
| 50534411796 | e2e red at BE | `/item replace block` proved the server's container map has the machine (slots 6) and the tick/drain ran exactly 60,000 mB - but the menu still did not open, and the stale sky produced CLEAR in "rain" |
| 50539269379 | e2e red at BE | the same stale-weather read, before the leftover items were cleared |
| **50543869131** | **green** | the smithing-table template (deviation 1) opened the menu; the cleared items and the re-asserted weather made the rain capture deterministic |
| 50548957071 | family inversion attempt | the main e2e leg flaked at BC (BER frame convergence: `half_top=308` = `full_top=308`); the inversion never ran |
| **50559832029** | **family inversion green** | the full e2e passed and the inverted `SELFTEST=sanguinary` leg was accepted: `(selftest: must fail) asserting the machine spent nothing` -> `FAIL: the operation spent 60000 mB, expected 0 (tank 128000 -> 68000)`, `EXIT:1` |

### Deviations this slice adds

1. **The block uses the `minecraft:smithing_table` template** (the Colossal Blood Chest's), not a bare
   `iron_block`. A mod container's menu opens through the block's vanilla `OpenMenu` effect: with
   the iron-block class the click was delivered to the right block (the interact reply named it,
   loaded) and no menu ever opened, while the same helper opened the Blood Chest's and the
   Colossal's menus. The smithing table has no block-state properties, so the jar's single-variant
   blockstate stays valid. The template is a content-layer stand-in; upstream's block is a custom
   `Block` with no vanilla counterpart.
2. **The screen draws a plain panel with text lines** (the virtual tank, the progress and an
   "Unable to work: n/8 tanks" line): the jar's `_gui.png` texture is not carried.
3. **The `on` block state, its model and its light 4 while working are not carried**: content
   blocks have no boolean property here and the pin has no light-emission declaration for this
   machine; the working state is the readout's.
4. **The upgrade slots exist but their promises are not applied** (speed, efficiency, the tier tank
   multiplier): their items are not carried, so no carried item can raise them.
5. **The crafting recipe is not carried** (`garmonbozia` and `blood_infusion_core` are not carried).
6. **Slot placement predicates are not enforced**: a content menu cannot place-filter a slot; an
   item in the wrong slot simply does not match a recipe.
7. **The beam render and its particles are not drawn** (client render).
8. **The menu's tank line reads 0 until the tank changes.** The data slots are synced on change
   only, and the tank value was already 128,000 when the menu opened, so the client keeps its
   zero until the drain changes it (seen in both menu frames; recorded in the VERDICT). The
   parsed `/evilcraft sanguinary` readout is the tank's evidence, not the frame.
9. **The result-slot merge compares item ids, not components** (`produce` grows a stack of the same
   id): upstream compares full stacks (`isSameItemSameComponents`), so a second operation with a
   different container type could merge into the first stack and lose its type. One product per
   machine in this slice's scenario; recorded for the next touch.

### Upstream defects fixed

1. **`VirtualTank.drain` over-drains by the remainder's +1.** Upstream computes each child's share
   as `maxDrain / tanks + (i <= maxDrain % tanks ? 1 : 0)`: the first child gets the extra even when
   the remainder is zero, so a 60,000 mB request drains 60,001 mB (and the `== maxDrain` early
   return can never fire). The port spreads exactly (`i < remainder`), so the shares always sum to
   the request. Proven by `an_uneven_drain_spreads_its_remainder_without_losing_a_mb` and in game
   by the exact 128,000 -> 68,000.

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `sanguinary_environmental_accumulator` block, item, blockstate, off model, three textures, lang, creative row | **tested** | BE 1-2: placed from its own item and read back |
| loot table (drops itself) | **tested** | BE 4: the survival break drops one |
| the six-slot menu and the screen | **tested** | BE: the menu opened (frame read-open: title, six slots, the container in slot 0, the text lines) and the container was inserted through it |
| the virtual tank over the eight children | **tested** | BE 1-3: `tanks 7/8` reads `min x 8` = 128,000 but runs nothing; the eighth tank makes it work and the drain is exact |
| the accumulate tick (match, duration, fit, consume, reset) | **tested** | BE 1-2: 100 ticks, the product in slot 1, the input consumed, the 7-tank ring at progress 0 |
| the drain spread (upstream defect 1 fixed) | **tested** | BE 2: 128,000 -> 68,000 = 60,000 mB |
| the weather differential | **tested** | BE 3: the same container in clear weather makes a CLEAR one for 60,000 |
| the crafting recipe | not carried | deviation 5 |
| the `on` state, its model, the light | not ported | deviation 3 |
| the upgrade effects and the tier multiplier | not ported | deviation 4 |
| the GUI texture, the beam and particles | not carried / not ported | deviations 2, 7 |

### Green (hosted, run 50543869131, GitHub-hosted ubuntu-24.04, push-triggered)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **148 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = 6ddc0615...`, `BUILD_CMP=identical`, 386,523 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` |
| e2e | **PASS + `EXIT:0`** (phase BE included) |
| inverted `SELFTEST=1` | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 52 ticks (damage 218)`, `EXIT:1` |
| shot gate | `SHOT_GATE=PASS`, 11 frames |

Delivered after the post-mirror packaging correction (no code changed; `runtime byte-identical`):
the packed `Cargo.lock` removed (R10) and `LICENSE-NOTICE.md` refreshed from the tree. Final:
**384,172 B**, sha256 `f699204cc582c478c61e0f08ba5154a32d07369138f6260cd031a21ced45d225`;
provenance `ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.29.txt`.
`verify-sdk-package.py evilcraft` -> 1/1 package(s) verified, `runtime byte-identical`,
`package matches the tree`.

### The in-game leg (hosted, run 50543869131)

The BE transcript, verbatim from `e2e-human.log`:

```
== BE: the Sanguinary Environmental Accumulator runs on its eight tanks (0.2.29) ==
  block at 280 120 60: evilcraft:sanguinary_environmental_accumulator
  control: the blood chest's menu opened in the Overworld
  Sanguinary Environmental Accumulator [280, 120, 60]: tank 128000 mB (min 16000 x 8), tanks 7/8, state idle, progress 0/0, in empty@0, out empty@0, weather rain, base usage 50, t=36894
  shot: .../e2e-shots/sanguinary-menu-280-60.png (the sanguinary accumulator's six-slot menu at 280,120,60)
  Sanguinary Environmental Accumulator [280, 120, 60]: tank 128000 mB (min 16000 x 8), tanks 7/8, state idle, progress 0/100, in evilcraft:weather_container@1, out empty@0, weather rain, base usage 50, t=36976
  Sanguinary Environmental Accumulator [280, 120, 60]: tank 128000 mB (min 16000 x 8), tanks 7/8, state idle, progress 0/100, in evilcraft:weather_container@1, out empty@0, weather rain, base usage 50, t=37120
  Sanguinary Environmental Accumulator [280, 120, 60]: tank 128000 mB (min 16000 x 8), tanks 8/8, state working, progress 16/100, in evilcraft:weather_container@1, out empty@0, weather rain, base usage 50, t=37148
  Sanguinary Environmental Accumulator [280, 120, 60]: tank 68000 mB (min 8500 x 8), tanks 8/8, state idle, progress 0/100, in empty@0, out evilcraft:weather_container@1 type RAIN, weather rain, base usage 50, t=37294
  100 ticks: evilcraft:weather_container@1 type RAIN for one consumer, the virtual tank 128000 -> 68000 (60000 mB)
  shot: .../e2e-shots/sanguinary-menu-294-60.png (the sanguinary accumulator's six-slot menu at 294,120,60)
  Sanguinary Environmental Accumulator [294, 120, 60]: tank 128000 mB (min 16000 x 8), tanks 8/8, state working, progress 28/100, in evilcraft:weather_container@1, out empty@0, weather clear, base usage 50, t=37582
  Sanguinary Environmental Accumulator [294, 120, 60]: tank 68000 mB (min 8500 x 8), tanks 8/8, state idle, progress 0/100, in empty@0, out evilcraft:weather_container@1 type CLEAR, weather clear, base usage 50, t=37726
  break: {"block":"minecraft:air","drops":{"evilcraft:sanguinary_environmental_accumulator":1,"evilcraft:weather_container":1},"picked_up":{},"items_left_on_ground":2}
```

**Fail-capable, four ways.** (1) The inverted `SELFTEST` legs (`EXIT:1` above) are the harness
counterfactuals: the generic first-phase inversion in the green run, and the family inversion
`SELFTEST=sanguinary` in run 50559832029, which inverts the spent amount and fails on exactly
60,000 (`FAIL: the operation spent 60000 mB, expected 0 (tank 128000 -> 68000)`). (2) The
seven-tank ring runs nothing: the same
machine, the same container and 130 ticks leave the tank untouched, the result slot empty and
the progress at 0 - a machine that ignored the ring fails. (3) The weather differential: the
same container in rain makes a RAIN one and in clear weather a CLEAR one - a machine that
always produced one type fails. (4) The exact spend: 128,000 - 68,000 = 60,000 = 1,200 x 50,
read from the parsed virtual tank, not from a log line.

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 11 frame(s), sha256 b1a99c1e851c40f1de0c32d6e417159cdbbaea741427b1645c1b5c369b67aac3, 678660ea2ce83f94804c3abbeb7f2108a067422af3a50be8396fa4d3d3edb06d, 1654b37f0d18756411f23abda93762a1435154478f9068e68834a1f8e0919080, 47a9cab8e342b49f451ce706cbbba248eb6970a47e842daf550e9366eb9683c1, cf8f83a07fb19949a0836c8bd9f7ace00652b5e4c224b97d963dadbbd3a86fcb, 68f10ea3c65c6e84801d7a754784d2be736fb7797ebefd7c274759174674fdde, f169143b45518b95798517b0ab8ccb7d1184e278eb6d643cb61bbf15c9a52fe3, d827bbf21d53485e88aee3e58b09db7724e22dde466cdd5885bc553cfa2f1e36, d9fe6032e14f7c4ca5b76b665c4e096231342eb1c5c43c3c7d63dad8f7c8dfb4, 81fbaa67d321bde716a14ddbfe4412396b1438ea80ee1d4018103bdbf0e8da52, 7dedd577b73b08b05046b153c8771667d9548f5b98befa5a0708714b96b24fec, verdict recorded, PNGs deleted

The frames agree with their parsed assertions: the two sanguinary menu frames show the open menu (title, six slots, the container in slot 0, the text lines) - their tank line reads 0 mB while the parsed readout reads 128,000 mB until the drain changes it (deviation 8); the three chalice BER frames show the empty bowl, a lower red surface at 2,000 mB and a higher one at 4,000 (rows 340/323 in the parsed form); the chalice autofill and handler frames show the readouts their phases parsed; the accumulator frame shows the placed machine and its comparator rig (the carried item is not discernible - no claim); the dark brick and gem-block frames are scene frames with their chat readouts. Verdict text: `ports/_shared/evidence/evilcraft/shots-50543869131/VERDICT.txt`; the PNGs were deleted.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

## Slice 30 (0.2.30) - the Spirit Furnace multiblock and its spirit cook (2026-12-20)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.30** on top of the merged 0.2.29 (registry `main` head 0.2.29, ours; no open
evilcraft PR - an Update of our own entry; the registry entry, the PR and the ledger are the
orchestrator's).

### The gate

- `licence-gate.py evilcraft` -> `evilcraft: CC-BY-4.0  status=ported -> dispatchable`, exit 0.
- `dispatch-gate.py evilcraft` -> `OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head 0.2.29 (ours); no open evilcraft PR; **0.2.30 unused**.
- The carried jar re-read at the gate: `evilcraft-1.21.1-neoforge-1.2.100.jar`, sha256
  `48843165e7b4d4ecb2bd3b854c272305d60469a5409e8f35f47f5f15e2a6db20`; its spirit furnace
  entries: the blockstate, the on/off block models, the item model, four block textures
  (`side_off`, `up_off`, `side_on`, `up_on` with two `.mcmeta`), the GUI texture, the loot
  table (with upstream's `copy_tank_data`) and the crafting recipe; the box of eternal
  closure's blockstate, block/item models and texture.

### What is in it

| Half | What | Source |
|---|---|---|
| Block | `evilcraft:spirit_furnace`: template `minecraft:smithing_table` (the Colossal Blood Chest's and the sanguinary's, see deviation 1), hardness 5, resistance 5, stone sounds, requires tool, the jar's blockstate/off model/two textures/lang/creative row, its self-drop loot table | `BlockSpiritFurnaceConfig` |
| Block entity | the type and Part: 10 slots (container 0, box 1, four drops 2-5, four upgrades 6-9), the menu `evilcraft:spirit_furnace_menu` (3 data slots), the screen | `BlockEntitySpiritFurnace` |
| Multiblock | the hollow cube scanned from the world every tick: Dark Blood Bricks shell, exactly one controller, air inside, inner air >= 2x2x2, a 15x15x15 scan cap | `HollowCubeDetector` + `MinimumSizeValidator(2,2,2)` + `MaximumBlockCountValidator(1)` |
| Tank | ten buckets; the container slot empties into it formed or not | `BlockEntitySpiritFurnace`, `EmptyFluidContainerInTankTickAction` |
| Spirit cook | the box's spirit id must fit the inner size (`getInnerSize()` = inner - 1, `ceil(bb)`); 25 mB a tick; `(health + armor) x 10` ticks; then the mob's `entities/<path>` loot table is rolled and its drops fill slots 2-5 | `BoxCookTickAction` |
| Readout | `/evilcraft furnace <pos>`: formed, size, inner, tank, state, progress/duration, box, spirit, fits, drops - harness only | this port |

### The brief vs the artefact

- The brief says "the multiblock the Dark Blood Bricks already belong to" and "the reanimation it
  runs on a spirit-filled item". The artefact: the Spirit Furnace cooks a box's captured spirit
  into its **mob's loot** (it never reanimates a mob), and the **Spirit Reanimator** is the one
  that makes the contained mob's **spawn egg** (not a mob). This slice ports the furnace; the
  reanimator is recorded as a gap (deviation 8).
- The brief's "spirit consumed by exactly the recipe's amount": there is no spirit amount - the
  spirit is the box's content (never consumed; upstream keeps the box) and the machine spends
  **blood**. The e2e asserts the blood instead: a chicken cycle is exactly 1,000 mB (40 ticks x 25).
- There is no `evilcraft:spirit_furnace` recipe type in the jar: the furnace takes the box item
  and rolls the mob's own loot table.

### Pin surface (checked first)

- `LevelRef::spawn_mob` (a real spawn with a reason), `EntityRef::{bounding_box, passengers,
  discard}`, `LivingRef::{max_health, attribute_value}`, `LevelRef::roll_loot` (origin/tool/
  this-entity), `BlockEntityRef::{data, item_slot, merge_data, level}`, `block_entity_tick`,
  `block_container`, `block_fluids`, `Screen`/`ScreenDrawEvent`, `RegisterCommandsEvent`/
  `RunModCommandEvent`.
- No `blocked(<symbol>)` stop for the core loop. What is absent: a fake player (no killer in the
  loot context), a getter for an entity's own loot table (the `entities/<path>` convention is
  used), and an entity-type -> spawn-egg mapping (which is what leaves the reanimator out).

### TDD: the red proof (hosted, run 50571325339)

The tree with the rules' API, its tests and the rule bodies stubbed:

```
test result: FAILED. 148 passed; 13 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

Only the thirteen new tests failed, each on `not yet implemented`; the 0.2.29 baseline is 148.
`fmt.log` is `EXIT:0`; the e2e job was skipped by the `needs: ladder` gate.

### Runs

| Run | Result | What it taught |
|---|---|---|
| 50569502759 | `fmt --check` `EXIT:1` | rustfmt fills import lists and keeps chains over 60 columns vertical |
| 50570180534 | compile `EXIT:101` | `DARK_BLOOD_BRICK` already exists (slice 23), `drain_container` lives in runtime, `BlockEntityPart: BlockPart`, `&dyn ClientHost` |
| 50570947561 | `fmt --check` `EXIT:1` | one remaining diff |
| **50571325339** | **red** | fmt green, 148 passed / 13 failed - the red proof above |
| 50572037716 | clippy `EXIT:101` | `useless_conversion`, `needless_range_loop` |
| 50572717746 | `fmt --check` `EXIT:1` | two diffs (a chain over 60 columns, a closure that fits) |
| 50573050507 | e2e failed at BF | the setblocks were refused in an unloaded chunk ("That position is not loaded"): the site is force-loaded and the player teleported first now |
| 50580439914 | e2e failed at BF | the player was dead at the menu click (a mob from an earlier phase): BF now respawns a dead player and re-arms creative |
| **50576697534** | **green** | default e2e PASS, inverted `SELFTEST=1` `EXIT:1`, 12 frames |
| **50585097267** | **green** | default e2e PASS, inverted `SELFTEST=furnace` accepted (`FAIL` at the spent amount + `EXIT:1`), 15 frames, the same package bytes |

### Deviations this slice adds

1. **The block uses the `minecraft:smithing_table` template** (the Colossal Blood Chest's and the
   sanguinary's): a mod container's menu opens through the block's vanilla `OpenMenu` effect.
   Upstream's block is a custom `Block` with no vanilla counterpart. The jar's `active` block
   state, its on model and the light are not carried (a content block has no boolean property).
2. **The box's spirit is a string** (`minecraft:custom_data {spirit: "<entity id>"}`), not the
   typed `evilcraft:box_spirit` component holding the vengeance spirit's NBT: the vengeance
   spirit entity is not carried. The box is filled by command in this slice; the capture family
   is a later slice.
3. **The box is an item only**: its block form (the spirit's display render) is not carried.
4. **No player-spirit drops and no boss rate**: the player head profile and `canChangeDimensions`
   are not expressible; every box cooks at 25 mB a tick.
5. **No fake-player killer**: `roll_loot` takes origin/tool/this-entity only, so
   `killed_by_player`-gated drops are absent. The entity's loot table is read by the vanilla
   `entities/<path>` convention (the pin exposes no getter).
6. **The mob is spawned for one tick** to read its bounding box, health and armour and to roll its
   loot, then removed with its passengers - upstream keeps an in-memory entity.
7. **No upgrades, no mob death sound, no GUI texture** (the port's `Screen` draws a plain panel).
8. **The Spirit Reanimator is not in this slice**: its product is the contained mob's own spawn
   egg, and the pin exposes no entity-type -> spawn-egg mapping (`SpawnEggItem.byId`).
9. **The broken furnace does not carry its tank**: the tank-carry machine list is the four
   earlier machines (`tank::Machine`); upstream's loot table runs `copy_tank_data`.
10. **A halted furnace retries at the end of its cycle** instead of resetting and re-running it:
    upstream's `forceHalt` + `resetWork` spends a whole new cycle before retrying; the port holds
    the progress at the duration and places the drops when a slot frees.
11. **A box swapped for another spirit restarts the cook**: upstream's tick counter continues.

### Upstream defects fixed

None found in this family: the inner-size subtraction (`getInnerSize = size - 1`) is one short
of the air volume, but the mod's own gametests assert it (a zombie is refused by a 3x3x3 and
allowed by a 4x4x4), so the port keeps it as intended behaviour rather than "fixing" it.

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `spirit_furnace` block, item, blockstate, off model, two textures, lang, creative row | **tested** | BF 1: the cube forms and the menu opens |
| the ten-slot menu and the screen | **tested** | BF 2: the menu opened (10 slots; frame read-open) |
| the hollow cube (shell, one controller, air inside, min size) | **tested** | BF 1/5/6: 3x3x3 and 4x4x4 form, a brick out unforms |
| the blood tank | **tested** | BF 3: the chicken cycle spends exactly 1,000 mB |
| the spirit cook (size gate, duration, cost, loot, drop slots) | **tested** | BF 3/4/5: a chicken cooks in 40 ticks; a zombie is refused at 3x3x3 and cooks at 4x4x4 |
| `box_of_eternal_closure` item | **tested** | BF 3: given with its spirit and read back by the furnace |
| the `active` state, the on model, the light | not ported | deviation 1 |
| the box's block form and its spirit display | not carried | deviation 3 |
| the vengeance spirit capture | not ported | deviation 2 (its entity is not carried) |
| the player-spirit drops | not ported | deviation 4 |
| the spirit reanimator | not ported | deviation 8 |
| the GUI texture, the tank-carrying break, upgrades | not ported | deviations 7, 9 |

### Green (hosted, run 50585097267, GitHub-hosted ubuntu-24.04, workflow_dispatch; first green 50576697534)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **161 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = f7119cdc...`, `BUILD_CMP=identical`, 403,258 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` |
| e2e | **PASS + `EXIT:0`** (phase BF included) |
| inverted `SELFTEST=1` (run 50576697534) | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 52 ticks (damage 218)`, `EXIT:1` |
| inverted `SELFTEST=furnace` | `(selftest: must fail) asserting the furnace spent nothing` -> `FAIL: the furnace spent 1000 mB, expected 0 (tank 0)`, `EXIT:1` |
| shot gate | `SHOT_GATE=PASS`, 15 frames |

Delivered after the two post-mirror packaging corrections (no code changed; `runtime
byte-identical`): the packed `Cargo.lock` removed (R10) and `LICENSE-NOTICE.md` refreshed from
the tree. Final: **400,908 B**, sha256
`3712f09ee6165e556e40cb3e945f6a218d24571a0340b1aad526171f4c05bb36`; provenance
`ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.30.txt`.
`verify-sdk-package.py evilcraft` -> 1/1 package(s) verified, `runtime byte-identical`,
`package matches the tree`.

### The in-game leg (hosted, run 50585097267)

The BF transcript, verbatim from `e2e-human.log`:

```
== BF: the Spirit Furnace cooks a spirit inside its hollow cube (0.2.30) ==
  Spirit Furnace [204, 101, 2]: formed=true, size 2x2x2, inner 1x1x1, tank 0/10000 mB, state idle, progress 0/0, box empty@0, spirit none, fits=false, drops [], t=37262
  shot: .../e2e-shots/spirit-furnace-menu.png (the spirit furnace's ten-slot menu at 204,101,2)
  Spirit Furnace [204, 101, 2]: formed=true, size 2x2x2, inner 1x1x1, tank 750/10000 mB, state working, progress 10/40, box evilcraft:box_of_eternal_closure@1, spirit minecraft:chicken, fits=true, drops [], t=37328
  Spirit Furnace [204, 101, 2]: formed=true, size 2x2x2, inner 1x1x1, tank 0/10000 mB, state idle, progress 0/40, box evilcraft:box_of_eternal_closure@1, spirit minecraft:chicken, fits=true, drops [2:minecraft:chicken@1], t=37402
  40 ticks: a chicken cooked for 1000 mB, drops [2:minecraft:chicken@1]
  Spirit Furnace [204, 101, 2]: formed=true, size 2x2x2, inner 1x1x1, tank 5000/10000 mB, state idle, progress 0/220, box evilcraft:box_of_eternal_closure@1, spirit minecraft:zombie, fits=false, drops [], t=37470
  Spirit Furnace [210, 101, 6]: formed=true, size 3x3x3, inner 2x2x2, tank 0/10000 mB, state idle, progress 0/0, box empty@0, spirit none, fits=false, drops [], t=37622
  Spirit Furnace [210, 101, 6]: formed=true, size 3x3x3, inner 2x2x2, tank 3350/10000 mB, state working, progress 46/220, box evilcraft:box_of_eternal_closure@1, spirit minecraft:zombie, fits=true, drops [2:minecraft:rotten_flesh@1], t=37906
  the 4x4x4 cube cooks the zombie: tank 3350, drops [2:minecraft:rotten_flesh@1]
  Spirit Furnace [210, 101, 6]: formed=false, size 0x0x0, inner 0x0x0, tank 3100/10000 mB, state idle, progress 0/220, box evilcraft:box_of_eternal_closure@1, spirit minecraft:zombie, fits=false, drops [2:minecraft:rotten_flesh@1], t=37928
  Spirit Furnace [210, 101, 6]: formed=false, size 0x0x0, inner 0x0x0, tank 3100/10000 mB, state idle, progress 0/220, box evilcraft:box_of_eternal_closure@1, spirit minecraft:zombie, fits=false, drops [2:minecraft:rotten_flesh@1], t=37962
```

**Fail-capable, four ways.** (1) The inverted `SELFTEST=furnace` leg inverts the exact
spend and fails on exactly 1,000 mB (`FAIL: the furnace spent 1000 mB, expected 0 (tank 0)`),
and the generic `SELFTEST=1` leg inverts the first repair. (2) The size differential: the
same zombie box in the same 3x3x3 cube reads `fits=false` and spends nothing over 30 ticks,
and cooks in a 4x4x4. (3) The unformed cube: one brick out reads `formed=false` and the tank
does not move over 20 ticks. (4) The exact spend: a tank of exactly 1,000 mB ends at 0 with a
drop in a slot - a machine that skipped or doubled a tick fails the equality.

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 f1efef85ccc6a7315957d83f802acfcb94d7d1bde6e007e36705a6f8a9cf580e, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

## Slice 31 (0.2.31) - the Spirit Reanimator (2026-12-20)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.31** on top of the registry `main` head 0.2.29 (ours) - 0.2.30 is carried by the open
`submit/evilcraft-0.2.30` PR - an Update of our own entry; the registry entry, the PR and the ledger
are the orchestrator's.

### The gap this slice closes, and why this family

The slice-30 gap (deviation 8) and `CONTENT.md` "Not carried":

> the spirit reanimator

The Spirit Furnace (slice 30) cooks a boxed spirit into its mob's **loot**; the reanimator is the
other half of the same box economy and the one that makes the mob's **egg**. It is a `machines`
family inside the port's `deep` tier: a block entity with four machine slots and four upgrade slots,
a ten-bucket tank, a menu and a screen, and a 500-tick clock.

### The gate

- `licence-gate.py evilcraft` -> `evilcraft: CC-BY-4.0  status=ported -> dispatchable`, exit 0.
- `dispatch-gate.py evilcraft` -> `OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head 0.2.29 (ours); open PR #3231 `Update evilcraft 0.2.30`
  (`submit/evilcraft-0.2.30`, state OPEN, not merged); **0.2.31 unused**.
- Delivered package at the gate: 0.2.30, 400,908 B, sha256 `3712f09e...`; manifest at the gate 0.2.30.
- The carried jar re-read at the gate: `evilcraft-1.21.1-neoforge-1.2.100.jar`, sha256
  `48843165e7b4d4ecb2bd3b854c272305d60469a5409e8f35f47f5f15e2a6db20`; its reanimator entries: the
  blockstate, the off/on block models, the item model, four block textures (`side`, `up`,
  `north_off`, `north_on`), the GUI texture, the loot table (with `copy_tank_data`) and the
  crafting recipe. No egg asset: upstream's product is the mob's own vanilla spawn egg.

### What is in it

| Half | What | Source |
|---|---|---|
| Block | `evilcraft:spirit_reanimator`: furnace template, hardness 5, resistance 5, requires tool, stone sounds, the jar's blockstate/off+on models/four textures/lang/creative row, its self-drop loot table | `BlockSpiritReanimator`, `BlockSpiritReanimatorConfig` |
| Block entity | the type and Part: 4 machine slots (container 0, box 1, egg 2, output 3) + 4 upgrade slots, the menu `evilcraft:spirit_reanimator_menu` (3 data slots), the screen | `BlockEntitySpiritReanimator` (`SLOTS`, `SLOT_*`, `LIQUID_PER_SLOT`) |
| Tank | ten buckets; the container slot empties into it; its item carries it when broken | `BlockEntitySpiritReanimator`, `EmptyFluidContainerInTankTickAction`, `tank::Machine::Reanimator` |
| Reanimate clock | 5 mB a tick for 500 ticks (`factorToBursts(5.0, tick)` = 5), needs a boxed spirit, an egg, output room and blood; at 500 puts the spirit's egg in the output, takes the egg, clears the box | `ReanimateTickAction`, `TickComponent` (`resetTickWhenCantTick = false`) |
| Egg product | one item `evilcraft:spirit_spawn_egg` carrying `minecraft:entity_data {id: <spirit>}` (the substitution, below) | `SpawnEggItem.byId`, `SpawnEggItem.getType` |
| Readout | `/evilcraft reanimator <pos>`: tank, state, progress/duration, box, egg, out (with entity), time - harness only | this port |

### The brief vs the artefact

The brief calls the reanimator "the second half of this brief's family, with the same box input, a
blood tank and an output slot" and names the substitution: one registered
`evilcraft:spirit_spawn_egg` carrying `minecraft:entity_data {id: ...}`, "the game's
`SpawnEggItem.getType` reads exactly that component". The artefact agrees, with one measured
detail: at this pin the spawn-egg use path is keyed on the **item id ending in `_spawn_egg`**
(`crates/horizon-client/src/game/items/use_hand.rs`, `block_entity_item::spawn_egg_type`), not on
the item's class - so the carried id `evilcraft:spirit_spawn_egg` is exactly what makes the
substitution work, and the template (`minecraft:zombie_spawn_egg`) only supplies the stack size and
the item's behaviour class.

### Pin surface (checked first)

- `block_entity`, `block_entity_ticks`, `block_entity_tick`, `block_entity_part`,
  `block_entity_type`, `block_container` (menu), `block_fluids`, `BlockEntityPart::{screen,
  screen_draw}`, `BlockEntityRef::{data, item_slot, merge_data, level}`, `Host::item_key`,
  `Host::max_stack_size`, `ItemStack::{new, get, set, remove, grow, shrink}`, `Component`.
- The spawn egg: `SpawnEggItem.getType` is `block_entity_item::spawn_egg_type`, the id in the
  stack's `minecraft:entity_data`, and its use-on path is the item-id suffix (measured above).
- Absent at this pin: a `SpawnEggItem.byId` (entity type -> egg item) mapping, a per-slot
  `may_place` for content menus, and a boolean block property (so the `on` state is not carried).

### TDD: the red proof (hosted, run 50594966974)

The tree with the rules' API, its tests and the rule bodies stubbed (`reanimation_cost` 0,
`reanimate` never advancing, `can_reanimate`/`egg_fits` false):

```
test result: FAILED. 162 passed; 4 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

Only the four new tests failed (`a_zombie_reanimation_costs_two_and_a_half_thousand_mb`,
`the_reanimation_clock_completes_on_its_five_hundredth_tick`,
`a_reanimation_needs_a_spirit_an_egg_room_and_five_mb`,
`the_egg_joins_only_its_own_spirits_stack_with_room`); the 0.2.30 baseline is 161, and the
166 in the red run are 161 + the four stubbed rules + the new
`tank::tests::a_reanimator_carries_its_ten_buckets` (which passes: the tank code is not
stubbed). `fmt.log` is `EXIT:0`; the e2e job was skipped by the `needs: ladder` gate.

### Runs

| Run | Result | What it taught |
|---|---|---|
| 50594291422 | `fmt --check` `EXIT:1` | six rustfmt diffs (five in the new `reanimator.rs`, one in a `tank.rs` test); applied exactly as printed |
| **50594966974** | **red** | 162 passed / 4 failed - the red proof above |
| 50595623988 | clippy `EXIT:101` | `needless_return` in `clear_box`; 166 tests passed |
| 50596028806 | e2e red at BG | `cannot aim at the floor under 216,100,-10`: the machine stands between the player and the block below itself; the aim moved to the floor cell beside it |
| 50599680835 | green | default e2e `PASS` + `EXIT:0`, inverted `SELFTEST=1` `EXIT:1`, 13 frames |
| 50603941031 | family inversion attempt | the main e2e flaked in the pre-existing BF furnace phase (`the zombie cook dropped nothing`); the inverted leg never ran |
| **50608478920** | **family inversion green** | the full e2e passed and `SELFTEST=reanimator` was accepted: `FAIL: the reanimator spent 2500 mB, expected 0 (tank 0)`, `EXIT:1`, 16 frames |
| 50617348281 | e2e red at BF again | the same BF flake. Root cause measured: the zombie's rotten flesh is `set_count uniform 0..2`, so an empty cycle is legitimate (1/3); the BF assertion was a harness flake, now a bounded four-attempt retry (harness only - `tools/` is not packed) |
| **50622572979** | **final green** | the final tree (the pickaxe-tag rows and the BG survival breaks): e2e `PASS` + `EXIT:0`, inverted `SELFTEST=1` `EXIT:1`, 13 frames |

### Deviations this slice adds

1. **One egg item for every spirit.** Upstream's product is the mob's own vanilla spawn egg
   (`SpawnEggItem.byId(entityType)`); the pin has no entity-type -> egg mapping, so the port
   registers `evilcraft:spirit_spawn_egg` and writes `minecraft:entity_data {id: <spirit>}` on the
   produced stack. The game's spawn-egg use reads exactly that component, so the egg spawns the
   boxed mob (proved in game: a zombie egg from the output slot spawned a zombie).
2. **The output slot merges by item *and* entity.** Upstream compares the spawn-egg item and the
   stack limit; with one shared item a chicken egg would merge into a zombie stack and lose its
   type, so `runtime::egg_fits` also compares the contained entity.
3. **The `on` block state, its model and the light are not carried**: a content block has no
   boolean property (the same gap as the spirit furnace's `active`). The jar's `on` model is
   carried and mapped from the template's `lit=true`, which the tick never sets.
4. **The machine's crafting recipe is not carried** (`blood_infusion_core` and `c:storage_blocks/iron`
   are not carried), so the block is creative-only like the furnace.
5. **The comparator output of the reanimator is not published** (the slice-12 cache is wired per
   machine; the reanimator's tank is not one of its rows). The readout is the tank's evidence.
6. **The GUI texture is not carried**: the screen draws a plain panel with the tank and the clock
   (the two drawn lines overlap at x=62 exactly as the Spirit Furnace's do).
7. **The upgrade slots exist but their promises are not applied** (speed, efficiency, the tier
   tank multiplier): those items are not carried, so no carried item can raise them.

### Upstream defects fixed

None found in this family. (The earlier slices' list stands.) This port's own defect, found by the
dialect gate and fixed here: `spirit_reanimator` (and `spirit_furnace`, from slice 30) declared
`requires_tool` while `minecraft:mineable/pickaxe` did not list them, so a survival break would
have dropped nothing; both rows are now in the tag and BG 6 proves both drops. The BF harness
assertion on the zombie cook was a flake (the zombie's rotten flesh is `set_count uniform 0..2`,
so an empty cycle is legitimate 1/3 of the time) and is now a bounded four-attempt retry.

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `spirit_reanimator` block, item, blockstate, off/on models, four textures, lang, creative row | **tested** | BG: placed and read back; its eight-slot menu opened (frame read-open) |
| the eight-slot menu (container, box, egg, output, four upgrades) and the screen | **tested** | BG 1: `open_menu` counted eight mod slots; the frame shows them |
| the ten-bucket tank and the container slot | **tested** | BG 2-3: `/evilcraft blood` set 2,500; the cycle spent exactly 2,500 |
| the reanimate clock (5 mB x 500 ticks, egg, output fit, box clear) | **tested** | BG 3: 500 ticks, out `evilcraft:spirit_spawn_egg@1 entity minecraft:zombie`, tank 2,500 -> 0, box none, egg empty |
| a stalled clock spends nothing (no egg) | **tested** | BG 2: 70 ticks with a box and blood, no egg: tank unchanged, progress 0 |
| the egg type follows the box | **tested** | BG 5: a chicken box makes `entity minecraft:chicken` |
| the produced egg is a real spawn egg | **tested** | BG 4: taken from slot 303 through the menu, used on the floor, zombie count 0 -> 1 |
| the block's loot table and `minecraft:mineable/pickaxe` membership | **tested** | BG 6: a survival break with a pickaxe drops `evilcraft:spirit_reanimator`; the same for `evilcraft:spirit_furnace` (its tag row was missing too, found by the dialect gate in this slice) |
| the `on` state, its model, the light | not ported | deviation 3 |
| the crafting recipe | not carried | deviation 4 |
| the comparator output | not ported | deviation 5 |
| the GUI texture | not carried | deviation 6 |
| the upgrade effects and the tier multiplier | not ported | deviation 7 |
| the vengeance spirit capture that fills the box | not ported | the spirit entity is not carried (slice 30 deviation 2) |

### Green (hosted, run 50622572979, GitHub-hosted ubuntu-24.04, final tree)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **166 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = 7e86f9f2...`, `BUILD_CMP=identical`, 415,706 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` |
| e2e | **PASS + `EXIT:0`** (phase BG included) |
| inverted `SELFTEST=1` | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 52 ticks (damage 218)`, `EXIT:1` |
| inverted `SELFTEST=reanimator` (run 50608478920) | `(selftest: must fail) asserting the reanimator spent nothing` -> `FAIL: the reanimator spent 2500 mB, expected 0 (tank 0)`, `EXIT:1` |
| shot gate | `SHOT_GATE=PASS`, 13 frames (16 in the inversion run) |

The first green of the same code and harness shape (minus the survival breaks) was run 50599680835,
package 415,689 B `b85dfea3...`; the final addendum (the two pickaxe-tag rows the dialect gate found
missing and the BG survival breaks that prove them) re-cut it to 415,706 B `7e86f9f2...`.

Delivered after the post-mirror packaging corrections (no code changed; `runtime byte-identical`):
the packed `Cargo.lock` removed (R10) and `LICENSE-NOTICE.md` refreshed from the tree. Final:
**413,406 B**, sha256 `1edc23b4de00dea6bcd6a558e3d63acb109801a2e9c7fd6c67212cc67b0e43a9`;
provenance `ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.31.txt`.

### The in-game leg (hosted, run 50622572979)

The BG transcript, verbatim from `e2e-human.log`:

```
== BG: the Spirit Reanimator turns a boxed spirit and an egg into its spawn egg (0.2.31) ==
  Spirit Reanimator [216, 101, -10]: tank 0/10000 mB, state idle, progress 0/500, box none, egg empty@0, out empty@0, t=39005
  shot: .../e2e-shots/spirit-reanimator-menu.png (the spirit reanimator's eight-slot menu at 216,101,-10)
  Spirit Reanimator [216, 101, -10]: tank 2500/10000 mB, state idle, progress 0/500, box minecraft:zombie, egg empty@0, out empty@0, t=39073
  Spirit Reanimator [216, 101, -10]: tank 2500/10000 mB, state idle, progress 0/500, box minecraft:zombie, egg empty@0, out empty@0, t=39157
  Spirit Reanimator [216, 101, -10]: tank 0/10000 mB, state idle, progress 0/500, box none, egg empty@0, out evilcraft:spirit_spawn_egg@1 entity minecraft:zombie, t=39699
  500 ticks: 2500 mB for one egg, out evilcraft:spirit_spawn_egg@1 entity minecraft:zombie
  the egg from the output slot spawned a zombie: zombies 0 -> 1
  Spirit Reanimator [216, 101, -10]: tank 0/10000 mB, state idle, progress 0/500, box none, egg empty@0, out evilcraft:spirit_spawn_egg@1 entity minecraft:chicken, t=40349
  break: {"block":"minecraft:air","drops":{"evilcraft:box_of_eternal_closure":1,"evilcraft:spirit_reanimator":1,"evilcraft:spirit_spawn_egg":1},"picked_up":{},"items_left_on_ground":3}
  break: {"block":"minecraft:air","drops":{"evilcraft:spirit_furnace":1},"picked_up":{"evilcraft:spirit_reanimator":-1,"minecraft:diamond_pickaxe":-1},"items_left_on_ground":1}
```

**Fail-capable, four ways.** (1) The family inversion `SELFTEST=reanimator` inverts the spent amount and fails on exactly 2,500 (`FAIL: the reanimator spent 2500 mB, expected 0 (tank 0)`), and the generic `SELFTEST=1` leg inverts the first repair. (2) The no-egg differential: the same box, the same blood and 70 ticks leave the tank and the progress untouched - a machine that ignored its egg slot fails. (3) The type differential: a chicken box makes a chicken egg where the zombie box made a zombie one - a machine that always produced one type fails. (4) The exact spend: 2,500 mB in and 0 left after 500 ticks, and the egg that the output slot really held spawned a zombie when used.

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 2e9d4e6a63b15d8d5648ef449f1571a0421a20bbc4324923685d7f175ca56ae9, verdict recorded, PNGs deleted

The reanimator menu frame shows the title, the four machine slots and four upgrade slots, the "0 / 10000 mB" and "0 / 500 t" lines and the player inventory, agreeing with the parsed readout (tank 0/10000, progress 0/500). Verdict text: `ports/_shared/evidence/evilcraft/shots-50622572979/VERDICT.txt`; the PNGs were deleted.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

### Changelog for the record (0.2.31, verbatim)

> 0.2.31 - the Spirit Reanimator: a boxed spirit, one egg and 2,500 mB of blood (5 mB
> over 500 ticks) become that mob's spawn egg, the box cleared; the pin has no
> entity-type to egg mapping, so one carried `evilcraft:spirit_spawn_egg` names the mob
> in `minecraft:entity_data`, the component the game's spawn-egg use reads. The
> reanimator and the spirit furnace join `minecraft:mineable/pickaxe` (both dropped
> nothing in survival before), and the spirit furnace's flaky zombie-cook assertion
> retries a bounded four times. 166 tests, two identical hosted builds, a hosted leg
> green with the new fail-capable phase BG, the SELFTEST=reanimator family inversion
> accepted, 13 frames read-open and deleted.

## Slice 32 (0.2.32) - the Vengeance Spirit and the Box of Eternal Closure's capture (2026-12-21)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.32** on top of the registry `main` head 0.2.31 (ours, merged 2026-12-20) - an
Update of our own entry; the registry entry, the PR and the ledger are the orchestrator's.

### The gap this slice closes, and why this family

Slice 30's deviation 2 and slice 31's coverage row:

> the vengeance spirit capture that fills the box | not ported | the spirit entity is not carried

The box is already the input of the Spirit Furnace and the Spirit Reanimator, so a captured
spirit is the first in-game source instead of `/give`. It is a `deep` family (entities + AI)
in the port's tier: a mob type, an entity Part and the box's block entity.

### The gate

- `licence-gate.py evilcraft` -> `evilcraft: CC-BY-4.0  status=ported -> dispatchable`, exit 0.
- `dispatch-gate.py evilcraft` -> `OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head 0.2.31 (ours); no open evilcraft PR; **0.2.32 unused**.
- Delivered package at the gate: 0.2.31, 413,406 B, sha256 `1edc23b4...`; manifest 0.2.31.
- The carried jar re-read at the gate: `evilcraft-1.21.1-neoforge-1.2.100.jar`, sha256
  `48843165e7b4d4ecb2bd3b854c272305d60469a5409e8f35f47f5f15e2a6db20`; its vengeance-spirit
  entries: `EntityVengeanceSpirit`, `EntityVengeanceSpiritData`, `EntityVengeanceSpiritSyncedData`,
  `BlockBoxOfEternalClosure`, `BlockEntityBoxOfEternalClosure`, the box's blockstate/models/texture,
  the spirit's sounds, `GameTestsVengeanceSpirits` and the box's loot table with
  `evilcraft:copy_box_of_eternal_closure_data`.

### The brief vs the artefact

- The brief's "kill it while a Box of Eternal Closure is carried" is **not** the capture rule.
  The artefact's rule (`BlockEntityBoxOfEternalClosure.TickerServer` -> `pullEntity` ->
  `captureSpirit`): an empty box searches for the nearest **frozen**, non-swarm spirit within
  **10 blocks**, pulls it toward the block, and captures it when the spirit's bounding box
  (inflated 0.5) intersects the box. A box that holds a spirit is closed and searches nothing.
  The port follows the artefact.
- The brief's `SELFTEST=spirit` inversion of the captured id is carried as written.
- The closing half of the brief's assertion - the same box in the Reanimator with an egg and
  2,500 mB produces `out ... entity <id>` - is carried as written.

### What is in it

| Half | What | Source |
|---|---|---|
| Entity | `evilcraft:vengeance_spirit`: a living content type copying `minecraft:zombie` (`"attributes": {"minecraft:movement_speed": 0.0}`), its lang entry, and an `EntityPart` ticking after the template's | `EntityVengeanceSpirit`, `EntityVengeanceSpiritConfig` |
| Spirit state | `SpiritData` attachment (`inner`, `remaining`, `frozen`) with its codec; a fresh spirit lives `SPIRIT_REMAINING` = 625 ticks (upstream 250..1,000 at random) | `EntityVengeanceSpiritData` |
| Spirit tick | a frozen spirit spends one frost tick and keeps its life; otherwise its life falls by one, and at zero it removes itself | `EntityVengeanceSpirit.aiStep` |
| Box | `evilcraft:box_of_eternal_closure`: smithing-table template, hardness 2.5, resistance 2.5, requires tool, iron sounds, the jar's texture, blockstate and a cube model, lang, self-drop loot table, `minecraft:mineable/pickaxe` | `BlockBoxOfEternalClosureConfig` |
| Box entity | the type and Part, its tick | `BlockEntityBoxOfEternalClosure` |
| Capture | nearest frozen non-swarm spirit of the level within 10 blocks; pulled 0.25 blocks a tick toward the block's centre; captured (inner id into the saved `spirit`) when its box grown by 0.5 reaches the block, the spirit discarded | `findNextEntity`, `pullEntity`, `captureSpirit` |
| Box item data | a broken box's item carries `minecraft:custom_data {spirit: <id>}`; placing it merges the spirit back (`itemStackDataToTile`) | `LootFunctionCopyBoxOfEternalClosureData`, `ItemBlockBoxOfEternalClosure` |
| Readouts | `/evilcraft spirit <pos> <radius>`, `/evilcraft spirit spawn <inner> <pos> <frozen>`, `/evilcraft box <pos>` - harness only | this port |

The rules are `runtime::{spirit_tick, box_takes, box_absorbs, within_reach, pull_step}` with
their unit tests; `src/spirit.rs` and `src/eternal_box.rs` are the game side.

### Pin surface (checked first)

- `Registrar::declare_general_entity` + `EntityPart::general_entity_tick` exist, and a general
  entity spawned with `LevelRef::spawn_entity(SpawnBody::General)` ticks through its parts. But
  `Host::entity_kind` answers **None** for a general entity (`native_entity_kind.rs`,
  `Target::General(_) => return None`), so a port cannot recognise its own general entity by
  type - and the box has to. The spirit is therefore a **living content type copying a vanilla
  template** (`data/evilcraft/horizon/entity_type/vengeance_spirit.json`, `minecraft:zombie`):
  a real mob whose type id is `evilcraft:vengeance_spirit`, whose Part hears
  `general_entity_tick` after the template's own tick (#20596, `template_tick.rs`), and whose
  state lives in an attachment.
- `AttachmentType` with a codec, `Holder::Entity`, `spawn_mob`, `block_entity_tick`,
  `block_drops`, `ItemPart::on_block_placed_by`, `merge_data`, `merge_nbt`.
- **Measured gap: `LevelRef::entities_in` (`Level.getEntities`) does not return a mob of a mod's
  template-copied living type** (runs 50671231121 and 50677264790: the box query read 0
  entities while `level_all_entities` listed the spirit). The box and the readout scan
  `all_entities` and filter by reach themselves. Issue shape: *"Level.getEntities does not
  return a mob of a mod's template-copied living type"*.
- `block_entity_submit` exists (a block entity's renderer), so the box's spirit display is expressible later.

### TDD: the red proof (hosted, run 50637703367)

The tree with the rules' API, its unit tests and the rule bodies stubbed (`spirit_tick` a no-op,
`box_takes`/`box_absorbs` false, `pull_step` no move):

```
test result: FAILED. 166 passed; 5 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

Only the five new tests failed, each on its assertion; the 0.2.31 baseline is 166. `fmt.log` is
`EXIT:0`; the e2e job was skipped by the `needs: ladder` gate.

### Runs

| Run | Result | What it taught |
|---|---|---|
| 50632533328 | `fmt --check` `EXIT:1` | first rustfmt diffs in the new files |
| **50637703367** | **red** | 166 passed / 5 failed - the red proof above |
| 50639487942 | e2e red at BG | `evilcraft:spirit_reanimator did not break`: the zombie the egg phase had just spawned stood in the attack's way (a pre-existing harness flake); `break_survival` now clears zombies near the site and retries a bounded three times |
| 50646935839 | e2e red at BH | no `/evilcraft spirit` reply: the readout used `entities_in` |
| 50654699434 | `fmt --check` `EXIT:1` | the match arms' formatting |
| 50656548819 | e2e red at BH | the same no-entity readout with the spirit as a general entity |
| 50662636847 | e2e red at BH | the same with the spirit as a template mob: `entities_in` still returned nothing |
| 50669719143 | `fmt --check` `EXIT:1` | the diagnostic line's formatting |
| 50671231121 | e2e red at BH | `All entities: 84, vengeance spirits 3` beside the box query's `0 of 0`: `entities_in` misses the template mob; the box switched to `all_entities` |
| 50677264790 | e2e red at BH | the spirit line was not the zombie's: the box had pulled the spirit off its spawn cell, so `sp_read` now queries the box centre (r=10) and matches the inner id |
| 50685661966 | e2e red at BH | the held box's component reads `{spirit: "minecraft:zombie"}` (with a space); the assertion's grep was fixed |
| 50698605451 | e2e red at BH | `the minecraft:diamond_pickaxe is not in hand: 'evilcraft:box_of_eternal_closure'` - the pickup left the box in hand; the phase re-selects the pickaxe |
| **50709202127** | **green** | the default leg: `PASS` + `EXIT:0`, inverted `SELFTEST=1` `EXIT:1`, 14 frames |
| **50714296450** | **family inversion green** | the same tree and package: default `PASS`, `SELFTEST=spirit` accepted (`FAIL: the box captured 'minecraft:zombie', expected minecraft:chicken`, `EXIT:1`), 17 frames |

The circuit breaker refused several dispatches between these runs (GitHub queue backlog); each
was retried when the queue reopened (`ROUTE_ADMISSION` in the run evidence).

### Deviations this slice adds

1. **The spirit is a living content type copying `minecraft:zombie`**, not upstream's own
   `EntityNoMob` subclass: its AI, health, sounds and model are the zombie template's, and the
   inner mob's model is not drawn (upstream draws the inner entity's model).
2. **The box's spirit is the inner entity id string** in `minecraft:custom_data {spirit}`,
   not upstream's typed `evilcraft:box_spirit` component carrying the whole spirit NBT
   (inner, remaining life, frost, swarm tier, player id and name).
3. **The box's chest shape, its horizontal facing and its BER are not carried**: a
   smithing-table cube.
4. **The box searches every tick** where upstream runs `efficientTick` (one tick in ten):
   a cost, not a rule.
5. **The pull is a teleport of 0.25 blocks a tick** toward the block's centre; upstream changes
   the spirit's delta movement through its physics.
6. **The frost pauses the spirit's remaining life only**: upstream's `isImmobile` also stops
   its AI and movement, and the pin gives a mod no AI write on a mob.
7. **No Vengeance Focus and no anti-vengeance beam**: the harness command sets the frost;
   upstream's frozen spirits come from the beam.
8. **Not carried**: the swarm spirit and its tiers, player spirits (the box's player id and
   name), the inner mob's own death drops, the spirit's renderer, the box's player-contents
   display and the Vengeance Ring's direct-to-player targeting.

### Upstream defects fixed

None found in this family. This port's own defects the runs found and fixed: the box and the
readout now scan `all_entities` (the pin's `entities_in` misses template mobs - a pin gap, not
a port bug, but the port must not depend on the missing answer), a filled box's readout reports
`target none` (it searched like an empty one), and the harness fixes listed in the runs table.

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| `vengeance_spirit` entity type, its lang, its template attributes | **tested** | BH: spawned by command, listed by `/evilcraft spirit` as `kind evilcraft:vengeance_spirit` at its position |
| the spirit's life and frost rules | **tested** | unit tests; in game the frozen zombie reads `frozen 1192, remaining 625` (held) while the unfrozen cow's remaining counts down |
| the box block, item, texture, model, lang, loot | **tested** | BH: placed, read, broken in survival (drops itself), placed back |
| the capture: 10-block reach, the frost gate, the pull, the absorb | **tested** | BH: a frozen spirit 9 blocks away captured (target `at 4.06` then `spirit minecraft:zombie`), a frozen one 12 blocks away not a target, an unfrozen one 6 blocks away never taken |
| the box item carries the captured spirit | **tested** | BH: the held box's `minecraft:custom_data {spirit: "minecraft:zombie"}`; a placed-back box reads `spirit minecraft:zombie` |
| the two machines read a captured box | **tested** | BH: the Spirit Furnace reads `spirit minecraft:zombie`; the Spirit Reanimator spends exactly 2,500 mB into `out evilcraft:spirit_spawn_egg@1 entity minecraft:zombie` |
| the spirit's own AI, attack, targeting, rendering | not ported | deviation 1 (the zombie template's) |
| the inner mob's model and death drops | not ported | deviations 1, 8 |
| the Vengeance Focus and the anti-vengeance beam | not ported | deviation 7 |
| swarm and player spirits, the Vengeance Ring | not ported | deviation 8 |
| the box's chest shape, facing and BER display | not carried | deviation 3 |

### Green (hosted, run 50709202127, GitHub-hosted ubuntu-24.04)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **172 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = 3bc8a5d7...`, `BUILD_CMP=identical`, 428,662 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` |
| e2e | **PASS + `EXIT:0`** (phase BH included) |
| inverted `SELFTEST=1` | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 53 ticks (damage 217)`, `EXIT:1` |
| inverted `SELFTEST=spirit` (run 50714296450) | `(selftest: must fail) asserting the captured spirit is not the zombie's` -> `FAIL: the box captured 'minecraft:zombie', expected minecraft:chicken`, `EXIT:1` |
| shot gate | `SHOT_GATE=PASS`, 14 frames (17 in the inversion run) |

Delivered after the two post-mirror packaging corrections (no code changed; `runtime
byte-identical`): the packed probe `Cargo.lock` removed (R10) and the archive's root
`LICENSE-NOTICE.md` refreshed from the tree's; the build's generated `layouts.json` (it carries
the new `SpiritData` layout) replaced the tree's stale copy. Final: **426,310 B**, sha256
`6bf0f5274868e4684fffbe587f6df4bf5b40d069053058dcd1870bb7f18671b3`; provenance
`ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.32.txt`.
`verify-sdk-package.py evilcraft` -> 1/1 package(s) verified, `runtime byte-identical`,
`package matches the tree`.

### The in-game leg (hosted, run 50709202127)

The BH transcript, verbatim (the harness's own lines):

```
== BH: a frozen Vengeance Spirit is captured by a Box of Eternal Closure (0.2.32) ==
  Box of Eternal Closure [222, 101, -16]: spirit none, target none, t=40571
  Box of Eternal Closure [222, 101, -16]: spirit none, target none, t=40617
  Box of Eternal Closure [222, 101, -16]: spirit none, target none, t=40663
  Vengeance Spirit id 2025 inner minecraft:zombie, frozen 1192, remaining 625, t=40681
  Box of Eternal Closure [222, 101, -16]: spirit none, target 2025 at 4.06, t=40693
  Box of Eternal Closure [222, 101, -16]: spirit minecraft:zombie, target none, t=40727
  shot: .../e2e-shots/eternal-box.png (the Box of Eternal Closure at 222,101,-16)
  break: {"block":"minecraft:air","drops":{"evilcraft:box_of_eternal_closure":1},"picked_up":{},"items_left_on_ground":1}
  the dropped evilcraft:box_of_eternal_closure: Player86039 has the following entity data: {components: {"minecraft:custom_data": {spirit: "minecraft:zombie"}}, count: 1, id: "evilcraft:box_of_eternal_closure"}
  Spirit Furnace [226, 101, -10]: formed=false, size 0x0x0, inner 0x0x0, tank 0/10000 mB, state idle, progress 0/0, box evilcraft:box_of_eternal_closure@1, spirit minecraft:zombie, fits=false, drops [], t=41065
  Box of Eternal Closure [224, 101, -10]: spirit minecraft:zombie, target none, t=41131
  break: {"block":"minecraft:air","drops":{"evilcraft:box_of_eternal_closure":1},"picked_up":{},"items_left_on_ground":1}
  the dropped evilcraft:box_of_eternal_closure: Player86039 has the following entity data: {components: {"minecraft:custom_data": {spirit: "minecraft:zombie"}}, count: 2, id: "evilcraft:box_of_eternal_closure"}
  Spirit Reanimator [230, 101, -10]: tank 0/10000 mB, state idle, progress 0/500, box none, egg empty@0, out evilcraft:spirit_spawn_egg@1 entity minecraft:zombie, t=41891
```

**Fail-capable, four ways.** (1) The family inversion `SELFTEST=spirit` inverts the captured
id and fails on it (`FAIL: the box captured 'minecraft:zombie', expected minecraft:chicken`),
and the generic `SELFTEST=1` leg inverts the first repair. (2) The reach differential: a frozen
spirit 12 blocks away is not even a target while one 9 blocks away is captured. (3) The frost
differential: an unfrozen spirit 6 blocks away, in reach, is never taken. (4) The exact spend:
the Reanimator's tank of exactly 2,500 mB ends at 0 with the zombie egg in its output.

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 14 frame(s), sha256 0b877a3ece9ee74043134fa4f9c9425de4802568ff1b465036a33cc0ca437711, 678660ea2ce83f94804c3abbeb7f2108a067422af3a50be8396fa4d3d3edb06d, 93ac357f5951d8d7c1811dd9d506170b337242a82f98f3e7fbe337269d825a57, e4bee942844fad1dd1a509af21e57d5f22a065e7d58bfce6af002a63bbe3f673, 7def51398001608ce99cb4622123c6f8ad3a5e2243fa9040d885cccf359ddd32, 7f4a0082bcc5bb64f59ab7a1dfc3d5d2da04a0f55a57a43e8bbe8ece8b241fc3, 7c456edf914570d1ed9d6a7cadc6e0c9796115abf05b7892337d3f37464fa4dc, 9fc4ebb7efc52c5f0850e714c2c98fb1d3311e20f007e7d8ef2a11418292ff65, aeb2748c35d788723f996e8fafabe93718c0a0dafa6b48f888ba1554066b4d8e, bb058ea2561456c17da245b6048c56d171b83ed40c6825d17a283abd29e26eb3, 3439091da9c5d44ac133e6289e7b156bb9213086d9be3de69fc469e5162524fc, 7a5008ad62b702c40004a14b2bcd136548e9888289171b367e614c0a041d99a0, 1978e4851c77c5c874648c54ce96b1d656df0706a1a1d849cd4f94e92217c13b, ed5a96d7b25988a801d50a09a5ac02537009731b3859305b0f72f2595d141811, verdict recorded, PNGs deleted

The BH frame agrees with its parsed assertions: the box (the carried purple texture) with the
captured Vengeance Spirit (the template's zombie model) above it, and the chat showing the pull
(`target 2025 at 4.06`) then the capture (`spirit minecraft:zombie, target none`). The older
phases' frames agree with their readouts (the chalice bowl surface rising with the fill, the
menus' titles, slots and drawn lines, the sanguinary's drawn tank line reading 0 mB where the
parsed readout reads the virtual tank - the recorded deviation of slice 29). Verdict text:
`ports/_shared/evidence/evilcraft/shots-50709202127/VERDICT.txt` and
`shots-50714296450/VERDICT.txt`; the PNGs were deleted.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

### Changelog for the record (0.2.32, verbatim)

> 0.2.32 - the Vengeance Spirit and the Box of Eternal Closure's capture: the spirit
> is a living content type carrying the inner mob type, a 625-tick life and a frost
> that pauses it; a placed box searches 10 blocks, pulls the nearest frozen non-swarm
> spirit in and captures it when it reaches the block, its item carrying the spirit
> and a placed-back box restoring it; the Spirit Furnace and Reanimator read the
> captured box. 172 tests, two identical hosted builds, hosted e2e green with phase
> BH, SELFTEST=1 and SELFTEST=spirit accepted, frames read-open and deleted.

## Slice 33 (0.2.33) - the Box of Eternal Closure's chest shape, facing and BER spirit display (2026-12-21)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.33** on top of the registry `main` head 0.2.32 (ours) - an Update of our own
entry; the registry entry, the PR and the ledger are the orchestrator's.

### The gap this slice closes, and why this family

Slice 32's coverage row, unchanged from slice 30's deviation 3:

> the box's chest shape, facing and BER display | not carried | deviation 3

The box was a smithing-table cube: no chest shape, no `facing` and no renderer, while the
jar's `BlockBoxOfEternalClosure` is a facing chest and its `RenderBlockEntityBoxOfEternalClosure`
draws in the world. It is a `deep` family (a custom block-entity renderer) inside the port's
tier, and the pin stamps `block_entity_submit` (v1, client, listen),
`block_entity_render_bounding_box` (v1, client, collect), `block_entity_update_tag`
(v1, server, replace), `state_for_placement` and the draw helpers `ClientHost::bake_layer`
and `BlockEntityDrawContext::model_part` (re-gated 2026-12-22, evidence
`ports/_shared/evidence/evilcraft-topup/regate-0.2.33/surface-regate.log`).

### What is in it

| Half | What | Source |
|---|---|---|
| Chest shape | `data/evilcraft/horizon/block/box_of_eternal_closure.json`: the `facing` enum (north/south/east/west, default north) on the smithing-table template, `shapes` 8 px wide and 0.43 high per axis pair (`SHAPE_EW`/`SHAPE_NS`), hardness 2.5, resistance 2.5, requires tool, iron sounds | `BlockBoxOfEternalClosureConfig` |
| Chest model | the jar's `box.json` + `box_lid.json` merged into `models/block/box_of_eternal_closure.json`, the four-variant blockstate (the jar's own y rotations: east 0, south 90, west 180, north 270), the item model | the jar's assets |
| Facing on placement | `Box::state_for_placement` sets `facing` from the placer's yaw through `runtime::horizontal_facing` (vanilla `Direction.fromYRot`) | `BlockBoxOfEternalClosure.getStateForPlacement` |
| Client sync | `Box::block_entity_update_tag` sends the captured `spirit` to the client's box copy | `BlockEntity.getUpdateTag` |
| BER | `Box::block_entity_submit` bakes the inner mob's `#main` layer (`host.bake_layer`) and draws it above the chest with `draw.model_part`, turned by `runtime::display_rotation(facing)`; the scale/translate is the model frame `render_living_pre` documents | `RenderBlockEntityBoxOfEternalClosure` (the rotation only) |
| Readout | `/evilcraft box <pos>` ends `draw <id> <count>` from `runtime::box_display`/`box_draw_count` - harness only | this port |

The rules are `runtime::{horizontal_facing, box_display, box_draw_count, display_rotation}`
with their unit tests; `src/eternal_box.rs` is the game side.

### The brief vs the artefact

- The brief's family line says "the jar's `RenderBlockEntityBoxOfEternalClosure` draws the
  contained spirit above the box". The artefact says otherwise: the upstream renderer draws
  the **box model, an animated lid, the inner end-portal face while open and a beam to the
  *target* spirit** - never the contained mob's model (source read 2026-12-21,
  `CyclopsMC/EvilCraft` tag `1.21.1-1.2.99`). The port carries the brief's contained-spirit
  display and records the difference as a deviation (3 below).
- The brief's assertion - "the filled box reports `draw zombie 1`, the empty box
  `draw none 0`" - is carried as written (phase BI).
- The family inversion `SELFTEST=boxdisplay` is **not proven**: run 50855478774 failed
  earlier, at the pre-existing chalice BER assertion
  (`FAIL: the full tank's surface row 308 is not above the half tank's 308`), so the BI
  inversion never ran. The earlier receipt line that called it accepted is corrected here
  and in `RECEIPT.md`; BI's fail-capability stands on the filled/empty differential, the
  facing differential and the collision assertion (below), not on that inversion.

### Pin surface (checked first)

- Present at 7ec3f5b: `block_entity_submit`, `block_entity_render_bounding_box`,
  `block_entity_update_tag`, `block_entity`, `state_for_placement`, `ClientHost::bake_layer`,
  `BlockEntityDrawContext::model_part` (the greps above).
- Absent: a mapping from an entity id to its model layer and its texture. `bake_layer`
  takes a layer name and `model_part` a sprite, and nothing answers either from an entity
  id; the port carries the eight-row `BOX_DISPLAYS` table instead (deviation 1).

### TDD: the red proof (hosted, run 50744623910)

The tree with the rules' API, their unit tests and the rule bodies stubbed:

```
test result: FAILED. 172 passed; 5 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

Only the five new tests failed (`a_yaw_turns_into_vanillas_horizontal_facing`,
`a_contained_spirit_draws_only_the_models_the_game_has`,
`the_box_counts_one_model_per_drawn_spirit`, `the_spirit_turns_with_the_box`,
`the_readout_drops_only_vanillas_namespace`); the 0.2.32 baseline is 172.

### Runs

| Run | Result | What it taught |
|---|---|---|
| **50744623910** | **red** | 172 passed / 5 failed - the red proof above |
| 50746730187 | `fmt --check` `EXIT:1` | a rustfmt diff in the facing doc comment; the e2e job was skipped by `needs: ladder` |
| 50751495896 | e2e red | the pre-existing chalice BER phase: `FAIL: the full tank's surface row 308 is not above the half tank's 308` (a flake: it passes in other runs) |
| 50763619151 | e2e red | `FAIL: an aim above the box still hits it (a full cube?)` - the shape was a full cube before the 0.43 shapes were declared |
| 50779856411 | e2e red | `FAIL: the zombie survived eight arrows` in the pre-existing BH bow-kill phase (the file is kept as `e2e-0.2.33-attempt1-bowkill-flake.log`; it did not reproduce in the later runs) |
| 50805768248 | e2e red | `FAIL: a box placed from the west faces 'north', expected east` - the yaw convention was wrong; fixed to `Direction.fromYRot` and unit-tested at its boundaries |
| 50825125007 | e2e red | the launch command exited 3 - no game assertion ran |
| **50827864347** | **green** | the default leg: `PASS` + `EXIT:0`, inverted `SELFTEST=1` `EXIT:1`, 15 frames |
| 50855478774 | `SELFTEST=boxdisplay` attempt | failed at the chalice BER before BI; the boxdisplay inversion did not run |

### Deviations this slice adds

1. **The display covers eight vanilla mobs** (`BOX_DISPLAYS`: zombie, chicken, cow, pig,
   sheep, skeleton, creeper, spider) with a fixed model layer and sprite each; the pin has
   no entity-id -> layer/texture mapping, so an inner mob not listed draws nothing (its
   readout is `draw none 0`). Upstream draws any inner entity through its renderer.
2. **The drawn model is the rest pose**: no walk animation, head tracking, baby scale,
   held items or equipment - the layer tree is drawn as baked.
3. **The port draws the contained spirit above the box**, where upstream draws the box and
   its lid, the inner end-portal face while open, and a beam to the *target* spirit (the
   brief's family text, recorded as a deviation from the artefact).
4. **The readout's `draw <id> <count>` is the runtime rule the BER runs, computed on the
   server**: it reports what the renderer would submit for that box, not what a client
   submitted.
5. **No `block_entity_render_bounding_box`**: the default bounds (the block plus a block
   of margin) are kept where upstream answers `AABB.INFINITE`; the half-scale model fits
   the margin.
6. **The lid is static**: the jar's lid geometry is merged into the carried model; there is
   no lid-angle state or animation.
7. **The delivered README still lists "the box's chest shape and BER" under "What it does
   not"**: README.md is packed into the `.hmod`, so correcting it without re-cutting the
   package would break `package matches the tree`. Left for the next package cut; the
   `CONTENT.md` inventory (not packed) is corrected.

### Upstream defects fixed

None found in this family. (The earlier slices' list stands.)

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| the box's chest shape, its 0.43 collision and the four facing variants | **tested** | BI: an item dropped from above rests at y=101.43 on the box (a full cube rests at 102.0); the two placed boxes read different facings from different sides |
| the box's `facing` state and the jar's four-variant blockstate | **tested** | BI: from the west `east`, from the south `north`; the unit test pins `Direction.fromYRot`'s boundaries |
| the BER spirit display (contained inner mob's model above the box, turned with the facing) | **tested, for the eight listed mobs** | BI: the filled box reads `draw zombie 1`, the empty one `draw none 0`; the `eternal-box-pair.png` frame read-open shows the zombie model over the filled box and none over the empty |
| the client sync of the captured spirit (`block_entity_update_tag`) | **tested** | the pair frame and the readout come from the client's box copy; the box placed back draws again |
| a spirit whose inner mob is not in the table | not ported | deviation 1 (no entity-id -> layer/texture mapping at the pin) |
| the inner mob's animation, held items, baby scale, equipment | not ported | deviation 2 |
| upstream's lid animation, inner end-portal face and target beam | not carried | deviation 3 |
| `block_entity_render_bounding_box` (upstream `AABB.INFINITE`) | not ported | deviation 5 |

### Green (hosted, run 50827864347, GitHub-hosted ubuntu-24.04)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **177 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = 259a5892...`, `BUILD_CMP=identical`, 433,906 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b  made for`) |
| e2e | **PASS + `EXIT:0`** (phase BI included) |
| inverted `SELFTEST=1` | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 52 ticks (damage 218)`, `EXIT:1` |
| family inversion `SELFTEST=boxdisplay` | **not obtained** (run 50855478774 failed at the chalice BER before BI) |
| shot gate | `SHOT_GATE=PASS`, 15 frames |

Delivered after the post-mirror packaging corrections (no code changed; `runtime
byte-identical`): the packed probe `Cargo.lock` removed (R10), the archive's root
`LICENSE-NOTICE.md` refreshed from the tree's and the build's generated `layouts.json`
replacing the tree's stale copy. Final: **431,554 B**, sha256
`f2a7ddb5afa26c1e44ee5e4552593a5a61feb9601d391e5ca7b8d1065681dac6`; provenance
`ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.33.txt`.
`verify-sdk-package.py evilcraft` -> 1/1 package(s) verified, `runtime byte-identical`,
`package matches the tree`.

### The in-game leg (hosted, run 50827864347)

The BI transcript, verbatim from `e2e-human.log`:

```
== BI: the Box of Eternal Closure's chest shape, facing and drawn spirit (0.2.33) ==
  Box of Eternal Closure [224, 101, -14]: spirit minecraft:zombie, target none, t=42587, draw zombie 1
  Box of Eternal Closure [226, 101, -14]: spirit none, target none, t=42599, draw none 0
  shot: .../e2e-shots/eternal-box-pair.png (the filled box at 224 and the empty one at 226, z=-14)
  facing: from the west east, from the south north
  the dropped item rests at y=101.43 on the box
```

**Fail-capable, four ways.** (1) The filled/empty differential: two boxes read in one leg,
one `draw zombie 1`, one `draw none 0` - a renderer that always draws, or never, fails one
of them. (2) The facing differential: two placements from different sides must differ; the
earlier run 50805768248 failed exactly that assertion on the wrong yaw convention. (3) The
collision: the item rests at 101.43, not a full cube's 102.0; run 50763619151 failed there
before the shapes were declared. (4) The inverted `SELFTEST=1` leg above. The family
inversion (`SELFTEST=boxdisplay`) did not run (run 50855478774 failed earlier).

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 15 frame(s), sha256 6497897b8139d611ccd23e5fb295ab2cf7442bd05e6a1e403e7423d5b31ec953, 678660ea2ce83f94804c3abbeb7f2108a067422af3a50be8396fa4d3d3edb06d, f9933cf171829e1d70276b8b5525e0ecfd858e7a0b5c8c914cb9bf65fe7d872e, f40423aa893e1f28a8bb6d316ceb65a871581fba9bd17c509f6805fd743a652e, c8c65e1a26fa0a54e64ba5c90e60c99a2b773bfc68c5fc140a78f1fe90ded7e1, 58fbbf963100dee3ca082191738fdfdb6ccb6b0249080dfbe7805235807c2bd7, e41438dd22e0cf14d1e1aef8409e649b63f49028712417ceffd46f136fd3d9fd, 9ea601a0582691a1de09d9c0d7caf1004526f1e15710cb86fe5e6c929fc8298f, 5ca62d0066aac6f840ad4e7d9d5b3a67e1aa0ee7c1210ba876bfb45b776d8216, b49296a8a0bdc2406f737ab016c694c19d5ccd4ace25c3d8d6c35a93601ec0fa, 9409fd4575886f3c84656c2cf105a4e571d8c23918e784a6a21993f7e300b1bb, 7b2e12b8e3473594e801712deb93ea57e2543c4823880f0b14a5d9e0a55cc52c, e3813b5b4b0dd8e2890410973fcd42582a294e3357812dc2a4f033f05d70d1c4, 7a7b4e3c0f8494919f739403a8ade51e058eda3b1c26dd733e6ccd89d6159fdb, d0ba371ac9ea78459066dd861a0e18bc3a46fc41f22371ccb66fac7bd3b097cd, verdict recorded, PNGs deleted

The BI frame agrees with its parsed assertions: the filled box (the purple chest) with the
contained zombie's model standing above it, the empty box beside it with no model
(`eternal-box-pair.png`), and the BH capture frame with the pulled-in spirit. The other
frames are the earlier phases' and agree with their readouts, with the recorded sanguinary
drawn-line deviation. Verdict text: `ports/_shared/evidence/evilcraft/shots-50827864347/VERDICT.txt`;
the PNGs were deleted.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

## Slice 34 (0.2.34) - the Box of Eternal Closure's lid animation and its inner end-portal face (2026-12-23)

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`, game 26.3, launcher 0.2.110.
Package **0.2.34** on top of the registry `main` head **0.2.32** (ours; the entry's newest
`[[versions]]` record) - an Update of our own entry; the registry entry, the PR and the ledger
are the orchestrator's. 0.2.33 is the locally delivered package recorded in
`ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.33.txt` (its section above is
untouched); **no open evilcraft PR** was found. The delivered `.hmod` at the port root was the
stale 0.2.33 build (431,554 B `f2a7ddb5…`) at this slice's gate; it now carries 0.2.34.

### The gap this slice closes, and why this family

Slice 33's coverage row and deviation 6:

> upstream's lid animation, inner end-portal face and target beam | not carried | deviation 3
> The lid is static: the jar's lid geometry is merged into the carried model; there is
> no lid-angle state or animation.

The jar's `BlockEntityBoxOfEternalClosure` animates its `lidAngle` from 0 to `START_LID_ANGLE`
(65 degrees) at `LID_STEP` (11.5) a tick - six ticks end to end - and its
`RenderBlockEntityBoxOfEternalClosure` turns the lid about its hinge and draws the inner
end-portal face while the lid is off closed. It is a `deep` family (a block entity's tick plus
its renderer) inside the port's tier, and the pin stamps `block_entity_submit`,
`block_entity_update_tag`, `block_entity_tick`, `BlockEntityDrawContext::{cube, quad,
rotate_about, push, pop, model_part}` and `ClientHost::bake_layer`.

### What is in it

| Half | What | Source |
|---|---|---|
| Lid rule | `runtime::{BoxLid, BOX_LID_OPEN_ANGLE, BOX_LID_STEP, box_lid_initial, box_lid_state, box_lid_tick, box_lid_opens_on_click, box_lid_fraction, box_lid_text, box_lid_rotation}` | `BlockEntityBoxOfEternalClosure` (`START_LID_ANGLE`, `LID_STEP`, `State`, `updateLidAngle`, `initializeState`, `initializeLidAngle`) |
| Saved state | `lidAngle` (float degrees) and `lidOpen` (int end) in the box's saved compound; a box holding a spirit starts closed at 0, an empty one open at 65; the client update tag carries both | `BlockEntityBoxOfEternalClosure.lidAngle` and its `State` |
| Click | `use_without_item`: an empty-hand click on a **closed** box opens it (sets the end to open); any other lid state is untouched | `BlockBoxOfEternalClosure.useWithoutItem` |
| Tick | one `block_entity_tick` step moves the lid one step, saves the end and the angle, syncs the client, and a lid that **finished opening releases** the contained spirit | `TickerServer` (`updateLidAngle`, `onBoxOpened` -> `releaseSpirit`) |
| BER | `block_entity_submit` turns with the blockstate's own y, draws the end-portal quad at the jar's 0.75 height while the lid is off closed, then rotates the two lid cubes about the hinge (`-angle` about z at `[0.75, 0.375, 0]`); the contained spirit's model above stays (slice 33's display) | `RenderBlockEntityBoxOfEternalClosure` |
| Readout | `/evilcraft box <pos>` ends `lid <fraction>` from `box_lid_text` - harness only | this port |

The eight new unit tests pin: the initial pair (a spirit-holding box closed, an empty one open),
the state names at both ends and between, the six-tick open at `11.5, 23, 34.5, 46, 57.5, 65`
and its stop, the close at `53.5 … 0` and its stop, the click opening only `Closed`, the fraction
(0, 0.5, 1 and the clamps), the readout text (`0`, `1`, `0.35`) and the facing rotation
(east 0, south 90, west 180, north 270, an unknown facing unturned).

### The brief vs the artefact

- The brief asks for the lid animation and the inner end-portal face; the port carries both.
- Still not carried: upstream's beam to the **target** spirit (the pulling box's client beam),
  and the contained mob's model remains this port's own display rather than upstream's
  (slice 33's deviation 3). The lid is no longer static (slice 33's deviation 6 is closed).

### Pin surface (checked first)

- Present at 7ec3f5b: the same surface slice 33 re-gated (`block_entity_submit`,
  `block_entity_update_tag`, `block_entity_ticks`/`block_entity_tick`, the draw helpers
  `cube`/`quad`/`rotate_about`/`push`/`pop`/`model_part`, `ClientHost::bake_layer`) plus the
  box's own block-entity hooks already in the ledger row.
- Absent: nothing this family needs beyond what it uses.

### TDD: the red proof (hosted, run 51033205458)

The tree with the lid rules and their eight unit tests added and the rule bodies stubbed:

```
test result: FAILED. 177 passed; 8 failed; 0 ignored; 0 measured; 0 filtered out
EXIT:101
```

Only the eight new tests failed (`a_fresh_box_opens_when_empty_and_closes_holding_a_spirit`,
`the_lid_is_named_by_where_it_stands_and_where_it_goes`, `the_lid_eases_open_in_six_ticks_and_stops`,
`the_lid_eases_closed_again_and_stops_at_zero`, `only_a_closed_box_opens_on_a_click`,
`the_lid_fraction_runs_from_closed_zero_to_open_one`,
`the_lid_readout_prints_whole_ends_and_two_decimals_between`,
`the_lid_turns_with_the_blockstates_own_rotation`); the 0.2.33 baseline is 177. `fmt` `EXIT:0`;
the e2e job was skipped by `needs: ladder`.

### Runs

| Run | Result | What it taught |
|---|---|---|
| **51033205458** | **red** | 177 passed / 8 failed - the red proof above (head `e3ec230f`) |
| **51038678988** | **green** | default leg `PASS` + `EXIT:0` (phase BJ included), inverted `SELFTEST=1` `EXIT:1`, `SHOT_GATE=PASS` 17 frames (head `80f2267d`) |
| **51229808030** | **family inversion** | `SELFTEST=boxlid`: `FAIL: the opened box reads lid 1, expected 0`, `EXIT:1`; the same run's default leg `PASS` + `EXIT:0` (head `80f2267d`) |

### Deviations this slice adds

1. The lid's end and angle are saved as two NBT keys (`lidOpen`, `lidAngle`) instead of upstream's
   in-memory `State` enum plus field - behaviour-equivalent, and the save is what lets the client
   draw the angle.
2. The inner end-portal face is one quad at the 0.75 height, drawn while the lid is off closed;
   it is a face, not a closed portal volume.
3. The readout's `lid <fraction>` is the runtime rule computed on the server, not a client
   submission (slice 33's deviation 4).
4. The target beam is still not carried (the remainder of slice 33's deviation 3).
5. `block_entity_render_bounding_box` is still not ported (slice 33's deviation 5).

### Upstream defects fixed

None found in this family. (The earlier slices' list stands.)

### Coverage table - the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| the lid's angle travel (65 degrees, 11.5 a tick, six ticks) and its saved end/angle | **tested** | BJ: a filled box reads `lid 0`, and after the click `lid 1`; the eight unit tests pin the easing, the ends, the fraction and the text |
| an empty-hand click opens a closed box | **tested** | BJ: the click opened the box; `only_a_closed_box_opens_on_a_click` pins that open/opening/closing states do nothing |
| a finished opening releases the contained spirit | **tested** | BJ: after the click the box reads `spirit none, draw none 0`; the `SELFTEST=boxlid` inversion fails on the lid |
| the inner end-portal face while open | **tested (visual)** | the open frame read-open shows the portal plane over the box; the closed frame does not |
| the lid's BER pose (hinge rotation with the blockstate's facing) | **tested** | the two frames read-open; `the_lid_turns_with_the_blockstates_own_rotation` pins east 0/south 90/west 180/north 270 |
| upstream's beam to the target spirit | not carried | deviation 4 |

### Green (hosted, run 51038678988, GitHub-hosted ubuntu-24.04)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **185 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = b33bbc57722dfbab39edc3adc146dd0a4bd7e5f81c3adcc94f29f9fdb51f12c5`, `BUILD_CMP=identical`, 438,370 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b  made for`) |
| e2e | **PASS + `EXIT:0`** (phase BJ included) |
| inverted `SELFTEST=1` | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 53 ticks (damage 217)`, `EXIT:1` |
| family inversion `SELFTEST=boxlid` | run 51229808030: `FAIL: the opened box reads lid 1, expected 0`, `EXIT:1` |
| shot gate | `SHOT_GATE=PASS`, 17 frames |

Delivered after the post-mirror packaging corrections (no code changed; `runtime
byte-identical` d03e592e48fc): the packed probe `Cargo.lock` removed (R10 accepts only the
previous release's lock, and an SDK-only package needs none) and the archive's root
`LICENSE-NOTICE.md` refreshed from the tree's. Final: **435,911 B**, sha256
`8635540e4a8074bfc6a5e90ebfe13c69b208c6f59a46ec9a6a6947db21588dd1`; provenance
`ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.34.txt`.
`verify-sdk-package.py evilcraft` -> 1/1 package(s) verified, `runtime byte-identical`,
`package matches the tree`, `no packed Cargo.lock`.

### The in-game leg (hosted, run 51038678988)

The BJ transcript, verbatim from `e2e-human.log`:

```
== BJ: the Box of Eternal Closure's lid opens and draws its end-portal face (0.2.34) ==
  Box of Eternal Closure [224, 101, -14]: spirit minecraft:zombie, target none, t=41772, draw zombie 1, lid 0
  shot: /home/runner/work/evilcraft/evilcraft/e2e-shots/box-lid-closed.png (the closed box at 224,101,-14)
  right-click on 224,101,-14 (aim on evilcraft:box_of_eternal_closure[facing=south])
  Box of Eternal Closure [224, 101, -14]: spirit none, target none, t=41874, draw none 0, lid 1
  shot: /home/runner/work/evilcraft/evilcraft/e2e-shots/box-lid-open.png (the open box at 224,101,-14)
```

**Fail-capable, three ways.** (1) The lid differential: the same box must read 0 closed and 1
after opening - the family inversion `SELFTEST=boxlid` inverts it and exits 1. (2) The release:
an opened box that still holds its spirit fails `[ "$BXS_SPIRIT" = none ]`. (3) The pre-click
assertion: a box that already reads open fails before the click. Plus the inverted
`SELFTEST=1` leg of the same run.

### Skills

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 17 frame(s), sha256 0b877a3ece9ee74043134fa4f9c9425de4802568ff1b465036a33cc0ca437711, 678660ea2ce83f94804c3abbeb7f2108a067422af3a50be8396fa4d3d3edb06d, ffd185884b94d374ee70396c19a3572c8e02f092eba90793d809b3886ab32327, b9cecea4d60912853787e023554bb47b0ca6f48f93748a66474535c1514231ae, db2bc9cd747929e62de8c9fb691bef38f62e14c6ff99582a7e3e3c4cb07c1996, ecf557e47653d122d0fa24d3aac12cace973d0bb3052c8eaa6ed4cc454560fde, 0faf10289cb4d11d2bf1e21fd1bb3178f0e931b2729b2d8431cae1fb216da3c0, 8c7c2240ad4dcddce145cd3dea3367286581161c48505cd1c353070353c0b84d, 975061a2c3d178057a03ea05c29d1f8a997f8d2a964511d9c782a155a321abbc, 49ea3a443b2c5ad0b5b7f10d63236874b4b2fc77b12a21e10fbbc994927d3d8e, a8132a465bd0ed225d2bd2eed49af290bcd5a694ff82f2f037af3895d437060b, e85e4c196dc864436a74e95cdc70db0fb97ce632c99d8197a14f144579689a85, 3277358e583c0a8eb0375f5bc5442511726df8c267b4c3123db504a4f284a0d9, 9ff30b24ecbd393e72f8b53c92ebf8a8afdca4eeaadce1e96f30bf0af99ae47e, 52bb7ddb481aa0848cf9fcf80bdeca766de556309985d9879b05fa909395ae41, 0260ca600a211ac45ee9741bb0615d1e214e546e7905ded3b5cc4b0d61a92119, f54d5d535356f14e56ebdbd061bbc0fd59b1f0c740e1cb3e04ecbf3bb7450a2c, verdict recorded, PNGs deleted

The BJ pair agrees with its parsed assertions: `box-lid-closed.png` shows the flat lid with the
contained zombie's model above the box, and `box-lid-open.png` shows the lid swung up, the
end-portal plane drawn, no zombie model and the spirit-release particles. The other fifteen
frames are the earlier phases' and agree with their readouts, with the recorded sanguinary
drawn-line text overlap. Per-frame verdicts: `ports/_shared/evidence/evilcraft/shots-51038678988/VERDICT.txt`.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

### Changelog for the record (0.2.34, verbatim)

> 0.2.34 - the Box of Eternal Closure's lid: the lid eases between closed (a box holding a
> spirit) and open (an empty one) at the jar's 11.5 degrees a tick to 65, an empty-hand click
> opens a closed box and a finished opening releases its spirit, the saved angle and end ride
> the block entity and its client tag, and the renderer draws the lid turned about its hinge
> with the inner end-portal face while open. 185 tests, two identical hosted builds, hosted
> e2e green with phase BJ, SELFTEST=1 and SELFTEST=boxlid accepted, frames read-open and
> deleted.

## Slice 34b (0.2.34 re-cut) - the c666da0 re-pin of the lid family (2026-12-23)

**Pin:** Horizon `c666da0ce8ba97d5542e9d321d40f9df10455e29` + horizon-mixins
`4b21053b491513f3991272cca1898e39889de06c`, `api = "0.2"`, game 26.3, launcher 0.2.114.
Package **0.2.34** kept (no double-bump): the re-cut changes no family rule, and 0.2.34 was
never published (registry head 0.2.32, no open evilcraft PR). This section re-records the
0.2.34 evidence on the campaign pin; the section above is the 7ec3f5b record, kept as history.

### The re-cut

- `ports/tools/repin-port.sh evilcraft --apply`: `[native] horizon`/`mixins` moved and the
  per-port SDK was staged from `ports/_shared/sdk/c666da0/` (build = the full commit).
- `tools/e2e.sh` `PIN_BIN` re-pointed to `ports/_shared/bin/horizon-c666da0`.
- `README.md` and `RECEIPT.md` pin lines moved to the campaign pin (README is packed).

### What the new breaking surface changed in this port (compile-checked by the hosted ladder)

1. `state_for_placement` v2: `PlacementContext.yaw` is now `source: PlacementSource`
   (`Player { yaw, .. }` / `Directional { direction }`). `eternal_box.rs` matches the
   source; the directional arm maps the direction to vanilla's yaw (`direction_yaw`,
   vertical reads north, the engine's own `DirectionalPlaceContext.getHorizontalDirection`)
   and reuses the tested `runtime::horizontal_facing`.
2. `Screen.slots` is `Vec<Option<ScreenSlot>>` (was `Vec<Option<[f32; 2]>>`). The six menus
   build their positions as before and convert once at the `Screen` (`blood::screen_slots`,
   no empty-slot icons).
3. The native compile stage copies the port's sources **without `data/`**
   (`cargo-horizon-mod` `copy_mod_source`), so the 29 `include_str!` recipe tables
   (`infuser::CARRIED`, `accumulator::CARRIED`) are now `#[cfg(test)]`: the game loads the
   same files as pack recipes at run time, and the infuser readout's denominator is
   `infuser::CARRIED_COUNT` (26, pinned to the table by a test). No data file changed.

### The harness fix (a run taught it)

Run 51347842674 failed at AU's Fortune leg: `setblock 202 101 0` ran while the player stood
in the Overworld, the End arena chunk was unloaded, and the game refused the write ("That
position is not loaded") - so the break mined the leftover blood chest and dropped no
Crushed Dark Gem. The three dark-ore legs (Fortune, silk touch, stone differential) now
teleport into the arena **before** their setblock.

### Runs

| Run | Result | What it taught |
|---|---|---|
| 51341901972 | red | `error[E0308]` x6: `Screen.slots` at six menus; the placement adaptation compiled |
| 51344053150 | red | 29 `couldn't read .../data/...` from the staged tree: data is not staged at c666da0 |
| 51347842674 | red | e2e AU: the unloaded End chunk refused the setblock, the Fortune assertion failed |
| **51356114436** | **green** | ladder + package + e2e + inverted SELFTEST + shot gate, below |

### Green (hosted, run 51356114436, Sengi runner `sengi-basic-4-ubuntu-2404`)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **185 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = ad677a5f79cb24a8390bc35cc2fc0c79905c4218dc90fa3f933f69680a8d6e26`, `BUILD_CMP=identical`, 440,568 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` (`c666da0  made for`) |
| e2e | **PASS + `EXIT:0`** (phase BJ included) |
| inverted `SELFTEST=1` | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 53 ticks (damage 217)`, `EXIT:1` |
| shot gate | `SHOT_GATE=PASS`, 17 frames |

The mirror deployed the hosted build: **440,568 B**, sha256
`ad677a5f79cb24a8390bc35cc2fc0c79905c4218dc90fa3f933f69680a8d6e26`
(`ports/_shared/evidence/github-actions-probes/evilcraft/run-51356114436/package-manifest.txt`,
`package-deployed.txt`); the local file's sha256 matched the manifest.

Delivered after the post-mirror packaging corrections (no code changed; `runtime
byte-identical` 5f76777feb59): the packed probe `Cargo.lock` removed (R10 accepts only the
previous release's lock, and an SDK-only package needs none) and the archive's root
`LICENSE-NOTICE.md` refreshed from the tree's (the hosted prepare copies no licence files).
Final: **438,054 B**, sha256
`47ee2f2933f4ba807c4d121bb3c0e77ab724f29669ae5e9309ad9972cf132603`; provenance
`ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.34-c666da0.txt`.
`verify-sdk-package.py evilcraft` -> 1/1 package(s) verified, `runtime byte-identical`,
`package matches the tree`, `no packed Cargo.lock`.

The family inversion `SELFTEST=boxlid` (run 51229808030) was recorded at 7ec3f5b; the lid
rules are untouched by this re-cut.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 17 frame(s), sha256 0b877a3ece9ee74043134fa4f9c9425de4802568ff1b465036a33cc0ca437711, d21badfcd6264d0f414af8810ffc1996a0621bac5f81bbb547f6259d37047b42, fe2bbca4bab6326c086d090a40b2b905068dda990ce7675c6e550448c912b11f, 4a2d4bf4f63470399908d21ee3856b2cf1fd8db5e9d153bcf6a0ad11bd4280f6, 4a3b2a01c228d6485837f966370b7869fa34c97ee7fb0ed7f58a712de81cb141, 358664737f650fdfd27412f812742c5e32a8940e43c7c5f7ceaa6dc602a2879b, 17f169ae494a2e26e3c66652f288f36aad4ac520875a1b4da5f68b217a0b78f8, eb64fd044d5856510c22c2e21389df75af199edf5d8fc3404528680fb6b9bfc7, db255ef08546b48559f559edf27839c9b480b6ca0b34ea87c29c7de7332383d8, 1a9e9ad3e64586d196a39e2ba20cbcd63304b846277c1c99b94a8837f5ce18fe, 4619629f2787c6e4bc89dd619ca0f564bf81f75036d5265980fe8f59ceca089d, 51bf832927043d6bf778a4940d71f57de6ddbe28cd7a9430b6b13cc914bc5c2a, 9041219ccfca148688cda73f236fae10b03e1cf5065636b930f4094ab4316c39, 74898a5a29fc56f5db5ef1bd5769095e42d93bfcb8f04544b56a4c2aa7b1361d, c9266e3154f154c6678dbb1e5d15d782379d63dd9853fac847235bc08e046e92, 29b26e936e24c950103900c8604d33c1637d92cafca82d9ac6ea1c3bfb995435, 494081d2cfe1062e9e821fa1f9808f69452cc1d79d3f3116a30ef82a39ecadec, verdict recorded, PNGs deleted

Per-frame verdicts: `ports/_shared/evidence/evilcraft/shots-51356114436/VERDICT.txt`
(shots-manifest.txt keeps the same hashes; the PNGs were deleted after the verdict).

CI: backend=sengi (ROUTE_DECISION backend=sengi kind=full runner_label=sengi-basic-4-ubuntu-2404); single backend: no other backend tried

## Slice 35 (0.2.36) — the Box of Eternal Closure's target beam, re-cut at ee172b7 (2026-12-25)

**Pin:** Horizon `ee172b7b26ebc080a62d0914363e5e3c4de68c84` + horizon-mixins
`4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.123, `api = "0.2"`,
game **26.4.1**. Package **0.2.36** on top of the locally delivered 0.2.34
(registry head 0.2.32, ours; 0.2.35 was never published). The port was re-cut
first with `ports/tools/repin-port.sh evilcraft --bump patch --apply`, then
adapted to the new breaking surface. No registry PR or release was created by
this slice (the brief forbids it; the orchestrator owns publication).

### The gap this slice closes, and why this family

From slice 34b's coverage row and deviation 4:

> upstream's beam to the target spirit | not carried | deviation 4

`RenderBlockEntityBoxOfEternalClosure` draws a twisting beam from the box to
the frozen spirit it is pulling. This is a `deep` renderer family inside the
port's tier: `block_entity_submit` and `block_entity_update_tag` are stamped,
and the box already knows its nearest frozen spirit (`block_entity_tick` ->
`nearest_target` / `pull_target`).

### What is in it

| Half | What | Source |
|---|---|---|
| Beam rule | `runtime::{BEAM_SEGMENT, BEAM_MIN_LENGTH, box_beam, box_beam_text, beam_segments, beam_basis}` and 5 unit tests: one beam named by the target id, `none 0` for no/empty target, quarter-block segments, and an orthonormal turning basis | `RenderBlockEntityBoxOfEternalClosure` |
| Saved/synced target | `beamSpirit`, `beamDX`, `beamDY`, `beamDZ` written on each pull tick from the target's eye point relative to the box, cleared on capture/close/no-target; copied into `block_entity_update_tag` so the client's box receives the beam | the box's block entity tag |
| BER draw | `draw_beam` in `eternal_box.rs`: unlit crossed-quad ribbon of `evilcraft:entity/beam` (the jar's own texture) from `[0.5, 0.75, 0.5]` to the saved eye point, `beam_segments` quarter-block segments, `animation_time`-driven helix phase, gentle sine wave, `unlit(true)` around the draw | `RenderBlockEntityBoxOfEternalClosure` |
| Readout | `/evilcraft box <pos>` ends `beam <id> <count>` before `lid <fraction>` — harness only | this port |
| Phase BK | an idle box reads `beam none 0`; a frozen zombie nine blocks away reads `target <id>`, `beam minecraft:zombie 1`; `box-beam.png` frames the beam, `box-beam-gone.png` frames the same box with no beam after the target leaves; `SELFTEST=boxbeam` inverts the count | `tools/e2e.sh` |

### The ee172b7 breaking surface

1. `ScreenSlot` was removed and `Screen.slots` reverted to `Vec<Option<[f32; 2]>>`:
   deleted `blood::screen_slots` and passed the six menus' positions directly
   (`blood.rs`, `colossal.rs`, `infuser.rs`, `reanimator.rs`, `sanguinary.rs`,
   `spirit_furnace.rs`). Compile error in run 51608339637 (`E0425`/`E0422`),
   fixed for the green ladder run 51609890726.
2. `tools/e2e.sh` `PIN_BIN` and `RES` moved to `horizon-ee172b7` / 26.4.1,
   `Cargo.toml` version/comment and `README.md` pin/fits lines moved to 0.2.36 /
   ee172b7 / 26.4.1.

### Harness fixes taught by the hosted runs (26.4.1)

- **AY break stand cell (run 51609890726):** the blood brick at `(203,101,-10)`
  made `break_survival` stand at `(200,101,-10)`, inside a Colossal shell
  plank still standing from phase Y; the 26.4.1 aim ray hits the block at the
  eye first, so all three `ctl break` attempts failed. Moved the test cell to
  `z = -12` (stand cell `(200,-11)`, clear) and logged the break reply on
  failure.
- **`check_261_dialect.py` prover (runs 51624226152 / 51652695935):** on
  26.4.1 the client-side `tp` could be snapped back and a single `interact`
  click on the crafting table could be swallowed (AN "missing ingredient"
  despite `Gave 1 [Undead Log]`). The port's vendored prover now uses the
  server's `tp @s`, a bounded three-click open retry, and a 20-tick poll for
  the given ingredient in the screen's slots.

### TDD red proof and runs

- **Family red proof (hosted run 51401431236, c666da0):** the five beam runtime
  tests added with stub bodies gave `test result: FAILED. 186 passed; 4 failed`,
  `EXIT:101` (`fmt` `EXIT:0`); the four new failing tests were
  `a_pulling_box_draws_one_beam_named_by_its_target`,
  `a_beam_is_drawn_in_quarter_block_segments`,
  `the_beam_readout_prints_the_id_and_the_count`, and
  `the_beam_ribbon_turns_around_its_axis`. Baseline 185 -> 190 tests.

| Run | Result | What it taught |
|---|---|---|
| 51401431236 | red | 186 passed / 4 failed — beam red proof above |
| 51608339637 | red | `ScreenSlot` removed at ee172b7 (`E0425`/`E0422` x2) |
| 51609890726 | red | ladder green (190 tests); e2e AY break stood inside the Colossal shell |
| 51624226152 | red | ladder green; e2e AN prover ingredient race |
| 51652695935 | red | ladder green; e2e AN crafting-table open click swallowed |
| 51629361843 | cancelled | Sengi dispatch queued-stalled (`state=queued`, age≈994s) |
| **51660002686** | **green** | default leg `PASS` + `EXIT:0`, inverted `SELFTEST=1` `EXIT:1`, `SHOT_GATE=PASS` 19 frames |
| **51666490961** | **family inversion** | `SELFTEST=boxbeam`: `FAIL: the pulling box draws beam count 1, expected 0`, `EXIT:1`; same run's default leg `PASS` + `EXIT:0`, `SHOT_GATE=PASS` 22 frames |

### Deviations this slice adds

1. The beam's eye point is written into the box's saved/synced NBT
   (`beamSpirit`, `beamDX/DY/DZ`) so the client renderer can draw it: a
   renderer at this pin cannot resolve a content spirit entity by id. Upstream
   reads `targetEntity` directly on the client.
2. The beam is a crossed-quad helix of 0.25-block segments with a sine wave,
   not upstream's exact crystal-beam vertex shader / colour gradient. Its
   sprite is the jar's own `textures/entity/beam.png`.
3. The client's beam follows the last synced pull tick, so it clears on the
   same tick as the target (upstream's client tracks the entity itself).
4. Still not carried: `block_entity_render_bounding_box` (slice 33's deviation
   5), the contained mob's model for every vanilla entity (the eight-entry
   `BOX_DISPLAYS` table), and the Vengeance Focus beam that freezes spirits.

### Upstream defects fixed

None found in this family. (Earlier slices' list stands.)

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| the pulling box's beam to its target spirit (`RenderBlockEntityBoxOfEternalClosure`) | **tested** | BK: `beam minecraft:zombie 1` on a targeting box, `beam none 0` idle and after the target left; `box-beam.png` shows the beam, `box-beam-gone.png` does not; `SELFTEST=boxbeam` fails `EXIT:1`; 5 unit tests pin the rule and geometry |
| the beam's saved/synced target and eye point | **tested** | BK: `/evilcraft box` parses `beam <id> <count>` from `beamSpirit`; `block_entity_update_tag` carries `beamDX/DY/DZ` to the client |
| `block_entity_render_bounding_box` for the box's BER | not carried | deviation 4 above |
| the Vengeance Focus beam (freezing spirits) | not ported | deviation 4 above; the harness spawns frozen spirits |

### Green (hosted, run 51660002686, `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **190 passed, 0 failed**, `EXIT:0` |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = 639ad8423958a157faa2f3f9c2fb46a93ca161419d369ff3fe5beae03e67a4b7`, `BUILD_CMP=identical`, 445,424 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` (`ee172b7  made for`) |
| e2e | **PASS + `EXIT:0`** (phase BK included) |
| inverted `SELFTEST=1` | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 53 ticks (damage 218)`, `EXIT:1` |
| family inversion `SELFTEST=boxbeam` | run 51666490961: `(selftest: must fail) asserting the pulling box draws no beam` -> `FAIL: the pulling box draws beam count 1, expected 0`, `EXIT:1` |
| shot gate | `SHOT_GATE=PASS`, 19 frames (run 51660002686) / 22 frames (run 51666490961) |

Delivered after the post-mirror packaging corrections (no code changed; the
packed `runtime byte-identical` 6ebdc72a1897 before and after): the packed
probe `Cargo.lock` removed (R10) and the root `LICENSE-NOTICE.md` refreshed
from the tree's. Final: **442,908 B**, sha256
`365ed7333942d387899a4029c6b5786917262905a7c0dc7a6ab207e1420da2fa`;
provenance `ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.36-ee172b7.txt`.
`verify-sdk-package.py evilcraft` -> 1/1 package(s) verified, `runtime
byte-identical`, `package matches the tree`, `no packed Cargo.lock`.

### The in-game leg (hosted, run 51660002686)

```
== BK: the Box of Eternal Closure draws a beam to the spirit it pulls (0.2.35) ==
  Box of Eternal Closure [226, 101, -17]: spirit none, target none, t=34091, draw none 0, beam none 0, lid 1
  Box of Eternal Closure [226, 101, -17]: spirit none, target 1646 at 8.43, t=34108, draw none 0, beam minecraft:zombie 1, lid 1
  shot: .../box-beam.png (the beam from the box at 226,101,-17 to its target)
  226, 101, -17 has the following block data: {lidAngle: 65.0f, lidOpen: 1, x: 226, y: 101, z: -17, id: "evilcraft:box_of_eternal_closure"}
  Killed Vengeance Spirit
  Box of Eternal Closure [226, 101, -17]: spirit none, target none, t=34138, draw none 0, beam none 0, lid 1
  after the target left: spirit none, beam none 0
  shot: .../box-beam-gone.png (the same box after the capture, no beam)
```

**Fail-capable, three ways.** (1) The beam differential: an idle box reads
`beam none 0`, a targeting box reads `beam minecraft:zombie 1`, and after the
target left `beam none 0`; `SELFTEST=boxbeam` inverts the count and exits 1.
(2) The parsed `beam <id> <count>` must match `minecraft:zombie 1` on the
target, so an empty or misnamed target fails. (3) The generic inverted
`SELFTEST=1` leg in the same run.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 41 frame(s), sha256 9a711b9d105a0647f08b5ae8e87af4ba7767b6566102d38f9286599527906e33, 2771d5110762568431c1c3400d879afd7b7410a88aaf2a720a4ef9807a101ebd (all 41 frame hashes in the two `shots-manifest.txt` and `VERDICT.txt` records under `ports/_shared/evidence/evilcraft/`), verdict recorded, PNGs deleted

The two BK pairs agree with the parsed assertions: `box-beam.png` in both
runs shows the open box at the left with a bright pink/lavender twisting
ribbon beam reaching the frozen zombie on the right; `box-beam-gone.png`
shows the same box and view without a targeting beam (remaining purple trails
are release/capture particles and the distant accumulator line). The other
frames agree with their readouts; the recorded sanguinary menu drawn-line text
overlap persists. Per-frame verdicts:
`ports/_shared/evidence/evilcraft/shots-51660002686/VERDICT.txt` and
`ports/_shared/evidence/evilcraft/shots-51666490961/VERDICT.txt`.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); first tried sengi -> failed: queue-stalled (run 51629361843, state=queued age=994s, cancelled); fallback github

PR 3985 https://github.com/horizon-rust/horizon-mods/pull/3985
ROUTE_DECISION backend=cloudflare kind=release_validation_result mod=evilcraft version=0.2.36 build=5cdbf26b-49f8-433a-985b-83dff4820225 trigger=push_event outcome=success version_id=3a7d36ad-d289-4d45-ade0-ee49d3184795 sha256=365ed7333942d387899a4029c6b5786917262905a7c0dc7a6ab207e1420da2fa size=442908
BUILD_UUID=5cdbf26b-49f8-433a-985b-83dff4820225
VERSION_ID=3a7d36ad-d289-4d45-ade0-ee49d3184795
LIVE_VALIDATION=PASS mod=evilcraft version=0.2.36 sha256=365ed7333942d387899a4029c6b5786917262905a7c0dc7a6ab207e1420da2fa size_bytes=442908
EXIT:0

## Next slice

**Family:** `block_entity_render_bounding_box` for the Box of Eternal Closure's
BER (slice 33's deviation 5, the last renderer gap on the box).
**Gap line:** "`block_entity_render_bounding_box` for the box's BER | not carried | deviation 4 above".
**Why it fits:** `deep` is renderers; the hook is stamped at `ee172b7`
(`HookId::BlockEntityRenderBoundingBox`), and the box already knows both its
own position and its beam eye point, so its BER bounding box can enclose the
lid, the contained spirit's model and the beam to its target.
**In-game assertion:** extend `/evilcraft box <pos>` with `bb <min> <max>`
computed by `runtime::box_render_bounding_box`, and in a BK-style leg assert
that an idle box reads its own unit cube `bb 226.0 101.0 -17.0 227.0 102.0 -16.0`
while a targeting box reading `beam minecraft:zombie 1` spans out to the
target's eye point (e.g. max x ≈ 235.5); `SELFTEST=boxbb` inverts the span so
the assertion fails `EXIT:1`.

## Slice 36 (0.2.37) — the Box of Eternal Closure's BER render bounding box, and the PR #3985 beam-texture fix (2026-12-25/26)

**Pin:** Horizon `ee172b7b26ebc080a62d0914363e5e3c4de68c84` + horizon-mixins
`4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.123, `api = "0.2"`,
game **26.4.1**. Package **0.2.37** on top of the locally delivered 0.2.36
(registry head on `main` 0.2.34; PR #3985 is OPEN for 0.2.36 and carries this
update too). Class content, tier deep, licence CC BY 4.0. The slice was resumed
from a prior session cut off by a model usage limit; the verified work (green
run 51760885028, code, hmod) was kept, not redone.

### The gap this slice closes

From slice 35's coverage row and deviation 4:

> upstream's beam to the target spirit | not carried | deviation 4
> `block_entity_render_bounding_box` for the box's BER | not carried | deviation 4

and the review blocker on PR #3985 (reviewer NikitaMGrimm): the 0.2.36 package
shipped `assets/evilcraft/textures/entity/beam.png`, a recoloured copy of
Mojang's `end_crystal_beam.png`.

### What is in it

| Half | What | Source |
|---|---|---|
| Bounds rule | `runtime::{BOX_BEAM_MARGIN = 0.25, BOX_DISPLAY_HEIGHT = 1.5, box_render_bounding_box, union_bounds, box_render_bounding_box_text}` and 5 unit tests: idle box = its own unit cube, a drawn spirit raises the bounds to y+1.5, a beam widens the bounds to the target's eye + 0.25 on both sides, a beam behind the box lowers the min corners, and the readout prints six one-decimal corners | `RenderBlockEntityBoxOfEternalClosure::getRenderBoundingBox` (upstream `AABB.INFINITE`, made finite and exact) |
| Hook | `eternal_box.rs` implements `block_entity_render_bounding_box` (`HookId::BlockEntityRenderBoundingBox`, stamped at `ee172b7`), widening the engine's default bounds with `box_bounds(pos, nbt)` (unit cube + drawn spirit + beam eye point); the `/evilcraft box <pos>` readout prints the same span as `bb <min> <max>` before `lid` | the box's BER |
| PR #3985 texture fix | `assets/evilcraft/textures/entity/beam.png` is **removed** (old 0.2.36 asset: 947 B, sha256 `bd616462be0a5046fdb1fbf48b949e494f066bf6d79bc967dcfe44b044916f63`, a 16x256 PNG copied from Mojang's `end_crystal_beam.png`). `draw_beam` now reads the game's own `entity/end_crystal/end_crystal_beam` sprite (`BEAM_SPRITE`) and multiplies it by purple `BEAM_TINT = 0xA679B2` (`BEAM_HALF_WIDTH = 0.08` unchanged). No `textures/entity/` asset is packed: the hosted package shrank 943 B (447,589 -> 446,646 B) and the archive carries zero Mojang-derived texture bytes. | jar's `RenderBlockEntityBoxOfEternalClosure` look, drawn with the vanilla sprite reference |
| Prover fix | `tools/check_261_dialect.py` retries a missed crafting-table open under the 26.4.1 hosted load and logs diagnostics | harness |
| Phase BL | an idle box reads `bb 226.0 101.0 -17.0 227.0 102.0 -16.0`; a box pulling a frozen zombie nine blocks away reads `beam minecraft:zombie 1, bb 226.0 101.0 -17.0 235.3 103.0 -15.8`; `box-bounds.png` frames the box and beam inside the widened bounds; after the target leaves the bounds shrink back to the unit cube; `SELFTEST=boxbb` inverts the span (`bb max x 235.6`, expected 227.0) | `tools/e2e.sh` |

### Runs

| Run | Result | What it taught |
|---|---|---|
| 51707788755 / 51712896263 | **green family inversion** (pre-fix beam texture) | default leg `PASS` + `EXIT:0`, `SHOT_GATE=PASS` 23 frames; `SELFTEST=boxbb` -> `FAIL: the pulling box's bb max x is 235.6, expected 227.0`, `EXIT:1`. Package 447,589 B sha `3cb178f0…`; still carried the Mojang-derived `beam.png` |
| **51760885028** | **green** (post-fix, current bytes) | ladder + package + e2e + inverted SELFTEST + shot gate; package 446,646 B sha `13d42d26…` (no `beam.png`) |
| 51712896263 vs 51760885028 | package delta | 943 B smaller after removing the 947 B `beam.png`; only `BEAM_SPRITE`/`BEAM_TINT` and the removed asset changed between the two trees |

### Green (hosted, run 51760885028, `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`)

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` |
| `cargo test` | **195 passed, 0 failed**, `EXIT:0` (190 -> 195 with the 5 bounding-box tests) |
| `cargo clippy --all-targets -- -D warnings` | 0 warnings, `EXIT:0` |
| package x2 | `BUILD1_SHA256 = BUILD2_SHA256 = 13d42d26d078f32ba188c29c17f6f643947a427bd21e131160f495e678a8b2ea`, `BUILD_CMP=identical`, 446,646 B |
| check + fits | `CHECK_EXIT=0`, `FITS_EXIT=0` (`ee172b7  made for`) |
| e2e | **PASS + `EXIT:0`** (phase BL included) |
| inverted `SELFTEST=1` | `(selftest, must fail) asserting the pickaxe was not repaired` -> `FAIL: the pickaxe was not repaired in 53 ticks (damage 218)`, `EXIT:1` |
| family inversion `SELFTEST=boxbb` | run 51712896263: `FAIL: the pulling box's bb max x is 235.6, expected 227.0`, `EXIT:1` (pre-fix beam texture, same bounds rule) |
| shot gate | `SHOT_GATE=PASS`, 20 frames (run 51760885028) |

Delivered after the post-mirror packaging correction (no code changed; the
packed `runtime byte-identical` `b35c214952d4` before and after): the packed
probe `Cargo.lock` removed (R10 accepts only the previous release's lock, and
an SDK-only package needs none); `LICENSE-NOTICE.md` matched the tree at this
run. Final: **443,827 B**, sha256
`591a9e2b44c782d3b9e83ac4176ebca2024d6301208820a200439ba58c441f80`;
provenance `ports/_shared/evidence/evilcraft/package-delivered-manifest-0.2.37-ee172b7.txt`
(replaces the earlier pre-fix 0.2.37 record). `verify-sdk-package.py evilcraft`
-> 1/1 package(s) verified, `runtime byte-identical`, `package matches the
tree`, `no packed Cargo.lock`, hosted run 51760885028 `CHECK_EXIT=0`
`FITS_EXIT=0`, 195 tests, 0 clippy warnings.

### The in-game leg (hosted, run 51760885028, phase BL)

```
== BL: the Box of Eternal Closure's BER bounds cover its beam (0.2.37) ==
  Box of Eternal Closure [226, 101, -17]: spirit none, target none, t=34005, draw none 0, beam none 0, bb 226.0 101.0 -17.0 227.0 102.0 -16.0, lid 1
  Box of Eternal Closure [226, 101, -17]: spirit none, target 1676 at 8.27, t=34012, draw none 0, beam minecraft:zombie 1, bb 226.0 101.0 -17.0 235.3 103.0 -15.8, lid 1
  bounds: bb 226.0 101.0 -17.0 235.3 103.0 -15.8 (beam to the target's eye + 0.25 margin)
  shot: .../box-bounds.png (the box and its beam inside the widened render bounds)
  Box of Eternal Closure [226, 101, -17]: spirit none, target 1676 at 5.44, t=34030, draw none 0, beam minecraft:zombie 1, bb 226.0 101.0 -17.0 231.5 103.4 -13.1, lid 1
  Box of Eternal Closure [226, 101, -17]: spirit none, target none, t=34044, draw none 0, beam none 0, bb 226.0 101.0 -17.0 227.0 102.0 -16.0, lid 1
```

**Fail-capable, three ways.** (1) The bounds differential: idle unit cube, then
a widened span while pulling, then back to the unit cube once the target
leaves; `SELFTEST=boxbb` inverts the span and exits 1. (2) The parsed `bb`
corners must enclose the beam eye point, so a stale/absent beam point fails.
(3) The generic inverted `SELFTEST=1` leg in the same run. The 20 frames were
read-open against the parsed assertions: `box-bounds.png` shows the open box,
the lavender twisted beam drawn with the game's end-crystal sprite tinted
purple, and the frozen zombie at [235,101,-17] with the chat readout
`bb 226.0 101.0 -17.0 235.3 103.0 -15.8`; the BK pair agrees (beam present,
then the captured zombie model with `beam none 0`), and the remaining frames
agree with their phases (the recorded sanguinary drawn-line overlap persists).
Per-frame verdicts: `ports/_shared/evidence/evilcraft/shots-51760885028/VERDICT.txt`.

### Upstream defects fixed

None found in this family. (The `beam.png` issue was our own 0.2.36 packaging
defect, fixed above; the earlier slices' list stands.)

### Coverage table — the rows this slice changes

| Family (jar) | Status | Proof |
|---|---|---|
| the box's BER render bounding box (`RenderBlockEntityBoxOfEternalClosure` / `block_entity_render_bounding_box`) | **tested** | BL: idle `bb 226.0 101.0 -17.0 227.0 102.0 -16.0`, pulling `bb ... 235.3 103.0 -15.8`, back to idle after the target left; `box-bounds.png` read-open; `SELFTEST=boxbb` fails `EXIT:1`; 5 unit tests pin the rule |
| the box's beam sprite / texture provenance | **tested** | no `assets/evilcraft/textures/entity/beam.png` in the tree or package; `BEAM_SPRITE = entity/end_crystal/end_crystal_beam` tinted `0xA679B2`; `box-beam.png` shows the purple twisted ribbon; package shrank 943 B vs pre-fix run 51712896263 |
| `block_entity_render_bounding_box` | **tested** | hook implemented at `ee172b7`; readout and hook share `box_bounds` |
| the contained mob's model for every vanilla entity | not ported | the eight-entry `BOX_DISPLAYS` table (slice 33's deviation) |
| the Vengeance Focus beam (freezing spirits) | not ported | harness spawns frozen spirits |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 20 frame(s), sha256 fadcf6de8325cac2526780cc919c8eb84db2302c7ab958f0654430d74c0335b1, 73a37f3fc5bfe7d501200fc87f85ce4b7e845689d6b144b3bbe6189515cb4848, 686e0efcce28c6277b5a200a174a0321b310e82ac7a89dc2200b4e1afb0df6d5 (all 20 frame hashes in `shots-51760885028/shots-manifest.txt` and `VERDICT.txt` under `ports/_shared/evidence/evilcraft/`), verdict recorded, PNGs deleted

The BL and BK frames agree with the parsed assertions: `box-bounds.png` shows
the open box at 226,101,-17, the purple ribbon beam to the frozen zombie at
[235,101,-17], and the chat readout `beam minecraft:zombie 1, bb 226.0 101.0
-17.0 235.3 103.0 -15.8, lid 1`; `box-beam.png` shows the beam and
`box-beam-gone.png` shows the captured zombie model with `beam none 0`. The
other frames agree with their readouts; the recorded sanguinary menu text
overlap persists.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

PR 3985 https://github.com/horizon-rust/horizon-mods/pull/3985 (OPEN, updated in place on branch submit/evilcraft-0.2.36; title Update evilcraft 0.2.37, body rewritten, comment posted)
ROUTE_DECISION backend=cloudflare kind=release_validation_result mod=evilcraft version=0.2.37 build=1c38888e-0a00-4705-9702-d9682a2dd772 trigger=push_event outcome=success version_id=35c68d06-7674-40c0-8b19-e398fc81df8f sha256=591a9e2b44c782d3b9e83ac4176ebca2024d6301208820a200439ba58c441f80 size=443827
BUILD_UUID=1c38888e-0a00-4705-9702-d9682a2dd772
VERSION_ID=35c68d06-7674-40c0-8b19-e398fc81df8f
LIVE_VALIDATION=PASS mod=evilcraft version=0.2.37 sha256=591a9e2b44c782d3b9e83ac4176ebca2024d6301208820a200439ba58c441f80 size_bytes=443827
EXIT:0

## Next slice

**Family:** the contained spirit's model for every vanilla mob
(`BOX_DISPLAYS`, the eight-entry table in `eternal_box.rs`; slice 33's
deviation).
**Gap line:** "the contained mob's model for every vanilla entity | not ported | the eight-entry `BOX_DISPLAYS` table".
**Why it fits:** `deep` is renderers; the box already draws a model above it
and its render bounds already cover the drawn spirit, so the remaining work is
widening the model table to every carried/vanilla inner entity the box can
hold, with the height matching `BOX_DISPLAY_HEIGHT`.
**In-game assertion:** place a box holding a spirit whose inner id is outside
the current eight-entry table (e.g. `/evilcraft spirit spawn minecraft:cow` and
let a box capture it), then assert `/evilcraft box <pos>` reports `draw
minecraft:cow 1` and its `bb` max y is `102.5` (101 + 1.5); `SELFTEST=boxdisplay`
inverts the drawn count so the assertion fails `EXIT:1`, and `box-bounds.png`
frames the cow model over the box.
