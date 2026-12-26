#!/usr/bin/env python3
"""Check carried data for the two 1.21.1 shapes 26.3 silently rejects, and prove a fix in game.

Both defects shipped green packages in this campaign (2026-11-21): `cargo horizon-mod
check`, `fits` and the unit tests pass on them, and the content is dead in game.

* **A recipe ingredient** in the object form ``{"item": "..."}`` / ``{"tag": "..."}``.
  26.3 takes a bare string -- ``"minecraft:iron_ingot"``, ``"#c:ingots/iron"`` -- in a
  shaped recipe's ``key``, a shapeless recipe's ``ingredients`` and every other
  ``ingredient`` slot.  Advanced vanilla recipes also allow a **list of bare
  strings** (``data/minecraft/recipe/torch.json``: ``"X": ["minecraft:coal",
  "minecraft:charcoal"]``), so a list is only wrong when an element is an object.
  The object form is rejected at load with ``recipes: invalid ingredient
  (unresolved tag or malformed input)`` and the recipe crafts nothing.
* **A loot-table condition** written as the 1.21.1 ``"conditions": [ ... ]``
  (on a pool or on an entry), whose predicate is ``{"condition": "minecraft:..."}``.
  26.3's own 1139 block tables use one ``"condition": {"type": "minecraft:..."}``
  per pool/entry (``data/minecraft/loot_table/blocks/crafting_table.json``), no
  ``bonus_rolls``, and an integral ``rolls`` spelled ``1``.  With the array form
  the block dropped **nothing**; the other two fields are the same 1.21.1 carry
  (createaddition's fixed copy flags them, so this one does too).
* **A `requires_tool: true` block with no `minecraft:mineable/*` membership.**
  Found in game by createaddition (2026-11-21): no tool is then "correct for
  drops", and a real break leaves nothing on the ground even after the loot pool
  is fixed.  The check flags the missing pickaxe tag (the campaign's blocks are
  pickaxe blocks; any other `minecraft:mineable/<tool>` membership is accepted).

    python3 ports/tools/check_261_dialect.py <package.hmod|data dir> [more...]
    python3 ports/tools/check_261_dialect.py --selftest
    python3 ports/tools/check_261_dialect.py prove --sock S --ctl C --spec S.json

``check`` exits 0 when every carried recipe and loot table is in the 26.3 dialect,
1 on the first offender (printed with the value it found), 64 on bad usage.
``prove`` crafts one recipe in a real crafting table and breaks one loot-table
block, asserting the declared id/count, consumed ingredients and the drop; it
exits 1 on the first mismatch.  The in-game half needs the open game's control
socket and a crafting table menu (``ctl screen`` slots 100-108 and 200).

Why the static half exists: a checker that never fails is not evidence.  Run it
on the pre-fix package first and keep that output.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path
from typing import Any, Iterable

RECIPE_DIRS = ("/recipe/", "/recipes/")
LOOT_DIRS = ("/loot_table/", "/loot_tables/")
# Every recipe field that holds an ingredient in 26.3 (shaped, shapeless,
# cooking, stonecutting, smithing, custom).
INGREDIENT_FIELDS = ("key", "ingredients", "ingredient", "template", "base", "addition")


# --------------------------------------------------------------------------- static


def _leaf_offenders(value: Any) -> list[str]:
    """Every leaf of one ingredient slot that is not a bare item id / #tag."""
    if isinstance(value, str):
        return []
    if isinstance(value, list):  # 26.3 allows a list of alternatives of bare strings
        found: list[str] = []
        for inner in value:
            found.extend(_leaf_offenders(inner))
        return found
    return [json.dumps(value)]


def recipe_offenders(recipe: dict) -> list[str]:
    """The ingredients of one recipe that are not bare item ids / #tags."""
    bad: list[str] = []
    for field in INGREDIENT_FIELDS:
        if field not in recipe:
            continue
        value = recipe[field]
        if field == "key" and isinstance(value, dict):
            # `key` maps a pattern character to one ingredient slot.
            for inner in value.values():
                bad.extend(_leaf_offenders(inner))
        else:
            bad.extend(_leaf_offenders(value))
    return bad


