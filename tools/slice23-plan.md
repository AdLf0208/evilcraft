# Slice 23 plan (evilcraft 0.2.23): the dark brick set

Goal: carry `evilcraft:dark_brick`, `dark_brick_stairs`, `dark_blood_brick`,
`dark_blood_brick_stairs` with the jar's loot tables and models, the jar's crafting and
stonecutting recipes (converted to the 26.3 dialect) and `base/dark_blood_brick.json`
(tier 2, 1,000 mB, 250 ticks), so the Blood Infuser reads 26/26.

Spec: the brief's slice line; the port's `notes.md` tail `## Next slice` (0.2.22).

## Tasks (TDD, red first)

1. **Runtime rules and tests (red).**
   - `src/runtime.rs`: `DARK_BRICK`, `DARK_BRICK_STAIRS`, `DARK_BLOOD_BRICK`,
     `DARK_BLOOD_BRICK_STAIRS`, `BRICK_STAIRS: &[(brick, stairs)]`, `stairs_for_brick`;
     the four ids in `CARRIED_ITEMS`.
   - Tests: both pairs (and an unknown id -> `None`), the four carried ids,
     `infusion_for(&recipes, DARK_BRICK, 2)` -> `DARK_BLOOD_BRICK x1, 1,000 mB, 250
     ticks, tier 2` and refused at tier 1, and `the_infuser_carries_twenty_six_recipes`.
   - Watch them fail with the rules absent (local iteration; hosted ladder is the
     recorded red proof).
2. **Glue and data (green).**
   - `src/infuser.rs`: `CARRIED` gains `base/dark_blood_brick`.
   - `data/evilcraft/recipe/blood_infuser/base/dark_blood_brick.json` (jar bytes).
   - Four `horizon/block/*.json` declarations (`minecraft:stone` cube; stairs
     `minecraft:stone_stairs`; `dark_blood_brick` declares the jar's `active` boolean,
     default false), the four loot tables (jar bytes), three converted crafting files,
     two converted stonecutting files, the jar's blockstates/models/textures/item models,
     the pickaxe tag and the creative tab rows.
   - `horizon-mod.toml`/`Cargo.toml`: 0.2.23 and a description sentence.
3. **e2e (the in-game assertion).** Phase AY: craft Dark Brick (prover), count 4
   (`SELFTEST=darkbrick` inverts it), place/read back, mine in survival, craft the stairs
   and read the stairs id, infuse a Dark Brick at tier 2 into a Dark Blood Brick for
   exactly 1,000 mB in 250 ticks (`recipes 26/26`), craft the blood brick's stairs, one
   screenshot read-open in the same leg.
4. **Hosted pipeline.** `gh-slice.sh prepare evilcraft`; red ladder dispatch (rules
   reverted, tests kept); restore; full dispatch (ladder + e2e + inverted SELFTEST);
   `mirror`; read the logs; read-open the shot; delete the PNGs.
5. **Package duty.** `cargo horizon-mod build` twice (byte-identical), deploy to
   `ports/evilcraft/evilcraft.hmod`, `check`/`fits`/`verify-sdk-package`.
6. **Record.** notes.md section, README/RECEIPT/CONTENT, the report append, the gates.

## Write ownership
`ports/evilcraft/**`, `ports/_shared/evidence/evilcraft*/**`,
`var/migration/slice-evilcraft-topup.md`, the brief, and the author-repo test branch
through `gh-slice.sh`.

## Verification
`check-slice.py evilcraft --strict`, `check-e2e-logs.py evilcraft --strict`,
`check-skills.py --notes ports/evilcraft --strict`, `--vision` and `--ci` on the report
and the notes, `verify-sdk-package.py evilcraft`.
