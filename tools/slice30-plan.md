# Slice 30 plan - the Spirit Furnace multiblock and its spirit cook (0.2.30)

## The family

The brief's family: `evilcraft:spirit_furnace`, its controller block entity, and the
spirit-filled item it cooks. Read from `ports/_shared/upstream/evilcraft` at
`aa812201` (tag 1.21.1-1.2.100):

- `block/BlockSpiritFurnace(+Config)`: the controller of a hollow cube, `active`
  block state, `HollowCubeDetector` over Dark Blood Bricks with at most one
  controller, `MinimumSizeValidator(2,2,2)` (the *inner* air size, so the smallest
  cube is 3x3x3).
- `blockentity/BlockEntitySpiritFurnace`: 6 slots (container 0, box 1, drops 2-5),
  a 10-bucket blood tank, `size`/`forceHalt`/`caughtError` in NBT, the
  `canWork() = size >= (2,2,2)` rule, `isSizeValidForEntity()` = `getInnerSize()`
  (`size - 1`) >= `ceil(bb)` per axis.
- `blockentity/tickaction/spiritfurnace/BoxCookTickAction`: 25 mB per tick,
  `requiredTicks = (health + armor) * 10`, and at the end of a cycle the contained
  living entity's loot table rolled with a FakePlayer killer and the drops pushed
  into the four drop slots (`forceHalt` when none fits).
- `blockentity/BoxOfEternalClosure` + `EntityVengeanceSpiritData`: the box item's
  `evilcraft:box_spirit` component holds the captured vengeance spirit's NBT; the
  furnace reads its `innerEntity` type.
- `gametest/GameTestsSpiritFurnace`: 3x3x3 does NOT fit a zombie; 4x4x4 does; a
  chicken cooks in 40 ticks in a 3x3x3 and produces drops.

## What this slice ports

- block `evilcraft:spirit_furnace` (template `minecraft:blast_furnace`? no -
  `minecraft:iron_block` is taken by the sanguinary; use `minecraft:furnace`),
  its item, blockstate/off model/two textures/lang/creative row/self-drop loot;
- item `evilcraft:box_of_eternal_closure` (template `minecraft:shulker_shell`? -
  the box's own block form is a later family): its item model and texture, and
  its spirit in `minecraft:custom_data {spirit: "<entity id>"}`;
- block entity type + Part: 6 slots, the 10-bucket blood tank, the menu
  `evilcraft:spirit_furnace_menu`, the screen;
- the hollow-cube scan (Dark Blood Bricks shell, exactly one controller, air
  inside, min inner 2x2x2, a documented 15x15x15 outer scan cap) recomputed from
  the world, as the Colossal Blood Chest does;
- the cook clock: 25 mB a tick while formed, the box's spirit fits the inner
  size, and the tank holds a tick; at `(health + armor) * 10` ticks the mob is
  spawned inside the furnace for one tick, its `entities/<path>` loot table is
  rolled with it as THIS_ENTITY, it is removed with its passengers, and the drops
  fill slots 2-5 (`forceHalt` when none fits);
- `/evilcraft furnace <pos>`: formed, outer/inner size, tank, progress/duration,
  box spirit, drop slots - harness only (upstream has no command);
- e2e phase BF + `SELFTEST=furnace`.

## Deviations (recorded in notes.md)

1. The box's spirit travels in `minecraft:custom_data` as one string, not in the
   typed `evilcraft:box_spirit` component holding the vengeance spirit's NBT:
   the vengeance spirit entity is not carried. The box is filled by command in
   this slice; the capture family is a later slice.
2. The box's block form (display of the spirit) is not carried: the box is an
   item here.
3. The active block state on the controller and on the Dark Blood Bricks is not
   carried (content blocks have no boolean property); the readout carries the
   working state.
4. No player-spirit drops and no boss rate: `canChangeDimensions` and the
   player head/skull profile are not expressible; every box cooks at 25 mB a
   tick.
5. No FakePlayer killer: `roll_loot` takes origin/tool/this-entity only, so
   `killed_by_player`-gated drops are absent. The entity's loot table is read by
   the vanilla `entities/<path>` convention (the pin exposes no getter).
6. The mob is spawned for one tick to read its bounding box and roll its loot,
   then removed - upstream never adds it to the world.
7. No upgrades, no mob death sound, no GUI texture (plain panel).
8. The Spirit Reanimator (the jar's other spirit machine) is not in this slice:
   its product is the contained mob's own spawn egg, and the pin exposes no
   entity-type -> spawn-egg mapping (`SpawnEggItem.byId`); recorded as a gap.

## TDD

Unit tests in `runtime.rs` first: the shell cell rule, the region scan (3x3x3,
4x4x4, missing brick, two controllers, interior not air), the inner-size vs
entity-size rule (zombie fails at 3, fits at 4; chicken fits at 3), the
required-ticks rule (chicken 4 HP = 40), the blood-per-cycle rule (25 x 40 =
1,000), and the drop-fit rule. Red run: those tests fail, nothing else. Green
run: ladder + e2e phase BF + `SELFTEST=furnace` inverted leg.

## In-game assertion (phase BF)

Build a 3x3x3 shell of Dark Blood Bricks with the controller at a corner; give a
chicken box; fill the tank; read `/evilcraft furnace`: formed=true, size 2,
tank 10,000; tick 40; the drop slot holds chicken loot (feather and/or chicken),
the tank fell by exactly 1,000 mB, the progress reset; break one brick and the
readout says formed=false and no further blood moves over the same ticks.
Then a 4x4x4 shell with a zombie box: formed, the zombie fits (the 3x3x3 one
did not), one cycle costs 25 x 200 = 5,000 mB. `SELFTEST=furnace` inverts the
spent amount (expects 0), so the assertion can fail.