def loot_condition_offenders(node: Any, path: str = "") -> list[str]:
    """Every 1.21.1 condition shape in one loot-table subtree."""
    bad: list[str] = []
    if isinstance(node, dict):
        for key, value in node.items():
            here = f"{path}.{key}" if path else key
            if key == "conditions":
                bad.append(f"{here} is the 1.21.1 list form ({json.dumps(value)[:120]}); "
                           f'26.3 uses one "condition": {{"type": ...}}')
            elif key == "condition" and isinstance(value, str):
                bad.append(f'{here} is the 1.21.1 predicate form ("condition": "{value}"); '
                           f'26.3 wants "type": "{value}"')
            else:
                bad.extend(loot_condition_offenders(value, here))
    elif isinstance(node, list):
        for index, inner in enumerate(node):
            bad.extend(loot_condition_offenders(inner, f"{path}[{index}]"))
    return bad


def loot_pool_offenders(table: dict) -> list[str]:
    """The pool fields 26.3 does not have, or spells differently, in one table."""
    bad: list[str] = []
    for index, pool in enumerate(table.get("pools", [])):
        if not isinstance(pool, dict):
            continue
        if "bonus_rolls" in pool:
            bad.append(f"pools[{index}] has \"bonus_rolls\": {json.dumps(pool['bonus_rolls'])}; "
                       "26.3 has no such field (measured: 0 of its 1139 block tables)")
        rolls = pool.get("rolls")
        if isinstance(rolls, float) and rolls.is_integer():
            bad.append(f"pools[{index}] spells \"rolls\": {rolls}; 26.3 writes an integral "
                       f"roll as {int(rolls)}")
    return bad


def harvest_offenders(block_files: dict[str, dict], tag_values: dict[str, list[str]]) -> list[str]:
    """Blocks that require a tool but no `minecraft:mineable/*` tag lists them.

    Found in game by createaddition (2026-11-21): `requires_tool: true` with no
    `minecraft:mineable/pickaxe` membership means no tool is ever "correct for
    drops", so a real break leaves nothing on the ground even once the loot pool
    is in the 26.3 shape.
    """
    bad: list[str] = []
    for block, data in sorted(block_files.items()):
        properties = data.get("properties", {}) if isinstance(data, dict) else {}
        if properties.get("requires_tool") is True and not tag_values.get(block):
            bad.append(f"{block}: requires_tool is true but no minecraft:mineable/* tag lists it "
                       f"(no tool is correct for drops, so the block breaks empty)")
    return bad


def files_in(target: str) -> list[tuple[str, str]]:
    """(label, text) for every recipe and loot table in a package or a data tree."""
    found: list[tuple[str, str]] = []
    path = Path(target)
    if path.is_dir():
        for file in sorted(path.rglob("*.json")):
            text = str(file)
            if any(d in text for d in RECIPE_DIRS + LOOT_DIRS):
                found.append((text, file.read_text()))
        return found
    with zipfile.ZipFile(target) as archive:
        for entry in sorted(archive.namelist()):
            if not entry.endswith(".json"):
                continue
            if not any(d in entry for d in RECIPE_DIRS + LOOT_DIRS):
                continue
            found.append((f"{path.name}:{entry}", archive.read(entry).decode()))
    return found


def read_json_entries(target: str, predicate) -> list[tuple[str, dict]]:
    """(label, parsed JSON) for every entry of a package/data tree that matches."""
    found: list[tuple[str, dict]] = []

    def add(label: str, text: str) -> None:
        try:
            found.append((label, json.loads(text)))
        except json.JSONDecodeError:
            pass

    path = Path(target)
    if path.is_dir():
        for file in sorted(path.rglob("*.json")):
            label = str(file).replace("\\", "/")
            if predicate(label):
                add(label, file.read_text())
        return found
    with zipfile.ZipFile(target) as archive:
        for entry in sorted(archive.namelist()):
            if predicate(entry):
                add(f"{path.name}:{entry}", archive.read(entry).decode())
    return found


