#!/usr/bin/env python3
"""Paint the port's own replacements for EvilCraft's Mojang-derived textures.

Review of PR #3985 (NikitaMGrimm, 2026-12-26) blocked 0.2.37 because four
older textures under `assets/evilcraft/textures/` were derived from Mojang's
own sprites:

  block/dark_ore.png            block/redstone_ore recoloured (206/256 px)
  block/dark_ore_deepslate.png  block/deepslate_redstone_ore recoloured (201/256)
  item/blook.png                item/book recoloured red
  block/undead_log_stripped.png block/stripped_oak_log recoloured red

A whole-tree scan against the prepared 26.4.1 vanilla atlas also found six
further sprites that reuse a vanilla silhouette or palette mapping:
`item/weather_container.png` (glass_bottle/potion), `item/weather_container_overlay.png`
(potion_overlay), `item/bowl_of_promises_empty.png` and
`item/bowl_of_promises_dusted.png` (bowl), `item/dark_gem_crushed.png`
(redstone/gunpowder dust pile) and `item/environmental_accumulation_core.png`
(ender_eye/ender_pearl).

All ten are replaced here with the port's own pixel art: every grid below is
drawn from scratch with our own palette, silhouette and shading, using only
the Python standard library (zlib + struct).  No pixel, alpha mask or palette
mapping is taken from a vanilla texture.

Usage:
    python3 tools/gen_textures.py            # write the ten textures
    python3 tools/gen_textures.py --check    # verify the tree matches the generator
"""

from __future__ import annotations

import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEXTURES = ROOT / "assets/evilcraft/textures"


def png(width: int, height: int, raw: bytes) -> bytes:
    def chunk(kind: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + kind
            + data
            + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
        )

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def paint(rows: list[str], palette: dict[str, tuple[int, int, int, int]]) -> bytes:
    """A 16x16 RGBA PNG from rows of palette keys (`.` is transparent)."""
    if len(rows) != 16 or any(len(row) != 16 for row in rows):
        bad = [(i, len(row)) for i, row in enumerate(rows) if len(row) != 16]
        raise SystemExit(f"texture rows must be 16x16: {bad}")
    raw = bytearray()
    for row in rows:
        raw.append(0)  # PNG filter type 0
        for key in row:
            if key not in palette:
                raise SystemExit(f"unknown palette key {key!r}")
            raw.extend(palette[key])
    return png(16, 16, bytes(raw))


def rgb(r: int, g: int, b: int) -> tuple[int, int, int, int]:
    return (r, g, b, 255)


CLEAR = (0, 0, 0, 0)

# --- dark ore: our own dark stone with angular crimson flecks -----------------
DARK_ORE = paint(
    [
        "cbabbcbaccbbabcb",
        "bacbbacbbaccbabc",
        "bbcbadbbcabcbacb",
        "abbbchhgbbbcbbba",
        "bcbagihgbbcabcba",
        "cabbghggbcbbbbac",
        "bbcbchgabbcbccba",
        "abcbbbgbbcbbbcba",
        "bcbccbbbbcbaghbc",
        "bbbbacbbbbcgigbb",
        "cbbcbbabcbchgbaa",
        "babbcbbbcbbbgbbd",
        "bbcbabbhgcbbbcba",
        "acbbbcbghgbcbbab",
        "bbcbbbbbhbbcabcd",
        "cbabccbbbbcbabba",
    ],
    {
        "a": rgb(43, 41, 51),
        "b": rgb(53, 50, 64),
        "c": rgb(34, 32, 42),
        "d": rgb(27, 25, 34),
        "g": rgb(104, 24, 44),
        "h": rgb(154, 38, 64),
        "i": rgb(208, 78, 100),
    },
)

# --- deepslate dark ore: our own slate strata with the same flecks ------------
DARK_ORE_DEEPSLATE = paint(
    [
        "dcbbdccbddcbcddc",
        "cddcddcbcddccdcc",
        "bcdccdbbdccdbccd",
        "ccbdbgghbccddcbc",
        "cdcbghihgccbcddc",
        "dccbghggbcbcdccd",
        "ccdcbhgbcdccbdcc",
        "bcdccbbcbcdbghbd",
        "cdccbdcccbghihbc",
        "dcbddccbcdbhggcd",
        "ccbcdcbcdccbgccd",
        "bdcbccbddccbcdcc",
        "cdccbghbcbcdccbd",
        "dccbhgihbccbcdcc",
        "ccdcbghgbcbdcbcd",
        "bcdccbgbccdccbdc",
    ],
    {
        "b": rgb(40, 39, 49),
        "c": rgb(30, 30, 38),
        "d": rgb(22, 21, 28),
        "g": rgb(104, 24, 44),
        "h": rgb(154, 38, 64),
        "i": rgb(208, 78, 100),
    },
)

