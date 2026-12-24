# Slice 33 plan - the Box of Eternal Closure's chest shape, facing and BER spirit display

Goal: close slice 32's coverage row `the box's chest shape, facing and BER display | not
carried | deviation 3` (and slice 30's `the box's block form and its spirit display | not
carried`).

## Deliverables

1. **Chest shape + facing (content).**
   - `data/evilcraft/horizon/block/box_of_eternal_closure.json`: declare `facing`
     (north/south/east/west, default north) on the smithing-table template, with the
     jar's `SHAPE_EW`/`SHAPE_NS` as `shapes` + `collision_shapes`.
   - `assets/evilcraft/blockstates/box_of_eternal_closure.json`: the jar's four facing
     variants with their y rotations.
   - `assets/evilcraft/models/block/box_of_eternal_closure.json`: the jar's `box.json` +
     `box_lid.json` elements (data carried, merged into one model).
   - `assets/evilcraft/models/item/box_of_eternal_closure.json`: upstream's parent of the
     block model.
2. **Facing on placement (code).** `Box::state_for_placement` sets `facing` from the
   placer's yaw, through the pure `runtime::horizontal_facing(yaw)` (vanilla
   `Direction.fromYRot`).
3. **BER spirit display (code).** `Box::block_entity_submit` draws the contained
   spirit's `#main` model above the box (`host.bake_layer` + `draw.model_part`), rotated
   with the block's facing (`runtime::display_rotation`), for the mobs in
   `runtime::box_display`; `block_entity_update_tag` sends the spirit to the client;
   the capture syncs it; `block_entity_render_bounding_box` widens for the display.
4. **Readout.** `/evilcraft box <pos>` ends `draw <id> <count>` (brief form: a filled
   box `draw zombie 1`, an empty one `draw none 0`), from `runtime::box_display`.
5. **Harness.** Phase BI: a filled box beside an empty one, both read; facing asserted
   from two placements; one screenshot of the pair; `SELFTEST=boxdisplay` inverts the
   filled count (must fail).
6. Version 0.2.33 (`horizon-mod.toml`, `Cargo.toml`), README/CONTENT/RECEIPT/notes.

## TDD order

1. Red: runtime API + tests with stub bodies (`horizontal_facing` -> "north",
   `box_display` -> None, `display_rotation` -> 0.0, `box_draw_count` -> 0); hosted run
   must show exactly the new tests failing.
2. Green: bodies, glue, content, harness; hosted run green (ladder + package x2/check/
   fits + e2e PASS + inverted `SELFTEST=1` EXIT:1).
3. Family inversion: a dispatch with `-f selftest_name=boxdisplay`, accepted
   (`(selftest: must fail)` + EXIT:1).

## Notes

- Upstream's BER draws the box + lid, an inner end-portal face and a beam to the
  *target* spirit; it does not draw the contained mob's model. The brief names the
  contained spirit's display, so the port draws that model and records the deviation.
- The absorb test keeps the unit cube (not the chest collision shape): recorded.