def harvest_survey(targets: Iterable[str]) -> list[str]:
    """`requires_tool` blocks whose id no `minecraft:mineable/*` tag lists."""
    blocks: dict[str, dict] = {}
    tags: dict[str, list[str]] = {}
    for target in targets:
        for label, data in read_json_entries(
                target, lambda p: "/horizon/block/" in p and p.endswith(".json")):
            marker = "/horizon/block/"
            tail = label.split(marker, 1)[1]
            namespace = label.split("data/", 1)[-1].split("/", 1)[0]
            blocks[f"{namespace}:{tail[:-5]}"] = data
        for _label, data in read_json_entries(
                target, lambda p: "/tags/block/mineable/" in p and p.endswith(".json")):
            for value in data.get("values", []) if isinstance(data, dict) else []:
                if isinstance(value, str) and not value.startswith("#"):
                    tags.setdefault(value, []).append("mineable")
                elif isinstance(value, dict) and isinstance(value.get("id"), str):
                    tags.setdefault(value["id"], []).append("mineable")
    return harvest_offenders(blocks, tags)


def check(targets: Iterable[str]) -> int:
    bad: list[str] = []
    checked = 0
    for target in targets:
        try:
            entries = files_in(target)
        except (OSError, zipfile.BadZipFile) as error:
            print(f"cannot read {target}: {error}", file=sys.stderr)
            return 2
        for name, text in entries:
            try:
                parsed = json.loads(text)
            except json.JSONDecodeError as error:
                bad.append(f"{name}: not JSON ({error})")
                continue
            checked += 1
            if any(d in name for d in LOOT_DIRS):
                wrong = loot_condition_offenders(parsed) + loot_pool_offenders(parsed)
                if wrong:
                    bad.extend(f"{name}: {line}" for line in wrong)
                else:
                    print(f"  ok   {name}: 26.3 loot pool (singular condition, no bonus_rolls, "
                          "integral rolls)")
            else:
                wrong = recipe_offenders(parsed)
                if wrong:
                    bad.append(f"{name}: {parsed.get('type', '?')} ingredient(s) in the "
                               f"1.21.1 object form: " + ", ".join(wrong))
                else:
                    print(f"  ok   {name}: {str(parsed.get('type', '?')).split(':')[-1]}, "
                          "bare item/tag strings")
    bad.extend(harvest_survey(targets))
    if bad:
        for line in bad:
            print(f"  FAIL {line}", file=sys.stderr)
        print(f"data shape: {len(bad)} offender(s) in {checked} recipe/loot file(s)", file=sys.stderr)
        return 1
    print(f"data shape: {checked} recipe/loot file(s), every one in the 26.3 dialect "
          "(and every requires_tool block has a mineable tag)")
    return 0


# --------------------------------------------------------------------------- in game

GRID = {"tl": 100, "tm": 101, "tr": 102, "ml": 103, "mm": 104, "mr": 105,
        "bl": 106, "bm": 107, "br": 108}
RESULT = 200
SLOT_ORDER = list(GRID.values())


class Ctl:
    def __init__(self, sock: str, ctl: str) -> None:
        self.sock = sock
        self.ctl = ctl

    def run(self, *args: str) -> Any:
        out = subprocess.run([self.ctl, "--socket", self.sock, *args],
                             text=True, capture_output=True)
        if out.returncode != 0:
            raise SystemExit(f"ctl {' '.join(args)} exited {out.returncode}: "
                             f"{out.stdout}{out.stderr}")
        try:
            return json.loads(out.stdout)
        except json.JSONDecodeError as error:
            raise SystemExit(f"ctl {' '.join(args)}: not JSON ({error}): {out.stdout}{out.stderr}")

    def wait(self, ticks: int = 4) -> None:
        self.run("wait", str(ticks))

    def slots(self) -> list[dict]:
        screen = self.run("screen")
        if "slots" not in screen:
            raise SystemExit(f"no menu is open: {screen}")
        return screen["slots"]

    def inventory(self) -> dict:
        return self.run("inventory").get("counts", {})