# --- stripped undead log: our own wavy maroon grain and knot ------------------
UNDEAD_LOG_STRIPPED = paint(
    [
        "bcadbacbdabcadba",
        "cabbdacbbacdbacb",
        "bacdbacabbdacbaa",
        "abdcabbdacbbdaca",
        "bdacbbdacabbdacb",
        "dcabdbacbbdacbab",
        "cabdeacbbacdbacd",
        "abbdfeacbbdacbac",
        "bacdffecabbdacba",
        "cbacdffdbacbbdac",
        "bacbbdfecabdacba",
        "acbdacddecbbdaca",
        "cbbdacabbdcabbad",
        "bdcabbdacbbdacba",
        "cadbbacdbacbbdac",
        "bbdacbbdacbddaca",
    ],
    {
        "a": rgb(74, 20, 24),
        "b": rgb(90, 28, 32),
        "c": rgb(58, 14, 18),
        "d": rgb(44, 10, 13),
        "e": rgb(110, 38, 42),
        "f": rgb(38, 8, 10),
    },
)

# --- blook: our own red book with a bookmark ribbon ---------------------------
BLOOK = paint(
    [
        "................",
        "..SSSSSSSSSS....",
        "..SCCCCCCCCSPP..",
        "..SCHHHHHHCSPP..",
        "..SCCHHHHCCSPP..",
        "..SCCCHHCCCSQQ..",
        "..SCCCCHCCCSQQ..",
        "..SCCCCCCCCSPP..",
        "..SCCCCCCCCSPP..",
        "..SDDDDDDDDSPP..",
        "..SSSSSSSSSSSPP.",
        "..SSSSSSSSSSSPP.",
        "....RR......SPP.",
        "....RR......SSS.",
        "....RR..........",
        "....RR..........",
    ],
    {
        ".": CLEAR,
        "S": rgb(64, 8, 12),
        "C": rgb(154, 24, 34),
        "H": rgb(196, 52, 58),
        "D": rgb(112, 14, 22),
        "P": rgb(232, 214, 170),
        "Q": rgb(200, 176, 132),
        "R": rgb(214, 66, 78),
    },
)

# --- weather container: our own round-bulb flask with a cork ------------------
WEATHER_CONTAINER = paint(
    [
        "................",
        ".......CC.......",
        ".......CC.......",
        "......CDDC......",
        "......OMMO......",
        ".....OWMMWO.....",
        "....OWMIIMWO....",
        "...OWMIIIIMWO...",
        "..OWMIIIIIIMWO..",
        "..OWIIIIIIIIWO..",
        "..OWIIIIIIIIWO..",
        "..OWMIIIIIIMWO..",
        "...OWMIIIIMWO...",
        "....OWMMMMWO....",
        ".....OOOOOO.....",
        "................",
    ],
    {
        ".": CLEAR,
        "O": rgb(80, 104, 120),
        "W": rgb(204, 226, 238),
        "M": rgb(140, 172, 190),
        "I": rgb(104, 138, 162),
        "C": rgb(184, 130, 68),
        "D": rgb(130, 88, 42),
    },
)

# --- weather container overlay: our own cloud glyph inside the flask ----------
WEATHER_CONTAINER_OVERLAY = paint(
    [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "......AA........",
        "....AABBBB......",
        "...AABBBBCC.....",
        "...ABBBCCCC.....",
        "....ABCCC.......",
        "................",
        "................",
        "................",
        "................",
    ],
    {
        ".": CLEAR,
        "A": rgb(250, 250, 246),
        "B": rgb(214, 216, 212),
        "C": rgb(166, 172, 176),
    },
)

