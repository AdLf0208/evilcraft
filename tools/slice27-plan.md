# Slice 27 plan (0.2.27) - the chalice's BER fluid render; the fill-ratio light re-gated

Brief: `var/migration/brief-slice-evilcraft-topup.md`. Pin `7ec3f5b` + mixins `e59da909`,
launcher 0.2.110, Rust 1.99.1. Hosted-only: every ladder/e2e leg runs in
`AdLf0208/evilcraft` on `test/github-actions-evilcraft` via `ports/tools/gh-slice.sh`.

## Gate (measured)

- `licence-gate.py evilcraft` -> exit 0 (CC-BY-4.0, status=ported -> dispatchable).
- `dispatch-gate.py evilcraft` -> exit 0 (OURS on main -> Update, never an Add).
- Registry `main` head: `mods/evilcraft.toml` newest `[[versions]]` = **0.2.26**
  (delivered sha `d041c12a...`); `gh pr list --state open --search evilcraft` = `[]`.
  Next unused version: **0.2.27**.
- Delivered package: 344,063 B, sha256 `d041c12a046f...59e0df`; manifest 0.2.26.

## Pin surface (checked first)

- `BlockEntityPart::block_entity_submit` (part:block_entity, stamped): draws with
  `BlockEntityDrawContext` (`cube`, `quad`, `light`, `partial`, ...) under the block's
  pose. This is the render Part the tail asked for - no `blocked(<symbol>)` stop.
- `BlockEntityPart::block_entity_update_tag` + `ModBlockEntityView::set_client_update_fields`
  + `Host::block_entity_sync`: the client copy of the tank mirror (the render's input).
- `BlockPart::light_emission` + `BlockProperties.dynamic_light` + `LevelRef::check_light`
  (part:block, content declaration) exist at this pin - the light half is **not** blocked
  by a missing writer.

## The light half - why it is recorded, not drawn

Upstream `BlockEntangledChalice.getLightEmission` = `(int) min(15, fillRatio * fluidType.getLightLevel())`.
Blood's fluid type is CyclopsCore's `new FluidType(FluidType.Properties.create())` with only
the still/flow textures overridden (`FluidConfig.getDefaultFluidProperties`, read at tag
`1.21.1-1.29.2`), and EvilCraft's `BloodConfig` sets no light level: NeoForge's default is 0,
so the formula is identically 0 for this mod's only fluid. The pin also has no fluid
light-level read (`FluidKey::id` only). A `light_emission` part would therefore always answer
0: the assertion "filled reads the fill-ratio value, empty reads 0" is 0 == 0 and cannot fail
(the parity rule forbids recording it). Recorded as
`blocked(no-observable-light-value)`; no invented brightness, no dead part.

## Tasks

1. **Runtime rule, red first** (`src/runtime.rs`): `chalice_surface(amount, capacity) -> Option<f32>`
   = upstream's `min(0.95, amount/capacity) * 0.1875 + 0.8125` (the BER's and the dynamic
   model's shared formula), `None` at 0. Tests: empty -> None; half (2,000/4,000) -> 0.90625;
   a quarter (1,000) -> 0.859375; full -> 0.990625 (ratio capped at 0.95); over capacity ==
   capacity; a non-positive capacity -> None. Red = stub returns None, exactly these fail.
2. **Glue**: `Chalice::block_entity_submit` draws the surface - a cube from (3,13,3) to
   (13, 16*height, 13), up face only, `evilcraft:block/blood_still` (carried from the jar,
   sha256 recorded) with the full-sprite UV, white tint; nothing when the mirror is empty.
   `Chalice::block_entity_update_tag` sends `tank`/`fluids`/`last`; the tick sends them with
   `set_client_update_fields` + `block_entity_sync` when the mirror moves.
3. **In-game, hosted** (`tools/e2e.sh` phase BC): one chalice at a fixed cell, a fixed
   `ctl camera pose`, three shots at 0 / 2,000 / 4,000 mB through `/evilblood blood`, and
   `tools/fluid_frames.py` (PIL) asserting: the half and full frames differ from the empty
   one (count >= floor), the full surface's topmost changed row is above the half's, and the
   full changed area is larger. `SELFTEST=chalicerender` inverts the row ordering (must FAIL).
   Shots are named with the SELFTEST value so the default leg's frames survive the inverted
   leg's run in the same artifact.
4. **Version + record**: 0.2.27 in `horizon-mod.toml`/`Cargo.toml`, description/README/
   RECEIPT/CONTENT, the notes slice section (pin, gate, TDD red/green ids, ladder, e2e PASS +
   inverted SELFTEST, coverage rows, `Skills:`/`Visual:`/`CI:` lines), and the report
   `var/migration/slice-evilcraft-topup.md`.
5. **Final gates**: `check-slice.py evilcraft --strict`, `check-e2e-logs.py evilcraft --strict`,
   `check-skills.py --notes ports/evilcraft --strict`, `--vision`, `--ci` on report+notes,
   `verify-sdk-package.py evilcraft`.

## Evidence expected

Red hosted run: `unit.log` with exactly the new `chalice_surface` tests failing (EXIT:101),
e2e skipped by `needs: ladder`. Green hosted run: 0 warnings, package x2 identical,
`check`/`fits` EXIT:0, e2e `PASS` + `EXIT:0`, inverted `SELFTEST=1` `EXIT:1`, family
`SELFTEST=chalicerender` `EXIT:1`; mirrored logs + 3 read-opened frames (sha256 recorded,
PNGs deleted).