def proof_recipe(ctl: Ctl, spec: dict, root: Path, at: tuple[int, int, int],
                 selftest: bool = False) -> int:
    x, y, z = at
    recipe = json.loads((root / spec["file"]).read_text())
    # `as` lets a mod-serialized shaped recipe be driven as the crafting table
    # recipe it is (evilcraft 0.2.24's chalice serializers have the jar's pattern
    # and key under their own type, and no result: the spec's `expect` names it).
    kind = spec.get("as") or recipe.get("type", "")
    result = recipe.get("result", {})
    want_id = spec.get("expect", {}).get("id", result.get("id"))
    want_count = spec.get("expect", {}).get("count", result.get("count", 1))
    if selftest:
        want_count += 1  # impossible: the craft must fail, or the check cannot fail
    consume = spec.get("consume")
    items: dict[str, str] = spec.get("items", {})
    tag_items: dict[str, str] = spec.get("tag_items", {})
    # `keep` proves a recipe on what the player already carries instead of a fresh
    # stack the prover gives: the round trip a mined block takes (0.2.22's
    # dark_block -> 9 dark_gem). The table is still replaced, so no grid leaks in.
    keep = bool(spec.get("keep"))

    def ingredient(key: str) -> str:
        """The concrete item a recipe key/tag resolves to for this proof."""
        value = recipe["key"][key]
        if key in items:
            return items[key]
        if isinstance(value, str):
            if value.startswith("#"):
                if value in tag_items:
                    return tag_items[value]
                raise SystemExit(f"recipe key {key!r} is tag {value}: add it to the spec's tag_items")
            return value
        if isinstance(value, dict) and "tag" in value:
            tag = "#" + value["tag"]
            if tag in tag_items:
                return tag_items[tag]
            raise SystemExit(f"recipe key {key!r} is tag {tag}: add it to the spec's tag_items")
        raise SystemExit(f"recipe key {key!r} is not a bare ingredient: {value!r}")

    def clear() -> None:
        try:
            ctl.run("close")
        except SystemExit:
            pass
        ctl.wait(2)
        ctl.run("command", "clear @s")
        ctl.wait(3)

    def setup(ingredients: list[tuple[str, int]]) -> None:
        # The reference sequence: close, replace the table (a fresh block entity,
        # so a stale grid cannot leak in), give the ingredients, then re-open.
        # With `keep` the player's own inventory is left as it is.
        if keep:
            try:
                ctl.run("close")
            except SystemExit:
                pass
        else:
            clear()
        ctl.run("setblock", str(x), str(y), str(z), "minecraft:air")
        ctl.run("setblock", str(x), str(y), str(z), "minecraft:crafting_table")
        ctl.wait(2)
        # The server's own tp, for every proof: on 26.4.1 a client-side tp can be
        # snapped back ("moved wrongly!"), leaving the player away from the table.
        ctl.run("command", f"tp @s {x - 1.5} {y} {z + 0.5}")
        ctl.wait(4)
        ctl.run("command", "gamemode creative @s")
        if not keep:
            ctl.run("command", "clear @s")
            for item, count in ingredients:
                ctl.run("give", item, str(count))
        ctl.wait(4)
        try:
            ctl.run("look-at-block", str(x), str(y), str(z))
        except SystemExit:
            pass

    def open_table() -> bool:
        """Open the table; a busy server can swallow the click's open packet (measured on
        26.4.1: runs 51652695935 and 51694977238 reached the table with the screen still
        `playing`), so retry the click a bounded three times while it stays `playing`."""
        for _attempt in range(3):
            try:
                opened = ctl.run("interact", str(x), str(y), str(z))
            except SystemExit:
                # The previous click's open arrived between the screen read and this
                # click: the menu is open now, which is what the proof wants.
                screen = ctl.run("screen")
                if "slots" in screen:
                    return True
                raise
            ctl.wait(5)
            screen = ctl.run("screen")
            if "slots" in screen:
                return True
            state = ctl.run("state")
            if state.get("screen", "playing") != "playing":
                print(f"  prover: interact {json.dumps(opened)} opened {screen.get('screen')}",
                      file=sys.stderr)
                break
            ctl.wait(4)
        return False

    def diagnose(item: str) -> None:
        """What the open screen, the inventory and the table say when an ingredient is not shown."""
        screen = ctl.run("screen")
        shown = [s for s in screen.get("slots", []) if s.get("item")]
        counts = ctl.run("inventory").get("counts", {})
        block = ctl.run("block", str(x), str(y), str(z))
        state = ctl.run("state")
        print(
            f"  prover: no {item} in the open screen: inventory {json.dumps(counts)}; "
            f"screen {screen.get('screen')} lists {len(screen.get('slots', []))} slots, "
            f"non-empty {json.dumps(shown[:10])}; block {json.dumps(block.get('block'))}; "
            f"player {json.dumps(state.get('position'))} in {state.get('dimension')}",
            file=sys.stderr,
        )

    def find(item: str) -> int | None:
        # The open screen's slots can lag the /give by a tick or two on a slow
        # runner: poll briefly before giving up on this open.
        for _ in range(15):
            for slot in ctl.slots():
                if slot.get("item") == item:
                    return slot["slot"]
            ctl.wait(2)
        return None

    def place(item: str, targets: list[int]) -> bool:
        slot = find(item)
        if slot is None:
            diagnose(item)
            return False
        for target in targets:
            ctl.run("click-slot", str(slot))
            ctl.wait(1)
            ctl.run("click-slot", str(target), "right")
            ctl.wait(1)
            ctl.run("click-slot", str(slot))
            ctl.wait(1)
        return True

    def result_slot() -> dict | None:
        stack = [s for s in ctl.slots() if s["slot"] == RESULT]
        return stack[0] if stack and stack[0].get("item") else None

    # Ingredients and where they go.
    if kind == "minecraft:crafting_shaped":
        pattern = recipe.get("pattern", [])
        placements: dict[str, list[int]] = {}
        for row, line in enumerate(pattern):
            for col, char in enumerate(line):
                if char == " ":
                    continue
                placements.setdefault(char, []).append(SLOT_ORDER[row * 3 + col])
        gives = [(ingredient(key), len(slots)) for key, slots in placements.items()]
        resolve = ingredient
    elif kind == "minecraft:crafting_shapeless":
        values = recipe.get("ingredients", [])
        placements = {}
        for index, value in enumerate(values):
            if isinstance(value, list):
                item = items.get(str(index)) or value[0].lstrip("#")
            elif isinstance(value, str):
                item = items.get(str(index)) or value.lstrip("#")
            else:
                raise SystemExit(f"shapeless ingredient {index} is not a bare string: {value!r}")
            placements.setdefault(item, []).append(SLOT_ORDER[index])
        gives = [(item, len(slots)) for item, slots in placements.items()]
        resolve = lambda item: item
    else:
        raise SystemExit(f"recipe type {kind!r} is not a crafting-table recipe")

    # The open can miss the given ingredient in the screen under a busy 26.4.1 server
    # (runs 51624226152, 51689596802, 51694977238: the table screen opens with the
    # inventory not yet synced). Close, replace the table and re-give for up to four
    # tries; the craft itself still has to pass every assertion below.
    placed = False
    for round in range(4):
        setup(gives)
        if not open_table():
            print(f"  prover: the crafting table did not open (attempt {round + 1})",
                  file=sys.stderr)
            continue
        if all(place(resolve(key), targets) for key, targets in placements.items()):
            placed = True
            break
    if not placed:
        raise SystemExit("missing ingredient: the open crafting table screen never showed it")
    got = result_slot()
    print(f"  recipe {Path(spec['file']).name}: {kind.split(':')[-1]} -> {json.dumps(got)}")
    if not got or got.get("item") != want_id or got.get("count") != want_count:
        print(f"    grid: {json.dumps([s for s in ctl.slots() if 100 <= s['slot'] <= 108])}",
              file=sys.stderr)
        print(f"  FAIL recipe: expected {want_count} {want_id}, got {got}", file=sys.stderr)
        return 1
    ctl.run("click-slot", str(RESULT), "shift")
    ctl.wait(4)
    made = ctl.inventory().get(want_id, 0)
    grid_empty = all(not s.get("item") for s in ctl.slots() if 100 <= s["slot"] <= 108)
    left = ctl.inventory().get(consume, 0) if consume else 0
    ok = True
    if made < want_count:
        print(f"  FAIL recipe: the crafted stack reached the inventory as {made}", file=sys.stderr)
        ok = False
    if not grid_empty:
        print("  FAIL recipe: the grid still holds ingredients after the craft", file=sys.stderr)
        ok = False
    if consume and left != 0:
        print(f"  FAIL recipe: {consume} was not consumed ({left} left)", file=sys.stderr)
        ok = False
    if ok:
        print(f"    the result reached the inventory ({made} {want_id}), the grid emptied"
              + (f", and {consume} was consumed" if consume else ""))
    if not keep:
        ctl.run("command", "gamemode creative @s")
        ctl.run("command", "clear @s")
    return 0 if ok else 1


