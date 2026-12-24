# Slice 35 plan — the Box of Eternal Closure's beam to its target spirit (0.2.35)

**Goal:** the box draws a beam from itself to the spirit it is pulling, and
`/evilcraft box <pos>` names it (`beam <id> <1|0>`); `SELFTEST=boxbeam` inverts
the count so the assertion can fail.

**Gap:** slice 34's deviation 4 / coverage row `upstream's beam to the target
spirit | not carried`.

**Upstream (analysis only, `ports/_shared/upstream/evilcraft` @ aa81220):**
`RenderBlockEntityBoxOfEternalClosure.render` draws a crystal beam with the mod's
`textures/entity/beam.png` from the box to `getTargetSpirit()`; the target is the
block entity's saved `targetSpiritId`, synced by its update tag and resolved on
the client by entity id. The beam is drawn only while a target exists.

**Port shape at c666da0:** the renderer (`block_entity_submit`) has no
entity-by-id lookup for a content mob, so the box saves the target's inner id
and its eye point **relative to the block corner** each pull tick, syncs the
block entity, and the renderer draws from those saved fields. The readout reads
the same fields, so it reports the renderer's own state.

## Tasks (TDD, red first)

1. **Red:** runtime rules + unit tests, bodies stubbed:
   - `box_beam(Option<&str>) -> (Option<&str>, u32)` — a named target is one beam, none is none (an empty id is no spirit);
   - `box_beam_text` — `minecraft:zombie 1` / `none 0`;
   - `beam_segments(f64) -> u32` — one crossed-quad segment per `BEAM_SEGMENT` (0.25), rounded up, none at/below `BEAM_MIN_LENGTH`;
   - `beam_basis([f32;3]) -> ([f32;3],[f32;3])` — an orthonormal pair perpendicular to the direction.
   Push and record the hosted red run (the new tests fail, e2e skipped by `needs: ladder`).
2. **Green:** implement the rules; in `src/eternal_box.rs`:
   - the tick saves `beamSpirit` + `beamDX/DY/DZ` (eye point minus block corner) while pulling, clears them on capture/no target, and syncs;
   - `block_entity_update_tag` carries the four fields to the client;
   - the readout prints `beam <id> <n>` before `lid`;
   - `block_entity_submit` draws the beam: twisted crossed quads of `evilcraft:entity/beam` from the chest top to the point, unlit, animated by `animation_time`.
3. **Texture:** carry the jar's `assets/evilcraft/textures/entity/beam.png` (CC BY 4.0, attribution already in `LICENSE-NOTICE.md`).
4. **Harness BK:** idle box `beam none 0`; a frozen zombie 9 blocks away → `beam minecraft:zombie 1` + frame; after capture `beam none 0` + control frame. Header doc and PASS line updated. `SELFTEST=boxbeam` flips the first count assertion.
5. **Version:** 0.2.35 in `horizon-mod.toml` and `Cargo.toml` (product change; 0.2.34 is being published).
6. **Hosted:** green run at c666da0 with package x2 identical, CHECK/FITS EXIT:0, default e2e PASS EXIT:0, inverted `SELFTEST=1` EXIT:1, `SHOT_GATE=PASS`; family inversion `SELFTEST=boxbeam` run. Mirror, read-open frames, verdict + sha256, delete PNGs; notes + report; all strict gates.

## Files

- Modify: `src/runtime.rs`, `src/eternal_box.rs`, `tools/e2e.sh`, `horizon-mod.toml`, `Cargo.toml`, `README.md` (packed wording), `notes.md`.
- Add: `assets/evilcraft/textures/entity/beam.png`, this plan, `var/migration/slice-evilcraft-topup.md` (report).