# --- Bowl of Promises (empty): our own dark-red ceramic bowl with a foot ------
BOWL_EMPTY_ROWS = [
    "................",
    "................",
    "................",
    "................",
    "................",
    "....RRRRRRRR....",
    "..OORRRRRRRROO..",
    "..OODDDDDDDDOO..",
    "...OOMMMMMMOO...",
    "....OODDDDOO....",
    ".....OODDOO.....",
    "......OOOO......",
    "......OOOO......",
    ".....OOOOOO.....",
    "................",
    "................",
]
BOWL_PALETTE = {
    ".": CLEAR,
    "O": rgb(42, 8, 8),
    "D": rgb(72, 16, 16),
    "M": rgb(102, 26, 26),
    "R": rgb(160, 58, 58),
}
BOWL_EMPTY = paint(BOWL_EMPTY_ROWS, BOWL_PALETTE)

# --- Bowl of Promises (dusted): the same bowl with purple gem dust on top -----
BOWL_DUSTED = paint(
    [
        "................",
        "................",
        "................",
        "......DDD.......",
        "....DDDEDDD.....",
        "...RRDDEEDDRR...",
        "..OORRRRRRRROO..",
        "..OODDDDDDDDOO..",
        "...OOMMMMMMOO...",
        "....OODDDDOO....",
        ".....OODDOO.....",
        "......OOOO......",
        "......OOOO......",
        ".....OOOOOO.....",
        "................",
        "................",
    ],
    {
        **BOWL_PALETTE,
        "D": rgb(84, 42, 132),
        "E": rgb(150, 96, 208),
    },
)

# --- crushed dark gem: our own scattered angular shards (not a dust pile) -----
DARK_GEM_CRUSHED = paint(
    [
        "................",
        "................",
        "................",
        "................",
        "....AA..........",
        "...ABCA...AA....",
        "..ABBCA..ABCA...",
        "..ACBBA..ABDA...",
        "...ACCA...AA....",
        "......AA........",
        ".....ABCA.......",
        "....ABBCA..AA...",
        "...ACBDA..ABCA..",
        "....ACCA..ABBA..",
        ".....AA....AA...",
        "................",
    ],
    {
        ".": CLEAR,
        "A": rgb(52, 12, 80),
        "B": rgb(84, 28, 120),
        "C": rgb(112, 44, 156),
        "D": rgb(150, 80, 196),
        "E": rgb(186, 124, 224),
    },
)

# --- environmental accumulation core: our own hexagonal ember orb -------------
ENV_CORE = paint(
    [
        "................",
        "................",
        "......AAAA......",
        "....AABBCCAA....",
        "...ABBCCDDCCA...",
        "..ABBCDDDDCCCA..",
        "..ABCCDDEEDCCA..",
        ".ABBCDDEEFFDDA..",
        ".ABBCDEFGGFEDCA.",
        ".ABBCDDEEFFDDCA.",
        "..ABCCDDEEDCCA..",
        "..ABBCCDDCCCA...",
        "...AABBCCCCAA...",
        ".....AAAAAA.....",
        "................",
        "................",
    ],
    {
        ".": CLEAR,
        "A": rgb(96, 20, 0),
        "B": rgb(130, 48, 4),
        "C": rgb(166, 92, 18),
        "D": rgb(196, 128, 44),
        "E": rgb(224, 170, 84),
        "F": rgb(250, 214, 140),
        "G": rgb(255, 240, 190),
    },
)

FILES = {
    "block/dark_ore.png": DARK_ORE,
    "block/dark_ore_deepslate.png": DARK_ORE_DEEPSLATE,
    "block/undead_log_stripped.png": UNDEAD_LOG_STRIPPED,
    "item/blook.png": BLOOK,
    "item/weather_container.png": WEATHER_CONTAINER,
    "item/weather_container_overlay.png": WEATHER_CONTAINER_OVERLAY,
    "item/bowl_of_promises_empty.png": BOWL_EMPTY,
    "item/bowl_of_promises_dusted.png": BOWL_DUSTED,
    "item/dark_gem_crushed.png": DARK_GEM_CRUSHED,
    "item/environmental_accumulation_core.png": ENV_CORE,
}


def write_all() -> list[str]:
    written = []
    for name, data in FILES.items():
        path = TEXTURES / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        written.append(name)
    return written


def main() -> int:
    check = "--check" in sys.argv[1:]
    failed = False
    for name, data in FILES.items():
        path = TEXTURES / name
        if check:
            current = path.read_bytes() if path.exists() else b""
            if current != data:
                print(f"differs: {path.relative_to(ROOT)}")
                failed = True
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
            print(f"wrote {path.relative_to(ROOT)} ({len(data)} B)")
    if check:
        if failed:
            return 1
        print(f"{len(FILES)} own textures match the generator")
    return 0


if __name__ == "__main__":
    sys.exit(main())