def proof_loot(ctl: Ctl, spec: dict, x: int, y: int, z: int,
               selftest: bool = False) -> int:
    block = spec["block"]
    want = "minecraft:bedrock" if selftest else spec.get("expect", block)
    state = spec.get("state", block)
    control = spec.get("control", "minecraft:crafting_table")
    tool = spec.get("tool", "minecraft:iron_pickaxe")
    try:
        ctl.run("close")
    except SystemExit:
        pass
    ctl.wait(2)
    ctl.run("command", "gamemode creative @s")
    ctl.run("command", "clear @s")
    ctl.run("setblock", str(x), str(y), str(z), control)
    ctl.run("setblock", str(x + 2), str(y), str(z), state)
    ctl.wait(3)
    ctl.run("command", "gamemode survival @s")
    ctl.run("give", tool, "1")
    ctl.wait(4)
    ctl.run("select", tool)
    ctl.wait(2)

    def break_at(bx: int, label: str) -> dict:
        ctl.run("command", f"tp @s {bx + 0.5} {y} {z + 1.5}")
        ctl.wait(4)
        try:
            ctl.run("look-at-block", str(bx), str(y), str(z))
        except SystemExit:
            pass
        reply = ctl.run("break", str(bx), str(y), str(z))
        print(f"  {label}: {json.dumps(reply)}")
        return reply

    # The harness's own differential: a vanilla block whose loot table ships with
    # the game must drop itself, so a loot report that never works cannot pass.
    reply = break_at(x, "vanilla control")
    got = reply.get("drops", {}).get(control, 0)
    if got < 1:
        print(f"  FAIL loot: the vanilla control dropped {got} of itself: {reply}", file=sys.stderr)
        return 1
    reply = break_at(x + 2, block)
    got = reply.get("drops", {}).get(want, 0)
    if got < 1:
        print(f"  FAIL loot: {block} dropped {got} of {want}: {reply}", file=sys.stderr)
        return 1
    left = ctl.run("block", str(x + 2), str(y), str(z)).get("block")
    if left != "minecraft:air":
        print(f"  FAIL loot: the broken {block} is still {left}", file=sys.stderr)
        return 1
    print(f"    the vanilla control dropped one, {block} dropped {got} {want}, and the cell is air")
    ctl.run("command", "gamemode creative @s")
    ctl.run("command", "clear @s")
    return 0


