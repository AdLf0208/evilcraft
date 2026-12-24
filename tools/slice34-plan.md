# Slice 34 plan - the Box of Eternal Closure's lid animation and inner end-portal face

Goal: close slice 33's coverage row `upstream's lid animation, inner end-portal face and
target beam | not carried | deviation 3` for the lid and the portal face (the beam stays a
recorded gap). Upstream: `BlockEntityBoxOfEternalClosure` (`lidAngle`,
`START_LID_ANGLE = 65`, `LID_STEP = 11.5`, `State` OPEN/OPENING/CLOSING/CLOSED) and
`RenderBlockEntityBoxOfEternalClosure` (lid turned by `-angle` about Z at pivot
`(0.75, 0.375, 0)`; the end-portal cube drawn while `angle > 0`, read at tag
`1.21.1-1.2.100`, commit `aa81220`).

## Deliverables

1. **Runtime rules** (`runtime.rs`): `BoxLid` enum, `BOX_LID_OPEN_ANGLE`,
   `BOX_LID_STEP`, `box_lid_initial`, `box_lid_state`, `box_lid_tick`,
   `box_lid_opens_on_click`, `box_lid_fraction`, `box_lid_text`, `box_lid_rotation`.
   Unit tests first (red hosted run), then the bodies.
2. **Block entity state** (`eternal_box.rs`): saved `lidAngle` (float bits) and
   `lidOpen` (int) in the box's compound; the tick steps the lid, syncs the client
   while it moves, and releases the captured spirit when the lid finishes opening
   (upstream `onBoxOpened` -> `releaseSpirit`); the empty-hand click
   (`BlockPart::use_without_item`) opens a closed box; `block_entity_update_tag`
   carries the effective lid; `/evilcraft box <pos>` ends `lid <fraction>`.
3. **BER** (`eternal_box.rs`): the lid elements (jar `box_lid.json`: top `[0,6,4]`-
   `[16,7,12]`, button `[7,5,12]`-`[9,7,13]`, their UVs) drawn as cubes under the
   facing rotation and the lid pivot; the end-portal quad at y=12 texels drawn while
   the lid is off its closed angle.
4. **Assets**: the block model keeps only the jar's `box.json` elements (the lid now
   animates from the BER); the item model carries the full closed chest (box + lid).
5. **Harness** (phase BJ): a filled box reads `lid 0`, an empty-hand click opens it,
   the eased window ends at `lid 1`, the spirit is released; two screenshots
   (closed/open pair); `SELFTEST=boxlid` inverts the expected angle (must fail).
6. Version 0.2.34, README/CONTENT/RECEIPT/notes.

## TDD order

1. Red: runtime API + tests with stub bodies (`box_lid_tick` -> its input,
   `box_lid_fraction` -> 0.0, `box_lid_state` -> Closed, `box_lid_rotation` -> 0.0,
   `box_lid_opens_on_click` -> false, `box_lid_text` -> "0"); hosted run must show
   exactly the new tests failing.
2. Green: bodies, glue, assets, harness; hosted run green (ladder + package x2/
   check/fits + e2e PASS + inverted `SELFTEST=1` EXIT:1).
3. Family inversion: a dispatch with `-f selftest_name=boxlid`, accepted
   (`(selftest: must fail)` + EXIT:1).

## Facts pinned from the artefact

- `lidAngle` is saved; `read()` re-derives state from the spirit and snaps the angle
  (`initializeState` + `initializeLidAngle`): filled -> closed at 0, empty -> open at 65.
- Opening takes six ticks (65 / 11.5 = 5.65); a settled lid does not move.
- The click opens only a closed box (`useWithoutItem` -> `isClosed()` -> `open()`).
- The renderer turns the lid about Z by `-angle` at pivot `(0.75, 0.375, 0)` and draws
  the portal face only while `angle > 0`.

## Deviations to record

- The BER pose turns with the blockstate's own y (east 0, south 90, west 180,
  north 270) so the lid lines up with the box model; upstream's BER uses its own
  mapping.
- No partial-tick interpolation: the lid draws at the last synced tick angle.
- The portal face is a textured quad (the jar's end-portal cube is drawn by a
  portal shader); the contained spirit's display (slice 33's) stays drawn.
- The spirit released on opening is the port's template mob with its default
  remaining life, not upstream's random 250..1000.
