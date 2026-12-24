#!/usr/bin/env python3
"""Compare the chalice BER frames: the drawn fluid surface rises with the tank.

Three frames of the same chalice from the same view, at 0 / 2,000 / 4,000 mB, taken
with the HUD hidden and an empty hand after `ctl look-at` aimed the crosshair at the
bowl. The empty frame is the base; a pixel counts as changed when a channel differs
by at least THRESHOLD, and a row counts when at least MIN_RUN changed pixels sit in
it (TAA jitter and the animated fluid texture move a few pixels, never a whole row).
Only the window around the aimed bowl is read: a chalice of an earlier phase once
animated in the background of both frames and set both top rows to the same value.

Prints one `key=value` line per frame; exits 0 when both frames drew a surface
and the full tank's top row is above the half tank's, 1 with a FAIL line
otherwise.
"""

from __future__ import annotations

import sys

from PIL import Image, ImageChops

# A channel this far apart is a drawn difference, not dithering.
THRESHOLD = 24
# A row this many changed pixels wide is geometry, not noise.
MIN_RUN = 8
# The window around the aimed bowl, in pixels: the bowl is about 125 px wide at
# the 2.6-block view, centred on the crosshair.
HALF_WIDTH = 150
HALF_HEIGHT = 120


def measured(frame: Image.Image, base: Image.Image) -> tuple[int | None, int]:
    """The topmost counted row and the changed pixel count, in the bowl window."""
    diff = ImageChops.difference(frame.convert("RGB"), base.convert("RGB"))
    width, height = diff.size
    pixels = diff.load()
    left, right = width // 2 - HALF_WIDTH, width // 2 + HALF_WIDTH
    top_edge, bottom_edge = height // 2 - HALF_HEIGHT, height // 2 + HALF_HEIGHT
    total = 0
    top = None
    for y in range(top_edge, bottom_edge):
        run = 0
        for x in range(left, right):
            if max(pixels[x, y]) >= THRESHOLD:
                run += 1
        total += run
        if top is None and run >= MIN_RUN:
            top = y
    return top, total


def main() -> int:
    if len(sys.argv) != 4:
        print("usage: fluid_frames.py empty.png half.png full.png", file=sys.stderr)
        return 2
    base, half, full = (Image.open(path).convert("RGB") for path in sys.argv[1:])
    half_top, half_pixels = measured(half, base)
    full_top, full_pixels = measured(full, base)
    print(f"half_top={-1 if half_top is None else half_top} half_pixels={half_pixels}")
    print(f"full_top={-1 if full_top is None else full_top} full_pixels={full_pixels}")
    if half_top is None or full_top is None:
        where = "half" if half_top is None else "full"
        print(
            f"FAIL: the {where} frame drew no fluid surface over the empty one",
            file=sys.stderr,
        )
        return 1
    if not full_top < half_top:
        print(
            f"FAIL: the full tank's surface row {full_top} is not above the half tank's {half_top}",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
