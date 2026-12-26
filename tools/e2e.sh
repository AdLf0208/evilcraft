#!/usr/bin/env bash
# In-game check for EvilCraft slice 1: the blood repair loop.
#
# Upstream (CyclopsMC/EvilCraft 1.21.1-1.2.99, MIT — see ../FINDINGS.md):
# a Blood Extractor fills with `floor(hp x 5) .. floor(hp x 40)` mB when the player
# kills a mob; a Blood Chest's ten repair slots spend 5 mB a damage point, one point
# every two ticks, and 125 mB an anvil step, from its 10-bucket tank.
#
# Every mod command is typed with `ctl chat "/cmd"` because `ctl command` runs the
# console path and bypasses the native `perform_command` hook.
#
# The End, in the void at x=200 (away from the central island, its dragon egg and the
# ambient item entities of a generated level), a stone floor and clear air.
#
# Default run:
#  A  a chest placed from its item reads 0/10,000 mB;
#  B  with an empty tank a damaged pickaxe is NOT repaired over 40 ticks (the control:
#     the tank is the gate, not the tick);
#  C  1,000 mB repairs exactly one damage point per two ticks for 5 mB (damage and
#     tank move by the same 5 mB a point);
#  D  a chipped anvil becomes an anvil for exactly 125 mB, and an empty tank stops
#     the next step;
#  E  killing a mob with the player's melee fills a carried Blood Extractor with the
#     mob's 100..799 mB (a 20 HP zombie);
#  F  the filled extractor in the chest's container slot empties into the tank, and
#     the extractor reads 0.
#
# Slice 2 — the Blood Infuser, per the parity rule:
#  H  the machine places, reads 0 mB at tier 0, and reads all 12 of its own recipe files
#     (the counterfactual for the recipe type: a package that did not register it reads
#     0); an unknown item id is refused by the harness loader;
#  I  a tier-3 recipe waits on a tier-0 machine: 560 ticks, the bone untouched, no
#     product, no blood spent (the tier gate, `RecipeBloodInfuser.matches`);
#  J  the menu lists the seven slots (three machine slots, four upgrade slots) and a
#     Promise of Tenacity III in slot 303 makes the machine tier 3;
#  K  the held bone is infused into one blaze rod for 2,500 mB in 500 ticks (the
#     counterfactual for I: the same machine, the same bone, one tier upgrade later);
#  L  every other carried recipe is crafted the way its file declares, asserting the
#     product, its count, the consumed input and the blood spent;
#  M  the container slot empties a filled extractor into the tank;
#  N  the infuser breaks back into itself (its loot table and the minecraft:mineable tag).
#
# Slice 3 — the tank on the broken machine's own item (`evilcraft:copy_tank_data`):
#  O  a chest holding 6,500 mB is broken in survival: its dropped item carries
#     `minecraft:block_entity_data` tagged `evilcraft:blood_chest` with
#     `fluids=[{Fluid:"evilcraft:blood", Amount:6500}]` and **no** `Items` (the engine
#     spills the cobblestone that was in slot 0 as its own item entity), and placing that
#     item again reads `tank 6500/10000` with empty slots — the blood, and nothing else,
#     makes the round trip;
#  P  the same chest broken **empty** carries no block entity data and places back at
#     0 mB (the payload is the listener's, not something the engine adds), and an item
#     doctored to 20,000 mB (`give … Amount:20000`) places a chest clamped to
#     10,000 mB both in `/evilcraft info` and in the block entity's own `fluids`.
#
# Slice 4 — projectile kills give blood (`loot_drops`, upstream's
# `event.getSource().getEntity() instanceof ServerPlayer`):
#  Q  a 20 HP zombie spawned at range is killed with the player's bow: the carried
#     extractor takes its 100..799 mB (before this slice an arrow kill filled nothing,
#     because `mob_killed` heard melee, sweep and spear only);
#  R  the same extractor, emptied, stays empty when the zombie is killed by a *skeleton's*
#     arrow: the arrow's `Owner` is read back as the skeleton's UUID, the zombie dies, and
#     no player credit means no blood (the rule that excludes a mob's kill).
#
# Slice 5 — the Blood Stain (`BlockBloodStain`, `BlockEntityBloodStain`):
#  S  a stain placed from its own item reads `0/5000 mB`; with its tank set to 3,500 and a
#     carried extractor holding 4,000, a **crouching** right-click moves exactly the 1,000 mB
#     the extractor had room for (stain 3,500 -> 2,500, extractor 4,000 -> 5,000 — one
#     transfer, `ItemBloodExtractor.onItemUseFirst`);
#  T  the same click **standing** moves nothing (extractor 4,000, stain 3,500), the same
#     click crouching then does move (the crouch rule's own differential), and the same
#     crouching click on `minecraft:stone` moves nothing (the block rule's differential);
#  U  a stain drained to 0 removes its block (`BlockEntityBloodStain.setAmount`), and the
#     jar's `minecraft:replaceable` entry is measured as inert at this pin (a stone placed
#     onto a stain lands above it).
#
# Slice 6 — a fall death leaves a stain (`BlockBloodStain.bloodStainedBlockEvent`):
#  V  a 20 HP zombie with 1 HP dropped down a one-cell shaft dies of the fall and the cell it
#     died in becomes `evilcraft:blood_stain` holding 20 x 20 = **400 mB** (the max health is
#     the field, so 400 and not the 20 a current-health reading would give), asserted in
#     `/evilcraft stain` and in the block entity's own saved `fluids`;
#  W  the same cell, the same zombie and a diamond sword instead of the fall: the cell stays
#     `minecraft:air` (the death's differential — only a fall death stains);
#  X  a second fall death on the stain V left: **800 mB** in the same cell, and no second
#     stain above it (the counterfactual: a top-up, not a new block).
#
# Slice 7 — the Colossal Blood Chest (`BlockColossalBloodChest`, upstream's hollow cube):
#  Y  a hollow 3x3x3 shell of `evilcraft:reinforced_undead_planks` with exactly one
#     `evilcraft:colossal_blood_chest` in its wall, the middle cell air, forms one machine:
#     `/evilcraft colossal` reads `formed=true`, a 10,000 mB tank and its 46 slots (45 repair
#     slots and the container slot); a damage-250 diamond pickaxe in slot 0 with 1,000 mB
#     repairs one damage point every two ticks for 5 mB (20 points and 100 mB in 40 ticks),
#     and keeps going until the tank is empty (200 points for the 1,000 mB);
#  Z  the counterfactual: one shell block removed reads `formed=false` and the same pickaxe
#     and tank repair nothing over the same 40 ticks; the container slot still empties a
#     filled extractor into the tank while the shell is open (the menu lists all 50 slots),
#     and putting the plank back forms the cube again and the repair resumes;
#  AA the differential: the *same* damage-250 pickaxe, the same 1,000 mB and the same 40
#     ticks repair at the same rate in a plain `evilcraft:blood_chest`;
#  AB the controller breaks into itself in survival with an axe and its own item carries the
#     blood tank (`copy_tank_data` on the third machine), and a plank drops itself.
#
# Slice 8 — the Dark Tank (`BlockDarkTank`, `BlockEntityDarkTank`):
#  AC a fresh `evilcraft:dark_tank` reads `0/16000 mB`; with 14,000 mB in it a crouching click
#     with a full 5,000 mB extractor pours exactly the 2,000 mB room it had (tank 16,000, the
#     extractor keeping 3,000), and `/data get block … fluids` reads the saved 16,000;
#  AD the same click **standing** pours nothing, the same crouching click on `minecraft:stone`
#     pours nothing, and on a fresh tank the same crouching click pours the whole 5,000;
#  AE in survival the tank breaks into its own item carrying 12,000 mB (the machines' clamp
#     would cut that to 10,000) and places back reading `12000/16000 mB`.
#
# Slice 9 — the Purifier's curse action (`ToolBadEnchantPurifyAction`) and the Blook:
#  AF a fresh `evilcraft:purifier` reads `0/3000 mB` with an empty purge slot; a **standing**
#     click with a `/give`n cursed diamond pickaxe puts exactly one of it in the purify slot,
#     and the block entity's own saved `Items[0]` carries `minecraft:enchantments` with
#     `minecraft:vanishing_curse` (the positive control of the curse assertion);
#  AG with the tank full, 140 ticks run the 60-tick action: the purge slot's saved item
#     carries **no** `minecraft:enchantments` any more and the tank fell by exactly one bucket
#     (3,000 -> 2,000), while the item itself stays in the slot (the action strips, never
#     consumes);
#  AH the differential: the same cursed pickaxe in a working `evilcraft:blood_chest` for the
#     same 140 ticks still carries the curse and the chest spends nothing (an undamaged tool
#     is not a repair) — the purifier's result is its own rule;
#  AI the clicks in the other directions: an empty-hand right-click takes the pickaxe back out
#     of the purge slot, a standing click with a filled extractor puts the extractor in the
#     slot (and pours nothing), and once it is back in hand a **crouching** click pours exactly
#     the 1,000 mB room the tank had (extractor 5,000 -> 4,000, the saved `fluids` 3,000).
#
# The Blook (`evilcraft:blook`) is carried as an item and its own infusion recipe: phase L
# crafts it through the Blood Infuser (`minecraft:book` -> `evilcraft:blook` for 500 mB in 500
# ticks at tier 1), which is also what proves the recipe's keys resolve to items this package
# registers.
#
# Slice 10 (0.2.10) — the three review findings:
#  D2 a stack of two chipped anvils (a legal vanilla stack, custom-named) in a Blood Chest:
#     125 mB leaves it untouched, 250 mB turns **both** into anvils for 2 x 125 mB with the
#     custom name kept (0.2.7/0.2.8 replaced the stack with one anvil and dropped the rest);
#  D3 a damaged, enchanted pickaxe is repaired and keeps its enchantment and its one item;
#  E2 a legacy stack of two Blood Extractors — written into the save by the 0.2.9 package
#     (`legacy_leg`: its item had no `max_stack_size`, so one stack holds the amount once) — is
#     resolved before any drain: two single extractors, the first keeping the whole 4,000 mB and
#     the second 0, and a crouching click on a 3,500 mB stain fills only the first (stain 2,500,
#     held 5,000, the other still 0);
#  Y2 the Colossal Blood Chest does the same anvil step as D2 (two anvils for 250 mB, name
#     kept; 125 mB leaves the stack alone).
#
# Slice 11 (0.2.11) — the Vengeance Pickaxe's immunity (`ToolBadEnchantPurifyAction`):
#  AJ the carried `evilcraft:vengeance_pickaxe` is /give-n with a vanilla curse, put in the
#     Purifier's slot with a standing click, and read back with **1 enchantment, 1 curse** and
#     a full 3,000 mB tank after 140 ticks (the clock reset; `canWork` refused it); the same
#     rig with a cursed vanilla diamond pickaxe strips the curse and spends one bucket, which
#     is the item-id differential. An unknown id is refused by `/evilcraft load`.
#
# Slice 12 (0.2.12) — the tank blocks' analogue (comparator) output:
#  AK a comparator facing the Purifier is `powered=true` and a wire in front of it reads 15 at
#     3,000/3,000 mB, **10** at 2,000/3,000 (upstream's ceil(15 x amount/capacity); the dispatch
#     note's 9 is an arithmetic slip) and 9 at 1,800/3,000; re-reads happen without nudging (the
#     port's OutputSignal notification). A comparator facing `minecraft:stone` reads 0.
#
# Slice 15 (0.2.15) — the two undead-tree Blood Infuser recipes:
#  AO the readout is `recipes 12/12` (the 0.2.14 leg reads 10/10 on the same rig); `minecraft:dead_bush`
#     at tier 0 becomes one `evilcraft:undead_sapling` for 800 mB in 200 ticks, and
#     `evilcraft:undead_planks` stays untouched for 330 ticks at tier 0 but becomes one
#     `evilcraft:reinforced_undead_planks` for 1,000 mB in 250 ticks once a tier-3 Promise
#     is inserted. The tier-0 window is the differential, `SELFTEST=undeadinfuse` inverts the
#     first output equality, and the package-less control has no infuser to place.
#
# Slice 16 (0.2.16) — the remaining vanilla-keyed Blood Infuser recipe:
#  AP the readout is `recipes 13/13` (the 0.2.15 leg reads 12/12 on the same rig); a spider eye
#     stays untouched for 560 ticks at tier 0 and becomes one `minecraft:fermented_spider_eye`
#     for exactly 1,500 mB in 500 ticks once a tier-2 Promise is in the upgrade slot. The
#     tier-0 window is the differential, `SELFTEST=fermented` inverts the output equality, and
#     the package-less control has no infuser to place.
#
# Slice 20 (0.2.20) — the dark-gem chain's root:
#  AV the infuser reads `recipes 20/20`; a `dark_gem` at tier 0 becomes one
#     `evilcraft:dark_power_gem` for exactly 250 mB in 200 ticks, and a stick in the same
#     machine and window is untouched. `SELFTEST=powergem` inverts the output equality.
#
#  AW the bowl chain (0.2.21): three Dark Power Gems craft the empty bowl and two Crushed
#     Dark Gems dust it (the dialect prover, one spec per crafting file); the dusted bowl
#     infuses at tier 3 into `bowl_of_promises_tier3@1` for exactly 5,000 mB over 1,000
#     ticks with the readout at `recipes 25/25`, and the same bowl in a promise-less
#     machine makes `bowl_of_promises_tier0` (the tier-selection differential).
#     `SELFTEST=bowl` inverts the tier-3 output equality.
#
#  AX the dark-gem block pair (0.2.22): nine Dark Gems craft a Dark Block and nine Dark
#     Power Gems a Dark Power Gem Block (the prover); the Dark Block is placed, read back
#     and mined in survival, and the *mined* block is unpacked by the jar's reverse recipe
#     into nine Dark Gems; the infuser then reads `recipes 25/25` and a Dark Block becomes
#     a Dark Power Gem Block for exactly 2,250 mB over 1,800 ticks at tier 0, which places
#     and reads back. `SELFTEST=darkblock` inverts the nine-gem count.
#
#  AY the dark brick set (0.2.23): four stone bricks around a Dark Block craft four Dark
#     Bricks (the prover; the inventory count is asserted), the brick is placed, read back
#     and mined in survival, and six bricks craft four stairs. A Dark Brick then infuses
#     at tier 2 into `dark_blood_brick@1` for exactly 1,000 mB over 250 ticks (the readout
#     at `recipes 26/26`), the blood brick places and drops itself in survival, and six of
#     them craft four stairs. `SELFTEST=darkbrick` inverts the four-brick count.
#
#  AZ the Entangled Chalice (0.2.24): the tank is world data keyed by the string id the
#     item carries. The `_new` serializer crafts a pair with no id; the first placement
#     mints one (stamping the held twin), and `_copy` gives two more chalices the center
#     one's id - so two placed chalices of one id read one tank (2,500 mB written through
#     one) while a fresh chalice of its own id reads 0; a chalice broken in survival drops
#     an item carrying the id and places back at the shared 2,500; an extractor click
#     drains the tank and the twin sees it; the empty-hand click shows the tank's name.
#     `SELFTEST=chalice` inverts the shared equality.
#
#  BA the chalice's autofill (0.2.25): a carried chalice tops up the fluid
#     containers in the player's inventory from its shared tank, 100 mB a tick
#     each, once it is activated by a crouching right-click (upstream's
#     `evilcraft:activated` component). An unactivated chalice moves nothing;
#     a chalice of another id fills nothing even while the first id's tank
#     holds blood. `SELFTEST=autofill` inverts the extractor-amount equality.
#
#  BB the chalice item as a fluid container (0.2.26): the item answers the
#     pin's `ITEM_FLUIDS` capability with one tank over its world-shared store
#     (upstream's `ItemEntangledChalice.FluidHandler`), and the chalice block's
#     click runs the generic container interaction before its extractor path
#     (`BlockEntangledChalice.useItemOn`). A carried chalice of an id holding
#     1,000 mB clicked on a chalice block of another id moves the 1,000 into
#     that block's tank (the item's id then reads 0), the reverse click fills it
#     back, and a third id's chalice takes the blood into its own tank without
#     touching the first. `SELFTEST=chalicehandler` inverts the moved amount.
#
# The previous package (0.2.3) is the third leg: the same bow kill with the same package's
# `/evilcraft held` reads 0 mB, which is the gap slice 4 closes. `OLD_GAME` names that
# game (the launcher's export of the 0.2.3 build).
#
# The operator gate on `/evilcraft info|infuser|stain|colossal|darktank` is unit-tested
# (`the_readout_needs_an_operator_and_names_only_this_chest`) and registered at level 2;
# its in-game leg needs a LAN guest at level 0 (`lan open 0`), because an integrated
# server refuses `op`/`deop` (HANDOVER §9d trap 6), and that leg belongs to the next
# slice's harness (see `notes.md`).
#
# FORMAT (2026-11-18): this port is one flat SDK package, so the code and the content
# travel together. `GAME` must be the game the **launcher** built from this package
# (`ports/tools/gh-slice.sh (hosted) evilcraft` supplies it, with `CTL`, `CONTROL_GAME`
# and `RES`); there is no `--dev-mod` any more.
#
# CONTROL=1 (the launcher exports `CONTROL_GAME`) runs the whole scenario on the same Nightly
# **without** the package, where the chest item never registers and the run must fail.
#
# SELFTEST=1 flips C's assertion, SELFTEST=infuser flips K's, SELFTEST=tank flips O's,
# SELFTEST=blood flips Q's, SELFTEST=stain flips S's, SELFTEST=fall flips V's,
# SELFTEST=colossal flips Y's `formed` assertion, SELFTEST=darktank flips AC's pour,
# SELFTEST=purifier flips AG's curse-gone assertion, SELFTEST=vengeance flips AJ's immunity,
# SELFTEST=anvil flips D2's anvil count and SELFTEST=extractor flips E2's split,
# SELFTEST=comparator flips AK's 2,000 mB reading, SELFTEST=curse flips AL's roll-0
# assertion, SELFTEST=wood flips AM's block-name equality, SELFTEST=undeadinfuse flips
# AO's dead-bush output equality, SELFTEST=fermented flips AP's spider-eye output equality
# and SELFTEST=waxed flips AQ's tag-keyed coal output equality (each must FAIL), proving
# the scenarios can fail. SELFTEST=corrupted flips AR's corrupted-tear output equality,
# SELFTEST=bloody flips AS's bloody-cobblestone output equality and SELFTEST=acceptor
# flips AT's iron-acceptor output equality. SELFTEST=worldgen flips AU's generated-ore
# count equality. SELFTEST=powergem flips AV's dark-power-gem output equality and
# SELFTEST=bowl flips AW's tier-3 bowl output equality; SELFTEST=darkblock flips AX's
# nine-gem count, SELFTEST=darkbrick flips AY's four-brick count, SELFTEST=chalice
# flips AZ's shared-tank equality, SELFTEST=autofill flips BA's extractor amount and
# SELFTEST=chalicehandler flips BB's moved amount.
# SELFTEST=accumulator flips BD's first captured weather-container type,
# SELFTEST=sanguinary flips BE's spent amount, SELFTEST=furnace flips BF's spent amount,
# SELFTEST=reanimator flips BG's spent amount, SELFTEST=boxdisplay flips BI's drawn count,
# SELFTEST=boxlid flips BJ's lid equality, SELFTEST=boxbeam flips BK's beam count and
# SELFTEST=boxbb flips BL's widened render-bounds span.
# Phase I is the
# infuser's own differential: the same machine, the same bone and a full tank do nothing at
# tier 0 and infuse at tier 3. Phase P is the tank's differential: a chest broken with nothing
# in its tank drops an item that carries no payload, which is exactly what a break the listener
# never hears leaves behind. Phase R is the kill's differential: the same extractor, the same
# mob and a lethal arrow, whose shooter is a skeleton rather than the player. Phase Z is the
# Colossal Blood Chest's counterfactual (one shell block out: no repair) and phase AA its
# differential (the same pickaxe and tank in a plain Blood Chest repair at the same rate).
# Phase AD is the Dark Tank's differential: a standing click and a crouching click on stone
# pour nothing, while the same crouching click on the tank pours its 5,000 mB.
set -Eeuo pipefail
export LC_ALL=C
[ -z "${EC_DEBUG:-}" ] || set -x

CONTROL=${CONTROL:-0}

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/evilcraft
PIN_BIN=$CLONE/ports/_shared/bin/horizon-ee172b7
CTL=${CTL:-}
GAME=${GAME:-}
CONTROL_GAME=${CONTROL_GAME:-}
# The launcher's export of the previous package (0.2.3): the bow-kill counterfactual.
OLD_GAME=${OLD_GAME:-${GAME:+$(dirname "$GAME")/../evilcraft-0.2.3/horizon-client}}
# The launcher's export of the previous package (0.2.9): it had no `max_stack_size`, so it
# writes the legacy stack of two extractors this package has to resolve. Kept beside the 0.2.10
# export (`cp -al evilcraft evilcraft-0.2.9` before a rebuild), like the 0.2.3 one.
LEGACY_GAME=${LEGACY_GAME:-${GAME:+$(dirname "$GAME")/../evilcraft-0.2.9/horizon-client}}
LEGACY=${LEGACY:-$([ "${CONTROL:-0}" = 1 ] && echo 0 || echo 1)}
# The previous package (0.2.14): its infuser reads 10/10 recipe files, the "from" side of
# phase AO's 12/12. Kept beside the current export (`cp -al evilcraft evilcraft-0.2.14`
# before the launcher rebuild), like the 0.2.3 and 0.2.9 ones.
OLD14_GAME=${OLD14_GAME:-${GAME:+$(dirname "$GAME")/../evilcraft-0.2.14/horizon-client}}
OLD14_WORLD=EvilCraftOld14
# The previous package (0.2.15): its infuser reads 12/12 recipe files, the "from" side of
# phase AP's 13/13. Kept beside the current export (`cp -al evilcraft evilcraft-0.2.15`
# before the launcher rebuild), like the 0.2.3, 0.2.9 and 0.2.14 ones.
OLD15_GAME=${OLD15_GAME:-${GAME:+$(dirname "$GAME")/../evilcraft-0.2.15/horizon-client}}
OLD15_WORLD=EvilCraftOld15
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.4.1}}
SOCK=${SOCK:-/tmp/opencode/evilcraft-e2e.sock}
# The hosted template drives the inverted leg as REGFILTER_SELFTEST=1; this harness's
# name for the same trigger is SELFTEST (1 flips phase C). Accept either spelling.
SELFTEST=${SELFTEST:-${REGFILTER_SELFTEST:-0}}
# The previous package's leg runs with the default scenario only (it is a second launch and
# the control/selftest logs are about their own phases).
OLD=${OLD:-$([ "$SELFTEST" = 0 ] && [ "${CONTROL:-0}" = 0 ] && echo 1 || echo 0)}
OLD14=${OLD14:-$([ "$SELFTEST" = 0 ] && [ "${CONTROL:-0}" = 0 ] && echo 1 || echo 0)}
OLD15=${OLD15:-$([ "$SELFTEST" = 0 ] && [ "${CONTROL:-0}" = 0 ] && echo 1 || echo 0)}
# Hosted (gh-slice) exports only the current and control games: a previous-package leg
# runs only when its export sits beside GAME (the local cp -al pattern above); absent
# exports skip the leg instead of failing the hosted run.
[ -n "$OLD_GAME" ] && [ -x "$OLD_GAME" ] || OLD=0
[ -n "$LEGACY_GAME" ] && [ -x "$LEGACY_GAME" ] || LEGACY=0
[ -n "$OLD14_GAME" ] && [ -x "$OLD14_GAME" ] || OLD14=0
[ -n "$OLD15_GAME" ] && [ -x "$OLD15_GAME" ] || OLD15=0
KEEP=${KEEP:-0}
WORLD=EvilCraftE2E
OLD_WORLD=EvilCraftOld
# Where the arena stands: the End's void, far from the central island.
X0=200
SX=$((X0 + 2))
IX=$((X0 + 6))
CHEST=evilcraft:blood_chest
INFUSER=evilcraft:blood_infuser
STAIN=evilcraft:blood_stain
COLOSSAL=evilcraft:colossal_blood_chest
DARK_TANK=evilcraft:dark_tank
PURIFIER=evilcraft:purifier
PLANKS=evilcraft:reinforced_undead_planks
EXTRACTOR=evilcraft:blood_extractor
PROMISE=evilcraft:promise_tier_3
TANK_CAPACITY=10000
STAIN_TANK=5000
DARK_TANK_CAPACITY=16000
PURIFIER_TANK=3000
# A tool the game itself gives, with one curse on it (`ToolBadEnchantPurifyAction`'s input).
# 26.3's component is the **bare map**: the 1.21.1 shape `{levels:{…}}` is refused by this
# build's `/give` ("Failed to get element minecraft:levels from registry minecraft:enchantment"),
# and SNBT's unquoted form allows no colon, so the enchantment id is quoted.
CURSED_PICKAXE='minecraft:diamond_pickaxe[minecraft:enchantments={"minecraft:vanishing_curse":1}]'
# Slice 11: the carried Vengeance Pickaxe (the item whose curses `ToolBadEnchantPurifyAction`
# refuses to strip). The vanilla curse makes the purifier's own curse path run for it.
VENGEANCE_PICKAXE=evilcraft:vengeance_pickaxe
CURSED_VENGEANCE='evilcraft:vengeance_pickaxe[minecraft:enchantments={"minecraft:vanishing_curse":1}]'
MB_PER_DAMAGE=5
TICKS_PER_DAMAGE=2

command -v jq >/dev/null || { echo "missing jq (every assertion parses a ctl reply)" >&2; exit 1; }
[ -n "$CTL" ] || { echo "set CTL to the horizon-ctl of the launcher build" >&2; exit 2; }
[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -n "$GAME" ] || { echo "set GAME to a game the launcher built with this package" >&2; exit 2; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}/evilcraft-home.XXXXXX")
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$XDG_CONFIG_HOME"
rm -f "$SOCK"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
say() { ctl chat "/$1" >/dev/null; }
fail() { echo "FAIL: $*" >&2; ctl logs --lines 60 >&2 || true; exit 1; }
on_error() { echo "FAIL: line $1: '$2' exited $?" >&2; ctl logs --lines 40 >&2 || true; }
trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    if [ "$KEEP" = 1 ]; then
        echo "kept scratch: $SCRATCH" >&2
    else
        rm -rf "$SCRATCH" 2>/dev/null || true
    fi
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # launch [WORLD] [GAME]
    local world=${1:-$WORLD}
    local game=${2:-$GAME}
    rm -f "$SOCK"
    cd "$SCRATCH"
    "$CTL" --socket "$SOCK" launch --game "$game" --world "$world" --seed 20261105 \
        --creative --offscreen --wait --resources "$RES" >/dev/null
    ctl wait-ready 120
    ctl wait 40
}

block_name() { ctl block "$1" "$2" "$3" | jq -r '.name // .block // empty'; }

# Slice 12 — reading a comparator at this pin. A comparator has NO block entity here (its output
# lives in the level's `comparator_outputs` map), so `data get block … OutputSignal` has nothing to
# read. Its output is measured where the game itself uses it: a redstone wire on its output side
# carries exactly its signal as `power`, and the comparator's own `powered` flag is read too.
# `ctl block` answers `name` and `state` (`name[prop=value,…]`), not a property object, so parse
# the state string.
block_prop() { # block_prop X Y Z NAME
    ctl block "$1" "$2" "$3" | jq -r --arg s "$4" '
        ((.state // "") | [scan("([a-z_]+)=([a-z0-9_]+)")] | map({key: .[0], value: .[1]}) | from_entries | .[$s]) // ""'
}
# Both helpers take the MACHINE's position: the wire is two cells north of it, the comparator
# one. (Powah's versions take the comparator's position instead; keep this convention consistent.)
cmp_signal() { block_prop "$1" "$2" "$(($3 - 2))" power; }   # wire north of the comparator
cmp_powered() { block_prop "$1" "$2" "$(($3 - 1))" powered; } # the comparator itself
# comparator_rig X Y Z: a comparator facing SOUTH at the machine's north face (z-1) reading it,
# and a wire at z-2 carrying the output. One redstone-block nudge wakes it at setup; after that
# the port's `update_neighbors(.., OutputSignal)` is the only thing that re-reads a tank change.
comparator_rig() { # comparator_rig X Y Z
    ctl command "execute in minecraft:the_end run setblock $1 $2 $(($3 - 1)) minecraft:air" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $1 $2 $(($3 - 2)) minecraft:air" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $1 $2 $(($3 - 1)) minecraft:comparator[facing=south]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $1 $2 $(($3 - 2)) minecraft:redstone_wire" >/dev/null
    ctl wait 3 >/dev/null
    ctl command "execute in minecraft:the_end run setblock $1 $(($2 + 1)) $(($3 - 1)) minecraft:redstone_block" >/dev/null
    ctl wait 3 >/dev/null
    ctl command "execute in minecraft:the_end run setblock $1 $(($2 + 1)) $(($3 - 1)) minecraft:air" >/dev/null
    ctl wait 10 >/dev/null
    [ "$(block_name "$1" "$2" "$(($3 - 1))")" = minecraft:comparator ] ||
        fail "the comparator did not place at $1,$2,$(($3 - 1))"
    [ "$(block_name "$1" "$2" "$(($3 - 2))")" = minecraft:redstone_wire ] ||
        fail "the wire did not stay at $1,$2,$(($3 - 2))"
}

# The End's void at X0: a stone floor and clear air above it. The player is
# teleported first, so the chunks the fills touch are loaded.
arena() {
    ctl command "execute in minecraft:the_end run tp @s $X0.5 104 0.5" >/dev/null
    local loaded=false
    for _ in $(seq 1 120); do
        ctl wait 5 >/dev/null
        if [ "$(ctl block "$X0" 100 0 | jq -r '.loaded // false')" = true ]; then
            loaded=true
            break
        fi
    done
    [ "$loaded" = true ] || fail "the End arena chunk never loaded"
    # The floor runs six cells west of X0: `break_survival` stands a player at `x - 3`, and the
    # Colossal Blood Chest's controller sits at `X0 - 2`, so its breaks are made from `X0 - 5` —
    # outside a floor that started at `X0 - 2`, where the player fell into the void and the
    # break sometimes missed (measured 2026-11-23, phase AB).
    ctl command "execute in minecraft:the_end run fill $((X0 - 6)) 100 -14 $((X0 + 8)) 100 14 minecraft:stone" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run fill $((X0 - 6)) 101 -14 $((X0 + 8)) 108 14 minecraft:air" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
    ctl wait 20
    [ "$(block_name "$X0" 100 0)" = "minecraft:stone" ] || fail "the arena floor is not stone"
    [ "$(block_name "$X0" 101 0)" = "minecraft:air" ] || fail "the arena air above the floor is not air"
}

# `/evilcraft info X Y Z`: the line, then the parsed fields in TANK, CAPACITY,
# CONTAINER_ITEM, CONTAINER_BLOOD and SLOT<n>_ITEM / SLOT<n>_DAMAGE.
info() { # info X Y Z
    say "evilcraft info $1 $2 $3"
    ctl wait 12 >/dev/null
    INFO_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'Blood Chest' || true)
    [ -n "$INFO_LINE" ] || fail "no /evilcraft info reply"
    # A readout replaces the previous one: a stack that has left slot 0 must not still read
    # as there because an earlier line named it.
    unset "${!SLOT@}" 2>/dev/null || true
    eval "$(python3 "$PORT/tools/parse_info.py" "$INFO_LINE")"
    [ "${ok:-0}" = 1 ] || fail "the info line did not parse: $INFO_LINE"
    echo "  $INFO_LINE" >&2
}

expect_tank() { # expect_tank AMOUNT
    [ "$TANK" = "$1" ] || fail "the chest holds $TANK mB, expected $1"
}

# Place a block from its item and check the block appeared.
place_chest() { # place_chest X Y Z [ITEM]
    local x=$1 y=$2 z=$3 item=${4:-$CHEST}
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 6 >/dev/null
    # The End spawns endermen, and one standing in the cell makes `ctl place` answer "the block
    # did not change (blocked by an entity)" (measured 2026-11-23 in phase AC; `place_stain`
    # has cleared them for the same reason since slice 5).
    ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null 2>&1 || true
    ctl wait 6 >/dev/null
    ctl command "item replace entity @s hotbar.0 with $item 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
    local aim reply name attempt
    aim=$(ctl look-at-block "$x" $((y - 1)) "$z" up 2>&1) \
        || fail "cannot aim at the floor under $x,$y,$z: $aim"
    # `ctl place` reports the block two ticks after its click, so a click the client dropped (or
    # the server applied a tick late) reads as "the block did not change": the same fault
    # `place_stain` retries around. Three attempts, then the plain right-click a player makes.
    for attempt in 1 2 3; do
        if reply=$(ctl place "$x" "$y" "$z" --item "$item" 2>&1); then
            [ "$(block_name "$x" "$y" "$z")" = "$item" ] && break
        fi
        echo "  ctl place attempt $attempt did not land yet: $(tr -d '\n' <<<"$reply" | cut -c1-200)" >&2
        ctl wait 20 >/dev/null
    done
    name=$(block_name "$x" "$y" "$z")
    if [ "$name" != "$item" ]; then
        echo "  falling back to a plain right-click on the floor below" >&2
        ctl look-at-block "$x" $((y - 1)) "$z" up >/dev/null 2>&1 || true
        ctl wait 4 >/dev/null
        ctl interact "$x" $((y - 1)) "$z" up >/dev/null 2>&1 || true
        ctl wait 20 >/dev/null
        name=$(block_name "$x" "$y" "$z")
    fi
    [ "$name" = "$item" ] || fail "$item did not place at $x,$y,$z (got '$name')"
}

# `ctl container X Y Z ITEM COUNT`: fills the block's first empty slot.
give_to() { # give_to X Y Z ITEM
    ctl container "$1" "$2" "$3" "$4" 1 >/dev/null
    ctl wait 6 >/dev/null
}

# Open a machine's menu and check the slot count of the mod's own slots (300+).
# The dimension is the fifth argument: the arena phases are in the End, a machine
# built in the Overworld (the accumulators) passes minecraft:overworld.
open_menu() { # x y z expected-slots [dimension]
    # Stand beside the chest first: a click reaches four blocks, and the kill leg
    # leaves the player at the far end of the arena.
    ctl command "execute in ${5:-minecraft:the_end} run tp @s $(( $1 - 2 )).5 $2 $3.5" >/dev/null
    ctl wait 6 >/dev/null
    ctl look-at-block "$1" "$2" "$3" >/dev/null 2>&1 || true
    # The clicked face is explicit: the stand spot is always west of the block, so
    # the click never depends on where the aim ray happened to land. A busy server
    # can swallow the click's menu packet, so a menu that does not open is clicked
    # again, bounded three times - and only while the screen is still `playing`, so
    # a retry can never click inside a menu that did open (run 51426656437 lost a
    # Spirit Furnace menu this way).
    local out st attempt opened=0
    for attempt in 1 2 3; do
        out=$(ctl interact "$1" "$2" "$3" west 2>&1) \
            || fail "the click did not open the chest: $(tr -d '\n' <<<"$out" | cut -c1-200)"
        if ctl wait-for screen container --timeout 20 >/dev/null; then
            opened=1
            break
        fi
        st=$(ctl state)
        [ "$(jq -r '.screen // ""' <<<"$st")" = playing ] || break
        echo "  the menu did not open on click $attempt; clicking again" >&2
        ctl wait 4 >/dev/null
    done
    if [ "$opened" != 1 ]; then
        st=$(ctl state)
        fail "the chest did not open a menu (screen=$(jq -r '.screen // ""' <<<"$st") target=$(jq -c '.target' <<<"$st") dim=$(jq -r '.server.dimension' <<<"$st") pos=$(jq -c '.player.position' <<<"$st") interact=$(tr -d '\n' <<<"$out" | cut -c1-160))"
    fi
    local slots
    slots=$(ctl screen | jq '[.slots[] | select(.slot >= 300)] | length' 2>/dev/null || echo 0)
    [ "$slots" = "$4" ] || fail "the menu shows $slots slots, expected $4"
}

# Put ITEM (whatever its components) into the chest's own slot NUMBER (300+n):
# a menu click moves the cursor stack, so pick the item up from the inventory first.
put_in_slot() { # slot item
    local src
    src=$(ctl screen | jq -r --arg i "$2" \
        '[.slots[] | select(.slot < 300 and .item == $i) | .slot] | .[0] // ""' 2>/dev/null || true)
    if [ -z "$src" ]; then
        echo "screen with no $2:" >&2
        ctl screen >&2
        fail "$2 is not in the inventory"
    fi
    local out
    out=$(ctl click-slot "$src" 2>&1) || {
        echo "screen: $(ctl screen | jq -c '[.slots[] | select(.item != null) | {slot, item, count}]')" >&2
        fail "cannot pick up $2 from slot $src: $(tr -d '\n' <<<"$out" | cut -c1-200)"
    }
    ctl wait 2 >/dev/null
    out=$(ctl click-slot "$1" 2>&1) || {
        echo "screen: $(ctl screen | jq -c '[.slots[] | select(.item != null) | {slot, item, count}]')" >&2
        fail "cannot place $2 into slot $1: $(tr -d '\n' <<<"$out" | cut -c1-200)"
    }
    ctl wait 2 >/dev/null
}

# `/evilcraft infuser X Y Z`: the line, then the parsed fields in TANK, CAPACITY,
# TIER, CONT_ITEM, CONT_BLOOD, IN_ITEM, IN_COUNT, OUT_ITEM, OUT_COUNT, PROGRESS,
# RECIPES and CARRIED.
infuser() { # infuser X Y Z
    # Wait for the reply itself, not a fixed number of ticks: a chat command's answer
    # can land a second late, and a fixed wait once read a *stale* readout (the phase-H
    # line came back in phase I on 2026-11-21). Counting the readout lines in the chat
    # window until one more appears is what makes "the newest reply" deterministic.
    local prev line i
    # `messages` lists the newest line first (`info()`'s `grep -m1` relies on it too);
    # the readout ends in `t=<game time>`, so a new one can never equal the last.
    prev=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Blood Infuser \[' || true)
    say "evilcraft infuser $1 $2 $3"
    line=$prev
    for i in $(seq 1 40); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Blood Infuser \[' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] \
        || fail "no /evilcraft infuser reply for $1 $2 $3 (last: '${line}')"
    INF_LINE=$line
    [ -n "$INF_LINE" ] || fail "no /evilcraft infuser reply"
    eval "$(python3 "$PORT/tools/parse_infuser.py" "$INF_LINE")"
    [ "${ok:-0}" = 1 ] || fail "the infuser line did not parse: $INF_LINE"
    echo "  $INF_LINE" >&2
}

# `/evilcraft load X Y Z SLOT ITEM`: put one item in a machine slot (`empty` clears it).
load_slot() { # x y z slot item
    say "evilcraft load $1 $2 $3 $4 $5"
    ctl wait 10 >/dev/null
}

# `/evilcraft stain X Y Z`: the line, then the parsed fields in TANK, CAPACITY and TIME.
stain() { # stain X Y Z
    # Wait for the reply itself: the chat is read newest first, and the readout ends in
    # `t=<game time>`, so a new one can never equal the previous one.
    local prev line i
    prev=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Blood Stain \[' || true)
    say "evilcraft stain $1 $2 $3"
    line=$prev
    for i in $(seq 1 40); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Blood Stain \[' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] \
        || fail "no /evilcraft stain reply for $1 $2 $3 (last: '${line}')"
    STAIN_LINE=$line
    eval "$(python3 "$PORT/tools/parse_stain.py" "$STAIN_LINE")"
    [ "${ok:-0}" = 1 ] || fail "the stain line did not parse: $STAIN_LINE"
    echo "  $STAIN_LINE" >&2
}

# `/evilcraft colossal X Y Z`: the line, then the parsed fields in FORMED, TANK,
# CAPACITY, REPAIR, SLOTS, CONTAINER_ITEM, CONTAINER_BLOOD and SLOT<n>_ITEM / SLOT<n>_DAMAGE.
colossal() { # colossal X Y Z
    # Wait for the reply itself: the chat is read newest first and the readout ends in
    # `t=<game time>`, so a new one can never equal the previous one.
    local prev line i
    prev=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Colossal Blood Chest \[' || true)
    say "evilcraft colossal $1 $2 $3"
    line=$prev
    for i in $(seq 1 40); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Colossal Blood Chest \[' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] \
        || fail "no /evilcraft colossal reply for $1 $2 $3 (last: '${line}')"
    COLOSSAL_LINE=$line
    # A readout replaces the previous one: a stack that has left slot 0 must not still read
    # as there because an earlier eval named it (`info()`'s own guard).
    unset "${!SLOT@}" 2>/dev/null || true
    eval "$(python3 "$PORT/tools/parse_colossal.py" "$COLOSSAL_LINE")"
    [ "${ok:-0}" = 1 ] || fail "the colossal line did not parse: $COLOSSAL_LINE"
    echo "  $COLOSSAL_LINE" >&2
}

# `/evilcraft darktank X Y Z`: the line, then the parsed fields in TANK, CAPACITY and TIME.
darktank() { # darktank X Y Z
    # Wait for the reply itself: the chat is read newest first and the readout ends in
    # `t=<game time>`, so a new one can never equal the previous one.
    local prev line i
    prev=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Dark Tank \[' || true)
    say "evilcraft darktank $1 $2 $3"
    line=$prev
    for i in $(seq 1 40); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Dark Tank \[' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] \
        || fail "no /evilcraft darktank reply for $1 $2 $3 (last: '${line}')"
    DARKTANK_LINE=$line
    eval "$(python3 "$PORT/tools/parse_darktank.py" "$DARKTANK_LINE")"
    [ "${ok:-0}" = 1 ] || fail "the dark tank line did not parse: $DARKTANK_LINE"
    echo "  $DARKTANK_LINE" >&2
}

# `/evilcraft purifier X Y Z`: the line, then the parsed fields in TANK, CAPACITY,
# PURGE_ITEM, PURGE_COUNT, ADD_ITEM, ADD_COUNT, ENCH, CURSES, TICK and TIME.
purifier() { # purifier X Y Z
    # Wait for the reply itself: the chat is read newest first and the readout ends in
    # `t=<game time>`, so a new one can never equal the previous one.
    local prev line i
    prev=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Purifier \[' || true)
    say "evilcraft purifier $1 $2 $3"
    line=$prev
    for i in $(seq 1 40); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 40 | jq -r '.chat[]' | grep -m1 'Purifier \[' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] \
        || fail "no /evilcraft purifier reply for $1 $2 $3 (last: '${line}')"
    PURIFIER_LINE=$line
    eval "$(python3 "$PORT/tools/parse_purifier.py" "$PURIFIER_LINE")"
    [ "${ok:-0}" = 1 ] || fail "the purifier line did not parse: $PURIFIER_LINE"
    echo "  $PURIFIER_LINE" >&2
}

# Place a stain from its own item on the arena floor below X Y Z.
# `place_chest` is the chests' helper; a stain is 1px high, and `ctl place` reports the
# block two ticks after its click, so a click the client dropped (or the server applied a
# tick late) reads as "the block did not change". This helper measures that instead of
# assuming it: it re-reads after 20 ticks, and only then falls back to a plain right-click
# on the floor below — which is the same click a player makes — printing what it saw.
place_stain() { # x y z
    local x=$1 y=$2 z=$3 reply name
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 101 $z.5" >/dev/null
    ctl wait 6 >/dev/null
    # A mob standing in the cell blocks a placement ("the block did not change (blocked by an
    # entity)"): the End spawns endermen, so clear the arena around the player first, as
    # `arena` does at the start of the run.
    ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null 2>&1 || true
    ctl wait 6 >/dev/null
    ctl command "item replace entity @s hotbar.0 with $STAIN 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
    ctl look-at-block "$x" 100 "$z" up >/dev/null 2>&1 || true
    if ! reply=$(ctl place "$x" 101 "$z" --item "$STAIN" 2>&1); then
        echo "  ctl place did not land yet: $(tr -d '\n' <<<"$reply" | cut -c1-200)" >&2
        ctl wait 20 >/dev/null
        name=$(block_name "$x" 101 "$z")
        if [ "$name" != "$STAIN" ]; then
            echo "  after 20 ticks the cell is still '$name'" >&2
            echo "  state: $(ctl state | jq -c '{screen, crosshair}')" >&2
            echo "  held: $(ctl inventory | jq -c '.held')" >&2
            echo "  floor: $(ctl block "$x" 100 "$z" | jq -c '{state}')" >&2
            echo "  entities: $(ctl entities 6 | jq -c '[.entities[] | .type]')" >&2
            echo "  falling back to a plain right-click on the floor below" >&2
            ctl look-at-block "$x" 100 "$z" up >/dev/null 2>&1 || true
            ctl wait 4 >/dev/null
            ctl interact "$x" 100 "$z" up >/dev/null 2>&1 || true
            ctl wait 20 >/dev/null
        else
            echo "  the click landed, only the two-tick report was early" >&2
        fi
    fi
    name=$(block_name "$x" 101 "$z")
    [ "$name" = "$STAIN" ] || fail "$STAIN did not place at $x,101,$z (got '$name')"
    echo "  placed $STAIN at $x,101,$z" >&2
}

# Aim at a point inside the block's own shape, and prove the crosshair is on it.
#
# `ctl look-at-block` aims at a *cell's* centre, which for a one-pixel block like a stain is
# above the shape (it stops at y+0.0625), so the ray sails over it and the aim is refused
# ("no face of block ... is visible"). `ctl interact` re-aims the same way, so a stain is
# clicked with a raw point aim and the mouse, exactly as a player aims at the visible splash.
aim_at() { # x y z height expected-state
    local x=$1 y=$2 z=$3 h=$4 want=$5 look hit
    local cx cy cz
    # The cell's centre is `+0.5` in every axis — not string concatenation, which puts a
    # negative coordinate half a block off (`-10.5` is the centre of cell `-11`).
    read -r cx cy cz <<<"$(awk -v x="$x" -v y="$y" -v z="$z" -v h="$h" \
        'BEGIN { printf "%.4f %.4f %.4f", x + 0.5, y + h, z + 0.5 }')"
    look=$(ctl look-at "$cx" "$cy" "$cz" 2>&1) \
        || fail "cannot aim at $x,$y,$z (point $cx,$cy,$cz): $look"
    local i
    for i in $(seq 1 10); do
        ctl wait 2 >/dev/null
        hit=$(ctl looking-at | jq -r '.block.state // ""')
        [ "$hit" = "$want" ] && return 0
    done
    fail "the crosshair is on '$hit', not on $want at $x,$y,$z (aimed at $cx,$cy,$cz)"
}

# Right-click at the current aim, the way a player's mouse does (`ctl interact` would
# re-aim, and cannot aim at a one-pixel block).
click_mouse() {
    ctl mouse right click >/dev/null || fail "the right click did not run"
    ctl wait 8 >/dev/null
}

# Crouch, right-click the block at X Y Z, and stand up again: a player's shift-click.
crouch_click() { # x y z [height] [expected-state]
    local x=$1 y=$2 z=$3 h=${4:-.03} want=${5:-$STAIN}
    aim_at "$x" "$y" "$z" "$h" "$want"
    ctl key shift down >/dev/null
    ctl wait 2 >/dev/null
    click_mouse
    ctl key shift up >/dev/null
    ctl wait 8 >/dev/null
    echo "  crouch + right-click on $x,$y,$z (aim on $want)" >&2
}

# Right-click the block at X Y Z standing up (no crouch).
stand_click() { # x y z [height] [expected-state]
    local x=$1 y=$2 z=$3 h=${4:-.03} want=${5:-$STAIN}
    aim_at "$x" "$y" "$z" "$h" "$want"
    click_mouse
    ctl wait 4 >/dev/null
    echo "  right-click on $x,$y,$z (aim on $want)" >&2
}

# Take the product out of the result slot the way a player does: click it up, put it in
# an empty inventory slot, and check the inventory gained exactly that many.
take_output() { # item count
    local item=$1 count=$2 before after dst
    before=$(ctl inventory | jq -r --arg i "$item" '.counts[$i] // 0')
    open_menu "$IX" 101 0 7
    dst=$(ctl screen | jq -r '[.slots[] | select(.slot < 300 and .item == null) | .slot] | .[0] // ""')
    [ -n "$dst" ] || fail "no empty inventory slot to put $item in"
    ctl click-slot 302 >/dev/null || fail "the product did not leave the result slot"
    ctl wait 2 >/dev/null
    ctl click-slot "$dst" >/dev/null || fail "the product did not land in slot $dst"
    ctl close >/dev/null 2>&1 || true
    ctl wait 6 >/dev/null
    after=$(ctl inventory | jq -r --arg i "$item" '.counts[$i] // 0')
    [ "$after" -eq $((before + count)) ] \
        || fail "the inventory gained $((after - before)) of $item, expected $count"
    echo "  took $count x $item out of the result slot into inventory slot $dst" >&2
}

# One recipe, the way its file declares it: the input in the infusion slot, a full
# tank, the game's own ticks, then the product, the blood it cost and the input gone.
infuse() { # input output count cost ticks
    local input=$1 output=$2 count=$3 cost=$4 ticks=$5
    load_slot "$IX" 101 0 1 "$input"
    say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
    ctl wait 10 >/dev/null
    ctl wait $((ticks + 60)) >/dev/null
    infuser "$IX" 101 0
    [ "$IN_ITEM" = "empty" ] || fail "$input was not consumed (slot holds $IN_ITEM@$IN_COUNT)"
    [ "$OUT_ITEM" = "$output" ] || fail "$input became $OUT_ITEM, expected $output"
    [ "$OUT_COUNT" = "$count" ] || fail "$input made $OUT_COUNT of $output, expected $count"
    local want=$((TANK_CAPACITY - cost))
    [ "$TANK" = "$want" ] || fail "$input left $TANK mB in the tank, expected $want ($cost spent)"
    echo "  $input -> $output x$count for $cost mB in $ticks ticks" >&2
    take_output "$output" "$count"
}

# Break a machine in survival and keep what the break reported: `BREAK` is `ctl break`'s
# reply (`block`, `drops`, `picked_up`, `items_left_on_ground`), which is the server's own
# count of what the loot tables rolled.
break_survival() { # x y z block [tool]
    local x=$1 y=$2 z=$3 block=$4 tool=${5:-minecraft:diamond_pickaxe} held name attempt
    # A hostile mob between the player and the block eats the attack (measured
    # 2026-12-20: the reanimator break of run 50639487942 failed right after the
    # egg-spawned zombie); clear the zombies near the site first.
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:zombie,distance=..6]" >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
    for attempt in 1 2 3; do
        ctl command "execute in minecraft:the_end run tp @s $((x - 3)).5 101 $((z + 1)).5" >/dev/null
        ctl wait 6 >/dev/null
        held=$(ctl inventory | jq -r '.held.item // ""')
        [ "$held" = "$tool" ] || fail "the $tool is not in hand: '$held'"
        if BREAK=$(ctl break "$x" "$y" "$z"); then
            name=$(block_name "$x" "$y" "$z")
            [ "$name" = "minecraft:air" ] && break
        fi
        echo "  ctl break attempt $attempt did not land yet: $(tr -d '\n' <<<"${BREAK:-}" | cut -c1-240)" >&2
        ctl wait 10 >/dev/null
    done
    ctl wait 10 >/dev/null
    name=$(block_name "$x" "$y" "$z")
    [ "$name" = "minecraft:air" ] || fail "$block is still $name after mining"
    [ "$(jq -r --arg i "$block" '.drops[$i] // 0' <<<"$BREAK")" -ge 1 ] \
        || fail "the survival break of $block dropped nothing: $(jq -c '.drops' <<<"$BREAK")"
    echo "  break: $(jq -c '{block, drops, picked_up, items_left_on_ground}' <<<"$BREAK")" >&2
}

# `/data get entity @s SelectedItem`, waiting for the *new* reply: the chat is read newest
# first, and a fixed wait once read a stale line (the infuser's readout had the same fault).
# Sets `SELECTED_LINE` and `HELD_COMPONENTS` (the SNBT of the held stack's components).
selected_item_line() { # [what]
    local what=${1:-held} prev line i parsed
    prev=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'has the following entity data' || true)
    ctl command "data get entity @s SelectedItem" >/dev/null
    line=$prev
    for i in $(seq 1 25); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'has the following entity data' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /data get reply for the $what item"
    SELECTED_LINE=$line
    parsed=$(sed -n 's/.*entity data: \(.*\)$/\1/p' <<<"$line")
    [ -n "$parsed" ] || fail "the SelectedItem reply did not parse: $line"
    HELD_COMPONENTS=$parsed
    echo "  $what: $line" >&2
}

# Walk onto the drop, select it in the hotbar and read its components the way the server
# holds them: `minecraft:item`'s `components` in `ctl entities` is the *client's* mirror and
# does not carry a mod component (measured on this pin), so the hand is read with
# `/data get entity @s SelectedItem`.
pick_hold() { # x y z block
    local x=$1 y=$2 z=$3 block=$4 slot
    ctl collect 8 >/dev/null 2>&1 || true
    ctl wait 10 >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $x.5 101 $z.5" >/dev/null
    ctl wait 30 >/dev/null
    slot=$(ctl inventory | jq -r --arg i "$block" '[.hotbar[] | select(.item == $i) | .slot] | .[0] // ""')
    [ -n "$slot" ] || fail "the dropped $block was not picked up: $(ctl inventory | jq -c '.hotbar')"
    ctl select $((slot + 1)) >/dev/null
    ctl wait 6 >/dev/null
    selected_item_line "the dropped $block"
}

# Place the held item at a position, then check the block is there.
place_held() { # x y z block
    local x=$1 y=$2 z=$3 block=$4 aim reply name
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 101 $((z + 1)).5" >/dev/null
    ctl wait 6 >/dev/null
    aim=$(ctl look-at-block "$x" $((101 - 1)) "$z" up 2>&1) \
        || fail "cannot aim at the floor under $x,101,$z: $aim"
    reply=$(ctl place "$x" 101 "$z" --item "$block" 2>&1) \
        || fail "ctl place at $x,101,$z failed: $(tr -d '\n' <<<"$reply" | cut -c1-300)"
    ctl wait 8 >/dev/null
    name=$(block_name "$x" 101 "$z")
    [ "$name" = "$block" ] || fail "$block did not place at $x,101,$z (got '$name')"
}

# `/data get block X Y Z fluids[0].Amount`: the block entity's own saved amount, not the
# clamped value a readout would print. Sets `SAVED_MB`. A path reply prints
# `<x>, <y>, <z> has the following block data: <value>` (`commands.data.block.query`).
saved_tank() { # x y z
    local line
    ctl command "data get block $1 101 $3 fluids[0].Amount" >/dev/null
    ctl wait 10 >/dev/null
    line=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'has the following block data' || true)
    [ -n "$line" ] || fail "no data get reply for the tank at $1,101,$3: $(ctl messages 6 | jq -c '.chat')"
    SAVED_MB=$(sed -n 's/.*has the following block data: \(-\{0,1\}[0-9][0-9]*\)$/\1/p' <<<"$line")
    [ -n "$SAVED_MB" ] || fail "the data get reply did not parse: $line"
    echo "  $line" >&2
}

# `/data get block X Y Z Items[SLOT]`: the block entity's own saved stack with its components,
# which is the *server's* view of the item (a mod container saves its stacks under `Items`).
# Sets `SAVED_ITEM`. Waits for a reply newer than the previous one, as every readout does.
saved_item() { # x y z slot
    local slot=$4 prev line i
    prev=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'has the following block data' || true)
    ctl command "data get block $1 101 $3 Items[$slot]" >/dev/null
    line=$prev
    for i in $(seq 1 25); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'has the following block data' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] \
        || fail "no data get reply for Items[$slot] at $1,101,$3 (last: '${line}')"
    SAVED_ITEM=$line
    echo "  $line" >&2
}

# The player's main hand is genuinely empty, and the client knows it: `clear @s` alone leaves
# the client's own held stack stale, and a right-click with a stale stack sends no use packet
# at all (measured 2026-11-23, the probe's empty-hand click after a `clear`). Selecting an empty
# hotbar slot is the player action that syncs it.
empty_hand() {
    ctl command "clear @s" >/dev/null
    ctl wait 8 >/dev/null
    ctl select 2 >/dev/null
    ctl wait 8 >/dev/null
    local held
    held=$(ctl inventory | jq -r '.held.item // ""')
    [ -z "$held" ] || fail "the hand still holds $held after clearing it"
}

# `/evilcraft held`, waiting for the *new* reply: the chat is read newest first, so a fixed
# wait can read the previous readout (the infuser's readout had the same fault). Sets
# `HELD_BLOOD`. The budget is 12 s of ticks: a busy server once answered `/evilcraft held`
# five seconds late and a 5 s budget read the previous line (measured 2026-11-22).
held_blood() { # [what]
    local what=${1:-held} prev line i
    prev=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'Blood Extractor held' || true)
    say "evilcraft held"
    line=$prev
    for i in $(seq 1 60); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'Blood Extractor held' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /evilcraft held reply for the $what extractor"
    HELD_BLOOD=$(sed -n 's/.*held: \([0-9][0-9]*\)\/[0-9][0-9]* mB.*/\1/p' <<<"$line")
    [ -n "$HELD_BLOOD" ] || fail "the held line did not parse: $line"
    echo "  $line" >&2
}

# Carry a bow (hotbar 1), arrows (hotbar 2) and a Blood Extractor (hotbar 9), bow in hand.
arm_bow() {
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:bow 1" >/dev/null
    ctl command "item replace entity @s hotbar.1 with minecraft:arrow 32" >/dev/null
    ctl command "item replace entity @s hotbar.8 with $EXTRACTOR 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
    [ "$(ctl inventory | jq -r '.held.item')" = "minecraft:bow" ] \
        || fail "the bow is not in hand: $(ctl inventory | jq -r '.held.item')"
    # Resistance 5 (no damage) for the whole kill: the mob has AI and walks in, and a
    # survival player must not die to it mid-phase.
    ctl effect minecraft:resistance 120 4 >/dev/null 2>&1 || true
}

# One zombie at x,101,z, killed with the held bow: aim and fire until it is gone. The mob
# must have AI: `NoAI:1b` freezes it so completely that a projectile's damage never lands
# (measured on this pin: the same arrow kills an AI zombie and leaves a frozen one at 20 HP).
kill_with_bow() { # x z
    local x=$1 z=$2 i id zombies
    ctl command "execute in minecraft:the_end run tp @s $(( ${x%%.*} - 6 )).5 101 $(( ${z%%.*} + 0 )).5" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:zombie]" >/dev/null
    for i in $(seq 1 20); do
        zombies=$(ctl entities 20 minecraft:zombie | jq -r '.entities | length')
        [ "$zombies" = 0 ] && break
        ctl wait 4 >/dev/null
    done
    [ "$zombies" = 0 ] || fail "the arena still holds $zombies zombies, so the target is ambiguous"
    ctl summon minecraft:zombie "$x" 101 "$z" >/dev/null || fail "cannot summon a zombie at $x,101,$z"
    ctl wait 8 >/dev/null
    # Pin the target: an AI zombie walks during the draw and the arrows miss (measured
    # 2026-12-21, run 50779856411: eight arrows left it at 10.16 HP). Slowness keeps its
    # AI - a `NoAI` mob takes no projectile damage at this pin - while it stays in place.
    ctl command "execute in minecraft:the_end run effect give @e[type=minecraft:zombie,limit=1] minecraft:slowness 120 10 true" >/dev/null
    ctl wait 4 >/dev/null
    id=$(ctl entities 20 minecraft:zombie | jq -r '.entities[0].id // ""')
    [ -n "$id" ] || fail "the zombie is not among the entities: $(ctl entities 20 | jq -c '.entities[0:3]')"
    # A fresh zombie carries 20 HP: the readout prints it as `20.0`, so compare numerically.
    [ "$(ctl entities 20 minecraft:zombie | jq -r '.entities[0].health == 20')" = true ] \
        || fail "the summoned zombie has $(ctl entities 20 minecraft:zombie | jq -r '.entities[0].health') HP, expected a fresh 20"
    for i in $(seq 1 12); do
        id=$(ctl entities 20 minecraft:zombie | jq -r '.entities[0].id // ""')
        [ -n "$id" ] || break
        # Keep the target on the arena floor: a knockbacked zombie once left it and died
        # in the void credited to nobody (run 49681748267), and the centre cell did not
        # stop it (run 49874782313: the bow "killed" it, the extractor read 0).
        ctl command "execute in minecraft:the_end run tp @e[type=minecraft:zombie,limit=1] $x 101 $z" >/dev/null
        ctl look-at-entity "$id" >/dev/null 2>&1 || true
        ctl use-item --hold 1.2 >/dev/null 2>&1 || true
        ctl wait 10 >/dev/null
    done
    [ "$(ctl entities 20 minecraft:zombie | jq -r '.entities | length')" = 0 ] \
        || fail "the zombie survived twelve arrows: $(ctl entities 20 | jq -c '.entities[0:3]')"
    echo "  the carried bow killed the zombie at $x,101,$z" >&2
}

# `data get entity` on the newest arrow, waiting for the *new* reply (chat is newest first).
# Sets `ARROW_LINE`.
arrow_line() {
    local prev line i
    prev=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 '^Arrow has the following entity data' || true)
    ctl command "data get entity @e[type=minecraft:arrow,limit=1]" >/dev/null
    line=$prev
    for i in $(seq 1 25); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 '^Arrow has the following entity data' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /data get reply for the arrow"
    ARROW_LINE=$line
    echo "  $ARROW_LINE" >&2
}

# The previous package (0.2.3): the same bow kill must leave the extractor empty. That is the
# gap this slice closes — a build whose `mob_killed` hears melee, sweep and spear only never
# sees an arrow's kill.
old_leg() {
    echo "== the previous package (0.2.3): the same bow kill fills nothing =="
    [ -x "$OLD_GAME" ] || fail "OLD_GAME is not a game: '$OLD_GAME'"
    launch "$OLD_WORLD" "$OLD_GAME"
    arena
    arm_bow
    kill_with_bow 202.5 6.5
    ctl select 9 >/dev/null
    ctl wait 4 >/dev/null
    held_blood "0.2.3 package"
    [ "$HELD_BLOOD" = 0 ] \
        || fail "the 0.2.3 package filled the extractor with $HELD_BLOOD mB from a bow kill, so this leg does not show the gap"
    echo "  0.2.3: the same bow kill left the extractor at $HELD_BLOOD mB"
    ctl quit >/dev/null 2>&1 || true
    sleep 1
}

# The previous package (0.2.9): a save made before the extractor was unstackable (its item
# declared no `max_stack_size`), so it holds one stack of **two** extractors with the amount
# stored once — the state review finding 2 is about. The main launch continues this same
# world, so its first player tick resolves the stack (E2 asserts that).
legacy_leg() {
    echo "== the previous package (0.2.9): a save with one stack of two Blood Extractors =="
    [ -x "$LEGACY_GAME" ] || fail "LEGACY_GAME is not a game: '$LEGACY_GAME'"
    launch "$WORLD" "$LEGACY_GAME"
    # hotbar.0 holds a dirt block so the resolved stack's extra item cannot take the selected
    # slot (the stain E2 places from hotbar.0 must not overwrite the extractor's twin).
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:dirt 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl command "item replace entity @s hotbar.7 with $EXTRACTOR 2" >/dev/null \
        || fail "0.2.9 refused a stack of two extractors, so this leg cannot build the legacy save"
    ctl wait 6 >/dev/null
    ctl select 8 >/dev/null
    ctl wait 4 >/dev/null
    say "evilcraft held 4000"
    ctl wait 12 >/dev/null
    local slots count
    slots=$(ctl inventory | jq --arg i "$EXTRACTOR" '[.hotbar[], .main[] | select(.item == $i)] | length')
    count=$(ctl inventory | jq --arg i "$EXTRACTOR" '.counts[$i] // 0')
    [ "$slots" = 1 ] || fail "0.2.9 wrote $slots extractor slot(s), expected the one stack"
    [ "$count" = 2 ] || fail "0.2.9 wrote $count extractor(s), expected the stack of 2"
    held_blood "the 0.2.9 stack"
    [ "$HELD_BLOOD" = 4000 ] || fail "the 0.2.9 stack holds $HELD_BLOOD mB, expected 4,000"
    echo "  0.2.9 save: one stack of 2 extractors carrying 4,000 mB once" >&2
    ctl save >/dev/null 2>&1 || true
    ctl quit >/dev/null 2>&1 || true
    sleep 1
}

# The previous package (0.2.14): the same infuser on the same Nightly reads 10 of its 10
# recipe files, so phase AO's 12/12 is measured against a package that lacks the two
# undead-tree infusions. This is the readout's differential, not a parse of the log.
old14_leg() {
    echo "== the previous package (0.2.14): the infuser reads 10/10 recipes =="
    [ -x "$OLD14_GAME" ] || fail "OLD14_GAME is not a game: '$OLD14_GAME'"
    launch "$OLD14_WORLD" "$OLD14_GAME"
    arena
    place_chest "$IX" 101 0 "$INFUSER"
    infuser "$IX" 101 0
    [ "$CARRIED" = 10 ] || fail "0.2.14 claims $CARRIED recipes, expected 10"
    [ "$RECIPES" = "$CARRIED" ] \
        || fail "0.2.14 reads $RECIPES of its $CARRIED recipe files"
    echo "  0.2.14: $RECIPES/$CARRIED recipe files (no undead_sapling or reinforced_undead_planks)"
    ctl quit >/dev/null 2>&1 || true
    sleep 1
}

# The previous package (0.2.15): the same infuser on the same Nightly reads 12 of its 12
# recipe files, so phase AP's 13/13 is measured against a package that lacks the fermented
# spider-eye infusion. This is the readout's differential, not a parse of the log.
old15_leg() {
    echo "== the previous package (0.2.15): the infuser reads 12/12 recipes =="
    [ -x "$OLD15_GAME" ] || fail "OLD15_GAME is not a game: '$OLD15_GAME'"
    launch "$OLD15_WORLD" "$OLD15_GAME"
    arena
    place_chest "$IX" 101 0 "$INFUSER"
    infuser "$IX" 101 0
    [ "$CARRIED" = 12 ] || fail "0.2.15 claims $CARRIED recipes, expected 12"
    [ "$RECIPES" = "$CARRIED" ] \
        || fail "0.2.15 reads $RECIPES of its $CARRIED recipe files"
    echo "  0.2.15: $RECIPES/$CARRIED recipe files (no minecraft_fermented_spider_eye)"
    ctl quit >/dev/null 2>&1 || true
    sleep 1
}

echo "== launch (The End arena, content + native bundle) =="
if [ "$CONTROL" = 1 ]; then
    # The control: the whole scenario on the same Nightly **without** the package, where
    # the chest item never registers and the run must fail at phase A's first check.
    [ -n "$CONTROL_GAME" ] || { echo "CONTROL=1 needs CONTROL_GAME" >&2; exit 2; }
    GAME=$CONTROL_GAME
fi
if [ "$OLD" = 1 ]; then
    old_leg
fi
if [ "$LEGACY" = 1 ]; then
    legacy_leg
fi
if [ "$OLD14" = 1 ]; then
    old14_leg
fi
if [ "$OLD15" = 1 ]; then
    old15_leg
fi
launch
arena

ctl command "item replace entity @s hotbar.0 with $CHEST 1" >/dev/null
ctl wait 4 >/dev/null
ctl inventory | jq -e --arg i "$CHEST" '[.hotbar[], .main[] | select(.item == $i)] | length >= 1' >/dev/null \
    || fail "the chest item did not register: $(ctl inventory | jq -c '{hotbar,main}')"

echo "== A: a chest placed from its item is empty =="
place_chest "$SX" 101 0
info "$SX" 101 0
expect_tank 0
[ "$CAPACITY" = "$TANK_CAPACITY" ] || fail "the chest reports a $CAPACITY mB tank, expected $TANK_CAPACITY"
echo "  block $(block_name "$SX" 101 0), $TANK/$CAPACITY mB"

echo "== A2: the diagnostic answers only for a Blood Chest =="
# A vanilla chest with saved data (a custom name) is a block entity that carries data.
# The old readout answered it like a Blood Chest and printed a tank and slots; it must
# now say the block is not one, so the diagnostic cannot read another mod's container.
ctl command "execute in minecraft:the_end run setblock $X0 101 4 minecraft:chest" >/dev/null
ctl wait 4 >/dev/null
ctl command "data merge block $X0 101 4 {CustomName:'\"other\"'}" >/dev/null
ctl wait 4 >/dev/null
say "evilcraft info $X0 101 4"
ctl wait 12 >/dev/null
FOREIGN=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'Block Chest\|Blood Chest' || true)
case "$FOREIGN" in
    *"is not a Block Chest"*) echo "  a vanilla chest answers: $FOREIGN" ;;
    *) fail "the diagnostic answered a vanilla chest: '${FOREIGN}'" ;;
esac

echo "== B: an empty tank repairs nothing (the control) =="
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 2 >/dev/null
give_to "$SX" 101 0 minecraft:diamond_pickaxe
say "evilcraft damage $SX 101 0 0 250"
ctl wait 12 >/dev/null
info "$SX" 101 0
[ "${SLOT0_ITEM:-}" = "minecraft:diamond_pickaxe" ] || fail "slot 0 holds ${SLOT0_ITEM:-nothing}, expected the pickaxe"
[ "$SLOT0_DAMAGE" = 250 ] || fail "the harness did not damage the pickaxe (reads $SLOT0_DAMAGE)"
ctl wait 40 >/dev/null
info "$SX" 101 0
[ "$SLOT0_DAMAGE" = 250 ] || fail "an empty tank repaired the pickaxe to damage $SLOT0_DAMAGE"
expect_tank 0
echo "  after 40 ticks: damage still 250, tank 0/10000"

echo "== C: 1,000 mB repairs one damage a point every two ticks for 5 mB =="
say "evilcraft blood $SX 101 0 1000"
ctl wait 12 >/dev/null
info "$SX" 101 0
TANK_BEFORE=$TANK
DAMAGE_BEFORE=$SLOT0_DAMAGE
TICKS_START=$TIME
ctl wait 40 >/dev/null
info "$SX" 101 0
TICKS=$((TIME - TICKS_START))
[ "$TICKS" -gt 0 ] || fail "no ticks passed between the two reads"
CURED=$((DAMAGE_BEFORE - SLOT0_DAMAGE))
SPENT=$((TANK_BEFORE - TANK))
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the pickaxe was not repaired"
    CURED=0
fi
[ "$CURED" -gt 0 ] || fail "the pickaxe was not repaired in $TICKS ticks (damage $SLOT0_DAMAGE)"
[ "$SPENT" -eq $((MB_PER_DAMAGE * CURED)) ] \
    || fail "$CURED damage points cost $SPENT mB, expected $((MB_PER_DAMAGE * CURED)) (5 mB a point)"
[ "$CURED" -le $((TICKS / TICKS_PER_DAMAGE + 1)) ] \
    || fail "$CURED damage points in $TICKS ticks is faster than one a $TICKS_PER_DAMAGE ticks"
echo "  $TICKS ticks: damage $DAMAGE_BEFORE -> $SLOT0_DAMAGE ($CURED points), tank $TANK_BEFORE -> $TANK (-$SPENT mB)"

echo "== D: a chipped anvil becomes an anvil for 125 mB =="
# Park the repaired pickaxe first: a whole item is not repairable, so it cannot eat
# the anvil's blood between two reads.
say "evilcraft damage $SX 101 0 0 0"
say "evilcraft blood $SX 101 0 0"
ctl wait 12 >/dev/null
give_to "$SX" 101 0 minecraft:chipped_anvil
ctl wait 8 >/dev/null
info "$SX" 101 0
[ "${SLOT1_ITEM:-}" = "minecraft:chipped_anvil" ] || fail "slot 1 holds ${SLOT1_ITEM:-nothing}, expected the chipped anvil"
[ "$TANK" = 0 ] || fail "an empty tank changed the anvil (tank $TANK)"
echo "  an empty tank leaves the chipped anvil alone"
say "evilcraft blood $SX 101 0 125"
ctl wait 20 >/dev/null
info "$SX" 101 0
[ "${SLOT1_ITEM:-}" = "minecraft:anvil" ] || fail "the chipped anvil became ${SLOT1_ITEM:-nothing}, expected minecraft:anvil"
[ "$TANK" = 0 ] || fail "the anvil step left $TANK mB, expected 125 - 125 = 0"
echo "  chipped_anvil -> anvil, tank 125 -> 0 (one 125 mB step)"

echo "== D2: a stack of broken anvils is repaired whole, one price each (review finding 1) =="
# `AnvilRepairAction.repair` answers `new ItemStack(anvil)`, so upstream — and 0.2.7/0.2.8 —
# replaced a stack of N chipped anvils with **one** anvil and dropped its components. The port
# keeps the stack: N anvils for N x 125 mB, the custom name carried over, and a tank that
# cannot pay for all N leaves the stack alone. Anvils stack to 64 in vanilla, so this is a
# legal stack a player really has.
say "evilcraft blood $SX 101 0 0"
ctl wait 12 >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:chipped_anvil[minecraft:custom_name='\"Two anvils\"'] 2" >/dev/null
ctl wait 8 >/dev/null
open_menu "$SX" 101 0 11
put_in_slot 302 minecraft:chipped_anvil
ctl close >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
info "$SX" 101 0
[ "${SLOT2_ITEM:-}" = "minecraft:chipped_anvil" ] || fail "slot 2 holds ${SLOT2_ITEM:-nothing}, expected the anvil stack"
say "evilcraft blood $SX 101 0 125"
ctl wait 20 >/dev/null
info "$SX" 101 0
saved_item "$SX" 101 0 2
case "$SAVED_ITEM" in
    *"count: 2"*chipped_anvil*)
        echo "  125 mB: the stack of two chipped anvils is untouched" >&2 ;;
    *) fail "125 mB changed the anvil stack: '$SAVED_ITEM'" ;;
esac
[ "$TANK" = 125 ] || fail "the untouched stack left $TANK mB, expected the 125 the tank held"
say "evilcraft blood $SX 101 0 250"
ctl wait 20 >/dev/null
info "$SX" 101 0
saved_item "$SX" 101 0 2
ANVIL_COUNT=2
if [ "$SELFTEST" = anvil ]; then
    echo "(selftest=anvil: asserting the stack was replaced by one anvil)"
    ANVIL_COUNT=1
fi
case "$SAVED_ITEM" in
    *"count: $ANVIL_COUNT"*)
        echo "  two anvils for 250 mB: count $ANVIL_COUNT" >&2 ;;
    *) fail "the repaired stack holds $SAVED_ITEM, expected count $ANVIL_COUNT" ;;
esac
case "$SAVED_ITEM" in
    *'id: "minecraft:anvil"'*) ;;
    *) fail "the stack is not minecraft:anvil: '$SAVED_ITEM'" ;;
esac
case "$SAVED_ITEM" in
    *custom_name*Two\ anvils*) echo "  the custom name travelled with both anvils" >&2 ;;
    *) fail "the repaired anvils lost their custom name: '$SAVED_ITEM'" ;;
esac
[ "$TANK" = 0 ] || fail "two anvils cost $((250 - TANK)) mB, expected 2 x 125 = 250 (tank $TANK)"

echo "== D3: a damaged enchanted pickaxe is repaired, and keeps its enchantment =="
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe[minecraft:enchantments={\"minecraft:sharpness\":3}] 1" >/dev/null
ctl wait 8 >/dev/null
open_menu "$SX" 101 0 11
put_in_slot 303 minecraft:diamond_pickaxe
ctl close >/dev/null 2>&1 || true
ctl wait 6 >/dev/null
say "evilcraft damage $SX 101 0 3 250"
say "evilcraft blood $SX 101 0 1000"
ctl wait 12 >/dev/null
info "$SX" 101 0
D3_BEFORE=$SLOT3_DAMAGE
[ "${SLOT3_ITEM:-}" = "minecraft:diamond_pickaxe" ] || fail "slot 3 holds ${SLOT3_ITEM:-nothing}"
ctl wait 40 >/dev/null
info "$SX" 101 0
[ "${SLOT3_ITEM:-}" = "minecraft:diamond_pickaxe" ] \
    || fail "the pickaxe left slot 3 ($SLOT3_ITEM)"
[ "$SLOT3_DAMAGE" -lt "$D3_BEFORE" ] \
    || fail "the pickaxe was not repaired (damage $D3_BEFORE -> $SLOT3_DAMAGE)"
saved_item "$SX" 101 0 3
case "$SAVED_ITEM" in
    *"count: 1"*diamond_pickaxe*)
        echo "  one pickaxe, repaired from damage $D3_BEFORE to $SLOT3_DAMAGE" >&2 ;;
    *) fail "the repaired pickaxe's saved stack is '$SAVED_ITEM'" ;;
esac
case "$SAVED_ITEM" in
    *minecraft:enchantments*sharpness*)
        echo "  the enchantment survived the repair" >&2 ;;
    *) fail "the repair dropped the pickaxe's enchantment: '$SAVED_ITEM'" ;;
esac
# Park the repaired pickaxe: a whole item is not repairable, so it cannot spend the tank
# phase F measures between the kill's readout and the container slot's drain.
say "evilcraft damage $SX 101 0 3 0"
ctl wait 8 >/dev/null

if [ "$LEGACY" = 1 ]; then
echo "== E2: a legacy stack of two extractors is split before any drain (review finding 2) =="
# The extractor is unstackable now (`max_stack_size = 1`), but a save made before that fix —
# written by the 0.2.9 package in `legacy_leg` — holds one stack of N with the amount stored
# **once**. The rule: the first extractor keeps the whole amount, the rest are empty and handed
# back, so both the blood and the item count are conserved. A crouching click then fills one
# extractor and cannot write onto the other.
EX2=$((X0 + 4))
EZ2=4
LEGACY_SLOTS=$(ctl inventory | jq --arg i "$EXTRACTOR" '[.hotbar[], .main[] | select(.item == $i)] | length')
LEGACY_ITEMS=$(ctl inventory | jq --arg i "$EXTRACTOR" '.counts[$i] // 0')
if [ "$SELFTEST" = extractor ]; then
    echo "(selftest=extractor: asserting the legacy stack was not split)"
    LEGACY_SLOTS=1
fi
[ "$LEGACY_SLOTS" = 2 ] \
    || fail "the legacy stack reads as $LEGACY_SLOTS extractor slot(s), expected the split's 2 (inventory: $(ctl inventory | jq -c '.hotbar'))"
[ "$LEGACY_ITEMS" = 2 ] \
    || fail "the inventory holds $LEGACY_ITEMS extractor item(s), expected the 2 the stack had"
echo "  the 0.2.9 stack of two resolved into $LEGACY_SLOTS single extractors ($LEGACY_ITEMS items)" >&2
ctl select 8 >/dev/null
ctl wait 4 >/dev/null
held_blood "the first extractor"
[ "$HELD_BLOOD" = 4000 ] \
    || fail "the first extractor holds $HELD_BLOOD mB, expected the stack's whole 4,000"
ctl select 2 >/dev/null
ctl wait 4 >/dev/null
held_blood "the second extractor"
[ "$HELD_BLOOD" = 0 ] \
    || fail "the second extractor holds $HELD_BLOOD mB, expected the split's 0"
# The stain goes down after the split (place_stain writes hotbar.0, which holds a dirt block,
# so neither extractor is disturbed), then the crouching click with the filled one.
say "evilcraft blood $EX2 101 $EZ2 0"
ctl wait 8 >/dev/null
place_stain "$EX2" 101 "$EZ2"
say "evilcraft blood $EX2 101 $EZ2 3500"
ctl wait 12 >/dev/null
ctl select 8 >/dev/null
ctl wait 4 >/dev/null
crouch_click "$EX2" 101 "$EZ2" .03 "$STAIN"
stain "$EX2" 101 "$EZ2"
[ "$TANK" = 2500 ] || fail "the stain holds $TANK mB after the draw, expected 3500 - 1000 = 2500"
held_blood "the poured extractor"
[ "$HELD_BLOOD" = 5000 ] || fail "the held extractor holds $HELD_BLOOD mB, expected its 5,000"
ctl select 2 >/dev/null
ctl wait 4 >/dev/null
held_blood "the other extractor"
[ "$HELD_BLOOD" = 0 ] \
    || fail "the drain wrote $HELD_BLOOD mB onto the second extractor, expected 0"
echo "  the crouching click drew 1,000 mB into one extractor (4,000 -> 5,000); the other still holds 0 mB"
ctl command "execute in minecraft:the_end run setblock $EX2 101 $EZ2 minecraft:air" >/dev/null
else
# Without the 0.2.9 export beside GAME (the hosted layout) there is no legacy stack to
# split: E2 is a previous-package leg, skipped with the legacy_leg that writes its save.
echo "== E2: skipped (no legacy 0.2.9 export beside GAME; hosted layout) =="
fi

echo "== E: a player kill fills a carried Blood Extractor =="
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.8 with $EXTRACTOR 1" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_sword 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 6.5" >/dev/null
ctl wait 6 >/dev/null
# One block east, on the floor, frozen: a wandering mob walks off the arena and
# dies to the void, which is not a player kill and would prove nothing.
ctl summon minecraft:zombie $((X0 + 1)) 101 6 >/dev/null || fail "cannot summon a zombie"
ctl wait 8 >/dev/null
ctl command "execute in minecraft:the_end run data merge entity @e[type=minecraft:zombie,limit=1] {NoAI:1b}" >/dev/null
ctl wait 4 >/dev/null
ZOMBIES=$(ctl entities 12 minecraft:zombie | jq -r '.entities | length')
[ "$ZOMBIES" = 1 ] || fail "the arena holds $ZOMBIES zombies after the summon, expected 1: $(ctl entities 12 | jq -c '.entities[0:3]')"
ZID=$(ctl entities 12 minecraft:zombie | jq -r '.entities[0].id // ""' 2>/dev/null || true)
[ -n "$ZID" ] || fail "the zombie is not among the entities: $(ctl entities 12 | jq -c '.entities[0:3]')"
ctl look-at-entity "$ZID" >/dev/null || fail "cannot face the zombie"
for _ in $(seq 1 8); do
    ctl attack "$ZID" >/dev/null 2>&1 || true
    ctl wait 12 >/dev/null
    if [ "$(ctl entities 12 minecraft:zombie | jq -r '.entities | length')" = 0 ]; then break; fi
done
[ "$(ctl entities 12 minecraft:zombie | jq -r '.entities | length')" = 0 ] \
    || fail "the zombie survived eight blows: $(ctl entities 12 | jq -c '.entities[0:3]')"
ctl select 9 >/dev/null
ctl wait 6 >/dev/null
say "evilcraft held"
ctl wait 12 >/dev/null
HELD_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'Blood Extractor held' || true)
[ -n "$HELD_LINE" ] || fail "no /evilcraft held reply after the kill"
HELD_BLOOD=$(sed -n 's/.*held: \([0-9][0-9]*\)\/[0-9][0-9]* mB.*/\1/p' <<<"$HELD_LINE")
[ -n "$HELD_BLOOD" ] || fail "the held line did not parse: $HELD_LINE"
[ "$HELD_BLOOD" -ge 100 ] || fail "a 20 HP zombie gave $HELD_BLOOD mB, expected at least 100"
[ "$HELD_BLOOD" -le 799 ] || fail "a 20 HP zombie gave $HELD_BLOOD mB, expected at most 799"
echo "  $HELD_LINE"

echo "== F: the extractor in the container slot empties into the tank =="
say "evilcraft blood $SX 101 0 0"
ctl wait 12 >/dev/null
info "$SX" 101 0
expect_tank 0
open_menu "$SX" 101 0 11
put_in_slot 310 "$EXTRACTOR"
ctl close >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
info "$SX" 101 0
[ "${CONTAINER_ITEM:-}" = "$EXTRACTOR" ] || fail "the container slot holds ${CONTAINER_ITEM:-nothing}, expected the extractor"
[ "$TANK" = "$HELD_BLOOD" ] || fail "the tank holds $TANK mB, expected the extractor's $HELD_BLOOD"
[ "${CONTAINER_BLOOD:-}" = 0 ] || fail "the extractor still holds ${CONTAINER_BLOOD} mB after emptying"
echo "  extractor $HELD_BLOOD mB -> tank $TANK mB, extractor $CONTAINER_BLOOD mB"

echo "== H: the Blood Infuser's own recipe files load, and an unknown id is refused =="
place_chest "$IX" 101 0 "$INFUSER"
infuser "$IX" 101 0
[ "$TANK" = 0 ] || fail "a fresh infuser holds $TANK mB, expected 0"
[ "$TIER" = 0 ] || fail "a fresh infuser is tier $TIER, expected 0"
# The jar's ten `convenience/` infusions, `base/blook`, `base/undead_sapling`,
# `base/reinforced_undead_planks`, the three waxed-coal/potash convenience files
# (0.2.17), the three files carried in 0.2.18 (`base/bloody_cobblestone`,
# `base/corrupted_tear`, `core/promise_acceptor_iron`), `base/dark_power_gem`
# (0.2.20) and the four `core/bowl_of_promises_tier0..3` files (0.2.21) — 24 as of
# 0.2.21 — and the
# machine reads every one of them (`recipes_of_type`). The
# 0.2.14/0.2.15 legs at the start of the default run read 10/10 and 12/12.
[ "$CARRIED" = 26 ] || fail "the package claims $CARRIED carried recipes, expected 26"
[ "$RECIPES" = "$CARRIED" ] || fail "the infuser reads $RECIPES of its $CARRIED recipe files, so the recipe type did not load"
[ "$OUT_ITEM" = "empty" ] || fail "a fresh infuser holds $OUT_ITEM in its result slot"
echo "  block $(block_name "$IX" 101 0), $RECIPES/$CARRIED recipe files in force"
# An unknown id is refused rather than written as a nameless stack.
say "evilcraft load $IX 101 0 1 evilcraft:no_such_item"
ctl wait 12 >/dev/null
UNKNOWN=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'not an item this game has' || true)
[ -n "$UNKNOWN" ] || fail "an unknown item id was accepted: $(ctl messages 12 | jq -r '.chat[]' | tail -3)"
echo "  $UNKNOWN"

echo "== I: a tier-3 recipe waits for a tier-3 machine (the tier gate) =="
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
say "evilcraft load $IX 101 0 1 minecraft:bone"
ctl wait 560 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 0 ] || fail "the machine is tier $TIER before a promise"
[ "$IN_ITEM" = "minecraft:bone" ] || fail "the bone left the infusion slot ($IN_ITEM)"
[ "$OUT_ITEM" = "empty" ] || fail "a tier-0 machine infused the bone into $OUT_ITEM"
[ "$PROGRESS" = 0 ] || fail "a tier-0 machine sits at progress $PROGRESS"
[ "$TANK" = "$TANK_CAPACITY" ] || fail "a tier-0 machine spent $((TANK_CAPACITY - TANK)) mB"
echo "  560 ticks at tier 0: the bone is untouched, no product, $TANK mB left"

echo "== J: the menu's seven slots, and the promise that tiers the machine =="
ctl command "item replace entity @s hotbar.7 with $PROMISE 1" >/dev/null
ctl wait 4 >/dev/null
open_menu "$IX" 101 0 7
put_in_slot 303 "$PROMISE"
ctl close >/dev/null 2>&1 || true
ctl wait 12 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 3 ] || fail "the promise in the upgrade slot left the machine at tier $TIER"
echo "  the menu lists 7 slots; a Promise of Tenacity III in slot 303 makes the machine tier 3"

echo "== K: the bone is infused into a blaze rod for 2,500 mB in 500 ticks =="
TANK_BEFORE=$TANK
ctl wait 560 >/dev/null
infuser "$IX" 101 0
PRODUCED=1
if [ "$SELFTEST" = infuser ]; then
    echo "(selftest=infuser: asserting the bone was not infused)"
    PRODUCED=0
fi
[ "$PRODUCED" = 1 ] || fail "the bone was not infused into a blaze rod (out $OUT_ITEM, in $IN_ITEM, tank $TANK)"
[ "$OUT_ITEM" = "minecraft:blaze_rod" ] || fail "the bone became $OUT_ITEM, expected a blaze rod"
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT blaze rods, expected 1"
[ "$IN_ITEM" = "empty" ] || fail "the bone survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = "$((TANK_BEFORE - 2500))" ] \
    || fail "the infusion left $TANK mB, expected $((TANK_BEFORE - 2500)) (2,500 mB spent)"
echo "  500 ticks: tank $TANK_BEFORE -> $TANK mB, one blaze rod for one bone"
take_output minecraft:blaze_rod 1

echo "== L: every other carried recipe is crafted the way its file declares =="
infuse minecraft:wheat_seeds minecraft:nether_wart 1 5000 1000
infuse minecraft:sand minecraft:soul_sand 1 2500 1000
infuse minecraft:dirt minecraft:grass_block 1 350 300
infuse minecraft:cobblestone minecraft:netherrack 1 500 500
infuse minecraft:rotten_flesh minecraft:spider_eye 8 375 500
infuse minecraft:brown_mushroom minecraft:red_mushroom 1 2000 150
infuse minecraft:skeleton_skull minecraft:zombie_head 1 1000 500
infuse minecraft:zombie_head minecraft:creeper_head 1 5000 1000
# The Blook: `data/evilcraft/recipe/blood_infuser/base/blook.json`, the jar's own recipe (a
# Book and 500 mB for a Blook in 500 ticks at tier 1). It is also the recipe whose keys this
# package has to resolve: its product is an item the package itself registers.
infuse minecraft:book evilcraft:blook 1 500 500

echo "== AO: the two undead-tree infusions (the loop 0.2.14 opened) =="
# The readout is the proof that all sixteen files are in force, not just that they decode.
infuser "$IX" 101 0
[ "$CARRIED" = 26 ] || fail "the package claims $CARRIED carried recipes, expected 26"
[ "$RECIPES" = "$CARRIED" ] \
    || fail "the infuser reads $RECIPES of its $CARRIED recipe files, so the recipe type did not load"
echo "  infuser reads $RECIPES/$CARRIED recipe files (the two undead-tree files included)"

# `base/undead_sapling.json` has no `tier`, so upstream reads it as 0. Clear the promise
# phase J left in the first upgrade slot (internal slot 3, menu slot 303).
load_slot "$IX" 101 0 3 empty
ctl wait 12 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 0 ] || fail "clearing the promise left the machine at tier $TIER, expected 0"
load_slot "$IX" 101 0 1 minecraft:dead_bush
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 280 >/dev/null
infuser "$IX" 101 0
SAPLING_WANT=evilcraft:undead_sapling
[ "$OUT_ITEM" = "$SAPLING_WANT" ] \
    || fail "a dead bush became $OUT_ITEM at tier 0, expected $SAPLING_WANT"
if [ "$SELFTEST" = undeadinfuse ]; then
    echo "  SELFTEST: asserting the dead bush was not infused (this must fail)"
    [ "$OUT_ITEM" != "$SAPLING_WANT" ] \
        || fail "SELFTEST flipped: the dead bush became $SAPLING_WANT, as it should"
fi
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT saplings, expected 1"
[ "$IN_ITEM" = empty ] || fail "the dead bush survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = $((TANK_CAPACITY - 800)) ] \
    || fail "the sapling left $TANK mB, expected $((TANK_CAPACITY - 800)) (800 mB spent)"
echo "  tier 0: dead_bush -> undead_sapling@1 for 800 mB in 200 ticks, tank $TANK"
take_output evilcraft:undead_sapling 1

# `base/reinforced_undead_planks.json` declares tier 2: the same machine at tier 0 must
# refuse it (the tier gate's differential), then do it once a tier-3 promise is in.
load_slot "$IX" 101 0 1 evilcraft:undead_planks
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 330 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 0 ] || fail "the machine is tier $TIER before the promise"
[ "$IN_ITEM" = evilcraft:undead_planks ] || fail "tier 0 consumed the planks ($IN_ITEM@$IN_COUNT)"
[ "$OUT_ITEM" = empty ] || fail "tier 0 made $OUT_ITEM from undead planks"
[ "$TANK" = "$TANK_CAPACITY" ] || fail "tier 0 spent $((TANK_CAPACITY - TANK)) mB"
echo "  330 ticks at tier 0: the planks are untouched, no product, $TANK mB left"

load_slot "$IX" 101 0 3 "$PROMISE"
ctl wait 12 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 3 ] || fail "the tier-3 promise left the machine at tier $TIER"
ctl wait 330 >/dev/null
infuser "$IX" 101 0
[ "$OUT_ITEM" = evilcraft:reinforced_undead_planks ] \
    || fail "the planks became $OUT_ITEM at tier 3, expected evilcraft:reinforced_undead_planks"
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT reinforced planks, expected 1"
[ "$IN_ITEM" = empty ] || fail "the undead planks survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = $((TANK_CAPACITY - 1000)) ] \
    || fail "the infusion left $TANK mB, expected $((TANK_CAPACITY - 1000)) (1,000 mB spent)"
echo "  tier 3: undead_planks -> reinforced_undead_planks@1 for 1,000 mB in 250 ticks, tank $TANK"
take_output evilcraft:reinforced_undead_planks 1

echo "== AP: a spider eye is infused for 1,500 mB over 500 ticks at tier 2 =="
# `convenience/minecraft_fermented_spider_eye.json` is the 13th carried file: both ids are
# vanilla, so it is the cheapest remaining recipe that passes the carried-id gate. Clear the
# promise AO left in the first upgrade slot (internal slot 3, menu slot 303) for the tier gate.
load_slot "$IX" 101 0 3 empty
load_slot "$IX" 101 0 1 minecraft:spider_eye
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 560 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 0 ] || fail "clearing the promise left the machine at tier $TIER, expected 0"
[ "$IN_ITEM" = minecraft:spider_eye ] \
    || fail "tier 0 consumed the spider eye ($IN_ITEM@$IN_COUNT)"
[ "$OUT_ITEM" = empty ] || fail "tier 0 made $OUT_ITEM from a spider eye"
[ "$TANK" = "$TANK_CAPACITY" ] \
    || fail "tier 0 spent $((TANK_CAPACITY - TANK)) mB on the spider eye"
echo "  560 ticks at tier 0: the spider eye is untouched, no product, $TANK mB left"
# The same input on a tier-2 machine (the file's declared tier) makes one fermented eye for
# exactly the file's 1,500 mB over its 500 ticks. A tier-2 promise is the machine's surface.
load_slot "$IX" 101 0 3 evilcraft:promise_tier_2
ctl wait 12 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 2 ] || fail "the tier-2 promise left the machine at tier $TIER"
TANK_BEFORE=$TANK
ctl wait 560 >/dev/null
infuser "$IX" 101 0
EYE_WANT=minecraft:fermented_spider_eye
[ "$OUT_ITEM" = "$EYE_WANT" ] \
    || fail "a spider eye became $OUT_ITEM at tier 2, expected $EYE_WANT"
if [ "$SELFTEST" = fermented ]; then
    echo "  SELFTEST: asserting the spider eye was not infused (this must fail)"
    [ "$OUT_ITEM" != "$EYE_WANT" ] \
        || fail "SELFTEST flipped: the spider eye became $EYE_WANT, as it should"
fi
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT fermented eyes, expected 1"
[ "$IN_ITEM" = empty ] || fail "the spider eye survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = "$((TANK_BEFORE - 1500))" ] \
    || fail "the infusion left $TANK mB, expected $((TANK_BEFORE - 1500)) (1,500 mB spent)"
echo "  tier 2: spider_eye -> fermented_spider_eye@1 for 1,500 mB in 500 ticks, tank $TANK"
take_output minecraft:fermented_spider_eye 1

echo "== AQ: a coal is waxed for 375 mB in 100 ticks at tier 1 (the tag-keyed file) =="
# `convenience/evilcraft_blood_waxed_coal.json` names a **tag** as its input
# (`#minecraft:coals`), not an item: the one carried file whose match is the game's tag
# answer. That is also the assertion that can fail — a machine that matched by name
# would infuse nothing, because the recipe's `input` is empty.
load_slot "$IX" 101 0 3 empty
load_slot "$IX" 101 0 1 minecraft:coal
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 240 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 0 ] || fail "the machine is tier $TIER before the promise, expected 0"
[ "$IN_ITEM" = minecraft:coal ] || fail "tier 0 consumed the coal ($IN_ITEM@$IN_COUNT)"
[ "$OUT_ITEM" = empty ] || fail "tier 0 made $OUT_ITEM from coal"
[ "$TANK" = "$TANK_CAPACITY" ] || fail "tier 0 spent $((TANK_CAPACITY - TANK)) mB on coal"
echo "  240 ticks at tier 0: the coal is untouched, no product, $TANK mB left"
# The same coal on a tier-1 machine: the file's declared tier. The tag match is what
# makes this an infusion at all.
load_slot "$IX" 101 0 3 evilcraft:promise_tier_1
ctl wait 12 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 1 ] || fail "the tier-1 promise left the machine at tier $TIER"
TANK_BEFORE=$TANK
ctl wait 140 >/dev/null
infuser "$IX" 101 0
COAL_WANT=evilcraft:blood_waxed_coal
[ "$OUT_ITEM" = "$COAL_WANT" ] \
    || fail "a coal became $OUT_ITEM at tier 1, expected $COAL_WANT (the #minecraft:coals tag match)"
if [ "$SELFTEST" = waxed ]; then
    echo "  SELFTEST: asserting the coal was not infused (this must fail)"
    [ "$OUT_ITEM" != "$COAL_WANT" ] \
        || fail "SELFTEST flipped: the coal became $COAL_WANT, as it should"
fi
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT waxed coals, expected 1"
[ "$IN_ITEM" = empty ] || fail "the coal survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = "$((TANK_BEFORE - 375))" ] \
    || fail "the infusion left $TANK mB, expected $((TANK_BEFORE - 375)) (375 mB spent)"
echo "  tier 1: coal (a #minecraft:coals member) -> blood_waxed_coal@1 for 375 mB in 100 ticks, tank $TANK"
take_output evilcraft:blood_waxed_coal 1
# The differential: a stick is not a `#minecraft:coals` member, so the same file refuses
# it at the same tier — the tag is consulted, not just the tier.
load_slot "$IX" 101 0 1 minecraft:stick
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 240 >/dev/null
infuser "$IX" 101 0
[ "$IN_ITEM" = minecraft:stick ] || fail "a stick was consumed ($IN_ITEM@$IN_COUNT)"
[ "$OUT_ITEM" = empty ] || fail "a stick was infused into $OUT_ITEM"
[ "$TANK" = "$TANK_CAPACITY" ] || fail "a stick spent $((TANK_CAPACITY - TANK)) mB"
echo "  240 ticks at tier 1: a stick is not a #minecraft:coals member, nothing infused, $TANK mB left"
load_slot "$IX" 101 0 1 empty
load_slot "$IX" 101 0 3 empty

echo "== AR: a ghast tear is corrupted for 10,000 mB over 500 ticks at tier 3 =="
# `base/corrupted_tear.json` (0.2.18): both ids are vanilla/registered, the cost is
# exactly a full tank. Tier 0 is the differential; SELFTEST=corrupted inverts AR's
# own output equality.
load_slot "$IX" 101 0 3 empty
load_slot "$IX" 101 0 1 minecraft:ghast_tear
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 560 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 0 ] || fail "clearing the promise left the machine at tier $TIER, expected 0"
[ "$IN_ITEM" = minecraft:ghast_tear ] \
    || fail "tier 0 consumed the ghast tear ($IN_ITEM@$IN_COUNT)"
[ "$OUT_ITEM" = empty ] || fail "tier 0 made $OUT_ITEM from a ghast tear"
[ "$TANK" = "$TANK_CAPACITY" ] \
    || fail "tier 0 spent $((TANK_CAPACITY - TANK)) mB on the ghast tear"
echo "  560 ticks at tier 0: the ghast tear is untouched, no product, $TANK mB left"
load_slot "$IX" 101 0 3 evilcraft:promise_tier_3
ctl wait 12 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 3 ] || fail "the tier-3 promise left the machine at tier $TIER"
TANK_BEFORE=$TANK
ctl wait 560 >/dev/null
infuser "$IX" 101 0
TEAR_WANT=evilcraft:corrupted_tear
[ "$OUT_ITEM" = "$TEAR_WANT" ] \
    || fail "a ghast tear became $OUT_ITEM at tier 3, expected $TEAR_WANT"
if [ "$SELFTEST" = corrupted ]; then
    echo "  SELFTEST: asserting the ghast tear was not corrupted (this must fail)"
    [ "$OUT_ITEM" != "$TEAR_WANT" ] \
        || fail "SELFTEST flipped: the ghast tear became $TEAR_WANT, as it should"
fi
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT corrupted tears, expected 1"
[ "$IN_ITEM" = empty ] || fail "the ghast tear survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = "$((TANK_BEFORE - 10000))" ] \
    || fail "the infusion left $TANK mB, expected $((TANK_BEFORE - 10000)) (10,000 mB spent)"
echo "  tier 3: ghast_tear -> corrupted_tear@1 for 10,000 mB in 500 ticks, tank $TANK"
take_output evilcraft:corrupted_tear 1

echo "== AS: a mossy cobblestone becomes bloody cobblestone for 500 mB in 250 ticks at tier 0 =="
# `base/bloody_cobblestone.json` (0.2.18) has no tier field, so a promise-less machine
# runs it; plain cobblestone is the differential (the file names mossy). The product is
# a block: it is placed and read back, as AM places the undead log.
load_slot "$IX" 101 0 3 empty
load_slot "$IX" 101 0 1 minecraft:cobblestone
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 300 >/dev/null
infuser "$IX" 101 0
[ "$IN_ITEM" = minecraft:cobblestone ] || fail "plain cobblestone was consumed ($IN_ITEM@$IN_COUNT)"
[ "$OUT_ITEM" = empty ] || fail "plain cobblestone was infused into $OUT_ITEM"
[ "$TANK" = "$TANK_CAPACITY" ] || fail "plain cobblestone spent $((TANK_CAPACITY - TANK)) mB"
echo "  300 ticks at tier 0: plain cobblestone is untouched, no product, $TANK mB left"
load_slot "$IX" 101 0 1 minecraft:mossy_cobblestone
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 12 >/dev/null
infuser "$IX" 101 0
TANK_BEFORE=$TANK
ctl wait 300 >/dev/null
infuser "$IX" 101 0
BLOODY_WANT=evilcraft:bloody_cobblestone
[ "$OUT_ITEM" = "$BLOODY_WANT" ] \
    || fail "a mossy cobblestone became $OUT_ITEM at tier 0, expected $BLOODY_WANT"
if [ "$SELFTEST" = bloody ]; then
    echo "  SELFTEST: asserting the mossy cobblestone was not infused (this must fail)"
    [ "$OUT_ITEM" != "$BLOODY_WANT" ] \
        || fail "SELFTEST flipped: the mossy cobblestone became $BLOODY_WANT, as it should"
fi
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT bloody cobblestone, expected 1"
[ "$IN_ITEM" = empty ] || fail "the mossy cobblestone survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = "$((TANK_BEFORE - 500))" ] \
    || fail "the infusion left $TANK mB, expected $((TANK_BEFORE - 500)) (500 mB spent)"
echo "  tier 0: mossy_cobblestone -> bloody_cobblestone@1 for 500 mB in 250 ticks, tank $TANK"
take_output evilcraft:bloody_cobblestone 1
# `ctl place` takes the item from the hotbar; the taken output sits in the main
# inventory, so put the block in hand the way AM's second log is given.
ctl command "item replace entity @s hotbar.0 with $BLOODY_WANT 1" >/dev/null
ctl wait 4 >/dev/null
# Cell west of the infuser, in the arena chunk the scenario already loaded (a cell in
# the next chunk east read "no visible face": its floor setblock landed before the
# chunk loaded). Teleport first so the chunk is in, then set the floor.
BLOODY_X=$((IX - 2)); BLOODY_Y=101; BLOODY_Z=0
ctl command "execute in minecraft:the_end run tp @s $BLOODY_X.5 101 $((BLOODY_Z + 2)).5" >/dev/null
ctl wait 10 >/dev/null
ctl command "execute in minecraft:the_end run setblock $BLOODY_X 100 $BLOODY_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $BLOODY_X $BLOODY_Y $BLOODY_Z minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block "$BLOODY_X" 100 "$BLOODY_Z" up >/dev/null 2>&1 || true
reply=$(ctl place "$BLOODY_X" "$BLOODY_Y" "$BLOODY_Z" --item "$BLOODY_WANT" 2>&1) \
    || fail "ctl place $BLOODY_WANT failed: $(tr -d '\n' <<<"$reply" | cut -c1-200)"
ctl wait 10 >/dev/null
BLOODY_NAME=$(block_name "$BLOODY_X" "$BLOODY_Y" "$BLOODY_Z")
echo "  placed at $BLOODY_X,$BLOODY_Y,$BLOODY_Z: name '$BLOODY_NAME'"
[ "$BLOODY_NAME" = "$BLOODY_WANT" ] || fail "the placed block is '$BLOODY_NAME', expected $BLOODY_WANT"

echo "== AT: an iron block becomes an iron promise acceptor for 10,000 mB over 500 ticks at tier 0 =="
# `core/promise_acceptor_iron.json` (0.2.18): the one acceptor file that fits the tank.
# Gold (40,000 mB) and diamond (160,000 mB) stay uncarried. SELFTEST=acceptor inverts AT.
load_slot "$IX" 101 0 1 minecraft:iron_block
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 12 >/dev/null
infuser "$IX" 101 0
TANK_BEFORE=$TANK
ctl wait 560 >/dev/null
infuser "$IX" 101 0
ACC_WANT=evilcraft:promise_acceptor_iron
[ "$OUT_ITEM" = "$ACC_WANT" ] \
    || fail "an iron block became $OUT_ITEM at tier 0, expected $ACC_WANT"
if [ "$SELFTEST" = acceptor ]; then
    echo "  SELFTEST: asserting the iron block was not infused (this must fail)"
    [ "$OUT_ITEM" != "$ACC_WANT" ] \
        || fail "SELFTEST flipped: the iron block became $ACC_WANT, as it should"
fi
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT iron acceptors, expected 1"
[ "$IN_ITEM" = empty ] || fail "the iron block survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = "$((TANK_BEFORE - 10000))" ] \
    || fail "the infusion left $TANK mB, expected $((TANK_BEFORE - 10000)) (10,000 mB spent)"
echo "  tier 0: iron_block -> promise_acceptor_iron@1 for 10,000 mB in 500 ticks, tank $TANK"
take_output evilcraft:promise_acceptor_iron 1
load_slot "$IX" 101 0 1 empty
load_slot "$IX" 101 0 3 empty

echo "== M: the container slot empties a filled extractor into the tank =="
say "evilcraft blood $IX 101 0 0"
ctl wait 12 >/dev/null
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.8 with $EXTRACTOR 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 9 >/dev/null
ctl wait 2 >/dev/null
say "evilcraft held 1000"
ctl wait 12 >/dev/null
HELD_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'Blood Extractor held' || true)
HELD=$(sed -n 's/.*held: \([0-9][0-9]*\)\/[0-9][0-9]* mB.*/\1/p' <<<"$HELD_LINE")
[ "$HELD" = 1000 ] || fail "the held extractor holds $HELD mB, expected 1,000"
open_menu "$IX" 101 0 7
put_in_slot 300 "$EXTRACTOR"
ctl close >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
infuser "$IX" 101 0
[ "$TANK" = 1000 ] || fail "the container slot moved $TANK mB into the tank, expected 1,000"
[ "$CONT_ITEM" = "$EXTRACTOR" ] || fail "the container slot holds $CONT_ITEM, expected the extractor"
[ "$CONT_BLOOD" = 0 ] || fail "the extractor still holds $CONT_BLOOD mB"
echo "  extractor 1,000 mB -> tank $TANK mB, extractor $CONT_BLOOD mB"

echo "== N: both machines break into themselves (loot tables and the mineable tag) =="
# In creative a broken block drops nothing (vanilla drops nothing for a creative
# player), so this phase drops to survival: the block's own loot table and its
# `minecraft:mineable/pickaxe` membership (the jar's tag) are what have to answer.
# Fresh blocks, so the machines above keep their promise, extractor and blood.
# A creative player's break drops nothing, so this phase is survival: wait for the
# game's own confirmation before believing a break.
ctl command "gamemode survival @s" >/dev/null
for _ in $(seq 1 10); do
    ctl wait 4 >/dev/null
    ctl messages 6 | jq -r '.chat[]' | grep -qi 'survival mode' && break
done
ctl messages 6 | jq -r '.chat[]' | grep -qi 'survival mode' \
    || fail "the game did not put the player in survival: $(ctl messages 4 | jq -c '.chat')"
IX2=$((IX + 2))
CX2=$((X0 + 4))
place_chest "$IX2" 101 0 "$INFUSER"
place_chest "$CX2" 101 2 "$CHEST"
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
break_into() { # x y z block
    local x=$1 y=$2 z=$3 block=$4 name held before after drops picked broken
    ctl command "execute in minecraft:the_end run tp @s $((x - 3)).5 101 $((z + 1)).5" >/dev/null
    ctl wait 6 >/dev/null
    held=$(ctl inventory | jq -r '.held.item // ""')
    [ "$held" = "minecraft:diamond_pickaxe" ] || fail "the pickaxe is not in hand: '$held'"
    before=$(ctl inventory | jq -r --arg i "$block" '.counts[$i] // 0')
    broken=$(ctl break "$x" "$y" "$z") || fail "$block did not break"
    ctl wait 12 >/dev/null
    name=$(block_name "$x" "$y" "$z")
    [ "$name" = "minecraft:air" ] || fail "$block is still $name after mining"
    # The break's own reply is the server's count of what the loot table rolled; the drop
    # may still be on the ground or already picked up, and either proves it.
    drops=$(jq -r --arg i "$block" '.drops[$i] // 0' <<<"$broken")
    after=$(ctl inventory | jq -r --arg i "$block" '.counts[$i] // 0')
    picked=$((after - before))
    [ "$((drops + picked))" -ge 1 ] \
        || fail "a survival break of $block dropped nothing: $(jq -c '.drops' <<<"$broken"), inventory $picked"
    echo "  $block: mined with a pickaxe, $drops dropped, $picked picked up" >&2
}
break_into "$IX2" 101 0 "$INFUSER"
break_into "$CX2" 101 2 "$CHEST"

echo "== O: a broken machine's item carries its blood tank =="
# Still in survival with the pickaxe, so the chest really drops. A fresh chest, 6,500 mB
# in it, and one stack of cobblestone in slot 0: the tank must travel on the item and the
# stack must NOT (the engine spills a mod container's stacks itself, so a payload that
# carried them would put every one of them in the world twice).
OX=$((X0 + 2))
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
place_chest "$OX" 101 -4 "$CHEST"
give_to "$OX" 101 -4 minecraft:cobblestone
say "evilcraft blood $OX 101 -4 6500"
ctl wait 12 >/dev/null
info "$OX" 101 -4
expect_tank 6500
[ "${SLOT0_ITEM:-}" = "minecraft:cobblestone" ] || fail "slot 0 holds ${SLOT0_ITEM:-nothing}, expected the cobblestone"
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
break_survival "$OX" 101 -4 "$CHEST"
pick_hold "$OX" 101 -4 "$CHEST"
eval "$(python3 "$PORT/tools/parse_components.py" "$HELD_COMPONENTS" "$CHEST")"
CARRIED=${carried:-none}
if [ "$SELFTEST" = tank ]; then
    echo "(selftest=tank: asserting the broken chest carried no tank)"
    CARRIED=none
fi
[ "${ok:-0}" = 1 ] || fail "the dropped chest carries no block entity data: '$HELD_COMPONENTS'"
[ "$CARRIED" = 6500 ] || fail "the dropped chest carries $CARRIED mB, expected 6500"
[ "$fluid" = "evilcraft:blood" ] || fail "the dropped chest carries '$fluid', expected evilcraft:blood"
[ "$items" = 0 ] || fail "the payload carries the chest's own stacks ($items Items key(s)) as well as the tank, so they would double-carry"
echo "  the picked-up chest carries $CARRIED mB of $fluid in $carrier, $items stack(s)" >&2
# The cobblestone left the chest as its own item entity, which is why the payload is the
# tank alone.
SPILLED=$(jq -r '.items_left_on_ground // 0' <<<"$BREAK")
[ "$SPILLED" -ge 1 ] || fail "the engine did not spill the chest's cobblestone, so the empty payload slot proves nothing"
echo "  the cobblestone the chest held spilled on its own ($SPILLED item(s) left on the ground)" >&2
place_held "$OX" 101 -8 "$CHEST"
info "$OX" 101 -8
expect_tank 6500
[ "$CAPACITY" = "$TANK_CAPACITY" ] || fail "the replaced chest reports a $CAPACITY mB tank"
[ -z "${SLOT0_ITEM:-}" ] || fail "the replaced chest came back holding ${SLOT0_ITEM}, so its stacks were carried twice"
echo "  placed again: tank $TANK/$CAPACITY mB, slots empty"

echo "== P: an empty chest carries nothing, and a doctored payload is clamped =="
# The same block, the same break, a tank with nothing in it: the item carries no payload
# at all. That is what a break whose block entity the listener could not read leaves
# behind, and it is where the tank in O can only have come from the listener.
PX=$((X0 + 6))
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
place_chest "$PX" 101 -4 "$CHEST"
info "$PX" 101 -4
expect_tank 0
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
break_survival "$PX" 101 -4 "$CHEST"
pick_hold "$PX" 101 -4 "$CHEST"
if python3 "$PORT/tools/parse_components.py" "$HELD_COMPONENTS" "$CHEST" | grep -q '^ok=1$'; then
    fail "an empty chest's item carries a block entity data payload: $HELD_COMPONENTS"
fi
echo "  an empty chest's item carries no block entity data: '$HELD_COMPONENTS'" >&2
place_held "$PX" 101 -8 "$CHEST"
info "$PX" 101 -8
expect_tank 0
echo "  placed again: tank $TANK/$CAPACITY mB"
# A hand-written payload past the capacity: the item asks for 20,000 mB and the machine
# can hold 10,000, so the placement clamps it — in the readout and in the saved data.
ctl command "clear @s" >/dev/null
ctl command "give @s $CHEST[minecraft:block_entity_data={id:\"$CHEST\",fluids:[{Fluid:\"evilcraft:blood\",Amount:20000}]}]" >/dev/null
ctl wait 8 >/dev/null
DOCTORED=$(ctl inventory | jq -r --arg i "$CHEST" '[.hotbar[] | select(.item == $i) | .slot] | .[0] // ""')
[ -n "$DOCTORED" ] || fail "the doctored chest is not in the hotbar: $(ctl inventory | jq -c '.hotbar')"
ctl select $((DOCTORED + 1)) >/dev/null
ctl wait 4 >/dev/null
selected_item_line "the doctored chest"
eval "$(python3 "$PORT/tools/parse_components.py" "$HELD_COMPONENTS" "$CHEST")"
[ "${carried:-none}" = 20000 ] || fail "the doctored item asks for ${carried:-none} mB, not 20000"
echo "  the doctored item asks for $carried mB of $fluid" >&2
place_held "$PX" 101 -12 "$CHEST"
info "$PX" 101 -12
expect_tank "$TANK_CAPACITY"
saved_tank "$PX" 101 -12
[ "$SAVED_MB" = "$TANK_CAPACITY" ] \
    || fail "the placed chest's own tank holds $SAVED_MB mB, expected the clamped $TANK_CAPACITY"
echo "  20,000 mB asked by the item, $TANK mB in the machine (saved $SAVED_MB)" >&2

echo "== Q: a bow kill fills the carried extractor (every cause of death, the player's) =="
# Phase N left the player in survival, and this phase stays there: a survival kill is the
# real thing (arrows are consumed, 32 are given), and a player who was *switched* from
# survival to creative no longer keeps an inventory write a death hook makes (measured on
# this pin: the same bow kill filled 266 mB in a creative-from-launch player, 598 in
# survival, and 0 after a survival -> creative switch).
# A survival player is the real case (and the only one whose death-hook write lands after
# phase N's switch): ask the game itself, in the player's own selector.
ctl command "execute if entity @s[gamemode=survival] run say EC_SURVIVAL" >/dev/null
ctl wait 6 >/dev/null
ctl messages 8 | jq -r '.chat[]' | grep -q 'EC_SURVIVAL' \
    || fail "the player is not in survival, so the survival kill leg proves nothing"
arm_bow
# Arena centre, not the old (206.5, 10.5) corner cell: 1.5 blocks from the floor's east
# edge, a knockbacked zombie fell into the void on the slow hosted tick rate and died
# credited to nobody (run 49681748267: the bow "killed" it, the extractor read 0).
kill_with_bow 202.5 6.5
ctl select 9 >/dev/null
ctl wait 6 >/dev/null
held_blood "bow kill"
BOW_BLOOD=$HELD_BLOOD
if [ "$SELFTEST" = blood ]; then
    echo "(selftest=blood: asserting the arrow kill filled nothing)"
    BOW_BLOOD=0
fi
[ "$BOW_BLOOD" -ge 100 ] || fail "a bow kill filled $BOW_BLOOD mB, expected at least 100"
[ "$BOW_BLOOD" -le 799 ] || fail "a bow kill filled $BOW_BLOOD mB, expected at most 799"
echo "  a 20 HP zombie killed by an arrow filled the carried extractor with $BOW_BLOOD mB"

echo "== R: a skeleton's arrow kills the same mob and fills nothing (the kill's differential) =="
# The same extractor, emptied: an arrow whose shooter is a mob is a death without player
# credit. Upstream asks `event.getSource().getEntity() instanceof ServerPlayer`, and this
# pin's `loot_drops` names the source's causing entity — so the zombie dies and the
# extractor stays at 0.
say "evilcraft held 0"
ctl wait 12 >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=minecraft:arrow]" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=minecraft:zombie]" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=minecraft:skeleton]" >/dev/null
ctl wait 10 >/dev/null
ctl command "execute in minecraft:the_end run tp @s 200.5 101 10.5" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run summon minecraft:skeleton 212.5 101 10.5" >/dev/null
ctl wait 8 >/dev/null
ctl command "data get entity @e[type=minecraft:skeleton,limit=1] UUID" >/dev/null
ctl wait 10 >/dev/null
SKEL_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'Skeleton has the following entity data: \[I;' || true)
[ -n "$SKEL_LINE" ] || fail "no skeleton UUID reply: $(ctl messages 6 | jq -c '.chat')"
SKEL_UUID=$(sed -n 's/.*entity data: \(.*\)$/\1/p' <<<"$SKEL_LINE")
[ -n "$SKEL_UUID" ] || fail "the skeleton UUID did not parse: $SKEL_LINE"
# Step out of the skeleton's reach first: a skeleton targets players, and this leg is about
# its arrow hitting a *mob*, not about the player surviving a volley. The arrow keeps the
# skeleton's UUID as its `Owner` wherever the player stands.
ctl effect minecraft:resistance 120 4 >/dev/null 2>&1 || true
ctl command "execute in minecraft:the_end run tp @s 200.5 101 -8.5" >/dev/null
ctl wait 8 >/dev/null
# An AI target: a frozen mob never takes a projectile's damage at this pin.
ctl command "execute in minecraft:the_end run summon minecraft:zombie 206.5 101 10.5" >/dev/null
ctl wait 6 >/dev/null
# A 30-block radius: the player stands at z=-8.5 and the target is summoned at z=10.5, which is
# 19.9 blocks away — inside a 20-block query only if the wandering zombie happens to stay put
# (measured 2026-11-23: the count read 0 and the run stopped here).
ZOMBIES=$(ctl entities 30 minecraft:zombie | jq -r '.entities | length')
[ "$ZOMBIES" = 1 ] || fail "the arena holds $ZOMBIES zombies, expected 1: $(ctl entities 30 | jq -c '.entities[0:3]')"
# An AI zombie is the target because a frozen one takes no projectile damage, and an AI zombie
# wanders: its cell is pinned just before the arrow is sent, so the straight flight along z=10.5
# meets it (measured once on 2026-11-23: a free zombie had walked out of the arrow's line).
ctl command "execute in minecraft:the_end run tp @e[type=minecraft:zombie,limit=1] 206.5 101 10.5" >/dev/null
ctl wait 2 >/dev/null
# The arrow is the skeleton's: its own UUID is in the arrow's saved `Owner`, read back
# before it is sent at the zombie, so the leg is about a mob's arrow and not about an
# ownerless one.
ctl command "execute in minecraft:the_end run summon minecraft:arrow 210.5 102 10.5 {NoGravity:1b,Owner:$SKEL_UUID,Motion:[0.0,0.0,0.0],damage:100.0}" >/dev/null \
    || fail "cannot summon the skeleton's arrow"
ctl wait 4 >/dev/null
arrow_line
grep -qF "Owner: $SKEL_UUID" <<<"$ARROW_LINE" \
    || fail "the arrow is not the skeleton's: expected Owner $SKEL_UUID, read '$ARROW_LINE'"
# Fire, with the arrow summoned from the zombie's own position: a pin-then-fire
# races the zombie's walk. On the hosted tick rate one command round trip is tens
# of ticks, and the AI zombie walks ~0.23 blocks a tick toward the player, so it
# left the point-arrow's hitbox before the arrow reached the pinned cell (run
# 49789376283: all three pin-then-fire attempts missed; run 49685915867: one did).
# `execute at <zombie> run summon` resolves the zombie's position in the *same*
# command that summons the arrow, so the flight starts 1.5 blocks behind it and
# sweeps through its hitbox wherever it stands. The assertion is unchanged: a
# skeleton-owned arrow, a dead zombie, an extractor at 0 mB.
SKEL_KILLED=0
for attempt in 1 2 3; do
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:arrow]" >/dev/null
    ctl command "execute in minecraft:the_end at @e[type=minecraft:zombie,limit=1] run summon minecraft:arrow ~1.5 ~0.5 ~ {NoGravity:1b,Owner:$SKEL_UUID,Motion:[-2.0,0.0,0.0],damage:100.0}" >/dev/null \
        || fail "cannot summon the skeleton's arrow"
    for _ in $(seq 1 10); do
        ctl wait 4 >/dev/null
        [ "$(ctl entities 30 minecraft:zombie | jq -r '.entities | length')" = 0 ] && break
    done
    if [ "$(ctl entities 30 minecraft:zombie | jq -r '.entities | length')" = 0 ]; then
        SKEL_KILLED=1
        break
    fi
    echo "  attempt $attempt: the arrow missed the wandering zombie, re-firing from its own position" >&2
done
[ "$SKEL_KILLED" = 1 ] \
    || fail "the skeleton's arrow did not kill the zombie: $(ctl entities 30 | jq -c '.entities[0:3]')"
ctl wait 6 >/dev/null
held_blood "skeleton-arrow"
[ "$HELD_BLOOD" = 0 ] \
    || fail "a skeleton's arrow filled the extractor with $HELD_BLOOD mB, so a mob's kill was credited to the player"
echo "  the skeleton's arrow killed the zombie and the extractor stayed at $HELD_BLOOD mB"

echo "== S: a crouching click with the extractor draws a stain's blood into it =="
# The stain: the jar's own block on the arena floor, its tank set with the harness command
# (a fall death fills one — a later slice), and an extractor with room for exactly 1,000 mB.
# The click moves what the extractor has room for, never the whole stain.
STX=$((X0 + 4))
STZ=-10
ctl command "clear @s" >/dev/null
# A `setblock` of the same id keeps the block entity that was there, so clear first.
ctl command "execute in minecraft:the_end run setblock $STX 101 $STZ minecraft:air" >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
place_stain "$STX" 101 "$STZ"
stain "$STX" 101 "$STZ"
[ "$TANK" = 0 ] || fail "a fresh stain holds $TANK mB, expected 0"
[ "$CAPACITY" = "$STAIN_TANK" ] || fail "the stain reports a $CAPACITY mB tank, expected $STAIN_TANK"
say "evilcraft blood $STX 101 $STZ 3500"
ctl wait 10 >/dev/null
stain "$STX" 101 "$STZ"
[ "$TANK" = 3500 ] || fail "the harness command left the stain at $TANK mB, expected 3500"
# The tank is the pin's saved `fluids` list, the same compound the chest and the infuser
# keep: `/data get block` reads the block entity's own data, not the readout's clamp.
ctl command "data get block $STX 101 $STZ fluids" >/dev/null
ctl wait 10 >/dev/null
STAIN_SAVED=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 "has the following block data" || true)
case "$STAIN_SAVED" in
    "$STX, 101, $STZ has the following block data: [{Amount: 3500, Fluid: \"evilcraft:blood\"}]")
        echo "  the stain's saved tank: $STAIN_SAVED" >&2 ;;
    *) fail "the stain's saved data is not 3500 mB of evilcraft:blood: '$STAIN_SAVED'" ;;
esac
ctl command "item replace entity @s hotbar.8 with $EXTRACTOR 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 9 >/dev/null
ctl wait 2 >/dev/null
say "evilcraft held 4000"
ctl wait 10 >/dev/null
held_blood "before the click"
[ "$HELD_BLOOD" = 4000 ] || fail "the extractor holds $HELD_BLOOD mB, expected the 4,000 the command set"
ctl command "execute in minecraft:the_end run tp @s $((STX - 2)).5 101 $((STZ)).5" >/dev/null
ctl wait 6 >/dev/null
crouch_click "$STX" 101 "$STZ"
held_blood "after the crouching click"
STAIN_HELD_AFTER=$HELD_BLOOD
stain "$STX" 101 "$STZ"
STAIN_MOVED=$((STAIN_HELD_AFTER - 4000))
if [ "$SELFTEST" = stain ]; then
    echo "(selftest=stain: asserting the crouching click drew nothing)"
    STAIN_MOVED=0
fi
[ "$STAIN_MOVED" = 1000 ] \
    || fail "the crouching click moved $STAIN_MOVED mB into the extractor, expected exactly the 1000 mB room it had"
[ "$TANK" = 2500 ] || fail "the stain holds $TANK mB after the click, expected 3500 - 1000 = 2500"
[ "$CAPACITY" = "$STAIN_TANK" ] || fail "the stain's tank is $CAPACITY mB, expected $STAIN_TANK"
echo "  extractor 4000 -> $STAIN_HELD_AFTER mB, stain 3500 -> $TANK mB (moved exactly $STAIN_MOVED)"

echo "== T: a standing click moves nothing; a crouching click on stone moves nothing =="
# The same stain, the same extractor, the same click — standing: nothing moves. Then the
# same click crouching: it moves. That pair is the crouch rule's differential.
say "evilcraft blood $STX 101 $STZ 3500"
ctl wait 10 >/dev/null
say "evilcraft held 4000"
ctl wait 10 >/dev/null
stand_click "$STX" 101 "$STZ"
held_blood "after the standing click"
[ "$HELD_BLOOD" = 4000 ] || fail "a standing click moved blood into the extractor ($HELD_BLOOD mB, expected 4000)"
stain "$STX" 101 "$STZ"
[ "$TANK" = 3500 ] || fail "a standing click left the stain at $TANK mB, expected the untouched 3500"
echo "  standing: extractor 4000 mB, stain 3500 mB (nothing moved)"
crouch_click "$STX" 101 "$STZ"
held_blood "after the same click, crouching"
[ "$HELD_BLOOD" = 5000 ] || fail "the crouching click left the extractor at $HELD_BLOOD mB, expected a full 5000"
stain "$STX" 101 "$STZ"
[ "$TANK" = 2500 ] || fail "the crouching click left the stain at $TANK mB, expected 2500"
echo "  crouching: extractor 4000 -> 5000 mB, stain 3500 -> 2500 mB (the same click, sneaking)"
# A vanilla block answers the same crouching click with nothing: the rule is about stains.
ctl command "execute in minecraft:the_end run setblock $STX 101 $((STZ + 2)) minecraft:stone" >/dev/null
ctl wait 6 >/dev/null
say "evilcraft held 4000"
ctl wait 10 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((STX - 2)).5 101 $((STZ + 2)).5" >/dev/null
ctl wait 6 >/dev/null
crouch_click "$STX" 101 $((STZ + 2)) .99 minecraft:stone
held_blood "after the crouching click on stone"
[ "$HELD_BLOOD" = 4000 ] \
    || fail "a crouching click on minecraft:stone moved blood into the extractor ($HELD_BLOOD mB, expected 4000)"
echo "  the same crouching click on $(block_name "$STX" 101 $((STZ + 2))): extractor still $HELD_BLOOD mB"

echo "== U: a drained stain removes its block, and vanilla may replace it =="
# Upstream's block entity removes its block when a committed change takes the tank to 0.
say "evilcraft blood $STX 101 $STZ 400"
ctl wait 10 >/dev/null
say "evilcraft held 4600"
ctl wait 10 >/dev/null
stain "$STX" 101 "$STZ"
[ "$TANK" = 400 ] || fail "the stain holds $TANK mB, expected 400"
crouch_click "$STX" 101 "$STZ"
held_blood "after draining the stain"
[ "$HELD_BLOOD" = 5000 ] || fail "draining the stain left the extractor at $HELD_BLOOD mB, expected 5000"
STAIN_GONE=$(block_name "$STX" 101 "$STZ")
[ "$STAIN_GONE" = "minecraft:air" ] \
    || fail "a stain drained to nothing is still $STAIN_GONE; upstream removes its block"
echo "  a stain drained to 0 is gone ($STAIN_GONE), and the extractor took its 400 mB ($HELD_BLOOD mB)"
# The jar also adds the stain to minecraft:replaceable, so upstream lets a block replace it.
# This pin carries `replaceable` as a per-state block fact and offers a content block no key
# for it (`BlockProperties` has no `replaceable`), so the tag is inert here: a stone placed
# on a stain lands on top of it. Asserted both ways, so the day the pin reads the tag this
# phase says so instead of passing silently (the gap is recorded in `notes.md`).
ctl command "item replace entity @s hotbar.0 with minecraft:stone 1" >/dev/null
ctl wait 4 >/dev/null
place_stain "$STX" 101 $((STZ - 2))
ctl wait 6 >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:stone 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((STX - 2)).5 101 $((STZ - 2)).5" >/dev/null
ctl wait 6 >/dev/null
stand_click "$STX" 101 $((STZ - 2))
REPLACED=$(block_name "$STX" 101 $((STZ - 2)))
ABOVE=$(block_name "$STX" 102 $((STZ - 2)))
[ "$REPLACED" = "$STAIN" ] \
    || fail "a stone placed onto a stain replaced it ($REPLACED); this pin now reads minecraft:replaceable — re-read the gap in notes.md"
[ "$ABOVE" = "minecraft:stone" ] \
    || fail "a stone placed onto a stain left $REPLACED in the cell and $ABOVE above it, expected the stain and a stone above"
echo "  a stone placed onto a stain landed above it ($REPLACED stays, $ABOVE above): minecraft:replaceable is inert at this pin"

echo "== V: a mob's fall death leaves a Blood Stain holding its blood =="
# Upstream's `BlockBloodStain.bloodStainedBlockEvent`: a death from fall damage leaves
# `bloodMBPerHP (20) x max health` mB in the cell the mob died in. The zombie carries one HP
# so the **fall** is what kills it, and its max health is still 20: the 400 asserted below is
# the field upstream multiplies, not the current health (which would give 20).
FX=$((X0 + 4))
FZ=-6
ctl command "clear @s" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..10]" >/dev/null 2>&1 || true
ctl command "execute in minecraft:the_end run setblock $FX 101 $FZ minecraft:air" >/dev/null
ctl wait 6 >/dev/null
# A stone chimney around the column, its inside three cells wide: the zombie cannot drift out of
# the cell it has to die in, and it is not squeezed into a wall (a 1-wide shaft killed the first
# probe's zombie with `minecraft:in_wall`).
ctl command "execute in minecraft:the_end run fill $((FX - 2)) 102 $((FZ - 2)) $((FX + 2)) 108 $((FZ + 2)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $((FX - 1)) 102 $((FZ - 1)) $((FX + 1)) 108 $((FZ + 1)) minecraft:air" >/dev/null
ctl wait 6 >/dev/null
[ "$(block_name "$FX" 101 "$FZ")" = "minecraft:air" ] || fail "the fall cell is not clear"
[ "$(block_name "$FX" 102 "$FZ")" = "minecraft:air" ] || fail "the fall shaft is not open"
# The summon point is the centre of the target cell: `-6.5` is the centre of cell **-7**, so
# the coordinates are computed, never concatenated.
read -r FALL_X FALL_Z <<<"$(awk -v x="$FX" -v z="$FZ" 'BEGIN { printf "%.4f %.4f", x + 0.5, z + 0.5 }')"
ctl command "execute in minecraft:the_end run tp @s $((FX - 6)).5 101 $FZ.5" >/dev/null
ctl wait 6 >/dev/null

# A one-HP zombie dropped six blocks down the chimney: it dies **of the fall**, in the cell
# below the shaft (the arena floor is at 100, so its feet stop at 101).
drop_a_zombie() {
    local i
    ctl command "execute in minecraft:the_end run summon minecraft:zombie $FALL_X 107 $FALL_Z {Health:1.0f}" >/dev/null \
        || fail "cannot summon the falling zombie"
    for i in $(seq 1 40); do
        ctl wait 4 >/dev/null
        [ "$(ctl entities 20 minecraft:zombie | jq -r '.entities | length')" = 0 ] && return 0
    done
    fail "the zombie did not die of its fall: $(ctl entities 20 minecraft:zombie | jq -c '.entities[0:3]')"
}

drop_a_zombie
FALL_CELL=$(block_name "$FX" 101 "$FZ")
[ "$FALL_CELL" = "$STAIN" ] \
    || fail "a fall death left '$FALL_CELL' at $FX,101,$FZ, expected a $STAIN"
stain "$FX" 101 "$FZ"
FALL_BLOOD=$TANK
if [ "$SELFTEST" = fall ]; then
    echo "(selftest=fall: asserting the fall death left no stain blood)"
    FALL_BLOOD=0
fi
[ "$FALL_BLOOD" = 400 ] \
    || fail "a 20 HP zombie's fall left a stain holding $FALL_BLOOD mB, expected 20 x 20 = 400"
[ "$CAPACITY" = "$STAIN_TANK" ] || fail "the stain reports a $CAPACITY mB tank, expected $STAIN_TANK"
saved_tank "$FX" 101 "$FZ"
[ "$SAVED_MB" = 400 ] || fail "the stain's saved tank is $SAVED_MB mB, expected 400"
echo "  the 20 HP zombie died of its fall and left $STAIN at $FX,101,$FZ holding $FALL_BLOOD mB"

echo "== X: a second fall death on the same cell tops the stain up to 800 mB =="
# The same shaft, the same cell: the first zombie left a stain there, and the second death
# lands on it — upstream adds to the block entity it finds rather than placing a second block.
drop_a_zombie
[ "$(block_name "$FX" 101 "$FZ")" = "$STAIN" ] \
    || fail "the stain at $FX,101,$FZ is gone after a second fall: '$(block_name "$FX" 101 "$FZ")'"
[ "$(block_name "$FX" 102 "$FZ")" = "minecraft:air" ] \
    || fail "a second stain was placed above the first ($(block_name "$FX" 102 "$FZ") at $FX,102,$FZ)"
stain "$FX" 101 "$FZ"
TOPPED=$TANK
[ "$TOPPED" = 800 ] || fail "the second fall left $TOPPED mB, expected the first 400 plus 400"
saved_tank "$FX" 101 "$FZ"
[ "$SAVED_MB" = 800 ] || fail "the saved tank is $SAVED_MB mB after two falls, expected 800"
echo "  a second fall death on the same cell: 400 -> $TOPPED mB in one stain, no second block"

echo "== W: the same mob killed with a sword leaves the cell empty (the death's differential) =="
# The same cell, the same mob, one difference: the killing blow. A sword kill is not a fall,
# so no stain is placed — the blood in V and X can only come from the fall's damage type.
ctl command "execute in minecraft:the_end run fill $((FX - 2)) 102 $((FZ - 2)) $((FX + 2)) 108 $((FZ + 2)) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $FX 101 $FZ minecraft:air" >/dev/null
ctl wait 6 >/dev/null
[ "$(block_name "$FX" 101 "$FZ")" = "minecraft:air" ] || fail "the test cell did not clear"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_sword 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((FX - 2)).5 101 $FZ.5" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run summon minecraft:zombie $FALL_X 101 $FALL_Z {NoAI:1b}" >/dev/null \
    || fail "cannot summon the sword target"
ctl wait 8 >/dev/null
SWORD_ZID=$(ctl entities 12 minecraft:zombie | jq -r '.entities[0].id // ""')
[ -n "$SWORD_ZID" ] || fail "the sword target is not among the entities: $(ctl entities 12 | jq -c '.entities[0:3]')"
ctl look-at-entity "$SWORD_ZID" >/dev/null || fail "cannot face the sword target"
for _ in $(seq 1 8); do
    ctl attack "$SWORD_ZID" >/dev/null 2>&1 || true
    ctl wait 12 >/dev/null
    [ "$(ctl entities 12 minecraft:zombie | jq -r '.entities | length')" = 0 ] && break
done
[ "$(ctl entities 12 minecraft:zombie | jq -r '.entities | length')" = 0 ] \
    || fail "the sword target survived eight blows: $(ctl entities 12 | jq -c '.entities[0:3]')"
SWORD_CELL=$(block_name "$FX" 101 "$FZ")
[ "$SWORD_CELL" = "minecraft:air" ] \
    || fail "a sword kill left '$SWORD_CELL' where the fall left a stain; only a fall death may stain"
echo "  the same cell after a sword kill is $SWORD_CELL (no stain)"

echo "== Y: a hollow 3x3x3 shell forms one Colossal Blood Chest, which repairs one point a two ticks =="
# Upstream's multiblock is not 27 controllers: `HollowCubeDetector` + `ExactSizeValidator(2,2,2)`
# + `ExactBlockCountValidator(1)` ask for a hollow 3x3x3 cube whose wall is reinforced undead
# planks and **exactly one** colossal blood chest, the middle cell air. The player is still in
# survival after N; the cube is built with the game's own `/fill` and `/setblock`.
COLX=$((X0 - 2))
COLY=101
COLZ=-10
COL_C=$((COLX + 1))     # the cube's middle (air)
COL_MY=$((COLY + 1))
COL_MZ=$((COLZ + 1))
COL_FAR=$((COLX + 2))   # the corner the counterfactual removes
COL_FARY=$((COLY + 2))
COL_FARZ=$((COLZ + 2))
# `break_survival` stands three cells west of what it breaks, which is outside the arena's
# own floor (x 198..208): extend it so the player does not fall into the void.
ctl command "execute in minecraft:the_end run fill $((COLX - 4)) 100 -14 $((X0 + 8)) 100 14 minecraft:stone" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null 2>&1 || true
ctl command "execute in minecraft:the_end run fill $COLX $COLY $COLZ $COL_FAR $COL_FARY $COL_FARZ $PLANKS" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run setblock $COL_C $COL_MY $COL_MZ minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $COLX $COLY $COLZ $COLOSSAL" >/dev/null
ctl wait 12 >/dev/null
[ "$(block_name "$COLX" "$COLY" "$COLZ")" = "$COLOSSAL" ] \
    || fail "the controller did not place at $COLX,$COLY,$COLZ ('$(block_name "$COLX" "$COLY" "$COLZ")')"
[ "$(block_name "$COL_FAR" "$COL_FARY" "$COL_FARZ")" = "$PLANKS" ] || fail "the shell's far corner is not a plank"
[ "$(block_name "$COL_C" "$COL_MY" "$COL_MZ")" = "minecraft:air" ] || fail "the cube's middle is not hollow"
colossal "$COLX" "$COLY" "$COLZ"
COLOSSAL_FORMED=$FORMED
if [ "$SELFTEST" = colossal ]; then
    echo "(selftest=colossal: asserting the 3x3x3 shell is not formed)"
    COLOSSAL_FORMED=false
fi
[ "$COLOSSAL_FORMED" = true ] \
    || fail "the hollow 3x3x3 shell at $COLX,$COLY,$COLZ is not formed (formed=$FORMED)"
[ "$CAPACITY" = "$TANK_CAPACITY" ] || fail "the colossal chest reports a $CAPACITY mB tank, expected $TANK_CAPACITY"
[ "$REPAIR" = 45 ] || fail "the machine reports $REPAIR repair slots, expected 45"
[ "$SLOTS" = 46 ] || fail "the machine reports $SLOTS slots, expected 46 (45 repair + the container)"
echo "  a hollow 3x3x3 of $PLANKS around one controller: formed=true, $REPAIR repair slots, $SLOTS slots"
# The brief's number: 1,000 mB and a damage-250 diamond pickaxe in the first repair slot.
say "evilcraft blood $COLX $COLY $COLZ 1000"
ctl wait 10 >/dev/null
say "evilcraft load $COLX $COLY $COLZ 0 minecraft:diamond_pickaxe"
ctl wait 10 >/dev/null
say "evilcraft damage $COLX $COLY $COLZ 0 250"
ctl wait 12 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
[ "${SLOT0_ITEM:-}" = "minecraft:diamond_pickaxe" ] || fail "slot 0 holds ${SLOT0_ITEM:-nothing}, expected the pickaxe"
# The machine repairs from the moment it is formed, so the readout that follows the harness
# command already shows the pickaxe a little past 250 and the tank a little under 1,000; the
# *rate* is measured between two readouts below.
[ "$SLOT0_DAMAGE" -le 250 ] || fail "the harness did not damage the pickaxe (reads $SLOT0_DAMAGE)"
[ "$SLOT0_DAMAGE" -ge 200 ] || fail "the pickaxe is at damage $SLOT0_DAMAGE, so the harness set nothing near 250"
[ "$TANK" -le 1000 ] || fail "the harness set the tank to $TANK mB, more than the 1,000 it asked for"
[ "$TANK" -ge 900 ] || fail "the tank is at $TANK mB right after being filled to 1,000"
COL_DAMAGE_BEFORE=$SLOT0_DAMAGE
COL_TANK_BEFORE=$TANK
COL_TICKS_START=$TIME
ctl wait 40 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
COL_TICKS=$((TIME - COL_TICKS_START))
COL_CURED=$((COL_DAMAGE_BEFORE - SLOT0_DAMAGE))
COL_SPENT=$((COL_TANK_BEFORE - TANK))
[ "$COL_TICKS" -gt 0 ] || fail "no ticks passed between the two colossal reads"
[ "$COL_CURED" -gt 0 ] || fail "the formed machine repaired nothing in $COL_TICKS ticks (damage $SLOT0_DAMAGE)"
[ "$COL_CURED" -le $((COL_TICKS / TICKS_PER_DAMAGE + 1)) ] \
    || fail "$COL_CURED damage points in $COL_TICKS ticks is faster than one a $TICKS_PER_DAMAGE ticks"
[ "$COL_CURED" -ge $((COL_TICKS / TICKS_PER_DAMAGE - 1)) ] \
    || fail "$COL_CURED damage points in $COL_TICKS ticks is slower than one a $TICKS_PER_DAMAGE ticks"
[ "$COL_SPENT" -eq $((MB_PER_DAMAGE * COL_CURED)) ] \
    || fail "$COL_CURED damage points cost $COL_SPENT mB, expected $((MB_PER_DAMAGE * COL_CURED)) (5 mB a point)"
echo "  $COL_TICKS ticks: damage $COL_DAMAGE_BEFORE -> $SLOT0_DAMAGE ($COL_CURED points), tank $COL_TANK_BEFORE -> $TANK (-$COL_SPENT mB)"
# And it keeps repairing until the tank is empty: 1,000 mB is 200 points, 400 ticks.
say "evilcraft damage $COLX $COLY $COLZ 0 250"
say "evilcraft blood $COLX $COLY $COLZ 1000"
ctl wait 12 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
LONG_START=$SLOT0_DAMAGE
LONG_TANK=$TANK
ctl wait 460 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
[ "$TANK" = 0 ] || fail "460 ticks left $TANK mB in the tank, expected the 1,000 mB to be spent"
# Every point costs exactly 5 mB, so the tank read the fill at pays exactly `tank / 5` more
# points: the damage fell by that many, whatever the readout's own latency had already spent.
LONG_EXPECTED=$((LONG_START - LONG_TANK / MB_PER_DAMAGE))
[ "${SLOT0_DAMAGE:-}" = "$LONG_EXPECTED" ] \
    || fail "the tank's $LONG_TANK mB repaired the pickaxe from $LONG_START to ${SLOT0_DAMAGE:-nothing}, expected $LONG_EXPECTED"
ctl wait 40 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
[ "$TANK" = 0 ] || fail "an empty tank gained $TANK mB"
[ "${SLOT0_DAMAGE:-}" = "$LONG_EXPECTED" ] \
    || fail "an empty tank repaired the pickaxe further (damage ${SLOT0_DAMAGE:-nothing})"
echo "  the tank emptied: damage $LONG_START -> ${SLOT0_DAMAGE:-?} for $LONG_TANK mB ($((LONG_TANK / MB_PER_DAMAGE)) points at $MB_PER_DAMAGE mB), and 40 more ticks repair nothing"
COLOSSAL_RATE=$COL_CURED

echo "== Z: open the shell and the machine stops (the counterfactual) =="
# The same tank and the same pickaxe with one plank of the shell gone: `canWork()` asks
# `getSize()` for the exact size, and `BulkRepairItemTickAction.canTick` asks `canWork` first.
ctl command "execute in minecraft:the_end run setblock $COL_FAR $COL_FARY $COL_FARZ minecraft:air" >/dev/null
ctl wait 10 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
[ "$FORMED" = false ] \
    || fail "one shell block removed still reads formed=$FORMED, so the counterfactual proves nothing"
say "evilcraft damage $COLX $COLY $COLZ 0 250"
say "evilcraft blood $COLX $COLY $COLZ 1000"
ctl wait 12 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
OPEN_DAMAGE=$SLOT0_DAMAGE
OPEN_TANK=$TANK
OPEN_TICKS_START=$TIME
ctl wait 40 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
OPEN_TICKS=$((TIME - OPEN_TICKS_START))
[ "$OPEN_TICKS" -gt 0 ] || fail "no ticks passed between the two open-shell reads"
[ "$SLOT0_DAMAGE" = "$OPEN_DAMAGE" ] \
    || fail "an open shell repaired the pickaxe ($OPEN_DAMAGE -> $SLOT0_DAMAGE over $OPEN_TICKS ticks)"
[ "$TANK" = "$OPEN_TANK" ] || fail "an open shell spent blood ($OPEN_TANK -> $TANK)"
echo "  one shell block out: formed=false, damage $SLOT0_DAMAGE and tank $TANK unchanged over $OPEN_TICKS ticks"
# The container slot does not ask `canWork` (upstream's `EmptyInTankTickAction.canTick`), so a
# filled extractor still empties into the tank while the cube is open — and the menu lists all
# fifty slots, which is the parity row for the machine's GUI.
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.8 with $EXTRACTOR 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 9 >/dev/null
ctl wait 2 >/dev/null
say "evilcraft held 1000"
ctl wait 12 >/dev/null
say "evilcraft blood $COLX $COLY $COLZ 0"
ctl wait 10 >/dev/null
open_menu "$COLX" "$COLY" "$COLZ" 50
put_in_slot 345 "$EXTRACTOR"
ctl close >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
[ "$TANK" = 1000 ] || fail "the open shell's container slot moved $TANK mB into the tank, expected 1,000"
[ "${CONTAINER_ITEM:-}" = "$EXTRACTOR" ] || fail "the container slot holds ${CONTAINER_ITEM:-nothing}, expected the extractor"
[ "${CONTAINER_BLOOD:-}" = 0 ] || fail "the extractor still holds ${CONTAINER_BLOOD} mB"
echo "  the menu lists 50 slots, and an extractor of 1,000 mB empties into the open machine's tank ($TANK mB, container $CONTAINER_BLOOD mB)"
# The plank back: the cube forms again and the repair resumes from the same tank.
ctl command "execute in minecraft:the_end run setblock $COL_FAR $COL_FARY $COL_FARZ $PLANKS" >/dev/null
ctl wait 10 >/dev/null
say "evilcraft damage $COLX $COLY $COLZ 0 250"
ctl wait 12 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
[ "$FORMED" = true ] || fail "putting the plank back did not form the cube again (formed=$FORMED)"
CLOSED_DAMAGE=$SLOT0_DAMAGE
CLOSED_TANK=$TANK
ctl wait 40 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
CLOSED_CURED=$((CLOSED_DAMAGE - SLOT0_DAMAGE))
[ "$CLOSED_CURED" -gt 0 ] || fail "the repair did not resume once the shell was whole (damage $SLOT0_DAMAGE)"
[ $((CLOSED_TANK - TANK)) -eq $((MB_PER_DAMAGE * CLOSED_CURED)) ] \
    || fail "the resumed repair spent $((CLOSED_TANK - TANK)) mB for $CLOSED_CURED points"
echo "  the plank back: formed=true, damage $CLOSED_DAMAGE -> $SLOT0_DAMAGE in 40 ticks again"

echo "== Y2: the Colossal Blood Chest repairs a whole anvil stack, one price each =="
# The same rule as D2, on the machine the review names: a stack of two chipped anvils (a legal
# vanilla stack) becomes two anvils for 2 x 125 mB, the custom name carried, and a tank that
# cannot pay for both leaves the stack untouched.
load_slot "$COLX" "$COLY" "$COLZ" 0 minecraft:diamond_pickaxe
load_slot "$COLX" "$COLY" "$COLZ" 45 empty
say "evilcraft blood $COLX $COLY $COLZ 125"
ctl wait 10 >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:chipped_anvil[minecraft:custom_name='\"Colossal pair\"'] 2" >/dev/null
ctl wait 8 >/dev/null
open_menu "$COLX" "$COLY" "$COLZ" 50
put_in_slot 301 minecraft:chipped_anvil
ctl close >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
[ "${SLOT1_ITEM:-}" = "minecraft:chipped_anvil" ] || fail "slot 1 holds ${SLOT1_ITEM:-nothing}, expected the anvil stack"
saved_item "$COLX" "$COLY" "$COLZ" 1
case "$SAVED_ITEM" in
    *"count: 2"*chipped_anvil*) echo "  125 mB: the colossal's stack of two is untouched" >&2 ;;
    *) fail "125 mB changed the colossal's anvil stack: '$SAVED_ITEM'" ;;
esac
[ "$TANK" = 125 ] || fail "the untouched stack left $TANK mB, expected the 125 the tank held"
say "evilcraft blood $COLX $COLY $COLZ 250"
ctl wait 20 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
saved_item "$COLX" "$COLY" "$COLZ" 1
case "$SAVED_ITEM" in
    *"count: 2"*) echo "  the colossal converted both anvils (count 2)" >&2 ;;
    *) fail "the colossal's repaired stack holds '$SAVED_ITEM', expected count 2" ;;
esac
case "$SAVED_ITEM" in
    *'id: "minecraft:anvil"'*) ;;
    *) fail "the colossal's stack is not minecraft:anvil: '$SAVED_ITEM'" ;;
esac
case "$SAVED_ITEM" in
    *custom_name*Colossal\ pair*) echo "  the custom name travelled with both anvils" >&2 ;;
    *) fail "the colossal's repaired anvils lost their custom name: '$SAVED_ITEM'" ;;
esac
[ "$TANK" = 0 ] || fail "the colossal spent $((250 - TANK)) mB on two anvils, expected 250 (tank $TANK)"
load_slot "$COLX" "$COLY" "$COLZ" 1 empty

echo "== AA: the same pickaxe in a plain Blood Chest repairs at the same rate (the differential) =="
# The Colossal Blood Chest's own numbers are the Blood Chest's: `baseMBPerDamage` (5) and
# `ticksPerDamage` (2). The same damage-250 pickaxe, the same 1,000 mB and the same 40 ticks
# in a plain chest must cure the same number of points for the same blood.
DCHX=$((X0 - 2))
DCHZ=$((COLZ - 2))
ctl command "execute in minecraft:the_end run setblock $DCHX 101 $DCHZ $CHEST" >/dev/null
ctl wait 10 >/dev/null
say "evilcraft blood $DCHX 101 $DCHZ 1000"
ctl wait 10 >/dev/null
say "evilcraft load $DCHX 101 $DCHZ 0 minecraft:diamond_pickaxe"
ctl wait 10 >/dev/null
say "evilcraft damage $DCHX 101 $DCHZ 0 250"
ctl wait 12 >/dev/null
info "$DCHX" 101 "$DCHZ"
[ "${SLOT0_ITEM:-}" = "minecraft:diamond_pickaxe" ] || fail "the plain chest's slot 0 holds ${SLOT0_ITEM:-nothing}"
PLAIN_DAMAGE=$SLOT0_DAMAGE
PLAIN_TANK=$TANK
PLAIN_TICKS_START=$TIME
ctl wait 40 >/dev/null
info "$DCHX" 101 "$DCHZ"
PLAIN_TICKS=$((TIME - PLAIN_TICKS_START))
PLAIN_CURED=$((PLAIN_DAMAGE - SLOT0_DAMAGE))
PLAIN_SPENT=$((PLAIN_TANK - TANK))
[ "$PLAIN_TICKS" -gt 0 ] || fail "no ticks passed between the two plain-chest reads"
[ "$PLAIN_SPENT" -eq $((MB_PER_DAMAGE * PLAIN_CURED)) ] \
    || fail "the plain chest spent $PLAIN_SPENT mB for $PLAIN_CURED points"
# The same rule as the colossal chest's: one point a two ticks and 5 mB a point, measured over
# this leg's own window (the readout's latency is in both numbers, so the bound scales).
[ "$PLAIN_CURED" -le $((PLAIN_TICKS / TICKS_PER_DAMAGE + 1)) ] \
    || fail "the plain chest cured $PLAIN_CURED points in $PLAIN_TICKS ticks, faster than one a $TICKS_PER_DAMAGE"
[ "$PLAIN_CURED" -ge $((PLAIN_TICKS / TICKS_PER_DAMAGE - 1)) ] \
    || fail "the plain chest cured $PLAIN_CURED points in $PLAIN_TICKS ticks, slower than one a $TICKS_PER_DAMAGE"
echo "  plain chest: $PLAIN_TICKS ticks, damage $PLAIN_DAMAGE -> $SLOT0_DAMAGE ($PLAIN_CURED points), tank -$PLAIN_SPENT mB — one point a $TICKS_PER_DAMAGE ticks for $MB_PER_DAMAGE mB, as the colossal chest's $COLOSSAL_RATE"

echo "== AB: the controller breaks into itself carrying its tank, and a plank drops itself =="
# `copy_tank_data` runs on the colossal chest's loot table too: the three machines' drops all
# carry their tank through `block_drops` + `minecraft:block_entity_data`. A plank's table is the
# plain one, and both blocks are in the jar's `minecraft:mineable/axe` tag (an axe, not a
# pickaxe, is their tool).
ctl command "gamemode survival @s" >/dev/null
for _ in $(seq 1 10); do
    ctl wait 4 >/dev/null
    ctl messages 6 | jq -r '.chat[]' | grep -qi 'survival mode' && break
done
ctl command "clear @s" >/dev/null 2>&1 || true
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_axe 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
# No damaged stack in the machine before the tank is set: a formed machine would spend some of
# the 4,000 mB repairing it while the break is prepared, and the drop must carry exactly what
# the tank held.
say "evilcraft load $COLX $COLY $COLZ 0 empty"
ctl wait 10 >/dev/null
say "evilcraft blood $COLX $COLY $COLZ 4000"
ctl wait 12 >/dev/null
colossal "$COLX" "$COLY" "$COLZ"
[ "$TANK" = 4000 ] || fail "the harness left the tank at $TANK mB, expected 4,000"
[ -z "${SLOT0_ITEM:-}" ] \
    || fail "the machine still holds ${SLOT0_ITEM} in slot 0, so it would spend the tank repairing it before the break"
# A plank of the shell the player can see: the west wall. The far corner is the counterfactual's
# cell, but it sits behind the cube's own wall from outside, and `ctl break` refuses what it
# cannot see (measured 2026-11-23: "did not break").
break_survival "$COLX" "$COLY" "$((COLZ + 2))" "$PLANKS" minecraft:diamond_axe
echo "  a plank of the shell drops itself with an axe"
break_survival "$COLX" "$COLY" "$COLZ" "$COLOSSAL" minecraft:diamond_axe
# The player cannot stand in the cube's middle after the controller is gone (its cell is a
# plank), so the drop is collected rather than walked onto, and the hand is read the way the
# server holds it (`SelectedItem`), as `pick_hold` does.
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 12 >/dev/null
AB_SLOT=$(ctl inventory | jq -r --arg i "$COLOSSAL" '[.hotbar[] | select(.item == $i) | .slot] | .[0] // ""')
[ -n "$AB_SLOT" ] || fail "the dropped controller was not picked up: $(ctl inventory | jq -c '.hotbar')"
ctl select $((AB_SLOT + 1)) >/dev/null
ctl wait 6 >/dev/null
selected_item_line "the dropped $COLOSSAL"
eval "$(python3 "$PORT/tools/parse_components.py" "$HELD_COMPONENTS" "$COLOSSAL")"
AB_CARRIED=${carried:-none}
[ "${ok:-0}" = 1 ] || fail "the dropped colossal chest carries no block entity data: '$HELD_COMPONENTS'"
[ "$AB_CARRIED" = 4000 ] || fail "the dropped colossal chest carries $AB_CARRIED mB, expected 4000"
[ "$fluid" = "evilcraft:blood" ] || fail "the dropped colossal chest carries '$fluid', expected evilcraft:blood"
echo "  the controller broke into itself carrying $AB_CARRIED mB of $fluid"

echo "== AC: a Dark Tank holds sixteen buckets, and a filled extractor's crouching click fills it =="
# `BlockEntityDarkTank.BASE_CAPACITY` = 16,000 mB; upstream's `BlockDarkTank.useItemOn` hands a
# click on the tank to `FluidUtil.interactWithFluidHandler`, which fills it from the held fluid
# container. This port's container is the extractor, and its gesture is the crouching click.
DTX=$((X0 + 4))
DTY=101
DTZ=6
place_chest "$DTX" "$DTY" "$DTZ" "$DARK_TANK"
darktank "$DTX" "$DTY" "$DTZ"
[ "$TANK" = 0 ] || fail "a fresh dark tank reads $TANK mB, expected 0"
[ "$CAPACITY" = "$DARK_TANK_CAPACITY" ] \
    || fail "the dark tank reports a $CAPACITY mB tank, expected $DARK_TANK_CAPACITY"
echo "  a fresh $DARK_TANK at $DTX,101,$DTZ reads $TANK/$CAPACITY mB"
# The clamp: 14,000 mB in the tank and a full 5,000 mB extractor leave 2,000 mB behind.
say "evilcraft blood $DTX $DTY $DTZ 14000"
ctl wait 10 >/dev/null
darktank "$DTX" "$DTY" "$DTZ"
[ "$TANK" = 14000 ] || fail "the harness left the dark tank at $TANK mB, expected 14,000"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.8 with $EXTRACTOR 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 9 >/dev/null
ctl wait 2 >/dev/null
say "evilcraft held 5000"
ctl wait 10 >/dev/null
held_blood "before the fill"
[ "$HELD_BLOOD" = 5000 ] || fail "the extractor holds $HELD_BLOOD mB, expected the 5,000 the command set"
ctl command "execute in minecraft:the_end run tp @s $((DTX - 2)).5 101 $DTZ.5" >/dev/null
ctl wait 6 >/dev/null
crouch_click "$DTX" "$DTY" "$DTZ" .5 "$DARK_TANK"
darktank "$DTX" "$DTY" "$DTZ"
DT_MOVED=$((TANK - 14000))
held_blood "after the crouching click"
DT_HELD=$HELD_BLOOD
if [ "$SELFTEST" = darktank ]; then
    echo "(selftest=darktank: asserting the crouching click poured nothing)"
    DT_MOVED=0
fi
[ "$DT_MOVED" = 2000 ] \
    || fail "the crouching click poured $DT_MOVED mB into the tank, expected the 2,000 mB room it had"
[ "$TANK" = "$DARK_TANK_CAPACITY" ] \
    || fail "the dark tank holds $TANK mB after the click, expected $DARK_TANK_CAPACITY"
[ "$DT_HELD" = 3000 ] \
    || fail "the extractor holds $DT_HELD mB after the click, expected the 3,000 that did not fit"
echo "  extractor 5000 -> $DT_HELD mB, dark tank 14000 -> $TANK mB (the 2,000 mB room, the rest kept)"
# The tank is the pin's saved `fluids` list, the same compound the chests keep:
# `/data get block` reads the block entity's own data, not the readout's clamp.
ctl command "data get block $DTX $DTY $DTZ fluids" >/dev/null
ctl wait 10 >/dev/null
DT_SAVED=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 "has the following block data" || true)
case "$DT_SAVED" in
    "$DTX, $DTY, $DTZ has the following block data: [{Amount: 16000, Fluid: \"evilcraft:blood\"}]")
        echo "  the dark tank's saved tank: $DT_SAVED" >&2 ;;
    *) fail "the dark tank's saved data is not 16000 mB of evilcraft:blood: '$DT_SAVED'" ;;
esac

echo "== AD: a standing click pours nothing, and neither does a crouching click on stone =="
# The same tank, emptied, and the same full extractor: standing, the click pours nothing; the
# same crouching click on a vanilla block pours nothing; the same crouching click on the tank
# pours the whole 5,000. That triple is the gesture's and the block's differential.
say "evilcraft blood $DTX $DTY $DTZ 0"
say "evilcraft held 5000"
ctl wait 12 >/dev/null
darktank "$DTX" "$DTY" "$DTZ"
[ "$TANK" = 0 ] || fail "the harness left the dark tank at $TANK mB, expected 0"
stand_click "$DTX" "$DTY" "$DTZ" .5 "$DARK_TANK"
darktank "$DTX" "$DTY" "$DTZ"
[ "$TANK" = 0 ] || fail "a standing click poured $TANK mB into the tank, expected nothing"
held_blood "after the standing click"
[ "$HELD_BLOOD" = 5000 ] || fail "a standing click emptied the extractor to $HELD_BLOOD mB"
echo "  standing: extractor $HELD_BLOOD mB, dark tank $TANK mB (nothing moved)"
ctl command "execute in minecraft:the_end run setblock $DTX 101 $((DTZ + 2)) minecraft:stone" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((DTX - 2)).5 101 $((DTZ + 2)).5" >/dev/null
ctl wait 6 >/dev/null
crouch_click "$DTX" 101 $((DTZ + 2)) .99 minecraft:stone
held_blood "after the crouching click on stone"
[ "$HELD_BLOOD" = 5000 ] \
    || fail "a crouching click on minecraft:stone emptied the extractor to $HELD_BLOOD mB"
echo "  the same crouching click on $(block_name "$DTX" 101 $((DTZ + 2))): extractor still $HELD_BLOOD mB"
ctl command "execute in minecraft:the_end run tp @s $((DTX - 2)).5 101 $DTZ.5" >/dev/null
ctl wait 6 >/dev/null
crouch_click "$DTX" "$DTY" "$DTZ" .5 "$DARK_TANK"
darktank "$DTX" "$DTY" "$DTZ"
[ "$TANK" = 5000 ] || fail "the crouching click on the tank left it at $TANK mB, expected 5000"
held_blood "after the crouching click on the tank"
[ "$HELD_BLOOD" = 0 ] || fail "the crouching click on the tank left $HELD_BLOOD mB in the extractor"
echo "  crouching on the tank: extractor 5000 -> $HELD_BLOOD mB, dark tank 0 -> $TANK mB"

echo "== AE: the broken tank drops itself carrying its blood, and places back full =="
# `copy_tank_data` runs on the dark tank's loot table too; 12,000 mB is more than the ten-bucket
# machines could carry, so this also proves the tank's own sixteen-bucket capacity travels.
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
say "evilcraft blood $DTX $DTY $DTZ 12000"
ctl wait 12 >/dev/null
darktank "$DTX" "$DTY" "$DTZ"
[ "$TANK" = 12000 ] || fail "the harness left the dark tank at $TANK mB, expected 12,000"
break_survival "$DTX" "$DTY" "$DTZ" "$DARK_TANK" minecraft:diamond_pickaxe
pick_hold "$DTX" "$DTY" "$DTZ" "$DARK_TANK"
eval "$(python3 "$PORT/tools/parse_components.py" "$HELD_COMPONENTS" "$DARK_TANK")"
DT_CARRIED=${carried:-none}
[ "${ok:-0}" = 1 ] || fail "the dropped dark tank carries no block entity data: '$HELD_COMPONENTS'"
[ "$DT_CARRIED" = 12000 ] || fail "the dropped dark tank carries $DT_CARRIED mB, expected 12000"
[ "$fluid" = "evilcraft:blood" ] || fail "the dropped dark tank carries '$fluid', expected evilcraft:blood"
place_held "$DTX" "$DTY" "$DTZ" "$DARK_TANK"
darktank "$DTX" "$DTY" "$DTZ"
[ "$TANK" = 12000 ] || fail "the placed dark tank reads $TANK mB, expected the carried 12,000"
[ "$CAPACITY" = "$DARK_TANK_CAPACITY" ] || fail "the placed dark tank reports a $CAPACITY mB tank"
echo "  the dark tank broke into itself carrying $DT_CARRIED mB of $fluid, and places back at $TANK/$CAPACITY mB"

echo "== AF: a cursed tool goes into the Purifier's purge slot by a click =="
# `BlockPurifier.useItemOn` puts the held item into `SLOT_PURIFY` one at a time, and
# `ToolBadEnchantPurifyAction.canWork` reads `DataComponents.ENCHANTMENTS` on it. The pickaxe
# is the game's own: a `/give` with one `minecraft:vanishing_curse` on it.
PUX=$((X0 + 6))
PUY=101
PUZ=-10
ctl command "execute in minecraft:the_end run setblock $PUX 101 $PUZ minecraft:air" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
place_chest "$PUX" "$PUY" "$PUZ" "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
[ "$TANK" = 0 ] || fail "a fresh purifier reads $TANK mB, expected 0"
[ "$CAPACITY" = "$PURIFIER_TANK" ] \
    || fail "the purifier reports a $CAPACITY mB tank, expected $PURIFIER_TANK"
[ "$PURGE_ITEM" = empty ] || fail "a fresh purifier's purge slot holds $PURGE_ITEM, expected empty"
echo "  a fresh $PURIFIER at $PUX,101,$PUZ reads $TANK/$CAPACITY mB, purge $PURGE_ITEM"
ctl command "item replace entity @s hotbar.0 with $CURSED_PICKAXE 1" >/dev/null
ctl wait 6 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
[ "$(ctl inventory | jq -r '.held.item')" = "minecraft:diamond_pickaxe" ] \
    || fail "the cursed pickaxe is not in hand: '$(ctl inventory | jq -r '.held.item')'"
ctl command "execute in minecraft:the_end run tp @s $((PUX - 2)).5 101 $PUZ.5" >/dev/null
ctl wait 6 >/dev/null
stand_click "$PUX" "$PUY" "$PUZ" .5 "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
[ "$PURGE_ITEM" = "minecraft:diamond_pickaxe" ] \
    || fail "the click put $PURGE_ITEM in the purge slot, expected the pickaxe"
[ "$PURGE_COUNT" = 1 ] || fail "the purge slot holds $PURGE_COUNT pickaxes, expected one"
[ "$ENCH" = 1 ] || fail "the purge slot's pickaxe carries $ENCH enchantment(s), expected 1"
[ "$CURSES" = 1 ] || fail "the purge slot's pickaxe carries $CURSES curse(s), expected 1"
[ "$TANK" = 0 ] || fail "the click moved $TANK mB into the tank, expected nothing (it was empty)"
saved_item "$PUX" "$PUY" "$PUZ" 0
case "$SAVED_ITEM" in
    *minecraft:enchantments*minecraft:vanishing_curse*)
        echo "  the saved pickaxe carries the curse" >&2 ;;
    *) fail "the purge slot's saved item does not carry the curse: '$SAVED_ITEM'" ;;
esac

echo "== AG: sixty ticks of the action strip the curse for exactly one bucket =="
# `ToolBadEnchantPurifyAction.PURIFY_DURATION` = 60 ticks for a level-1 curse, and the
# completed action takes `setBuckets(getBucketsFloored() - 1, rest)`: one bucket, 1,000 mB.
say "evilcraft blood $PUX $PUY $PUZ $PURIFIER_TANK"
ctl wait 12 >/dev/null
purifier "$PUX" "$PUY" "$PUZ"
[ "$TANK" = "$PURIFIER_TANK" ] \
    || fail "the harness left the purifier at $TANK mB, expected $PURIFIER_TANK"
ctl wait 140 >/dev/null
purifier "$PUX" "$PUY" "$PUZ"
PURIFIED_TANK=$TANK
PURIFIED_ENCH=$ENCH
PURIFIED_CURSES=$CURSES
PURIFIED_ITEM=$PURGE_ITEM
saved_item "$PUX" "$PUY" "$PUZ" 0
if [ "$SELFTEST" = purifier ]; then
    echo "(selftest=purifier: asserting the curse is still on the tool)"
    PURIFIED_ENCH=1
    PURIFIED_CURSES=1
fi
[ "$PURIFIED_CURSES" = 0 ] \
    || fail "the pickaxe still carries $PURIFIED_CURSES curse(s) after 140 ticks, expected none"
[ "$PURIFIED_ENCH" = 0 ] \
    || fail "the pickaxe still carries $PURIFIED_ENCH enchantment(s) after 140 ticks, expected none"
case "$SAVED_ITEM" in
    *minecraft:enchantments*)
        [ "$SELFTEST" = purifier ] \
            || fail "the purge slot's saved item still carries minecraft:enchantments: '$SAVED_ITEM'" ;;
    *)
        [ "$SELFTEST" != purifier ] \
            || fail "the saved item carries no minecraft:enchantments to keep: '$SAVED_ITEM'" ;;
esac
[ "$PURIFIED_TANK" = $((PURIFIER_TANK - 1000)) ] \
    || fail "the tank is $PURIFIED_TANK mB after one curse, expected $((PURIFIER_TANK - 1000))"
[ "$PURIFIED_ITEM" = "minecraft:diamond_pickaxe" ] \
    || fail "the pickaxe left the purge slot ($PURIFIED_ITEM), the action strips and keeps nothing"
echo "  the curse is gone from the saved pickaxe and the tank fell $PURIFIER_TANK -> $PURIFIED_TANK mB (one bucket)"
# The empty hand takes it back out (`BlockPurifier.useWithoutItem`'s `isEmpty()` branch). AF's
# insert left the hand empty, so this is the same click a player makes on a loaded machine.
stand_click "$PUX" "$PUY" "$PUZ" .5 "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
[ "$PURGE_ITEM" = empty ] || fail "the empty-hand click left $PURGE_ITEM in the purge slot"
[ "$(ctl inventory | jq -r '.counts["minecraft:diamond_pickaxe"] // 0')" -ge 1 ] \
    || fail "the purified pickaxe did not come back to the hand: $(ctl inventory | jq -c '.counts')"
echo "  the empty hand took the purified pickaxe back out of the purge slot"

echo "== AH: the same cursed pickaxe in a Blood Chest keeps its curse (the differential) =="
# The purifier's effect is that machine's own rule (`ToolBadEnchantPurifyAction`): the same
# item, the same 140 ticks and a working Blood Chest touch no enchantment at all —
# `RepairItemTickAction` writes damage, and an undamaged tool is not even taken.
DCHX=$((X0 + 6))
# Two cells north of the purifier, and **not** the arena's edge: `open_menu` stands the player
# at `$z.5`, which for a negative z is the cell *south* of the block, and beyond the arena's
# floor there is nothing to stand on (measured 2026-11-23: the player fell and the click missed).
DCHZ=$((PUZ - 2))
ctl command "clear @s" >/dev/null
ctl command "execute in minecraft:the_end run setblock $DCHX 101 $DCHZ $CHEST" >/dev/null
ctl wait 10 >/dev/null
say "evilcraft blood $DCHX 101 $DCHZ 1000"
ctl wait 10 >/dev/null
ctl command "item replace entity @s hotbar.0 with $CURSED_PICKAXE 1" >/dev/null
ctl wait 6 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
open_menu "$DCHX" 101 "$DCHZ" 11
put_in_slot 300 minecraft:diamond_pickaxe
ctl close >/dev/null 2>&1 || true
ctl wait 12 >/dev/null
info "$DCHX" 101 "$DCHZ"
[ "${SLOT0_ITEM:-}" = "minecraft:diamond_pickaxe" ] \
    || fail "the chest's slot 0 holds ${SLOT0_ITEM:-nothing}, expected the cursed pickaxe"
DCH_TANK=$TANK
ctl wait 140 >/dev/null
info "$DCHX" 101 "$DCHZ"
saved_item "$DCHX" 101 "$DCHZ" 0
case "$SAVED_ITEM" in
    *minecraft:enchantments*minecraft:vanishing_curse*)
        echo "  a Blood Chest for 140 ticks: the pickaxe still carries the curse" >&2 ;;
    *) fail "the Blood Chest stripped the curse too ('$SAVED_ITEM'), so the purifier's result proves nothing" ;;
esac
[ "$TANK" = "$DCH_TANK" ] \
    || fail "the chest spent $((DCH_TANK - TANK)) mB on an undamaged tool"

echo "== AI: a standing extractor click loads the slot, the empty hand takes it back, the crouch pours =="
# The blood route: a crouching click with a filled extractor (upstream's `FluidUtil` branch,
# with this port's container and gesture). A **standing** click puts the extractor in the slot
# instead and pours nothing, which is the gesture's differential; the empty hand then takes it
# back with its blood intact, and the crouching click pours exactly the room the tank has.
ctl command "execute in minecraft:the_end run tp @s $((PUX - 2)).5 101 $PUZ.5" >/dev/null
ctl wait 6 >/dev/null
empty_hand
ctl command "item replace entity @s hotbar.8 with $EXTRACTOR 1" >/dev/null
ctl wait 6 >/dev/null
ctl select 9 >/dev/null
ctl wait 4 >/dev/null
say "evilcraft held 5000"
ctl wait 10 >/dev/null
held_blood "before the pour"
[ "$HELD_BLOOD" = 5000 ] || fail "the extractor holds $HELD_BLOOD mB, expected the 5,000 the command set"
stand_click "$PUX" "$PUY" "$PUZ" .5 "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
[ "$TANK" = "$PURIFIED_TANK" ] \
    || fail "a standing click with the extractor poured $TANK mB, expected the tank to stay at $PURIFIED_TANK"
[ "$PURGE_ITEM" = "$EXTRACTOR" ] \
    || fail "the standing click put $PURGE_ITEM in the purge slot, expected the extractor"
echo "  standing: the extractor went into the purge slot and the tank stayed at $TANK mB"
# The insert emptied the hand, so the same click takes it straight back out.
stand_click "$PUX" "$PUY" "$PUZ" .5 "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
[ "$PURGE_ITEM" = empty ] || fail "the extractor did not come back out ($PURGE_ITEM)"
held_blood "the extractor back in hand"
[ "$HELD_BLOOD" = 5000 ] || fail "the extractor holds $HELD_BLOOD mB after the round trip, expected 5,000"
# A fresh extractor from the command, as phase AC pours with: a click that follows the machine's
# own write to the player's hand carries the *client's* older stack there (measured 2026-11-23:
# the same crouching click poured 0 mB straight after the take-back), and this phase measures the
# pour, not the client's inventory prediction.
ctl command "item replace entity @s hotbar.8 with $EXTRACTOR 1" >/dev/null
ctl wait 6 >/dev/null
ctl select 9 >/dev/null
ctl wait 4 >/dev/null
say "evilcraft held 5000"
ctl wait 10 >/dev/null
held_blood "before the crouching pour"
[ "$HELD_BLOOD" = 5000 ] || fail "the extractor holds $HELD_BLOOD mB before the pour, expected 5,000"
crouch_click "$PUX" "$PUY" "$PUZ" .5 "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
POURED=$((TANK - PURIFIED_TANK))
held_blood "after the crouching pour"
[ "$POURED" = 1000 ] \
    || fail "the crouching click poured $POURED mB, expected the 1,000 mB room the $PURIFIED_TANK mB tank had"
[ "$TANK" = "$PURIFIER_TANK" ] || fail "the tank is $TANK mB, expected $PURIFIER_TANK"
[ "$HELD_BLOOD" = 4000 ] \
    || fail "the extractor holds $HELD_BLOOD mB after the pour, expected the 4,000 that did not fit"
saved_tank "$PUX" "$PUY" "$PUZ"
[ "$SAVED_MB" = "$PURIFIER_TANK" ] || fail "the purifier's saved tank is $SAVED_MB mB"
echo "  extractor 5000 -> $HELD_BLOOD mB, purifier tank $PURIFIED_TANK -> $TANK mB (the 1,000 mB room, the rest kept)"

echo "== AJ: a Vengeance Pickaxe's curse is immune to the Purifier's action =="
# `ToolBadEnchantPurifyAction.canWork` and `.work` both guard every curse with
# `!(purifyItem.getItem() instanceof ItemVengeancePickaxe)`: the pickaxe's own curse survives a
# full tank and 140 ticks. The same rig with a cursed vanilla pickaxe strips the curse and spends
# one bucket (phase AG's rule), which makes this an item-id rule, not a change to curses.
ctl command "execute in minecraft:the_end run tp @s $((PUX - 2)).5 101 $PUZ.5" >/dev/null
empty_hand
# An unknown id is refused rather than written as a nameless stack (the item exists in the
# package; this id does not).
say "evilcraft load $PUX $PUY $PUZ 0 evilcraft:no_such_item"
ctl wait 12 >/dev/null
UNKNOWN=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'not an item this game has' || true)
[ -n "$UNKNOWN" ] || fail "an unknown item id was accepted in the purifier: $(ctl messages 12 | jq -r '.chat[]' | tail -3)"
echo "  $UNKNOWN"
purifier "$PUX" "$PUY" "$PUZ"
[ "$PURGE_ITEM" = empty ] || fail "the refused unknown id wrote $PURGE_ITEM into the purge slot"

ctl command "item replace entity @s hotbar.0 with $CURSED_VENGEANCE 1" >/dev/null
ctl wait 6 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
HELD_ID=$(ctl inventory | jq -r '.held.item')
[ "$HELD_ID" = "$VENGEANCE_PICKAXE" ] \
    || fail "the Vengeance Pickaxe is not in hand: '$HELD_ID' (is the item registered?)"
echo "  the carried $VENGEANCE_PICKAXE reads back in hand"
stand_click "$PUX" "$PUY" "$PUZ" .5 "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
[ "$PURGE_ITEM" = "$VENGEANCE_PICKAXE" ] \
    || fail "the click put $PURGE_ITEM in the purge slot, expected the Vengeance Pickaxe"
[ "$PURGE_COUNT" = 1 ] || fail "the purge slot holds $PURGE_COUNT pickaxes, expected one"
[ "$ENCH" = 1 ] || fail "the Vengeance Pickaxe carries $ENCH enchantment(s), expected 1"
[ "$CURSES" = 1 ] || fail "the Vengeance Pickaxe carries $CURSES curse(s), expected 1"
[ "$TANK" = "$PURIFIER_TANK" ] || fail "the purifier tank is $TANK mB, expected $PURIFIER_TANK"
saved_item "$PUX" "$PUY" "$PUZ" 0
case "$SAVED_ITEM" in
    *minecraft:enchantments*minecraft:vanishing_curse*)
        echo "  the saved Vengeance Pickaxe carries the curse" >&2 ;;
    *) fail "the purge slot's pickaxe has no curse in its saved item: '$SAVED_ITEM'" ;;
esac

# The tank is already full from AI (a re-set to the same value is a no-op at this pin).
# After 140 ticks the *readout* is the assertion: it reads the saved stack and the saved
# tank on the server, so `ench 1, curses 1` and an unchanged 3,000 mB prove the refusal.
# (A second `/data get block … Items[0]` would wait for a *changing* reply, which a
# deliberately unchanged stack never produces — the stale-line trap from slice 3.)
ctl wait 140 >/dev/null
purifier "$PUX" "$PUY" "$PUZ"
IMMUNE_TANK=$TANK
IMMUNE_ENCH=$ENCH
IMMUNE_CURSES=$CURSES
IMMUNE_TICK=$TICK
if [ "$SELFTEST" = vengeance ]; then
    echo "(selftest=vengeance: asserting the pickaxe's curse was stripped and blood spent)"
    IMMUNE_ENCH=0
    IMMUNE_CURSES=0
    IMMUNE_TANK=$((PURIFIER_TANK - 1000))
fi
[ "$IMMUNE_CURSES" = 1 ] \
    || fail "after 140 ticks the Vengeance Pickaxe carries $IMMUNE_CURSES curse(s), expected its curse kept"
[ "$IMMUNE_ENCH" = 1 ] \
    || fail "after 140 ticks the Vengeance Pickaxe carries $IMMUNE_ENCH enchantment(s), expected one"
[ "$IMMUNE_TANK" = "$PURIFIER_TANK" ] \
    || fail "the purifier spent $((PURIFIER_TANK - IMMUNE_TANK)) mB on the immune pickaxe, expected none"
[ "$IMMUNE_TICK" = 0 ] \
    || fail "the immune pickaxe left the action clock at $IMMUNE_TICK, expected 0 (canWork refused)"
echo "  the Vengeance Pickaxe kept its curse and the tank stayed $IMMUNE_TANK/$PURIFIER_TANK mB after 140 ticks"

# The differential: the same machine, tank, curse and 140 ticks on a vanilla pickaxe.
# First take the immune pickaxe back out with an empty-hand click (`useWithoutItem`).
empty_hand
stand_click "$PUX" "$PUY" "$PUZ" .5 "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
[ "$PURGE_ITEM" = empty ] \
    || fail "the empty hand did not take the Vengeance Pickaxe back out ($PURGE_ITEM)"
empty_hand
ctl command "item replace entity @s hotbar.0 with $CURSED_PICKAXE 1" >/dev/null
ctl wait 6 >/dev/null
ctl select 1 >/dev/null
ctl wait 2 >/dev/null
[ "$(ctl inventory | jq -r '.held.item')" = minecraft:diamond_pickaxe ] \
    || fail "the cursed vanilla pickaxe is not in hand"
stand_click "$PUX" "$PUY" "$PUZ" .5 "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
[ "$PURGE_ITEM" = minecraft:diamond_pickaxe ] \
    || fail "the differential click put $PURGE_ITEM in the purge slot, expected the vanilla pickaxe"
ctl wait 140 >/dev/null
purifier "$PUX" "$PUY" "$PUZ"
[ "$CURSES" = 0 ] || fail "the vanilla pickaxe kept $CURSES curse(s), expected the action to strip it"
[ "$TANK" = $((PURIFIER_TANK - 1000)) ] \
    || fail "the vanilla pickaxe's purify left the tank at $TANK mB, expected $((PURIFIER_TANK - 1000))"
echo "  the same curse on a vanilla pickaxe was stripped for one bucket (the item is the difference)"

echo "== AK: a comparator reads the Purifier's tank fraction (the analogue output) =="
# `BlockPurifier.getAnalogOutputSignal` is ceil(15 x amount / capacity) with CyclopsCore's
# COMPARATOR_MULTIPLIER = 15: a full 3,000 mB tank reads 15, 2,000 reads 10 and 1,800 reads 9.
# (The dispatch note's "2,000 mB reads 9" is an arithmetic slip; the artefact's 2,000/3,000 is
# ceil(10.0) = 10, and the 9 is exercised at 1,800 mB below.) The hook cannot read a block entity,
# so the port publishes the fraction from the machine's tick and notifies the comparator when it
# changes — the wire is read again without nudging the comparator.
[ "$(block_name "$PUX" "$PUY" "$PUZ")" = "$PURIFIER" ] \
    || fail "the purifier from phase AJ is gone; the comparator rig needs it"
# An uncursed item in the purge slot would make the action spend blood mid-phase.
empty_hand
stand_click "$PUX" "$PUY" "$PUZ" .5 "$PURIFIER"
purifier "$PUX" "$PUY" "$PUZ"
[ "$PURGE_ITEM" = empty ] \
    || fail "the purge slot still holds $PURGE_ITEM before the comparator phase"
say "evilcraft blood $PUX $PUY $PUZ $PURIFIER_TANK"
ctl wait 12 >/dev/null
purifier "$PUX" "$PUY" "$PUZ"
[ "$TANK" = "$PURIFIER_TANK" ] || fail "the purifier tank is $TANK mB, expected $PURIFIER_TANK"
comparator_rig "$PUX" "$PUY" "$PUZ"
FULL_POWERED=$(cmp_powered "$PUX" "$PUY" "$PUZ")
FULL_SIGNAL=$(cmp_signal "$PUX" "$PUY" "$PUZ")
echo "  purifier $PURIFIER_TANK/$PURIFIER_TANK mB: comparator powered=$FULL_POWERED, wire reads $FULL_SIGNAL"
[ "$FULL_POWERED" = true ] || fail "a comparator beside a full purifier must be powered, got '$FULL_POWERED'"
[ "$FULL_SIGNAL" = 15 ] || fail "a full purifier must read comparator 15, got '$FULL_SIGNAL'"

# A tank changing without a block-state change: the port's OutputSignal notification is the only
# thing that makes the comparator read again (no nudge between the three readings).
say "evilcraft blood $PUX $PUY $PUZ 2000"
ctl wait 16 >/dev/null
purifier "$PUX" "$PUY" "$PUZ"
[ "$TANK" = 2000 ] || fail "the purifier tank is $TANK mB after setting 2,000"
TWO_SIGNAL=$(cmp_signal "$PUX" "$PUY" "$PUZ")
echo "  purifier 2000/$PURIFIER_TANK mB: wire reads $TWO_SIGNAL (ceil(15 x 2000 / 3000) = 10)"
[ "$TWO_SIGNAL" = 10 ] \
    || fail "2,000 of 3,000 mB is ceil(10.0) = comparator 10, got '$TWO_SIGNAL'"
if [ "$SELFTEST" = comparator ]; then
    echo "  SELFTEST: asserting the 2,000 mB reading is NOT 10 (this must fail)"
    [ "$TWO_SIGNAL" != 10 ] || fail "SELFTEST flipped: the comparator read $TWO_SIGNAL at 2,000 mB, as it should"
fi

say "evilcraft blood $PUX $PUY $PUZ 1800"
ctl wait 16 >/dev/null
NINE_SIGNAL=$(cmp_signal "$PUX" "$PUY" "$PUZ")
echo "  purifier 1800/$PURIFIER_TANK mB: wire reads $NINE_SIGNAL (ceil(15 x 1800 / 3000) = 9)"
[ "$NINE_SIGNAL" = 9 ] \
    || fail "1,800 of 3,000 mB is ceil(9.0) = comparator 9, got '$NINE_SIGNAL'"

echo "== AK: a comparator facing vanilla stone reads 0 (the vanilla differential) =="
STONE_X=200; STONE_Y=101; STONE_Z=10
ctl command "execute in minecraft:the_end run setblock $STONE_X $STONE_Y $STONE_Z minecraft:stone" >/dev/null
ctl wait 5 >/dev/null
comparator_rig "$STONE_X" "$STONE_Y" "$STONE_Z"
STONE_SIGNAL=$(cmp_signal "$STONE_X" "$STONE_Y" "$STONE_Z")
STONE_POWERED=$(cmp_powered "$STONE_X" "$STONE_Y" "$STONE_Z")
echo "  stone: comparator powered=$STONE_POWERED, wire reads $STONE_SIGNAL"
[ "$STONE_SIGNAL" = 0 ] || fail "a comparator facing stone must read 0, got '$STONE_SIGNAL'"
[ "$STONE_POWERED" = false ] || fail "a comparator facing stone must be unpowered, got '$STONE_POWERED'"

echo "== AL: the Blood Chest's 1-in-10,000 curse roll on a repaired damage point =="
# The artefact (`DamageableItemRepairAction.repair`, line 41) gates the curse on four
# conditions: !isBulk (the ordinary Blood Chest, not the Colossal's bulk action),
# addRandomBadEnchants=true, chance>=0 and random.nextInt(chance) == 0. A win picks a
# random `#minecraft:curse` tag entry (binding or vanishing curse) at level 1. The
# harness arms the draw for one chest position, so roll 0 and roll 9,999 can both be
# reached in game; the default (no armed draw) still uses the level's random stream.
CURSE_X=$((X0 + 6)); CURSE_Y=101; CURSE_Z=-12
ctl command "execute in minecraft:the_end run setblock $CURSE_X $CURSE_Y $CURSE_Z $CHEST" >/dev/null
ctl wait 10 >/dev/null
[ "$(block_name "$CURSE_X" "$CURSE_Y" "$CURSE_Z")" = "$CHEST" ] \
    || fail "the curse-roll chest did not place at $CURSE_X,$CURSE_Y,$CURSE_Z"
# Damage first with an **empty** tank: a funded chest repairs during the setup read
# (measured: a 2,000 mB chest took a damage-250 pickaxe to 242 in the 12 ticks the
# readout waits), so the starting damage would not be the value the scenario set.
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
give_to "$CURSE_X" "$CURSE_Y" "$CURSE_Z" minecraft:diamond_pickaxe
say "evilcraft damage $CURSE_X $CURSE_Y $CURSE_Z 0 250"
ctl wait 12 >/dev/null
info "$CURSE_X" "$CURSE_Y" "$CURSE_Z"
[ "${SLOT0_ITEM:-}" = minecraft:diamond_pickaxe ] \
    || fail "the curse chest's slot 0 holds ${SLOT0_ITEM:-nothing}, expected a clean pickaxe"
[ "$SLOT0_DAMAGE" = 250 ] || fail "the curse chest's pickaxe was not damaged (reads $SLOT0_DAMAGE)"
saved_item "$CURSE_X" "$CURSE_Y" "$CURSE_Z" 0
eval "$(python3 "$PORT/tools/parse_enchants.py" "$SAVED_ITEM")"
[ "$ok" = 0 ] || fail "the fresh pickaxe already carries enchantments: $SAVED_ITEM"
echo "  a clean damage-250 pickaxe in an unfunded chest carries no enchantments"

# Roll 0, curse index 1 = the artefact's `minecraft:vanishing_curse` tag entry.
say "evilcraft blood $CURSE_X $CURSE_Y $CURSE_Z 2000"
say "evilcraft curse $CURSE_X $CURSE_Y $CURSE_Z 0 1"
ctl wait 8 >/dev/null
info "$CURSE_X" "$CURSE_Y" "$CURSE_Z"
CURSE_DAMAGE_BEFORE=$SLOT0_DAMAGE
CURSE_TANK_BEFORE=$TANK
ctl wait 40 >/dev/null
info "$CURSE_X" "$CURSE_Y" "$CURSE_Z"
CURSE_DAMAGE_AFTER=$SLOT0_DAMAGE
saved_item "$CURSE_X" "$CURSE_Y" "$CURSE_Z" 0
eval "$(python3 "$PORT/tools/parse_enchants.py" "$SAVED_ITEM")"
echo "  roll 0: damage $CURSE_DAMAGE_BEFORE -> $CURSE_DAMAGE_AFTER, tank $CURSE_TANK_BEFORE -> $TANK, $SAVED_ITEM"
[ "$ok" = 1 ] || fail "roll 0 added no enchantment component: '$SAVED_ITEM'"
[ "$CURSE_DAMAGE_AFTER" -lt "$CURSE_DAMAGE_BEFORE" ] \
    || fail "roll 0 did not repair the pickaxe ($CURSE_DAMAGE_BEFORE -> $CURSE_DAMAGE_AFTER)"
[ "$TANK" -lt "$CURSE_TANK_BEFORE" ] \
    || fail "roll 0 repaired without spending blood ($CURSE_TANK_BEFORE -> $TANK)"
[ "$ench" = "minecraft:vanishing_curse@1" ] \
    || fail "roll 0 added '$ench', expected the artefact's minecraft:vanishing_curse@1"
if [ "$SELFTEST" = curse ]; then
    echo "  SELFTEST: asserting roll 0 added NO curse (this must fail)"
    [ "$ench" != "minecraft:vanishing_curse@1" ] \
        || fail "SELFTEST flipped: roll 0 added $ench, as it should"
fi

# The differential: a second, otherwise identical chest at roll 9,999 (inside
# nextInt's domain, but not the winning roll) repairs just as much and adds nothing.
NO_CURSE_X=$((X0 + 8)); NO_CURSE_Z=-12
ctl command "execute in minecraft:the_end run setblock $NO_CURSE_X $CURSE_Y $NO_CURSE_Z $CHEST" >/dev/null
ctl wait 10 >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
give_to "$NO_CURSE_X" "$CURSE_Y" "$NO_CURSE_Z" minecraft:diamond_pickaxe
say "evilcraft damage $NO_CURSE_X $CURSE_Y $NO_CURSE_Z 0 250"
ctl wait 12 >/dev/null
say "evilcraft blood $NO_CURSE_X $CURSE_Y $NO_CURSE_Z 2000"
say "evilcraft curse $NO_CURSE_X $CURSE_Y $NO_CURSE_Z 9999 1"
ctl wait 8 >/dev/null
info "$NO_CURSE_X" "$CURSE_Y" "$NO_CURSE_Z"
NO_DAMAGE_BEFORE=$SLOT0_DAMAGE
NO_TANK_BEFORE=$TANK
ctl wait 40 >/dev/null
info "$NO_CURSE_X" "$CURSE_Y" "$NO_CURSE_Z"
NO_DAMAGE_AFTER=$SLOT0_DAMAGE
saved_item "$NO_CURSE_X" "$CURSE_Y" "$NO_CURSE_Z" 0
eval "$(python3 "$PORT/tools/parse_enchants.py" "$SAVED_ITEM")"
echo "  roll 9999: damage $NO_DAMAGE_BEFORE -> $NO_DAMAGE_AFTER, tank $NO_TANK_BEFORE -> $TANK, $SAVED_ITEM"
[ "$ok" = 0 ] || fail "roll 9999 added an enchantment: '$SAVED_ITEM'"
[ "$NO_DAMAGE_AFTER" -lt "$NO_DAMAGE_BEFORE" ] \
    || fail "roll 9999 did not repair the pickaxe ($NO_DAMAGE_BEFORE -> $NO_DAMAGE_AFTER)"
[ "$TANK" -lt "$NO_TANK_BEFORE" ] \
    || fail "roll 9999 repaired without spending blood ($NO_TANK_BEFORE -> $TANK)"
echo "  the same tool, chest, tank and 40 ticks: roll 0 curses, roll 9,999 stays clean (the gate is roll == 0)"

# ---- Slice 14: the undead wood set (data, the jar's own recipes) ----
echo "== AM: the undead log is given, placed with its axis from the clicked face, and an unknown id is refused =="
LOG=evilcraft:undead_log
WOOD_X=$X0; WOOD_Y=101; WOOD_Z=0
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
ctl give "$LOG" 1 >/dev/null
ctl wait 4 >/dev/null
WOOD_INV=$(ctl inventory | jq -r --arg i "$LOG" '.counts[$i] // 0')
echo "  $LOG given 1: the parsed inventory count is $WOOD_INV"
[ "$WOOD_INV" = 1 ] || fail "giving $LOG 1 left $WOOD_INV in the inventory, expected exactly 1"
# The up face of the floor below gives axis=y, and the block must be the carried log.
ctl command "execute in minecraft:the_end run setblock $WOOD_X 100 $WOOD_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $WOOD_X $WOOD_Y $WOOD_Z minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((WOOD_X - 2)).5 101 $((WOOD_Z + 1)).5" >/dev/null
# The End spawns endermen into the arena as ticks pass; one in the target cell makes `ctl
# place` answer "the block did not change (blocked by an entity)" (the slice-14 AM flake).
ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block "$WOOD_X" 100 "$WOOD_Z" up >/dev/null 2>&1 || true
reply=$(ctl place "$WOOD_X" "$WOOD_Y" "$WOOD_Z" --item "$LOG" 2>&1) \
    || fail "ctl place $LOG failed: $(tr -d '\n' <<<"$reply" | cut -c1-200)"
ctl wait 10 >/dev/null
WOOD_NAME=$(block_name "$WOOD_X" "$WOOD_Y" "$WOOD_Z")
WOOD_AXIS=$(block_prop "$WOOD_X" "$WOOD_Y" "$WOOD_Z" axis)
echo "  placed at $WOOD_X,$WOOD_Y,$WOOD_Z: name '$WOOD_NAME', axis '$WOOD_AXIS'"
[ "$WOOD_NAME" = "$LOG" ] || fail "the placed block is '$WOOD_NAME', expected $LOG"
if [ "$SELFTEST" = wood ]; then
    echo "  SELFTEST: asserting the block name is NOT $LOG (this must fail)"
    [ "$WOOD_NAME" != "$LOG" ] \
        || fail "SELFTEST flipped: the block name is $WOOD_NAME, as it should"
fi
[ "$WOOD_AXIS" = y ] || fail "a log placed on the up face has axis '$WOOD_AXIS', expected y"
# The same item against a vertical face takes a horizontal axis: the state comes
# from the click, not from a constant in the block declaration. Give a second log
# first — the first placement consumed the one the inventory assertion just read.
ctl give "$LOG" 1 >/dev/null
ctl wait 4 >/dev/null
WOOD_SIDE_Z=2
# `ctl place` picks the FIRST solid neighbour face in down/up/north/south/west/east
# order (horizon-client agent.rs FACES), not where we aim. The arena floor under
# every cell would win with the down face (axis y), so clear it here and leave only
# the west neighbour — the log then attaches to a horizontal face (axis x).
ctl command "execute in minecraft:the_end run setblock $WOOD_X 100 $WOOD_SIDE_Z minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((WOOD_X - 1)) $WOOD_Y $WOOD_SIDE_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $WOOD_X $WOOD_Y $WOOD_SIDE_Z minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((WOOD_X + 2)).5 101 $((WOOD_SIDE_Z + 1)).5" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $((WOOD_X - 1)) $WOOD_Y $WOOD_SIDE_Z east >/dev/null 2>&1 || true
reply=$(ctl place "$WOOD_X" "$WOOD_Y" "$WOOD_SIDE_Z" --item "$LOG" 2>&1) \
    || fail "ctl place $LOG against a side face failed: $(tr -d '\n' <<<"$reply" | cut -c1-200)"
ctl wait 10 >/dev/null
SIDE_NAME=$(block_name "$WOOD_X" "$WOOD_Y" "$WOOD_SIDE_Z")
SIDE_AXIS=$(block_prop "$WOOD_X" "$WOOD_Y" "$WOOD_SIDE_Z" axis)
echo "  the same item against an east face: name '$SIDE_NAME', axis '$SIDE_AXIS'"
[ "$SIDE_NAME" = "$LOG" ] || fail "the side-placed block is '$SIDE_NAME', expected $LOG"
[ "$SIDE_AXIS" = x ] || fail "a log placed against an east face has axis '$SIDE_AXIS', expected x"
# An unknown id is refused, not handed out as a nameless stack.
UNKNOWN_WOOD=$(ctl give evilcraft:no_such_wood 1 2>&1) && \
    fail "evilcraft:no_such_wood was given: $UNKNOWN_WOOD"
echo "  $(tr -d '\n' <<<"$UNKNOWN_WOOD" | cut -c1-160)"

echo "== AN: every carried undead-wood recipe is crafted the way its jar file declares =="
# The campaign's dialect prover drives a real crafting table: it gives the declared
# ingredients, places them in the grid, asserts the output id/count, shift-clicks the
# result into the inventory and checks the ingredients were consumed. One spec per
# recipe, so every recipe family has its own table and proof, not just the planks.
# The prover is vendored in this port's tools/ (byte-identical to the campaign
# `ports/tools/check_261_dialect.py`) so the hosted layout, whose root is this port,
# can run it; locally the vendored copy is used too, keeping one path.
DIALECT="$PORT/tools/check_261_dialect.py"
[ -f "$DIALECT" ] || DIALECT="$PORT/../tools/check_261_dialect.py"
for proof in undead_planks undead_wood undead_wood_stripped undead_planks_stairs undead_slab undead_fence undead_fence_gate; do
    echo "  -- $proof --"
    python3 "$DIALECT" prove \
        --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
        --spec "$PORT/tools/wood-proof-$proof.json" \
        || fail "the $proof proof failed"
done
echo "  all seven jar recipes: declared output, count, consumed ingredients and a dropped log"

echo "== AU: the dark-ore feature generates, and its ore drops Dark Gems (0.2.19) =="
# `worldgen/feature/ore_dark.json` (the jar's `minecraft:ore` configured feature, size 4,
# targets stone/deepslate ore replaceables) + both placed features + the
# `neoforge:add_features` biome modifier, carried in the 26.3 folders the loader admits
# (the actuallyadditions black-quartz precedent at this pin). Rig: build a stone box in
# the arena's loaded chunk, `/place feature` into it, find-block the generated ore, mine
# that exact cell in survival. SELFTEST=worldgen flips the generation count (must FAIL).
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null
# The ore feature declines an origin above the column's ocean-floor height (the
# actuallyadditions rig at this pin): a stone box built in the End arena generated
# nothing (run 49699171516), so generate into natural overworld stone underground,
# at the proven rig's coordinates.
ctl command "execute in minecraft:overworld run tp @s 8.5 41 -170.5" >/dev/null
ctl wait 20 >/dev/null
FEATURE_REPLY=$(ctl command "place feature evilcraft:ore_dark 8 40 -170" 2>&1)
echo "  place feature: $FEATURE_REPLY"
case "$FEATURE_REPLY" in
    *"Can't find element"*) fail "the configured feature did not register in minecraft:worldgen/feature: $FEATURE_REPLY" ;;
esac
GEN_FOUND=$(ctl find-block evilcraft:dark_ore 16)
echo "  find-block generated dark ore: $(jq -c '{block, count, nearest: (.nearest[0] // null)}' <<<"$GEN_FOUND")"
GEN_COUNT=$(jq -r '.count' <<<"$GEN_FOUND")
if [ "$SELFTEST" = worldgen ]; then
    echo "  SELFTEST: asserting the feature generated no ore (this must fail)"
    [ "$GEN_COUNT" = 0 ] \
        || fail "SELFTEST flipped: the feature generated $GEN_COUNT dark ore block(s), as it should"
fi
[ "$GEN_COUNT" -ge 1 ] || fail "place feature generated no dark ore near 8,40,-170: $GEN_FOUND"
GEN_POS=$(jq -r '.nearest[0].pos | @tsv' <<<"$GEN_FOUND")
GEN_OX=$(cut -f1 <<<"$GEN_POS"); GEN_OY=$(cut -f2 <<<"$GEN_POS"); GEN_OZ=$(cut -f3 <<<"$GEN_POS")
echo "  generated dark ore at $GEN_OX,$GEN_OY,$GEN_OZ (count $GEN_COUNT in radius 16)"
ctl command "execute in minecraft:overworld run fill $GEN_OX $GEN_OY $((GEN_OZ + 1)) $GEN_OX $((GEN_OY + 1)) $((GEN_OZ + 4)) minecraft:air" >/dev/null
ctl wait 6 >/dev/null
GEN_AT=$(ctl block "$GEN_OX" "$GEN_OY" "$GEN_OZ" | jq -r '.name // .block // empty')
echo "  block($GEN_OX,$GEN_OY,$GEN_OZ) = $GEN_AT"
[ "$GEN_AT" = "evilcraft:dark_ore" ] || fail "the generated ore cell did not read back: $GEN_AT"
ctl command "gamemode survival @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:iron_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 3 >/dev/null
ctl command "execute in minecraft:overworld run tp @s $GEN_OX.5 $GEN_OY $((GEN_OZ + 4)).5" >/dev/null
ctl wait 6 >/dev/null
GEN_BREAK=$(ctl break "$GEN_OX" "$GEN_OY" "$GEN_OZ") || fail "the generated dark ore did not break: $GEN_BREAK"
echo "  break (generated dark ore): $(jq -c '{drops, picked_up, items_left_on_ground}' <<<"$GEN_BREAK")"
GEN_GEMS=$(jq -r '.drops["evilcraft:dark_gem"] // 0' <<<"$GEN_BREAK")
[ "$GEN_GEMS" -ge 4 ] && [ "$GEN_GEMS" -le 5 ] \
    || fail "the generated dark ore dropped $GEN_GEMS Dark Gems, expected the jar's uniform 4..5: $GEN_BREAK"
[ "$(jq -r '.drops["evilcraft:dark_gem_crushed"] // 0' <<<"$GEN_BREAK")" = 0 ] \
    || fail "a plain pickaxe dropped Crushed Dark Gems, which the jar gates on Fortune: $GEN_BREAK"
echo "  the generated dark ore dropped $GEN_GEMS Dark Gems (the jar's uniform 4..5, no crushed without Fortune)"
ctl wait 10 >/dev/null
GEN_GONE=$(ctl block "$GEN_OX" "$GEN_OY" "$GEN_OZ" | jq -r '.name // .block // empty')
[ "$GEN_GONE" = "minecraft:air" ] || fail "the generated dark ore was not broken ($GEN_GONE)"
# The deepslate target: the same feature at y=-20, in the overworld's deepslate layer,
# generates the deepslate ore.
ctl command "execute in minecraft:overworld run tp @s 8.5 -19 -180.5" >/dev/null
ctl wait 20 >/dev/null
ctl command "place feature evilcraft:ore_dark 8 -20 -180" >/dev/null
GEN_D_FOUND=$(ctl find-block evilcraft:dark_ore_deepslate 16)
GEN_D_COUNT=$(jq -r '.count' <<<"$GEN_D_FOUND")
echo "  find-block generated deepslate dark ore near 8,-20,-180: count $GEN_D_COUNT"
[ "$GEN_D_COUNT" -ge 1 ] || fail "place feature generated no deepslate dark ore: $GEN_D_FOUND"
GEN_D_POS=$(jq -r '.nearest[0].pos | @tsv' <<<"$GEN_D_FOUND")
GEN_D_AT=$(ctl block "$(cut -f1 <<<"$GEN_D_POS")" "$(cut -f2 <<<"$GEN_D_POS")" "$(cut -f3 <<<"$GEN_D_POS")" | jq -r '.name // .block // empty')
echo "  deepslate ore cell reads $GEN_D_AT"
[ "$GEN_D_AT" = "evilcraft:dark_ore_deepslate" ] || fail "the generated deepslate ore cell did not read back: $GEN_D_AT"
# Fortune and silk touch on setblock ore (the placed-ore loot legs): Fortune adds the
# crushed pool, silk touch drops the ore block itself and nothing else.
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null
# Stand in the arena before the setblock: a write into an unloaded chunk is refused
# ("That position is not loaded", run 51347842674), which left the old block to be mined.
ctl command "execute in minecraft:the_end run tp @s 202.5 101 4.5" >/dev/null
ctl wait 8 >/dev/null
ctl command "execute in minecraft:the_end run setblock 202 101 0 evilcraft:dark_ore" >/dev/null
ctl command 'give @s minecraft:iron_pickaxe[minecraft:enchantments={"minecraft:fortune":3}]' >/dev/null
ctl wait 4 >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl select minecraft:iron_pickaxe >/dev/null
ctl wait 4 >/dev/null
FORT_BREAK=$(ctl break 202 101 0) || fail "the Fortune-mined dark ore did not break: $FORT_BREAK"
echo "  break (fortune dark ore): $(jq -c '{drops, picked_up, items_left_on_ground}' <<<"$FORT_BREAK")"
[ "$(jq -r '.drops["evilcraft:dark_gem_crushed"] // 0' <<<"$FORT_BREAK")" -ge 1 ] \
    || fail "Fortune dropped no Crushed Dark Gem: $FORT_BREAK"
[ "$(jq -r '.drops["evilcraft:dark_gem"] // 0' <<<"$FORT_BREAK")" -ge 4 ] \
    || fail "Fortune dropped fewer than the base 4 Dark Gems: $FORT_BREAK"
echo "  Fortune dropped Crushed Dark Gems beside the base gems (the jar's second pool)"
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 202.5 101 4.5" >/dev/null
ctl wait 8 >/dev/null
ctl command "execute in minecraft:the_end run setblock 202 101 0 evilcraft:dark_ore" >/dev/null
ctl command 'give @s minecraft:iron_pickaxe[minecraft:enchantments={"minecraft:silk_touch":1}]' >/dev/null
ctl wait 4 >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl select minecraft:iron_pickaxe >/dev/null
ctl wait 4 >/dev/null
SILK_BREAK=$(ctl break 202 101 0) || fail "the silk-touch dark ore did not break: $SILK_BREAK"
echo "  break (silk dark ore): $(jq -c '{drops, picked_up, items_left_on_ground}' <<<"$SILK_BREAK")"
[ "$(jq -r '.drops["evilcraft:dark_ore"] // 0' <<<"$SILK_BREAK")" -ge 1 ] \
    || fail "silk touch did not drop the dark ore block: $SILK_BREAK"
[ "$(jq -r '.drops["evilcraft:dark_gem"] // 0' <<<"$SILK_BREAK")" = 0 ] \
    || fail "silk touch dropped Dark Gems as well: $SILK_BREAK"
echo "  silk touch dropped the dark ore block and no gem (the table's other alternative)"
# The differential: the same break on plain stone drops cobblestone, no gems.
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 202.5 101 4.5" >/dev/null
ctl wait 8 >/dev/null
ctl command "execute in minecraft:the_end run setblock 202 101 0 minecraft:stone" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:iron_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
STONE_BREAK=$(ctl break 202 101 0) || fail "the differential stone did not break: $STONE_BREAK"
[ "$(jq -r '.drops["minecraft:cobblestone"] // 0' <<<"$STONE_BREAK")" -ge 1 ] \
    || fail "the same break on stone did not drop cobblestone: $STONE_BREAK"
[ "$(jq -r '.drops["evilcraft:dark_gem"] // 0' <<<"$STONE_BREAK")" = 0 ] \
    || fail "stone dropped Dark Gems: $STONE_BREAK"
echo "  stone at the same cell dropped cobblestone and no gems (the vanilla differential)"
ctl command "execute in minecraft:the_end run fill 200 96 2 206 99 8 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run fill 200 96 -8 206 99 -2 minecraft:air" >/dev/null
ctl command "gamemode creative @s" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 200.5 101 0.5" >/dev/null
ctl wait 10 >/dev/null

echo "== AV: a Dark Gem is infused into a Dark Power Gem for 250 mB in 200 ticks (0.2.20) =="
# `base/dark_power_gem.json` (0.2.20): dark_gem -> dark_power_gem, 250 mB over 200 ticks,
# no tier field (upstream reads 0). A stick is the differential: it matches no file, so
# the same tank and window leave it untouched. SELFTEST=powergem inverts AV's output
# equality (must FAIL).
load_slot "$IX" 101 0 3 empty
load_slot "$IX" 101 0 1 evilcraft:dark_gem
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 280 >/dev/null
infuser "$IX" 101 0
[ "$RECIPES" = 26 ] && [ "$CARRIED" = 26 ] \
    || fail "the infuser reads $RECIPES/$CARRIED recipe files, expected 26/26"
POWER_GEM_WANT=evilcraft:dark_power_gem
[ "$OUT_ITEM" = "$POWER_GEM_WANT" ] \
    || fail "a dark gem became $OUT_ITEM at tier 0, expected $POWER_GEM_WANT"
if [ "$SELFTEST" = powergem ]; then
    echo "  SELFTEST: asserting the dark gem was not infused (this must fail)"
    [ "$OUT_ITEM" != "$POWER_GEM_WANT" ] \
        || fail "SELFTEST flipped: the dark gem became $POWER_GEM_WANT, as it should"
fi
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT dark power gems, expected 1"
[ "$IN_ITEM" = empty ] || fail "the dark gem survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = $((TANK_CAPACITY - 250)) ] \
    || fail "the infusion left $TANK mB, expected $((TANK_CAPACITY - 250)) (250 mB spent)"
echo "  tier 0: dark_gem -> dark_power_gem@1 for 250 mB in 200 ticks, tank $TANK"
take_output evilcraft:dark_power_gem 1
# The differential: a stick is no file's input, so it stays and no blood moves.
load_slot "$IX" 101 0 1 minecraft:stick
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 280 >/dev/null
infuser "$IX" 101 0
[ "$IN_ITEM" = minecraft:stick ] || fail "a stick was consumed ($IN_ITEM@$IN_COUNT)"
[ "$OUT_ITEM" = empty ] || fail "a stick was infused into $OUT_ITEM"
[ "$TANK" = "$TANK_CAPACITY" ] || fail "a stick spent $((TANK_CAPACITY - TANK)) mB"
echo "  280 ticks: a stick matches no recipe, it stays and the tank stays $TANK mB"
load_slot "$IX" 101 0 1 empty

echo "== AW: the bowl chain - craft, dust, infuse at tier 3 (0.2.21) =="
# `core/bowl_of_promises_tier0..3.json` (0.2.21): the dusted bowl infuses into the bowl of
# its machine's tier for 5,000 mB over 1,000 ticks. The chain's root is the two crafting
# files: three Dark Power Gems make the empty bowl, which two Crushed Dark Gems dust. The
# same dusted bowl in a promise-less machine makes the tier-0 bowl, which is the tier
# selection's differential; SELFTEST=bowl inverts AW's tier-3 output equality (must FAIL).
ctl command "gamemode creative @s" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 200.5 101 0.5" >/dev/null
ctl wait 10 >/dev/null
for proof in bowl_of_promises_empty bowl_of_promises_dusted; do
    echo "  -- $proof --"
    python3 "$DIALECT" prove \
        --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
        --spec "$PORT/tools/bowl-proof-$proof.json" \
        || fail "the $proof bowl crafting proof failed"
done
echo "  both bowl crafting files: declared output, count and consumed ingredients"
# The prover leaves the crafting table's screen open; a menu click on the infuser
# would go to that screen instead of the world (the AW run failed exactly there).
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
load_slot "$IX" 101 0 3 evilcraft:promise_tier_3
ctl wait 12 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 3 ] || fail "the tier-3 promise left the machine at tier $TIER"
load_slot "$IX" 101 0 1 evilcraft:bowl_of_promises_dusted
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 1120 >/dev/null
infuser "$IX" 101 0
[ "$RECIPES" = 26 ] && [ "$CARRIED" = 26 ] \
    || fail "the infuser reads $RECIPES/$CARRIED recipe files, expected 26/26"
BOWL_WANT=evilcraft:bowl_of_promises_tier3
[ "$OUT_ITEM" = "$BOWL_WANT" ] \
    || fail "a dusted bowl became $OUT_ITEM at tier 3, expected $BOWL_WANT"
if [ "$SELFTEST" = bowl ]; then
    echo "  SELFTEST: asserting the dusted bowl was not infused (this must fail)"
    [ "$OUT_ITEM" != "$BOWL_WANT" ] \
        || fail "SELFTEST flipped: the dusted bowl became $BOWL_WANT, as it should"
fi
[ "$OUT_COUNT" = 1 ] || fail "the infusion made $OUT_COUNT tier-3 bowls, expected 1"
[ "$IN_ITEM" = empty ] || fail "the dusted bowl survived the infusion ($IN_ITEM@$IN_COUNT)"
[ "$TANK" = $((TANK_CAPACITY - 5000)) ] \
    || fail "the infusion left $TANK mB, expected $((TANK_CAPACITY - 5000)) (5,000 mB spent)"
echo "  tier 3: dusted bowl -> bowl_of_promises_tier3@1 for 5,000 mB in 1,000 ticks, tank $TANK"
take_output "$BOWL_WANT" 1
# The tier differential: the same input in a promise-less machine picks the tier-0 file.
load_slot "$IX" 101 0 3 empty
ctl wait 12 >/dev/null
infuser "$IX" 101 0
[ "$TIER" = 0 ] || fail "clearing the promise left the machine at tier $TIER, expected 0"
load_slot "$IX" 101 0 1 evilcraft:bowl_of_promises_dusted
say "evilcraft blood $IX 101 0 $TANK_CAPACITY"
ctl wait 1120 >/dev/null
infuser "$IX" 101 0
[ "$OUT_ITEM" = evilcraft:bowl_of_promises_tier0 ] \
    || fail "the same dusted bowl became $OUT_ITEM at tier 0, expected bowl_of_promises_tier0"
[ "$TANK" = $((TANK_CAPACITY - 5000)) ] \
    || fail "the tier-0 infusion left $TANK mB, expected $((TANK_CAPACITY - 5000))"
echo "  tier 0: the same dusted bowl -> bowl_of_promises_tier0@1 for 5,000 mB (the tier selection)"
take_output evilcraft:bowl_of_promises_tier0 1

echo "== AX: the dark-gem block pair - nine gems <-> one block, and the Dark Power Gem Block infusion (0.2.22) =="
# `crafting/dark_block.json` + `dark_gem.json` (and the power-gem pair, 0.2.22): a full
# 3x3 of gems packs into one block, and the block unpacks back into nine. The dark block
# is placed, mined in survival (its own loot table) and the *mined* block is what the
# table unpacks - the same stack, not a fresh one. `base/dark_power_gem_block.json`
# turns a Dark Block into a Dark Power Gem Block for 2,250 mB over 1,800 ticks at tier 0.
# SELFTEST=darkblock inverts the nine-gem count (must FAIL).
ctl command "gamemode creative @s" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 10 >/dev/null
echo "  -- dark_block: nine Dark Gems -> one Dark Block --"
python3 "$DIALECT" prove --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
    --spec "$PORT/tools/dark-proof-dark_block.json" \
    || fail "the dark_block packing proof failed"
# The prover leaves the crafting table's screen open; a world click would go to it.
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
# Place it, read it back, and mine it in survival: the loot table and the mineable tag.
DARK_DX=203; DARK_DZ=6
ctl command "clear @s" >/dev/null
ctl give evilcraft:dark_block 1 >/dev/null
ctl command "execute in minecraft:the_end run setblock $DARK_DX 100 $DARK_DZ minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $DARK_DX 101 $DARK_DZ minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((DARK_DX - 2)).5 101 $((DARK_DZ + 1)).5" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block "$DARK_DX" 100 "$DARK_DZ" up >/dev/null 2>&1 || true
DARK_REPLY=$(ctl place "$DARK_DX" 101 "$DARK_DZ" --item evilcraft:dark_block 2>&1) \
    || fail "ctl place evilcraft:dark_block failed: $(tr -d '\n' <<<"$DARK_REPLY" | cut -c1-200)"
ctl wait 10 >/dev/null
DARK_NAME=$(block_name "$DARK_DX" 101 "$DARK_DZ")
echo "  placed at $DARK_DX,101,$DARK_DZ: name '$DARK_NAME'"
[ "$DARK_NAME" = evilcraft:dark_block ] || fail "the placed block is '$DARK_NAME', expected evilcraft:dark_block"
ctl command "gamemode survival @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:iron_pickaxe 1" >/dev/null
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
break_survival "$DARK_DX" 101 "$DARK_DZ" evilcraft:dark_block minecraft:iron_pickaxe
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
echo "  -- dark_gem: the mined Dark Block -> nine Dark Gems --"
# The keep proof leaves the carried inventory as it is, and a previous phase's
# ore drops may still lie on the floor for `ctl collect` to pick up (measured:
# 5 gems from AU made the total 14): assert the *delta* the unpack added.
GEMS_BEFORE=$(ctl inventory | jq -r --arg i evilcraft:dark_gem '.counts[$i] // 0')
python3 "$DIALECT" prove --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
    --spec "$PORT/tools/dark-proof-dark_gem.json" \
    || fail "the dark_gem unpacking proof failed"
GEMS_AFTER=$(ctl inventory | jq -r --arg i evilcraft:dark_gem '.counts[$i] // 0')
GEMS=$((GEMS_AFTER - GEMS_BEFORE))
[ "$GEMS" = 9 ] || fail "the block unpacked into $GEMS Dark Gems, expected 9 (carried $GEMS_BEFORE before, $GEMS_AFTER after)"
echo "  nine gems -> one block -> mined back -> $GEMS gems"
if [ "$SELFTEST" = darkblock ]; then
    echo "  SELFTEST: asserting the block did not unpack into 9 gems (this must fail)"
    [ "$GEMS" != 9 ] || fail "SELFTEST flipped: the block unpacked into $GEMS Dark Gems, as it should"
fi
echo "  -- dark_power_gem_block: nine Dark Power Gems -> one block, and back --"
python3 "$DIALECT" prove --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
    --spec "$PORT/tools/dark-proof-dark_power_gem_block.json" \
    || fail "the dark_power_gem_block packing proof failed"
python3 "$DIALECT" prove --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
    --spec "$PORT/tools/dark-proof-dark_power_gem.json" \
    || fail "the dark_power_gem unpacking proof failed"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
# The infusion: dark_block + 2,250 mB -> dark_power_gem_block in 1,800 ticks, no tier.
infuse evilcraft:dark_block evilcraft:dark_power_gem_block 1 2250 1800
[ "$RECIPES" = 26 ] && [ "$CARRIED" = 26 ] \
    || fail "the infuser reads $RECIPES/$CARRIED recipe files, expected 26/26"
# The infused block places and reads back.
ctl command "execute in minecraft:the_end run setblock $DARK_DX 100 $((DARK_DZ + 2)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $DARK_DX 101 $((DARK_DZ + 2)) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((DARK_DX - 2)).5 101 $((DARK_DZ + 3)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block "$DARK_DX" 100 $((DARK_DZ + 2)) up >/dev/null 2>&1 || true
DARK_POWER_REPLY=$(ctl place "$DARK_DX" 101 $((DARK_DZ + 2)) --item evilcraft:dark_power_gem_block 2>&1) \
    || fail "ctl place evilcraft:dark_power_gem_block failed: $(tr -d '\n' <<<"$DARK_POWER_REPLY" | cut -c1-200)"
ctl wait 10 >/dev/null
DARK_POWER_NAME=$(block_name "$DARK_DX" 101 $((DARK_DZ + 2)))
echo "  placed at $DARK_DX,101,$((DARK_DZ + 2)): name '$DARK_POWER_NAME'"
[ "$DARK_POWER_NAME" = evilcraft:dark_power_gem_block ] \
    || fail "the placed block is '$DARK_POWER_NAME', expected evilcraft:dark_power_gem_block"
# One frame of the pair, inside this same leg: the workflow exports it as e2e-shots and
# the report read-opens it (the visual check, not a replacement for the assertions).
ctl look-at-block "$DARK_DX" 101 $((DARK_DZ + 2)) >/dev/null 2>&1 || true
SHOT="${SHOT_DIR:-$SCRATCH}/dark-gem-block-pair.png"
mkdir -p "$(dirname "$SHOT")"
ctl screenshot "$SHOT" >/dev/null || fail "the screenshot failed"
echo "  shot: $SHOT (the Dark Power Gem Block at $DARK_DX,101,$((DARK_DZ + 2)), the Dark Block behind it at $DARK_DX,101,$DARK_DZ)"

echo "== AY: the dark brick set - craft, place, mine, stairs, and the Dark Blood Brick infusion (0.2.23) =="
# `crafting/dark_brick.json` (4 stone bricks around a Dark Block -> 4 Dark Bricks),
# `crafting/dark_brick_stairs.json` + `stonecutting/dark_brick_stairs.json`, the
# `base/dark_blood_brick.json` infusion (tier 2, 1,000 mB, 250 ticks) and the infused
# brick's stairs. The brick is placed, mined in survival (its loot table and the
# mineable tag) and the stairs are crafted from it; SELFTEST=darkbrick inverts the
# four-brick count (must FAIL).
ctl command "gamemode creative @s" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 10 >/dev/null
BRICK_X=203; BRICK_Z=-6
ctl command "clear @s" >/dev/null
ctl give minecraft:stone_bricks 4 >/dev/null
ctl give evilcraft:dark_block 1 >/dev/null
echo "  -- dark_brick: 4 stone bricks + a Dark Block -> 4 Dark Bricks --"
python3 "$DIALECT" prove --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
    --spec "$PORT/tools/brick-proof-dark_brick.json" \
    || fail "the dark_brick crafting proof failed"
# The prover leaves the crafting table's screen open; a world click would go to it.
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
BRICK_COUNT=$(ctl inventory | jq -r '.counts["evilcraft:dark_brick"] // 0')
[ "$BRICK_COUNT" = 4 ] || fail "the dark_brick recipe made $BRICK_COUNT bricks, expected 4"
echo "  the dark_brick recipe made $BRICK_COUNT Dark Bricks, the ingredients consumed"
if [ "$SELFTEST" = darkbrick ]; then
    echo "  SELFTEST: asserting the recipe did NOT make 4 bricks (this must fail)"
    [ "$BRICK_COUNT" != 4 ] || fail "SELFTEST flipped: the recipe made $BRICK_COUNT Dark Bricks, as it should"
fi
# Place it, read it back, and mine it in survival: the loot table and the mineable tag.
ctl command "execute in minecraft:the_end run setblock $BRICK_X 100 $BRICK_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $BRICK_X 101 $BRICK_Z minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((BRICK_X - 2)).5 101 $((BRICK_Z + 1)).5" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block "$BRICK_X" 100 "$BRICK_Z" up >/dev/null 2>&1 || true
BRICK_REPLY=$(ctl place "$BRICK_X" 101 "$BRICK_Z" --item evilcraft:dark_brick 2>&1) \
    || fail "ctl place evilcraft:dark_brick failed: $(tr -d '\n' <<<"$BRICK_REPLY" | cut -c1-200)"
ctl wait 10 >/dev/null
BRICK_NAME=$(block_name "$BRICK_X" 101 "$BRICK_Z")
echo "  placed at $BRICK_X,101,$BRICK_Z: name '$BRICK_NAME'"
[ "$BRICK_NAME" = evilcraft:dark_brick ] || fail "the placed block is '$BRICK_NAME', expected evilcraft:dark_brick"
ctl command "gamemode survival @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:iron_pickaxe 1" >/dev/null
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
break_survival "$BRICK_X" 101 "$BRICK_Z" evilcraft:dark_brick minecraft:iron_pickaxe
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
# The stairs: the crafting file (4 from 6 bricks) proved on a fresh six.
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null
ctl give evilcraft:dark_brick 6 >/dev/null
echo "  -- dark_brick_stairs: 6 Dark Bricks -> 4 stairs --"
python3 "$DIALECT" prove --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
    --spec "$PORT/tools/brick-proof-dark_brick_stairs.json" \
    || fail "the dark_brick_stairs crafting proof failed"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
STAIRS_COUNT=$(ctl inventory | jq -r '.counts["evilcraft:dark_brick_stairs"] // 0')
[ "$STAIRS_COUNT" = 4 ] || fail "the stairs recipe made $STAIRS_COUNT stairs, expected 4"
STAIR_X=$BRICK_X; STAIR_Z=$((BRICK_Z - 2))
ctl command "execute in minecraft:the_end run setblock $STAIR_X 100 $STAIR_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $STAIR_X 101 $STAIR_Z minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((STAIR_X - 2)).5 101 $((STAIR_Z + 1)).5" >/dev/null
ctl wait 6 >/dev/null
STAIR_REPLY=$(ctl place "$STAIR_X" 101 "$STAIR_Z" --item evilcraft:dark_brick_stairs 2>&1) \
    || fail "ctl place evilcraft:dark_brick_stairs failed: $(tr -d '\n' <<<"$STAIR_REPLY" | cut -c1-200)"
ctl wait 10 >/dev/null
STAIR_NAME=$(block_name "$STAIR_X" 101 "$STAIR_Z")
echo "  placed at $STAIR_X,101,$STAIR_Z: name '$STAIR_NAME'"
[ "$STAIR_NAME" = evilcraft:dark_brick_stairs ] || fail "the placed stairs is '$STAIR_NAME', expected evilcraft:dark_brick_stairs"
# The infusion: dark_brick + 1,000 mB -> dark_blood_brick in 250 ticks at tier 2.
load_slot "$IX" 101 0 3 evilcraft:promise_tier_2
ctl wait 12 >/dev/null
infuse evilcraft:dark_brick evilcraft:dark_blood_brick 1 1000 250
[ "$RECIPES" = 26 ] && [ "$CARRIED" = 26 ] \
    || fail "the infuser reads $RECIPES/$CARRIED recipe files, expected 26/26"
[ "$TIER" = 2 ] || fail "the tier-2 promise left the machine at tier $TIER"
# The infused brick places and reads back, and its loot table drops it in survival.
# z=-12: `break_survival` stands at x-3, z+1 = (200, -11), clear of the Colossal
# shell blocks left at x 198..200, y 101..103, z -10..-8 (standing at z+1=-9, in
# cell (200,101,-10), is inside a plank, and the 26.4.1 aim ray hits it first).
BLOOD_X=$BRICK_X; BLOOD_Z=$((BRICK_Z - 6))
ctl command "execute in minecraft:the_end run setblock $BLOOD_X 100 $BLOOD_Z minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $BLOOD_X 101 $BLOOD_Z minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((BLOOD_X - 2)).5 101 $((BLOOD_Z + 1)).5" >/dev/null
ctl wait 6 >/dev/null
BLOOD_REPLY=$(ctl place "$BLOOD_X" 101 "$BLOOD_Z" --item evilcraft:dark_blood_brick 2>&1) \
    || fail "ctl place evilcraft:dark_blood_brick failed: $(tr -d '\n' <<<"$BLOOD_REPLY" | cut -c1-200)"
ctl wait 10 >/dev/null
BLOOD_NAME=$(block_name "$BLOOD_X" 101 "$BLOOD_Z")
echo "  placed at $BLOOD_X,101,$BLOOD_Z: name '$BLOOD_NAME'"
[ "$BLOOD_NAME" = evilcraft:dark_blood_brick ] || fail "the placed block is '$BLOOD_NAME', expected evilcraft:dark_blood_brick"
ctl command "gamemode survival @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:iron_pickaxe 1" >/dev/null
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
break_survival "$BLOOD_X" 101 "$BLOOD_Z" evilcraft:dark_blood_brick minecraft:iron_pickaxe
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
# The blood brick's stairs (the last carried crafting file), on six blood bricks.
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null
ctl give evilcraft:dark_blood_brick 6 >/dev/null
echo "  -- dark_blood_brick_stairs: 6 Dark Blood Bricks -> 4 stairs --"
python3 "$DIALECT" prove --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
    --spec "$PORT/tools/brick-proof-dark_blood_brick_stairs.json" \
    || fail "the dark_blood_brick_stairs crafting proof failed"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
BLOOD_STAIRS=$(ctl inventory | jq -r '.counts["evilcraft:dark_blood_brick_stairs"] // 0')
[ "$BLOOD_STAIRS" = 4 ] || fail "the blood-brick stairs recipe made $BLOOD_STAIRS stairs, expected 4"
# One frame of the set, inside this same leg: the workflow exports it as e2e-shots and
# the report read-opens it (the visual check, not a replacement for the assertions).
ctl command "execute in minecraft:the_end run tp @s $((BRICK_X - 2)).5 101 $((BRICK_Z + 1)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block "$BRICK_X" 101 "$BRICK_Z" >/dev/null 2>&1 || true
SHOT="${SHOT_DIR:-$SCRATCH}/dark-brick-set.png"
mkdir -p "$(dirname "$SHOT")"
ctl screenshot "$SHOT" >/dev/null || fail "the screenshot failed"
echo "  shot: $SHOT (the Dark Brick at $BRICK_X,101,$BRICK_Z and its stairs at $STAIR_X,101,$STAIR_Z)"

# One chalice's readout: `/evilcraft chalice <pos>`, waiting for the *new* line.
# Sets `CH_READ`, `CH_ID`, `CH_SHARED` (the world-shared tank) and `CH_SAVED` (the block
# entity's own mirror).
chalice_read() { # x y z
    local x=$1 y=$2 z=$3 prev line i
    prev=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'Entangled Chalice' || true)
    say "evilcraft chalice $x $y $z"
    line=$prev
    for i in $(seq 1 60); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'Entangled Chalice' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /evilcraft chalice reply at $x,$y,$z"
    CH_READ=$line
    CH_ID=$(sed -n "s/.*tank '\([^']*\)'.*/\1/p" <<<"$line")
    CH_SHARED=$(sed -n 's/.*shared \([0-9][0-9]*\)\/[0-9][0-9]* mB.*/\1/p' <<<"$line")
    CH_SAVED=$(sed -n 's/.*saved \([0-9][0-9]*\) mB.*/\1/p' <<<"$line")
    [ -n "$CH_SHARED" ] || fail "the chalice readout did not parse: $line"
    echo "  $line" >&2
}

# The tank id of the held chalice, from the server's own SelectedItem view. Sets `CH_ID`.
held_chalice_id() { # what
    selected_item_line "$1"
    CH_ID=$(sed -n 's/.*evilcraft:tank[": ]*\([0-9][0-9]*\).*/\1/p' <<<"$HELD_COMPONENTS")
    [ -n "$CH_ID" ] || fail "the $1 carries no tank id: $HELD_COMPONENTS"
}

# Place the held chalice on a floor cell with a real right-click (the held stack's
# components are the point: a `ctl place --item` would mint a fresh one).
place_chalice() { # x z
    local x=$1 z=$2 name hit dy dx
    ctl command "execute in minecraft:the_end run setblock $x 100 $z minecraft:stone" >/dev/null
    # Clear the whole aim corridor (the ray runs level in z from x-2 to x at eye height):
    # an earlier phase's block anywhere on it would swallow the click.
    for dx in -2 -1 0; do
        for dy in 101 102 103; do
            ctl command "execute in minecraft:the_end run setblock $((x + dx)) $dy $z minecraft:air" >/dev/null
        done
    done
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 101 $((z + 1)).5" >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null
    ctl wait 6 >/dev/null
    aim_at "$x" 100 "$z" 0.99 minecraft:stone
    hit=$(ctl looking-at | jq -c '.block.pos // null')
    [ "$hit" = "[$x,100,$z]" ] || fail "the crosshair is on $hit, not the floor at $x,100,$z"
    click_mouse
    ctl wait 6 >/dev/null
    name=$(block_name "$x" 101 "$z")
    if [ "$name" != evilcraft:entangled_chalice ]; then
        # A click the client dropped reads as "the block did not change" (the stain helper's
        # lesson): one retry, then report what the crosshair and the hotbar actually held.
        echo "  the first click left '$name' at $x,101,$z; retrying once" >&2
        ctl wait 20 >/dev/null
        aim_at "$x" 100 "$z" 0.99 minecraft:stone
        click_mouse
        ctl wait 10 >/dev/null
        name=$(block_name "$x" 101 "$z")
        [ "$name" = evilcraft:entangled_chalice ] \
            || fail "the chalice did not place at $x,101,$z (got '$name'; looking at $(ctl looking-at | jq -c '.block // null'), hotbar $(ctl inventory | jq -c .hotbar))"
    fi
    echo "  placed at $x,101,$z: name '$name'" >&2
}


echo "== AZ: the Entangled Chalice - one tank shared by id (0.2.24) =="
# `BlockEntangledChalice`/`BlockEntityEntangledChalice`/`ItemEntangledChalice`: the tank is
# world data keyed by the string id the item carries. The jar's `_new` serializer crafts a
# pair with no id yet (the id is minted on its first placement, onto the held stack, so the
# pair stays entangled), and `_copy` gives two more chalices the center one's id. Two placed
# chalices of one id read one tank, a chalice of another id reads nothing, and a broken
# chalice's id travels on its item. `SELFTEST=chalice` inverts the shared equality (must FAIL).
ctl command "gamemode creative @s" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 10 >/dev/null
CHALICE_X=205; CHALICE_Z=-10  # cells -10, -12, -14 (the arena floor ends at -14)
ctl command "clear @s" >/dev/null
# exactly one craft's worth: the prover's `consume` check needs the tear all spent
ctl give minecraft:gold_ingot 7 >/dev/null
ctl give evilcraft:corrupted_tear 1 >/dev/null
ctl give evilcraft:dark_gem 2 >/dev/null
echo "  -- the new recipe: a pair with no id yet --"
python3 "$DIALECT" prove --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
    --spec "$PORT/tools/chalice-proof-new.json" \
    || fail "the chalice _new crafting proof failed"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
# The first placement mints the id; the held twin is stamped with it.
ctl select evilcraft:entangled_chalice >/dev/null || fail "no crafted chalice in the hotbar: $(ctl inventory | jq -c .hotbar)"
ctl wait 6 >/dev/null
place_chalice $CHALICE_X $CHALICE_Z
chalice_read $CHALICE_X 101 $CHALICE_Z
CH_ID_NEW=$CH_ID
[ -n "$CH_ID_NEW" ] || fail "the placed chalice has no id"
echo "  the placed chalice minted tank id '$CH_ID_NEW'" >&2

# The copy recipe: the rest of that stack in the center gives two more chalices that id.
ctl give minecraft:gold_ingot 7 >/dev/null
ctl give evilcraft:corrupted_tear 1 >/dev/null
ctl give evilcraft:dark_gem 2 >/dev/null
echo "  -- the copy recipe: the center chalice's id --"
python3 "$DIALECT" prove --sock "$SOCK" --ctl "$CTL" --table "$X0" 101 6 \
    --spec "$PORT/tools/chalice-proof-copy.json" \
    || fail "the chalice _copy crafting proof failed"
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl select evilcraft:entangled_chalice >/dev/null || fail "no copied chalice in the hotbar: $(ctl inventory | jq -c .hotbar)"
ctl wait 6 >/dev/null
held_chalice_id "copied pair"
[ "$CH_ID" = "$CH_ID_NEW" ] || fail "the copy recipe made id '$CH_ID', expected '$CH_ID_NEW'"
echo "  the copy recipe kept the id '$CH_ID'" >&2

# The second placed chalice of that id: one tank.
place_chalice $CHALICE_X $((CHALICE_Z - 2))
say "evilcraft blood $CHALICE_X 101 $CHALICE_Z 2500"
ctl wait 20 >/dev/null
chalice_read $CHALICE_X 101 $CHALICE_Z
[ "$CH_SHARED" = 2500 ] || fail "the filled chalice reads $CH_SHARED mB, expected 2500"
chalice_read $CHALICE_X 101 $((CHALICE_Z - 2))
CH_SECOND=$CH_SHARED
CH_SECOND_SAVED=$CH_SAVED
echo "  the first chalice holds 2500; its twin reads $CH_SECOND mB (saved $CH_SECOND_SAVED)" >&2
[ "$CH_SECOND" = 2500 ] || fail "the twin chalice reads $CH_SECOND mB, expected the shared 2500"
[ "$CH_SECOND_SAVED" = 2500 ] || fail "the twin's saved mirror is $CH_SECOND_SAVED mB, expected 2500"
if [ "$SELFTEST" = chalice ]; then
    echo "  SELFTEST: asserting the twin does NOT share the 2,500 mB (this must fail)"
    [ "$CH_SECOND" != 2500 ] || fail "SELFTEST flipped: the twin shares the 2,500 mB, as it should"
fi

# The differential: a fresh, id-less chalice mints its own id and reads 0.
ctl command "clear @s" >/dev/null
ctl command "clear @s evilcraft:entangled_chalice" >/dev/null
ctl give evilcraft:entangled_chalice 1 >/dev/null
ctl wait 4 >/dev/null
ctl select evilcraft:entangled_chalice >/dev/null
ctl wait 6 >/dev/null
place_chalice $CHALICE_X $((CHALICE_Z - 4))
chalice_read $CHALICE_X 101 $((CHALICE_Z - 4))
[ "$CH_SHARED" = 0 ] || fail "the chalice of another id reads $CH_SHARED mB, expected 0"
[ "$CH_ID" != "$CH_ID_NEW" ] || fail "the fresh chalice reused id '$CH_ID'"

# The empty-hand click shows the tank's name: the block's own display path.
empty_hand
aim_at $CHALICE_X 101 $CHALICE_Z 0.5 evilcraft:entangled_chalice
click_mouse
ctl wait 8 >/dev/null
CH_SHOWN=$(ctl messages 10 | jq -r '.chat[]' | grep -m1 'Entangled Chalice:' || true)
echo "  empty-hand click: $CH_SHOWN" >&2
[ -n "$CH_SHOWN" ] || fail "the empty-hand click showed no tank name"

# Break a chalice in survival: its item carries the id, and placing it back reads the tank.
ctl command "gamemode survival @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:iron_pickaxe 1" >/dev/null
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
break_survival $CHALICE_X 101 $((CHALICE_Z - 2)) evilcraft:entangled_chalice minecraft:iron_pickaxe
ctl collect 8 >/dev/null 2>&1 || true
pick_hold $CHALICE_X 101 $((CHALICE_Z - 2)) evilcraft:entangled_chalice
CH_DROPPED=$(sed -n 's/.*evilcraft:tank[": ]*\([0-9][0-9]*\).*/\1/p' <<<"$HELD_COMPONENTS")
[ "$CH_DROPPED" = "$CH_ID_NEW" ] || fail "the broken chalice's item carries id '$CH_DROPPED', expected '$CH_ID_NEW'"
ctl command "gamemode creative @s" >/dev/null
place_chalice $CHALICE_X $((CHALICE_Z - 2))
chalice_read $CHALICE_X 101 $((CHALICE_Z - 2))
[ "$CH_SHARED" = 2500 ] || fail "the replaced chalice reads $CH_SHARED mB, expected the shared 2500"

# A click with the extractor drains the shared tank: the twin must see it too.
ctl command "clear @s" >/dev/null
ctl give evilcraft:blood_extractor 1 >/dev/null
ctl wait 4 >/dev/null
ctl select evilcraft:blood_extractor >/dev/null
ctl wait 6 >/dev/null
aim_at $CHALICE_X 101 $CHALICE_Z 0.5 evilcraft:entangled_chalice
click_mouse
ctl wait 10 >/dev/null
held_blood "clicked chalice"
[ "$HELD_BLOOD" = 2500 ] || fail "the extractor took $HELD_BLOOD mB from the chalice, expected 2500"
chalice_read $CHALICE_X 101 $((CHALICE_Z - 2))
[ "$CH_SHARED" = 0 ] || fail "after the extractor took the tank, the twin reads $CH_SHARED mB, expected 0"
echo "  the extractor took 2,500 mB; the twin now reads $CH_SHARED mB" >&2

# One frame of the chalices, inside this same leg.
ctl command "execute in minecraft:the_end run tp @s $((CHALICE_X - 3)).5 101 $((CHALICE_Z + 1)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $CHALICE_X 101 $CHALICE_Z >/dev/null 2>&1 || true
SHOT="${SHOT_DIR:-$SCRATCH}/entangled-chalice.png"
mkdir -p "$(dirname "$SHOT")"
ctl screenshot "$SHOT" >/dev/null || fail "the screenshot failed"
echo "  shot: $SHOT (the Entangled Chalices at $CHALICE_X,101,$CHALICE_Z, $((CHALICE_Z - 2)) and $((CHALICE_Z - 4)))"

echo "== BA: the chalice's autofill - a carried chalice tops up a carried extractor (0.2.25) =="
# `ItemEntangledChalice.autofill` (upstream's `ItemBlockFluidContainer` inventory tick):
# only an activated chalice (the `evilcraft:activated` component, toggled by a crouching
# right-click) fills the count-1 fluid containers in the player's whole inventory from its
# shared tank, 100 mB (`GeneralConfig.mbFlowRate`) per container per tick.
# `SELFTEST=autofill` inverts the extractor-amount equality (must FAIL).
AUTO_X=205; AUTO_Z=6
ctl command "gamemode creative @s" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 10 >/dev/null
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
ctl give evilcraft:entangled_chalice 2 >/dev/null
ctl wait 4 >/dev/null
ctl select evilcraft:entangled_chalice >/dev/null
ctl wait 4 >/dev/null
place_chalice $AUTO_X $AUTO_Z
say "evilcraft blood $AUTO_X 101 $AUTO_Z 4000"
ctl wait 6 >/dev/null
chalice_read $AUTO_X 101 $AUTO_Z
[ "$CH_SHARED" = 4000 ] || fail "the shared tank reads $CH_SHARED mB, expected 4000"
AUTO_ID=$CH_ID
held_chalice_id "the carried twin"
[ "$CH_ID" = "$AUTO_ID" ] || fail "the carried twin has id '$CH_ID', expected '$AUTO_ID'"

# An empty extractor in the inventory: while the chalice is not activated, nothing moves.
ctl give evilcraft:blood_extractor 1 >/dev/null
ctl wait 4 >/dev/null
ctl select evilcraft:blood_extractor >/dev/null
ctl wait 4 >/dev/null
held_blood "fresh extractor"
[ "$HELD_BLOOD" = 0 ] || fail "a fresh extractor holds $HELD_BLOOD mB"
ctl wait 20 >/dev/null
held_blood "unactivated chalice"
[ "$HELD_BLOOD" = 0 ] || fail "the unactivated chalice filled the extractor to $HELD_BLOOD mB (the activation gate)"
echo "  unactivated: the extractor stays 0 mB after twenty ticks" >&2

# Toggle the autofill on: upstream's crouching right-click with the chalice in hand.
ctl select evilcraft:entangled_chalice >/dev/null
ctl wait 4 >/dev/null
ctl look 0 -90 >/dev/null
ctl key shift down >/dev/null
ctl wait 2 >/dev/null
ctl use-item >/dev/null
ctl wait 2 >/dev/null
ctl key shift up >/dev/null
ctl wait 4 >/dev/null
selected_item_line "the activated chalice"
grep -q 'evilcraft:activated' <<<"$HELD_COMPONENTS" || fail "the crouching click did not stamp the activation: $HELD_COMPONENTS"
echo "  the crouching click activated the chalice" >&2

# Activated: the whole 4,000 mB moves in 100 mB a tick steps (the rate is pinned by
# `a_chalice_fills_a_container_by_the_tick_rate`; the in-game leg waits past it).
ctl select evilcraft:blood_extractor >/dev/null
ctl wait 80 >/dev/null
held_blood "after the autofill"
chalice_read $AUTO_X 101 $AUTO_Z
[ "$HELD_BLOOD" = 4000 ] || fail "the extractor holds $HELD_BLOOD mB, expected the whole 4,000"
[ "$CH_SHARED" = 0 ] || fail "the shared tank reads $CH_SHARED mB after the autofill, expected 0"
if [ "$SELFTEST" = autofill ]; then
    echo "  (selftest: must fail) asserting the extractor did not take the 4,000 mB"
    [ "$HELD_BLOOD" != 4000 ] || fail "SELFTEST flipped: the extractor took the 4,000 mB, as it should"
fi

# The walk fills a stack the player is not holding: the chalice stays carried,
# a fresh extractor waits in the inventory, and the readout is taken afterwards.
# Any earlier extractor is removed BEFORE the tank is filled, so the tank is not
# drunk by a leftover container; the tank is read before and after each walk, so
# a drained tank and an untouched one are told apart even when the extractor
# stays empty. Two selections are measured (the chalice held, then nothing held).
walk_held=""; walk_tank_before=""; walk_tank_after=""
walk() { # label, selection command
    local label=$1 select=$2
    ctl command "clear @s evilcraft:blood_extractor" >/dev/null
    say "evilcraft blood $AUTO_X 101 $AUTO_Z 1000"
    ctl wait 8 >/dev/null
    chalice_read $AUTO_X 101 $AUTO_Z
    walk_tank_before=$CH_SHARED
    ctl give evilcraft:blood_extractor 1 >/dev/null
    ctl wait 4 >/dev/null
    eval "$select"
    ctl wait 40 >/dev/null
    chalice_read $AUTO_X 101 $AUTO_Z
    walk_tank_after=$CH_SHARED
    ctl select evilcraft:blood_extractor >/dev/null
    ctl wait 4 >/dev/null
    held_blood "the walk ($label)"
    walk_held=$HELD_BLOOD
    echo "  walk[$label]: tank $walk_tank_before -> $walk_tank_after, extractor $walk_held mB" >&2
}
walk "chalice held" "ctl select evilcraft:entangled_chalice >/dev/null"
walk_chalice=$walk_held
walk "nothing held" "ctl select 8 >/dev/null"
walk_stick=$walk_held
[ "$walk_chalice" = 1000 ] || fail "the walk with the chalice held left the extractor at $walk_chalice mB, expected 1000"
[ "$walk_stick" = 1000 ] || fail "the walk with nothing held left the extractor at $walk_stick mB, expected 1000"
echo "  an extractor the player did not hold took the 1,000 mB too" >&2

# The differential: a chalice of another id fills nothing, though id '$AUTO_ID' holds blood.
# The extractors are cleared first, or a leftover one drinks the tank and the
# differential would pass for the wrong reason.
ctl command "clear @s evilcraft:blood_extractor" >/dev/null
say "evilcraft blood $AUTO_X 101 $AUTO_Z 1000"
ctl wait 10 >/dev/null
chalice_read $AUTO_X 101 $AUTO_Z
[ "$CH_SHARED" = 1000 ] || fail "id '$AUTO_ID''s tank reads $CH_SHARED mB before the differential, expected 1000"
ctl command "clear @s evilcraft:entangled_chalice" >/dev/null
ctl command "clear @s evilcraft:blood_extractor" >/dev/null
ctl give evilcraft:entangled_chalice 2 >/dev/null
ctl wait 4 >/dev/null
ctl select evilcraft:entangled_chalice >/dev/null
ctl wait 4 >/dev/null
place_chalice $AUTO_X $((AUTO_Z + 4))
held_chalice_id "the other id's twin"
[ "$CH_ID" != "$AUTO_ID" ] || fail "the second chalice reused id '$CH_ID'"
ctl look 0 -90 >/dev/null
ctl key shift down >/dev/null
ctl wait 2 >/dev/null
ctl use-item >/dev/null
ctl wait 2 >/dev/null
ctl key shift up >/dev/null
ctl wait 4 >/dev/null
selected_item_line "the other id's twin"
grep -q 'evilcraft:activated' <<<"$HELD_COMPONENTS" || fail "the second chalice is not activated: $HELD_COMPONENTS"
ctl give evilcraft:blood_extractor 1 >/dev/null
ctl wait 4 >/dev/null
ctl select evilcraft:entangled_chalice >/dev/null
ctl wait 40 >/dev/null
ctl select evilcraft:blood_extractor >/dev/null
ctl wait 4 >/dev/null
held_blood "the other id"
[ "$HELD_BLOOD" = 0 ] || fail "the chalice of id '$CH_ID' filled the extractor to $HELD_BLOOD mB from id '$AUTO_ID'"
chalice_read $AUTO_X 101 $AUTO_Z
[ "$CH_SHARED" = 1000 ] || fail "id '$AUTO_ID''s tank reads $CH_SHARED mB, expected 1000"

# One frame of the chalices, inside this same leg.
ctl command "execute in minecraft:the_end run tp @s $((AUTO_X - 3)).5 101 $((AUTO_Z + 1)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $AUTO_X 101 $AUTO_Z >/dev/null 2>&1 || true
SHOT="${SHOT_DIR:-$SCRATCH}/chalice-autofill.png"
mkdir -p "$(dirname "$SHOT")"
ctl screenshot "$SHOT" >/dev/null || fail "the screenshot failed"
echo "  shot: $SHOT (the chalices at $AUTO_X,101,$AUTO_Z and $AUTO_X,101,$((AUTO_Z + 4)))"
echo "== BB: the chalice item is a fluid container - its one tank is the shared store (0.2.26) =="
# `ItemEntangledChalice.FluidHandler`: a full item fluid handler over `WorldSharedTankCache`,
# and `BlockEntangledChalice.useItemOn` hands the click to `FluidUtil.interactWithFluidHandler`
# first. Three placed chalices: A holds the item's 1,000 mB, B is the clicked block, C is a
# third id. The item gives its blood to B's tank, B gives it back, and C takes it into its
# own id. `SELFTEST=chalicehandler` inverts the first move's amount (must FAIL).
# The raw saved state of a chalice's block entity (id, mirror fluids, last amount), for a
# BB diagnosis line.
bb_dump() { # x z label
    local x=$1 z=$2 label=$3 out=""
    ctl command "execute in minecraft:the_end run data get block $x 101 $z" >/dev/null
    ctl wait 4 >/dev/null
    out=$(ctl messages 10 | jq -r '.chat[]' | grep -m1 'has the following block data' || true)
    echo "  [$label] $out" >&2
}

BH_X=207; BH_Z=-6
ctl command "gamemode creative @s" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 10 >/dev/null
ctl command "clear @s" >/dev/null
ctl give evilcraft:entangled_chalice 2 >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 6 >/dev/null
place_chalice $BH_X $BH_Z
chalice_read $BH_X 101 $BH_Z
BH_A_ID=$CH_ID
say "evilcraft blood $BH_X 101 $BH_Z 1000"
ctl wait 10 >/dev/null
chalice_read $BH_X 101 $BH_Z
[ "$CH_SHARED" = 1000 ] || fail "id '$BH_A_ID' reads $CH_SHARED mB before the click, expected 1000"
# The clicked block: a chalice of another id, minted from a fresh id-less item in slot 8.
ctl command "item replace entity @s hotbar.7 with evilcraft:entangled_chalice 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 8 >/dev/null
ctl wait 6 >/dev/null
place_chalice $BH_X $((BH_Z + 2))
chalice_read $BH_X 101 $((BH_Z + 2))
BH_B_ID=$CH_ID
[ "$BH_B_ID" != "$BH_A_ID" ] || fail "the second chalice reused id '$BH_A_ID'"
[ "$CH_SHARED" = 0 ] || fail "id '$BH_B_ID' reads $CH_SHARED mB before the click, expected 0"
# The click: the carried chalice of id A on the block of id B. The item handler gives its
# 1,000 mB to B's block tank (the block's handler is empty, so nothing fills the item first).
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
aim_at $BH_X 101 $((BH_Z + 2)) 0.5 evilcraft:entangled_chalice
[ "$(ctl looking-at | jq -c '.block.pos // null')" = "[$BH_X,101,$((BH_Z + 2))]" ] \
    || fail "the click aims at $(ctl looking-at | jq -c '.block.pos // null'), not the chalice at $BH_X,101,$((BH_Z + 2))"
click_mouse
ctl wait 10 >/dev/null
chalice_read $BH_X 101 $BH_Z
BH_A=$CH_SHARED
chalice_read $BH_X 101 $((BH_Z + 2))
BH_B=$CH_SHARED
echo "  after the click: id '$BH_A_ID' $BH_A mB, id '$BH_B_ID' $BH_B mB" >&2
bb_dump $BH_X $BH_Z "A store read"
bb_dump $BH_X $((BH_Z + 2)) "B after the item gave 1,000"
[ "$BH_B" = 1000 ] || fail "the clicked block's tank reads $BH_B mB, expected the item's 1000"
[ "$BH_A" = 0 ] || fail "the item's id reads $BH_A mB after giving 1,000, expected 0"
if [ "$SELFTEST" = chalicehandler ]; then
    echo "  (selftest: must fail) asserting the item did not give its 1,000 mB"
    [ "$BH_A" != 0 ] || fail "SELFTEST flipped: the item gave the 1,000 mB, as it should"
fi
# The reverse click: the same item (now empty) on the same block takes the 1,000 back.
aim_at $BH_X 101 $((BH_Z + 2)) 0.5 evilcraft:entangled_chalice
click_mouse
ctl wait 10 >/dev/null
bb_dump $BH_X $((BH_Z + 2)) "B after the reverse click"
chalice_read $BH_X 101 $((BH_Z + 2))
[ "$CH_SHARED" = 0 ] || fail "the block reads $CH_SHARED mB after giving back, expected 0"
chalice_read $BH_X 101 $BH_Z
[ "$CH_SHARED" = 1000 ] || fail "the item's id reads $CH_SHARED mB after taking back, expected 1000"
# A third id takes the block's blood into its own tank, leaving the first untouched.
ctl command "item replace entity @s hotbar.7 with evilcraft:entangled_chalice 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 8 >/dev/null
ctl wait 6 >/dev/null
place_chalice $BH_X $((BH_Z + 4))
chalice_read $BH_X 101 $((BH_Z + 4))
BH_C_ID=$CH_ID
say "evilcraft blood $BH_X 101 $((BH_Z + 2)) 1000"
ctl wait 10 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((BH_X - 2)).5 101 $((BH_Z + 3)).5" >/dev/null
ctl wait 6 >/dev/null
aim_at $BH_X 101 $((BH_Z + 2)) 0.5 evilcraft:entangled_chalice
[ "$(ctl looking-at | jq -c '.block.pos // null')" = "[$BH_X,101,$((BH_Z + 2))]" ] \
    || fail "the third click aims at $(ctl looking-at | jq -c '.block.pos // null'), not the chalice at $BH_X,101,$((BH_Z + 2))"
click_mouse
ctl wait 10 >/dev/null
chalice_read $BH_X 101 $((BH_Z + 2))
[ "$CH_SHARED" = 0 ] || fail "the block reads $CH_SHARED mB after the third id took it, expected 0"
chalice_read $BH_X 101 $((BH_Z + 4))
[ "$CH_SHARED" = 1000 ] || fail "the third id reads $CH_SHARED mB, expected the block's 1000"
chalice_read $BH_X 101 $BH_Z
[ "$CH_SHARED" = 1000 ] || fail "the first id reads $CH_SHARED mB, expected its untouched 1000"
echo "  the third id '$BH_C_ID' took the 1,000 mB; '$BH_A_ID' still holds its own 1,000" >&2
# One frame of the chalices, inside this same leg.
ctl command "execute in minecraft:the_end run tp @s $((BH_X - 3)).5 101 $((BH_Z + 1)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $BH_X 101 $BH_Z >/dev/null 2>&1 || true
SHOT="${SHOT_DIR:-$SCRATCH}/chalice-handler.png"
mkdir -p "$(dirname "$SHOT")"
ctl screenshot "$SHOT" >/dev/null || fail "the screenshot failed"
echo "  shot: $SHOT (the chalices at $BH_X,101,$BH_Z, $((BH_Z + 2)) and $((BH_Z + 4)))"

echo "== BC: the chalice's BER - the tank's level drawn in its bowl (0.2.27) =="
# `RenderBlockEntityEntangledChalice` (and the dynamic model's `getFluidQuads`, the same
# formula): one fluid quad spans 3..13 texels at y = min(0.95, amount/capacity) * 0.1875
# + 0.8125, so 2,000 of its 4,000 mB sits at 14.5 texels and a full tank at 15.85. The
# bowl is aimed at with the game's own ray and three frames (0 / 2,000 / 4,000 mB) are
# taken with the HUD hidden; the parser asserts a surface appears and rises.
# `SELFTEST=chalicerender` inverts the ordering.
# Three traps this phase paid for on its hosted runs:
# - the held chalice item has no resolvable item texture (a recorded cosmetic gap), and
#   its untextured model filled the view; an empty hotbar slot keeps it out;
# - the chat overlay is drawn over the lower half and grows with every readout, so the
#   changed rows were chat text, not the fluid: F1 hides the HUD for the frames;
# - the chalices of earlier phases stand around the old cell and their blood surfaces
#   animate too, so both frames' topmost change was a background chalice at row 255.
#   This phase builds its own platform far from all of them (the parser also reads only
#   the central window around the aimed bowl).
BC_X=230; BC_Z=-40
ctl command "gamemode creative @s" >/dev/null
ctl command "execute in minecraft:the_end run fill $((BC_X - 4)) 100 $((BC_Z - 4)) $((BC_X + 4)) 100 $((BC_Z + 4)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
ctl wait 10 >/dev/null
ctl command "clear @s" >/dev/null
ctl give evilcraft:entangled_chalice 1 >/dev/null
ctl wait 4 >/dev/null
ctl select evilcraft:entangled_chalice >/dev/null
ctl wait 6 >/dev/null
place_chalice $BC_X $BC_Z
# Stand beside the bowl and aim at the fluid's own level with the game's ray. The
# centre is computed, never concatenated: for z = -40, "$BC_Z.5" is -40.5, the centre
# of the next cell (the stain slice's lesson).
BC_CX=$(awk -v v="$BC_X" 'BEGIN { printf "%.1f", v + 0.5 }')
BC_CZ=$(awk -v v="$BC_Z" 'BEGIN { printf "%.1f", v + 0.5 }')
ctl command "execute in minecraft:the_end run tp @s $((BC_X - 2)).5 101 $((BC_Z + 1)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at "$BC_CX" 101.9 "$BC_CZ" >/dev/null 2>&1 \
    || fail "ctl look-at did not aim at the chalice at $BC_X,101,$BC_Z"
ctl select 8 >/dev/null 2>&1 || true
ctl key f1 tap >/dev/null 2>&1 || fail "ctl key f1 did not hide the HUD"
# Let the frame settle before the baseline shot: on a slow hosted runner the offscreen
# render is still converging (TAA) a few frames after the tp and aim, and an
# unconverged baseline darkened the whole world in the 50477213361 frames (the void
# pixel stayed identical while every world pixel drifted, so it is render
# convergence, not geometry or a light change). 60 ticks of settling.
ctl wait 60 >/dev/null
bc_shot() { # name
    local shot="${SHOT_DIR:-$SCRATCH}/ber-$SELFTEST-$1.png"
    mkdir -p "$(dirname "$shot")"
    ctl wait 4 >/dev/null
    ctl screenshot "$shot" >/dev/null || fail "the screenshot failed"
    echo "  shot: $shot" >&2
    echo "$shot"
}
say "evilcraft blood $BC_X 101 $BC_Z 0"
ctl wait 20 >/dev/null
SHOT_EMPTY=$(bc_shot empty)
# The parsed value the renderer draws from, read off the block's own mirror: 0 mB is no
# surface, half the tank is 13 + 0.5 * 3 texels, a full one 13 + 0.95 * 3.
bc_surface() { # expected
    chalice_read $BC_X 101 $BC_Z
    CH_SURFACE=$(sed -n 's/.*surface \([^ ]*\) texels.*/\1/p' <<<"$CH_READ")
    [ "$CH_SURFACE" = "$1" ] \
        || fail "the chalice reads surface '$CH_SURFACE' texels, expected '$1' (saved $CH_SAVED mB)"
}
bc_surface none
say "evilcraft blood $BC_X 101 $BC_Z 2000"
ctl wait 20 >/dev/null
SHOT_HALF=$(bc_shot half)
bc_surface 14.500
HALF_SURFACE=$CH_SURFACE
say "evilcraft blood $BC_X 101 $BC_Z 4000"
ctl wait 20 >/dev/null
SHOT_FULL=$(bc_shot full)
bc_surface 15.850
FULL_SURFACE=$CH_SURFACE
BER=$(python3 "$PORT/tools/fluid_frames.py" "$SHOT_EMPTY" "$SHOT_HALF" "$SHOT_FULL") \
    || fail "the chalice BER frames disagree: $BER"
echo "$BER" | sed 's/^/  /' >&2
HALF_TOP=$(sed -n 's/^half_top=\([0-9]*\).*/\1/p' <<<"$BER")
FULL_TOP=$(sed -n 's/^full_top=\([0-9]*\).*/\1/p' <<<"$BER")
echo "  the drawn surface: $HALF_SURFACE texels at 2,000 mB (row $HALF_TOP), $FULL_SURFACE at 4,000 mB (row $FULL_TOP)" >&2
ctl key f1 tap >/dev/null 2>&1 || true
if [ "$SELFTEST" = chalicerender ]; then
    echo "  (selftest: must fail) asserting the full tank does not draw above the half one"
    awk -v a="$HALF_SURFACE" -v b="$FULL_SURFACE" 'BEGIN { exit !(b > a) }' \
        && fail "SELFTEST flipped: the full tank's surface ($FULL_SURFACE) is above the half's ($HALF_SURFACE), as it should"
fi

echo "== BD: the Environmental Accumulator accumulates the weather into a container (0.2.28) =="
# `BlockEntityEnvironmentalAccumulator` (extends `BlockEntityBeacon`; one internal slot,
# no tank): while idle it scans the item entities in the cell above itself, takes one
# whose `evilcraft:environmental_accumulator` recipe matches the level's weather, carries
# it for the recipe's duration (100 ticks by default), then drops the assembled product
# and changes the weather to the recipe's output; a 1,200-tick cooldown follows, and each
# one raises the degradation counter. The three carried weather-container recipes read
# CLEAR, RAIN and LIGHTNING, each capturing the weather it read and leaving another:
# clear -> CLEAR container + rain, rain -> RAIN container + clear, thunder ->
# LIGHTNING container + rain (thunder off). A vanilla stick is taken by none of them.
#
# In the **Overworld**: the pin's `is_raining`/`is_thundering` are the weather levels
# (`weather_flags`: rain > 0.2, thunder > 0.9), and the End forces both to 0
# (`weather_for_level`), so a weather machine only reads its weather here; the levels
# fade 0.01 a tick, so every weather change is given 120 ticks to settle.
# `SELFTEST=accumulator` inverts the first captured type.
OW_X=$((X0 + 20)); OW_Z=60; ACC_Y=120
ACC_ITEM=evilcraft:environmental_accumulator
ctl command "gamemode creative @s" >/dev/null
ctl command "execute in minecraft:overworld run tp @s $OW_X.5 200 $OW_Z.5" >/dev/null
ctl wait 20 >/dev/null
ctl command "execute in minecraft:overworld run fill $((OW_X - 8)) 119 $((OW_Z - 6)) $((OW_X + 44)) 119 $((OW_Z + 6)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:overworld run fill $((OW_X - 8)) 120 $((OW_Z - 6)) $((OW_X + 44)) 126 $((OW_Z + 6)) minecraft:air" >/dev/null
ctl wait 10 >/dev/null
ctl command "execute in minecraft:overworld run tp @s $((OW_X - 4)).5 $ACC_Y $OW_Z.5" >/dev/null
ctl wait 10 >/dev/null
# The readout: `/evilcraft accumulator <pos>`, waiting for the *new* line.
# Sets ACC_READ, ACC_STATE and ACC_DROPS.
accumulator_read() { # x z
    local x=$1 z=$2 prev line i
    prev=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'Environmental Accumulator' || true)
    say "evilcraft accumulator $x $ACC_Y $z"
    line=$prev
    for i in $(seq 1 60); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'Environmental Accumulator' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /evilcraft accumulator reply at $x,$ACC_Y,$z"
    ACC_READ=$line
    ACC_STATE=$(sed -n 's/.*state \([a-z]*\), tick.*/\1/p' <<<"$line")
    ACC_DROPS=$(sed -n 's/.*drops \[\([^]]*\)\].*/\1/p' <<<"$line")
    [ -n "$ACC_STATE" ] || fail "the accumulator readout did not parse: $line"
    echo "  $line" >&2
}
# One dropped stack in the beam above the block (an item entity that can never be
# picked up): the beam's box is the block's own cell up to two above it.
summon_drop() { # x z snbt
    ctl command "execute in minecraft:overworld run summon minecraft:item $1.5 $((ACC_Y + 1)).0 $2.5 $3" >/dev/null \
        || fail "summoning $3 at $1,$((ACC_Y + 1)),$2 failed"
    ctl wait 4 >/dev/null
}
# One accumulator placed at x,ACC_Y,z from its own item.
place_accumulator() { # x z
    ctl command "clear @s" >/dev/null
    ctl give "$ACC_ITEM" 1 >/dev/null
    ctl wait 4 >/dev/null
    ctl command "execute in minecraft:overworld run tp @s $(( $1 - 2 )).5 $ACC_Y $(( $2 + 1 )).5" >/dev/null
    ctl wait 6 >/dev/null
    ctl look-at-block "$1" $((ACC_Y - 1)) "$2" up >/dev/null 2>&1 || true
    ctl place "$1" $ACC_Y "$2" --item "$ACC_ITEM" >/dev/null \
        || fail "placing the accumulator at $1,$ACC_Y,$2 failed"
    ctl wait 8 >/dev/null
    [ "$(block_name "$1" $ACC_Y "$2")" = "$ACC_ITEM" ] \
        || fail "the accumulator did not place at $1,$ACC_Y,$2 (got '$(block_name "$1" $ACC_Y "$2")')"
}
# Out of the product's reach: an item a nearby player could pick up would vanish from
# the readout's drops before it is read.
stand_back() { # x z
    ctl command "execute in minecraft:overworld run tp @s $1.5 $ACC_Y $2.5" >/dev/null
    ctl wait 4 >/dev/null
}
# Let a weather change settle: the levels fade 0.01 a tick.
settle() { ctl wait 120 >/dev/null; }
# The Overworld twin of `comparator_rig` (that helper writes in the End): a comparator
# reading the machine from its north face and a wire carrying the answer.
comparator_rig_ow() { # x y z
    ctl command "execute in minecraft:overworld run setblock $1 $2 $(($3 - 1)) minecraft:comparator[facing=south]" >/dev/null
    ctl command "execute in minecraft:overworld run setblock $1 $2 $(($3 - 2)) minecraft:redstone_wire" >/dev/null
    ctl wait 3 >/dev/null
    ctl command "execute in minecraft:overworld run setblock $1 $(($2 + 1)) $(($3 - 1)) minecraft:redstone_block" >/dev/null
    ctl wait 3 >/dev/null
    ctl command "execute in minecraft:overworld run setblock $1 $(($2 + 1)) $(($3 - 1)) minecraft:air" >/dev/null
    ctl wait 10 >/dev/null
    [ "$(block_name "$1" "$2" "$(($3 - 1))")" = minecraft:comparator ] \
        || fail "the comparator did not place at $1,$2,$(($3 - 1))"
    [ "$(block_name "$1" "$2" "$(($3 - 2))")" = minecraft:redstone_wire ] \
        || fail "the wire did not stay at $1,$2,$(($3 - 2))"
}
CONTAINER_DROP='{Item:{id:"evilcraft:weather_container",count:1},PickupDelay:32767s,Age:0s}'
STICK_DROP='{Item:{id:"minecraft:stick",count:1},PickupDelay:32767s,Age:0s}'

# 1. Clear weather: the machine reads CLEAR, captures a CLEAR container and makes it rain.
ctl command "weather clear 6000" >/dev/null
settle
place_accumulator $OW_X $OW_Z
stand_back $((OW_X - 6)) $((OW_Z + 4))
accumulator_read $OW_X $OW_Z
case "$ACC_READ" in *"state idle,"*"weather clear (rain false, thunder false)"*) ;; *) fail "a fresh accumulator is not idle in clear weather: $ACC_READ" ;; esac
[ -z "$ACC_DROPS" ] || fail "a fresh accumulator already lists drops: $ACC_DROPS"
comparator_rig_ow $OW_X $ACC_Y $OW_Z
[ "$(cmp_signal $OW_X $ACC_Y $OW_Z)" = 15 ] || fail "the comparator beside an idle accumulator reads $(cmp_signal $OW_X $ACC_Y $OW_Z), expected 15"
summon_drop $OW_X $OW_Z "$CONTAINER_DROP"
ctl wait 40 >/dev/null
# One frame of the carried item over the machine, inside this same leg (the hosted
# workflow exports it as e2e-shots and the report read-opens it; no separate build).
# An empty hotbar slot keeps the held block out of the view, and F1 hides the HUD.
ctl key f1 tap >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
ctl select 8 >/dev/null 2>&1 || true
ctl command "execute in minecraft:overworld run tp @s $((OW_X - 4)).5 $((ACC_Y + 1)) $((OW_Z + 3)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $OW_X $ACC_Y $OW_Z up >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
SHOT="${SHOT_DIR:-$SCRATCH}/accumulator-beam.png"
mkdir -p "$(dirname "$SHOT")"
ctl screenshot "$SHOT" >/dev/null || fail "the screenshot failed"
echo "  shot: $SHOT (the carried item over the accumulator at $OW_X,$ACC_Y,$OW_Z)"
ctl key f1 tap >/dev/null 2>&1 || true
ctl wait 80 >/dev/null
accumulator_read $OW_X $OW_Z
CAPTURED=CLEAR
if [ "$SELFTEST" = accumulator ]; then
    echo "  (selftest: must fail) asserting the container did not capture CLEAR"
    CAPTURED=RAIN
fi
[ "$ACC_DROPS" = "evilcraft:weather_container@1 type $CAPTURED" ] \
    || fail "in clear weather the drops read '$ACC_DROPS', expected one weather container of type $CAPTURED"
settle
accumulator_read $OW_X $OW_Z
case "$ACC_READ" in *"weather rain (rain true, thunder false)"*) ;; *) fail "the clear-weather capture did not bring rain: $ACC_READ" ;; esac
case "$ACC_READ" in *"state cooldown,"*) ;; *) fail "the machine is not cooling down after a capture: $ACC_READ" ;; esac
[ "$(cmp_signal $OW_X $ACC_Y $OW_Z)" = 0 ] || fail "the comparator beside a cooling accumulator reads $(cmp_signal $OW_X $ACC_Y $OW_Z), expected 0"

# 2. Rain: it captures a RAIN container and clears the sky.
place_accumulator $((OW_X + 10)) $OW_Z
stand_back $((OW_X + 4)) $((OW_Z + 4))
accumulator_read $((OW_X + 10)) $OW_Z
case "$ACC_READ" in *"weather rain (rain true, thunder false)"*) ;; *) fail "the second accumulator does not read rain: $ACC_READ" ;; esac
summon_drop $((OW_X + 10)) $OW_Z "$CONTAINER_DROP"
ctl wait 130 >/dev/null
accumulator_read $((OW_X + 10)) $OW_Z
[ "$ACC_DROPS" = "evilcraft:weather_container@1 type RAIN" ] \
    || fail "in rain the drops read '$ACC_DROPS', expected one weather container of type RAIN"
settle
accumulator_read $((OW_X + 10)) $OW_Z
case "$ACC_READ" in *"weather clear (rain false, thunder false)"*) ;; *) fail "the rain capture did not clear the sky: $ACC_READ" ;; esac

# 3. Thunder: LIGHTNING reads, so it captures a LIGHTNING container and leaves rain.
ctl command "weather thunder 6000" >/dev/null
settle
place_accumulator $((OW_X + 20)) $OW_Z
stand_back $((OW_X + 14)) $((OW_Z + 4))
accumulator_read $((OW_X + 20)) $OW_Z
case "$ACC_READ" in *"weather lightning (rain true, thunder true)"*) ;; *) fail "the third accumulator does not read lightning: $ACC_READ" ;; esac
summon_drop $((OW_X + 20)) $OW_Z "$CONTAINER_DROP"
ctl wait 130 >/dev/null
accumulator_read $((OW_X + 20)) $OW_Z
[ "$ACC_DROPS" = "evilcraft:weather_container@1 type LIGHTNING" ] \
    || fail "in a thunderstorm the drops read '$ACC_DROPS', expected one weather container of type LIGHTNING"
settle
accumulator_read $((OW_X + 20)) $OW_Z
case "$ACC_READ" in *"weather rain (rain true, thunder false)"*) ;; *) fail "the lightning capture did not leave rain: $ACC_READ" ;; esac

# 4. The counterfactual: an item no recipe names is never taken.
place_accumulator $((OW_X + 30)) $OW_Z
stand_back $((OW_X + 24)) $((OW_Z + 4))
accumulator_read $((OW_X + 30)) $OW_Z
summon_drop $((OW_X + 30)) $OW_Z "$STICK_DROP"
ctl wait 130 >/dev/null
accumulator_read $((OW_X + 30)) $OW_Z
[ "$ACC_DROPS" = "minecraft:stick@1" ] || fail "a stick in the beam became '$ACC_DROPS'"
case "$ACC_READ" in *"state idle,"*) ;; *) fail "the machine took a stick: $ACC_READ" ;; esac

# 5. The two items are given and read back, and the block's own loot table gives the core
#    (by design: the block is a Dark Temple find, the core crafts the sanguinary variant).
ctl command "clear @s" >/dev/null
ctl give evilcraft:weather_container 1 >/dev/null
ctl give evilcraft:environmental_accumulation_core 1 >/dev/null
ctl wait 6 >/dev/null
ACC_INV=$(ctl inventory)
[ "$(jq -r '.counts["evilcraft:weather_container"] // 0' <<<"$ACC_INV")" = 1 ] \
    || fail "the Weather Container did not read back in the inventory: $ACC_INV"
[ "$(jq -r '.counts["evilcraft:environmental_accumulation_core"] // 0' <<<"$ACC_INV")" = 1 ] \
    || fail "the Environmental Accumulation Core did not read back in the inventory: $ACC_INV"
ctl command "clear @s" >/dev/null
ctl command "execute in minecraft:overworld run setblock $((OW_X + 38)) $ACC_Y $OW_Z evilcraft:environmental_accumulator" >/dev/null
ctl command "loot give @s mine $((OW_X + 38)) $ACC_Y $OW_Z" >/dev/null
ctl wait 4 >/dev/null
CORES=$(ctl inventory | jq -r '.counts["evilcraft:environmental_accumulation_core"] // 0')
[ "$CORES" = 1 ] || fail "the accumulator's loot table gave $CORES cores, expected 1"

echo "== BE: the Sanguinary Environmental Accumulator runs on its eight tanks (0.2.29) =="
# `BlockEntitySanguinaryEnvironmentalAccumulator` + `AccumulateItemTickAction`: the
# second environmental accumulator, the one that runs on blood. Its virtual tank is
# `VirtualTank(spreadEvenly)` over the eight tanks at (-3,0,-1) (-3,0,1) (3,0,-1)
# (3,0,1) (-1,0,-3) (-1,0,3) (1,0,-3) (1,0,3): amount = smallest non-empty child x 8,
# a drain spread evenly. One operation of a weather-container recipe costs
# `cooldown_time x baseUsage` = 1,200 x 50 = 60,000 mB over its 100 ticks.
# The ring must be whole (`canWork`): with seven tanks nothing runs; the eighth
# starts it. The same container in clear weather makes a CLEAR one (the weather
# differential). `SELFTEST=sanguinary` inverts the spent amount.
# In the Overworld (the End forces the weather off), on its own platform.
SAN_ITEM=evilcraft:sanguinary_environmental_accumulator
SAN_Y=120
SAN_X=$((OW_X + 60)); SAN_Z=60
SAN_X2=$((SAN_X + 14))
SAN_TANK_OFFSETS=("-3 -1" "-3 1" "3 -1" "3 1" "-1 -3" "-1 3" "1 -3" "1 3")
ctl command "gamemode creative @s" >/dev/null
# The BD accumulator machines are still idle in the Overworld with their
# captured containers dropped above them; an idle one re-captures its own
# product and flips the weather mid-window (measured: rain -> clear during a
# menu wait). Their items are no longer needed, so clear them here.
ctl command "execute in minecraft:overworld positioned 235 120 60 run kill @e[type=minecraft:item,distance=..25]" >/dev/null 2>&1 || true
ctl command "execute in minecraft:overworld run tp @s $SAN_X.5 200 $SAN_Z.5" >/dev/null
ctl wait 20 >/dev/null
ctl command "execute in minecraft:overworld run fill $((SAN_X - 5)) 119 $((SAN_Z - 5)) $((SAN_X2 + 5)) 119 $((SAN_Z + 5)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:overworld run fill $((SAN_X - 5)) 120 $((SAN_Z - 5)) $((SAN_X2 + 5)) 126 $((SAN_Z + 5)) minecraft:air" >/dev/null
ctl wait 10 >/dev/null
# `place_sanguinary X Z`: the machine from its own item.
place_sanguinary() { # x z
    ctl command "clear @s" >/dev/null
    ctl give "$SAN_ITEM" 1 >/dev/null
    ctl wait 4 >/dev/null
    ctl command "execute in minecraft:overworld run tp @s $(( $1 - 2 )).5 $SAN_Y $(( $2 + 1 )).5" >/dev/null
    ctl wait 6 >/dev/null
    ctl look-at-block "$1" $((SAN_Y - 1)) "$2" up >/dev/null 2>&1 || true
    ctl place "$1" $SAN_Y "$2" --item "$SAN_ITEM" >/dev/null \
        || fail "placing the sanguinary accumulator at $1,$SAN_Y,$2 failed"
    ctl wait 8 >/dev/null
    [ "$(block_name "$1" $SAN_Y "$2")" = "$SAN_ITEM" ] \
        || fail "the sanguinary accumulator did not place at $1,$SAN_Y,$2 (got '$(block_name "$1" $SAN_Y "$2")')"
}
# `fill_ring X Z COUNT`: place the first COUNT tanks of the ring and give each 16,000 mB.
fill_ring() { # x z count
    local x=$1 z=$2 count=$3 n=0 pair ox oz
    for pair in "${SAN_TANK_OFFSETS[@]}"; do
        [ $n -lt "$count" ] || break
        read -r ox oz <<<"$pair"
        ctl command "execute in minecraft:overworld run setblock $((x + ox)) $SAN_Y $((z + oz)) evilcraft:dark_tank" >/dev/null
        say "evilcraft blood $((x + ox)) $SAN_Y $((z + oz)) 16000"
        n=$((n + 1))
    done
    ctl wait 10 >/dev/null
}
# `sanguinary_read X Z`: the readout line; sets SAN_READ, SAN_TANK, SAN_TANKS,
# SAN_PROGRESS, SAN_DURATION, SAN_IN and SAN_OUT.
sanguinary_read() { # x z
    local x=$1 z=$2 prev line i
    prev=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'Sanguinary Environmental Accumulator' || true)
    say "evilcraft sanguinary $x $SAN_Y $z"
    line=$prev
    for i in $(seq 1 60); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 20 | jq -r '.chat[]' | grep -m1 'Sanguinary Environmental Accumulator' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /evilcraft sanguinary reply at $x,$SAN_Y,$z"
    SAN_READ=$line
    SAN_TANK=$(sed -n 's/.*tank \([0-9]*\) mB .*/\1/p' <<<"$line")
    SAN_TANKS=$(sed -n 's/.*tanks \([0-9]*\)\/8,.*/\1/p' <<<"$line")
    SAN_PROGRESS=$(sed -n 's/.*progress \([0-9]*\)\/\([0-9]*\),.*/\1/p' <<<"$line")
    SAN_DURATION=$(sed -n 's/.*progress \([0-9]*\)\/\([0-9]*\),.*/\2/p' <<<"$line")
    SAN_IN=$(sed -n 's/.* in \([^,]*\), out \([^,]*\), weather.*/\1/p' <<<"$line")
    SAN_OUT=$(sed -n 's/.* in \([^,]*\), out \([^,]*\), weather.*/\2/p' <<<"$line")
    [ -n "$SAN_TANK" ] || fail "the sanguinary readout did not parse: $line"
    echo "  $line" >&2
}
# A Weather Container in the machine's slot 0 through its own six-slot menu.
# Soft: if the menu does not open it returns 1 (the caller falls back to
# /item replace block and fails the phase at its end), so one run still proves
# the tick and reports the menu's state.
menu_insert_container() { # x z
    ctl command "clear @s" >/dev/null
    ctl give evilcraft:weather_container 1 >/dev/null
    ctl wait 4 >/dev/null
    # An empty hand for the click: the held item must not take the interaction.
    ctl select 9 >/dev/null
    ctl wait 2 >/dev/null
    ctl command "execute in minecraft:overworld run tp @s $(( $1 - 2 )).5 $SAN_Y $2.5" >/dev/null
    ctl wait 6 >/dev/null
    local out st
    out=$(ctl interact "$1" $SAN_Y "$2" west 2>&1) \
        || { echo "  MENU-SOFT-FAIL: the click failed: $(tr -d '\n' <<<"$out" | cut -c1-200)" >&2; return 1; }
    if ! ctl wait-for screen container --timeout 20 >/dev/null; then
        st=$(ctl state)
        echo "  MENU-SOFT-FAIL: no menu (screen=$(jq -r '.screen // ""' <<<"$st") target=$(jq -c '.target' <<<"$st") dim=$(jq -r '.server.dimension' <<<"$st") pos=$(jq -c '.player.position' <<<"$st") interact=$(tr -d '\n' <<<"$out" | cut -c1-160))" >&2
        return 1
    fi
    local slots
    slots=$(ctl screen | jq '[.slots[] | select(.slot >= 300)] | length' 2>/dev/null || echo 0)
    [ "$slots" = 6 ] || { echo "  MENU-SOFT-FAIL: the menu shows $slots slots, expected 6" >&2; return 1; }
    put_in_slot 300 evilcraft:weather_container
    # One frame of the open menu, inside this same leg: the six slots and the tank line.
    local shot="${SHOT_DIR:-$SCRATCH}/sanguinary-menu-$1-$2.png"
    mkdir -p "$(dirname "$shot")"
    ctl screenshot "$shot" >/dev/null || fail "the screenshot failed"
    echo "  shot: $shot (the sanguinary accumulator's six-slot menu at $1,$SAN_Y,$2)" >&2
    ctl close >/dev/null 2>&1 || true
    ctl wait 12 >/dev/null
}

# 1. Seven tanks: the ring is incomplete, so nothing runs and no tank moves.
ctl command "weather rain 6000" >/dev/null
settle
fill_ring $SAN_X $SAN_Z 7
place_sanguinary $SAN_X $SAN_Z
echo "  block at $SAN_X $SAN_Y $SAN_Z: $(block_name $SAN_X $SAN_Y $SAN_Z)" >&2
# Control first: a known-good mod menu (the blood chest, 11 slots) opened the
# same way, in the same dimension - if this fails, the Overworld menu path is
# the problem, not this machine.
SAN_CTRL_X=$((SAN_X + 8))
ctl command "execute in minecraft:overworld run setblock $SAN_CTRL_X $SAN_Y $SAN_Z evilcraft:blood_chest" >/dev/null
ctl wait 10 >/dev/null
open_menu $SAN_CTRL_X $SAN_Y $SAN_Z 11 minecraft:overworld
ctl close >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
ctl command "execute in minecraft:overworld run setblock $SAN_CTRL_X $SAN_Y $SAN_Z minecraft:air" >/dev/null
echo "  control: the blood chest's menu opened in the Overworld" >&2
# The readout first: it proves the machine's block entity exists before any menu.
sanguinary_read $SAN_X $SAN_Z
[ "$SAN_TANKS" = 7 ] || fail "a seven-tank ring reads $SAN_TANKS tanks, expected 7"
SAN_MENU_OK=0
# Insert the container through the menu when it opens; otherwise through
# /item replace block, which takes the same mod_container(state) lookup the
# menu does (so its reply says whether the server's container map has it).
# The phase still fails at its end when no menu ever opened.
san_insert() { # x z
    if menu_insert_container "$1" "$2"; then
        SAN_MENU_OK=1
        return 0
    fi
    ctl close >/dev/null 2>&1 || true
    ctl wait 6 >/dev/null
    echo "  inserting with /item replace block instead at $1,$SAN_Y,$2 (container map probe)" >&2
    ctl command "execute in minecraft:overworld run item replace block $1 $SAN_Y $2 container.0 with evilcraft:weather_container 1"
    ctl wait 10 >/dev/null
}
san_insert $SAN_X $SAN_Z
sanguinary_read $SAN_X $SAN_Z
[ "$SAN_IN" = "evilcraft:weather_container@1" ] || fail "the container never reached slot 0 ($SAN_IN)"
SAN_SEVEN=$SAN_TANK
ctl wait 130 >/dev/null
sanguinary_read $SAN_X $SAN_Z
[ "$SAN_TANK" = "$SAN_SEVEN" ] || fail "a seven-tank ring spent $((SAN_SEVEN - SAN_TANK)) mB"
[ "$SAN_OUT" = "empty@0" ] || fail "a seven-tank ring produced $SAN_OUT"
[ "$SAN_PROGRESS" = 0 ] || fail "a seven-tank ring sits at progress $SAN_PROGRESS"

# 2. The eighth tank completes the ring: the same machine and item now run in rain.
read -r OX OZ <<<"${SAN_TANK_OFFSETS[7]}"
ctl command "execute in minecraft:overworld run setblock $((SAN_X + OX)) $SAN_Y $((SAN_Z + OZ)) evilcraft:dark_tank" >/dev/null
say "evilcraft blood $((SAN_X + OX)) $SAN_Y $((SAN_Z + OZ)) 16000"
ctl wait 10 >/dev/null
sanguinary_read $SAN_X $SAN_Z
[ "$SAN_TANKS" = 8 ] || fail "the completed ring reads $SAN_TANKS tanks, expected 8"
TANK_BEFORE=$SAN_TANK
[ "$TANK_BEFORE" = 128000 ] || fail "eight full tanks read $TANK_BEFORE mB, expected 128000"
# Re-assert rain for the window: the leftover accumulator machines could still
# have flipped the weather between the ring's completion and here.
ctl command "weather rain 6000" >/dev/null
ctl wait 130 >/dev/null
sanguinary_read $SAN_X $SAN_Z
[ "$SAN_IN" = "empty@0" ] || fail "the accumulated container is still in slot 0 ($SAN_IN)"
[ "$SAN_OUT" = "evilcraft:weather_container@1 type RAIN" ] \
    || fail "rain produced '$SAN_OUT', expected one weather container of type RAIN"
SPENT=$((TANK_BEFORE - SAN_TANK))
EXPECT_SPENT=60000
if [ "$SELFTEST" = sanguinary ]; then
    echo "  (selftest: must fail) asserting the machine spent nothing"
    EXPECT_SPENT=0
fi
[ "$SPENT" = "$EXPECT_SPENT" ] \
    || fail "the operation spent $SPENT mB, expected $EXPECT_SPENT (tank $TANK_BEFORE -> $SAN_TANK)"
[ "$SAN_PROGRESS" = 0 ] || fail "the finished operation sits at progress $SAN_PROGRESS"
echo "  100 ticks: $SAN_OUT for one consumer, the virtual tank $TANK_BEFORE -> $SAN_TANK ($SPENT mB)" >&2

# 3. The weather differential: the same container in clear weather makes a CLEAR one.
ctl command "weather clear 6000" >/dev/null
settle
fill_ring $SAN_X2 $SAN_Z 8
place_sanguinary $SAN_X2 $SAN_Z
san_insert $SAN_X2 $SAN_Z
sanguinary_read $SAN_X2 $SAN_Z
TANK_BEFORE=$SAN_TANK
ctl wait 130 >/dev/null
sanguinary_read $SAN_X2 $SAN_Z
[ "$SAN_OUT" = "evilcraft:weather_container@1 type CLEAR" ] \
    || fail "clear weather produced '$SAN_OUT', expected one weather container of type CLEAR"
[ "$((TANK_BEFORE - SAN_TANK))" = 60000 ] \
    || fail "the clear-weather operation spent $((TANK_BEFORE - SAN_TANK)) mB, expected 60000"

# 4. The machine breaks into itself in survival with a pickaxe (its loot table and tag).
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
ctl command "execute in minecraft:overworld run tp @s $((SAN_X - 2)).5 $SAN_Y $((SAN_Z - 2)).5" >/dev/null
ctl wait 6 >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl wait 4 >/dev/null
SAN_BREAK=$(ctl break $SAN_X $SAN_Y $SAN_Z) || fail "the sanguinary accumulator did not break"
ctl wait 10 >/dev/null
[ "$(block_name $SAN_X $SAN_Y $SAN_Z)" = "minecraft:air" ] || fail "the machine is still $(block_name $SAN_X $SAN_Y $SAN_Z) after mining"
[ "$(jq -r --arg i "$SAN_ITEM" '.drops[$i] // 0' <<<"$SAN_BREAK")" -ge 1 ] \
    || fail "the survival break of $SAN_ITEM dropped nothing: $(jq -c '.drops' <<<"$SAN_BREAK")"
echo "  break: $(jq -c '{block, drops, picked_up, items_left_on_ground}' <<<"$SAN_BREAK")" >&2
ctl command "gamemode creative @s" >/dev/null
ctl wait 4 >/dev/null

[ "$SAN_MENU_OK" = 1 ] || fail "the sanguinary's menu never opened in two attempts (the MENU-SOFT-FAIL dumps above carry the state)"

# ===========================================================================
# BF (0.2.30): the Spirit Furnace - the hollow cube, its tank and the spirit cook.
# ===========================================================================
echo "== BF: the Spirit Furnace cooks a spirit inside its hollow cube (0.2.30) =="
SF_ITEM=evilcraft:spirit_furnace
SF_BOX=evilcraft:box_of_eternal_closure

# sf_build X Y Z DIM: a hollow cube of Dark Blood Bricks with the controller at (X,Y,Z).
sf_build() { # x y z dim
    local x=$1 y=$2 z=$3 d=$4 i j k b last=$(($4 - 1))
    # Stand beside the site first: a setblock in an unloaded chunk is refused
    # ("That position is not loaded") and the previous phase leaves the player far away.
    ctl command "execute in minecraft:the_end run tp @s $((x - 3)).5 $y $((z + 1)).5" >/dev/null
    ctl wait 10 >/dev/null
    for i in $(seq 0 $last); do
        for j in $(seq 0 $last); do
            for k in $(seq 0 $last); do
                if [ $i -ne 0 ] && [ $j -ne 0 ] && [ $k -ne 0 ] && [ $i -ne $last ] && [ $j -ne $last ] && [ $k -ne $last ]; then
                    continue
                fi
                b=evilcraft:dark_blood_brick
                if [ $i -eq 0 ] && [ $j -eq 0 ] && [ $k -eq 0 ]; then b=$SF_ITEM; fi
                ctl command "execute in minecraft:the_end run setblock $((x + i)) $((y + j)) $((z + k)) $b" >/dev/null
            done
        done
    done
    ctl wait 10 >/dev/null
    [ "$(block_name "$x" "$y" "$z")" = "$SF_ITEM" ] \
        || fail "the controller did not place at $x,$y,$z (got '$(block_name "$x" "$y" "$z")')"
}

# sf_read X Y Z: the readout line, parsed into SF_FORMED, SF_SIZE, SF_INNER,
# SF_TANK, SF_PROGRESS, SF_DURATION, SF_SPIRIT, SF_FITS and SF_DROPS.
sf_read() { # x y z
    local prev line i
    prev=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 'Spirit Furnace \[' || true)
    say "evilcraft furnace $1 $2 $3"
    line=$prev
    for i in $(seq 1 60); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 'Spirit Furnace \[' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /evilcraft furnace reply at $1 $2 $3"
    SF_LINE=$line
    SF_FORMED=$(sed -n 's/.*formed=\([a-z]*\),.*/\1/p' <<<"$line")
    SF_SIZE=$(sed -n 's/.*size \([0-9]*x[0-9]*x[0-9]*\), inner.*/\1/p' <<<"$line")
    SF_INNER=$(sed -n 's/.*inner \([0-9]*x[0-9]*x[0-9]*\),.*/\1/p' <<<"$line")
    SF_TANK=$(sed -n 's/.*tank \([0-9]*\)\/[0-9]* mB.*/\1/p' <<<"$line")
    SF_PROGRESS=$(sed -n 's/.*progress \([0-9]*\)\/[0-9]*.*/\1/p' <<<"$line")
    SF_DURATION=$(sed -n 's/.*progress [0-9]*\/\([0-9]*\).*/\1/p' <<<"$line")
    SF_SPIRIT=$(sed -n 's/.*spirit \([^,]*\), fits=.*/\1/p' <<<"$line")
    SF_FITS=$(sed -n 's/.*fits=\([a-z]*\), drops.*/\1/p' <<<"$line")
    SF_DROPS=$(sed -n 's/.*drops \[\([^]]*\)\].*/\1/p' <<<"$line")
    [ -n "$SF_TANK" ] || fail "the furnace readout did not parse: $line"
    echo "  $line" >&2
}

# sf_box X Y Z SPIRIT|none: put a box carrying SPIRIT in the box slot.
sf_box() { # x y z spirit
    local item=minecraft:air
    [ "$4" = none ] || item="$SF_BOX[minecraft:custom_data={spirit:\"$4\"}]"
    ctl command "execute in minecraft:the_end run item replace block $1 $2 $3 container.1 with $item" >/dev/null
    ctl wait 4 >/dev/null
}

# sf_clear X Y Z: the four drop slots emptied.
sf_clear() { # x y z
    local slot
    for slot in 2 3 4 5; do
        ctl command "execute in minecraft:the_end run item replace block $1 $2 $3 container.$slot with minecraft:air" >/dev/null
    done
    ctl wait 4 >/dev/null
}

# 1. The hollow cube forms around its controller, empty.
SF_X=$((X0 + 4)); SF_Y=101; SF_Z=2
SF_X2=$((X0 + 10)); SF_Z2=6
# The arena floor can be holed by an earlier phase and an earlier phase can leave
# the player dead (a mob hit while survival); the clicks below need solid ground
# and a live player, so force-load the site, lay the floor, and respawn first.
ctl command "execute in minecraft:the_end run forceload add $((SF_X - 4)) $((SF_Z - 2)) $((SF_X2 + 6)) $((SF_Z2 + 6))" >/dev/null
ctl command "execute in minecraft:the_end run fill $((SF_X - 3)) 100 $((SF_Z - 1)) $((SF_X2 + 5)) 100 $((SF_Z2 + 5)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((SF_X - 3)).5 $SF_Y $((SF_Z + 1)).5" >/dev/null
ctl wait 10 >/dev/null
SF_HEALTH=$(ctl state | jq -r '.player.health // 0')
if [ "${SF_HEALTH%.*}" = 0 ]; then
    ctl respawn >/dev/null 2>&1 || true
    ctl wait 10 >/dev/null
fi
ctl command "gamemode creative @s" >/dev/null
ctl wait 4 >/dev/null
sf_build $SF_X $SF_Y $SF_Z 3
sf_read $SF_X $SF_Y $SF_Z
[ "$SF_FORMED" = true ] || fail "the 3x3x3 cube of Dark Blood Bricks did not form (formed=$SF_FORMED)"
[ "$SF_SIZE" = 2x2x2 ] || fail "the 3x3x3 cube reads size $SF_SIZE, expected 2x2x2"
[ "$SF_INNER" = 1x1x1 ] || fail "the 3x3x3 cube reads inner $SF_INNER, expected 1x1x1"
[ "$SF_TANK" = 0 ] || fail "a fresh furnace holds $SF_TANK mB"
[ "$SF_SPIRIT" = none ] || fail "an empty box slot reads spirit $SF_SPIRIT"

# 2. Its ten-slot menu opens; one frame of it, inside this same leg.
open_menu $SF_X $SF_Y $SF_Z 10
SF_MENU_SHOT="${SHOT_DIR:-$SCRATCH}/spirit-furnace-menu.png"
mkdir -p "$(dirname "$SF_MENU_SHOT")"
ctl screenshot "$SF_MENU_SHOT" >/dev/null || fail "the spirit furnace menu screenshot failed"
echo "  shot: $SF_MENU_SHOT (the spirit furnace's ten-slot menu at $SF_X,$SF_Y,$SF_Z)" >&2
ctl close >/dev/null 2>&1 || true
ctl wait 8 >/dev/null

# 3. A chicken cooks in 40 ticks for exactly 1,000 mB: the tank is filled with
#    exactly one cycle, so it must end empty with a drop in a slot.
sf_box $SF_X $SF_Y $SF_Z minecraft:chicken
say "evilcraft blood $SF_X $SF_Y $SF_Z 1000"
ctl wait 4 >/dev/null
sf_read $SF_X $SF_Y $SF_Z
[ "$SF_SPIRIT" = minecraft:chicken ] || fail "the box's spirit reads $SF_SPIRIT, expected minecraft:chicken"
[ "$SF_FITS" = true ] || fail "a chicken does not fit the 3x3x3 cube"
ctl wait 60 >/dev/null
sf_read $SF_X $SF_Y $SF_Z
[ -n "$SF_DROPS" ] || fail "the chicken cook dropped nothing (drops [])"
SF_SPENT=$((1000 - SF_TANK))
SF_EXPECT=1000
if [ "$SELFTEST" = furnace ]; then
    echo "  (selftest: must fail) asserting the furnace spent nothing"
    SF_EXPECT=0
fi
[ "$SF_SPENT" = "$SF_EXPECT" ] || fail "the furnace spent $SF_SPENT mB, expected $SF_EXPECT (tank $SF_TANK)"
[ "$SF_PROGRESS" = 0 ] || fail "the finished cook sits at progress $SF_PROGRESS"
echo "  40 ticks: a chicken cooked for $SF_SPENT mB, drops [$SF_DROPS]" >&2

# 4. A zombie does NOT fit the same cube (the mod's own gametest), so the same
#    blood is not spent over the same window.
sf_clear $SF_X $SF_Y $SF_Z
sf_box $SF_X $SF_Y $SF_Z minecraft:zombie
say "evilcraft blood $SF_X $SF_Y $SF_Z 5000"
ctl wait 30 >/dev/null
sf_read $SF_X $SF_Y $SF_Z
[ "$SF_FITS" = false ] || fail "a zombie fits a 3x3x3 cube (the mod's gametest says it must not)"
[ "$SF_TANK" = 5000 ] || fail "a too-big spirit spent $((5000 - SF_TANK)) mB"
[ "$SF_PROGRESS" = 0 ] || fail "a too-big spirit sits at progress $SF_PROGRESS"
[ -z "$SF_DROPS" ] || fail "a too-big spirit dropped [$SF_DROPS]"

# 5. A 4x4x4 cube fits the zombie, and it cooks there.
sf_build $SF_X2 $SF_Y $SF_Z2 4
sf_read $SF_X2 $SF_Y $SF_Z2
[ "$SF_FORMED" = true ] || fail "the 4x4x4 cube did not form"
[ "$SF_SIZE" = 3x3x3 ] || fail "the 4x4x4 cube reads size $SF_SIZE, expected 3x3x3"
sf_box $SF_X2 $SF_Y $SF_Z2 minecraft:zombie
# The zombie's rotten flesh is `set_count uniform 0..2`, so a completed cycle can
# legitimately drop nothing (measured: this assertion flaked in hosted runs
# 50603941031 and 50617348281 of 0.2.31): retry the cook, bounded.
for SF_ATTEMPT in 1 2 3 4; do
    say "evilcraft blood $SF_X2 $SF_Y $SF_Z2 10000"
    ctl wait 260 >/dev/null
    sf_read $SF_X2 $SF_Y $SF_Z2
    [ -n "$SF_DROPS" ] && break
    sf_clear $SF_X2 $SF_Y $SF_Z2
done
[ "$SF_FITS" = true ] || fail "a zombie does not fit a 4x4x4 cube"
[ -n "$SF_DROPS" ] || fail "the zombie cook dropped nothing in four cycles"
[ "$SF_TANK" -lt 10000 ] || fail "the 4x4x4 furnace spent nothing"
echo "  the 4x4x4 cube cooks the zombie: tank $SF_TANK, drops [$SF_DROPS] (attempt $SF_ATTEMPT)" >&2

# 6. One brick out: the cube is no longer formed and no blood moves.
ctl command "execute in minecraft:the_end run setblock $SF_X2 $((SF_Y + 1)) $SF_Z2 minecraft:air" >/dev/null
ctl wait 6 >/dev/null
sf_read $SF_X2 $SF_Y $SF_Z2
[ "$SF_FORMED" = false ] || fail "the cube reads formed after a brick was taken out"
SF_OPEN_TANK=$SF_TANK
ctl wait 20 >/dev/null
sf_read $SF_X2 $SF_Y $SF_Z2
[ "$SF_TANK" = "$SF_OPEN_TANK" ] || fail "an open cube spent $((SF_OPEN_TANK - SF_TANK)) mB"

# ===========================================================================
# BG (0.2.31): the Spirit Reanimator - a boxed spirit and an egg into its egg.
# ===========================================================================
echo "== BG: the Spirit Reanimator turns a boxed spirit and an egg into its spawn egg (0.2.31) =="
RA_ITEM=evilcraft:spirit_reanimator
RA_SPIRIT_EGG=evilcraft:spirit_spawn_egg
RA_X=$((X0 + 16)); RA_Y=101; RA_Z=-10

# ra_read X Y Z: the readout line, parsed into RA_TANK, RA_STATE, RA_PROGRESS,
# RA_BOX, RA_EGG, RA_OUT, RA_OUT_ITEM, RA_OUT_COUNT and RA_OUT_ENTITY.
ra_read() { # x y z
    local prev line i
    prev=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 'Spirit Reanimator \[' || true)
    say "evilcraft reanimator $1 $2 $3"
    line=$prev
    for i in $(seq 1 60); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 'Spirit Reanimator \[' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /evilcraft reanimator reply at $1 $2 $3"
    RA_LINE=$line
    RA_TANK=$(sed -n 's/.*tank \([0-9]*\)\/[0-9]* mB.*/\1/p' <<<"$line")
    RA_STATE=$(sed -n 's/.*state \([a-z]*\), progress.*/\1/p' <<<"$line")
    RA_PROGRESS=$(sed -n 's/.*progress \([0-9]*\)\/[0-9]*.*/\1/p' <<<"$line")
    RA_BOX=$(sed -n 's/.*box \([^,]*\), egg.*/\1/p' <<<"$line")
    RA_EGG=$(sed -n 's/.*egg \([^,]*\), out.*/\1/p' <<<"$line")
    RA_OUT=$(sed -n 's/.*out \([^,]*\), t=.*/\1/p' <<<"$line")
    RA_OUT_ITEM=$(sed -n 's/^\([^@]*\)@.*/\1/p' <<<"$RA_OUT")
    RA_OUT_COUNT=$(sed -n 's/^[^@]*@\([0-9]*\).*/\1/p' <<<"$RA_OUT")
    RA_OUT_ENTITY=$(sed -n 's/.* entity \([^ ]*\).*/\1/p' <<<"$RA_OUT")
    [ -n "$RA_TANK" ] || fail "the reanimator readout did not parse: $line"
    echo "  $line" >&2
}

# ra_box X Y Z SPIRIT: put a box carrying SPIRIT in the box slot (slot 1).
ra_box() { # x y z spirit
    ctl command "execute in minecraft:the_end run item replace block $1 $2 $3 container.1 with evilcraft:box_of_eternal_closure[minecraft:custom_data={spirit:\"$4\"}]" >/dev/null
    ctl wait 4 >/dev/null
}

# A site of its own: floor, force-load, live player, then the machine.
ctl command "execute in minecraft:the_end run forceload add $((RA_X - 4)) $((RA_Z - 4)) $((RA_X + 4)) $((RA_Z + 4))" >/dev/null
ctl command "execute in minecraft:the_end run fill $((RA_X - 3)) 100 $((RA_Z - 3)) $((RA_X + 3)) 108 $((RA_Z + 3)) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run fill $((RA_X - 3)) 100 $((RA_Z - 3)) $((RA_X + 3)) 100 $((RA_Z + 3)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((RA_X - 2)).5 $RA_Y $((RA_Z + 1)).5" >/dev/null
ctl wait 10 >/dev/null
RA_HEALTH=$(ctl state | jq -r '.player.health // 0')
if [ "${RA_HEALTH%.*}" = 0 ]; then
    ctl respawn >/dev/null 2>&1 || true
    ctl wait 10 >/dev/null
fi
ctl command "gamemode creative @s" >/dev/null
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run setblock $RA_X $RA_Y $RA_Z $RA_ITEM" >/dev/null
ctl wait 6 >/dev/null
[ "$(block_name $RA_X $RA_Y $RA_Z)" = "$RA_ITEM" ] \
    || fail "the reanimator did not place at $RA_X,$RA_Y,$RA_Z (got '$(block_name $RA_X $RA_Y $RA_Z)')"
ra_read $RA_X $RA_Y $RA_Z
[ "$RA_TANK" = 0 ] || fail "a fresh reanimator holds $RA_TANK mB"
[ "$RA_BOX" = none ] || fail "an empty box slot reads $RA_BOX"
[ "$RA_OUT" = empty@0 ] || fail "a fresh reanimator's output reads $RA_OUT"

# 1. Its eight-slot menu opens; one frame of it, inside this same leg.
open_menu $RA_X $RA_Y $RA_Z 8
RA_SHOT="${SHOT_DIR:-$SCRATCH}/spirit-reanimator-menu.png"
mkdir -p "$(dirname "$RA_SHOT")"
ctl screenshot "$RA_SHOT" >/dev/null || fail "the spirit reanimator menu screenshot failed"
echo "  shot: $RA_SHOT (the spirit reanimator's eight-slot menu at $RA_X,$RA_Y,$RA_Z)" >&2
ctl close >/dev/null 2>&1 || true
ctl wait 8 >/dev/null

# 2. A box and blood but no egg: the clock does not run and nothing is spent.
ra_box $RA_X $RA_Y $RA_Z minecraft:zombie
say "evilcraft blood $RA_X $RA_Y $RA_Z 2500"
ctl wait 6 >/dev/null
ra_read $RA_X $RA_Y $RA_Z
[ "$RA_BOX" = minecraft:zombie ] || fail "the box's spirit reads $RA_BOX, expected minecraft:zombie"
[ "$RA_TANK" = 2500 ] || fail "the harness set $RA_TANK mB, expected 2500"
ctl wait 70 >/dev/null
ra_read $RA_X $RA_Y $RA_Z
[ "$RA_TANK" = 2500 ] || fail "a reanimator with no egg spent $((2500 - RA_TANK)) mB"
[ "$RA_PROGRESS" = 0 ] || fail "a reanimator with no egg sits at progress $RA_PROGRESS"

# 3. One egg in: 500 ticks turn the zombie box into a zombie spawn egg for exactly 2,500 mB.
ctl command "execute in minecraft:the_end run item replace block $RA_X $RA_Y $RA_Z container.2 with minecraft:egg 1" >/dev/null
ctl wait 4 >/dev/null
ctl wait 520 >/dev/null
ra_read $RA_X $RA_Y $RA_Z
RA_SPENT=$((2500 - RA_TANK))
RA_EXPECT=2500
if [ "$SELFTEST" = reanimator ]; then
    echo "  (selftest: must fail) asserting the reanimator spent nothing"
    RA_EXPECT=0
fi
[ "$RA_SPENT" = "$RA_EXPECT" ] || fail "the reanimator spent $RA_SPENT mB, expected $RA_EXPECT (tank $RA_TANK)"
[ "$RA_PROGRESS" = 0 ] || fail "the finished reanimation sits at progress $RA_PROGRESS"
[ "$RA_BOX" = none ] || fail "the box was not cleared after the reanimation (reads $RA_BOX)"
[ "$RA_EGG" = empty@0 ] || fail "the egg was not consumed (reads $RA_EGG)"
[ "$RA_OUT_ITEM" = "$RA_SPIRIT_EGG" ] || fail "the output is $RA_OUT_ITEM, expected $RA_SPIRIT_EGG"
[ "$RA_OUT_COUNT" = 1 ] || fail "the output holds $RA_OUT_COUNT eggs, expected 1"
[ "$RA_OUT_ENTITY" = minecraft:zombie ] || fail "the egg names '$RA_OUT_ENTITY', expected minecraft:zombie"
echo "  500 ticks: $RA_SPENT mB for one egg, out $RA_OUT" >&2

# 4. The egg taken out of the output slot is a real spawn egg: using it spawns the mob.
open_menu $RA_X $RA_Y $RA_Z 8
RA_DST=$(ctl screen | jq -r '[.slots[] | select(.slot < 9 and .item == null) | .slot] | .[0] // ""')
[ -n "$RA_DST" ] || fail "no empty hotbar slot to put the spirit egg in"
ctl click-slot 303 >/dev/null || fail "the spirit egg did not leave the output slot"
ctl wait 2 >/dev/null
ctl click-slot "$RA_DST" >/dev/null || fail "the spirit egg did not land in slot $RA_DST"
ctl close >/dev/null 2>&1 || true
ctl wait 6 >/dev/null
ctl select $((RA_DST + 1)) >/dev/null
ctl wait 4 >/dev/null
[ "$(ctl inventory | jq -r '.held.item')" = "$RA_SPIRIT_EGG" ] \
    || fail "the held item is $(ctl inventory | jq -r '.held.item'), expected the spirit egg"
RA_MOBS_BEFORE=$(ctl entities 16 minecraft:zombie | jq -r '.entities | length')
# Aim at the floor cell beside the machine, not under it: the machine stands between
# the player and the block below itself, so that face is not visible.
ctl look-at-block $((RA_X - 1)) 100 $RA_Z up >/dev/null 2>&1 || fail "cannot aim at the floor beside $RA_X,100,$RA_Z"
ctl interact $((RA_X - 1)) 100 $RA_Z up >/dev/null || fail "the spirit egg click failed"
ctl wait 10 >/dev/null
RA_MOBS_AFTER=$(ctl entities 16 minecraft:zombie | jq -r '.entities | length')
[ "$RA_MOBS_AFTER" = $((RA_MOBS_BEFORE + 1)) ] \
    || fail "the zombie egg spawned nothing: zombie count $RA_MOBS_BEFORE -> $RA_MOBS_AFTER"
echo "  the egg from the output slot spawned a zombie: zombies $RA_MOBS_BEFORE -> $RA_MOBS_AFTER" >&2

# 5. The same machine with a chicken box: the output follows the box, not a constant.
ra_box $RA_X $RA_Y $RA_Z minecraft:chicken
ctl command "execute in minecraft:the_end run item replace block $RA_X $RA_Y $RA_Z container.3 with minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run item replace block $RA_X $RA_Y $RA_Z container.2 with minecraft:egg 1" >/dev/null
say "evilcraft blood $RA_X $RA_Y $RA_Z 2500"
ctl wait 6 >/dev/null
ctl wait 520 >/dev/null
ra_read $RA_X $RA_Y $RA_Z
[ "$RA_OUT_ENTITY" = minecraft:chicken ] || fail "a chicken box made '$RA_OUT_ENTITY', expected minecraft:chicken"
[ "$RA_TANK" = 0 ] || fail "the chicken reanimation left $RA_TANK mB, expected 0"

# 6. Both spirit machines break into themselves in survival with a pickaxe (their loot
#    tables and the mineable tag the dialect gate found missing for both in this slice).
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl wait 4 >/dev/null
break_survival $RA_X $RA_Y $RA_Z $RA_ITEM
RA_FX=$((RA_X + 1))
ctl command "execute in minecraft:the_end run setblock $RA_FX $RA_Y $RA_Z evilcraft:spirit_furnace" >/dev/null
ctl wait 4 >/dev/null
break_survival $RA_FX $RA_Y $RA_Z evilcraft:spirit_furnace
ctl command "gamemode creative @s" >/dev/null
ctl wait 4 >/dev/null

# ===========================================================================
# BH (0.2.32): the Vengeance Spirit and the Box of Eternal Closure capture.
# ===========================================================================
echo "== BH: a frozen Vengeance Spirit is captured by a Box of Eternal Closure (0.2.32) =="
BXS_ITEM=evilcraft:box_of_eternal_closure
BXS_X=$((X0 + 22)); BXS_Y=101; BXS_Z=-16

# bx_read X Y Z: the box readout line, parsed into BXS_SPIRIT and BXS_TARGET.
bx_read() { # x y z
    local prev line i
    prev=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 'Box of Eternal Closure \[' || true)
    say "evilcraft box $1 $2 $3"
    line=$prev
    for i in $(seq 1 60); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 'Box of Eternal Closure \[' || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /evilcraft box reply at $1 $2 $3"
    BXS_LINE=$line
    BXS_SPIRIT=$(sed -n 's/.*spirit \([^,]*\), target.*/\1/p' <<<"$line")
    BXS_TARGET=$(sed -n 's/.*target \([^,]*\), t=.*/\1/p' <<<"$line")
    # Slice 33: the spirit model the renderer submits, `<id> <count>`.
    # Slice 34: the lid fraction after it, `lid <fraction>` at the line's end.
    # Slice 35: the beam to a target spirit, `beam <id> <count>` before the lid.
    BXS_DRAW=$(sed -n 's/.*draw \([^ ]*\) \([0-9]*\).*/\1/p' <<<"$line")
    BXS_DRAW_COUNT=$(sed -n 's/.*draw \([^ ]*\) \([0-9]*\).*/\2/p' <<<"$line")
    BXS_BEAM=$(sed -n 's/.*beam \([^ ]*\) \([0-9]*\).*/\1/p' <<<"$line")
    BXS_BEAM_COUNT=$(sed -n 's/.*beam \([^ ]*\) \([0-9]*\).*/\2/p' <<<"$line")
    # Slice 36: the BER's render bounding box, six one-decimal world corners.
    BXS_BB=$(sed -n 's/.*\(bb -\{0,1\}[0-9.]* -\{0,1\}[0-9.]* -\{0,1\}[0-9.]* -\{0,1\}[0-9.]* -\{0,1\}[0-9.]* -\{0,1\}[0-9.]*\), lid .*/\1/p' <<<"$line")
    BXS_BB_MAX_X=$(sed -n 's/.*bb [-0-9.]* [-0-9.]* [-0-9.]* \(-\{0,1\}[0-9.]*\) [-0-9.]* [-0-9.]*, lid .*/\1/p' <<<"$line")
    BXS_LID=$(sed -n 's/.*lid \([0-9.]*\)$/\1/p' <<<"$line")
    [ -n "$BXS_TARGET" ] || fail "the box readout did not parse: $line"
    [ -n "$BXS_DRAW_COUNT" ] || fail "the box readout carried no draw: $line"
    [ -n "$BXS_BEAM_COUNT" ] || fail "the box readout carried no beam: $line"
    [ -n "$BXS_BB" ] || fail "the box readout carried no bb: $line"
    [ -n "$BXS_LID" ] || fail "the box readout carried no lid: $line"
    echo "  $line" >&2
}

# sp_read X Y Z RADIUS INNER: the newest spirit line naming INNER, parsed into
# SPS_INNER, SPS_FROZEN and SPS_REMAINING. The line is matched by its inner id
# because a box pulls its target while the readout runs (the spirit is not
# where it spawned), and other spirits may stand in the same radius.
sp_read() { # x y z radius inner
    local prev line i
    prev=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 "Vengeance Spirit id .* inner $5," || true)
    say "evilcraft spirit $1 $2 $3 $4"
    line=$prev
    for i in $(seq 1 60); do
        ctl wait 4 >/dev/null
        line=$(ctl messages 30 | jq -r '.chat[]' | grep -m1 "Vengeance Spirit id .* inner $5," || true)
        [ -n "$line" ] && [ "$line" != "$prev" ] && break
    done
    [ -n "$line" ] && [ "$line" != "$prev" ] || fail "no /evilcraft spirit reply naming $5 at $1 $2 $3"
    SPS_LINE=$line
    SPS_INNER=$(sed -n 's/.*inner \([^,]*\), frozen.*/\1/p' <<<"$line")
    SPS_FROZEN=$(sed -n 's/.*frozen \(-\{0,1\}[0-9]*\), remaining.*/\1/p' <<<"$line")
    SPS_REMAINING=$(sed -n 's/.*remaining \(-\{0,1\}[0-9]*\), t=.*/\1/p' <<<"$line")
    [ -n "$SPS_REMAINING" ] || fail "the spirit readout did not parse: $line"
    echo "  $line" >&2
}

# The site: floor, force-load, a live creative player (the BG pattern). The floor
# reaches the two machines at z+6 and the box's own re-placement at x+2.
ctl command "execute in minecraft:the_end run forceload add $((BXS_X - 4)) $((BXS_Z - 4)) $((BXS_X + 16)) $((BXS_Z + 10))" >/dev/null
ctl command "execute in minecraft:the_end run fill $((BXS_X - 3)) 100 $((BXS_Z - 3)) $((BXS_X + 15)) 108 $((BXS_Z + 9)) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run fill $((BXS_X - 3)) 100 $((BXS_Z - 3)) $((BXS_X + 15)) 100 $((BXS_Z + 9)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((BXS_X - 2)).5 $BXS_Y $((BXS_Z + 1)).5" >/dev/null
ctl wait 10 >/dev/null
BXS_HEALTH=$(ctl state | jq -r '.player.health // 0')
if [ "${BXS_HEALTH%.*}" = 0 ]; then
    ctl respawn >/dev/null 2>&1 || true
    ctl wait 10 >/dev/null
fi
ctl command "gamemode creative @s" >/dev/null
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run setblock $BXS_X $BXS_Y $BXS_Z $BXS_ITEM" >/dev/null
ctl wait 6 >/dev/null
[ "$(block_name $BXS_X $BXS_Y $BXS_Z)" = "$BXS_ITEM" ] \
    || fail "the box did not place at $BXS_X,$BXS_Y,$BXS_Z (got '$(block_name $BXS_X $BXS_Y $BXS_Z)')"
bx_read $BXS_X $BXS_Y $BXS_Z
[ "$BXS_SPIRIT" = none ] || fail "a fresh box reads spirit $BXS_SPIRIT"
[ "$BXS_TARGET" = none ] || fail "a fresh box reads target $BXS_TARGET"

# 1. The radius: a frozen spirit twelve blocks away is not even a target.
say "evilcraft spirit spawn minecraft:chicken $((BXS_X + 12)) $BXS_Y $BXS_Z 1200"
ctl wait 30 >/dev/null
bx_read $BXS_X $BXS_Y $BXS_Z
[ "$BXS_TARGET" = none ] || fail "a spirit twelve blocks away is a target ($BXS_TARGET)"
[ "$BXS_SPIRIT" = none ] || fail "a spirit twelve blocks away was captured ($BXS_SPIRIT)"

# 2. The frost: an unfrozen spirit six blocks away is in reach but never taken.
say "evilcraft spirit spawn minecraft:cow $((BXS_X + 6)) $BXS_Y $BXS_Z 0"
ctl wait 30 >/dev/null
bx_read $BXS_X $BXS_Y $BXS_Z
[ "$BXS_TARGET" = none ] || fail "an unfrozen spirit is a target ($BXS_TARGET)"
[ "$BXS_SPIRIT" = none ] || fail "an unfrozen spirit was captured ($BXS_SPIRIT)"

# 3. A frozen spirit nine blocks away is read, then pulled in and captured:
#    capture can only happen after the pull carried it to the box.
say "evilcraft spirit spawn minecraft:zombie $((BXS_X + 9)) $BXS_Y $BXS_Z 1200"
ctl wait 2 >/dev/null
sp_read $BXS_X $BXS_Y $BXS_Z 10 minecraft:zombie
[ "$SPS_INNER" = minecraft:zombie ] || fail "the spawned spirit reads inner $SPS_INNER"
[ "$SPS_FROZEN" -gt 0 ] || fail "the spawned spirit reads frozen $SPS_FROZEN"
bx_read $BXS_X $BXS_Y $BXS_Z
[ "$BXS_TARGET" != none ] || fail "the frozen zombie at nine blocks is not a target"
for BXS_ATTEMPT in $(seq 1 12); do
    [ "$BXS_SPIRIT" != none ] && break
    ctl wait 20 >/dev/null
    bx_read $BXS_X $BXS_Y $BXS_Z
done
BXS_EXPECT=minecraft:zombie
if [ "$SELFTEST" = spirit ]; then
    echo "  (selftest: must fail) asserting the captured spirit is not the zombie's"
    BXS_EXPECT=minecraft:chicken
fi
[ "$BXS_SPIRIT" = "$BXS_EXPECT" ] \
    || fail "the box captured '$BXS_SPIRIT', expected $BXS_EXPECT"
[ "$BXS_TARGET" = none ] || fail "a filled box still has a target ($BXS_TARGET)"

# One frame of the scene, inside this same leg.
ctl look-at-block $BXS_X $BXS_Y $BXS_Z >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
BXS_SHOT="${SHOT_DIR:-$SCRATCH}/eternal-box.png"
mkdir -p "$(dirname "$BXS_SHOT")"
ctl screenshot "$BXS_SHOT" >/dev/null || fail "the box screenshot failed"
echo "  shot: $BXS_SHOT (the Box of Eternal Closure at $BXS_X,$BXS_Y,$BXS_Z)" >&2

# 4. The box item carries the captured spirit: a survival break and a pickup.
#    The leftover spirits (the far frozen one and the unfrozen one) would stand
#    in the break's way, so they are removed now that their differentials ran.
ctl command "execute in minecraft:the_end run kill @e[type=evilcraft:vengeance_spirit]" >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl wait 4 >/dev/null
break_survival $BXS_X $BXS_Y $BXS_Z $BXS_ITEM
pick_hold $BXS_X $BXS_Y $BXS_Z $BXS_ITEM
grep -qE 'spirit: ?"minecraft:zombie"' <<<"$HELD_COMPONENTS" \
    || fail "the box item does not carry the captured spirit: $HELD_COMPONENTS"
ctl command "gamemode creative @s" >/dev/null
ctl wait 4 >/dev/null

# 5. Both spirit machines read the captured box: the furnace names its spirit,
#    the reanimator makes the spirit's egg for exactly 2,500 mB.
BXS_FX=$((BXS_X + 4)); BXS_FZ=$((BXS_Z + 6))
ctl command "execute in minecraft:the_end run setblock $BXS_FX $BXS_Y $BXS_FZ evilcraft:spirit_furnace" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run item replace block $BXS_FX $BXS_Y $BXS_FZ container.1 from entity @s weapon.mainhand" >/dev/null
ctl wait 6 >/dev/null
sf_read $BXS_FX $BXS_Y $BXS_FZ
[ "$SF_SPIRIT" = minecraft:zombie ] || fail "the furnace reads the captured box as $SF_SPIRIT"

# 6. The item puts its spirit back: place the held box, read it, break it again.
BXS_PX=$((BXS_X + 2)); BXS_PZ=$((BXS_Z + 6))
ctl command "execute in minecraft:the_end run tp @s $((BXS_PX - 2)).5 $BXS_Y $((BXS_PZ + 1)).5" >/dev/null
ctl wait 6 >/dev/null
ctl look-at-block $BXS_PX $((BXS_Y - 1)) $BXS_PZ up >/dev/null 2>&1 || fail "cannot aim at the floor under $BXS_PX,$BXS_Y,$BXS_PZ"
ctl wait 4 >/dev/null
ctl interact $BXS_PX $((BXS_Y - 1)) $BXS_PZ up >/dev/null || fail "the captured box did not place back"
ctl wait 8 >/dev/null
[ "$(block_name $BXS_PX $BXS_Y $BXS_PZ)" = "$BXS_ITEM" ] \
    || fail "the captured box placed as '$(block_name $BXS_PX $BXS_Y $BXS_PZ)'"
bx_read $BXS_PX $BXS_Y $BXS_PZ
[ "$BXS_SPIRIT" = minecraft:zombie ] || fail "a placed-back box reads spirit $BXS_SPIRIT"
ctl command "gamemode survival @s" >/dev/null
# The pickup above left the box in hand: the pickaxe is back in slot 1.
ctl select 1 >/dev/null
ctl wait 4 >/dev/null
break_survival $BXS_PX $BXS_Y $BXS_PZ $BXS_ITEM
pick_hold $BXS_PX $BXS_Y $BXS_PZ $BXS_ITEM
ctl command "gamemode creative @s" >/dev/null
ctl wait 4 >/dev/null

BXS_RX=$((BXS_X + 8)); BXS_RZ=$((BXS_Z + 6))
ctl command "execute in minecraft:the_end run setblock $BXS_RX $BXS_Y $BXS_RZ evilcraft:spirit_reanimator" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run item replace block $BXS_RX $BXS_Y $BXS_RZ container.1 from entity @s weapon.mainhand" >/dev/null
ctl command "execute in minecraft:the_end run item replace block $BXS_RX $BXS_Y $BXS_RZ container.2 with minecraft:egg 1" >/dev/null
say "evilcraft blood $BXS_RX $BXS_Y $BXS_RZ 2500"
ctl wait 6 >/dev/null
ctl wait 520 >/dev/null
ra_read $BXS_RX $BXS_Y $BXS_RZ
[ "$RA_TANK" = 0 ] || fail "the reanimation of the captured spirit left $RA_TANK mB, expected 0"
[ "$RA_OUT_ENTITY" = minecraft:zombie ] \
    || fail "the reanimator made '$RA_OUT_ENTITY' from the captured box, expected minecraft:zombie"

# ===========================================================================
# BI (0.2.33): the box's chest shape, facing and BER spirit display.
# ===========================================================================
echo "== BI: the Box of Eternal Closure's chest shape, facing and drawn spirit (0.2.33) =="
# The captured box is still in hand from BH: place it on the floor beside an
# empty one. Its BER draws the contained zombie's model above it, and its
# readout counts that model.
BI_X=$((BXS_X + 2)); BI_Z=$((BXS_Z + 2))
read -r BI_PX BI_PZ <<<"$(awk -v x=$BI_X -v z=$BI_Z 'BEGIN { printf "%.1f %.1f", x - 0.5, z + 1.5 }')"
ctl command "execute in minecraft:the_end run tp @s $BI_PX 101 $BI_PZ" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=!player,distance=..8]" >/dev/null 2>&1 || true
ctl command "gamemode creative @s" >/dev/null
ctl wait 4 >/dev/null
ctl interact $BI_X 100 $BI_Z up >/dev/null 2>&1 || true
ctl wait 8 >/dev/null
[ "$(block_name $BI_X 101 $BI_Z)" = "$BXS_ITEM" ] \
    || fail "the captured box did not place for the display (got '$(block_name $BI_X 101 $BI_Z)')"
ctl command "execute in minecraft:the_end run setblock $((BI_X + 2)) 101 $BI_Z $BXS_ITEM" >/dev/null
ctl wait 6 >/dev/null
[ "$(block_name $((BI_X + 2)) 101 $BI_Z)" = "$BXS_ITEM" ] || fail "the empty box did not place"
bx_read $BI_X 101 $BI_Z
[ "$BXS_SPIRIT" = minecraft:zombie ] \
    || fail "the display box holds '$BXS_SPIRIT', expected the captured zombie"
[ "$BXS_DRAW" = zombie ] || fail "the filled box draws '$BXS_DRAW', expected zombie"
BI_DRAW_EXPECT=1
if [ "$SELFTEST" = boxdisplay ]; then
    echo "  (selftest: must fail) asserting the filled box draws no spirit"
    BI_DRAW_EXPECT=0
fi
[ "$BXS_DRAW_COUNT" = "$BI_DRAW_EXPECT" ] \
    || fail "the filled box draws $BXS_DRAW_COUNT spirit model(s), expected $BI_DRAW_EXPECT"
bx_read $((BI_X + 2)) 101 $BI_Z
[ "$BXS_SPIRIT" = none ] || fail "the empty box reads spirit $BXS_SPIRIT"
[ "$BXS_DRAW" = none ] || fail "the empty box draws '$BXS_DRAW', expected none"
[ "$BXS_DRAW_COUNT" = 0 ] || fail "the empty box draws $BXS_DRAW_COUNT model(s), expected 0"

# One frame of the pair, inside this same leg: the filled box with the zombie
# model above it, the empty one without.
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
read -r BI_PX BI_PZ <<<"$(awk -v x=$BI_X -v z=$BI_Z 'BEGIN { printf "%.1f %.1f", x + 1.5, z + 2.5 }')"
ctl command "execute in minecraft:the_end run tp @s $BI_PX 101 $BI_PZ" >/dev/null
ctl wait 6 >/dev/null
read -r BI_CX BI_CZ <<<"$(awk -v x=$((BI_X + 1)) -v z=$BI_Z 'BEGIN { printf "%.1f %.1f", x + 0.5, z + 0.5 }')"
ctl look-at "$BI_CX" 101.5 "$BI_CZ" >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl key f1 tap >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
BI_SHOT="${SHOT_DIR:-$SCRATCH}/eternal-box-pair.png"
mkdir -p "$(dirname "$BI_SHOT")"
ctl screenshot "$BI_SHOT" >/dev/null || fail "the box pair screenshot failed"
ctl key f1 tap >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  shot: $BI_SHOT (the filled box at $BI_X and the empty one at $((BI_X + 2)), z=$BI_Z)" >&2

# The facing follows the placer's look: from the west it faces east, from the
# south it faces north (BlockBoxOfEternalClosure.getStateForPlacement).
place_box_facing() { # x z dx dz: stand dx/dz blocks off the cell, look at it, place
    local px pz
    read -r px pz <<<"$(awk -v x="$1" -v z="$2" -v dx="$3" -v dz="$4" \
        'BEGIN { printf "%.1f %.1f", x + 0.5 + dx, z + 0.5 + dz }')"
    ctl command "execute in minecraft:the_end run tp @s $px 101 $pz" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "item replace entity @s hotbar.0 with $BXS_ITEM 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
    # Aim, then let the player's yaw reach the server's entity before the click:
    # `interact` aims and clicks in one tick, and the placement context reads the
    # server-side yaw, which is the previous tick's.
    ctl look-at-block "$1" 100 "$2" up >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl interact "$1" 100 "$2" up >/dev/null 2>&1 || true
    ctl wait 8 >/dev/null
    block_prop "$1" 101 "$2" facing
}
BI_FX=$((BXS_X + 8)); BI_FZ=$((BXS_Z + 2))
BI_FACE_W=$(place_box_facing $BI_FX $BI_FZ -1 0)
BI_FACE_S=$(place_box_facing $((BI_FX + 2)) $((BI_FZ + 2)) 0 1)
[ -n "$BI_FACE_W" ] || fail "a box placed from the west has no facing state"
[ -n "$BI_FACE_S" ] || fail "a box placed from the south has no facing state"
# The facing follows the placer's look, so two placements from different sides
# differ (the exact yaw convention is Direction.fromYRot's, unit-tested).
[ "$BI_FACE_W" != "$BI_FACE_S" ] \
    || fail "the facing does not follow the placer: both placements read '$BI_FACE_W'"
echo "  facing: from the west $BI_FACE_W, from the south $BI_FACE_S" >&2

# The chest shape's collision: an item dropped from above rests on the box's 0.43
# top, not on a full cube's 1.0 (BlockBoxOfEternalClosure's SHAPE_EW/SHAPE_NS).
ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null 2>&1 || true
read -r BI_PX BI_PZ <<<"$(awk -v x=$BI_X -v z=$BI_Z 'BEGIN { printf "%.1f %.1f", x + 1.5, z + 2.5 }')"
ctl command "execute in minecraft:the_end run tp @s $BI_PX 101 $BI_PZ" >/dev/null
ctl wait 6 >/dev/null
read -r BI_MX BI_MZ <<<"$(awk -v x=$BI_X -v z=$BI_Z 'BEGIN { printf "%.1f %.1f", x + 0.5, z + 0.5 }')"
ctl command "execute in minecraft:the_end run summon minecraft:item $BI_MX 104 $BI_MZ {Item:{id:\"minecraft:stone\",count:1}}" >/dev/null
ctl wait 60 >/dev/null
BI_REST=$(ctl entities 8 | jq -r '[.entities[] | select(.type == "minecraft:item") | .pos[1]] | min // empty')
[ -n "$BI_REST" ] || fail "the probe item is not beside the box"
awk -v y="$BI_REST" 'BEGIN { exit !(y > 101.3 && y < 101.9) }' \
    || fail "an item rests at y=$BI_REST on the box, expected its 0.43 top (a full cube rests at 102.0)"
echo "  the dropped item rests at y=$BI_REST on the box" >&2

# ===========================================================================
# BJ (0.2.34): the box's lid animation and inner end-portal face.
# ===========================================================================
echo "== BJ: the Box of Eternal Closure's lid opens and draws its end-portal face (0.2.34) =="
# The BI box at BI_X still holds the captured zombie; a filled box is closed.
bx_read $BI_X 101 $BI_Z
[ "$BXS_SPIRIT" = minecraft:zombie ] \
    || fail "the lid box holds '$BXS_SPIRIT', expected the captured zombie"
[ "$BXS_LID" = 0 ] || fail "a closed box reads lid $BXS_LID, expected 0"

# The closed frame, from the same fixed viewpoint the open one will use.
read -r BJ_PX BJ_PZ <<<"$(awk -v x=$BI_X -v z=$BI_Z 'BEGIN { printf "%.1f %.1f", x + 0.5, z + 2.5 }')"
read -r BJ_CX BJ_CZ <<<"$(awk -v x=$BI_X -v z=$BI_Z 'BEGIN { printf "%.1f %.1f", x + 0.5, z + 0.5 }')"
ctl command "execute in minecraft:the_end run tp @s $BJ_PX 101 $BJ_PZ" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null 2>&1 || true
ctl look-at "$BJ_CX" 101.5 "$BJ_CZ" >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl key f1 tap >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
BJ_CLOSED_SHOT="${SHOT_DIR:-$SCRATCH}/box-lid-closed.png"
mkdir -p "$(dirname "$BJ_CLOSED_SHOT")"
ctl screenshot "$BJ_CLOSED_SHOT" >/dev/null || fail "the closed box screenshot failed"
echo "  shot: $BJ_CLOSED_SHOT (the closed box at $BI_X,101,$BI_Z)" >&2

# An empty-hand click opens it: the lid eases open over six ticks (65 degrees at
# 11.5 a tick), and a finished opening lets the spirit out. `ctl interact`
# re-aims at the cell's centre, above the 0.43-high box, so the click is aimed
# at a point inside its shape and sent as the mouse's own right-click.
ctl command "clear @s" >/dev/null
ctl wait 4 >/dev/null
BJ_STATE=$(ctl block $BI_X 101 $BI_Z | jq -r '.state // ""')
stand_click $BI_X 101 $BI_Z 0.2 "$BJ_STATE"
ctl wait 20 >/dev/null
bx_read $BI_X 101 $BI_Z
BJ_LID_EXPECT=1
if [ "$SELFTEST" = boxlid ]; then
    echo "  (selftest: must fail) asserting the opened box's lid is still closed"
    BJ_LID_EXPECT=0
fi
awk -v a="$BXS_LID" -v b="$BJ_LID_EXPECT" 'BEGIN { exit !(a == b) }' \
    || fail "the opened box reads lid $BXS_LID, expected $BJ_LID_EXPECT"
[ "$BXS_SPIRIT" = none ] || fail "the opened box still holds '$BXS_SPIRIT'"

# The open frame, from the same viewpoint: the lid swung up, the portal face in.
ctl command "execute in minecraft:the_end run kill @e[type=evilcraft:vengeance_spirit]" >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $BJ_PX 101 $BJ_PZ" >/dev/null
ctl wait 6 >/dev/null
ctl look-at "$BJ_CX" 101.5 "$BJ_CZ" >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
BJ_OPEN_SHOT="${SHOT_DIR:-$SCRATCH}/box-lid-open.png"
mkdir -p "$(dirname "$BJ_OPEN_SHOT")"
ctl screenshot "$BJ_OPEN_SHOT" >/dev/null || fail "the open box screenshot failed"
ctl key f1 tap >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
echo "  shot: $BJ_OPEN_SHOT (the open box at $BI_X,101,$BI_Z)" >&2

# ===========================================================================
# BK (0.2.35): the Box of Eternal Closure's beam to the spirit it is pulling.
# ===========================================================================
echo "== BK: the Box of Eternal Closure draws a beam to the spirit it pulls (0.2.35) =="
BK_X=$((BXS_X + 4)); BK_Z=$((BXS_Z - 1))
# A clean site: the BI/BJ boxes are open and empty and would share this target
# (two pullers capture it twice as fast, into a box nobody reads), so they go.
ctl command "execute in minecraft:the_end run setblock $((BXS_X + 2)) 101 $((BXS_Z + 2)) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((BXS_X + 4)) 101 $((BXS_Z + 2)) minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=evilcraft:vengeance_spirit]" >/dev/null 2>&1 || true
ctl command "execute in minecraft:the_end run setblock $BK_X 101 $BK_Z minecraft:air" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run setblock $BK_X 101 $BK_Z $BXS_ITEM" >/dev/null
ctl wait 6 >/dev/null
bx_read $BK_X 101 $BK_Z
[ "$BXS_SPIRIT" = none ] || fail "the beam box is not empty ($BXS_SPIRIT)"
[ "$BXS_BEAM" = none ] || fail "an idle box names a beam ($BXS_BEAM)"
[ "$BXS_BEAM_COUNT" = 0 ] || fail "an idle box draws $BXS_BEAM_COUNT beam(s), expected 0"

# The camera watches the beam side-on, from the middle of its run.
read -r BK_PX BK_PZ <<<"$(awk -v x=$BK_X -v z=$BK_Z 'BEGIN { printf "%.1f %.1f", x + 4.5, z + 5.5 }')"
read -r BK_CX BK_CZ <<<"$(awk -v x=$BK_X -v z=$BK_Z 'BEGIN { printf "%.1f %.1f", x + 4.5, z + 0.5 }')"
ctl command "execute in minecraft:the_end run tp @s $BK_PX 101 $BK_PZ" >/dev/null
ctl wait 6 >/dev/null
ctl look-at "$BK_CX" 101.8 "$BK_CZ" >/dev/null 2>&1 || true
ctl key f1 tap >/dev/null 2>&1 || true
ctl wait 4 >/dev/null

# A frozen zombie nine blocks away: the box targets it, and the beam names it.
say "evilcraft spirit spawn minecraft:zombie $((BK_X + 9)) 101 $BK_Z 1200"
ctl wait 1 >/dev/null
bx_read $BK_X 101 $BK_Z
[ "$BXS_TARGET" != none ] || fail "the beam box does not target the frozen zombie"
BK_BEAM_EXPECT=1
if [ "$SELFTEST" = boxbeam ]; then
    echo "  (selftest: must fail) asserting the pulling box draws no beam"
    BK_BEAM_EXPECT=0
fi
[ "$BXS_BEAM_COUNT" = "$BK_BEAM_EXPECT" ] \
    || fail "the pulling box draws beam count $BXS_BEAM_COUNT, expected $BK_BEAM_EXPECT"
[ "$BXS_BEAM" = minecraft:zombie ] || fail "the beam names '$BXS_BEAM', expected minecraft:zombie"

# The frame while the pull runs: the beam from the box to the spirit.
BK_SHOT="${SHOT_DIR:-$SCRATCH}/box-beam.png"
mkdir -p "$(dirname "$BK_SHOT")"
ctl screenshot "$BK_SHOT" >/dev/null || fail "the beam screenshot failed"
echo "  shot: $BK_SHOT (the beam from the box at $BK_X,101,$BK_Z to its target)" >&2
ctl key f1 tap >/dev/null 2>&1 || true
ctl wait 4 >/dev/null

# The pull ends with the target gone (captured, or otherwise removed): the beam
# clears with it. The box's saved data and the spirits near it are printed for the
# record - what happened to the target is read from them.
ctl command "data get block $BK_X 101 $BK_Z" >/dev/null
say "evilcraft spirit $BK_X 101 $BK_Z 10"
ctl wait 8 >/dev/null
ctl messages 25 | jq -r '.chat[]' 2>/dev/null | grep -E 'near id|Vengeance Spirit|has the following block data' | tail -8 >&2 || true
for BK_ATTEMPT in $(seq 1 20); do
    [ "$BXS_TARGET" = none ] && break
    ctl wait 10 >/dev/null
    bx_read $BK_X 101 $BK_Z
done
[ "$BXS_TARGET" = none ] || fail "the box still targets a spirit after 200 ticks ($BXS_TARGET)"
[ "$BXS_BEAM" = none ] || fail "a box with no target still names a beam ($BXS_BEAM)"
[ "$BXS_BEAM_COUNT" = 0 ] || fail "a box with no target draws $BXS_BEAM_COUNT beam(s), expected 0"
echo "  after the target left: spirit $BXS_SPIRIT, beam $BXS_BEAM $BXS_BEAM_COUNT" >&2

# The control frame: the same box and the same view, no beam.
ctl look-at "$BK_CX" 101.8 "$BK_CZ" >/dev/null 2>&1 || true
ctl key f1 tap >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
BK_GONE_SHOT="${SHOT_DIR:-$SCRATCH}/box-beam-gone.png"
mkdir -p "$(dirname "$BK_GONE_SHOT")"
ctl screenshot "$BK_GONE_SHOT" >/dev/null || fail "the no-beam screenshot failed"
ctl key f1 tap >/dev/null 2>&1 || true
echo "  shot: $BK_GONE_SHOT (the same box after the capture, no beam)" >&2

# ===========================================================================
# BL (0.2.37): the Box of Eternal Closure's BER render bounding box.
# ===========================================================================
echo "== BL: the Box of Eternal Closure's BER bounds cover its beam (0.2.37) =="
BL_IDLE_BB=$(printf 'bb %.1f 101.0 %.1f %.1f 102.0 %.1f' \
    "$BK_X" "$BK_Z" "$((BK_X + 1))" "$((BK_Z + 1))")
bx_read $BK_X 101 $BK_Z
[ "$BXS_BB" = "$BL_IDLE_BB" ] || fail "an idle box reads bb '$BXS_BB', expected '$BL_IDLE_BB'"

# The same box pulling a frozen zombie nine blocks away: its render bounds reach
# past the block's own unit cube to the beam's eye point.
say "evilcraft spirit spawn minecraft:zombie $((BK_X + 9)) 101 $BK_Z 1200"
ctl wait 1 >/dev/null
bx_read $BK_X 101 $BK_Z
[ "$BXS_BEAM" = minecraft:zombie ] || fail "the bounds box has no beam ($BXS_BEAM)"
[ "$BXS_BEAM_COUNT" = 1 ] || fail "the bounds box draws $BXS_BEAM_COUNT beams, expected 1"
BL_LO=$(awk -v x=$BK_X 'BEGIN { printf "%.1f", x + 5.0 }')
BL_HI=$(awk -v x=$BK_X 'BEGIN { printf "%.1f", x + 10.0 }')
if [ "$SELFTEST" = boxbb ]; then
    echo "  (selftest: must fail) asserting the pulling box keeps its idle unit cube"
    BL_EXPECT=$(awk -v x=$BK_X 'BEGIN { printf "%.1f", x + 1.0 }')
    [ "$BXS_BB_MAX_X" = "$BL_EXPECT" ] \
        || fail "the pulling box's bb max x is $BXS_BB_MAX_X, expected $BL_EXPECT"
else
    awk -v got="$BXS_BB_MAX_X" -v lo="$BL_LO" -v hi="$BL_HI" \
        'BEGIN { if (got < lo || got > hi) exit 1 }' \
        || fail "the pulling box's bb max x $BXS_BB_MAX_X is not within $BL_LO..$BL_HI"
fi
echo "  bounds: $BXS_BB (beam to the target's eye + 0.25 margin)" >&2

BL_SHOT="${SHOT_DIR:-$SCRATCH}/box-bounds.png"
mkdir -p "$(dirname "$BL_SHOT")"
ctl screenshot "$BL_SHOT" >/dev/null || fail "the render bounds screenshot failed"
echo "  shot: $BL_SHOT (the box and its beam inside the widened render bounds)" >&2

# The control: once the target is gone, the bounds shrink back to the unit cube.
ctl command "execute in minecraft:the_end run kill @e[type=evilcraft:vengeance_spirit]" >/dev/null 2>&1 || true
for BL_ATTEMPT in $(seq 1 20); do
    [ "$BXS_TARGET" = none ] && break
    ctl wait 10 >/dev/null
    bx_read $BK_X 101 $BK_Z
done
bx_read $BK_X 101 $BK_Z
[ "$BXS_BB" = "$BL_IDLE_BB" ] || fail "a box with no target reads bb '$BXS_BB', expected '$BL_IDLE_BB'"

echo "PASS: an empty chest reads 0/10,000 mB, an empty tank repairs nothing, 1,000 mB repairs one damage point every two ticks for exactly 5 mB a point, a chipped anvil becomes an anvil for 125 mB, a stack of two chipped anvils becomes two anvils for 250 mB with its custom name kept (125 mB leaves the stack alone) and the same stack in the Colossal Blood Chest does too, a damaged enchanted pickaxe keeps its enchantment through the repair, a legacy stack of two Blood Extractors is split into two single extractors (the first keeping the whole 4,000 mB, the second 0) and a crouching click on a 3,500 mB stain fills only the first (held 5,000, the other still 0), a player kill fills the carried Blood Extractor with a 20 HP zombie's 100..799 mB, a bow kill fills it too while a skeleton's arrow leaves it empty, the extractor in a container slot empties into the tank, the Blood Infuser reads all 26 of its carried recipe files (the Blook's, the two undead-tree ones and the fermented-spider-eye one included) and refuses an unknown id, holds a tier-3 recipe at tier 0 and infuses it once a Promise of Tenacity III tiers the machine, crafts every carried recipe for its own blood cost, empties a filled extractor into its tank, breaks back into itself, a chest holding 6,500 mB is broken into an item that carries that tank (and none of its stacks) and places back with 6,500 mB while an empty chest carries nothing and a 20,000 mB payload is clamped to 10,000, a crouching click with a 4,000 mB extractor draws exactly the 1,000 mB it had room for out of a 3,500 mB blood stain (standing moves nothing, stone moves nothing), a drained stain removes its block, a stone placed onto a stain lands above it (minecraft:replaceable is inert at this pin), a 20 HP zombie that dies of a fall leaves a blood stain holding 20 x 20 = 400 mB which a second fall on the same cell tops up to 800 mB with no second block, the same zombie killed with a sword leaves the cell empty, a hollow 3x3x3 shell of reinforced undead planks around one colossal blood chest reads formed=true with 45 repair slots and repairs a damage-250 pickaxe one point every two ticks for 5 mB (1,000 mB = 200 points until the tank is empty) while a single shell block out reads formed=false and repairs nothing over the same ticks, the open machine still empties a 1,000 mB extractor from its 50-slot menu into its tank and repairs again once the plank is back, a plain Blood Chest repairs the same pickaxe at the same rate, the controller breaks into an item carrying its 4,000 mB with an axe, a dark tank reads 0/16000 mB and a crouching click with a full extractor pours exactly the 2,000 mB room a 14,000 mB tank had (the extractor keeping 3,000, the saved fluids 16,000) while a standing click and a crouching click on stone pour nothing and the same crouching click on a fresh tank pours its 5,000, and a tank broken with 12,000 mB drops itself carrying that blood and places back at 12,000/16000 mB, a fresh purifier reads 0/3000 mB and a standing click puts one cursed diamond pickaxe in its purge slot (the block entity's own saved Items[0] carrying minecraft:vanishing_curse), 140 ticks strip that curse for exactly one bucket (the saved item carries no minecraft:enchantments any more and the tank fell 3000 -> 2000) while the same cursed pickaxe in a working blood chest for the same ticks still carries it and spends nothing, the empty hand takes the purified pickaxe back out, a standing click puts a filled extractor in the purge slot instead of pouring and the same click crouching pours exactly the 1,000 mB room the tank had (the extractor keeping 4,000, the saved fluids 3000), the Blook is crafted from a book through the Blood Infuser for 500 mB in 500 ticks, and a cursed Vengeance Pickaxe keeps its curse and its Purifier tank of blood after 140 ticks while the same curse on a vanilla pickaxe is stripped for one bucket, a comparator beside a full Purifier is powered and reads 15 on the wire in front of it, a tank of 2,000/3,000 mB re-reads as 10 without a nudge (upstream's ceil(15 x amount/capacity), the artefact's answer where the brief guessed 9) and 1,800/3,000 mB reads 9, while a comparator facing vanilla stone reads 0, and the Blood Chest's non-bulk repair adds minecraft:vanishing_curse@1 at forced roll 0 while the same tool, chest, tank and ticks at roll 9,999 stay clean and both repair and spend blood, an undead log given once reads back as exactly one in the parsed inventory, placed on a floor's up face reads evilcraft:undead_log with axis y and against an east face reads axis x while evilcraft:no_such_wood is refused, and all seven jar recipes (planks x4 from the undead-logs tag, wood x3 from four logs, stripped wood x3 from four stripped logs, stairs x4 from six planks, slab x6 from three planks, fence x3 and gate x1 from planks and sticks) craft their declared output and count with the ingredients consumed and an undead log drops itself when broken, and the two undead-tree infusions turn a dead bush into one Undead Sapling for 800 mB in 200 ticks with no promise while Undead Planks stay untouched at tier 0 and make one Reinforced Undead Plank for 1,000 mB in 250 ticks once a tier-3 Promise is inserted, and a Spider Eye stays untouched for 560 ticks at tier 0 but becomes one Fermented Spider Eye for exactly 1,500 mB in 500 ticks at tier 2, and a Ghast Tear stays untouched for 560 ticks at tier 0 but becomes one Corrupted Tear for exactly 10,000 mB in 500 ticks at tier 3, a mossy cobblestone becomes one Bloody Cobblestone for 500 mB in 250 ticks at tier 0 and places back as that block while plain cobblestone stays untouched, and an iron block becomes one Iron Promise Acceptor for exactly 10,000 mB in 500 ticks at tier 0, and the dark-ore feature generates dark ore into stone and deepslate dark ore into deepslate, the generated ore drops 4 to 5 Dark Gems and no crushed gems under a plain pickaxe, Fortune adds Crushed Dark Gems, silk touch drops the ore block itself, and the same break on stone drops cobblestone and no gems, and a Dark Gem becomes one Dark Power Gem for exactly 250 mB in 200 ticks at tier 0 while a stick in the same machine and window is untouched, and the bowl chain crafts an empty Bowl of Promises from three Dark Power Gems and dusts it with two Crushed Dark Gems, the dusted bowl becoming a tier-3 Bowl of Promises for exactly 5,000 mB in 1,000 ticks at tier 3 (the readout at 26/26) and a tier-0 one in a promise-less machine, nine Dark Gems pack into a Dark Block that is placed, mined in survival and unpacked back into nine Dark Gems (nine Dark Power Gems pack into their block too), the infuser reads 26/26 after a Dark Block becomes a Dark Power Gem Block for exactly 2,250 mB in 1,800 ticks at tier 0, which places and reads back, and the dark brick set: 4 stone bricks around a Dark Block craft 4 Dark Bricks, the brick places, mines back into itself and crafts 4 stairs, and a Dark Brick becomes a Dark Blood Brick for exactly 1,000 mB in 250 ticks at tier 2 (the infuser at 26/26), which places, drops itself and crafts 4 stairs, and the Entangled Chalice: the new crafting serializer crafts a pair with no id, the first placement mints one and stamps the held twin, the copy serializer gives two more chalices that id, two placed chalices of the id read one shared tank of 2,500 mB while a fresh chalice of its own id reads 0, the empty-hand click shows the tank's name, a chalice broken in survival drops an item carrying the id and places back at the shared 2,500 mB, and an extractor click takes exactly those 2,500 mB out of the tank while the twin reads 0, and the chalice's autofill: an unactivated chalice moves nothing, a crouching right-click activates it, and it then fills a carried extractor 100 mB a tick until its 4,000 mB shared tank is empty (an extractor the player does not hold is filled too), while a chalice of another id fills nothing even though the first id's tank holds 1,000 mB, and the chalice item is a fluid container: its 1,000 mB moved into a clicked chalice block's tank (the item's id then 0), the reverse click filled it back, and a third id took the block's blood into its own tank while the first kept its 1,000, and the chalice's BER draws its tank in the bowl: the 2,000 mB frame shows a fluid surface over the 0 mB frame's none and the full tank's surface sits above the half one's from the same fixed view, and the Environmental Accumulator: a fresh one reads idle in clear weather with a comparator reading 15 while a cooling one reads 0, a dropped Weather Container is captured as CLEAR and brings rain, one in rain is captured as RAIN and clears the sky, one in a thunderstorm is captured as LIGHTNING and leaves rain, a dropped stick is never taken, both new items are given and read back, and the accumulator's loot table gives its core, and the Sanguinary Environmental Accumulator: a seven-tank ring runs nothing while the eighth tank starts it, a Weather Container inserted through its six-slot menu accumulates in rain into a RAIN container over 100 ticks for exactly 60,000 mB out of its virtual tank (1,200 x 50, the input consumed), the same container in clear weather makes a CLEAR one, and the machine breaks into itself with a pickaxe, and the Spirit Furnace: its 3x3x3 hollow cube of Dark Blood Bricks forms around one controller reading size 2x2x2 and inner 1x1x1, its ten-slot menu opens, a chicken box cooks in 40 ticks for exactly 1,000 mB into a drop slot, a zombie box in the same cube reads fits=false and spends nothing, the same zombie cooks in a 4x4x4 cube, and one brick out unforms the cube and stops the blood, and the Spirit Reanimator: its eight-slot menu opens, a zombie box with blood but no egg spends nothing over 70 ticks, one egg and 500 ticks make a zombie spawn egg for exactly 2,500 mB and clear the box and the egg, the egg taken out of the output slot spawns a zombie when used, a chicken box makes a chicken egg, and both spirit machines break into themselves in survival with a pickaxe, and the Vengeance Spirit and the Box of Eternal Closure: a frozen spirit six blocks away is pulled in and captured while a frozen one twelve blocks away is not even a target and an unfrozen one six blocks away is never taken, the box item carries the captured spirit and a placed-back box holds it again, and the Spirit Furnace names it and the Spirit Reanimator turns it into the zombie's egg for exactly 2,500 mB, and the Box of Eternal Closure's chest shape faces its placer (east from the west, north from the south) and its BER draws the captured spirit: a filled box reads draw zombie 1 with a zombie model over it while an empty one reads draw none 0, and the Box of Eternal Closure's lid reads 0 on a closed box and 1 after an empty-hand click opens it and releases its spirit, with the closed and open frames read-open, and the Box of Eternal Closure's beam names the spirit it pulls: a frozen zombie nine blocks away reads beam minecraft:zombie 1 with the beam drawn in the frame, an idle box and the same box after the capture read beam none 0, with the beam and no-beam frames read-open, and the Box of Eternal Closure's BER render bounds read its own unit cube when idle and widen out to the target's eye point while pulling, shrinking back once the target leaves, with the bounds frame read-open"