def prove(args: argparse.Namespace) -> int:
    spec_path = Path(args.spec)
    spec = json.loads(spec_path.read_text())
    root = spec_path.resolve().parent.parent  # ports/<mod>/tools/<spec>
    ctl = Ctl(args.sock, args.ctl)
    x, y, z = args.table
    status = 0
    print("== the converted recipe crafts as declared ==")
    if "recipe" in spec:
        # proof_recipe replaces the table, gives the ingredients and opens it.
        status |= proof_recipe(ctl, spec["recipe"], root, (x, y, z), args.selftest)
    else:
        print("  n/a: this port carries no crafting recipe (its content registers no recipe file)")
    print("== the converted loot table drops the block ==")
    if "loot" in spec:
        status |= proof_loot(ctl, spec["loot"], x + 6, y, z, args.selftest)
    else:
        print("  n/a: this port's loot tables were already in the 26.3 form")
    return 1 if status else 0


# --------------------------------------------------------------------------- selftest


SELFTEST_GOOD_RECIPE = {
    "type": "minecraft:crafting_shaped",
    "key": {"#": "#minecraft:planks", "X": ["minecraft:coal", "minecraft:charcoal"]},
    "pattern": ["#X#"],
    "result": {"id": "minecraft:torch"},
}
SELFTEST_BAD_RECIPE = {
    "type": "minecraft:crafting_shapeless",
    "ingredients": [{"item": "minecraft:paper"}, {"tag": "c:ingots/iron"}],
    "result": {"id": "minecraft:paper"},
}
SELFTEST_GOOD_LOOT = {"pools": [{"condition": {"type": "minecraft:survives_explosion"},
                                 "entries": [], "rolls": 1}]}
SELFTEST_BAD_LOOT = {"pools": [{"conditions": [{"condition": "minecraft:survives_explosion"}],
                                "condition": {"condition": "minecraft:survives_explosion"},
                                "bonus_rolls": 0.0, "rolls": 1.0, "entries": []}]}
SELFTEST_GOOD_BLOCK = {"properties": {"requires_tool": True}}
SELFTEST_TAG = {"values": ["x:block"]}


def selftest() -> int:
    """The checker must accept 26.3's real forms and reject every proved defect shape."""
    failures = 0

    def expect(condition: bool, message: str) -> None:
        nonlocal failures
        if not condition:
            print(f"FAIL selftest: {message}", file=sys.stderr)
            failures += 1

    expect(not recipe_offenders(SELFTEST_GOOD_RECIPE),
           "a 26.3 recipe (a bare list of ids) was rejected")
    expect(bool(recipe_offenders(SELFTEST_BAD_RECIPE)),
           "the object-form ingredients were accepted")
    expect(not loot_condition_offenders(SELFTEST_GOOD_LOOT) + loot_pool_offenders(SELFTEST_GOOD_LOOT),
           "the 26.3 loot pool was rejected")
    expect(bool(loot_condition_offenders(SELFTEST_BAD_LOOT)),
           "the conditions array / inner condition spelling was accepted")
    expect(bool(loot_pool_offenders(SELFTEST_BAD_LOOT)),
           "bonus_rolls and a float rolls were accepted")
    expect(not harvest_offenders({"x:block": SELFTEST_GOOD_BLOCK}, {"x:block": ["pickaxe"]}),
           "a requires_tool block in a mineable tag was rejected")
    expect(bool(harvest_offenders({"x:block": SELFTEST_GOOD_BLOCK}, {})),
           "a requires_tool block with no mineable tag was accepted")
    with tempfile.TemporaryDirectory() as tmp:
        good = Path(tmp) / "good.hmod"
        bad = Path(tmp) / "bad.hmod"
        for path, recipe, loot, block, tag in (
                (good, SELFTEST_GOOD_RECIPE, SELFTEST_GOOD_LOOT,
                 SELFTEST_GOOD_BLOCK, SELFTEST_TAG),
                (bad, SELFTEST_BAD_RECIPE, SELFTEST_BAD_LOOT, SELFTEST_GOOD_BLOCK, None)):
            with zipfile.ZipFile(path, "w") as archive:
                archive.writestr("data/x/recipe/r.json", json.dumps(recipe))
                archive.writestr("data/x/loot_table/blocks/b.json", json.dumps(loot))
                archive.writestr("data/x/horizon/block/block.json", json.dumps(block))
                if tag is not None:
                    archive.writestr("data/minecraft/tags/block/mineable/pickaxe.json",
                                     json.dumps(tag))
        import contextlib
        import io
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            green = check([str(good)])
            red = check([str(bad)])
        expect(green == 0, "the clean package did not pass")
        expect(red == 1, "the package carrying the proved defect shapes did not fail")
    print(f"selftest: {'ok' if not failures else f'{failures} failure(s)'}")
    return 0 if not failures else 1


# --------------------------------------------------------------------------- cli


def main(argv: list[str]) -> int:
    if argv and argv[0] == "prove":
        parser = argparse.ArgumentParser(prog="check_261_dialect.py prove")
        parser.add_argument("--sock", required=True)
        parser.add_argument("--ctl", required=True)
        parser.add_argument("--spec", required=True)
        parser.add_argument("--table", nargs=3, type=int, required=True,
                            metavar=("X", "Y", "Z"))
        parser.add_argument("--selftest", action="store_true",
                            help="invert the assertion; the proof MUST exit 1")
        args = parser.parse_args(argv[1:])
        return prove(args)
    if argv and argv[0] == "--selftest":
        return selftest()
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("targets", nargs="+", help="a .hmod or a data tree")
    args = parser.parse_args(argv)
    return check(args.targets)


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
