# YUNG's Better Mineshafts — port notes

Ported from **YUNG's Better Mineshafts 1.21.1-NeoForge-5.1.1** (mod id `bettermineshafts`) for
Minecraft Java 26.3 on the **SDK `0b14f8acfd97fa2c750e42795249dcc981178ca4`** (horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, package format 6, `api = "0.2"`).

**Class + tier:** `content` / `deep` for this slice
(`ports/_shared/source-map/atm10-sources.csv:66`, mirroring
`horizon/docs/modpacks/atm10-mods.csv`). The approach is the tier's **code** shape from
`docs/modpacks.md`: the carried data is content, and the generation is a Rust structure type.
Slice 1 delivers **one structure that generates in a level** with its own piece geometry.

**Status: `ported-partial`, and proven in a real level.** The jar's own structure type is now
implemented in Rust (`StructureType` + `StructurePiece`), so `bettermineshafts:mineshaft_oak` no
longer resolves to an unsupported type: the type emits an entrance shaft, a main corridor, branch
corridors with their **stairs**, and workstation rooms, with the jar's palette. The launcher leg
(2026-11-20, `launcher@0.2.78` at the SDK pin) builds this package into a game: `/place structure
bettermineshafts:mineshaft_oak` writes the entrance's ladder, the corridor's rails, the doorway's
stone bricks and the walls' oak planks into the world, a stair piece climbs a branch four blocks
with an ascending rail (read back at its own coordinate, and the player is teleported into the
passage), the ice variant writes its own `packed_ice`, the located start's column answers
`execute if biome` for `minecraft:plains` — an entry of the carried tag — and the same Nightly
without the package refuses the id and leaves the column empty. The scope stays partial — the five
unbuilt piece kinds are listed under **Gaps**.

## The old premise was wrong — corrected here

The previous slice recorded `blocked(java-structure-type)` with the reading *"the generator is ten
Java classes and a chain layout; it needs a structure type registered in code"*. The **second half
was right, the first half was misleading**: it suggested the obstruction was "Java code we cannot
run", when the obstruction was only *"no API to register a structure type"* — and that API landed
in SDK `0b14f8a`:

- `StructuresRegistrar::register_structure_type` — `ports/_shared/sdk/0b14f8a/api-source/
  crates/horizon-mod-vocab/src/parts/structures.rs:19` —
  `pub fn register_structure_type<T: crate::StructureType>(&mut self, name: &str, ty: T)`,
  reached from `impl Hooks::register`'s `&mut dyn Registrar`;
- `StructureType`/`StructurePiece`/`GenerationContext`/`PieceContext`/`StructureRandom` —
  `.../crates/horizon-mod-vocab/src/world/structure_type.rs`.

Nothing in the jar *is* Java-only; the geometry is authored in code, so a port **writes** it, which
is what this slice does. The `blocked(...)` record is retired. What remains blocked is narrower and
named under **Gaps** (biome decorations, the terrain-driven surface tunnel, minecarts and block
entities, and the six piece kinds not implemented).

## Licence — LGPL-3.0-only, rank 1 (copyleft, publishable)

Read from the jar, not from the project page:

- `META-INF/neoforge.mods.toml` → `license="LGPLv3"`;
- `LICENSE_YungsBetterMineshafts` (archive root, 7,817 B) → the full LGPL-3.0 text;
- Modrinth project `HjmxVlSr` → `LGPL-3.0-only`; upstream `LICENSE` at `682a598` → the same text;
- the repo has **no separate asset licence**, so there is no asset rider (unlike Twilight Forest).

Copyleft is publishable under the same licence with the complete corresponding source;
**local-only until the maintainer approves publishing** (ARCHITECTURE.md §8 — that approval exists,
so publication is the first-publication route in the changelog below). `LICENSE` (the jar's own
file, byte-identical) and [`LICENSE-NOTICE.md`](LICENSE-NOTICE.md) travel inside the package: the
SDK packer includes a root `LICENSE`/`LICENSE-NOTICE.md` by itself (evidence `package.txt`).

## Provenance

**5.1.1**, `YungsBetterMineshafts-1.21.1-NeoForge-5.1.1.jar`, **493,967 B**, 130 zip entries (95
files); SHA-1 `6a14e1d8201f068ca87ef8333e471c5378955906` — **equal to ATM10's `modrinthHash`**;
SHA-256 `5625930dfb3240820d6e4ecf55fff0c39f70ce782fad117a4d418251184c7be0`. Kept at
`ports/_shared/licence-cache/`. `precheck-mod.py bettermineshafts` → exit 0, licence
`LGPL-3.0-only`, rank 1.

## The jar, counted (the brief's "20 structure JSONs" is wrong; the artefact wins)

| Kind | Count |
|---|---:|
| `data/bettermineshafts/worldgen/structure/*.json` | **13** |
| `worldgen/structure_set/*.json` | 1 |
| `tags/worldgen/biome/has_structure/*.json` | 13 |
| `data/*/tags/worldgen/structure/*.json` | 3 (this mod, `minecraft:mineshaft`, `morevillagers`) |
| `assets/bettermineshafts/lang/*.json` | 3 |
| **`.nbt` structure templates** | **0** |
| **`worldgen/template_pool` / `processor_list` / `loot_table`** | **0 / 0 / 0** |

`unzip -l | grep -c worldgen/structure/` prints 20 because it also counts four directory entries and
the two tag namespaces; the definitions are 13. Evidence: `jar-inventory.txt`.

So the port **carries settings, not pieces**. The pieces are ten Java classes that build their
blocks in `postProcess`, which is exactly why the generation is Rust code in this package.

## Upstream analysis (analysis aid only)

Repo `https://github.com/YUNG-GANG/YUNGs-Better-Mineshafts`, branch `1.21.1`, commit
`682a598efa366b76f51de1a6520d307de520b6da` (shallow clone, deleted after the findings were
written). Files read this slice: `world/BetterMineshaftStructure.java`,
`world/generator/BetterMineshaftGenerator.java`, `world/generator/pieces/{BetterMineshaftPiece,
VerticalEntrance,BigTunnel,SmallTunnel,SideRoom}.java`, `module/ConfigModule.java`, and the
thirteen `data/bettermineshafts/worldgen/structure/*.json`. **No Java was translated**: the layout,
the boxes and the decoration rules were re-derived and written as Rust with tests.

## The SDK surface this port uses (quoted)

All from `ports/_shared/sdk/0b14f8a/api-source/`:

| Symbol | Where | Signature used |
|---|---|---|
| `Registrar::register_structure_type` | `horizon-mod-vocab/src/parts/structures.rs:19` | `fn register_structure_type<T: StructureType>(&mut self, name: &str, ty: T)` |
| `StructureType` | `horizon-mod-vocab/src/world/structure_type.rs:58` | `fn find_generation_point(&self, ctx: &mut dyn GenerationContext) -> Option<FoundStructure>`, `fn load_piece(&self, metadata: &dyn BlockMetadata, tag: &Compound) -> Result<Arc<dyn StructurePiece>, StructureError>`, `fn after_place(...)` (defaulted, unused here) |
| `FoundStructure` | `…/structure_type.rs:47` | `{ position: [i32; 3], pieces: Vec<Arc<dyn StructurePiece>> }` |
| `StructurePiece` | `…/structure_type.rs:132` | `bounding_box() -> BoundingBox`, `post_process(&self, ctx: &mut dyn PieceContext)`, `add_additional_save_data(&self, tag: &mut Compound)` |
| `StructureRandom` | `…/structure_type.rs:152` | `next_int_bound`, `next_long`, `next_float`, `next_double`, `next_boolean` |
| `GenerationContext` | `…/structure_type.rs:249` | `metadata()`, `chunk() -> ChunkPos`, `seed()`, `min_y()`, `max_y()`, `random()`, `base_height(x, z, HeightmapType)`, `config() -> Arc<Tag>` |
| `PieceContext` | `…/structure_type.rs:286` | `chunk_box() -> BoundingBox`, `random()`, `state(BlockKey)`, `state_with(BlockKey, &[(&str, &str)])`, `is_air(BlockState)`, `block([i32; 3]) -> Option<BlockState>`, `set_block([i32; 3], BlockState) -> bool`, `solid_render(BlockState)` |
| `BoundingBox` | `horizon-core/src/bounding_box.rs:1` | `new(min, max)`, `min`/`max`, `is_inside`, `span` (inclusive box) |
| `BlocksRegistrar::block_key` | `horizon-mod-vocab/src/parts/blocks.rs:133` | `fn block_key(&mut self, id: &str) -> BlockKey` (registration time only; see the gap) |
| `BlockState::of` / `StateConstraint` | `horizon-mod-vocab/src/block/block_state.rs:40`, `block/block_states.rs:31` | `BlockState::of(metadata, block, &[StateConstraint])` |
| `StructureError` | `…/structure_type.rs:26` | `StructureError(String)`, `Display + Error` |

The package's own `uses.json` (inside the `.hmod`) records 223 SDK entries, including
`method:StructureType::find_generation_point`, `method:StructureType::load_piece`,
`method:StructurePiece::post_process`, `method:GenerationContext::config`,
`method:PieceContext::set_block`, `method:BlocksRegistrar::block_key` and
`handle:Registrar::register_structure_type` — `sdk-uses.txt`.

## The piece vocabulary (what this slice writes, and what it drops)

Five kinds, each a `StructurePiece` with its own writer (`src/pieces.rs`):

| Kind | Box | Writes | Upstream source |
|---|---|---|---|
| `Entrance` | 5 × (surface−floor−1) × 5 | the shaft's walls patched with planks and randomized through `mainRandomizer`, plank floor, carved 3×3 shaft, ladder on the back wall facing in, stone-brick doorway with a slab lintel, four legs down up to 6 blocks | `VerticalEntrance.java:129-160` |
| `Corridor` | 9 × 8 × 24 | randomized walls, plank/randomized floor, vaulted carve (7-wide to y 5, 5-wide at 6, 3-wide at 7), fence supports on covered cells (big/small), rails with powered ones, hanging lanterns, gravel piles, cobwebs, vines | `BigTunnel.java:162-192`, `:427-544` |
| `Branch` | 5 × 5 × 8 | the same at small scale: supports on covered cells, rails, cobwebs, vines, its doorway into the corridor | `SmallTunnel.java:104-127` |
| `Stairs` | 5 × 9 × 5 | five one-block steps that climb the run, each with its own floor, and a rail per step (powered first, flat last) | `SmallTunnelStairs.java:83-111` |
| `Room` | 10 × 5 × 5 | brick floor and wall ring from `brickRandomizer`, carved interior, ceiling patched only where terrain has a block, iron-bar columns under cover, half-chance crafting table, doorway into the corridor, corner legs | `SideRoom.java:103-162` |

The layout is `BetterMineshaftGenerator`'s: a 5×5 shaft at the chunk's block (3, y, 3); the main
corridor starts three blocks off the shaft's centre and each segment's far face is the next
segment's near face; the corridor continues while `nextInt(100) >= 10 || depth < 2` and stops after
depth 3 (`chainLength > 3`); a branch hangs off a side wall with chance `0.07` (a run of at most 3
segments — upstream allows 9 *and* turns — and each segment draws its kind, `nextInt(100) >= 80`
being a stair, so the run climbs four blocks); a workstation room with chance `0.025`.
`src/runtime.rs` also carries `ConfigModule`'s rates (`lantern 0.0067`, `torch 0.02`,
`workstation 0.025`, `smallShaft 0.07`, `cobweb 0.15`) and `minY -55 … maxY 30`.
`legVariant` is upstream's `edge`/`inner` (`BetterMineshaftConfiguration.LegVariant:135-137`); it is
parsed, saved and reloaded, but the corridor's EDGE/INNER leg patterns are not built yet, so it
changes nothing in the writers (recorded below).

**Dropped, with the reason:**
- **stairs, turns, layered intersections 4/5, ore deposits, zombie-villager rooms, side-room
  dungeons** — six more piece classes with their own geometry. The brief's stop condition applies:
  a small faithful vocabulary rather than twenty invented ones. `BetterMineshaftGenerator.java:63-103`
  is the roll table they would use.
- **the terrain-driven surface tunnel** (`VerticalEntrance.determineDirection`, `:300-361`) — it
  samples the surface in a ring and *chooses* a direction and a length at generation time; the port
  builds the shaft half only.
- **biome decorations** (`snow`, `cactus`, `dead bush`, `mushroom`, `lush`, `dripstone`) — upstream
  places **configured features** and asks the biome; `PieceContext` has no biome and no feature
  placement (`structure_type.rs:286-323`).
- **minecarts, chests, furnaces, barrels** — done in slices 12/13/15 (spawner, dungeon chests,
  zombie barrel, then cart entities and the room's furnace/barrel) in the pin's verified payload
  shapes.
- **loot on branch walls**: none carried (the jar ships 0 loot tables); branch wall torches are
  written since slice 16 (below).

## The palette comes from the data, not from the code

Every structure's `config` (`blockStates`, `blockStateRandomizers`, `decorationChances`,
`replacementRate`, `legVariant`) is read from `GenerationContext::config()` and overrides
`Palette::oak_defaults()` field by field (`src/support.rs::palette_from`). That is why the mesa
variant builds from terracotta and the desert one from sandstone without a line of per-variant code.
The reader accepts both the 26.3 shape (`{"id": …, "properties": …}`) and the 1.21.1 spelling
(`Name`/`Properties`), and every number as int, long, float or double — the JSON→NBT conversion at
load is not documented field by field, so the reader is tolerant by design and the oak defaults are
the fallback for anything it cannot see.

`legVariant` was first read as `center` from an earlier shorthand; the artefact says `inner`
(`ice` and `mushroom` carry it), so the reader accepts `inner` and keeps `center` as an alias.

Block keys are requested **once at startup** for the union of every block the thirteen configs name
plus the nine fixed blocks (`support::REQUESTED_BLOCKS`, 76 names). This is forced by the API: the
only name→`BlockKey` route is `Registrar::block_key` (`parts/blocks.rs:133`), and a worldgen
context has no host. A data pack that adds a palette block outside that table makes
`find_generation_point` answer `None` for that structure — recorded as a gap.

## Layout logic and tests (`src/runtime.rs`, 32 tests total)

Pure Rust, no `mod_api` type: `Box3`, `Facing`, `PieceKind`, `PieceSpec::local_to_world`, the chain
rules, the clamps, the budget, the palette types, the randomizers, vanilla's LCG, and the readout.
`cargo test --offline` → **32 passed, 0 failed** (doc-tests 0).

The fail-capable ones (each builds an assembly that *would* differ if the rule broke):

| Test | What it proves |
|---|---|
| `pieces_do_not_overlap_and_their_local_frames_agree_with_their_boxes` | for four seeds, no two pieces overlap in volume **and** `local_to_world` reproduces each piece's box from its two extreme cells (a wrong frame would disagree) |
| `a_segment_continues_where_the_previous_one_ended` | consecutive corridors share no gap: the next near face is the previous far face ± 1 on the facing axis |
| `a_normal_start_places_an_entrance_a_corridor_a_branch_and_a_room` | seed 320's exact assembly: `9 pieces (entrance 1, corridor 4, branch 2, stairs 1, room 1)` |
| `a_stair_piece_is_nine_high_and_the_run_continues_four_blocks_above_it` | every stair in 120 seeds is 5×9×5 and the segment after it sits four blocks higher (`minY + 4`) |
| `every_branch_run_is_contiguous_and_its_stairs_step_up_four` | 120 seeds: each branch run is contiguous, and only a stair moves it — four blocks up, never down |
| `the_stair_rails_rise_into_the_branch_on_every_facing` | all four facings get `ascending_<facing>` (not upstream's fixed north) and a flat last step |
| `vanilla_random_is_never_negative_and_stays_inside_its_bounds` | 400 draws: `nextInt(100) ∈ 0..100`, `nextFloat() ∈ 0..1`, all four facings drawn — the signed-shift defect |
| `every_facing_builds_a_contiguous_corridor_chain` | forty seeds covering **all four facings**, each with at least two contiguous corridor segments — this is the test the in-game run's bug needed (a negative run read its far face from the box's high coordinate and stopped after one segment) |
| `the_same_seed_gives_the_same_assembly_and_a_different_seed_does_not` | determinism per seed, and two seeds differ |
| `a_surface_above_the_world_ceiling_is_clamped_and_the_shaft_still_fits` | surface 400 in a 320-tall level → ceiling 318, shaft still inside the level (**clamp case**) |
| `a_floor_under_the_world_floor_is_clamped_and_recorded` | floor −300 → −58 and `Refusal::FloorClamped` names the ask and the answer |
| `a_surface_too_low_over_the_floor_refuses_the_start` | floor 10 / surface 12 → `Refusal::Shaft`, no pieces |
| `a_budget_below_two_refuses_the_start` | `budget = 1` → `Refusal::Budget { needed: 2 }`, no pieces (**budget-refusal case**) |
| `a_small_budget_stops_the_chain_and_says_so` | `budget = 3` → exactly 3 pieces, `truncated`, and the three are the funded assembly's first three (a budget stops a chain, it does not change it) |
| `a_corridor_opens_its_wall_where_a_room_hangs_off_it` | the room's doorway column is exactly the corridor's carved opening |
| `the_probe_is_deterministic_and_its_summary_is_what_the_readout_prints` | the probe is stable **and** its pinned summary is `15 pieces (entrance 1, corridor 4, branch 6, stairs 3, room 1)` — the in-game readout prints exactly that |
| `the_biome_list_is_the_carried_tag_and_the_palette_is_the_carried_config` | `BIOME_ENTRIES` and `Palette::oak_defaults` are read out of the **carried** tag/config files (`include_str!`) |
| `every_block_the_carried_configs_name_is_requested` | reads all thirteen configs from disk, finds 13 files and ≥60 block ids, and fails if any is missing from `REQUESTED_BLOCKS` |
| `a_palette_round_trips_through_its_saved_tag` | save/load is lossless, floats by bits, properties included |
| `a_saved_piece_without_its_box_or_palette_is_a_typed_error_never_a_panic` | `load_piece` refuses a tag without `BB`/kind with a `StructureError` |
| `a_saved_piece_reads_its_kind_facing_box_and_openings_back` | kind, facing, depth, box and openings survive the round trip |
| `the_config_overrides_the_oak_defaults_field_by_field`, `a_config_with_no_fields_is_the_oak_palette_and_the_root_is_accepted`, `the_121_and_263_spellings_of_a_block_state_both_read` | the config reader: overrides, oak fallback, wrapped-or-bare root, both block-state spellings |
| `vanilla_random_matches_the_lcg_arithmetic_it_documents`, `the_randomizer_picks_by_cumulative_probability_and_falls_back_to_its_default`, `decorations_are_stable_and_inside_their_piece`, `facings_round_trip_and_their_axes_are_right_handed`, `the_entrance_shaft_is_five_wide_and_centred_on_the_start` | the primitives those rules stand on |

``/bettermineshafts status` prints exactly what the probe test pins (`/bettermineshafts last
[chunkX chunkZ]` prints the start the mod just generated, which is how the in-game leg finds a
stair):

```
bettermineshafts: structure bettermineshafts:mineshaft_oak (type bettermineshafts:mineshaft) — one of 13 carried variants
bettermineshafts: biomes 4 required (+3 optional): minecraft:plains, minecraft:sunflower_plains, minecraft:swamp, minecraft:meadow
bettermineshafts: probe seed 1274 chunk 0,0, floor 0, surface 48 -> 15 pieces (entrance 1, corridor 4, branch 6, stairs 3, room 1)
```

That is not a claim from the unit test alone: the launcher-built game answered these three lines
verbatim (and leg A asserts them) (`ports/_shared/evidence/bettermineshafts-e2e/e2e-launcher.log`), which is how the
readout, the probe and the pure logic are pinned to each other.

## Upstream defects fixed

**The start's height is drawn twice.** `BetterMineshaftStructure.findGenerationPoint` draws
`y = random.nextInt(maxY - minY + 1) + minY` for the `GenerationStub`'s position
(`BetterMineshaftStructure.java:42`) and then calls `generatePieces`, which draws the height
**again** from the same `context.random()` for the `VerticalEntrance` (`:62`). The stub's position
and the shaft's floor are therefore two different Y values for every mineshaft in the mod.

- **What the port does instead:** one draw. `src/support.rs::find_generation_point` draws the floor
  once and uses it both for `FoundStructure::position` and for the entrance's box, so the start the
  engine records is the start the pieces occupy.
- **What a user notices:** the structure's start and its shaft agree — the start box is where the
  entrance is, which matters for `/locate`, for the chunk's structure reference and for box
  overlap checks against other structures.
- **Worth an upstream report?** Yes, it is a one-line fix (pass the drawn `y` into
  `generatePieces`); not filed — the campaign files upstream reports only on request.

**Every stair rail rises north.** `SmallTunnelStairs.postProcess` sets
`RailShape.ASCENDING_NORTH` on the first four steps and `NORTH_SOUTH` on the last
(`SmallTunnelStairs.java:99-105`), whatever the piece's direction, while `addChildren` (`:66-79`)
continues the run along that direction. The piece's floor climbs with the run, so the rail is the
right slope for a **north**-facing stair only; a south-, east- or west-running stair gets a rail that
slopes across or against its own climb, which a minecart cannot use.

- **What the port does instead:** `runtime::stair_rail_shape` derives the shape from the piece's
  facing — `ascending_<facing>` while the floor climbs, and a flat `north_south`/`east_west` rail on
  the last step (`pieces::write_stairs`).
- **What a user notices:** the rails of a stair climb the way the passage does on all four facings;
  in game a south-facing stair now reads `minecraft:rail[shape=ascending_south]` (leg E).
- **Worth an upstream report?** Yes, same shape as the height draw: one `switch` on the piece's
  direction; not filed.

### Defects the in-game run caught (port defects, fixed here)

**A westward/northward corridor chain stopped after one segment.** The next segment's near face was
computed from the box's **high** coordinate on every facing; for a negative run (`west`, `north`)
the near face is the **low** one, so the second segment overlapped the first, the collision check
refused it and the chain ended. The readout exposed it on the first game run: the probe faces west
and reported `5 pieces (entrance 1, corridor 1, branch 3, room 0)` instead of `17`. Fixed in
`runtime::assemble` (the far face is `max` on a positive run and `min` on a negative one), covered by
`every_facing_builds_a_contiguous_corridor_chain`, and re-measured in game: the probe then printed
`17 pieces (entrance 1, corridor 4, branch 12, room 0)` — the numbers of that slice's probe, before
slice 3 fixed the LCG and moved them — and the placed structure held several rails (5 in the
recorded run) instead of a single segment's handful. A unit test with only south-facing seeds (the
original suite) could not see it — the lesson is recorded in **Traps**.

## Gaps (with what blocks them)

- **The in-game leg passes — what it does *not* cover.** Legs A–F are green (below and §Slice 4):
  they assert the entrance, the corridor, the doorway, two palettes, a branch's stair, a placed
  workstation room's brick floor and the biome tag. Still not reached in game: the biome
  decorations (not built), the five unbuilt piece kinds, and the room's iron bars and crafting
  table (a covered-ceiling roll and a 50 % roll — the brick floor is the room's guaranteed
  signature). `tools/e2e.sh` grows a leg when the piece exists, rather than asserting around it.
- **Biome decorations:** `addBiomeDecorations` (`BetterMineshaftPiece.java:175-240`) places
  configured features and reads the biome; `PieceContext` (`world/structure_type.rs:286-323`) has
  neither. Snow/lush/dripstone/cactus/dead-bush/mushroom decorations are dropped, vines are kept.
- **Corridor legs (`edge`/`inner`) + below-floor braces — done (slices 6–7, corrected 19):**
  `pieces::corridor_legs` draws both leg lines and hangs its braces *below* the floor between
  them (`runtime::below_floor_brace_cells`, local y −1/−2 at the leg stations). The slice-7
  above-floor beam at y=5 is **removed** (writer and pure rule gone); upstream's above-floor
  support posts/beams still come from the separate `corridor_supports` passes. Normalization
  deviations from upstream's exact wedges are recorded under slice 19.
- **Surface tunnel:** `VerticalEntrance.determineDirection` (`VerticalEntrance.java:300-361`)
  samples the surface ring and picks a direction and length at generation time; the port builds the
  shaft only.
- **Five piece kinds:** turns, layered intersections 4/5, ore deposits, zombie-villager rooms and
  side-room dungeons (`BetterMineshaftGenerator.java:63-103`). The **stair** is ported (slice 3,
  below); a turn also needs `TurnDirection` in the saved tag and a direction change.
- **Minecarts, furnaces, barrels — done (slice 15):** chest/TNT cart entities on the corridor/
  branch rail lines and the workstation room's furnace/barrel payloads, in the pin's own shapes.
  What remains of that family is only the config file that would re-rate them.
- **A palette block outside `REQUESTED_BLOCKS`:** `Registrar::block_key`
  (`horizon-mod-vocab/src/parts/blocks.rs:133`) is the only name→key route and it is registration
  time only, so a data pack that names a new block makes that structure's start `None`. The table
  covers all thirteen carried configs (tested).
- **The config's NBT shape: measured in game, and read tolerantly.** `GenerationContext::config()`
  is documented as "the structure's NBT config, converted once when its definition loads"
  (`structure_type.rs:278-279`) without naming the conversion, so the reader accepts a wrapped or
  bare root, both block-state spellings (`id`/`Name`) and every numeric tag. The launcher leg
  confirms it end to end: the ice variant — whose config names `packed_ice` as its main, support and
  brick block — placed 574 `minecraft:packed_ice` and **no** oak planks, so the per-variant config
  really reaches the pieces. What remains untested is a *data pack* that changes the config after
  the fact.
- **Vanilla mineshafts are not disabled.** Upstream's `DisableVanillaMineshaftsMixin` turns them
  off (`disableVanillaMineshafts = true`); the SDK has no "disable a vanilla structure" hook, and
  `horizon:disables` applies only to a replacement that can start (`docs/modpacks.md`). Vanilla
  mineshafts therefore still generate beside this mod's.
- **`morevillagers`' explorer-map tag** stays outside the package (`content/outside/`): another
  mod's namespace.
- **Not ported at all:** the locate command mixin, the biome/ore/spawn config file (Java
  `ModConfigSpec`; its defaults are recorded above) and `yungsapi`'s placement/terrain helpers.

## Verification

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Everything ran through `ports/tools/build-slot.sh` (`BUILD_LOCAL=1`, one lease, `CARGO_INCREMENTAL=0`,
`TMPDIR` inside the port); `ports/_shared/evidence/bettermineshafts/` holds the logs.

| Check | Evidence |
|---|---|
| `cargo test --offline` | **32 passed, 0 failed**, doc-tests 0 (`ladder.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | 0 warnings |
| `cargo fmt --check` | clean |
| `cargo horizon-mod build` | `bettermineshafts.hmod`, **71,545 B**, SHA-256 `7e27da816c58db978bdabbbbc088943831465cfff77fe1ca72d359843ce5aab7`, **42 entries**, version **0.2.2** |
| the same build, second time in the lease | `cmp` clean — **byte-identical** |
| `cargo horizon-mod check bettermineshafts.hmod` | exit 0: `native-mod, format native-1/0b14f8ac…/e59da909…, for 26.3`, unsigned |
| `cargo horizon-mod fits --build 0b14f8a bettermineshafts.hmod` | exit 0: `0b14f8a  made for` |
| `python3 tools/carry_proof.py` | **34 files identical** to the superseded 0.1.0 package (32 content + `LICENSE` + `LICENSE-NOTICE.md`); manifest rewritten on purpose |
| `python3 tools/verify_content.py` | **PASS**: 13 definitions, 13 biome tags, the set and both structure tags equal the jar's; every block state resolves in 26.3; 3 lang files byte-identical |
| `tools/e2e.sh`, launcher leg | **PASS + `E2E EXIT:0`** on the launcher-built game (`0b14f8a`, launcher 0.2.78): `e2e-launcher.log` |
| the same script, control | **FAIL + `E2E EXIT:1`** on the unmodified Nightly (`GAME=$CONTROL_GAME`): no command, the id refused, 0 ladder/rail/planks/packed ice — `e2e-launcher-control.log` |
| the same script, `SELFTEST=1` | **FAIL + `E2E EXIT:1`** (the readout is asserted to report 16 pieces and answers 15): `e2e-launcher-selftest.log` |
| `python3 ports/tools/check-e2e-logs.py bettermineshafts-e2e --strict` | **exit 0** — `logs=3 ok=3 missing-exit=0 bad-exit=0` |

The in-game transcript (abridged only where the log repeats the box listing; the full log has
every command and reply):

```
== A: /bettermineshafts status ==
bettermineshafts: structure bettermineshafts:mineshaft_oak (type bettermineshafts:mineshaft) — one of 13 carried variants
bettermineshafts: biomes 4 required (+3 optional): minecraft:plains, minecraft:sunflower_plains, minecraft:swamp, minecraft:meadow
bettermineshafts: probe seed 1274 chunk 0,0, floor 0, surface 48 -> 15 pieces (entrance 1, corridor 4, branch 6, stairs 3, room 1)
== B: the carried set starts, and an id it does not carry does not ==
locate bettermineshafts:mineshaft_oak -> The nearest bettermineshafts:mineshaft_oak is at [16, ~, 48] (48 blocks away)
locate bettermineshafts:not_a_structure -> Could not find a structure of type "bettermineshafts:not_a_structure" nearby
biome minecraft:plains at 16,64,48 -> Test passed
biome minecraft:sunflower_plains at 16,64,48 -> Test failed
biome minecraft:swamp at 16,64,48 -> Test failed
biome minecraft:meadow at 16,64,48 -> Test failed
tag: the start at 16,48 is in minecraft:plains, an entry of the carried tag
== C: the oak mineshaft generates and writes its own blocks ==
forceload 1024 1024: Marked 49 chunks in minecraft:overworld from [61, 61] to [67, 67] to be force loaded
before: ladder=0 rail=0 oak_planks=0
place bettermineshafts:mineshaft_oak 1024 -20 1024 -> Generated structure "bettermineshafts:mineshaft_oak" at 1024, -20, 1024
after: minecraft:ladder=96
after: minecraft:rail=5
after: minecraft:oak_planks=490
after: minecraft:stone_brick_wall=4
-- read back at their own coordinates:
ctl block 1026 -51 1027 -> minecraft:ladder (the box found minecraft:ladder at [1026,-51,1027])
ctl block 1031 -51 1027 -> minecraft:rail (the box found minecraft:rail at [1031,-51,1027])
ctl block 1031 -52 1024 -> minecraft:oak_planks (the box found minecraft:oak_planks at [1031,-52,1024])
doorway frame: stone_brick_wall=4 around the ladder at 1026 -51 1027
== D: the ice variant builds from its own carried palette ==
before at the ice site: packed_ice=0
place bettermineshafts:mineshaft_ice 1536 -20 1536 -> Generated structure "bettermineshafts:mineshaft_ice" at 1536, -20, 1536
after at the ice site: packed_ice=524 oak_planks=0
== E: the stair piece climbs a branch four blocks and its rails rise with it ==
place bettermineshafts:mineshaft_oak 995 -20 979 -> Generated structure "bettermineshafts:mineshaft_oak" at 995, -20, 979
  chunk 62,61: bettermineshafts: last start chunk 62,61 at [995, -35, 979] -> 7 pieces (entrance 1, corridor 3, branch 2, stairs 1, room 0)
  bettermineshafts: stair 2 box [978, -35, 984]..[982, -27, 988] facing south
  stair box [978,-35,984]..[982,-27,988]: ascending rails=1
ctl blocks 980 -31 987 -> minecraft:rail[shape=ascending_south,waterlogged=false] (the stair's rail)
player inside the stair: 980.5 -31.0 987.5 (cell 980 -31 987)
PASS: bettermineshafts — bettermineshafts:mineshaft_oak generates its entrance (ladder at 1026 -51 1027, doorway stone
      bricks), corridor (rail at 1031 -51 1027) and plank walls (at 1031 -52 1024) in a real level;
      a stair piece climbs a branch four blocks (ascending rail at 980 -31 987, entered and read
      back); the ice variant builds from its own packed_ice palette; the located start is in
      minecraft:plains, an entry of the carried biome tag; the readout reports 15 pieces for the
      probe; and an id it does not carry is refused
E2E EXIT:0
```

Leg E's eight placement attempts before chunk 62,61 are the honest rate: a branch runs off 7 % of
corridor segments and a stair off 20 % of branch segments, so a given chunk has roughly a one-in-eight
chance of holding one. The leg asks `/bettermineshafts last <chunk>` after each placement instead of
scanning the structure, and only a chunk whose readout names a stair gets its 5×9×5 box scanned.

The collar around the entrance (the 9×9×11 box the script reads, in the log) is the mod's own
randomizers at work: `cobblestone 13`, `cracked_stone_bricks 11`, `mossy_stone_bricks 9`,
`stone_bricks 8`, `oak_planks 78`, `gravel 37`, `ladder 9`, `stone_brick_wall 4`,
`stone_brick_slab 1` beside the terrain's `deepslate 438`, `sculk 70`, `tuff 3` — the plank walls
are patched through the stone, not a box drawn around it.

The control leg's own lines (the differential, which must fail):

```
status -> {"chat":["Unknown or incomplete command. See below for error","bettermineshafts status<--[HERE]"],"ok":true}
place bettermineshafts:mineshaft_oak 1024 -20 1024 -> There is no structure with type "bettermineshafts:mineshaft_oak"
control: minecraft:ladder=0
control: minecraft:rail=0
control: minecraft:oak_planks=0
control: minecraft:packed_ice=0
CONTROL OK: the same Nightly without the package knows no bettermineshafts: no command,
  the structure id refused, and no ladder/rail/planks/packed_ice in the site's column.
FAIL: CONTROL — this leg is the differential and must end non-zero (the modded run is the PASS)
E2E EXIT:1
```

Re-run:

```sh
ports/tools/launcher-game.sh build bettermineshafts    # after any src/ change: `run` reuses an export
ports/tools/launcher-game.sh run bettermineshafts      # the modded leg, in a build slot
eval "$(ports/tools/launcher-game.sh env bettermineshafts)"
ports/tools/build-slot.sh run --job e2e-bms-control --port ports/bettermineshafts --step e2e \
    -- env CONTROL=1 GAME="$CONTROL_GAME" bash ports/bettermineshafts/tools/e2e.sh
ports/tools/build-slot.sh run --job bms-port --port ports/bettermineshafts \
    --step build -- ports/bettermineshafts/tools/check.sh
python3 ports/tools/check-e2e-logs.py bettermineshafts-e2e --strict
```

## Package kind — `native-mod` confirmed, and re-verified (2026-11-20)

The reviewer is right that this entry must stay **`kind = "native-mod"`**: the
package declares native code, so `kind = "mod"` is refused (*"it has native
code … it is a native-mod"*). Confirmed from the artefacts, not from the
manifest's prose:

- `horizon-mod.toml` — both the port's copy and the one **inside the built
  `.hmod`** — carries a `[native]` table:
  `game = "26.3"`, `horizon = "0b14f8acfd97fa2c750e42795249dcc981178ca4"`,
  `mixins = "e59da9094f0c2fdda6c627fe9eff22dec6a906f0"`. A content package has
  no `[native]` table at all (compare `xtonesreworked`, `regions_unexplored`).
- The package carries `Cargo.toml` and `src/` (`runtime.rs` + the piece
  modules) and the tool reports it as such:
  `cargo horizon-mod check bettermineshafts.hmod` →
  `bettermineshafts 0.2.2 (native-mod, format
  native-1/0b14f8acfd97fa2c750e42795249dcc981178ca4/e59da9094f0c2fdda6c627fe9eff22dec6a906f0,
  for 26.3)`.
- `cargo horizon-mod fits --build 0b14f8a bettermineshafts.hmod` → `0b14f8a
  made for` (exit 0); a content mod answers *"`fits` doesn't apply"* instead.

No package byte changed for this finding; the ladder and all three in-game legs
were re-run to prove the delivered bytes are still the verified ones:

| Check | Result (2026-11-20) |
|---|---|
| `tools/check.sh` in one lease | **32 tests passed, 0 failed**; clippy 0 warnings; `fmt --check` clean |
| `cargo horizon-mod build` ×2, `cmp` | **identical**, **71,545 B**, SHA-256 `7e27da816c58db978bdabbbbc088943831465cfff77fe1ca72d359843ce5aab7`, 42 entries |
| `cargo horizon-mod check` / `fits --build 0b14f8a` | `native-mod, format native-1/0b14f8ac…/e59da909…` / `0b14f8a  made for` |
| `tools/carry_proof.py` | **34 files identical** to the superseded content package |
| `python3 ports/tools/verify-sdk-package.py bettermineshafts` | **1/1** (package, runtime hash, no lock, tests, clippy, check, fits, skills gate) |
| `launcher-game.sh run bettermineshafts` | **PASS + `E2E EXIT:0`** (`e2e-launcher.log`) |
| the same script, `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-launcher-control.log`) |
| the same script, `SELFTEST=1` | **FAIL + `E2E EXIT:1`** (`e2e-launcher-selftest.log`) |
| `check-e2e-logs.py bettermineshafts-e2e --strict` | `logs=3 ok=3 missing-exit=0 bad-exit=0`, exit 0 |

## Package

`ports/bettermineshafts/bettermineshafts.hmod` — **71,545 B**, SHA-256
`7e27da816c58db978bdabbbbc088943831465cfff77fe1ca72d359843ce5aab7`, **42 entries** (version
**0.2.2**):
`horizon-mod.toml`, `Cargo.toml`, `src/{lib,runtime,pieces,support}.rs`, `assets/bettermineshafts/lang/*`
(3), `data/bettermineshafts/**` and `data/minecraft/tags/worldgen/structure/mineshaft.json` (29),
`LICENSE`, `LICENSE-NOTICE.md`, `README.md`, `uses.json`. **No `Cargo.lock`.** Listing: `package.txt`.

The content now lives at the package root (`assets/`, `data/`) because the SDK layout has no
`content/` directory; `content/` keeps only the carry evidence (`carry-report.json`, `check.json`,
the other namespace's file under `outside/`), and `tools/carry_proof.py` proves the move changed
nothing.

### Launcher-leg traps (measured this job)

- **`launcher-game.sh run` does not rebuild an existing export.** It builds only when the export is
  missing, so after a `src/` change it happily ran the *old* binary and reported the old readout
  (`5 pieces`) — twice, before it was obvious. Call `launcher-game.sh build <mod>` explicitly after
  any source change, then `run`.
- **A multi-line command reply needs all of `.chat`.** `ctl command "/bettermineshafts status" | jq
  -r '.chat[0]'` returned one line of three and the assertion "does not report the four required
  biomes" was a harness truncation, not a port failure.
- **`ctl blocks` entries carry the full state** (`minecraft:ladder[facing=east]`), so a position
  lookup must match a prefix (`startswith`), while `.counts` is keyed by the bare id.
- **`ctl find-block` is radius-limited in blocks.** The player stands at y≈120 while the mineshaft
  sits at y≈-51, so a 64-block radius found the ladder (whose top reaches the surface) but not the
  corridor's rail; the e2e reads positions out of the scanned column instead.
- **A helper's own `echo` is captured with its answer.** `VAR=$(helper)` takes everything the helper
  prints on stdout; the transcript lines inside `place`/`read_back` go to stderr, so the variable is
  only the reply (the first attempt fed `ctl` into `$(( … ))` and produced `ctl: unbound variable`).
- **A south-only unit suite cannot see a facing bug.** The chain bug above passed 24 tests because
  every seed in the layout tests happened to draw a positive facing; the in-game probe drew west.
  The suite now sweeps all four facings.

## Traps new to this port (beyond the brief's list)

- **`box` is a reserved word in edition 2024.** A field named `box` in a struct literal is a
  compile error (`expected identifier, found reserved keyword box`); the box field is `bounds`.
- **`JavaString::to_string_lossy()` returns `String`, not `Result`** in this SDK
  (`horizon-core/src/nbt.rs:30`); the fallible one is `to_string()` (`:27`). Mixing them up gives
  "no method `ok` found for `String`" in a dozen places at once.
- **`mod_api::block_key` does not exist**: it is `__private`
  (`horizon-mod-vocab/src/exports/registry_keys.rs:10`). The only name→`BlockKey` route a mod may
  call is `Registrar::block_key`, at registration, which is why the requested table exists.
- **A room or branch must be connected through the corridor's *own* wall.** Carving the attached
  piece's near face is not enough: the corridor's wall cell sits between them. The corridor carries
  an `Opening { along, len, side }` in its saved tag and carves it, so a save/load keeps the doorway.
- **Decoration positions must not be drawn inside `post_process`.** A support's slabs span three
  blocks and can cross a chunk border, so a `nextFloat` per chunk would build half a support in one
  chunk and a different half in the next. Supports and gravel piles are precomputed from a hash of
  the piece's box (`runtime::piece_seed`), stable across chunks and save/load.
- **Room/branch boxes must not overlap the corridor** or the piece-collision check refuses them; the
  port keeps them adjacent (one block outside the wall) and proves it.

## Next slice

1. ~~Run `tools/e2e.sh` on a launcher-built game~~ — done 2026-11-18 (PASS, control FAIL, selftest
   FAIL). The config NBT assumption is answered by leg D: the ice variant read `packed_ice` from its
   own config. ~~Extend the scenario to a branch corridor~~ — done in slice 3 (leg E reaches a
   branch through `/bettermineshafts last` rather than guessing). ~~A placed workstation room's
   blocks are not read back~~ — done in slice 4 (leg F, below). Correction to the old note: the
   readout reports only the room's **count**, not its box (`support.rs::last_lines` prints a box
   only for stairs), so the room is located by its own brick signature, not by a parsed box.
2. ~~Add the remaining piece kinds … stairs first~~ — the **stair** is done (slice 3, below).
   Remaining: **turns** (`SmallTunnelTurn`, needs `TurnDirection` in the saved tag), **layered
   intersections 4/5**, **ore deposits** and the **zombie-villager room** with their entities.
   Note the branch model is still the port's simplification — one roll per corridor segment rather
   than upstream's per-position, both-sides roll (`BigTunnel.buildSmallShaftsLeft/Right`), so
   branches are ~25 % of starts against upstream's ~94 %; fixing that needs a budget raise
   (`MAX_PIECES` 32) and is its own slice.
3. The surface tunnel and the biome decorations, once a context exposes the surface ring and the
   biome/configured features (or via `after_place`, which has a `PieceContext` but the same limits).
4. Disable vanilla mineshafts when the engine offers a hook for it (or via `horizon:disables` when
   a start can be proven).
5. Try `block_entity`/`entity` payloads for the furnace, barrel and minecarts once a game can
   confirm their NBT.

## Slice 3 — the stair piece (0.2.2), 2026-11-20

**Taken from the notes' own `## Next slice` item 2**, quoted: *"Add the remaining piece kinds from
`BetterMineshaftGenerator`'s roll table — stairs, turns, layered intersections 4/5 first (they need
the corridor's `genDepth`), then ore deposits and the zombie-villager room with their entities."*
Item 1's launcher e2e is done (2026-11-18), so this slice took the **stairs** kind — one piece
family, the smallest complete behaviour on that list — and leaves turns, layered intersections 4/5,
ore deposits and the zombie-villager room open (the rest of item 2).

What it adds, all from the artefact:

- **`PieceKind::Stairs`, 5 × 9 × 5** (`SmallTunnelStairs.SECONDARY_AXIS_LEN/Y_AXIS_LEN/MAIN_AXIS_LEN`
  `:26-28`), placed by the branch chain's own roll: `generateAndAddSmallTunnelPiece` draws
  `nextInt(100)` and takes the stairs branch on `rand >= 80` (`BetterMineshaftGenerator.java:71-78`).
  A branch segment is therefore either the straight `SmallTunnel` or a `SmallTunnelStairs`; the
  stair's floor climbs one block per step, and the run continues four blocks higher
  (`SmallTunnelStairs.addChildren:69-78`, `minY + 4`).
- **`pieces::write_stairs`** (`SmallTunnelStairs.postProcess:83-111`): the five descending 3-wide
  slices (step *i* carves `y i+1..i+4` at `z i`), each step's floor from the floor randomizer with a
  half chance, then the rail on each step — powered on the first, flat on the last.
- **`runtime::stair_rail_shape`** — the rail a step carries, and the facing fix recorded under
  *Upstream defects fixed*.
- **`/bettermineshafts last [chunkX chunkZ]`** — the start the mod just generated: its chunk, its
  position, the piece counts and every stair's box. The in-game leg uses it to find the stair
  instead of scanning a whole structure for a piece a branch draws 20 % of the time off a 7 %
  branch; a player gets a readout of what was built. The record is a 256-entry ring keyed by chunk,
  because worldgen keeps generating around a placement and the *newest* start is not necessarily
  the one the caller placed.

**Deliberately left for the next slice:** turns (they need `TurnDirection` in the saved tag and a
direction change), layered intersections 4/5, ore deposits, the zombie-villager room, and upstream's
9-segment branch bound (the port keeps its 3-segment bound, so a run is at most three pieces).

### Port defects fixed in this slice

**The readout's LCG used a signed shift.** `VanillaRandom::next_bits` computed
`(seed >> (64 - bits)) as i32`; vanilla's `next(bits)` is `(int)(seed >>> (64 - bits))`, a *logical*
shift (`LegacyRandomSource`). With a signed shift every seed with the top bit set produced a negative
value, so `nextInt(100)` was often negative — the corridor chain stopped after two segments, since
`roll >= 10 || depth < 2` fails — and `nextFloat()` was negative for half the draws, which made a
branch appear on most segments. The readout therefore described a layout vanilla's LCG would never
produce (the *game* was always right: it draws from the engine's `StructureRandom`). Fixed to the
unsigned shift; `vanilla_random_is_never_negative_and_stays_inside_its_bounds` sweeps 400 draws and
checks `nextInt(100) ∈ 0..100`, `nextFloat() ∈ 0..1` and all four facings. The probe's pinned numbers
moved with it (`5 pieces …` for the old probe seed) and `PROBE_SEED` is now **1274**, the smallest
seed whose probe draws every kind — `15 pieces (entrance 1, corridor 4, branch 6, stairs 3, room 1)`.

**Two pinned tests used seed 9, which no longer draws a branch or a room** under the corrected LCG;
`a_normal_start_places_an_entrance_a_corridor_a_branch_and_a_room` and
`a_corridor_opens_its_wall_where_a_room_hangs_off_it` now use seed **320** (all five kinds), and both
assert the same rules as before.

### Coverage (the parity rule's table), per family the jar ships

| Family | State |
|---|---|
| structure type + start (`bettermineshafts:mineshaft`) | tested — leg B (`locate`), leg C (`/place`) |
| entrance shaft, ladder, doorway, legs | tested — leg C (ladder + stone-brick doorway read back) |
| main corridor (walls, floor, vault, supports, rails, lanterns, gravel, cobwebs, vines) | tested — leg C (rail, planks, stone bricks) |
| branch corridors | tested — leg E places at 49 chunks and reads a branch's stair box |
| **stairs (new)** | tested — leg E: `/bettermineshafts last` names the stair, its box is scanned for an ascending rail, the rail is read back at its own coordinate and the player is teleported into the passage; leg A asserts `stairs 3` in the readout |
| workstation room (bricks, iron bars, crafting table) | tested — leg F (`e2e-room-default.log`): a start with `room 1` in the readout is located, 9 chunk columns around it read with `ctl blocks`, 90 brick cells at y −38 found and one read back with `ctl block` at 975 −38 1010 → `minecraft:mossy_stone_bricks`; leg A pins `room 1` in the probe; iron bars and the crafting table are now individually proven in game by leg G below (slice 5), not assumed |
| per-variant palettes (13) | tested — leg D (ice writes `packed_ice`, no oak planks) |
| **carried biome tags (13 `has_structure`)** | tested — leg B: `execute if biome` at the located start's column answers `Test passed` for `minecraft:plains`, one of the tag's four required entries |
| **carried structure tags (3)** | tested — leg B: `locate` finds the set's start, and an id the mod does not carry is refused |
| **recipes** | none carried — the jar ships **0** recipes (and 0 loot tables, 0 template pools, 0 processor lists; `jar-inventory.txt`) |
| **loot tables** | none carried — the jar ships 0; upstream uses `chests/abandoned_mineshaft`, which is not this mod's data |
| turns, layered intersections 4/5, ore deposits, zombie-villager room | not ported — next slice (above) |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement (`world/structure_type.rs:286-323`) |
| surface tunnel | not ported — `VerticalEntrance.determineDirection:300-361` |
| minecarts, chests, furnaces, barrels | not ported — needs `block_entity`/`entity` payloads (next slice item 5) |
| vanilla mineshaft suppression | blocked — no engine hook to disable a vanilla structure |

## Artifacts

- `bettermineshafts.hmod` — the package above.
- `src/{lib,runtime,pieces,support}.rs` — the type, the pure layout, the writers, the glue.
- `assets/`, `data/` — the carried content at the package root; `content/` — the carry evidence.
- `tools/check.sh` — the SDK ladder; `tools/carry_proof.py` — the carried-bytes proof;
  `tools/e2e.sh` — the unclaimed in-game scenario; `tools/carry.sh`,
  `tools/restore_jar_fields.py`, `tools/verify_content.py` — the content half (reproducible).
  `tools/package.sh` and `tools/notice.py` were the 0.1.0 content-only packager; the SDK packer
  now builds the package and includes the licence files, so they are removed (the 0.1.0 bytes they
  produced are preserved in the evidence folder).
- `../_shared/evidence/bettermineshafts-e2e/` — `e2e-launcher.log` (PASS, `E2E EXIT:0`),
  `e2e-launcher-control.log` (the unmodified Nightly, `E2E EXIT:1`), `e2e-launcher-selftest.log`
  (`E2E EXIT:1`).
- `../_shared/evidence/bettermineshafts/` — `ladder.log`, `package.txt`, `jar-inventory.txt`,
  `sdk-uses.txt`, `superseded-content-0.1.0.hmod`, plus the previous slice's
  `carry-check.txt`, `check.json`, `carry-report.json`, `verify-content.txt`, `hmod-build.log`,
  `e2e-default.log`, `e2e-selftest.log`.

## First publication — changelog (0.2.0)

**YUNG's Better Mineshafts for Horizon 0.2.0 — first publication.** LGPL-3.0-only; the complete
corresponding source is this repository (`src/`, the manifests, the tools), published under the same
licence with the jar's own `LICENSE` and a `LICENSE-NOTICE.md` naming where it was read.

- **New:** the mod's structure type in Rust (`bettermineshafts:mineshaft`), so the thirteen carried
  structure definitions generate instead of being unsupported.
- **New:** piece geometry — vertical entrance with ladder, doorway and legs; nine-wide main corridor
  with fence supports, rails, powered rails, hanging lanterns, gravel piles, cobwebs and vines; branch
  corridors; workstation rooms with iron bars and a crafting table.
- **New:** every variant builds from its own carried palette (oak, acacia, spruce, jungle, mesa,
  desert, red desert, ice, mushroom, lush, dripstone, overgrown, snowy spruce).
- **New:** `/bettermineshafts status` — the structure, its four required biomes (+3 optional) and a
  deterministic probe's piece count.
- **Changed:** the content moved to the SDK package layout (one flat `.hmod`, `assets/` and `data/`
  at the root); nothing carried was lost (`tools/carry_proof.py`).
- **Proven in a real level** at the SDK pin: the structure generates (ladder, rails, planks, stone
  brick doorway), the ice variant builds from its own palette, and the same Nightly without the
  package refuses the id and writes nothing.
- **Known gaps:** stairs, turns, layered intersections, ore deposits and zombie-villager rooms;
  the terrain-driven surface tunnel; biome decorations; minecarts, chests and furnaces; vanilla
  mineshafts still generate. All in `notes.md`.

## Review fixes (2026-11-18)

`var/review-all/1292-bettermineshafts.md`, the one finding fixed; version **0.2.1** (66,963 B,
sha256 `bdefafb1e28582d0e369db0f3c5140b6dd45c964b2483df6fff3211da4115d12`).

- **Malformed saved bounds and openings (src/pieces.rs:765, :338, :397).** The saved-piece loader
  accepted any `BB` span and any opening length. Now `Box3::span_checked` computes the span in
  64-bit arithmetic (inverted axes and overflow return `None`) and `is_plausible` caps every axis
  at `runtime::MAX_SAVED_SPAN = 64`; a piece outside that is rejected with a typed error before
  any generator loop. The saved `depth` is clamped to the same span, and each opening's `along`
  and `len` are clamped so `along + len` stays inside the piece (an empty opening is dropped).
  Tests: `a_saved_box_span_is_checked_before_it_is_iterated`,
  `a_saved_piece_box_outside_the_plausible_span_is_rejected`, and
  `a_saved_opening_is_clamped_to_the_piece` (including `i32::MAX`/negative values).
- The in-game leg was re-run unchanged (the scenario asserts the entrance/corridor/palette
  generation and the mod's own status command): `PASS` + `E2E EXIT:0`, control `EXIT:1`.

Ladder: `cargo test` 28 passed; `cargo clippy --all-targets -- -D warnings` exit 0;
`cargo fmt --check` clean; `cargo horizon-mod build` twice byte-identical; `check` exit 0 and
`fits --build 0b14f8a` exit 0. In-game: `launcher-game.sh run bettermineshafts` → `PASS` +
`E2E EXIT:0` (`ports/_shared/evidence/bettermineshafts-e2e/e2e-launcher.log`);
`GAME=$CONTROL_GAME` → `FAIL` (`status does not name the carried structure`) + `EXIT:1`.

## Changelog — 0.2.2 (the stair piece, 2026-11-20)

A new version of the published entry: the registry's `[[versions]]` list keeps `0.2.0`/`0.2.1` and
gains `0.2.2`; nothing is replaced.

- **New:** the **stair** piece (`bettermineshafts` branch runs climb four blocks through
  `SmallTunnelStairs` geometry: five steps, their floors, and a rail per step — powered on the first,
  flat on the last), placed by the branch chain's own roll (`nextInt(100) >= 80`).
- **New:** `/bettermineshafts last [chunkX chunkZ]` — the start the mod just generated: chunk,
  position, piece counts and every stair's box.
- **Fixed (port):** the readout's LCG used a signed shift, so `nextInt(100)` could be negative and
  `nextFloat()` negative for half the draws; the probe now reports the layout vanilla's own LCG
  produces. `PROBE_SEED` is 1274 (the smallest seed whose probe draws every kind).
- **Fixed (upstream defect, adopted):** every stair rail was `ascending_north` whatever the piece's
  direction; the shape now follows the facing (`ascending_south` in the recorded run), so a
  minecart can use a stair that runs any way but north.
- **Proven in a real level:** a stair's ascending rail is read back at its own coordinate
  (`minecraft:rail[shape=ascending_south]`), the player is teleported into the passage and the
  block above the rail is air; the located start's column answers `execute if biome` for
  `minecraft:plains`, an entry of the carried biome tag; the unmodified Nightly refuses the id.
- **Known gaps:** turns, layered intersections, ore deposits, zombie-villager rooms; the
  terrain-driven surface tunnel; biome decorations; minecarts/chests/furnaces; vanilla mineshafts
  still generate. All in `notes.md`.

## Slice 4 — workstation room parity leg (evidence-only, 2026-11-25)

**No version, no repack, no registry record.** The orchestrator's ruling for this slice is explicit:
the room piece already ships in 0.2.2, so the deliverable is in-game **evidence**, not a new package.
`tools/e2e.sh` and this file are not packed; the delivered archive is byte-identical to the verified
0.2.2 one — **71,545 B**, SHA-256
`7e27da816c58db978bdabbbbc088943831465cfff77fe1ca72d359843ce5aab7`, **42 entries**. The manifest
still declares `[native] horizon = 0b14f8acfd97fa2c750e42795249dcc981178ca4` — unchanged by ruling.

**Corrections recorded (brief → artefact):** the jar is **LGPL-3.0-only**, not `-or-later`
(`FINDINGS.md:30-41`, `LICENSE_YungsBetterMineshafts`); and although `ports/ledger.csv:77` says
`content/data`, this port's code shape is **content/deep** in practice (a Rust `StructureType` plus
five `StructurePiece` writers). The ledger is orchestrator-owned and was **not** re-tiered here.

**Gate, before any edit:** `PieceKind::Room`/`write_room` exist (`src/runtime.rs:292,372,677`,
`src/pieces.rs:763`); `PieceContext::block` exists at the pin
(`ports/_shared/sdk/0a875da/crates/horizon-mod-vocab/src/world/structure_type.rs:303`, and the same
symbol at the declared `0b14f8a`); `ctl block`/`ctl blocks` are already used in legs C/D/E. Gate
passed. One correction from the artefact: `/bettermineshafts last` prints **only stair boxes**
(`src/support.rs:259-276`) — the room appears only as a count in the summary. The old gap line's
"the readout reports its box" was wrong, so leg F locates the room by its own blocks instead.

**Leg F (fail-capable).** Query `/bettermineshafts last <cx> <cz>` over the forceloaded chunk grid;
pick a start whose summary has `room [1-9]`; scan the 3×3 chunk columns around it with the existing
16×16×100 `ctl blocks` box; group the oak config's brick states (`stone_bricks`,
`mossy_stone_bricks`, `cracked_stone_bricks`) by Y and take the dominant level; read one of its cells
back with `ctl block` and assert a brick id. `SELFTEST=1` corrupts the expected brick count to 1000;
`SELFTEST=2` preserves the old leg-A piece-count counterfactual.

**Game-leg route — blocker and what was actually run.** `ports/tools/launcher-game.sh build
bettermineshafts` refuses at `check_pins` (`launcher-game.sh:245`) because the launcher harness is
now fixed to `0a875da` while this package's manifest pins `0b14f8a`:

```
launcher-game.sh: /home/adlf/Desktop/all_the_mods_10_rust_rewrite/ports/bettermineshafts pins
horizon 0b14f8acfd97fa2c750e42795249dcc981178ca4, the launcher's Nightly is
0a875da91dbb0fdcb7ba8c42c11341aa229af51a 5
```

So the prescribed fresh build is **`blocked(in-game-green: launcher-pin-mismatch)`**, not the SDK
asset outage. Per the ruling the manifest pin was **not** changed. The leg was run as a **diagnostic
only** against the existing `0b14f8a` export, whose packaged `horizon-mod.toml` names 0.2.2 and whose
four `src/*.rs` files are SHA-256-identical to the tree (`8d25cba4…`, `201402cf…`, `a0bea39f…`,
`d410aa88…`) and whose resources are the matching
`nightly-2026-11-18-0b14f8a/.local/horizon-client/26.3` root. **This is not a claim that the
prescribed build route produced a green game** — it validates the new assertion on the exact bytes
that 0.2.2 ships; the orchestrator decides whether to accept it or authorise a pin change.

| Check | Evidence (`ports/_shared/evidence/bettermineshafts-e2e/`) |
|---|---|
| default, legs A–F | **PASS + `E2E EXIT:0`** (`e2e-room-default.log`): leg F picked chunk 61,64 (`room 1`), 90 brick cells at y −38, `ctl block 975 −38 1010` → `minecraft:mossy_stone_bricks` |
| unmodded Nightly | **FAIL + `E2E EXIT:1`** (`e2e-room-control.log`): no command, id refused, ground untouched |
| `SELFTEST=1` | **FAIL + `E2E EXIT:1`** (`e2e-room-selftest.log`): 98 cells vs demanded 1000 — the new brick assertion can fail |
| `SELFTEST=2` | **FAIL + `E2E EXIT:1`** (`e2e-room-selftest-pieces.log`): leg A's older counterfactual still fails |
| `check-e2e-logs.py bettermineshafts-e2e --strict` | **exit 0** — `logs=8 ok=8 missing-exit=0 bad-exit=0` |
| `check-skills.py --notes ports/bettermineshafts` | **PASS** — Skills line present |
| package bytes | 71,545 B / `7e27da81…` / 42 entries — unchanged from 0.2.2 |

`e2e-room-default-res-path.log` records the one harness misstep: pointing the `0b14f8a` binary at
`/home/adlf/Desktop/horizon/.local/horizon-client/26.3` fails at launch (`block-tags.json: No such
file or directory`); the matching launcher-version resource root is required.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Slice 5 — the room's conditional decorations (evidence-only), 2026-11-25

Taken from the previous report's `## Next slice`: prove in game the two **conditional** room
pieces that leg F did not assert — the iron-bar columns under a covered ceiling and the
half-chance crafting table. Per the evidence-only ruling this is **not a version**: no version
bump, no repack, no `[[versions]]` record, no registry/PR call. The package stays **0.2.2**,
**71,545 B**, sha256 `7e27da816c58db978bdabbbbc088943831465cfff77fe1ca72d359843ce5aab7`, **42
entries**; only `tools/e2e.sh`, this `notes.md` and evidence files changed.

**Gate first (passed).** The room is locatable — leg F reads `/bettermineshafts last <cx> <cz>`,
picks a `room [1-9]` summary and reads its brick floor back with `ctl block`; its cells are
readable — `ctl blocks` carries the full state and `.counts`, `ctl block` reads one coordinate.
The SDK surface exists at the declared `0b14f8a`
(`structure_type.rs:296` `state`, `:301` `is_air`, `:303` `block`, `:307` `set_block`), and both
ids are in `src/support.rs`'s `REQUESTED_BLOCKS` (`crafting_table` :131, `iron_bars` :140). The
artefact writer is `src/pieces.rs::write_room`: bars at :797–813 (covered ceiling **and**
`next_int_bound(5) == 0`, filled y 1..3, never adjacent) and the table at :814–817 (`roll < 0.5`
at local `[3,1,1]`). `iron_bars`/`crafting_table` occur nowhere else in the writer.

**Leg G (fail-capable).** Both ids are rolls, so a single room can legitimately lack either. The
leg sweeps all 49 forceloaded chunk columns (every structure legs C/E placed), counts the two ids
from `.counts`, and on a sweep that finds neither places one more wave before rescanning. A
sanity count of `minecraft:stone_bricks` proves the reader sees the room's guaranteed signature,
not an empty box. Each found id's first cell is read back at its own coordinate with full state.
`SELFTEST=3` demands 100000 cells of each — impossible for any placed room — so the leg ends
`EXIT:1` on the new assertion, not on an earlier one.

Red counterfactual, verbatim (`e2e-room-decor-selftest.log`):

```
  room decorations: iron_bars=22 (need >= 100000), crafting_table=1 (need >= 100000), SELFTEST=3
FAIL: no 100000-cell iron-bar total was written by the covered-ceiling roll: 22
E2E EXIT:1
```

Green default, verbatim (`e2e-room-decor-default.log`):

```
  sweep 1: iron_bars=22 crafting_table=3
ctl blocks 1004 -17 1034 -> minecraft:iron_bars[east=false,north=false,south=false,waterlogged=false,west=false] (a room's iron-bar column)
ctl blocks 1005 -17 1030 -> minecraft:crafting_table (the room's crafting table)
  room decorations: iron_bars=22 (need >= 1), crafting_table=3 (need >= 1), SELFTEST=0
PASS: bettermineshafts — ... a workstation room's brick floor is read back at ..., its
      covered-ceiling iron bars (22 cells) and half-chance crafting table (3 cells) read back
      at their own coordinates; ...
E2E EXIT:0
```

Control (`e2e-room-decor-control.log`): `control: minecraft:iron_bars=0`,
`control: minecraft:crafting_table=0`, id refused, `E2E EXIT:1`.

**Game-leg route — pin mismatch, recorded verbatim.** The prescribed fresh build was **not**
run: `ports/tools/launcher-game.sh build bettermineshafts` refuses at `check_pins`
(`launcher-game.sh:245`) because the launcher is fixed to the campaign pin while this package
declares `0b14f8a`:

```
launcher-game.sh: /home/adlf/Desktop/all_the_mods_10_rust_rewrite/ports/bettermineshafts pins horizon 0b14f8acfd97fa2c750e42795249dcc981178ca4, the launcher's Nightly is 0a875da91dbb0fdcb7ba8c42c11341aa229af51a 5
```

Per the ruling the manifest pin was **not** changed. The leg was run as a **diagnostic only**
against the byte-identical export `/home/adlf/.cache/horizon-e2e/0b14f8a/bettermineshafts/`
(`horizon-client` + matching `horizon-ctl`), whose `native-mods.json` names `bettermineshafts`
**0.2.2** with library sha `c902dc1d…` and whose resources are the pin-matched
`nightly-2026-11-18-0b14f8a/.local/horizon-client/26.3` root passed as `RES`/`HORIZON_RES` (the
default prepared root lacks `block-tags.json`). This is **not** a claim that the prescribed build
route produced a green game; it validates the new assertion on the exact bytes 0.2.2 ships.
The prescribed route stays `blocked(in-game-green: launcher-pin-mismatch)`.

**Harness defects found and fixed while making the leg red.** (1) A per-room discovery loop
re-found the same chunk 28 times and saw zero decorations — replaced with a whole-area sweep.
(2) A stale position from an earlier sweep read back as air after a later wave overwrote it —
`scan_columns` now resets its file list per sweep. (3) Under e2e contention `place` exhausted
three 60-tick retries on "That position is not loaded" — raised to six 120-tick retries.
The diagnostic logs are kept under `ports/_shared/evidence/bettermineshafts/decor-diagnostics/`
and are deliberately outside the audited `-e2e/` directory.

| Check | Evidence (`ports/_shared/evidence/bettermineshafts-e2e/`) |
|---|---|
| default, legs A–G | **PASS + `E2E EXIT:0`** (`e2e-room-decor-default.log`) |
| unmodded Nightly | **FAIL + `E2E EXIT:1`** (`e2e-room-decor-control.log`), both new ids 0 |
| `SELFTEST=3` | **FAIL + `E2E EXIT:1`** (`e2e-room-decor-selftest.log`), 22 vs demanded 100000 |
| `check-e2e-logs.py bettermineshafts-e2e --strict` | **exit 0** — `logs=11 ok=11 missing-exit=0 bad-exit=0` |
| `verify-sdk-package.py bettermineshafts` | **1/1** — 71,545 B / `7e27da81…` / 42 entries, no lock, package matches tree |
| `check-skills.py --notes ports/bettermineshafts` | **PASS** — Skills line present |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Slice 6 — corridor legs (`edge`/`inner`) and the re-cut at `11cd443` (2026-12-09)

**Taken from the previous `## Next slice`**, quoted verbatim: *"**Corridor legs (`edge`/`inner`)** — the
exact gap line from `## Gaps`: *"`BigTunnel.generateLegsVariant1/2` (`BigTunnel.java:253-369`) draws plank
legs from the corridor's edges or its inner line and hangs supports between them; the port parses
`legVariant` but writes no corridor legs."*"* That gap line is now closed.

This slice also carries the campaign **re-pin**: `ports/tools/repin-port.sh bettermineshafts --bump patch
--apply` moved the manifest from `0b14f8a` to `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` and version
`0.2.2` → **`0.2.3`**. Mixins stay `e59da909`, `api = "0.2"`, package format 6, game 26.3.

### Gate — the surface exists at the pin (measured before any code)

A `data`/worldgen port must gate its family against the SDK before writing. `grep` over
`ports/_shared/sdk/11cd443/crates/horizon-mod-vocab/src/world/structure_type.rs` (the file the pin's
`api-source` names) shows the whole `PieceContext` the writers use:

```
:286  pub trait PieceContext {
:288      fn metadata(&self) -> &dyn BlockMetadata;
:290      fn chunk(&self) -> ChunkPos;
:292      fn chunk_box(&self) -> BoundingBox;
:296      fn random(&mut self) -> &mut dyn StructureRandom;
:298      fn state(&self, block: BlockKey) -> BlockState;
:302      fn state_with(&self, block: BlockKey, props: &[(&str, &str)]) -> BlockState;
:304      fn is_air(&self, state: BlockState) -> bool;
:306      fn block(&mut self, pos: [i32; 3]) -> Option<BlockState>;
:309      fn set_block(&mut self, pos: [i32; 3], state: BlockState) -> bool;
:311      fn solid_render(&self, state: BlockState) -> bool;
```

and `StructurePiece::post_process` (`:180`) still returns `Result<(), StructureError>` at this pin.
**Gate passed** — a corridor-leg writer needs `block`, `set_block`, `chunk_box` and `is_air`, all present.
No `blocked(<symbol>)` was needed.

### What it adds, all from the artefact

- **`runtime::corridor_leg_columns(width, variant)`** — upstream's two leg lines for a 9-wide corridor:
  `edge` → `[1, w-2]` = `[1, 7]`, `inner` → `[2, w-3]` = `[2, 6]`. The pairs are symmetric about the
  centre and never share a column, which is what makes a scanned corridor able to tell them apart.
- **`pieces::corridor_legs`** — `BigTunnel.generateLegsVariant1/2` (`BigTunnel.java:253-369`) draws the
  legs down each of those two lines for the segment's whole length, each leg extending to the ground the
  way a wall's does (the existing `BetterMineshaftPiece.generateLeg` walk, bounded by `MAX_LEG_DEPTH`). A
  cell already holding a doorway's floor is skipped, because a leg is a post, not a filler.
- **`PieceSpec::leg_variant`** — the piece now carries the variant it was built with, so a saved piece
  reloads on the same column instead of the default. `load_piece` reads it from the piece's own saved
  palette (`pieces.rs:996`), and `LayoutRequest::leg_variant` threads it from `palette_from` through
  `assemble` (`support.rs:58`).
- **`/bettermineshafts last`** now prints a line per corridor:
  `bettermineshafts: corridor N box [..]..[..] facing <f> legs <edge|inner> at [lo, hi]` — the two
  world-space secondary coordinates its legs occupy. The in-game leg reads this instead of guessing where
  the corridor ran.

**Deliberately left:** upstream also hangs supports *between* the two leg lines; the port keeps the legs
only, because the legs are what distinguishes the variants and the support line would duplicate the
existing `corridor_supports` pattern without a separate roll to reproduce.

### The deterministic in-game signal

The carried configs make this assertable rather than decorative: `mineshaft_oak.json` is
`legVariant = "edge"` with `supportBlockState = minecraft:oak_fence`, and `mineshaft_ice.json` is
`legVariant = "inner"` with `supportBlockState = minecraft:packed_ice`. Both write the same
`smallLegBlockState` as their palette's main block, so a leg cell is read as that block **on the printed
column and nowhere else**:
`.1..=.4` on a column reads a leg, `.2..=.3` cannot. That is a differential with no randomness in it, and
the `SELFTEST` leg corrupts the expected column to make the assertion fail.

### Verification (this job, 2026-12-09)

| Check | Evidence |
|---|---|
| `cargo test --offline` | **34 passed, 0 failed**, doc-tests 0 (two new tests, below) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0, 0 warnings |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` | `bettermineshafts.hmod`, **73,391 B**, SHA-256 `8401524da66d24b37e8f2f5af338def7e710d46d6b658d05b93fd22f2474dd7c`, **42 entries**, version **0.2.3** |
| `cargo horizon-mod check bettermineshafts.hmod` | exit 0: `bettermineshafts 0.2.3 (native-mod, format native-1/11cd4438f756aa5ed1fb90802dfde0cf7a9e38be/e59da909…, for 26.3)` |
| `cargo horizon-mod fits --build 11cd443 bettermineshafts.hmod` | exit 0: `11cd443  made for` |
| `tools/e2e.sh`, launcher leg | **PASS + `E2E EXIT:0`** (`repin-11cd443/e2e-default.log`) |
| the same script, `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`repin-11cd443/e2e-control.log`) — the unmodified Nightly |
| the same script, `SELFTEST=1` | **FAIL + `E2E EXIT:1`** (`repin-11cd443/e2e-selftest.log`) |
| `python3 ports/tools/check-e2e-logs.py bettermineshafts --strict` | **exit 0** — `logs=11 ok=11 missing-exit=0 bad-exit=0` |
| `python3 ports/tools/check-skills.py --notes ports/bettermineshafts --strict` | **PASS** |

The two new tests, each fail-capable:

| Test | What it proves |
|---|---|
| `the_corridor_legs_stand_on_the_variants_column_and_never_on_the_other` | for both variants the two columns are distinct, symmetric about the corridor's centre, strictly inside the walls, and the two variants **share no column** (`[1,7]` vs `[2,6]`). A reader that mistakenly used one line for both, or put a leg in the wall, fails. |
| `the_readout_names_each_corridors_leg_line_from_its_own_config` | the readout prints `legs inner … at [5, 9]` for a `LegVariant::Inner` corridor at x 3 facing south and `legs edge … at [4, 10]` for the same piece set to `Edge`, and the two lines differ. A hard-coded default fails it. |

### Harness defect fixed in this slice (the pin's wording changed)

Leg B asserted the unknown-structure refusal with the old string. At `11cd443` the same command answers
`There is no structure with type "bettermineshafts:not_a_structure"` rather than
`Could not find a structure of type …` (the type is not registered at all, so the refusal comes from the
type lookup, not from a search). The leg now accepts **either** wording and still refuses a located
position; the first run of this slice failed on exactly that string and is kept as the honest record that
the assertion was stale, not the mod.

```
FAIL: an unknown structure id was located: There is no structure with type "bettermineshafts:not_a_structure"
E2E EXIT:1
```

### Coverage rows updated (the parity rule's table)

| Family | State |
|---|---|
| **corridor legs (`edge`/`inner`)** | tested — `SELFTEST` leg asserts the leg block on the printed column (`at [lo, hi]`) and its absence one cell in; both variants exercised (oak config = `edge`, ice config = `inner`) |
| turns, layered intersections 4/5, ore deposits, zombie-villager room | not ported — still the next family |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| surface tunnel | not ported — `VerticalEntrance.determineDirection:300-361` |
| minecarts, chests, furnaces, barrels | not ported — needs `block_entity`/`entity` payloads |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**The next family is the corridor legs' hanging supports and the branch run's upstream rate**, from
`## Gaps`: *"**Corridor legs (`edge`/`inner`):** `BigTunnel.generateLegsVariant1/2` (`BigTunnel.java:253-369`)
draws plank legs from the corridor's edges or its inner line and **hangs supports between them**; the port
parses `legVariant` but writes no corridor legs."* The legs are now built (slice 6); the **supports hanging
between them** are the remaining half of that same sentence, and slice 6 left them deliberately. It is one
more `StructurePiece` writer in the same function (`pieces::corridor_legs`), so it fits the `content`/`deep`
tier without a new API.

The in-game assertion (fail-capable): place `bettermineshafts:mineshaft_oak` (config `legVariant = edge`,
`supportBlockState = minecraft:oak_fence`), read the corridor's printed `at [lo, hi]` line from
`/bettermineshafts last <chunk>`, scan the corridor's box with `ctl blocks`, and assert `oak_fence` cells sit
**between** the two leg columns (secondary coordinate strictly inside `lo`..`hi`) at a level above the floor
and are **absent** on the leg columns themselves; read one support cell back with `ctl block` at its own
coordinate. A `SELFTEST=4` demanding an impossible support count (e.g. 100000) keeps the leg red-capable.
The tree cannot be faked by the legs alone, so this is a genuine new assertion rather than a re-assertion
of slice 6.

A second, independent candidate once that lands: **upstream's 9-segment branch bound** (the port keeps
`MAX_BRANCH_SEGMENTS = 3` against `SMALL_SHAFT_PIECE_CHAIN_LENGTH = 9`), which needs `MAX_PIECES` raised and
its own test — recorded under `## Next slice` item 2 as its own slice. Turns, layered intersections 4/5, ore
deposits and the zombie-villager room still need `TurnDirection` in the saved tag and entity payloads, and
the biome decorations stay `blocked(no-biome-or-feature-placement)`.

## Slice 7 — corridor legs' hanging supports (0.2.4), 2026-12-10

**Taken from slice 6's `## Next slice` above**: *"the **supports hanging between them** are the remaining
half of that same sentence"* (`BigTunnel.generateLegsVariant1/2`, `BigTunnel.java:253-369`). Version
**0.2.3 → 0.2.4** at the unchanged pin `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins `e59da909…`).

### What it adds

- **`runtime::hanging_support_cells(width, length, variant)`** — pure: at stations every seven
  blocks from local z=1 (upstream variant 2's `z += 7` cadence), a beam spans the columns strictly
  between the variant's leg lines at `HANGING_BEAM_Y = 5`, the vault's spring line (the carve is
  7-wide up to y 5). For the 9×24 corridor: edge `[1,7]` → 4 stations × 5 cells; inner `[2,6]` →
  4 × 3. No cell ever sits on a leg column.
- **`pieces::corridor_legs`** now writes those cells with the palette's support block
  (`oak_fence` for the oak variant), after the legs and after `corridor_supports`, so the beam row
  is solid where the big/small supports only roll fence cells.
- **Deviation from upstream geometry (recorded):** upstream hangs its braces *below* the floor —
  variant 1 wedges at local y −1…−5 stepping away from each leg anchor along z, variant 2 cross
  beams at y −1/−2 between the inner legs (`BigTunnel.java:262-369`, re-read this slice from a
  shallow clone of `YUNGs-Better-Mineshafts@1.21.1`, deleted after). The port's beam sits above
  the floor at the spring line, which is the shape the brief's in-game assertion specifies; the
  below-floor braces are not replicated (see `## Gaps`).
  **Superseded by slice 19 (0.2.16):** the above-floor beam is removed and the braces now hang
  below the floor (`runtime::below_floor_brace_cells`); see the slice-19 section at the end of
  this file for the corrected derivation and the remaining normalization deviations.

### TDD

Red first (`evidence/bettermineshafts/hanging-red.log`, remote runner, exit 101):
`hanging_supports_span_between_the_leg_lines_and_never_on_them ... FAILED — Edge: no hanging supports`.
The test asserts, for both variants, that every cell is strictly between that variant's leg
columns, at beam height above the floor, at stations `[1, 8, 15, 22]`, spanning the whole gap,
and that the edge beam is wider than the inner one. Green: **35 passed, 0 failed** (`hanging-green.log`,
and again in the ladder).

### Verification (this job, 2026-12-10; compiles forwarded to the remote machine, `BUILD_LOCAL` unset)

| Check | Evidence |
|---|---|
| `cargo test --offline` | **35 passed, 0 failed** (one new test) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **74,355 B**, SHA-256 `94805d808d3a7447605f6cfb30555c7b9c7a962a98b176c1b49b8f90332ef8b9`, **42 entries**, version **0.2.4** |
| `cargo horizon-mod check` | exit 0: `native-mod, format native-1/11cd4438…/e59da909…, for 26.3` |
| `cargo horizon-mod fits --build 11cd443` | exit 0: `11cd443 made for` (remote-forwarded; `tools/check.sh`'s stale `0b14f8a` pin fixed to `11cd443`) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| ladder log | `evidence/bettermineshafts/repin-11cd443/sdk-ladder.log` (`CHECK_EXIT:0`) |
| e2e default (legs A–H) | **PASS + `E2E EXIT:0`** (`e2e-hanging-default.log`): corridor 1 `[1023,21,1046]..[1031,28,1069]` facing south, legs edge at `[1024, 1030]`; at beam y=26 (floor+5): **31 fence cells strictly between the legs, 0 on the leg columns, station row 5/5**; `ctl block 1025 26 1054 -> minecraft:oak_fence` |
| e2e `SELFTEST=4` | **FAIL + `E2E EXIT:1`** (`e2e-hanging-selftest4.log`): 29 cells vs demanded 100000 — `FAIL: no 100000-cell hanging beam between the leg lines: 29` (first capture of this log was truncated by its tee at leg D; re-run reproduced the same FAIL) |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-hanging-control.log`): id refused, `minecraft:oak_fence=0` in the site column |
| `check-e2e-logs.py bettermineshafts --strict` | exit 0 (see gates below) |
| `check-slice.py bettermineshafts --strict` | exit 0 — was failing (see hollow-level fix) |

**Screenshot (vision check).** `evidence/bettermineshafts-e2e/beam-screenshot.png` (offscreen leg,
night vision, player three blocks north of the beam row): the frame shows the corridor interior
looking south — plank floor/walls ahead, terrain stone at the sides — with the pale oak-fence beam
row visible at bottom-centre, partly behind the chat overlay that prints the corridor lines. That
observation agrees with the parsed count (31 cells between the legs at y=26, 0 on them) and the
`ctl block` read-back at 1025 26 1054; the parsed counts remain the evidence, the image is the
independent look.

### The hollow level, fixed

`check-slice.py` failed with *"no e2e log ending PASS + EXIT:0"* even though slice 6's default log
ended `PASS`/`EXIT:0`: it reads only the last **12** non-empty lines of each `repin-11cd443/e2e-*.log`,
and the old ten-line PASS block plus `E2E EXIT`/`EXIT`/`build-slot: released` pushed the `PASS:`
line to 13th-from-last. Fix, in the port's own harness: the final PASS now prints in four lines
(leg H included), so `PASS:` sits inside the tail window of every default log this slice produced;
the new logs and `sdk-ladder.log` landed in `repin-11cd443/`. Both gates exit 0 (below).

### Changelog — 0.2.4

- **New:** the corridor legs' hanging supports — a support-block beam hung between the two leg
  lines at the vault's spring line, every seven blocks along the segment, for both the `edge` and
  `inner` variants (`pieces::corridor_legs` + `runtime::hanging_support_cells`).
- **Fixed (harness):** the e2e PASS tail and `tools/check.sh`'s fits pin (0b14f8a → 11cd443), so
  `check-slice.py --strict` sees the PASS verdict again.
- **Known gaps** unchanged: turns, layered intersections 4/5, ore deposits, zombie-villager rooms;
  surface tunnel; biome decorations; minecarts/chests/furnaces; vanilla mineshafts still generate.
  Upstream's below-floor leg braces are not replicated (deviation above).

### Coverage rows updated

| Family | State |
|---|---|
| **corridor legs + hanging supports (`edge`/`inner`)** | tested — leg H: full beam row strictly between the printed leg columns at floor+5, none on them, one cell read back with `ctl block`; `SELFTEST=4` counterfactual FAIL; unit test `hanging_supports_span_between_the_leg_lines_and_never_on_them` |
| turns, layered intersections 4/5, ore deposits, zombie-villager room | not ported — still the next families |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| surface tunnel | not ported — `VerticalEntrance.determineDirection:300-361` |
| minecarts, chests, furnaces, barrels | not ported — needs `block_entity`/`entity` payloads |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**Upstream's 9-segment branch bound**, from slice 6's `## Next slice` item 2: *"upstream allows 9
and turns — the port keeps its 3-segment bound"* (`MAX_BRANCH_SEGMENTS = 3` against
`SMALL_SHAFT_PIECE_CHAIN_LENGTH = 9` in `BetterMineshaftGenerator`), *"which needs `MAX_PIECES`
raised and its own test"*. It fits the `content`/`deep` tier (same `runtime::assemble` chain logic,
no new API).

The fail-capable assertions: (unit) a seed sweep over `assemble` finds a single branch run of
length ≥ 7 contiguous segments with only stair pieces moving it +4 — a cap of 3 fails that by
construction; (in game) place `bettermineshafts:mineshaft_oak` across the forceloaded chunks and
assert `/bettermineshafts last <chunk>` reports a start whose branch+stairs piece count exceeds
what two 3-capped runs plus the corridor's own rolls can explain for that start's readout — or,
more directly, scan a placed start's branch boxes for a contiguous run of ≥ 4 branch/stair pieces
sharing a base height band. `SELFTEST=5` demanding an impossible count keeps the leg red-capable.

After that: turns (`SmallTunnelTurn`, needs `TurnDirection` in the saved tag), layered
intersections 4/5, ore deposits and the zombie-villager room with their entities; the biome
decorations stay `blocked(no-biome-or-feature-placement)`.

## Slice 8 — upstream's 9-segment branch bound (0.2.5), 2026-12-10

**Taken from slice 7's `## Next slice` above** (quoted there): *"upstream allows 9 and turns — the
port keeps its 3-segment bound"*, needing `MAX_PIECES` raised. Version **0.2.4 → 0.2.5** at the
unchanged pin `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins `e59da909…`), `content`/`deep`,
LGPL-3.0-only rank 1.

### The two governors (cited, measured before the fix)

- **Upstream:** `smallShaftPieceChainLength = 9` (`ConfigModule.java:36`, shallow clone of
  `YUNGs-Better-Mineshafts@1.21.1` at `255d1367fb3260ad44e150701a951c08be6f8c83`, deleted after).
  `generateAndAddSmallTunnelPiece` places an end-of-chain piece (ore deposit or zombie-villager
  room) once `chainLength > 9 - 2` (`BetterMineshaftGenerator.java:35`), so a chain is eight
  tunnel/stair/turn/intersection pieces plus the end piece — nine segments. Stairs require
  `chainLength < 9 - 2` (`:71`) so a stair is never the last regular piece.
- **Port (before):** `SMALL_SHAFT_PIECE_CHAIN_LENGTH = 9` already existed (`src/runtime.rs:41`)
  but governed nothing; the loop read `MAX_BRANCH_SEGMENTS = 3` (`:65`), which is what truncated
  every run. `MAX_PIECES = 32` (`:63`) was the second governor: the worst legitimate assembly at
  the upstream bound is 1 entrance + 4 corridors + 4×9 branch pieces + 4 rooms = **45**, so 32
  could also truncate a start upstream generates.

### TDD

Red first (`evidence/bettermineshafts/branch-red.log`, remote runner, exit 101):
`a_seed_sweep_finds_a_contiguous_branch_run_at_the_upstream_bound` sweeps seeds 0..200 over
`assemble` and demands one contiguous branch/stair run of ≥ 7 segments (adjacent along the facing
axis; only a stair moves it, +4): *"no seed in 0..200 found a contiguous branch run of >= 7
segments (best 3 at seed 4, cap 3)"* — the 3-cap failing by construction. Green after the fix:
**36 passed, 0 failed** (`branch-ladder.log`).

### What changed

- **`MAX_BRANCH_SEGMENTS = SMALL_SHAFT_PIECE_CHAIN_LENGTH as usize` (= 9)** — the port's governor
  is now upstream's constant, not an independent 3. **`MAX_PIECES = 1 + 4 + 4 * 9 + 4` (= 45)**,
  the worst legitimate assembly, so the budget never truncates a generable start.
- **`/bettermineshafts last` prints every branch box** beside the stair boxes, in assembly order
  (`src/support.rs::lines_for_start`): `branch {index} box […]..[…] facing …`. A run now reads
  top-to-bottom in the readout, which is what leg I parses.
- **Pinned summaries moved** because longer runs consume more draws: probe seed 1274 is now
  `15 pieces (entrance 1, corridor 3, branch 5, stairs 4, room 2)` and seed 320 is
  `15 pieces (entrance 1, corridor 4, branch 8, stairs 1, room 1)`; both tests re-pinned to the
  measured values. No other generation rule changed.

**Deviation recorded:** upstream's nine are eight regular pieces plus the end-of-chain piece
(ore deposit / zombie-villager room), and turns/intersections may sit mid-chain. The port has
none of those kinds yet, so its nine segments are all branch/stair pieces and the run never
turns. The bound is upstream's; the composition is still the port's simplification (see Gaps).

### Verification (this job, 2026-12-10; `BUILD_LOCAL` unset, compiles remote-forwarded)

| Check | Evidence |
|---|---|
| `cargo test --offline` | **36 passed, 0 failed** (one new test; red in `branch-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **75,201 B**, SHA-256 `587f7d0145ac67061b45dd7a2afc0df717539f1f6ed05cd57f2c850742abdbb8`, **42 entries**, version **0.2.5** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| ladder log | `evidence/bettermineshafts/branch-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| e2e default (legs A–I) | **PASS + `E2E EXIT:0`** (`e2e-branch-default.log`): leg I found **8 contiguous branch segments at one band y=−39** at chunk 61,67 (`14 pieces … branch 8, stairs 1`), scanned its union box `[1040,-39,1010]..[1044,-31,1070]` — `oak_planks=623 rail=26 powered_rail=1` — and read back `minecraft:rail[shape=north_south]` at 1042 −38 1015 |
| e2e `SELFTEST=5` | **FAIL + `E2E EXIT:1`** (`e2e-branch-selftest5.log`): demanded 100000 segments; best over chunks 57..71 was **9 at one band** (chunk 64,67, y=−38) — `FAIL: no placed start showed a 100000-segment branch run … (best 9)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-branch-control.log`): id refused, ladder/rail/planks/ice/fence all 0 |
| prior legs | A–H green in the same default run (probe readout, ice palette, stair rail, room bricks/decorations, hanging beam all re-asserted) |

No screenshot was taken this slice: the claim is about piece boxes and scanned counts, and the
parsed `ctl blocks` numbers are the evidence (stated per the vision ruling — no rendered output
is claimed).

### Changelog — 0.2.5

- **New:** upstream's 9-segment branch bound — branch runs now chain up to
  `smallShaftPieceChainLength = 9` segments (`MAX_BRANCH_SEGMENTS` derives from it;
  `MAX_PIECES` raised 32 → 45 so the budget cannot truncate a generable start).
- **New:** `/bettermineshafts last` prints every branch piece's box in chain order.
- **Known gaps** unchanged: turns (mid-chain direction changes), layered intersections 4/5, ore
  deposits and zombie-villager rooms (upstream's end-of-chain pieces), surface tunnel, biome
  decorations; minecarts/chests/furnaces; vanilla mineshafts still generate.

### Coverage rows updated

| Family | State |
|---|---|
| **branch chain length (9-segment bound)** | tested — unit seed sweep (≥7 contiguous, red at cap 3); leg I: 8-segment same-band run parsed from `/bettermineshafts last` and scanned with `ctl blocks`, `SELFTEST=5` counterfactual FAIL (best 9 seen) |
| turns, layered intersections 4/5, ore deposits, zombie-villager room | not ported — still the next families (they are also upstream's chain-end pieces) |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| surface tunnel | not ported — `VerticalEntrance.determineDirection:300-361` |
| minecarts, chests, furnaces, barrels | not ported — needs `block_entity`/`entity` payloads |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review,rust-port

## Next slice

**Turns mid-chain** (`SmallTunnelTurn`, `BetterMineshaftGenerator.java:79-86`: `rand >= 70 &&
chainLength > 2` places a turn that changes the run's direction — with the 9-segment bound now in
place, a turn is the remaining piece that makes a long run a *path* instead of a straight line).
It fits the `content`/`deep` tier: one new `PieceKind` + writer in `src/pieces.rs`, a
`TurnDirection`-style field in the saved tag (the loader's clamped-span checks cover new fields
the way they cover `depth`/`openings`), and a `turn` readout line in `/bettermineshafts last`
beside the branch/stair lines. No new API.

The fail-capable assertions: (unit) a seed sweep finds a branch run containing a turn whose
following segment continues along the *new* facing, contiguous and at the same band (only stairs
move height); (in game) place `bettermineshafts:mineshaft_oak` across the forceloaded chunks,
parse the turn's box from `/bettermineshafts last <chunk>`, scan it with `ctl blocks` for the
turn piece's floor/rail blocks and read one cell back at its own coordinate. `SELFTEST=6`
demanding an impossible turn count keeps the leg red-capable.

After that: layered intersections 4/5, ore deposits and the zombie-villager room (upstream's
chain-end pieces at `chainLength > 9 - 2`) with their entities; the biome decorations stay
`blocked(no-biome-or-feature-placement)`.

## Slice 9 — mid-chain turns (`SmallTunnelTurn`, 0.2.6), 2026-12-10

**Taken from slice 8's `## Next slice` above** (quoted there): *"**Turns mid-chain**
(`SmallTunnelTurn`, `BetterMineshaftGenerator.java:79-86` …) — one new `PieceKind` + writer, a
turn-direction field in the saved tag, and a `turn` readout line in `/bettermineshafts last`"*.
Version **0.2.5 → 0.2.6** at the unchanged pin `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`
(mixins `e59da909…`), `content`/`deep`, LGPL-3.0-only rank 1.

### Upstream (cited, shallow clone `YUNGs-Better-Mineshafts@1.21.1`
`255d1367fb3260ad44e150701a951c08be6f8c83`, deleted after)

- `SmallTunnelTurn.java:43-46` — 5×5×5 (`SECONDARY/Y/MAIN_AXIS_LEN = 5`).
- `:26-40` — `TurnDirection { LEFT(0), RIGHT(1) }`; `:57-61` — chosen by
  `randomSource.nextBoolean() ? LEFT : RIGHT`; `:63-67` — saved as int `TurnDirection`.
- `:80-102` (`addChildren`) — the next segment continues along
  `getCounterClockWise()` (LEFT) / `getClockWise()` (RIGHT) from the turn box's exit face.
- `:105-140` (`postProcess`) — randomized shell/floor, interior carve `1..3 × 1..3 × 0..3`,
  deterministic rails: entry at local `[2,1,0..1]`, corner at `[2,1,2]`, exit rails toward
  the turned side (`:142-154`).
- `BetterMineshaftGenerator.java:71-86` — roll order: stairs `>= 80`, then turn
  `rand >= 70 && chainLength > 2`. (Intersections at `>= 90`/`>= 60` are the port's recorded
  gaps; the stairs branch keeps the port's existing precedence over `>= 90`.)

### Port chain writers (cited)

- `src/runtime.rs::assemble` — the branch loop now draws the roll once per segment:
  stairs `>= 80`, else turn `>= 70 && chain > 2 && chain + 1 < MAX_BRANCH_SEGMENTS`, else
  branch. A turn draws one extra boolean (`Roll::next_bool`, upstream's `nextBoolean`).
  `post_turn_near` places the successor one block past the turn box's exit face,
  centred on the turn box along the incoming axis, so a 5-wide successor aligns.
- `src/pieces.rs::write_turn` — patch shell, floor randomizer, interior carve to local
  z=3 (far wall stays), exit wall opened on the turned side and floored, deterministic
  rails (entry flat along incoming, curved corner, exit flat along exit), bounded vines.
- `src/support.rs::lines_for_start` — a `turn` line beside branch/stair:
  `turn {index} box […]..[…] facing {incoming} turn {left|right} exits {exit}`.

**Deviation (successor guard):** upstream's turn has no last-segment guard because the
segment after it is the end-of-chain piece (`chainLength > 9 - 2`); the port's nine
segments are all tunnel pieces, so `chain + 1 < 9` keeps a turn from ending a run with
no continuing segment. Recorded here; the end-of-chain pieces remain a gap.

### Upstream defect fixed (adopted)

**Every turn corner was `SOUTH_WEST`/`SOUTH_EAST` with `EAST_WEST` exit rails.**
`SmallTunnelTurn.generateLeftTurn/generateRightTurn` (`:142-154`) hard-code those shapes
whatever the piece's facing (the `generateLeft/RightTurn` choice itself swaps by
direction), so for most facings the corner joins the wrong arms and the exit rail runs
perpendicular to its passage — the same defect class as the stair rails (slice 3).

- **What the port does instead:** `runtime::turn_corner_shape(incoming, exit)` joins the
  entry arm (opposite the incoming facing) to the exit arm, and the exit rails are flat
  along the exit facing. All eight combinations are pinned by
  `the_turn_corner_rail_joins_the_entry_arm_to_the_exit_arm`.
- **What a user notices:** a turn's rails connect entry to exit on every facing (in game:
  `shape=south_west` for an east→south turn, leg J below).
- **Worth an upstream report?** Yes, same shape as the stair one; not filed (campaign rule).

### Saved tag (backward-readable, measured)

`PieceSpec.turn: Option<TurnDirection>`; only turn pieces write the `turn` string field
(`left`/`right`) beside `kind`/`facing`/`depth`. `piece_from_tag` reads a missing field
as `None` — a piece saved before 0.2.6 still loads — and a present-but-unknown value is
a typed `StructureError`, never a default. Test:
`a_saved_turn_reads_its_direction_back_and_an_old_save_without_one_still_loads`
(round-trip, old shape without the key, unknown value refuses).

### TDD

Red first (`evidence/bettermineshafts/turn-red.log`, remote runner, exit 101):
`a_seed_sweep_finds_a_post_turn_segment_continuing_along_the_new_facing` — seeds 0..200
demanding a turn whose following segment faces the new direction, contiguous on the exit
axis at the same band: *"no seed in 0..200 placed a turn followed by a continuing
segment"*. Green after the implementation: **40 passed, 0 failed** (four new tests:
the seed sweep, the corner-shape table, the saved-turn round-trip/old-save test, the
turn readout line). The two older run tests were generalised to treat a turn as a chain
segment (heading after a turn is its exit facing; only a stair lifts the run), which is
upstream's chain accounting.

**Pinned summaries moved** because a turn consumes one extra draw: the probe is now
`24 pieces (entrance 1, corridor 4, branch 11, stairs 6, turns 1, room 1)` (was 15);
seed 320 is unchanged apart from the new `turns 0` field:
`15 pieces (entrance 1, corridor 4, branch 8, stairs 1, turns 0, room 1)`.

### Verification (this job, 2026-12-10; `BUILD_LOCAL` unset, compiles remote-forwarded)

| Check | Evidence |
|---|---|
| `cargo test --offline` | **40 passed, 0 failed** (red in `turn-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **79,870 B**, SHA-256 `914df5d9de40f58dce8f17c03e0d63cfbb9768b1c96d4a2cf3348136c14f5a95`, **42 entries**, version **0.2.6** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`; on the remote runner `fits` needs `HORIZON_SDK_BASE=…/ports/_shared/sdk/11cd443/channel` inside the command — without it the remote answers "no SDK release for a build starting 11cd443") |
| `tools/carry_proof.py` | PASS — 34 files identical |
| ladder log | `evidence/bettermineshafts/turn-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| e2e default (legs A–J) | **PASS + `E2E EXIT:0`** (`e2e-turn-default.log`): leg J found a turn at chunk 62,63 (`14 pieces … turns 1`), facing east exits south; turn box `[1037,22,1096]..[1041,26,1100]` held **1 curved rail, `shape=south_west` at 1039 23 1098**; post-turn box `[1037,22,1101]..[1041,26,1108]` facing south: **oak_planks=65 rail=5**, and `ctl block 1039 23 1103 -> minecraft:rail` inside it |
| e2e `SELFTEST=6` | **FAIL + `E2E EXIT:1`** (`e2e-turn-selftest6.log`): demanded 100000 turn junctions; full sweep found **47** — `FAIL: no placed start showed a 100000 turn junction continuing along its exit facing (found 47)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-turn-control.log`): id refused, ladder/rail/planks/ice/fence all 0 |
| prior legs | A–I green in the same default run (probe readout with the new pinned summary, ice palette, stair rail, room bricks/decorations, hanging beam, branch run all re-asserted) |

No screenshot was taken this slice: the claim is about piece boxes and scanned counts,
and the parsed `ctl blocks` numbers are the evidence (stated per the vision ruling —
no rendered output is claimed).

**Harness defect fixed while gating:** the first default run's leg J found 0 junctions
over ~225 placements. Root cause was in the leg's own parser, not the mod: contiguity
was tested against the turn box's extent on its *incoming* axis instead of the *exit*
axis. Fixed to use the turn box's `px/pz` extent on the exit axis and verified offline
against a synthetic readout (`FOUND=1`) before the rerun; the failing capture was
overwritten by the successful rerun at the same evidence path.

### Changelog — 0.2.6

- **New:** mid-chain turns (`SmallTunnelTurn`) — a 5×5×5 `Turn` piece placed by the
  branch chain's roll (`>= 70`, past segment 3), leaving the run along the turned
  facing with deterministic entry/corner/exit rails; the corner shape follows the
  piece's facings (upstream-defect fix above).
- **New:** the turn direction is saved per piece (`turn` field; old saves without it
  still load) and `/bettermineshafts last` prints a `turn … exits …` line per turn.
- **Known gaps** unchanged apart from turns: layered intersections 4/5, ore deposits
  and zombie-villager rooms (upstream's end-of-chain pieces), surface tunnel, biome
  decorations; minecarts/chests/furnaces; vanilla mineshafts still generate.

### Coverage rows updated

| Family | State |
|---|---|
| **turns mid-chain (`SmallTunnelTurn`)** | tested — unit seed sweep (post-turn segment continues along the new facing, contiguous, same band; red before the writer); leg J: turn box parsed from `/bettermineshafts last`, curved corner rail read back with its expected shape, post-turn box scanned (`oak_planks=65 rail=5`) and one cell read back with `ctl block`; `SELFTEST=6` counterfactual FAIL (47 junctions seen vs 100000 demanded) |
| layered intersections 4/5, ore deposits, zombie-villager room | not ported — still the next families (they are also upstream's chain-end pieces) |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| surface tunnel | not ported — `VerticalEntrance.determineDirection:300-361` |
| minecarts, chests, furnaces, barrels | not ported — needs `block_entity`/`entity` payloads |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**Layered intersections 4/5** (`LayeredIntersection4.java` 7×9×7, `LayeredIntersection5`
likewise; roll table `BetterMineshaftGenerator.java:63-70` `rand >= 90 && chainLength > 2 &&
chainLength < 9 - 2` for I4, `:87-94` `rand >= 60` for I5) — the remaining mid-chain piece
kinds. They fit the `content`/`deep` tier but need one generalisation first: upstream's
`addChildren` spawns *three* continuations from one intersection (straight plus both
sides, at `minY + 3`), while the port's branch run is a single linear chain — so the
slice is: replace the linear run loop with a pending-segment worklist in
`runtime::assemble`, add `PieceKind::Intersection4` (then 5) + writer, unchanged saved
tag (no new fields), and a readout line per intersection.

The fail-capable assertions: (unit) a seed sweep finds a run containing an intersection
whose three continuations are each contiguous with the intersection box (straight along
its facing, sides along theirs, `+3` band) and the run's total segment count stays
within the 9-segment bound counting continuations; (in game) parse the intersection's
box from `/bettermineshafts last`, scan it and one side continuation's box with
`ctl blocks` for the intersection's carved crossing and the continuation's
planks/rails, read one cell back at its own coordinate. `SELFTEST=7` demanding an
impossible intersection count keeps the leg red-capable.

After that: ore deposits and the zombie-villager room (upstream's end-of-chain pieces
at `chainLength > 9 - 2`) with their entities; the biome decorations stay
`blocked(no-biome-or-feature-placement)`.

## Slice 10 — layered intersection 4 and the pending-segment worklist (0.2.7), 2026-12-10

**Taken from slice 9's `## Next slice` above** (quoted there): *"Layered intersections 4/5 …
replace the linear run loop with a pending-segment worklist in `runtime::assemble`, add
`PieceKind::Intersection4` (then 5) + writer, unchanged saved tag (no new fields), and a
readout line per intersection."* One kind this slice (I4 first, per the brief). Version
**0.2.6 → 0.2.7** at the unchanged pin `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`
(mixins `e59da909…`), `content`/`deep`, LGPL-3.0-only rank 1.

### Upstream (cited, shallow clone `YUNG-GANG/YUNGs-Better-Mineshafts@1.21.1`
`255d1367fb3260ad44e150701a951c08be6f8c83`, deleted after citing)

- `LayeredIntersection4.java:26-33` — 7×9×7 (`SECONDARY/Y/MAIN_AXIS_LEN`).
- `:49-81` (`determineBoxPosition`) — the box starts at `y - 3`, so the piece sits
  three blocks below the floor it is entered at.
- `:84-112` (`addChildren`) — three continuations per facing (e.g. north at
  `:93-95`): straight along its facing and one down each side, every one spawned
  at `minY + 3` with the intersection's own `genDepth`.
- `:115-171` (`postProcess`) — main-randomized shell, floor randomizer, the
  crossing carves (`:123-126`), walking sides (`:129-136`), solid-under-rail
  cells (`:139-145`), a dipping bottom rail run (`:148-154`), top wood
  (`:157-159`), a side-to-side top rail run (`:162-166`), vines; biome
  decorations dropped (existing gap).
- `BetterMineshaftGenerator.java:63-70` — the I4 roll: `rand >= 90 && chainLength > 2 &&
  chainLength < smallShaftPieceChainLength - 2`, checked **before** stairs
  (`:71-78`), then turn (`:79-86`).

### Port chain assembly before (cited)

`src/runtime.rs::assemble` ran the branch run as a `for chain in 0..MAX_BRANCH_SEGMENTS`
linear loop: one roll per segment, stairs `>= 80` (which therefore shadowed `>= 90`),
turn `>= 70 && chain > 2 && chain + 1 < 9`, successor placed from the segment's own
near point (a stair's successor four higher via `branch_floor`, a turn's via
`post_turn_near`).

### The worklist design (minimal, semantics preserved)

- **Pending segments, breadth-first.** `PendingSegment { near, facing, chain, first,
  reserved }` (memory only; never saved) in a `VecDeque`. A straight/stair/turn
  segment enqueues its one successor exactly as before (same near-point maths,
  same turn extra draw, stair `+4`); an intersection enqueues three
  (`intersection_continuations`: straight and both sides, each one block past
  the intersection box on its own axis, centred on the box along the other
  axis, at `box.minY + 3`). With no intersection queued there is one pending
  segment at a time, so slices 7–9 draw order is unchanged. A segment whose box
  collides spawns nothing (upstream's null box); queued siblings still place.
- **The 9 bound counts the run's total.** `run_segments` counts every placed
  run segment, continuations included, and never exceeds
  `MAX_BRANCH_SEGMENTS` (= 9). An intersection is only rolled when
  `run_segments + reserved + 4 <= 9` — itself plus its three continuations —
  where `reserved` counts queued intersection continuations whose slots are
  already promised, so breadth-first siblings cannot spend a continuation's
  slot before it places. This is stricter than upstream's depth-only bound
  (upstream bounds `genDepth`, and its tree can exceed nine pieces in all);
  it is the bound slice 8's semantics and the brief's *"total … counting
  continuations"* already state, and it keeps `MAX_PIECES`' worst case
  (1 + 4 + 4×9 + 4) exact.
- **Roll order restored.** Intersection `>= 90` is now checked before stairs,
  as upstream's `else if` chain (`:63-78`) does; when its guards fail the roll
  falls through to stairs/turn/branch unchanged. This supersedes slice 9's
  recorded deviation (stairs keeping precedence over `>= 90` because
  intersections did not exist yet).
- **Backward saved-tag compatibility (explicit).** No new saved fields: an
  intersection piece saves exactly the old keys (`kind=intersection4`,
  `facing`, `depth`, `openings` when present, `palette`, plus the engine's
  `BB`); its writer needs only kind/facing/box. `piece_from_tag` reads such a
  tag with `turn: None`, and every pre-0.2.7 tag (no `intersection4` kind
  possible, `turn` absent on non-turns) still loads. Test:
  `a_saved_intersection4_loads_from_the_old_tag_shape_with_no_new_fields`.
  The converse direction: an old binary meeting an `intersection4` tag refuses
  it as an unknown kind (typed `StructureError`), never a misload — kind was
  always a closed string set.

### Upstream defect fixed (adopted)

**Every intersection rail was shaped for one orientation.** The bottom run sets
`ASCENDING_SOUTH` then `ASCENDING_NORTH` and the top run `EAST_WEST`/
`ASCENDING_EAST`/`ASCENDING_WEST` (`LayeredIntersection4.java:148-166`) whatever
the piece's facing — the same defect class as the stair (slice 3) and turn
(slice 9) rails. The port derives the shapes from the piece's facings: the
bottom run descends toward the dip and climbs out along the facing, the top run
rises from each side toward the middle along the secondary axis
(`pieces::write_intersection4`). Worth an upstream report? Yes, same shape; not
filed (campaign rule).

### TDD

Red first (`evidence/bettermineshafts/intersection-red.log`, remote runner, exit 101):
`a_seed_sweep_finds_an_intersection_whose_three_continuations_are_contiguous` —
seeds 0..1000 demanding an intersection (7×9×7) whose straight and both side
continuations each start one block past its box at `minY + 3`, with every run's
total within 9: *"no seed in 0..1000 placed an intersection with three
contiguous continuations"*. Green after the worklist: **43 passed, 0 failed**
(three new tests: the sweep, the saved-tag shape, the readout line). The three
older linear-run tests (stair continuation, every-run contiguity, the ≥7 sweep,
the post-turn sweep) were generalised from list adjacency to geometric
successor search (`is_successor_of`), because a run is now a tree — each
segment must still be some earlier segment's successor at its exit floor.

**Pinned summaries moved** because `>= 90` now places intersections and the
summary names them: probe seed 1274 is now
`17 pieces (entrance 1, corridor 4, branch 6, stairs 3, turns 1, intersections 1, room 1)`
(was 24); seed 320 is unchanged apart from the new `intersections 0` field.

### Verification (this job, 2026-12-10; `BUILD_LOCAL` unset, compiles remote-forwarded)

| Check | Evidence |
|---|---|
| `cargo test --offline` | **43 passed, 0 failed** (red in `intersection-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **84,065 B**, SHA-256 `438d752fa36f2b502405cc6dc92c79b00601aea9142d163e4452d3f7aacb2389`, **42 entries**, version **0.2.7** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`; on the remote runner `fits` needs `HORIZON_SDK_BASE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite/ports/_shared/sdk/11cd443/channel` inside the command — the runner rewrites it) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| ladder log | `evidence/bettermineshafts/intersection-ladder.log` (`CHECK_EXIT:0`) |
| e2e default (legs A–K) | **PASS + `E2E EXIT:0`** (`e2e-intersection-default.log`): leg K found a complete intersection at chunk 57,59 (`14 pieces … intersections 1`), facing north; box `[975,-2,912]..[981,6,918]` scanned `oak_planks=223 rail=7`, `ctl block 975 -2 912 -> minecraft:oak_planks`; side continuation box `[982,1,913]..[986,9,917]` facing east scanned `oak_planks=51 rail=3`, `ctl block 983 3 915 -> minecraft:rail`. The inner 61..67 sweep found none complete, so the leg widened to 57..71 as designed |
| e2e `SELFTEST=7` | **FAIL + `E2E EXIT:1`** (`e2e-intersection-selftest7.log`): demanded 100000 complete intersections; both sweeps found **7** — `FAIL: no placed start showed a 100000 complete intersection (found 7)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-intersection-control.log`): id refused, ladder/rail/planks/ice/fence/iron-bars/crafting-table all 0 |
| prior legs | A–J green in the same default run (probe readout `17 pieces … intersections 1`, ice palette, stair rail, room bricks/decorations, hanging beam, branch run, turn corner all re-asserted) |

No screenshot was taken this slice: the claim is about piece boxes and scanned
counts, and the parsed `ctl blocks` numbers are the evidence (stated per the
vision ruling — no rendered output is claimed).

**Harness defect fixed while gating:** the first default run's leg K placed at
bogus coordinates (`chunk 63,1047`). Root cause was in the leg's own parser,
not the mod: `analyse_intersection_last` assigned `cx1/cz1…` without `local`,
and bash's dynamic scoping overwrote the sweep caller's chunk bounds. Fixed
by declaring them local, verified offline against a synthetic readout
(`FOUND=1`, bounds preserved) before the rerun; the killed first capture was
overwritten by the successful rerun at the same evidence path.

### Changelog — 0.2.7

- **New:** layered intersection 4 (`LayeredIntersection4`) — a 7×9×7 crossing
  placed by the branch roll (`>= 90`, past segment 3, before the end-of-chain
  guard), sitting three below its entry floor and spawning three continuations
  (straight and both sides at `minY + 3`); carved two-level crossing, walking
  sides, dipping bottom rails and a side-to-side top rail run whose shapes
  follow the piece's facings (upstream-defect fix above).
- **New:** the branch run is a pending-segment worklist (breadth-first,
  continuations reserve their slots in the 9-segment total); a linear run
  draws exactly as before. `/bettermineshafts last` prints an
  `intersection … facing …` line per intersection, and the summary counts
  `intersections N`. No new saved fields.
- **Known gaps** unchanged apart from I4: layered intersection 5, ore deposits
  and zombie-villager rooms (upstream's end-of-chain pieces), surface tunnel,
  biome decorations; minecarts/chests/furnaces; vanilla mineshafts still generate.

### Coverage rows updated

| Family | State |
|---|---|
| **layered intersection 4 (`LayeredIntersection4`)** | tested — unit seed sweep (three continuations contiguous at `+3`, run total ≤ 9; red before the worklist); leg K: intersection box parsed from `/bettermineshafts last`, scanned with `ctl blocks`, one side continuation scanned, cells read back with `ctl block`; `SELFTEST=7` counterfactual FAIL |
| layered intersection 5, ore deposits, zombie-villager room | not ported — still the next families |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| surface tunnel | not ported — `VerticalEntrance.determineDirection:300-361` |
| minecarts, chests, furnaces, barrels | not ported — needs `block_entity`/`entity` payloads |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Next slice

**Layered intersection 5** (`LayeredIntersection5.java` 5×10×5; roll
`BetterMineshaftGenerator.java:87-94` `rand >= 60 && chainLength > 2 &&
chainLength < 9 - 2`, after the turn branch) — the last mid-chain kind. The
worklist already generalises: I5 spawns **four** continuations (both sides at
`minY` and at `minY + 5`, `:90-93` for north/south), so it needs the same
reserved-slot accounting with four slots (itself + 4 ≤ run total), a
`PieceKind::Intersection5` + two-floor writer (ladder between floors,
`:139-141`), and an `intersection5` readout line. It fits `content`/`deep`,
no new API, no new saved fields.

The fail-capable assertions: (unit) a seed sweep finds an intersection5 whose
four continuations are each contiguous with its box — sides at both bands
(`minY` and `minY + 5`) — within the 9-segment total counting continuations;
(in game) parse its box from `/bettermineshafts last`, scan it and one upper
continuation with `ctl blocks`, read one cell back at its own coordinate.
`SELFTEST=8` demanding an impossible intersection5 count keeps the leg
red-capable.

After that: ore deposits and the zombie-villager room (upstream's end-of-chain
pieces at `chainLength > 9 - 2`, `BetterMineshaftGenerator.java:34-60`) with
their entities; the biome decorations stay
`blocked(no-biome-or-feature-placement)`.

## Slice 11 — layered intersection 5, the last mid-chain kind (0.2.8), 2026-12-10

**Taken from slice 10's `## Next slice` above** (quoted there): *"Layered
intersection 5 (`LayeredIntersection5.java` 5×10×5; roll
`BetterMineshaftGenerator.java:87-94` `rand >= 60 && chainLength > 2 &&
chainLength < 9 - 2`, after the turn branch) — the last mid-chain kind."*
Version **0.2.7 → 0.2.8** at the unchanged pin
`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins `e59da909…`),
`content`/`deep`, LGPL-3.0-only rank 1.

### Upstream (cited, shallow clone `YUNG-GANG/YUNGs-Better-Mineshafts@1.21.1`
`255d1367fb3260ad44e150701a951c08be6f8c83`, deleted after citing)

- `LayeredIntersection5.java:26-33` — 5×10×5 (`SECONDARY/Y/MAIN_AXIS_LEN`).
- `:49-77` (`determineBoxPosition`) — the box starts at `y` itself: unlike
  intersection4's `y - 3`, an intersection5 is entered **at its own floor**.
- `:80-103` (`addChildren`) — **four** continuations and **no straight one**:
  down each side at `minY` and down each side again at `minY + 5`
  (north/south case `:90-93`, east/west `:97-100`), each at the
  intersection's `genDepth`.
- `:106-147` (`postProcess`) — main-randomized shell, floor randomizer, the
  two air fills (`:114-115`: lower interior to local z=3, far row at the upper
  level only), first-floor bottom and rails (`:118-126`), the second floor's
  slab at y=5 with its interior opened (`:129-131`), four leg-randomizer
  pillars (`:134-137`), the inter-floor ladder at local `[2, 1..5, 3]`
  (`:139-141`), biome decorations (dropped, existing gap), vines, and
  `generatePillarsOrChains` legs/chains (`:149-153`).
- `BetterMineshaftGenerator.java:87-94` — the I5 roll `rand >= 60 &&
  chainLength > 2 && chainLength < 9 - 2`, the **last** `else if` of the
  chain, after intersection4 (`:63-70`), stairs (`:71-78`) and turn
  (`:79-86`); its effective band is therefore 60–69.

### Port worklist (cited, before this slice)

`src/runtime.rs::assemble`'s pending-segment worklist (slice 10): an
intersection4 enqueues three reserved continuations and rolls only when
`run_segments + reserved + 4 <= 9`. Intersection5 is the same mechanism with
four: it rolls only when `run_segments + reserved + 5 <= 9` — **itself + 4 ≤
run total** — and enqueues both sides at `minY` and both sides at
`minY + 5` via `intersection5_continuations` (one block past the box on each
side axis, centred, as every worklist continuation is). It has no dip: its
lower continuations resume at the floor it was entered at. With no
intersection queued the draw order is unchanged, as slice 10 established.

**No new saved fields (proved):** an intersection5 piece saves exactly the
old keys (`kind=intersection5`, `facing`, `depth`, `openings` when present,
`palette`, plus the engine `BB`); its writer needs only kind/facing/box.
`piece_from_tag` loads that shape with `turn: None`; all pre-0.2.8 tags still
load. Test:
`a_saved_intersection5_loads_from_the_old_tag_shape_with_no_new_fields`
(the old-tag shape, 5×10×5 span). An old binary meeting `intersection5`
refuses it as a typed unknown-kind error, as with intersection4.

### Upstream defect fixed (adopted)

**The intersection5 rails and ladder were shaped for one orientation.** The
lower rails are hard-coded `NORTH_SOUTH` (centre line) and `EAST_WEST` (side
row) and the ladder is hard-coded `facing=SOUTH`
(`LayeredIntersection5.java:121-126`, `:140`) whatever the piece's facing —
the same defect class as the stair (slice 3), turn (slice 9) and
intersection4 (slice 10) rails. The port derives them from the piece's
facings: the centre run is flat along the facing, the side row flat across
it, and the ladder faces along the piece's facing as the entrance ladder
does (`pieces::write_intersection5`). Worth an upstream report? Yes, same
shape; not filed (campaign rule).

**Deviations recorded:** the chain-up half of `generatePillarsOrChains`
(`:149-153`) is not replicated — the port writes the pillars down from the
pillar columns, as the room and corridor writers do, and hangs no chains;
the continuation anchors are centred on the box (`exit_near`) where upstream
anchors at `minZ`/`maxZ` corners (`:90-93`) — the worklist's standing
abstraction, and contiguity on the exit axis at the right band is what the
unit sweep and leg L assert; the reserved-slot rule (itself + 4 ≤ 9) is
stricter than upstream's depth-only bound, as slice 10 recorded for
intersection4.

### TDD

Red first (`evidence/bettermineshafts/intersection5-red.log`, remote runner,
exit 101): two tests —
`a_seed_sweep_finds_an_intersection5_whose_four_continuations_are_contiguous_at_both_bands`
(seeds 0..2000 demanding a 5×10×5 intersection5 whose both-sides-at-`minY`
and both-sides-at-`minY+5` continuations each start one block past its box,
every run total ≤ 9: *"no seed in 0..2000 placed an intersection5 with four
contiguous continuations at both bands"*) and
`a_saved_intersection5_loads_from_the_old_tag_shape_with_no_new_fields`
(*"a saved piece has no kind"*). Green after the implementation: **46
passed, 0 failed** (three new tests: the sweep, the saved-tag shape, the
readout line). The older run tests were generalised to treat intersection5
as a run piece with four exits (`is_successor_of`, `is_run_piece`, the
intersection4 sweep's kind lists).

**Pinned summaries moved** because the summary now counts intersection5s and
seed 320 draws one segment of it: seed 320 is now
`15 pieces (entrance 1, corridor 4, branch 6, stairs 1, turns 1, intersections 0, intersections5 1, room 1)`
(was branch 8, turns 0, no `intersections5` field); the probe seed 1274 is
unchanged apart from the new field:
`17 pieces (entrance 1, corridor 4, branch 6, stairs 3, turns 1, intersections 1, intersections5 0, room 1)`.

### Verification (this job, 2026-12-10; `BUILD_LOCAL` unset, compiles remote-forwarded)

| Check | Evidence |
|---|---|
| `cargo test --offline` | **46 passed, 0 failed** (red in `intersection5-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 (first ladder failed on three fmt diffs; fixed and re-run) |
| `cargo horizon-mod build` (×2, `cmp` identical) | **86,270 B**, SHA-256 `5aaf8c7066d9a7012d580c3f295aa61e3dd9d0f11d8e09dacf4275769ca11bfe`, **42 entries**, version **0.2.8** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`; remote runner needs `HORIZON_SDK_BASE=…/ports/_shared/sdk/11cd443/channel` inside the command — the runner rewrites it) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| ladder log | `evidence/bettermineshafts/intersection5-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| `verify-sdk-package.py bettermineshafts` | **1/1** (86,270 B, runtime byte-identical, tests/clippy/check/fits, skills PASS) |
| e2e default (legs A–L) | **PASS + `E2E EXIT:0`** (`e2e-intersection5-default.log`): leg L found a complete intersection5 at chunk 61,67 (`14 pieces … intersections5 1`), facing north; box `[1040,-39,1042]..[1044,-30,1046]` scanned `oak_planks=60 ladder=5 rail=3`, `ctl block 1042 -38 1043 -> minecraft:ladder`; upper continuation box `[1045,-34,1042]..[1052,-30,1046]` facing east scanned `oak_planks=72 rail=5`, `ctl block 1045 -33 1044 -> minecraft:rail` |
| e2e `SELFTEST=8` | **FAIL + `E2E EXIT:1`** (`e2e-intersection5-selftest8.log`): demanded 100000 complete intersection5s; both sweeps found **4** — `FAIL: no placed start showed a 100000 complete intersection5 (found 4)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-intersection5-control.log`): id refused, ladder/rail/planks/ice/fence/iron-bars/crafting-table all 0 |
| prior legs | A–K green in the same default run (probe readout with the new pinned summary, ice palette, stair rail, room bricks/decorations, hanging beam, branch run, turn corner, intersection4 crossing all re-asserted) |

No screenshot was taken this slice: the claim is about piece boxes and
scanned counts, and the parsed `ctl blocks` numbers are the evidence (stated
per the vision ruling — no rendered output is claimed). Leg L's parser was
verified offline against a synthetic readout (`FOUND=1`; the incomplete
shape `NEG_FOUND=0`) before the game runs.

### Changelog — 0.2.8

- **New:** layered intersection 5 (`LayeredIntersection5`) — a 5×10×5
  two-floor crossing placed by the branch roll (`>= 60`, after the turn
  branch, past segment 3, before the end-of-chain guard), entered at its own
  floor and spawning four continuations (both sides at its floor and both
  sides five blocks up, no straight one); carved lower floor, upper-floor
  slab, leg-randomizer pillars, first-floor rails and an inter-floor ladder
  whose shapes follow the piece's facings (upstream-defect fix above).
- **New:** `/bettermineshafts last` prints an `intersection5 … facing …`
  line per intersection5, and the summary counts `intersections5 N`
  separately from `intersections N`. No new saved fields.
- **Known gaps** unchanged apart from I5 — now **all ten** piece kinds are
  built except the two end-of-chain pieces and the side-room dungeon: ore
  deposits and zombie-villager rooms (upstream's end-of-chain pieces),
  surface tunnel, biome decorations; minecarts/chests/furnaces; vanilla
  mineshafts still generate.

### Coverage rows updated

| Family | State |
|---|---|
| **layered intersection 5 (`LayeredIntersection5`)** | tested — unit seed sweep (four continuations contiguous at both bands `minY`/`minY+5`, run total ≤ 9 with itself+4 reserved; red before the kind existed); leg L: intersection5 box parsed from `/bettermineshafts last`, scanned with `ctl blocks` (planks + inter-floor ladder), ladder cell and one upper continuation read back with `ctl block`; `SELFTEST=8` counterfactual FAIL (4 complete seen vs 100000 demanded) |
| ore deposits, zombie-villager room, side-room dungeon | not ported — still the next families (the first two are upstream's end-of-chain pieces) |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| surface tunnel | not ported — `VerticalEntrance.determineDirection:300-361` |
| minecarts, chests, furnaces, barrels | not ported — needs `block_entity`/`entity` payloads |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**Ore deposits and the zombie-villager room** — upstream's end-of-chain
pieces (`BetterMineshaftGenerator.java:34-60`: once
`chainLength > smallShaftPieceChainLength - 2`, a segment is a
zombie-villager room on the `zombieVillagerRoomSpawnRate` roll, else an ore
deposit when ores are enabled; both rechecked against the clone at
`255d1367`: `OreDeposit.java:58-60` 5×5×4, `ZombieVillagerRoom.java:27-29`
7×5×7). They are the last small-tunnel kinds the generator rolls, and the
worklist already carries a run to the end of its 9-segment total — a slice
is: place an end piece instead of a tenth tunnel segment when the run's
total is spent (the turn/intersection guards already stop at `9 - 2`
because upstream's end piece follows them), add `PieceKind::OreDeposit` /
`PieceKind::ZombieVillagerRoom` + writers, and readout lines. Two saved-data
facts measured in the clone: `OreDeposit` saves an `OreType` int
(`OreDeposit.java:79`, an additive field — an old save without it must load
as the cobble default, as `turn` does), and `ZombieVillagerRoom` writes a
**spawner block entity** set to `ZOMBIE_VILLAGER` (`:138-143`) — a
`block_entity` payload, or that half is recorded
`blocked(spawner-block-entity-payload)`. It fits `content`/`deep`.

The fail-capable assertions: (unit) a seed sweep finds a run whose last
segment is an end-of-chain piece contiguous with its predecessor at the
run's band, with the 9-segment total still honoured; (in game) parse the end
piece's box from `/bettermineshafts last`, scan it with `ctl blocks` for its
ore/room blocks, read one cell back at its own coordinate (and, for the
zombie room, assert the spawner cell or record the payload gap).
`SELFTEST=9` demanding an impossible end-piece count keeps the leg
red-capable.

After that: the side-room dungeon, the terrain-driven surface tunnel and
minecarts/chests/furnaces (`block_entity`/`entity` payloads); the biome
decorations stay `blocked(no-biome-or-feature-placement)`.

## Slice 12 — end-of-chain pieces: ore deposit + zombie-villager room (0.2.9), 2026-12-10

**Taken from slice 11's `## Next slice` above** (quoted there): *"Ore deposits
and the zombie-villager room — upstream's end-of-chain pieces
(`BetterMineshaftGenerator.java:34-60`: once `chainLength > 9 - 2`, a zombie
room on the `zombieVillagerRoomSpawnRate` roll, else an ore deposit;
`OreDeposit.java` 5×5×4, `ZombieVillagerRoom.java` 7×5×7)"*.

**Version correction (brief → artefact):** the brief named package 0.2.7 →
0.2.8, but the tree already carries slice 11 at **0.2.8** (`horizon-mod.toml`,
`Cargo.toml`, `bettermineshafts.hmod` 86,270 B at slice 11). This slice is
therefore **0.2.8 → 0.2.9** at the unchanged pin
`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins `e59da909…`),
`content`/`deep`, LGPL-3.0-only rank 1. No publishing (the orchestrator
appends to the open request for this id).

### Upstream (cited, shallow clone `YUNG-GANG/YUNGs-Better-Mineshafts@1.21.1`
`255d1367fb3260ad44e150701a951c08be6f8c83`, deleted after citing)

- `BetterMineshaftGenerator.java:29-60` — one `nextInt(100)` roll per segment;
  once `chainLength > smallShaftPieceChainLength - 2` (i.e. the ninth
  segment), `rand < zombieVillagerRoomSpawnRate` places a zombie-villager
  room (offset one wider than the tunnel), else — ores enabled — an ore
  deposit; either piece then returns with no further piece. A null box (a
  collision) returns null with no fallback to the other kind.
- `ConfigModule.java:11-19,35-36` — defaults used: ores enabled, weights
  cobble 50 / coal 20 / iron 9 / redstone 7 / gold 7 / lapis 3 / emerald 3 /
  diamond 1; `zombieVillagerRoomSpawnRate = 2`; `smallShaftPieceChainLength = 9`.
- `OreDeposit.java:25-33` — `OreType` enum (value, block, cumulative
  threshold): COBBLE 0 cobblestone (50), COAL 1 coal_ore (70), IRON 2
  iron_ore (79), REDSTONE 3 redstone_ore (86), GOLD 4 gold_ore (93), LAPIS 5
  lapis_ore (96), EMERALD 6 emerald_ore (99), DIAMOND 7 diamond_ore (100).
  `:57-60` dims 5×5×4. `:66-69` loads `OreType.valueOf(compoundTag.getInt("OreType"))`;
  `:77-80` saves the int. `:94-110` `addChildren` draws `nextInt(100)` and
  picks the first type whose threshold is above it, defaulting to COBBLE.
  `:112-123` `postProcess`: `chanceReplaceSolid` 0.9 cobblestone over the
  whole box, 0.65 ore over the interior, 0.15 ore over the whole box.
- `ZombieVillagerRoom.java:26-33` — 7×5×7. `:64-169` `postProcess`: stone
  outer walls (`:67-70`) randomized 0.4 cobblestone / 0.1 stone bricks
  (`:73-81`), stone slabs + 0.5 cobblestone slabs (`:84-92`), upside-down
  cobblestone-stair layer with inner-corner stairs (`:96-104`), slab ceiling
  with a top-slab centre (`:107-112`), stone floor randomized 0.4/0.1
  (`:115-118`), interior air (`:121-122`), iron door (`:125-127`), iron-bar
  window (`:130`), two black beds (`:133-136`), **spawner at local [3,0,3]
  set to `ZOMBIE_VILLAGER`** (`:138-144`), cobblestone wall + redstone torch
  (`:147-148`), loot barrel (`:151`, `addBarrel`: facing up, loot seed from
  `nextLong`), stone button (`:154`), anvil (`:157`), decoration roll
  smithing/crafting/blast furnace (`:160-165`), cobwebs 0.3 (`:168`).
  `addChildren` is empty (`:61-62`).

### Port worklist before (cited)

`src/runtime.rs::assemble` (slice 10/11 worklist): a pending segment at
`chain >= 8` drew the same roll but could only become a branch/stair/turn/
intersection piece — the ninth segment was a ninth tunnel piece. The roll
order (intersection4 `>=90`, stairs `>=80`, turn `>=70`, intersection5 `>=60`)
and the reserved accounting (`run_segments + reserved` never
exceeds 9; intersections reserve their continuations) are unchanged.

### What it adds

- **`runtime::OreType`** — the eight types with upstream's values, block ids
  and cumulative thresholds; `from_roll` picks the first threshold above the
  roll, else cobble. Test: `the_ore_type_roll_uses_the_cumulative_config_thresholds`
  pins every threshold boundary (49/50, 69/70, … 99) and the value round-trip.
- **Chain rule** (`runtime::assemble`): at `chain > 9 - 2` the segment's roll
  decides — `< 2` a `ZombieVillagerRoom` (7×5×7, centred by `piece_box`, which
  is upstream's one-wider offset), else an `OreDeposit` (5×5×4). An ore
  deposit draws its type **after** a successful placement, mirroring
  `addChildren` (a colliding box draws nothing). End pieces enqueue no
  successor. Stairs now also stop at the end guard (`>= 80` at chain ≥ 8 was
  the one roll the old guards did not already exclude there).
- **Writers** (`pieces::write_ore_deposit`, `pieces::write_zombie_room`):
  the upstream passes above via `chance_replace_solid` /
  `chance_replace_non_air` / `chance_fill`. The zombie room's spawner writes
  a block-entity payload with the pin's own dungeon-spawner shape
  (`id = minecraft:mob_spawner`, `SpawnData.entity.id =
  minecraft:zombie_villager`, empty `SpawnPotentials` —
  `crates/horizon-world/src/worldgen/cave.rs:255-265` at the pin), and its
  barrel a `{id: minecraft:barrel, LootTable:
  minecraft:chests/abandoned_mineshaft, LootTableSeed}` payload (upstream
  `addBarrel:112-123`).
- **Readout**: `ore_deposit {i} box […]..[…] facing {f} ore {type}` and
  `zombie_room {i} box […]..[…] facing {f}` lines; the summary gains
  `ore deposits N, zombie rooms N` after `room N`.

### Saved tag — additive `OreType`, backward-readable (proved)

`PieceSpec.ore: Option<OreType>`; only ore deposits write `oreType`
(`Tag::Int`, upstream's int field). Loading mirrors upstream exactly:
`getInt` returns 0 when absent, so an ore-deposit tag **without** the field
loads as `Some(Cobble)`; a non-ore tag without it loads as `None`; a
present-but-unknown value (99, or a non-int) is a typed `StructureError`,
never a default. Test:
`a_saved_ore_deposit_without_ore_type_loads_as_cobble` (missing → cobble,
saved 7 → diamond, 99/non-int refuse, old branch tag → `None`). The converse
direction is the closed kind set: an old binary meeting an `ore_deposit`
tag refuses it as an unknown kind. **No migration is needed** — every
pre-0.2.9 tag loads unchanged. Zombie-room pieces save no new fields.

### Upstream defect fixed (adopted)

**The zombie room's stairs, door and beds were shaped for one orientation.**
The stair layer hard-codes `SOUTH`/`WEST`/`NORTH`/`EAST` facings and corner
shapes, the door `NORTH`, and the beds `NORTH` (`ZombieVillagerRoom.java:96-104`,
`:126`, `:133-136`) whatever the piece's facing — the same defect class as
the slice-3 stair, slice-9 turn and slice-10/11 intersection rails. The port
rotates them with the piece: local south is the piece's facing, local east
its right-hand side (`pieces::write_zombie_room`). Worth an upstream report?
Yes, same shape; not filed (campaign rule).

**Deviations recorded:** the config file is still not carried (the standing
gap), so the port uses upstream's defaults — ores enabled, zombie rate 2,
the weight table above; `piece_box` centres the 7-wide room on the tunnel
centreline instead of upstream's explicit one-block offset (the same wider
box). The barrel's loot payload is written but opening it is not asserted
in game (the leg asserts the spawner, below); `ctl block` reads a block id,
not a block entity's `SpawnData`, so the zombie-villager entity id is
proved by the payload's pin-verbatim shape, not by a readback.

### TDD

Red first (`evidence/bettermineshafts/ore-red.log`, remote runner, exit 101):
`a_seed_sweep_finds_a_run_ending_in_an_end_piece_contiguous_at_its_band_within_the_nine_total`
— seeds 0..2000 demanding a run whose last segment is an ore deposit or
zombie room (5×5×4 / 7×5×7), contiguous with a predecessor at its exit band,
with no successor, every run total ≤ 9, and both kinds present:
*"no seed in 0..2000 ended a run in an end piece … (complete 0, ore 0,
zombie 0)"*; plus
`a_saved_ore_deposit_without_ore_type_loads_as_cobble`
(*"a saved piece has no kind"*). Green: **50 passed, 0 failed** (four new
tests: the sweep, the threshold table, the saved-tag test, the end-piece
readout line). The older run tests were generalised (`is_run_piece` and the
intersection sweeps' kind lists include the end kinds). Pinned summaries
gained the two new count fields with unchanged totals (seed 320 and the
probe draw no end piece: `… room 1, ore deposits 0, zombie rooms 0`).

### Verification (this job, 2026-12-10; `BUILD_LOCAL` unset except the scoped `cargo fmt` step, whose remote run does not pull source edits back)

| Check | Evidence |
|---|---|
| `cargo test --offline` | **50 passed, 0 failed** (red in `ore-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **94,307 B**, SHA-256 `03763ba594356a622304042baed16dde8283a0fce45c5b253b970692f0d8f6d1`, **42 entries**, version **0.2.9** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| `verify-sdk-package.py bettermineshafts` | **1/1** (94,307 B, runtime byte-identical) |
| ladder log | `evidence/bettermineshafts/ore-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| e2e default (legs A–M) | **PASS + `E2E EXIT:0`** (`e2e-ore-default.log`): leg M found **26 ore deposits and 1 zombie room**; the diamond deposit at chunk 62,61, box `[978,-31,1045]..[982,-27,1048]` facing south, scanned `minecraft:diamond_ore=26 cobblestone=62` and read back `ctl block 981 -31 1048 -> minecraft:diamond_ore`; the zombie room at chunk 65,58, box `[985,-2,918]..[991,2,924]` facing west, scanned `spawner=1 stone=52 black_bed=4 barrel=1` and read back `ctl block 988 -2 921 -> minecraft:spawner` |
| e2e `SELFTEST=9` | **FAIL + `E2E EXIT:1`** (`e2e-ore-selftest9.log`): demanded 100000 of either end piece; both sweeps found **41 ore deposits and 1 zombie room** — `FAIL: no placed start showed a 100000 ore deposit ending a run (found 41 ore deposits, 1 zombie rooms)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-ore-control.log`): id refused, ladder/rail/planks/ice/fence/iron-bars/crafting-table all 0 in the site column |
| prior legs | A–L green in the same default run (probe readout with the new summary fields, ice palette, stair rail, room bricks/decorations, hanging beam, branch run, turn corner, intersection4 crossing, intersection5 ladder all re-asserted) |

Leg M verbatim (default run, after the two widenings):

```
== M: a placed start's branch run ends in an ore deposit and a zombie-villager room ==
  end pieces ore=9 zombie=0 (need >= 1 each); widening the sweep
  chunk 65,58: bettermineshafts: last start chunk 65,58 at [1043, -10, 931] -> 12 pieces (entrance 1, corridor 2, branch 4, stairs 2, turns 2, intersections 0, intersections5 0, room 0, ore deposits 0, zombie rooms 1)
  end pieces at chunk 65,58: ore_deposits=26 zombie_rooms=1
  end pieces: ore_deposits=26 (need >= 1), zombie_rooms=1 (need >= 1), SELFTEST=0
  ore deposit box [978,-31,1045]..[982,-27,1048] facing south ore diamond at chunk 62,61: minecraft:diamond_ore=26 cobblestone=62
ctl block 981 -31 1048 -> minecraft:diamond_ore (the ore deposit's diamond ore at chunk 62,61)
  zombie room box [985,-2,918]..[991,2,924] facing west at chunk 65,58: spawner=1 stone=52 black_bed=4 barrel=1
ctl block 988 -2 921 -> minecraft:spawner (the zombie room's spawner at chunk 65,58)
PASS: bettermineshafts — …
E2E EXIT:0
```

**Harness defect fixed while gating:** the first default run's leg M
found both kinds (ore 26, zombie 1) and then failed on
`unknown ore type in readout: ` (empty) — the candidate strings stored
space-separated box coordinates but the scan loop split them on `|`.
Fixed by storing pipe-separated fields; the parser plus the loop's field
split were then verified offline against a synthetic readout
(`ORE_PARSED … type=diamond`, `ZOMBIE_PARSED …`) before the rerun. The
failing first capture is the same log path's predecessor (overwritten by
the green rerun, as in slices 9–11).

No screenshot was taken this slice: the claim is about parsed piece boxes
and scanned block counts, and the parsed `ctl blocks` numbers are the
evidence (stated per the vision ruling). Leg M's parser was verified
offline against a synthetic readout (ORE=1, ZOMBIE=1, candidates intact)
before the game runs.

### Changelog — 0.2.9

- **New:** the end-of-chain pieces — a 5×5×4 ore deposit (cobble lump, ore
  denser in the centre; its `OreType` drawn from the config weights after
  placement) and a 7×5×7 zombie-villager room (stone/slab/stair layers,
  iron door, beds, a `zombie_villager` spawner block entity and a loot
  barrel), placed when a branch run's ninth segment is spent (zombie room
  on the 2% roll, else the ore deposit), spawning no successor.
- **New:** `/bettermineshafts last` prints an `ore_deposit … ore {type}` and
  a `zombie_room …` line per end piece; the summary counts both. The saved
  `oreType` int is additive (a missing field loads as cobble).
- **Known gaps** unchanged apart from the end pieces: the side-room dungeon,
  surface tunnel, biome decorations; minecarts/chests/furnaces (the zombie
  room's barrel loot payload is written but not asserted in game); vanilla
  mineshafts still generate. All ten small-tunnel piece kinds are now built;
  the side-room dungeon is the last piece class left.

### Coverage rows updated

| Family | State |
|---|---|
| **ore deposits (`OreDeposit`)** | tested — unit seed sweep (run ends in a 5×5×4 deposit contiguous at its band within the 9-total; red before the kind existed), threshold table, saved-tag cobble default; leg M: deposit box parsed from `/bettermineshafts last`, scanned with `ctl blocks` for its ore, one ore cell read back with `ctl block`; `SELFTEST=9` counterfactual FAIL |
| **zombie-villager room (`ZombieVillagerRoom`)** | tested — unit seed sweep (7×5×7, same rule); leg M: room box parsed, scanned for `minecraft:spawner`, spawner cell read back with `ctl block` (the `zombie_villager` entity id rides the block-entity payload, pin-verbatim shape — not directly readable through `ctl block`); `SELFTEST=9` counterfactual FAIL |
| side-room dungeon | not ported — the last piece class (next slice) |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| surface tunnel | not ported — `VerticalEntrance.determineDirection:300-361` |
| minecarts, chests, furnaces | not ported — needs entity payloads (the barrel shape now exists in the zombie writer) |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Next slice

**The side-room dungeon** (`SideRoomDungeon.java` 9×4×9, `:26-29`): when a
workstation room draws the `workstationDungeonSpawnRate` roll (0.25,
`ConfigModule.java:28`), `SideRoom.addChildren:73-96` spawns a dungeon piece
four blocks below the room (`minY - 4`), through
`generateAndAddSideRoomDungeonPiece` (`BetterMineshaftGenerator.java:122-134`)
— the last piece class the jar ships. It fits `content`/`deep`: a
`PieceKind::SideRoomDungeon` + writer in `src/pieces.rs` (its spawner block
entity can reuse slice 12's payload shape), assembled from the room's own
placement in `runtime::assemble` with no new saved fields, and a
`dungeon` readout line beside the room's count.

The fail-capable assertions: (unit) a seed sweep finds a workstation room
with a dungeon piece contiguous below it (one block under the room's floor
band, as `addChildren` places it) and the room still exits into its corridor;
(in game) place `bettermineshafts:mineshaft_oak` across the forceloaded
chunks, parse the dungeon's box from `/bettermineshafts last`, scan it with
`ctl blocks` for its spawner/floor blocks and read one cell back at its own
coordinate. `SELFTEST=10` demanding an impossible dungeon count keeps the
leg red-capable.

After that: the terrain-driven surface tunnel and minecarts
(`block_entity`/`entity` payloads — the chest-minecart shape is the pin's
own mineshaft's); the biome decorations stay
`blocked(no-biome-or-feature-placement)`.

## Slice 13 — the side-room dungeon, the last piece class (0.2.10), 2026-12-11

**Taken from slice 12's `## Next slice` above** (quoted there): *"The
side-room dungeon (`SideRoomDungeon.java` 9×4×9, `:26-29`): when a
workstation room draws the `workstationDungeonSpawnRate` roll (0.25,
`ConfigModule.java:28`), `SideRoom.addChildren:73-96` spawns a dungeon piece
four blocks below the room (`minY - 4`)"*. Version **0.2.9 → 0.2.10** at the
unchanged pin `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins
`e59da909…`), `content`/`deep`, LGPL-3.0-only rank 1. No publishing (the
orchestrator appends green slices to the open request for this id).

### Upstream (cited in the implementation)

- `SideRoom.addChildren:73-96` — a placed workstation room rolls
  `workstationDungeonSpawnRate` (0.25, `ConfigModule.java:28`) once and, on
  the roll, spawns its dungeon at `minY - 4` through
  `generateAndAddSideRoomDungeonPiece`
  (`BetterMineshaftGenerator.java:122-134`); only the placed dungeon sets
  `hasDownstairs` (`SideRoom.java:96-98`, saved `:56-59`, read `:47`).
- `SideRoomDungeon.java:26-30` — dims 9×4×9 (`SECONDARY/Y/MAIN_AXIS_LEN`).
  `:50-74` (`determineBoxPosition`) extends the box from the `minY - 4`
  anchor: four either side on the secondary axis, nine along the main axis
  away from the room's face on the corridor side, so the room's downstairs
  ladder at local `[6, 0, 1]` and the dungeon's at `[4, 1..3, 1]` align.
  `:88-122` (`postProcess`) — brick-randomized shell, carved interior,
  corner legs, ladder column, a `cave_spider` spawner at `[4, 1, 5]`,
  cobwebs (0.9 around the chests, 0.1 through the room), one loot chest at
  the far wall plus a second on a half roll (`nextInt(2) == 0`), each with
  the abandoned-mineshaft table. `addAdditionalSaveData` (`:45-48`) adds
  nothing to the base piece tag.
- `SideRoom.postProcess:148-156` — with a dungeon below, the room's floor
  hole carries the ladder and its trapdoor instead of the corner legs
  (`:119-120`: legs only when there is no dungeon).

### What it adds

- **`PieceKind::SideRoomDungeon`** (`SIDE_ROOM_DUNGEON_DIMS = [9, 4, 9]`) and
  **`runtime::side_room_dungeon_box`** — upstream's anchor geometry per
  facing at `room.minY - 4`.
- **Spawn roll** (`runtime::assemble`): only a *placed* room rolls
  `WORKSTATION_DUNGEON_SPAWN_RATE` (0.25) once; only a *placed* dungeon
  (inside budget, no collision) sets the room's `downstairs`. A colliding
  or unfunded dungeon leaves the room leg-only, as upstream.
- **Writer** (`pieces::write_side_room_dungeon`): the upstream passes
  above; the spawner and each chest carry block-entity payloads in the
  pin's own shapes (the slice-12 spawner/chest shapes). The room writer
  now writes the downstairs ladder + trapdoor when its dungeon was
  placed, and the corner legs only when it was not.
- **Readout**: a `dungeon {i} box […]..[…] facing {f}` line per dungeon;
  the summary gains `dungeons N` after `zombie rooms N`.
  `MAX_PIECES` grows by one dungeon per room (45 → 49) so the budget
  cannot truncate a generable start.

### Saved tag — additive, backward-readable (proved)

The dungeon itself saves **no new fields** (upstream's
`addAdditionalSaveData` adds nothing): only the old keys
(`kind=side_room_dungeon`, `facing`, `depth`, `openings` when present,
`palette`, plus the engine `BB`). The room gains one additive field,
upstream's `hasDownstairs` byte, written only when a dungeon was placed;
mirroring upstream's `getBoolean` (false when absent), a pre-dungeon room
tag loads as no-downstairs, and a present-but-non-byte value is a typed
`StructureError`. Test:
`a_saved_side_room_dungeon_loads_from_the_old_tag_shape_with_no_new_fields`
(dungeon old shape 9×4×9 span, old room tag → `downstairs: false`,
`hasDownstairs: 1` reads back, a string value refuses). The converse
direction is the closed kind set: an old binary meeting a
`side_room_dungeon` tag refuses it as an unknown kind. **No migration is
needed** — every pre-0.2.10 tag loads unchanged.

### Upstream defect fixed (adopted)

**The dungeon ladder was shaped for one orientation.** The ladder column
hard-codes `NORTH` (`SideRoomDungeon.java:97`) whatever the piece's
facing, and the room's downstairs ladder does the same
(`SideRoom.postProcess:148-156`) — the slice-3/9/10/11/12 defect class.
The port derives both ladder facings from the piece's facing
(`pieces::write_side_room_dungeon`, `pieces::write_room`). Worth an
upstream report? Yes, same shape; not filed (campaign rule).

**Deviations recorded:** the config file is still not carried (the
standing gap), so the port uses upstream's default rate 0.25; biome
decorations are dropped (existing gap); `ctl block` reads a block id,
not a block entity, so the in-game proof is the spawner/chest blocks at
their cells — the `cave_spider` entity id and the chest loot tables ride
the pin-verbatim payload shapes, proved by construction, not read back.

### TDD

Red first (`evidence/bettermineshafts/dungeon-red.log`, remote runner,
exit 101): `a_seed_sweep_finds_a_side_room_dungeon_spawned_below_a_workstation_room`
— seeds 0..5000 demanding a 9×4×9 `side_room_dungeon` inside generation
bounds whose box is exactly its parent room's `minY - 4` anchor geometry
and whose room carries `hasDownstairs`: *"no seed in 0..5000 spawned a
side-room dungeon below a workstation room at minY-4 (found 0)"*; plus
`a_saved_side_room_dungeon_loads_from_the_old_tag_shape_with_no_new_fields`
(*"a saved piece has no kind"*). Green: **53 passed, 0 failed** (three new
tests: the sweep, the saved-tag shape, the dungeon readout line).
**Pinned summaries moved** because the room roll now consumes one draw
and the summary counts dungeons: the probe seed 1274 is now
`15 pieces (entrance 1, corridor 4, branch 6, stairs 2, turns 0, intersections 0, intersections5 0, room 1, ore deposits 1, zombie rooms 0, dungeons 0)`
(total unchanged, new field), and the seed-320 assembly test now pins
`16 pieces (entrance 1, corridor 4, branch 4, stairs 3, turns 1, intersections 0, intersections5 0, room 1, ore deposits 1, zombie rooms 0, dungeons 1)`.

### Verification (this job, 2026-12-11; `BUILD_LOCAL` unset for every
compile/test/package/e2e step — remote-forwarded; no scoped local fmt step
was needed this slice, the tree was already `fmt`-clean)

| Check | Evidence |
|---|---|
| `cargo test --offline` | **53 passed, 0 failed** (red in `dungeon-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **97,732 B**, SHA-256 `78124f9f5e8f180f7e51aca228f3ae24b5d769dffc21ea16348af144178b08d4`, **42 entries**, version **0.2.10** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| `verify-sdk-package.py bettermineshafts` | **1/1** (97,732 B / `78124f9f…`, runtime byte-identical, package matches tree, skills PASS; its test-log line cites the older `turn-test2.log` — the 53-test run is in `dungeon-ladder.log`) |
| ladder log | `evidence/bettermineshafts/dungeon-ladder.log` (`CHECK_EXIT:0`) |
| e2e default (legs A–N) | **PASS + `E2E EXIT:0`** (`e2e-dungeon-default.log`): leg N found a dungeon at chunk 63,62 (`7 pieces … room 1, dungeons 1`); box `[998,-22,1029]..[1006,-19,1037]` facing west scanned `spawner=1 chest=1 ladder=3`, `ctl block 1001 -21 1033 -> minecraft:spawner` |
| e2e `SELFTEST=10` | **FAIL + `E2E EXIT:1`** (`e2e-dungeon-selftest10.log`): demanded 100000 dungeons; the sweep found **7** — `FAIL: no placed start showed a 100000 side-room dungeon below a workstation room (found 7 dungeons)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-dungeon-control.log`): id refused, ladder/rail/planks/ice/iron-bars/crafting-table/fence all 0 in the site column |
| prior legs | A–M green in the same default run (probe readout with the new `dungeons 0` field, ice palette, stair rail, room bricks/decorations, hanging beam, branch run, turn corner, intersection4 crossing, intersection5 ladder, ore deposit + zombie-room spawner all re-asserted) |

Leg N verbatim (default run):

```
== N: a placed workstation room spawns a side-room dungeon four blocks below itself ==
  chunk 63,62: bettermineshafts: last start chunk 63,62 at [1011, -18, 995] -> 7 pieces (entrance 1, corridor 4, branch 0, stairs 0, turns 0, intersections 0, intersections5 0, room 1, ore deposits 0, zombie rooms 0, dungeons 1)
  dungeons: dungeons=1 (need >= 1), SELFTEST=0
  dungeon box [998,-22,1029]..[1006,-19,1037] facing west at chunk 63,62: spawner=1 chest=1 ladder=3
ctl block 1001 -21 1033 -> minecraft:spawner (the side-room dungeon's spawner at chunk 63,62)
PASS: bettermineshafts — …
E2E EXIT:0
```

No screenshot was taken this slice: the claim is about parsed piece boxes
and scanned block counts, and the parsed `ctl blocks` numbers are the
evidence (stated per the vision ruling). Leg N's parser was verified
offline against a synthetic readout before the game runs
(`evidence/bettermineshafts/dungeon-parser-probe.log`: `FOUND=1`).

**Piece-class completeness (honest statement):** all eleven `PieceKind`
variants are now built — entrance, corridor, branch, stairs, turn,
intersection4, intersection5, room, ore deposit, zombie-villager room
and side-room dungeon: every piece class the jar's generator rolls
exists with a writer, a saved-tag shape and an in-game leg. What remains
is **not** a piece kind: the terrain-driven surface tunnel's
direction/length choice, biome decorations (`blocked`), minecart
*entities* and general chest/furnace/barrel payloads outside the
dungeon/zombie writers, the config file, and vanilla-mineshaft
suppression (`blocked`).

### Changelog — 0.2.10

- **New:** the side-room dungeon (`SideRoomDungeon`) — a 9×4×9
  brick-shelled dungeon spawned four blocks below a workstation room on
  the 0.25 `workstationDungeonSpawnRate` roll (brick-randomized shell,
  carved interior, corner legs, downstairs ladder, a `cave_spider`
  spawner block entity, cobwebs and one or two abandoned-mineshaft loot
  chests); a room whose dungeon was placed writes the ladder + trapdoor
  instead of its corner legs. The last piece class the jar ships.
- **New:** `/bettermineshafts last` prints a `dungeon … facing …` line
  per dungeon, and the summary counts `dungeons N`. The room's additive
  `hasDownstairs` byte is the only new saved field (a missing field
  loads as false; the dungeon saves no new fields).
- **Known gaps** unchanged apart from the dungeon: the terrain-driven
  surface tunnel, biome decorations; minecart entities and general
  chest/furnace/barrel payloads; the config file; vanilla mineshafts
  still generate.

### Coverage rows updated

| Family | State |
|---|---|
| **side-room dungeon (`SideRoomDungeon`)** | tested — unit seed sweep (9×4×9 at the parent room's `minY - 4` anchor, inside generation bounds, room carries `hasDownstairs`; red before the kind existed), saved-tag old-shape test; leg N: dungeon box parsed from `/bettermineshafts last`, scanned with `ctl blocks` (`spawner=1 chest=1 ladder=3`), spawner cell read back with `ctl block`; `SELFTEST=10` counterfactual FAIL (7 dungeons seen vs 100000 demanded) |
| **piece-class completeness** | all 11 `PieceKind` variants built and leg-proven (legs C–N); remaining gaps are not piece kinds (below) |
| surface tunnel | not ported — `VerticalEntrance.determineDirection:300-361` |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| minecarts, general chests/furnaces/barrels | not ported — needs `entity` payloads / general `block_entity` payloads (the dungeon chests + zombie barrel shapes exist in their writers) |
| vanilla mineshaft suppression, config file | blocked / not carried (standing gaps) |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**The terrain-driven surface tunnel** (`VerticalEntrance.determineDirection:
300-361`) — the last generation behaviour the jar has that the port does
not: upstream samples the surface in a ring around the shaft at
generation time and *chooses* a direction and a length, carving a tunnel
from the shaft toward that surface point. The port builds the shaft half
only (a vertical 5×5 shaft with ladder and doorway). It fits
`content`/`deep` if the generation context can supply the ring heights
(`GenerationContext::base_height` exists at the pin); the slice first
gates that surface, then adds the direction/length choice to
`runtime::assemble` with no new API beyond it.

The fail-capable assertions: (unit) a seed sweep over `assemble` with a
stubbed height ring finds a tunnel segment leaving the shaft along the
chosen direction, contiguous with the entrance box; (in game) place
`bettermineshafts:mineshaft_oak` and assert the tunnel's floor/rail cells
at their own coordinates from `/bettermineshafts last`'s readout (a new
`tunnel` line), read one cell back with `ctl block`. `SELFTEST=11`
demanding an impossible tunnel count keeps the leg red-capable.

After that: minecart entities (`entity` payloads — the chest-minecart
shape is the pin's own mineshaft's) and general furnace/barrel/chest
payloads; the biome decorations stay
`blocked(no-biome-or-feature-placement)` and vanilla suppression stays
`blocked(no-disable-vanilla-structure-hook)`.

## Slice 14 — the terrain-driven surface tunnel (0.2.11), 2026-12-11

**Taken from slice 13's `## Next slice` above** (quoted there): *"The terrain-driven
surface tunnel (`VerticalEntrance.determineDirection:300-361`) — the last generation
behaviour the jar has that the port does not: upstream samples the surface in a ring
around the shaft at generation time and *chooses* a direction and a length, carving a
tunnel from the shaft toward that surface point."* Version **0.2.10 → 0.2.11** at the
unchanged pin `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins `e59da909…`),
`content`/`deep`, LGPL-3.0-only rank 1. No publishing (the orchestrator appends green
slices to the open request for this id).

### Gate — the height surface exists at the pin (measured before any code)

```
ports/_shared/sdk/11cd443/crates/horizon-mod-vocab/src/world/structure_type.rs:267
    fn base_height(&mut self, x: i32, z: i32, kind: HeightmapType) -> i32;
:216  pub enum HeightmapType { WorldSurfaceWg, WorldSurface, OceanFloorWg, … }
:249  pub trait GenerationContext { … }
```

**Gate passed** — no `blocked(<symbol>)` was needed. `support::find_generation_point`
already read one column (`base_height` at the shaft centre); this slice reads the
whole ring, below.

### Upstream (cited, shallow clones `YUNG-GANG/YUNGs-Better-Mineshafts@1.21.1`
`255d1367fb3260ad44e150701a951c08be6f8c83` and `YUNG-GANG/YUNGs-API`, both deleted after)

- `VerticalEntrance.determineDirection:300-361` — `minSurfaceHeight` is the minimum
  `SurfaceHelper.getSurfaceHeight` over the shaft's 5×5 (`:304-321`); refuse when
  `< 60` or left at the `maxBuildHeight - 1` sentinel (`:324`); `ceilingHeight =
  minSurface - 2`, `floorHeight = ceilingHeight - 4` (`:326-327`). Then, tier by tier
  (radius 8, three radii `:335-336`), directions in `Direction.values()` order minus
  `UP`/`DOWN` (`:340-341`), starting `radius * radialDist + 2` out (`:343`) and
  stepping eight columns (`:346`): the first column with `surfaceHeight <=
  floorHeight && surfaceHeight > 1` (`:349`) sets `tunnelDirection`,
  `tunnelLength = i` (`:353`) and `tunnelFloorAltitude = ceilingHeight - 4 -
  boundingBox.minY` (`:352`).
- `SurfaceHelper.getSurfaceHeight` (YUNGs-API `SurfaceHelper.java:17-34`) — the
  topmost non-air block's Y, or 1 when none is found.
- `generateSurfaceTunnel:168-293` — five wide, interior air at
  `tunnelFloorAltitude + 1 .. +3`, floor row patched to the main block, shell
  `chanceReplaceNonAir` at a hard-coded 0.6, supports on a `nextInt(4) == 0` roll at
  stations with a solid centre floor (posts, beam, cobwebs), vines. **No rails are
  written anywhere in the tunnel.**
- `postProcess:109-123` — upstream decides the tunnel *inside* the entrance piece
  (whose bounds are the shaft centre ±24, `:75-77`), and generates the shaft itself
  only when a tunnel was found.

### What it adds

- **`runtime::determine_surface_tunnel`** — upstream's walk over a sampled
  [`SurfaceRing`] (four rays × 24 samples, distances 2..=25): the `< 60`/sentinel
  guard, tier-by-tier `North, South, West, East` order, the `> 1` void guard, first
  column at or below the tunnel floor. Pure, so the stubbed-ring tests stand alone.
- **`support::sample_surface_ring` / `shaft_surface_height`** — the glue reads the
  ring with `GenerationContext::base_height(WorldSurfaceWg)`: the 5×5 minimum
  (ignoring samples ≤ 1, sentinel kept when none are real) becomes the request's
  `surface_y` — upstream's ceiling source, replacing the old single centre column —
  and the four rays become `LayoutRequest::surface_ring`.
- **`PieceKind::SurfaceTunnel`** (5×5×choice) emitted by `assemble` right after the
  entrance when a choice exists: floor at `ceiling - 4`, starting one block past the
  shaft wall, ending `length + 2` blocks from the centre (the sampled drop-off
  column). The entrance saves the facing (`tunnel`, upstream's `tunnelDir`) and its
  writer carves the mouth in that wall at the tunnel's band. `MAX_PIECES` +1.
- **Writer** (`pieces::write_surface_tunnel`): the upstream passes above in the
  ordinary local frame — `patch_shell`, branch-style floor, carved 3-high interior,
  support stations on the upstream roll/geometry, cobwebs, vines.
- **Readout**: a `tunnel {i} box […]..[…] facing {f}` line per tunnel; the summary
  gains `tunnels N`.

**Deviations recorded:** (1) the choice happens at generation time in `assemble`
(the port's pieces are fixed then; upstream's is a `postProcess` decision over a
49-wide bounds) — the tunnel is its own piece starting one past the shaft wall,
and the entrance carves the shared wall (upstream overwrites the edge column);
a length-0 choice (drop-off on the shaft's own edge column) emits nothing.
(2) `base_height` is the first *free* height (topmost block + 1), so every
comparison runs in that unit, one block stricter than upstream's topmost-block
readings — internally consistent with the port's existing `surface_y` semantics.
(3) The shell randomizes at the palette's `replacementRate` (0.6 in the oak config,
upstream's hard-coded value there). (4) **Upstream builds no shaft when no tunnel
is found** (`postProcess:118-123`); the port's shaft generation is unchanged and
always built — the tunnel is an addition, not a gate. (5) The brief's "floor/rail
cells" shorthand: upstream's tunnel has no rails (`rail=0` in the leg's scan); the
leg asserts the plank floor, supports, cobwebs and the carved interior instead.

### Saved tag — additive `tunnel` on the entrance (proved)

The entrance writes `tunnel` (the facing name) only when a tunnel was placed
(upstream's `tunnelDir`/`tunnelLen`/`floorAltitude`/`hasTunnel` at
`VerticalEntrance.java:69-72` reduce to the facing here: the band derives from the
shaft height, the length lives on the tunnel piece's bounds). Absent loads as
`None` (a pre-tunnel entrance); a present-but-unknown or non-string value is a
typed `StructureError`. The tunnel piece saves no new fields; an old binary
meeting a `surface_tunnel` tag refuses it as an unknown kind. **No migration is
needed.** Test: `a_saved_entrance_reads_its_tunnel_direction_back_and_an_old_save_without_one_still_loads`.

### Port defect fixed in this slice

**The saved-piece span cap refused every real entrance.** The review fix capped
every axis at `MAX_SAVED_SPAN = 64`, but a shaft legitimately spans floor to
ceiling (83 blocks in the new test; up to ~374 in the level), so `piece_from_tag`
rejected the writer's own entrance boxes on load — found when the saved-tag test
above used a real 83-high shaft. The check is now kind-aware: an entrance's Y axis
may span up to `MAX_SAVED_ENTRANCE_HEIGHT = 512` (past any level height; its other
axes stay at 64), everything else unchanged. A 621-high crafted entrance still
refuses typed (asserted in the same test).

### TDD

Red first (`evidence/bettermineshafts/tunnel-red.log`, remote runner, exit 101):
`a_seed_sweep_with_a_stubbed_ring_finds_a_tunnel_leaving_the_shaft_along_the_chosen_direction`
— seeds 0..40 over `assemble` with a stubbed ring (cliff direction and distance
cycling with the seed) demanding a tunnel leaving the shaft along the chosen
direction, contiguous with the entrance box, in the top four layers:
*"no seed in 0..40 with a stubbed ring placed a surface tunnel leaving the shaft
along the chosen direction (found 0)"*. Green: **58 passed, 0 failed** (five new
tests: the sweep, the tier/direction-order table, the guard/void test, the
saved-tag test, the readout line). **Pinned summaries moved** only by the new
`tunnels N` field (probe 15 pieces … `tunnels 0`; seed-75 assembly likewise).

### Verification (this job, 2026-12-11; `BUILD_LOCAL` unset for every compile/test/package/e2e step — remote-forwarded — except two scoped local steps: `cargo fmt --manifest-path` (the remote runner does not pull source edits back) and the `launcher-game.sh build` game build (the remote box lacks `libxkbcommon-x11` for the launcher binary; the slice-13 log shows the same local shape))

| Check | Evidence |
|---|---|
| `cargo test --offline` | **58 passed, 0 failed** (red in `tunnel-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **105,114 B**, SHA-256 `03bfab1d6a88ab3c4572124f7812b700f97b7a8e94d5bbba25848884f23b7228`, **42 entries**, version **0.2.11** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| `verify-sdk-package.py bettermineshafts` | **1/1** (105,114 B / `03bfab1d…`, runtime byte-identical, package matches tree, skills PASS; its test-log line cites the older `turn-test2.log` — the 58-test run is in `tunnel-ladder.log`) |
| ladder log | `evidence/bettermineshafts/tunnel-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| e2e default (legs A–O) | **PASS + `E2E EXIT:0`** (`e2e-tunnel-default.log`): leg O found a tunnel at chunk 61,62 (`6 pieces … tunnels 1`); box `[982,88,993]..[1003,92,997]` facing east scanned `oak_planks=219 floor_planks=81 oak_fence=18 cobweb=3 rail=0 interior_blocks=0`, `ctl block 982 88 993 -> minecraft:oak_planks` |
| e2e `SELFTEST=11` | **FAIL + `E2E EXIT:1`** (`e2e-tunnel-selftest11.log`): demanded 100000 tunnels; both sweeps found **105** — `FAIL: no placed start showed a 100000 surface tunnel leaving its shaft (found 105 tunnels)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-tunnel-control.log`): id refused, ladder/rail/planks/ice/iron-bars/crafting-table/fence all 0 in the site column |
| prior legs | A–N green in the same default run (probe readout with the new `tunnels 0` field, ice palette, stair rail, room bricks/decorations, hanging beam, branch run, turn corner, intersection4 crossing, intersection5 ladder, ore deposit + zombie-room spawner, side-room dungeon all re-asserted) |

Leg O verbatim (default run):

```
== O: the terrain-driven surface tunnel leaves the shaft toward the drop-off the ring found ==
  chunk 61,62: bettermineshafts: last start chunk 61,62 at [979, 10, 995] -> 6 pieces (entrance 1, corridor 4, branch 0, stairs 0, turns 0, intersections 0, intersections5 0, room 0, ore deposits 0, zombie rooms 0, dungeons 0, tunnels 1)
  tunnels: tunnels=1 (need >= 1), SELFTEST=0
  tunnel box [982,88,993]..[1003,92,997] facing east at chunk 61,62: oak_planks=219 floor_planks=81 oak_fence=18 cobweb=3 rail=0 interior_blocks=0
ctl block 982 88 993 -> minecraft:oak_planks (the surface tunnel's floor at chunk 61,62)
PASS: bettermineshafts — …
E2E EXIT:0
```

No screenshot was taken this slice: the claim is about the parsed tunnel box and
scanned block counts, and the parsed `ctl blocks` numbers are the evidence (stated
per the vision ruling).

### Changelog — 0.2.11

- **New:** the terrain-driven surface tunnel — the surface ring around the shaft is
  sampled at generation time (`GenerationContext::base_height`, distances 2..=25
  along four rays), the direction and length are chosen tier-by-tier as upstream
  chooses them, and a five-wide tunnel with plank floor, support stations, cobwebs
  and vines is carved out of the shaft's top toward the drop-off, its mouth opened
  in the shaft wall. The previous generation-behaviour gap is closed.
- **New:** `/bettermineshafts last` prints a `tunnel … facing …` line per tunnel,
  and the summary counts `tunnels N`. The entrance's additive `tunnel` field is the
  only new saved field (the tunnel piece's length is its box).
- **Fixed (port defect):** the saved-piece plausibility cap refused every real
  entrance box above 64 blocks high; an entrance's height axis now allows spans to
  512 while every other axis stays capped (a crafted 621-high box still refuses).
- **Known gaps** unchanged apart from the tunnel: minecart entities, general
  chest/furnace/barrel payloads outside the dungeon/zombie writers; biome
  decorations (`blocked(no-biome-or-feature-placement)`); vanilla mineshafts still
  generate; the config file is not carried.

### Coverage rows updated

| Family | State |
|---|---|
| **surface tunnel (`VerticalEntrance.determineDirection`/`generateSurfaceTunnel`)** | tested — unit seed sweep over `assemble` with a stubbed ring (tunnel contiguous with the entrance box along the chosen direction, floor at ceiling−4; red before emission), tier-order and guard tests, saved-tag test; leg O: tunnel box parsed from `/bettermineshafts last`, scanned with `ctl blocks` (floor planks 81 at the floor row, supports/cobwebs present, interior carved air, `rail=0` as upstream writes none), one floor cell read back with `ctl block`; `SELFTEST=11` counterfactual FAIL (105 tunnels seen vs 100000 demanded) |
| minecart entities, general chests/furnaces/barrels | not ported — needs `entity` payloads / general `block_entity` payloads (the dungeon chests + zombie barrel shapes exist in their writers) |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| vanilla mineshaft suppression, config file | blocked / not carried (standing gaps) |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**Minecart entities** (`PieceContext::entity` payloads — the chest-minecart shape
is the pin's own mineshaft's) and the general furnace/barrel payloads: the last
entity family the jar's pieces write that the port does not (corridor/branch
rails currently carry nothing). It fits `content`/`deep`: a minecart entity
written on a roll at a rail cell in the corridor/branch writers, with the entity
NBT in the pin's vanilla-mineshaft shape, and a `minecart` count in the readout.

The fail-capable assertions: (unit) a seed sweep over `assemble`/piece specs
finds carts attached to rail-bearing pieces only, with the saved-tag shape
unchanged (entity payloads are not piece fields); (in game) place
`bettermineshafts:mineshaft_oak` across the forceloaded chunks, assert the
readout's cart count is ≥ 1, confirm with `ctl entities` that a
`minecraft:chest_minecart` (or furnace cart) entity exists inside the placed
start's corridor box, and read the cell it stands on back with `ctl block`.
`SELFTEST=12` demanding an impossible cart count keeps the leg red-capable.

After that: general furnace/barrel block-entity payloads outside the
dungeon/zombie writers; the biome decorations stay
`blocked(no-biome-or-feature-placement)` and vanilla suppression stays
`blocked(no-disable-vanilla-structure-hook)`.

## Slice 15 — minecart entities + the room's furnace/barrel payloads (0.2.12), 2026-12-11

**Taken from slice 14's `## Next slice`**: *"Minecart entities
(`PieceContext::entity` payloads — the chest-minecart shape is the pin's own
mineshaft's) and the general furnace/barrel payloads: the last entity family
the jar's pieces write that the port does not."* Version **0.2.11 → 0.2.12**
at the unchanged pin `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`
(mixins `e59da909…`), `content`/`deep`, LGPL-3.0-only rank 1. No publishing
(the orchestrator appends green slices to the open request for this id).

### Gate — per-payload verdicts (measured before any code)

- **`PieceContext::entity` — PRESENT.**
  `ports/_shared/sdk/11cd443/crates/horizon-mod-vocab/src/world/structure_type.rs:319`
  (`fn entity(&mut self, nbt: Compound)`), implemented by the mod adapter at
  `crates/horizon-client/src/game/modding/native_structure_types.rs:212`
  (forwards to `world.entity`, logs a refusal on error), over the legacy
  `PieceWorld::entity` (`legacy.rs:118` → `add_entity`); the decoration world
  stores the NBT into the chunk (`generator_decoration.rs:1377,1429` → `:658`)
  and the `/place structure` caller spawns the returned entities
  (`commands/place.rs:236-243`). No `blocked(<symbol>)` outcome.
- **Pin vanilla-mineshaft chest-cart shape — PRESENT and copied.**
  `crates/horizon-world/src/worldgen/structure/mineshaft.rs:602-640`
  (`minecart_chest`): `spawn_nbt(id, pos, false, false)` (`legacy.rs:882-905`)
  with `HasTicked: 1b`, `Fire: 0s`, `Pos` at the block centre +0.5 on every
  axis, `LootTable: minecraft:chests/abandoned_mineshaft`, `LootTableSeed`.
- **General `block_entity` payloads — PRESENT** (`structure_type.rs:322`),
  already exercised by the slice-12/13 spawner/chest/barrel writers. The
  furnace item shape is the pin's `encode_items`
  (`crates/horizon-items/src/item_nbt.rs:162-185`): `{Slot, id, count: Int}`.

### Upstream inventory (shallow clone `YUNGs-Better-Mineshafts@1.21.1`, deleted after)

- **Carts: chest and TNT only** — no furnace or plain cart anywhere.
  `BigTunnel.generateChestCarts/generateTntCarts` (`BigTunnel.java:404-424`:
  `mainShaftChestMinecartSpawnRate = 0.01`, TNT `0.0025`, per local z at
  `[LOCAL_X_END/2, 1, z]`, requiring only a non-air below-cell) and
  `SmallTunnel` likewise (`SmallTunnel.java:131-139,193-200`: chest `0.00125`,
  TNT `0.0025`). Rates from `ConfigModule.java:31-34`. Chest carts carry the
  abandoned-mineshaft table (`setLootTable(..., nextLong())`).
- **Room furnaces/barrel** (`SideRoom.java:122-146`): furnace 1 at `[2,1,1]`
  and furnace 2 at `[1,1,1]`, each on a `nextInt(2) == 0` roll, facing
  hard-coded `NORTH`, slot 1 holding `nextInt(33)` coal; then the barrel at
  `[LOCAL_X_END-1, 1, 1]` (local x=8 in the port's 10-wide room) on a
  `nextInt(4) == 0` roll, facing up, abandoned-mineshaft loot.

### What it adds

- **`runtime::MinecartKind` + `minecart_cells`/`minecart_cells_for_piece`** —
  the pure rule: corridor pieces roll chest `0.01` / TNT `0.0025`, branch
  pieces chest `0.00125` / TNT `0.0025`, per centre-line cell, from the
  piece's seeded decoration stream (salted so it does not replay the
  support/gravel stream), chest winning a shared cell (upstream's two passes
  can both fire on one cell; the port precomputes one stream). Every other
  kind returns no cells — carts exist only on rail-bearing pieces.
- **Writers** (`pieces::minecarts`, called after `rails` in both the corridor
  and branch writers): emits `ctx.entity(minecart_payload(...))` at a ruled
  cell only in the chunk pass holding it, only where this pass actually
  wrote a rail (or powered rail) under it and the floor is solid.
  **Deviation recorded:** upstream asks only for a non-air below-cell; the
  port additionally requires the rail its own `rails` pass wrote, so a cart
  never floats on a railless cell (the brief's rail-bearing rule). The
  readout therefore counts ruled cells; a ruled cell can occasionally have
  no rail under it in its pass and carry no cart.
- **Payloads** (`pieces::{minecart_payload, furnace_payload,
  loot_container_payload}`): the pin shapes above; the zombie barrel and
  dungeon chests were refactored onto the shared loot helper (same bytes).
- **Room writer**: the two furnaces (facing derived as `facing.opposite()` —
  upstream's hard-coded `NORTH` is the slice-3/9/10/11/12 defect class; local
  north is the doorway side, as the zombie room's door) each with a
  `furnace_payload(coal)` (`nextInt(33)`, a zero roll an empty slot list),
  and the loot barrel at `[w-1, 1, 1]` with the shared loot payload.
  `minecraft:furnace` joins `REQUESTED_BLOCKS` (96 → 97).
- **Readout**: the summary gains `minecarts N` (`Assembly::minecart_count`,
  the same precomputed rule). No new saved fields: entity/block-entity
  payloads are not piece fields, so every pre-0.2.12 saved tag loads
  unchanged (the payload-shape tests pin the NBT instead).

### Harness defects found and fixed while gating

- **Leg P's corridor parser** swallowed the corridor line's trailing
  `legs edge at [..]` words into the facing variable (`read` assigns the
  remainder to the last name), so zero candidates were collected
  (`readout=47, corridors=0`). Fixed with a tail variable and verified
  offline against a synthetic readout before the rerun.
- **`ctl entities` cannot confirm a cart at this pin**: `entities_value`
  lists mobs, dropped items and orbs only, and `ctl state`'s `carts` answers
  null in the integrated client — measured by probe (a type selector killed
  6 chest minecarts server-side while both surfaces showed none). Leg P
  therefore confirms with a server-side bounding-box selector
  (`execute if entity @e[type=minecraft:chest_minecart,x=,y=,z=,dx=,dy=,dz=]`,
  marker parsed; `kill` count as fallback) and logs the `ctl entities`
  reply for the record. The brief's `ctl entities` confirmation is recorded
  as this deviation, with the probe evidence.
- **The first room scanned had simply missed its rolls** (and a room can
  hang several chunks from its start): the furnace sweep now collects up to
  four room-bearing starts and scans 5×5 columns around each.

### TDD

Red first (`evidence/bettermineshafts/minecart-red.log`, remote runner,
exit 101): the seed sweep and payload tests against the missing API
(`MinecartKind`, `minecart_cells_for_piece`, rates, `minecart_payload`,
`furnace_payload`, `loot_container_payload` — 18 compile errors naming them).
Green: **63 passed, 0 failed** (five new tests: the rail-bearing seed sweep
over seeds 0..2000, the config-rate table, and the three payload shapes).
Pinned summaries gained `minecarts N` (probe `minecarts 0`, seed 75
`minecarts 1`).

### Verification (this job, 2026-12-11; `BUILD_LOCAL` unset for every compile/test/package/e2e step — remote-forwarded — except two scoped local steps: `cargo fmt --manifest-path` (the remote runner does not pull source edits back) and the `launcher-game.sh build` game build (the slice-13/14 local shape))

| Check | Evidence |
|---|---|
| `cargo test --offline` | **63 passed, 0 failed** (red in `minecart-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **110,112 B**, SHA-256 `c17851d9684bc6eb44334900c1732aa59a0cbad03567ca734605bf0f29062230`, **42 entries**, version **0.2.12** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| ladder log | `evidence/bettermineshafts/minecart-ladder.log` (`CHECK_EXIT:0`) |
| e2e default (legs A–P) | **PASS + `E2E EXIT:0`** (`e2e-minecart-default.log`): leg P readout `minecarts 6` at sweep exit (26 by the leg's end); cart confirmed inside corridor `[975,4,929]..[983,11,952]` at chunk 61,61 (`execute if entity @e[type=minecraft:chest_minecart,...] -> [Player…] BMS-CART-chest`), rail read back `ctl block 979 5 929 -> minecraft:rail`; room furnace `ctl block 985 -37 965 -> minecraft:furnace`, `ctl container -> {"slots":[null,{"count":30,"item":"minecraft:coal"},null]}`; barrel `ctl block 985 -37 971 -> minecraft:barrel` |
| e2e `SELFTEST=12` | **FAIL + `E2E EXIT:1`** (`e2e-minecart-selftest12.log`): demanded 100000 minecarts; the widened sweeps read **225** — `FAIL: no placed start's readout carried 100000 minecart(s) (readout 225)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-minecart-control.log`): id refused, ladder/rail/planks/ice/fence/iron-bars/crafting-table all 0 in the site column |
| prior legs | A–O green in the same default run (probe readout with the new `minecarts 0` field, surface tunnel, side-room dungeon, ore/zombie, intersections I4/I5, turns, supports, branch all re-asserted) |

Leg P verbatim (default run):

```
== P: minecart entities on rail-bearing pieces + the room's furnace and barrel payloads ==
  minecarts: readout=6 (need >= 1), corridors=12, SELFTEST=0
  cart check at chunk 61,61 corridor [975,4,929]..[983,11,952] facing north: ctl entities chest_minecart -> {"entities":[],...} (vehicles are not listed at this pin)
  execute if entity @e[type=minecraft:chest_minecart,x=975,y=4,z=929,dx=8,dy=7,dz=23] -> [Player…] BMS-CART-chest
ctl block 979 5 929 -> minecraft:rail (a rail cell of the corridor the minecraft:chest_minecart stands in, chunk 61,61)
ctl block 985 -37 965 -> minecraft:furnace (a workstation room's furnace at chunk 63,62); ctl container -> {"slots":[null,{"count":30,"item":"minecraft:coal"},null]}
ctl block 985 -37 971 -> minecraft:barrel (the workstation room's loot barrel at chunk 63,62)
PASS: bettermineshafts — …
E2E EXIT:0
```

No screenshot was taken this slice: the claim is about a server-side entity
and container contents, and the parsed selector/`ctl container` replies are
the evidence (stated per the vision ruling). The two diagnostic probes
(`minecart-probe.log`, `room-probe.log` in `evidence/bettermineshafts/`)
are kept; their scripts were deleted with the slice.

### Changelog — 0.2.12

- **New:** minecart entities on the corridor/branch rail lines — chest carts
  (abandoned-mineshaft loot) and TNT carts at `ConfigModule`'s rates, written
  as `PieceContext::entity` payloads in the pin's vanilla-mineshaft shape,
  only where the piece's rail pass wrote a rail. The summary counts
  `minecarts N`.
- **New:** the workstation room's general payloads — two furnaces on
  one-in-two rolls holding `nextInt(33)` coal in slot 1, and the one-in-four
  loot barrel, as `block_entity` payloads reusing the dungeon/zombie shapes.
- **Known gaps** unchanged apart from the carts and the room payloads: the
  config file is not carried (defaults are compiled in); biome decorations
  stay `blocked(no-biome-or-feature-placement)`; vanilla mineshaft
  suppression stays `blocked(no-disable-vanilla-structure-hook)`; branch
  wall torches are not written and the branch spawn model is the port's
  per-segment simplification (see `## Next slice`).

### Coverage rows updated

| Family | State |
|---|---|
| **minecart entities (chest + TNT)** | tested — unit seed sweep (carts only on corridor/branch pieces, cells in range, both kinds drawn; red before the kind existed), payload-shape test against the pin's mineshaft shape; leg P: readout `minecarts` ≥ 1, server-side bounding-box selector confirms a chest cart inside the placed corridor box, a rail cell of that box read back; `SELFTEST=12` counterfactual FAIL (225 seen vs 100000 demanded). `ctl entities` does not list vehicles at this pin (measured), hence the selector |
| **general furnace/barrel payloads (workstation room)** | tested — payload-shape tests (coal in slot 1, zero roll empty, loot table+seed); leg P: furnace cell read back with `ctl block`, coal 30 in slot 1 read back with `ctl container`, barrel cell read back, all in a brick-floor room column |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| vanilla mineshaft suppression, config file | blocked / not carried (standing gaps) |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Next slice

**Branch wall torches** (`SmallTunnel.generateTorches`, `SmallTunnel.java:124,203-215`):
upstream rolls `torchSpawnRate / 2` (0.01) per centre-line-adjacent z and,
off `supports`, hangs a wall torch on the branch wall — the one decoration
pass the branch writer still drops ("torch placement is implemented as
supports and cobwebs only", slice 1). It fits `content`/`deep`: a
`wall_torch` state facing the passage centre (derived from the piece's
facing, as every other facing-dependent write in this port), rolled in
`write_branch` after the supports it must skip, with its block requested at
startup. No new saved fields (a torch is a block, not piece state).

The fail-capable assertions: (unit) a seed sweep over `assemble` finds
branch pieces whose ruled torch cells sit on a side wall facing the centre
line, never on a support station, with the support cells unchanged when the
torch roll misses; (in game) place `bettermineshafts:mineshaft_oak` across
the forceloaded chunks, parse a branch box from `/bettermineshafts last`,
scan it with `ctl blocks` for `minecraft:wall_torch` and read one torch
cell (with its facing state) back at its own coordinate. `SELFTEST=13`
demanding an impossible torch count keeps the leg red-capable.

After that: the branch spawn-rate model (upstream rolls both sides of every
corridor segment at `smallShaftSpawnRate`; the port's one-roll-per-segment
model gives ~25 % of starts a branch against upstream's ~94 %), the config
file, and the below-floor corridor-leg braces; the biome decorations stay
`blocked(no-biome-or-feature-placement)` and vanilla suppression stays
`blocked(no-disable-vanilla-structure-hook)`.

## Slice 16 — branch wall torches (0.2.13), 2026-12-11

**Taken from slice 15's `## Next slice`**: *"Branch wall torches
(`SmallTunnel.generateTorches`, `SmallTunnel.java:124,203-215`): upstream rolls
`torchSpawnRate / 2` (0.01) per centre-line-adjacent z and, off `supports`, hangs a
wall torch on the branch wall"*. Version **0.2.12 → 0.2.13** at the unchanged pin
`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins `e59da909…`),
`content`/`deep`, LGPL-3.0-only rank 1. No publishing (the orchestrator appends
green slices to the open request for this id).

### Torches derivation (upstream, cited before coding)

Shallow clone `YUNGs-Better-Mineshafts@1.21.1` `255d1367fb3260ad44e150701a951c08be6f8c83`
(already on disk from earlier slices; re-read, not re-cloned):

- `SmallTunnel.generateTorches:203-225` — for each local `z` in `0..=LOCAL_Z_END` (7):
  a support station (`supports.contains(z)`, `:207`) is **skipped outright, before
  any draw**; else one `nextFloat()` (`:208`) against `torchSpawnRate`
  (`ConfigModule.java:26`, default **0.02**): `< rate / 2` (0.01) places
  `Blocks.WALL_TORCH` at local `[1, 2, z]` facing `EAST` (`:214`), `else if <
  rate` places it at `[LOCAL_X_END - 1, 2, z]` facing `WEST` (`:221`) — each only
  where the torch cell `isAir()` and the wall cell behind it (local x=0 / x=4) is
  not air (`:210-212`, `:217-219`), via `replaceAirOrChains`
  (`BetterMineshaftPiece.java:410-425`, which additionally requires
  `canSurvive`). Post-process order puts it after biome decorations, before the
  pillars (`SmallTunnel.java:124-125`).
- Block id: `minecraft:wall_torch`, property `facing` (horizontal).

### Gate — the wall-torch state surface exists at the pin

`PieceContext::state_with` (`ports/_shared/sdk/11cd443/crates/horizon-mod-vocab/src/world/structure_type.rs:299`)
resolves `minecraft:wall_torch[facing=…]` once at piece construction (`pieces::resolve`),
exactly like the ladders/furnaces. No `blocked(<symbol>)` was needed: the whole
family is plain `set_block` writes through the branch writer.

### Upstream defect fixed (adopted)

**Every branch torch faced `EAST` or `WEST` whatever the piece's facing.**
`generateTorches` hard-codes `Direction.EAST`/`Direction.WEST` (`:214`, `:221`) in
world terms while the piece's secondary axis is the world X axis only for
north/south-running branches; an east/west-running branch hangs its torches
pointing *along* the passage instead of into it, off a wall they do not face —
the slice-3 stair / slice-9 turn defect class. The port derives the facing from
the piece's frame (`runtime::branch_torch_cells_for_piece`): local +x runs along
the increasing secondary axis (`local_to_world`, `runtime.rs:651`), so a low-side
torch faces along that axis and a high-side torch against it. Worth an upstream
report? Yes, same shape; not filed (campaign rule).

### What it adds

- **`runtime::branch_torch_cells_for_piece`** — the pure rule above: branch pieces
  only, support stations excluded from the station list the roll draws over (no
  draw is spent on one, as upstream's `continue`), one draw per qualifying station
  from the piece seed salted off the support stream (precomputed like the
  supports, so the readout count and every chunk pass agree).
- **Writer** (`pieces::branch_torches`, called last in `write_branch`): sets the
  resolved `wall_torch[facing=…]` state only where the wall cell is not air and
  the torch cell is air (upstream's `canPlace`). `minecraft:wall_torch` joins
  `REQUESTED_BLOCKS` (97 → 98).
- **Readout**: the summary gains `torches N` (`Assembly::torch_count`, the same
  precomputed rule — a ruled cell whose wall was carved away carries no torch in
  the world, so the readout counts ruled cells, as with the minecarts).
  No new saved fields (a torch is a block, not piece state); every pre-0.2.13
  saved tag loads unchanged.

### TDD

Red first (`evidence/bettermineshafts/torch-red.log`, remote runner, exit 101):
`a_seed_sweep_finds_branch_torches_only_off_support_stations_facing_the_centre`
(*"cannot find function `branch_torch_cells_for_piece`"*). Green: **64 passed,
0 failed** (one new test: seeds 0..2000 demanding torches exist on both sides,
every one at local y=2 against a side wall, never on a support station, every
facing stepping toward the piece centre — and no non-branch piece carrying one).
Pinned summaries gained `torches 0` (probe and seed-320 assemblies rule none).

### Verification (this job, 2026-12-11; `BUILD_LOCAL` unset for every compile/test/package/e2e step — remote-forwarded — except two scoped local steps: `cargo fmt --manifest-path` (the remote runner does not pull source edits back) and the `launcher-game.sh build` game build (the slice-13/14/15 local shape))

| Check | Evidence |
|---|---|
| `cargo test --offline` | **64 passed, 0 failed** (red in `torch-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **111,815 B**, SHA-256 `6bf585b81208bf5523ed5afb952585f688aaea76d514440a209f7c9287143e36`, **42 entries**, version **0.2.13** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| `verify-sdk-package.py bettermineshafts` | **1/1** (111,815 B / `6bf585b8…`, runtime byte-identical, package matches tree, skills PASS; its test-log line cites the older `turn-test2.log` — the 64-test run is in `torch-ladder.log`) |
| ladder log | `evidence/bettermineshafts/torch-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| e2e default (legs A–Q) | **PASS + `E2E EXIT:0`** (`e2e-torch-default.log`): leg Q readout `torches 3`; first materialised torch in branch `[906,-35,967]..[910,-31,974]` facing north at chunk 62,61 — `ctl block 909 -33 971 -> minecraft:wall_torch`, single-cell scan `minecraft:wall_torch[facing=west]`, the facing stepping toward the box centre on the x axis at local y=2 |
| e2e `SELFTEST=13` | **FAIL + `E2E EXIT:1`** (`e2e-torch-selftest13.log`): demanded 100000 torches; the widened sweeps read **56** over 240 branch candidates — `FAIL: no placed start's readout carried 100000 branch wall torch(es) (readout 56)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-torch-control.log`): id refused, ladder/rail/planks/ice/iron-bars/crafting-table all 0 in the site column |
| prior legs | A–P green in the same default run (probe readout with the new `torches 0` field, minecart selector, surface tunnel, side-room dungeon, ore/zombie, intersections I4/I5, turns, supports, branch all re-asserted) |

Leg Q verbatim (default run, after ten empty branch boxes):

```
== Q: branch wall torches off support stations, facing the centre line ==
  branch box [954,-23,920]..[958,-19,927] facing north at chunk 62,61: wall_torch=0
  branch box [906,-35,967]..[910,-31,974] facing north at chunk 62,61: wall_torch=1
ctl block 909 -33 971 -> minecraft:wall_torch; ctl blocks state -> minecraft:wall_torch[facing=west] (a branch wall torch at chunk 62,61)
  torch facing=west (expect west toward the centre on the x axis, y=-33 box-min-y=-35)
  branch torches: readout=3, torch minecraft:wall_torch[facing=west] at 909 -33 971 (chunk 62,61), SELFTEST=0
PASS: bettermineshafts — … branch wall torch minecraft:wall_torch[facing=west] at 909 -33 971 (chunk 62,61, readout torches 3) read back
E2E EXIT:0
```

**Harness notes:** `ctl block` answers the bare id only (the harness's own
`state_at` comment), so the facing property is read with a single-cell
`ctl blocks` scan at the torch's own coordinate and the two replies are asserted
together. Leg P flaked once on its pre-existing furnace/barrel pairing (the
barrel is an independent 1-in-4 room roll; the first coal furnace's column had
none) — the leg now keeps sweeping rooms until one column holds both, and the
passing rerun is the evidence above. No screenshot was taken this slice: the
claim is about parsed block states, and the parsed `ctl blocks`/`ctl block`
replies are the evidence (stated per the vision ruling). Leg Q's parser was
verified offline against a synthetic readout before the game runs
(`evidence/bettermineshafts/torch-parser-probe.log`: `PARSER_OK`).

### Changelog — 0.2.13

- **New:** branch wall torches — `SmallTunnel.generateTorches`'s roll ported:
  per branch station off the support stations at `torchSpawnRate` 0.02, a
  `minecraft:wall_torch` hung at local y=2 on a side wall, its facing derived
  toward the passage centre (upstream-defect fix above). The summary counts
  `torches N`.
- **Known gaps** unchanged apart from the torches: the branch spawn-rate model
  (the port's per-segment simplification against upstream's per-position
  both-sides roll), the config file (defaults compiled in), below-floor
  corridor-leg braces; biome decorations stay
  `blocked(no-biome-or-feature-placement)` and vanilla suppression stays
  `blocked(no-disable-vanilla-structure-hook)`.

### Coverage rows updated

| Family | State |
|---|---|
| **branch wall torches (`SmallTunnel.generateTorches`)** | tested — unit seed sweep (torches only off support stations, at y=2 against a side wall, facing stepping toward the centre on every facing; red before the rule existed); leg Q: readout `torches N` ≥ 1 over the sweep, a placed branch box scanned with `ctl blocks` for `minecraft:wall_torch`, the cell read back as bare id (`ctl block`) with its facing state (`ctl blocks` single-cell) asserted toward the centre; `SELFTEST=13` counterfactual FAIL (56 seen vs 100000 demanded) |
| branch spawn-rate model, config file, below-floor braces | not ported — next families (below) |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement |
| vanilla mineshaft suppression | blocked — no-disable-vanilla-structure-hook |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Next slice

**The branch spawn-rate model** — from slice 15's `## Next slice`, restated in
slice 16's gaps: upstream rolls a branch off **both sides of every corridor
segment** at `smallShaftSpawnRate` 0.07 (`BigTunnel.buildSmallShaftsLeft/Right`,
per position along the segment), so ~94 % of starts grow at least one branch;
the port rolls once per corridor segment, giving ~25 %. Fixing it means
replacing the per-segment roll in `runtime::assemble` with upstream's
per-position both-sides placement (and the run-total/budget accounting that
follows — `MAX_PIECES` was sized for the current shape), then re-pinning the
probe/seed summaries. It fits `content`/`deep`: same `assemble` chain logic, no
new API, no new saved fields.

The fail-capable assertions: (unit) a seed sweep over `assemble` finds starts
whose branch count exceeds what one roll per segment can produce (multiple
branches off one corridor segment, at least one pair on opposite sides), with
every run still contiguous and within the 9-segment total; (in game) place
`bettermineshafts:mineshaft_oak` across the forceloaded chunks and assert a
single corridor segment in `/bettermineshafts last` carries branches on both
sides (parsed boxes straddling the corridor), with one branch cell read back
with `ctl block`. `SELFTEST=14` demanding an impossible both-sides count keeps
the leg red-capable.

After that: the config file, and the below-floor corridor-leg braces; the biome
decorations stay `blocked(no-biome-or-feature-placement)` and vanilla
suppression stays `blocked(no-disable-vanilla-structure-hook)`.

## Slice 17 — the branch spawn-rate model: per-position both-sides (0.2.14), 2026-12-11

**Taken from slice 16's `## Next slice`**: *"upstream rolls a branch off **both
sides of every corridor segment** at `smallShaftSpawnRate` 0.07
(`BigTunnel.buildSmallShaftsLeft/Right`, per position along the segment), so
~94 % of starts grow at least one branch; the port rolls once per corridor
segment, giving ~25 %."* Version **0.2.13 → 0.2.14** at the unchanged pin
`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins `e59da909…`),
`content`/`deep`, LGPL-3.0-only rank 1. No publishing (the orchestrator appends
green slices to the open request for this id).

### Derivation (upstream, cited before coding)

Shallow clone `YUNG-GANG/YUNGs-Better-Mineshafts@1.21.1`
`255d1367fb3260ad44e150701a951c08be6f8c83` (on disk from earlier slices;
re-read):

- **Rate:** `ConfigModule.SpawnRates.smallShaftSpawnRate = 0.07`
  (`ConfigModule.java:29`); already the port's `SMALL_SHAFT_SPAWN_RATE`.
- **Positions, left:** `buildSmallShaftsLeft` (`BigTunnel.java:699-739`) loops
  `for (n = 0; n < (pieceLen - 1) - 4; n++)` — with `pieceLen` the segment's
  24-long main axis (`BigTunnel.java:44-47,146`), `n = 0..=18` (19 positions).
  Each position draws one `nextFloat()` (`:703`); on `< 0.07` it calls
  `generateAndAddSmallTunnelPiece(…, chainLength 0)` anchored one block
  outside the segment's left wall at along-offset `n` (`:708` NORTH case
  `minX - 1, maxZ - n`), and **after the run returns** advances
  `n += nextInt(7) + 5` (`:736`), then the loop step — 6..=12 positions.
  The branch box is five wide along the corridor
  (`BoundingBoxHelper.boxFromCoordsWithRotation`, YUNGs-API `:28-30`), so in
  this port's centred frame the head's centre is local along `n + 2` (2..=20);
  the recorded entrance sits at local `n + 1` (`:710`).
- **Positions, right:** `buildSmallShaftsRight` (`BigTunnel.java:741-781`)
  loops `for (n = 5; n < pieceLen; n++)` — `n = 5..=23`, also 19 positions,
  anchored at `n` from the wall with the five-wide box extending back, i.e.
  centred `n - 2` (3..=21), entrance at local `n - 3` (`:752`). Same roll,
  same post-hit spacing draw (`:778`).
- **Order:** `BigTunnel.addChildren` calls left then right (`:153-154`),
  after the next-segment recursion and the side rooms (`:129-150`), and each
  hit's whole run (including its recursive `nextInt(100)` segment rolls,
  `BetterMineshaftGenerator.java:31`) draws **before** the spacing draw and
  before the next position's float. A colliding box still spends its
  segment roll and the spacing draw follows regardless (`:736` is outside
  the switch).
- **The 9-total:** each hit starts its own run at `chainLength 0`
  (`generateAndAddSmallTunnelPiece`, `BetterMineshaftGenerator.java:29-106`);
  the bound is per run (ninth segment = end-of-chain piece, `:35`), with
  intersection continuations counted inside it (the port's reserved-slot
  accounting, slices 10–11). There is no cross-run cap upstream.
- **Rate arithmetic:** a segment with no branch needs 38 misses
  (0.93^38 ≈ 6.4 %), so ~93.6 % of **segments** grow a branch (the slice-16
  proposal's "~94 % of starts" was this per-segment figure); a start of two
  to four segments with no branch at all is well under 1 %. The port's old
  model measured **451/2000 = 22.6 %** of starts branched (red run below),
  against the brief's ~25 % estimate.

### What it adds

- **`runtime::assemble`'s branch slot replaced:** the one
  `next_f32() < 0.07` + random-side roll per segment is now upstream's two
  sweeps in order — left centres 2..=20, right centres 3..=21
  (`SMALL_SHAFT_LEFT/RIGHT_FIRST_CENTRE`, `SMALL_SHAFT_SWEEP_POSITIONS = 19`),
  one float per position, the run placed whole at a hit, then
  `centre += next_i32(7) + 5 + 1`. Every other piece rule (roll table,
  worklist, reserved 9-accounting, openings, room roll after the sweeps) is
  byte-identical.
- **`MAX_PIECES` 50 → 302:** the worst legitimate assembly is now
  1 entrance + 1 tunnel + 4 corridors + 4 segments × 8 runs × 9 pieces
  (four hits per side at minimum spacing 6 over 19 positions:
  `MAX_BRANCH_RUNS_PER_SEGMENT`) + 4 rooms + 4 dungeons. Measured assemblies
  never approach it (below), so the budget bounds a `/place` without
  truncating a generable start, as before.
- **Measured distribution** (seeds 0..2000 through `assemble_with`, temp
  print removed after measuring): **2000/2000 starts grew a branch run,
  1866/2000 (93.3 %) have a segment straddled on both sides, mean 52.3
  pieces, max 78, truncated 0**.

**Deviations recorded:** (1) the sweeps themselves are upstream's (positions,
rate, spacing, left-before-right, run-before-spacing), but the port keeps its
standing draw order around them: corridor segments are placed sequentially
with their branches (then the one room roll) instead of upstream's
depth-first `addChildren` (next segment, rooms, then shafts). Reordering the
whole chain was out of this slice's scope ("keeping every other piece rule
identical"); the port's order is deterministic and pinned by its summaries.
(2) Upstream anchors a head's box corner at `n`; the port's centred
`piece_box` frame places the same five-wide box centred at `n + 2` / `n - 2`,
which is the box upstream's helper computes (`maxZ = z + 4` for east).
No new saved fields: a head is a piece, not piece state.

### Summary strings re-pinned (complete inventory)

Every pinned summary/count the change moved, measured then written:

| Where | Before | After |
|---|---|---|
| probe (seed 1274), unit + leg A + header comment | `15 pieces (… branch 6, stairs 2, … room 1, ore deposits 1, … torches 0)` | `59 pieces (entrance 1, corridor 4, branch 38, stairs 7, turns 3, intersections 2, intersections5 0, room 0, ore deposits 4, zombie rooms 0, dungeons 0, tunnels 0, minecarts 0, torches 6)` |
| probe test's kind strings | `stairs 2`, `ore deposits 1`, `branch 6` | `stairs 7`, `ore deposits 4`, `branch 38` |
| `a_normal_start…` test | seed 75, `16 pieces (… branch 4, stairs 3, …)` | seed **135** (75 draws no room now; 135 keeps room 1 + dungeons 1), `52 pieces (… branch 31, stairs 6, turns 3, intersections 3, … room 1, ore deposits 2, … dungeons 1, … minecarts 2, torches 7)` |
| `a_corridor_opens_its_wall…` | seed 320 | seed **135** (320 draws no room) |
| `a_small_budget…` | `TestRandom` seed 7 | seed **5** (prefix equality incl. openings holds there; measured, not assumed) |
| e2e leg A | `EXPECTED_PIECES=15` (SELFTEST=2 → 16; header comment) | `59` (SELFTEST=2 → 60) |

The three older sweep tests that counted **consecutive** run pieces as one
run (intersection4, intersection5, end-piece totals) and the two contiguity
sweeps that cleared predecessors only on non-run pieces now group by run
**heads** — a piece one block outside a corridor wall, running outward,
overlapping the segment (`run_head_corridor`, the same predicate leg R
parses in game). The 9-segment assertion per run is unchanged; only its
scoping to one run is correct now that a segment starts several.

### TDD

Red first (`evidence/bettermineshafts/spawnrate-red.log`, remote runner,
exit 101 ×2): `a_seed_sweep_finds_a_corridor_segment_straddled_by_branches_on_both_sides`
(*"no seed in 0..2000 straddled one corridor segment…"* — impossible by
construction on one roll per segment, and it also asserts every run stays
within the 9-total) and
`branch_yield_over_a_seed_sweep_matches_the_per_position_rate`
(*"only 451/2000 starts grew a branch run"*). Green: **66 passed, 0 failed**
(the two new tests; the probe's `stairs 7` keeps leg A's `stairs [1-9]`
assertion honest without touching it).

### Harness defects fixed while gating (leg anchors re-derived, thresholds untouched)

- **Leg G's wave bound.** The first default run failed at leg G: sweep 1
  found `iron_bars=3 crafting_table=0`, sweep 2 (which replaces the scan
  files) found `iron_bars=0 crafting_table=1`, and the 2-wave bound expired
  — the pairing must hold in one sweep, so the bound is now 4 waves. Same
  `>= 1` of each assertion, same-sweep readbacks.
- **Leg P's room pairing.** The second default run failed at leg P: with
  branch-heavy starts the cart sweep reaches its target after ~6 placements,
  so only 4 room starts were collected, and none paired a coal furnace with
  its independent 1-in-4 barrel in one 16×16 column. The leg now collects 8
  room starts, and for a coal furnace whose column has no barrel it checks
  the neighbouring columns (brick-floor signature required) — the room is
  10×5 with the barrel seven cells from the furnaces, so a pair can straddle
  a column edge. The furnace-coal and barrel readbacks are unchanged.
  (First default run kept as `e2e-spawnrate-default.log`'s predecessor —
  overwritten by the green reruns at the same path, as in slices 9–16; the
  two failures are recorded here and in this section's text.)
- **Leg R's parser** was verified offline before the game runs
  (`spawnrate-parser-probe.log`: positive synthetic `FOUND=1`, negative
  `FOUND=0`); the first probe draft swapped the adjacency/overlap axes and
  found 0 on the positive case, which the probe caught before any game run.

### Verification (this job, 2026-12-11; `BUILD_LOCAL` unset for every compile/test/package/e2e step — remote-forwarded — except two scoped local steps: `cargo fmt --manifest-path` (the remote runner does not pull source edits back) and the `launcher-game.sh build` game build (the slice-13–16 local shape; one retry past another agent's native-build lock, attempt 3 green))

| Check | Evidence |
|---|---|
| `cargo test --offline` | **66 passed, 0 failed** (red in `spawnrate-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **114,409 B**, SHA-256 `2771513abcea3e2ce57a1262f09ca06cf24fa7b607fd7d6b7ccb8388f250cb0b`, **42 entries**, version **0.2.14** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| `verify-sdk-package.py bettermineshafts` | **1/1** (114,409 B / `2771513a…`, runtime byte-identical, package matches tree, skills PASS; its test-log line cites the older `turn-test2.log` — the 66-test run is in `spawnrate-ladder.log`) |
| ladder log | `evidence/bettermineshafts/spawnrate-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| e2e default (legs A–R) | **PASS + `E2E EXIT:0`** (`e2e-spawnrate-default.log`): leg R found a straddled segment at the first placement (chunk 61,61, corridor facing north `[975,4,905]..[983,11,928]`); east head `[984,4,911]..[991,8,915]` scanned `oak_planks=79 rail=2`, `ctl block 986 5 913 -> minecraft:rail` |
| e2e `SELFTEST=14` | **FAIL + `E2E EXIT:1`** (`e2e-spawnrate-selftest14.log`): demanded 100000 both-sides segments; both sweeps found **432** — `FAIL: no placed start showed a 100000 corridor segment straddled by branches on both sides (found 432)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-spawnrate-control.log`): id refused, ladder/rail/planks/ice/iron-bars/crafting-table all 0 in the site column |
| prior legs | A–Q green in the same default run (probe readout `59 pieces`, ice palette, stair rail, room bricks/decorations, hanging beam, branch run, turn corner, intersections I4/I5, ore/zombie, dungeon, surface tunnel, minecart selector, branch torches all re-asserted) |

Leg R verbatim (default run):

```
== R: a corridor segment straddled by branch heads on both sides (per-position sweeps) ==
  chunk 61,61: bettermineshafts: last start chunk 61,61 at [979, 4, 979] -> 49 pieces (entrance 1, corridor 4, branch 34, stairs 3, turns 3, intersections 0, intersections5 0, room 0, ore deposits 4, zombie rooms 0, dungeons 0, tunnels 0, minecarts 3, torches 3)
  straddled segments at chunk 61,61: found=1
  both-sides segments: found=1 (need >= 1), chunk 61,61 corridor facing north box 975 4 905 983 11 928, SELFTEST=0
  straddle head (branch facing east at chunk 61,61) box [984,4,911]..[991,8,915]: oak_planks=79 rail=2 powered_rail=0
ctl block 986 5 913 -> minecraft:rail (inside the branch head straddling corridor facing north at chunk 61,61)
PASS: bettermineshafts — …
E2E EXIT:0
```

No screenshot was taken this slice: the claim is about parsed piece boxes
and scanned block counts, and the parsed `ctl blocks` numbers are the
evidence (stated per the vision ruling). Leg R's parser was verified
offline against synthetic readouts before the game runs (above).

### Changelog — 0.2.14

- **New:** upstream's branch spawn-rate model — branches roll off **both
  sides of every corridor segment at 0.07 per position** (19 left + 19 right
  centred positions, spacing draw after each hit's run), replacing the
  per-segment single roll. Measured: every start now grows a branch
  (2000/2000 seeds; was 451/2000) and 93.3 % straddle a segment on both
  sides. `MAX_PIECES` raised to the new worst legitimate assembly (302).
- **Fixed (harness):** leg G's wave bound (2 → 4, same-sweep pairing) and
  leg P's room collection (4 → 8 starts, neighbouring-column barrel check),
  both exposed by the branch-heavy layouts. No assertion threshold changed.
- **Known gaps** unchanged apart from the spawn model: the config file
  (defaults compiled in), below-floor corridor-leg braces; biome decorations
  stay `blocked(no-biome-or-feature-placement)` and vanilla suppression stays
  `blocked(no-disable-vanilla-structure-hook)`.

### Coverage rows updated

| Family | State |
|---|---|
| **branch spawn-rate model (per-position both-sides)** | tested — unit sweeps (both-sides straddle off one segment within the per-run 9-total; branch yield 2000/2000 vs the old model's 451/2000, red first); leg R: corridor box + opposite-wall heads parsed from `/bettermineshafts last`, head box scanned with `ctl blocks`, one rail cell read back with `ctl block`; `SELFTEST=14` counterfactual FAIL (432 straddles seen vs 100000 demanded) |
| config file, below-floor braces | not ported — next families (below) |
| biome decorations | blocked — `blocked(no-biome-or-feature-placement)` |
| vanilla mineshaft suppression | blocked — `blocked(no-disable-vanilla-structure-hook)` |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Next slice

**The config file** — from slice 17's gaps: *"the config file (defaults
compiled in)"*. Upstream's `ConfigModule` defaults (`ConfigModule.java:4-36`:
`minY -55` / `maxY 30`, every `SpawnRates` value this port compiles in as
consts, the ore weights, `smallShaftPieceChainLength = 9`) are read from a
mod config file upstream; the port has no equivalent, so a user cannot
re-rate anything. It fits `content`/`deep`: thread the rates through
`LayoutRequest` the way `leg_variant` already threads (pure `runtime.rs`,
no new saved fields — a rate changes generation, not saved pieces), gated
first on whatever config-reading surface the pin offers at generation time.
The fail-capable assertions: (unit) a seed sweep over `assemble` with a
non-default request (e.g. `smallShaftSpawnRate = 0` and `= 1`) shows zero
branch heads / a head at every enumerated position respectively, with the
default request reproducing today's summaries byte-for-byte; (in game)
place `bettermineshafts:mineshaft_oak` and assert `/bettermineshafts last`
reports the configured rate's effect (branch-head count over the sweep
parsed from the readout) with one branch cell read back — or, if the pin
has no config-read surface, record `blocked(<symbol>)` with the same sweep
as the unit evidence. `SELFTEST=15` demanding an impossible count keeps the
leg red-capable.

After that: the below-floor corridor-leg braces; the biome decorations stay
`blocked(no-biome-or-feature-placement)` and vanilla suppression stays
`blocked(no-disable-vanilla-structure-hook)`.

## Slice 18 — the config file: `ConfigModule` through `LayoutRequest` (0.2.15), 2026-12-11

**Taken from slice 17's `## Next slice` above** (quoted there): *"**The config
file** — thread `ConfigModule`'s defaults/rates through `LayoutRequest`
(gated first on the pin's config-read surface; `blocked(<symbol>)` if
none). Assertions: unit sweep at rate 0/1 (zero heads / head at every
position, defaults byte-identical summaries); in game parse the configured
effect from `/bettermineshafts last` + one branch cell readback;
`SELFTEST=15`."* Version **0.2.14 → 0.2.15** at the unchanged pin
`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins `e59da909…`),
`content`/`deep`, LGPL-3.0-only rank 1. No publishing (the orchestrator
appends green slices to the open request for this id). The red tests for
this slice were already in `src/runtime.rs` when this session took over
(the previous agent died after writing them); they were re-verified red
before any implementation (below) and implemented against unchanged.

### Gate — the pin's config-read surface at generation time (measured first)

- **`ConfigKind::Server` loads per world, before generation.**
  `ports/_shared/sdk/11cd443/crates/horizon-mod-vocab/src/game.rs:227-238`:
  Server is "the server, before `server_about_to_start`, for each world it
  opens: the world's `serverconfig/<file>` when there is one, else
  `config/<file>`". `Config::new` (`:263-270`) names the default file
  `<mod id>-server.toml`; `Config.file(...)` (`:272-275`) overrides it.
- **Hooks.** `register_configs` (`hooks/mod_configs.rs:19`, collect: push a
  `Config` with the text written to `config/` when missing), `config_loading`
  (`:33`; a Server one fires "before `server_about_to_start`", `:23-24`),
  `config_reloading` (`:45`; the game polls mtimes once a second, `:35-38`),
  `config_unloading` (`:56`, Server only).
- **Generation has no Host.** `StructureType::find_generation_point` receives
  only a `GenerationContext`, so the parsed settings must live where the
  registered type can read them: a `Mutex<Config>` static in `support`
  (the betterdungeons pattern, `ports/betterdungeons/src/support.rs:66`,
  read in its `generate` at `:537` — a pointer, re-measured here rather
  than assumed). **Gate passed** — no `blocked(<symbol>)` was needed.
- **Measured in game (leg S below):** on first launch the game wrote
  `<gameDir>/config/bettermineshafts-server.toml` with our default text
  (the `config/` fallback; no world `serverconfig/` copy existed).
  Rewriting `smallShaftSpawnRate = 1` there and relaunching the same world
  made `/bettermineshafts status` print `smallShaftSpawnRate=1` and the
  placed start's snapshot carry the same value with branch pieces grown
  under it (68 pieces, branch 41 at chunk 61,61, against the default run's
  49/34 at the same chunk). The `serverconfig/` precedence itself was not
  exercised; the fallback path was.

### The full `ConfigModule` inventory (23 keys, every default)

Upstream defaults from `ConfigModule.java:4-36` (shallow clone
`YUNG-GANG/YUNGs-Better-Mineshafts@1.21.1`, re-read this slice), ranges from
`BMConfigNeoForge.java` / `ConfigOresNeoForge.java` /
`ConfigSpawnRatesNeoForge.java` (`defineInRange` bounds; `minY`/`maxY` and
`disableVanillaMineshafts` are plain `define`s). Runtime consumer in this
port per key:

| Key (file spelling) | Default | Range | Consumer in the port |
|---|---|---|---|
| `disableVanillaMineshafts` | `true` | bool | **none — recorded-not-threaded**: parsed, stored and named in the readout, but the pin has no vanilla-structure-disable hook (`blocked(no-disable-vanilla-structure-hook)`, unchanged) |
| `minY` | `-55` | unclamped | `support::find_generation_point` floor draw |
| `maxY` | `30` | unclamped | same |
| `[ores] enabled` | `true` | bool | `assemble` end-of-chain gate (disabled ⇒ the end segment places nothing, upstream's null return) |
| `[ores] cobble/coal/iron/redstone/gold/lapis/emerald/diamond` | `50/20/9/7/7/3/3/1` | `0..=100` each | `OreType::from_roll_with` cumulative thresholds |
| `[spawnRates] lanternSpawnRate` | `0.0067` | `0..=1` | `pieces::lanterns` |
| `[spawnRates] torchSpawnRate` | `0.02` | `0..=1` | `runtime::branch_torch_cells_for_piece_with` |
| `[spawnRates] workstationSpawnRate` | `0.025` | `0..=1` | `assemble` room roll |
| `[spawnRates] workstationDungeonSpawnRate` | `0.25` | `0..=1` | `assemble` dungeon roll |
| `[spawnRates] smallShaftSpawnRate` | `0.07` | `0..=1` | `assemble` per-position branch sweeps |
| `[spawnRates] cobwebSpawnRate` | `0.15` | `0..=1` | `pieces::cobwebs` |
| `[spawnRates] smallShaftChestMinecartSpawnRate` | `0.00125` | `0..=1` | `minecart_cells_for_piece_with` (branch) |
| `[spawnRates] smallShaftTntMinecartSpawnRate` | `0.0025` | `0..=1` | same |
| `[spawnRates] mainShaftChestMinecartSpawnRate` | `0.01` | `0..=1` | `minecart_cells_for_piece_with` (corridor) |
| `[spawnRates] mainShaftTntMinecartSpawnRate` | `0.0025` | `0..=1` | same |
| `[spawnRates] zombieVillagerRoomSpawnRate` | `2` | `0..=100` | `assemble` end-of-chain roll |
| `[spawnRates] smallShaftPieceChainLength` | `9` | `0..=1000` | `assemble` run bound (`max_segments`, end guard, intersection/turn guards) |

**Deviation (file spelling):** the pin hands the mod the file's text and
the mod parses it; upstream's NeoForge spec writes spaced display names
("Lantern Spawn Rate") under pushed categories. The port's file uses the
`ConfigModule` field names (`lanternSpawnRate` …) under `[ores]` /
`[spawnRates]` — ours to define, round-tripped by `Config::format` /
`Config::parse` and in force in leg S. **Deviation (reload):** upstream's
keys are `worldRestart`; the pin's 1-second reload poll re-parses live, so
an edited rate applies to the next generation without a restart (a placed
start keeps its snapshot). **Deviation (inverted Y range):** `maxY < minY`
generates nothing (`range <= 0` returns `None`) instead of drawing against
a non-positive bound.

### What it adds

- **`runtime::Config`** — the 23 keys with `DEFAULT` at the jar values,
  `parse` (tolerant TOML-ish reader: missing/malformed keeps the default,
  out-of-range clamps to the spec bounds above) and `format` (the default
  file's text; round-trips exactly). Threaded through
  `LayoutRequest::config` like `leg_variant` before it; `Assembly`
  snapshots it, so `/bettermineshafts last` names the values in force at
  generation time. No new saved fields: a rate changes generation, not
  saved pieces, and `load_piece` decorates a reloaded piece with the
  settings then in force.
- **`assemble` consumes the config:** branch sweep rate, workstation and
  dungeon rolls, zombie percent, ores-enabled end gate, ore weights
  (`OreType::from_roll_with`, defaults reproducing the pinned thresholds),
  and the configured chain length (run total, end guard
  `chain > length - 2`, intersection/turn/stair guards; the degenerate
  length 0 still places its first segment as the end piece, as upstream).
  Writer-side rates thread through `Piece::config` (lanterns, cobwebs) and
  the `_with` count rules (`minecart_cells_for_piece_with`,
  `branch_torch_cells_for_piece_with`); the unconfigured functions remain
  as `Config::DEFAULT` wrappers for their existing callers/tests.
- **Glue:** `register_configs` pushes
  `Config::new("bettermineshafts", ConfigKind::Server, default).file("bettermineshafts-server.toml")`;
  `config_loading`/`config_reloading` parse into the static slot;
  `config_unloading` restores the defaults. `/bettermineshafts status`
  gained a `config …` line naming the values in force; the probe line is
  unchanged (the probe always assembles under `Config::DEFAULT`).

### Port defect found and fixed while gating

**The first chain-length cut let a run place a tenth segment.** The
end-of-chain exemption I added for the length-0 case (`!at_end` guarding
the run-total bound) also exempted any queued `chain = 8` segment after
the run's nine slots were spent, so breadth-first siblings grew a tenth
piece: four older sweeps failed (`a_seed_sweep_finds_a_corridor_segment_straddled…`
and the intersection/end-piece sweeps: "run exceeds the 9-segment total",
seed 0). Fixed by narrowing the exemption to the degenerate case only
(`max_segments == 0 && run_segments + reserved == 0`); the four sweeps
pass and the new chain-length test (length 2 and 0) still passes. The red
half is `config-green1.log` (66 passed, 4 failed), the fix is in the same
`assemble` bound check.

### TDD

Red first (`evidence/bettermineshafts/config-red.log`, remote runner,
exit 101): the four tests below against the missing API — 38 errors
(`cannot find type Config`, `LayoutRequest has no field named config`).
Green: **70 passed, 0 failed** (`config-green2.log`, and again in the
ladder). The four new tests:

- `the_config_parses_every_key_clamps_to_the_upstream_ranges_and_round_trips`
  — every key at a non-default value, several out of range (lantern 1.5→1,
  torch −0.25→0, cobble 140→100, iron −3→0, zombie 250→100, chain
  5000→1000); empty/malformed text is the defaults; `format(DEFAULT)`
  parses back to `DEFAULT`.
- `a_zero_small_shaft_rate_grows_no_branch_heads_and_one_heads_every_sweep`
  — rate 0: zero branch-family pieces over 50 seeds; rate 1: every
  corridor segment carries a run head on **both** sides over 20 seeds.
- `the_config_rates_gate_the_room_the_dungeon_the_end_pieces_and_the_writer_counts`
  — workstation 0 ⇒ no rooms; dungeon 0 ⇒ rooms but no dungeons; zombie
  100 ⇒ every end piece a zombie room, 0 ⇒ none; ores disabled ⇒ no ore
  deposits; all-cobble/all-diamond weight tables drive every deposit's
  type; zero cart/torch rates count zero; and the default config
  reproduces the unconfigured summaries byte-for-byte (seeds 0/75/135/320/1274).
- `the_chain_length_config_bounds_every_run_and_zero_ends_every_run_at_once`
  — length 2 bounds every run and still ends runs in end pieces; length 0
  grows no tunnel pieces and places immediate end pieces.

### Verification (this job, 2026-12-11; `BUILD_LOCAL` unset for every
compile/test/package/e2e step — remote-forwarded/local as the slot decides —
except two scoped local steps: `cargo fmt --manifest-path` (the remote
runner does not pull source edits back) and the `launcher-game.sh build`
game build (the slice-13–17 local shape))

| Check | Evidence |
|---|---|
| `cargo test --offline` | **70 passed, 0 failed** (red in `config-red.log`, exit 101 ×38 errors; first green attempt 66/4 in `config-green1.log`, the chain-bound defect above) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **122,317 B**, SHA-256 `5a4e1557f27e7503f3ad9de849c3d135938cf1aae75566fe72c982b1a8b47c57`, **42 entries**, version **0.2.15** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`; remote runner needs `HORIZON_SDK_BASE=…/ports/_shared/sdk/11cd443/channel` inside the command — the runner rewrites it; the first ladder attempt without it failed `fits` with "no SDK release", re-run green) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| `verify-sdk-package.py bettermineshafts` | **1/1** (122,317 B / `5a4e1557…`, runtime byte-identical, package matches tree, skills PASS; its test-log line cites the older `turn-test2.log` — the 70-test run is in `config-ladder.log`) |
| ladder log | `evidence/bettermineshafts/config-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| e2e default (legs A–S) | **PASS + `E2E EXIT:0`** (`e2e-config-default.log`): leg S found the game-written `<gameDir>/config/bettermineshafts-server.toml`, rewrote `smallShaftSpawnRate = 1`, relaunched the same world; status named `smallShaftSpawnRate=1`; the placed start at chunk 61,61 read `68 pieces (… branch 41, …)` with the rate-1 config snapshot (default run at the same chunk: 49 pieces, branch 34), and `ctl block 969 9 974 -> minecraft:rail` inside its branch box `[962,8,972]..[969,12,976]` |
| e2e `SELFTEST=15` | **FAIL + `E2E EXIT:1`** (`e2e-config-selftest15.log`): demanded 100000 branch pieces under the configured rate; the sweep found **47** (last at chunk 66,66) — `FAIL: no placed start under smallShaftSpawnRate=1 grew 100000 branch pieces (found 47)` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-config-control.log`): id refused, ladder/rail/planks/ice/fence/iron-bars/crafting-table all 0 in the site column |
| prior legs | A–R green in the same default run (probe readout `59 pieces` byte-identical to 0.2.14 under the default config, ice palette, stair rail, room bricks/decorations, hanging beam, branch run, turn corner, intersections I4/I5, ore/zombie, dungeon, surface tunnel, minecart selector, branch torches, both-sides straddle all re-asserted) |

Leg S verbatim (default run, second capture — see harness note):

```
== S: the config file — smallShaftSpawnRate = 1 written before relaunch ==
  game-written config file: /home/adlf/.cache/horizon-e2e/scratch/bettermineshafts-home.VRxvNW/config/bettermineshafts-server.toml
  its default text (head): # YUNG's Better Mineshafts settings. disableVanillaMineshafts = true minY = -55 maxY = 30 
  configured: smallShaftSpawnRate = 1
== launch (… horizon-client, headless offscreen, creative, Overworld, seed 20261105) ==
bettermineshafts: probe seed 1274 chunk 0,0, floor 0, surface 48 -> 59 pieces (…)
bettermineshafts: config minY=-55 maxY=30 oresEnabled=true smallShaftSpawnRate=1 workstationSpawnRate=0.025 workstationDungeonSpawnRate=0.25 lanternSpawnRate=0.0067 torchSpawnRate=0.02 cobwebSpawnRate=0.15 zombieVillagerRoomSpawnRate=2 smallShaftPieceChainLength=9 disableVanillaMineshafts=true
place bettermineshafts:mineshaft_oak 979 -20 979 -> Generated structure "bettermineshafts:mineshaft_oak" at 979, -20, 979
  bettermineshafts: last start chunk 61,61 at [979, 4, 979] -> 68 pieces (entrance 1, corridor 4, branch 41, stairs 13, turns 4, intersections 1, intersections5 0, room 0, ore deposits 4, zombie rooms 0, dungeons 0, tunnels 0, minecarts 3, torches 6)
  bettermineshafts: config minY=-55 maxY=30 oresEnabled=true smallShaftSpawnRate=1 …
ctl block 969 9 974 -> minecraft:rail (inside the configured-rate branch box [962,8,972]..[969,12,976] at chunk 61,61)
  configured-rate branches: branch=41 (need >= 1), chunk 61,61, SELFTEST=0
```

**Harness defect fixed while gating:** leg S's first capture placed at a
fresh site (chunks 80..85) after the relaunch and failed all six retries
with "That position is not loaded" — fresh chunks around the relaunch
point had not been received by the client when `place` ran (the forceload
reply was fine). The leg now places at the proven legs-A–R site after
`go_to_site` + `resync`, where `/place` regenerates over the saved world;
no assertion changed. The failing first capture was overwritten by the
green rerun at the same evidence path, as in slices 9–17.

No screenshot was taken this slice: the claim is about a parsed config
snapshot and a read-back cell, and the parsed `ctl` replies are the
evidence (stated per the vision ruling).

### Changelog — 0.2.15

- **New:** the config file — `bettermineshafts-server.toml`
  (`ConfigKind::Server`) registered with `ConfigModule`'s defaults (the
  game writes it under `config/` when missing, or reads the world's
  `serverconfig/` copy first). Every consumed key threads through
  `LayoutRequest`: `minY`/`maxY`, the ore enable/weights, all ten spawn
  rates, the zombie percent and the small-shaft chain length, clamped to
  the spec's ranges. `/bettermineshafts status` and `last` name the
  values in force.
- **Known gaps** unchanged apart from the config: below-floor
  corridor-leg braces (the port hangs its beam above the floor — slice 7
  deviation); biome decorations stay
  `blocked(no-biome-or-feature-placement)`; vanilla suppression stays
  `blocked(no-disable-vanilla-structure-hook)` — its key is now parsed
  and stored but still threaded to nothing.

### Coverage rows updated

| Family | State |
|---|---|
| **config file (`ConfigModule` → `LayoutRequest`)** | tested — unit parse/clamp/round-trip over all 23 keys, rate 0/1 sweeps, per-rate gating (room/dungeon/end pieces/carts/torches), chain-length bounds, default summaries byte-identical; leg S: game-written default file found and edited to `smallShaftSpawnRate = 1`, relaunch, status + `last` config snapshots parsed, branch cell read back; `SELFTEST=15` counterfactual FAIL (47 seen vs 100000 demanded) |
| `disableVanillaMineshafts` key | recorded-not-threaded — parsed/stored/read out; `blocked(no-disable-vanilla-structure-hook)` (unchanged) |
| below-floor corridor-leg braces | not ported — next family (below) |
| biome decorations | blocked — `blocked(no-biome-or-feature-placement)` |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Next slice

**The below-floor corridor-leg braces** — from slice 7's recorded
deviation and slice 17's gaps: upstream hangs its leg braces *below* the
corridor floor (variant 1: diagonal wedges at local y −1…−5 stepping away
from each leg anchor along z; variant 2: cross-beams at y −1/−2,
`BigTunnel.java:262-369`), while the port hangs its beam *above* the floor
at the vault's spring line (y=5). It fits `content`/`deep`: a
`runtime::below_floor_brace_cells(width, length, variant)` rule beside
`hanging_support_cells`, written by `pieces::corridor_legs` with the
palette's support block, no new saved fields (braces are blocks, not
piece state) and no new API.

The fail-capable assertions: (unit) a seed sweep over `assemble` finds
both variants' brace cells strictly between that variant's leg columns
(`edge` [1,7] / `inner` [2,6] of a 9-wide corridor) at local y −1..−5,
never on a leg column and never above the floor; (in game) place
`bettermineshafts:mineshaft_oak`, parse the corridor's `legs … at [lo, hi]`
line from `/bettermineshafts last`, scan the corridor box's below-floor
band with `ctl blocks` for the support block between the leg columns at
floor−1/floor−2, and read one brace cell back with `ctl block`.
`SELFTEST=16` demanding an impossible brace count keeps the leg
red-capable.

After that: the biome decorations stay
`blocked(no-biome-or-feature-placement)` and vanilla suppression stays
`blocked(no-disable-vanilla-structure-hook)`.

## Slice 19 — below-floor corridor-leg braces; the y=5 beam removed (0.2.16), 2026-12-11

**Taken from slice 18's `## Next slice`**: *"**The below-floor corridor-leg braces** — upstream
hangs its leg braces *below* the corridor floor (variant 1: diagonal wedges at local y −1…−5
stepping away from each leg anchor along z; variant 2: cross-beams at y −1/−2,
`BigTunnel.java:262-369`), while the port hangs its beam *above* the floor at the vault's
spring line (y=5)."* Version **0.2.15 → 0.2.16** at the unchanged pin
`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` (mixins `e59da909…`), `content`/`deep`,
LGPL-3.0-only rank 1. No publishing (the orchestrator appends green slices to PR #1928).

### Derivation — both upstream variants (shallow clone `YUNG-GANG/YUNGs-Better-Mineshafts@1.21.1`
`255d1367fb3260ad44e150701a951c08be6f8c83`, re-read on disk, left in place as in slices 16–18)

- **Selection:** `generateLegs` splits on the palette's `legVariant`
  (`BigTunnel.java:253-260`): `EDGE` → `generateLegsVariant1`, anything else →
  `generateLegsVariant2`. The enum is `EDGE("edge")` / `INNER("inner")`
  (`BetterMineshaftConfiguration.java:135-137`); the carried configs name `edge` for eleven
  variants and `inner` for ice and mushroom (`data/bettermineshafts/worldgen/structure/*.json`).
  Corridor dims are 9×8×24 (`BigTunnel.java:44-51`: `LOCAL_X_END=8`, `LOCAL_Z_END=23`).
- **Variant 1 (`EDGE`, `:262-339`):** legs via `generateLegOrChain`
  (`BetterMineshaftPiece.java:259-302`) at x=1 and x=`LOCAL_X_END-1`=7, z anchors 0, 11, 12
  and `LOCAL_Z_END`=23. Only a *successfully generated* leg (no lava below; a lava column
  becomes a hanging chain instead and returns false) trails wedges of the **support block**
  (`config.blockStates.supportBlockState`, with wall/fence north-south-tall property
  adjustments at `:264-272`; `minecraft:oak_fence` in the oak config) **on the leg column
  itself**, stepping down-forward along z — e.g. anchor z=0: y−1 z1..5, y−2 z1..3, y−3
  z1..2, y−5..−4 z1 (`:283-286`); mid anchors step the other way (z=11: y−1 z6..10, …,
  `:290-293`). Written with `replaceAirOrChains` (air/chains only).
- **Variant 2 (`INNER`, `:341-369`):** legs via plain `generateLeg`
  (`BetterMineshaftPiece.java:248-257`) at x=2 and x=`LOCAL_X_END-2`=6, stations z+1 for
  z=0,7,14,21 (`:343-345`). The braces are written with the **leg randomizer**
  (`legSelector`, not the support block): y−1 full-width x1..7 over z..z+2 (`:347`), y−1
  singles on the leg columns at z+3 and z+6 (`:349-355`), a y−1 rectangle x3..5 over
  z+3..z+6 (`:352`), and y−2 singles (leg columns at z and z+2; x=1,3,5,7 at z+1)
  (`:357-367`). In the ice config the leg randomizer and the support block are both
  `packed_ice` (blue-ice entries aside), so the distinction is invisible there.
- **Port inventory before (measured):** `pieces::corridor_legs` drew each leg line every
  z (skipping non-air cells at y=1) and then wrote `hanging_support_cells` — complete
  support-block rows at local y=5, stations z=1,8,15,22, strictly between the leg columns.
  That beam is **not an upstream leg feature**: upstream's above-floor support furniture is
  the separate rolled `generateBigSupports`/`generateSmallSupports` passes (`:427-509`),
  which this port already writes in `pieces::corridor_supports` (unchanged here).

### What changed

- **`runtime::below_floor_brace_cells(width, length, variant)`** replaces
  `hanging_support_cells`/`HANGING_BEAM_Y` (both removed, with the hanging unit test): at
  variant 2's leg stations (every seven blocks from local z=1 — 1, 8, 15, 22 on the
  24-long corridor), two stacked cross rows at local y=−1 and y=−2 of the palette's
  support block span the columns strictly between that variant's leg columns
  (`edge` x2..6 → 40 cells per corridor; `inner` x3..5 → 24). No cell is ever on a leg
  column or at/above the floor.
- **`pieces::corridor_legs`** writes those cells after the legs, in place of the y=5 beam.
  **The y=5 beam is removed** — writer and pure rule gone; nothing above the floor changed
  (`corridor_supports` still writes upstream's rolled big/small support furniture there).
- **No new saved fields, no new API:** braces are blocks, not piece state; every saved tag
  from earlier versions loads unchanged, and the brace columns derive from the piece's
  already-saved `legVariant`.

**Normalization deviations (recorded, per the brief's sweep):** (1) variant 1's wedges sit
*on* the leg columns stepping along z and only trail successful legs; the port generalizes
variant 2's cross-beam shape to both variants — rows *between* the columns at the leg
stations, unconditionally. (2) Variant 2's braces use the leg randomizer; the port uses the
support block for both variants (the brief's in-game scan reads the support block; the
distinction is invisible in the ice config, where both are `packed_ice`). (3) The writer
overwrites (`set` where visible) instead of upstream's air-only `replaceAirOrChains`, so
braces materialize below the floor in solid terrain — invisible there, and identical to
upstream wherever the cells below a corridor are air.

### TDD

Red first (`evidence/bettermineshafts/brace-red.log`, remote runner, exit 101):
`below_floor_braces_span_between_the_leg_lines_below_the_floor` against the missing API —
4 errors (`cannot find function below_floor_brace_cells`). Green: **70 passed, 0 failed**
(the hanging test was replaced by the brace sweep, so the count is unchanged): both
variants sweeped — every cell strictly between that variant's leg columns, at y∈{−1,−2}
(inside the brief's −5..−1 band), stations [1, 8, 15, 22], each station row spanning the
whole gap, edge wider than inner, and no cell at or above the floor.

### Verification (this job, 2026-12-11; `BUILD_LOCAL` unset for every compile/test/package/e2e
step — remote-forwarded/local as the slot decides — except two scoped local steps:
`cargo fmt --manifest-path` (the remote runner does not pull source edits back) and the
`launcher-game.sh build` game build (the slice-13–18 local shape))

| Check | Evidence |
|---|---|
| `cargo test --offline` | **70 passed, 0 failed** (red in `brace-red.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **122,875 B**, SHA-256 `ef2d2a9a90c7ab04f90c0a917fe4e999348def247dcd87ecb6a7996c68355ade`, **42 entries**, version **0.2.16** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`; remote runner needs `HORIZON_SDK_BASE=…/ports/_shared/sdk/11cd443/channel` inside the command) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| `verify-sdk-package.py bettermineshafts` | **1/1** (122,875 B / `ef2d2a9a…`, runtime byte-identical, package matches tree, skills PASS; its test-log line cites the older `turn-test2.log` — the 70-test run is in `brace-ladder.log`) |
| ladder log | `evidence/bettermineshafts/brace-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| e2e default (legs A–S) | **PASS + `E2E EXIT:0`** (`e2e-brace-default.log`): leg H re-derived — corridor 2 `[1030,-52,1023]..[1053,-45,1031]` facing east, `legs edge at [1024, 1030]`; below-floor scan (floor−5..ceiling) found **between=40, onlegs=0, station row 5/5 at y=−53, above-floor row at floor+5 = 0/5**; `ctl block 1038 -53 1025 -> minecraft:oak_fence` |
| e2e `SELFTEST=16` | **FAIL + `E2E EXIT:1`** (`e2e-brace-selftest16.log`): `FAIL: no 100000-cell below-floor brace span between the leg lines: 40` |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-brace-control.log`): id refused, ladder/rail/planks/ice/iron-bars/crafting-table/fence all 0 in the site column |
| prior legs | A–G and I–S green in the same default run (probe readout `59 pieces` byte-identical under the default config, ice palette, stair rail, room bricks/decorations, branch run, turn corner, intersections I4/I5, ore/zombie, dungeon, surface tunnel, minecart selector, branch torches, both-sides straddle, config rate legs all re-asserted). The only leg anchor re-derived is **H itself** (above-floor beam → below-floor braces; threshold ≥1 unchanged, `SELFTEST=4` kept as an alias of 16). No screenshot was taken: the claim is about scanned counts below the floor, and the parsed `ctl blocks` numbers are the evidence (stated per the vision ruling; the old beam screenshot block was removed with the beam). |

Leg H verbatim (default run):

```
== H: the corridor legs' below-floor braces hang between the leg lines (0.2.16) ==
  chunk 64,64: bettermineshafts: corridor 2 box [1030, -52, 1023]..[1053, -45, 1031] facing east legs edge at [1024, 1030]
  below-floor braces: floor=-52 y=-53 between=40 onlegs=0 stationRow=5/5 aboveRowAtFloorPlus5=0/5 (facing east)
ctl block 1038 -53 1025 -> minecraft:oak_fence (a below-floor brace cell between legs at [1024, 1030])
  below-floor braces: between=40 (need >= 1), legs [1024, 1030] at y -53, above-floor beam row=0 (incomplete), SELFTEST=0
PASS: bettermineshafts — …
E2E EXIT:0
```

### Changelog — 0.2.16

- **Fixed:** the corridor-leg braces now hang **below** the floor as upstream does —
  support-block cross rows at the leg stations (local y −1/−2), strictly between the leg
  columns for both `edge` and `inner`, in `pieces::corridor_legs`. The slice-7 above-floor
  beam at the vault spring line (an invented feature, not upstream's leg geometry) is
  removed; upstream's rolled above-floor support furniture is unchanged.
- **Known gaps** unchanged apart from the braces: biome decorations stay
  `blocked(no-biome-or-feature-placement)`; vanilla suppression stays
  `blocked(no-disable-vanilla-structure-hook)` (its config key parsed but threaded to
  nothing); the variant-1 wedge-on-leg-column shape and variant 2's leg-randomizer block
  choice are normalized deviations (above), not faithful geometry.

### Coverage rows updated

| Family | State |
|---|---|
| **below-floor corridor-leg braces (`BigTunnel.generateLegsVariant1/2`)** | tested — unit sweep over both variants (cells strictly between leg columns at y −1/−2, stations [1,8,15,22], none on a leg column, none at/above the floor; red before the rule existed); leg H re-derived: `legs … at [lo, hi]` parsed from `/bettermineshafts last`, below-floor band scanned with `ctl blocks` (**40** brace cells between the columns, 0 on them, complete 5/5 station row), one brace cell read back with `ctl block`, no complete beam row at floor+5 (0/5 — the old y=5 beam is gone); `SELFTEST=16` counterfactual FAIL (40 seen vs 100000 demanded) |
| biome decorations | blocked — `PieceContext` has no biome and no configured-feature placement: `blocked(no-biome-or-feature-placement)` |
| vanilla mineshaft suppression | blocked — no engine hook to disable a vanilla structure: `blocked(no-disable-vanilla-structure-hook)` (config key recorded-not-threaded) |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Next slice

No unbuilt piece family remains. The two standing blocked gaps stay
blocked at this pin: biome decorations (`blocked(no-biome-or-feature-placement)` —
`PieceContext` has no biome and no configured-feature placement) and vanilla suppression
(`blocked(no-disable-vanilla-structure-hook)` — re-check both at every new pin before other
work). The nearest honest remaining slice is **faithful variant geometry**: upstream
variant 1's wedges on the leg columns trailing only successful legs, and variant 2's
leg-randomizer block choice (slice 19's recorded normalizations) — it fits `content`/`deep`
(same `pieces::corridor_legs`, no new API), and its in-game assertion is the same leg-H scan
with the block id per variant read back (`packed_ice`/blue-ice for inner, support wedges on
the leg columns for edge). It is a fidelity slice, not a missing family, so it should only be
scheduled when a pin change or a reviewer asks for exact wedge shapes.

## Slice 20 — biome/suppression re-gate at 11cd443; faithful variant leg geometry (0.2.17), 2026-12-14

**Taken from the brief** (`var/migration/brief-slice-bettermineshafts-biomeregates.md`): gate-first
re-check of the two standing blocked gaps at pin `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`
(mixins `e59da909…`), then the recorded fallback if both stay absent. Version
**0.2.16 → 0.2.17** (verified unused), `content`/`deep`, LGPL-3.0-only rank 1. No publishing
(the orchestrator appends green slices to the open request for this id). Evidence:
`ports/_shared/evidence/bettermineshafts-biomeregates/gate.log`.

### Gate first — both axes re-measured at 11cd443

**Biome decorations: `blocked(no-biome-or-feature-placement)` — stands.**

- `PieceContext` (`crates/horizon-mod-vocab/src/world/structure_type.rs:286-323` at the pin;
  SDK `surface.json` traits[115]) exposes exactly 13 methods — `metadata`, `chunk`,
  `chunk_box`, `random`, `state`, `state_with`, `is_air`, `block`, `set_block`, `height`,
  `solid_render`, `entity`, `block_entity`. No biome read, no configured-feature placement.
  The module header is explicit: "There is no `Host` here" (`:8-15`), and `after_place`
  receives the same `PieceContext` (`:78-84`).
- The `LevelRef` surfaces the brief names exist but only on the server `Host`, unreachable
  during generation: `level_biome_at` (`host/levels.rs:124`, Side: server),
  `level_set_biome` (`:1722`), `level_find_closest_biome` (`:39`), and
  `level_generate_tree` (`:1701`, configured feature by id). None is callable from
  `post_process`.
- `GenerationContext::noise_biome` (`structure_type.rs:274`) answers at start-find only and
  returns an opaque `BiomeId` (`:231-236`, `pub(crate)` index, constructor hidden in
  `__private`, `exports/structure_type.rs:7-11`): equality only, no name or tag resolution
  anywhere in the vocab (`BlockMetadata` has no biome method), and
  `column_has_valid_biome` (`:277`) is a boolean against the structure's own biomes. It
  cannot select snow/cactus/mushroom decoration kinds per piece.
- `BiomeModifiersRegistrar` (`parts/biome_modifiers.rs:28-51`) adds/removes features and
  spawns on named biomes when the world's tables build — biome-wide, not a piece-local
  conditional placement. `VanillaStages.features`
  (`world/chunk_generator.rs:69-70`) is a stage flag for a mod's own registered chunk
  generator's level; this port registers none. `register_density_function_type`
  (`parts/dimensions.rs:72`) is terrain density. None places a configured feature inside a
  mineshaft piece or reads its biome. No placement API was invented; no tick-time retrofit
  was substituted for upstream's `postProcess` placement.

**Vanilla suppression: `blocked(no-disable-vanilla-structure-hook)` — stands.**

- Of 819 surface hooks, the structure-named ones are `structure_grow` (listen-only,
  post-hoc; `hooks/structure_grow.rs`) and `block_grow_feature` (sapling growth cancel;
  `hooks/block_grow_feature.rs`). No hook can veto a vanilla structure start.
- No `horizon:disables` key is consumed at this pin: the exact-string grep over every pin
  crate finds no consumer, and `docs/modpacks.md:765` records that nothing writes the key
  any more. A data-pack `structure_set` replacement
  (`crates/horizon-world/src/worldgen/overrides.rs:3-8,39`) would be unconditional and
  config-blind — `disableVanillaMineshafts = false` could never restore vanilla — and
  redefining a vanilla id from a mod is refused (`docs/modpacks.md:298`); `horizon:add_to`
  only appends (`docs/modding/src/how-to/content-mods.md:983-989`). The config key stays
  parsed, stored and read out, threaded to nothing (slice 18).

**Fallback gate:** slice 19's `## Next slice` records faithful variant geometry as fitting
`content`/`deep` with no new API (same `pieces::corridor_legs`), so the fallback was taken:
slice 19's two normalization deviations are now removed.

### What it adds

- **`runtime::edge_leg_braces`** replaces the normalized cross rows: the eight variant-1
  legs (x=1 and x=width−2, anchors z=0, length/2−1, length/2, length−1) each with their
  12 wedge cells on the leg column at local y −1…−5 (`BigTunnel.java:281-338`, re-read at
  clone `255d1367`).
- **`runtime::inner_leg_braces`**: variant-2's station cells (`:347-367`) — y−1 full-width
  rows, leg-column singles, the y−1 rectangle and the y−2 singles at stations
  z = 0, 7, 14, 21 — deduplicated and clamped to the segment.
- **`pieces::corridor_legs`** writes them faithfully: variant 1 trails wedges only behind
  a generated leg (`lava_below`: the `generateLegOrChain:259-270` scan — air/water down,
  lava fails the leg) in the property-adjusted support block (`wedge_support`:
  `north_wall`/`south_wall` tall, else `north`/`south` true, `up` false, via
  `BlockState::property`/`with` at resolve, `BigTunnel.java:264-272`); variant 2 fills
  per cell from the leg randomizer (`pick` over `blocks.leg_random`, as `leg()` already
  did for the leg lines).
- **Retained deviations (recorded):** the write condition stays overwrite-where-visible
  rather than upstream's air-only `replaceAirOrChains` (slice 19 deviation 3 — identical
  wherever the cells below are air, and what makes the e2e scans below solid floors
  meaningful); the leg lines still run every z (the port's standing shape, unchanged);
  the lava scan stops at the first non-air/non-water block (upstream also scans the other
  replaceable decorations — this can only succeed a leg upstream would keep scanning);
  upstream's chain-up half of `generateLegOrChain` is not replicated (as elsewhere);
  variant-2 picks re-roll per chunk pass, the leg writer's existing pattern. No new saved
  fields: braces are blocks, and every saved tag from earlier versions loads unchanged.

### TDD

Red first (`evidence/bettermineshafts/variant-red.log`, forwarded remote runner, exit 101):
`edge_leg_wedges_trail_each_anchor_leg_on_its_own_column` and
`inner_leg_braces_match_generate_legsvariant2_cells` against the missing API (2× E0425).
Green: **71 passed, 0 failed** (the normalized-cross-row sweep was replaced by the two
faithful-table tests, written from the upstream literals as independent expected sets).

### Verification (this job, 2026-12-14; `BUILD_LOCAL` unset forwarded first for every step — unit, ladder and package steps remote-forwarded green; two exact steps failed forwarded and were logged, then scoped local: the launcher build, exit 127 twice (`variant-launcher-forwarded.log` — the remote runner has no repo-level `launcher-game.sh`), and the e2e step, `missing horizon-client` EXIT:1 (`e2e-variant-forwarded-fail.log` — the remote has no launcher-exported game); scoped local steps are `cargo fmt --manifest-path`, that launcher build, and the three e2e legs)

| Check | Evidence |
|---|---|
| `cargo test --offline` | **71 passed, 0 failed** (red in `variant-red.log`; first ladder attempt failed clippy `type_complexity` on two annotations, fixed by inference, re-run green in `variant-ladder.log`) |
| `cargo clippy --offline --all-targets -- -D warnings` | exit 0 |
| `cargo fmt --check` | exit 0 |
| `cargo horizon-mod build` (×2, `cmp` identical) | **124,935 B**, SHA-256 `91b4a2f80edd7b4e7ff3dedf9c1231f5eac6c859e2d960ec9845f2428746b818`, **42 entries**, version **0.2.17** |
| `cargo horizon-mod check` / `fits --build 11cd443` | exit 0 (`native-1/11cd4438…/e59da909…`, `11cd443 made for`) |
| `tools/carry_proof.py` | PASS — 34 files identical |
| `verify-sdk-package.py bettermineshafts` | **1/1** (124,935 B / `91b4a2f8…`, runtime byte-identical, package matches tree, skills PASS; its test-log line cites the older `turn-test2.log` — the 71-test run is in `variant-ladder.log`) |
| ladder log | `evidence/bettermineshafts/variant-ladder.log` (`CHECK_EXIT:0`), copy in `repin-11cd443/sdk-ladder.log` |
| e2e default (legs A–T) | **PASS + `E2E EXIT:0`** (`e2e-variant-default.log`): leg H re-derived — corridor 2 `[1030,-52,1023]..[1053,-45,1031]` facing east, `legs edge at [1024, 1030]`; below-floor scan found **onlegs=96 between=0** (8 legs × 12 wedge cells, nothing between the columns), `ctl block 1031 -53 1024 -> minecraft:oak_fence` with full state `[east=true,north=true,south=true,…]` (the variant-1 adjustment); leg T (new): the ice corridor `legs inner at [1025, 1029]`, **166** packed_ice/blue_ice cells in the floor-2..floor-1 band, `ctl block 1030 -53 1024 -> minecraft:packed_ice` |
| e2e `SELFTEST=17` | **FAIL + `E2E EXIT:1`** (`e2e-variant-selftest17.log`): `FAIL: no 100000-cell variant-2 brace span below an inner corridor: 164`. The first attempt failed earlier at leg Q's pre-existing torch-scan flake (readout torches 3, no scanned box held one — `variant-selftest17-attempt1.log`); the rerun passed Q and failed at T as intended |
| e2e `CONTROL=1` | **FAIL + `E2E EXIT:1`** (`e2e-variant-control.log`): id refused, ladder/rail/planks/ice/iron-bars/crafting-table/oak_fence all 0 in the site column |
| prior legs | A–G and I–S green in the same default run (probe readout `59 pieces` byte-identical under the default config, ice palette, stair rail, room bricks/decorations, branch run, turn corner, intersections I4/I5, ore/zombie, dungeon, surface tunnel, minecart selector, branch torches, both-sides straddle, config rate legs all re-asserted). The only leg anchors re-derived are H (cross rows → wedges on the columns) and the new T. No screenshot was taken: the claims are about parsed block states in scanned bands, and the parsed `ctl blocks` numbers are the evidence (stated per the vision ruling). |

Legs H and T verbatim (default run):

```
== H: variant-1 leg wedges trail their successful legs on the leg columns (0.2.17) ==
  chunk 64,64: bettermineshafts: corridor 2 box [1030, -52, 1023]..[1053, -45, 1031] facing east legs edge at [1024, 1030]
  below-floor wedges: floor=-52 y=-53 onlegs=96 between=0 aboveRowAtFloorPlus5=0/5 (facing east)
  wedge cell 1031 -53 1024 -> minecraft:oak_fence[east=true,north=true,south=true,waterlogged=false,west=false] (first wedge cell of a leg at column 1024)
ctl block 1031 -53 1024 -> minecraft:oak_fence (a variant-1 wedge cell on a leg column of [1024, 1030], full state …)
  variant-1 wedges: onlegs=96 (need >= 1 and >= 12), legs [1024, 1030] at y -53, above-floor beam row=0 (incomplete), SELFTEST=0
== T: variant-2 braces fill from the leg randomizer — packed_ice/blue_ice below an inner corridor (0.2.17) ==
place bettermineshafts:mineshaft_ice 1027 -20 1027 -> Generated structure "bettermineshafts:mineshaft_ice" at 1027, -20, 1027
  chunk 64,64: bettermineshafts: corridor 2 box [1030, -52, 1023]..[1053, -45, 1031] facing east legs inner at [1025, 1029]
  inner braces: floor=-52 iceCellsInBand=166 (facing east)
  brace cell 1030 -53 1024 -> minecraft:packed_ice (a leg-randomizer brace cell)
ctl block 1030 -53 1024 -> minecraft:packed_ice (a variant-2 brace cell below the inner corridor at chunk 64,64, full state minecraft:packed_ice)
  variant-2 braces: iceCells=166 (need >= 1), legs [1025, 1029] at y -53, chunk 64,64, SELFTEST=0
PASS: bettermineshafts — …
E2E EXIT:0
```

### Changelog — 0.2.17

- **Fixed:** the corridor-leg braces now take upstream's faithful variant shapes. Variant 1
  (edge) trails property-adjusted support wedges on each generated leg's own column
  (12 cells per leg, nothing between the columns; a lava column below the anchor takes no
  wedge). Variant 2 (inner) fills its station cells from the leg randomizer instead of the
  support block. Slice 19's normalized cross rows (one shape generalized to both variants,
  support block for both) are gone; the remaining recorded deviations are the
  overwrite-where-visible write condition and the port's every-z leg lines.
- **Re-gated at 11cd443:** biome decorations stay blocked(no-biome-or-feature-placement)
  and vanilla suppression stays blocked(no-disable-vanilla-structure-hook) — both
  re-measured this slice with citations (gate section above; evidence in
  `ports/_shared/evidence/bettermineshafts-biomeregates/gate.log`).

### Coverage rows updated

| Family | State |
|---|---|
| **faithful variant leg geometry (`BigTunnel.generateLegsVariant1/2`)** | tested — unit sweeps against the upstream literals (8 legs × 12 wedge cells on their columns; variant-2 station cells clamped to the segment; red before the rules existed); leg H re-derived: `legs edge at [lo, hi]` parsed, below-floor band scanned (**96** on-column wedge cells, **0** between, no floor+5 beam row), one wedge cell read back with full adjusted state; leg T (new): ice corridor `legs inner at [lo, hi]` parsed, floor-2..floor-1 band scanned for packed_ice/blue_ice (**166** cells), one brace cell read back; `SELFTEST=17` counterfactual FAIL (164 seen vs 100000 demanded) |
| biome decorations | blocked — `blocked(no-biome-or-feature-placement)` (re-measured at 11cd443, gate section above) |
| vanilla mineshaft suppression | blocked — `blocked(no-disable-vanilla-structure-hook)` (re-measured at 11cd443, gate section above; config key recorded-not-threaded) |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review

## Next slice

No unbuilt piece family remains, and both standing blocked gaps were re-measured at 11cd443
this slice. Per the notes' standing order, **re-check both axes at every new pin before
other work**: if a pin lands a biome read or configured-feature placement on
`PieceContext`, the biome decorations are the next family (per-biome parsed assertion in
game: placed mineshaft decoration blocks per biome exact against a different-biome
control); if a pin lands a vanilla-structure disable surface (a `horizon:disables`-style
key the game consumes, or a start veto), suppression follows (vanilla mineshaft absent,
parsed, with the config key off as the counterfactual). Until then there is no honest
behaviour slice left in this port: the remaining recorded deviations (every-z leg lines
against upstream's anchor-only legs, the missing chain-up at lava legs, the
overwrite-where-visible braces) are fidelity polish to take only when a pin or a reviewer
asks for exact leg geometry.

## Slice 21 — pin recut to 7ec3f5b; both standing axes re-gated (0.2.18), 2026-12-16

**Taken from this file's tail `## Next slice`** (quoted verbatim): *"No unbuilt piece family remains, and both standing blocked gaps were re-measured at 11cd443 this slice. Per the notes' standing order, **re-check both axes at every new pin before other work**: if a pin lands a biome read or configured-feature placement on `PieceContext`, the biome decorations are the next family (per-biome parsed assertion in game: placed mineshaft decoration blocks per biome exact against a different-biome control); if a pin lands a vanilla-structure disable surface (a `horizon:disables`-style key the game consumes, or a start veto), suppression follows (vanilla mineshaft absent, parsed, with the config key off as the counterfactual). Until then there is no honest behaviour slice left in this port: the remaining recorded deviations (every-z leg lines against upstream's anchor-only legs, the missing chain-up at lava legs, the overwrite-where-visible braces) are fidelity polish to take only when a pin or a reviewer asks for exact leg geometry."*

That row is pin-gated, so it was re-gated short at the campaign pin below: **both parts stay blocked**, and no other workable Gaps/coverage row is expressible (the palette-lookup gap is still `__private`, the deviations are deferred by that same standing order, the rest are outside the package). This slice is therefore the audit-close **with the mandatory recut** (the manifest named the retired pin `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`). Version **0.2.17 → 0.2.18** (one bump for the recut; verified unused on registry main). Pin: Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110. `content`/`deep`, LGPL-3.0-only rank 1. Evidence: `ports/_shared/evidence/bettermineshafts-topup/` and the hosted run mirrors under `ports/_shared/evidence/github-actions-probes/bettermineshafts/`.

### Gate (first, before any edit)

| Gate | Result |
|---|---|
| licence | `bettermineshafts: LGPL-3.0-only  status=ported -> dispatchable`, exit 0 (rank 1, copyleft, publishable) |
| dispatch | `licence -> LGPL-3.0-only: ok`; `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0 |
| manifest at gate | version **0.2.17**, `[native] horizon = 11cd4438…` (**retired**), mixins `e59da909…` → **recut required** |
| delivered package at gate | `bettermineshafts.hmod` **124,935 B**, SHA-256 `91b4a2f80edd7b4e7ff3dedf9c1231f5eac6c859e2d960ec9845f2428746b818` (matches slice 20 and main's 0.2.17 record) |
| merge state | no open PR for the id (`gh pr list --repo horizon-rust/horizon-mods --state open --search "bettermineshafts in:title"` → `[]`); main entry head **0.2.17** sha `91b4a2f8…` (via `gh api .../contents/mods/bettermineshafts.toml`); merged #2117 (0.2.17, 2026-12-14T05:08:28Z) and #1928 (0.2.16) → **0.2.18 unused**, Update route |
| author repo | `source = "https://github.com/AdLf0208/yungs_better_mineshafts"`; `gh repo view` → PUBLIC, default branch `main` → **Tier G available**, not skipped |
| resume-check | `gh run list --repo AdLf0208/yungs_better_mineshafts` → `[]` (no hosted run before this slice), branches → `main` only, no `var/migration/slice-bettermineshafts-topup.md` existed → nothing to adopt, started fresh |

### Pin re-gates at 7ec3f5b (per part, with citations)

**Biome decorations: `blocked(no-biome-or-feature-placement)` — stands at 7ec3f5b.**

- `PieceContext` (`ports/_shared/pins/horizon-7ec3f5b/crates/horizon-mod-vocab/src/world/structure_type.rs:286-330`) still exposes exactly `metadata`, `chunk`, `chunk_box`, `random`, `state`, `state_with`, `is_air`, `block`, `set_block`, `height`, `solid_render`, `entity`, `block_entity` — no biome read, no configured-feature placement.
- `GenerationContext::noise_biome` / `column_has_valid_biome` (`structure_type.rs:273-277`) are start-find only; `BiomeId` is opaque (`:231-241`, "Do not persist it or perform arithmetic on it").
- The pin's newly present feature surface (`Registrar::register_feature_type` + `FeatureType`/`FeaturesRegistrar`, `world/feature_type.rs:1-13`) registers a mod's own feature **kind**, placed by data-pack placed features through the biome decoration steps (`:1-13`) — it cannot be invoked from a structure piece, and its `FeatureContext::biome` is *"Not yet backed: always None"* (`:118-125`).

**Vanilla suppression: `blocked(no-disable-vanilla-structure-hook)` — stands at 7ec3f5b.**

- No `horizon:disables` consumer: `grep -rn "horizon:disables" --include=*.rs crates/` → 0 hits; `docs/modpacks.md:765` still records that nothing writes it.
- The structure-named hooks at the pin are only `structure_grow` (listen-only, `hooks/structure_grow.rs:1-40`) and `structure_block_size_limit` (the `SetStructureBlock` packet's offset/size bound, `hooks/structure_block_size_limit.rs:1-30`) — neither can veto a vanilla structure start. The config key stays parsed and read out, threaded to nothing (slice 18).

**Palette lookup (the other API-shaped gap) still blocked:** `block_key` is still in `mod __private` at 7ec3f5b (`crates/horizon-mod-vocab/src/exports/registry_keys.rs:3-22`), so a data pack naming a new palette block is still out of reach.

### Recut (the only landed change)

`ports/tools/repin-port.sh bettermineshafts --bump patch --apply`: `horizon-mod.toml` `[native] horizon` `11cd443…` → `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`, version `0.2.17` → `0.2.18`; mixins unchanged (`e59da909…`); `.horizon/sdk` staged from `ports/_shared/sdk/7ec3f5b` (build pin + api crates + `sdk.json`/`surface.json`). No pin-breakage in the build/check/fits.

### Harness fixes (tools/, never packaged)

- `tools/check.sh`: `cargo horizon-mod fits --build 11cd443` → `--build 7ec3f5b` (the pin identity moved).
- `tools/e2e.sh` `place()`: on `That position is not loaded` it now widens the force-load ring to the 16×16 (256-chunk cap) square around the position, then restores the wide site ring. Root cause measured: `/place structure` checks **every chunk of the start's bounding box** (`game/administration/commands/place.rs:136-146,279-282`), and a mineshaft start box reaches ~10 chunks from its start while the old ±48 ring covers 7.
- `tools/e2e.sh` leg E: widens the site ring once to the same 16×16 cap (the ice site's ring is removed first; the per-dimension cap is 256, `horizon-gameplay/src/commands/forceload.rs:113-115`). Without it leg K scanned a box at chunk 59 and read it as 0 planks (unloaded chunks read as air), not a mod defect.

### Verification (hosted, Tier G primary)

ROUTE_DECISION `backend=github kind=full` (Circle token suspended: `probe /me failed`; GH core 99%). Run **49772335784** conclusion **success**, branch `test/github-actions-bettermineshafts` at `711024afbe7c9328b528baaf851687ba7e7f6882`, released launcher 0.2.110. Mirrored: `ports/_shared/evidence/github-actions-probes/bettermineshafts/run-49772335784/`.

| Check | Evidence |
|---|---|
| fmt | `fmt.log` `EXIT:0` |
| unit (`cargo test`) | `unit.log`: `running 71 tests` · `test result: ok. 71 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.67s` · `EXIT:0` — baseline 71 intact |
| clippy `-D warnings` | `clippy.log`: `Finished dev profile` · `EXIT:0` |
| native build | `native-build.log`: `native-7ec3f5b-dfe66bfa9f5e built and selected for its instance.` · `EXIT:0` |
| Nightly/prepare | `prepare.log`: `nightly-2026-12-13-7ec3f5b is prepared.` · `EXIT:0` |
| e2e default (legs A–T) | `e2e-human.log`: **PASS** + `E2E EXIT:0` |
| e2e `SELFTEST=1` (inverted) | `e2e-selftest.log`: `FAIL: no 1000-cell brick level was written by the placed room: {"y":-23,"n":184,"cell":[979,-23,1025]}` + `E2E EXIT:1`; workflow verdict `✓ Inverted SELFTEST leg (must fail…)` |
| screenshots | none: the harness captures no frames (headless parsed block-state assertions are the evidence; no visual claim) |

Leg lines of the PASS run (parsed values, `verdict.txt`): `both-sides segments: found=1 … box 975 4 905 983 11 928`; `branch run: best=8 segments at one band … chunk 61,61 y=4 facing west`; `branch torches: readout=3, torch minecraft:wall_torch[facing=south] at 992 6 933`; `brick floor: y=-23 cells=168 (need >= 30)`; `configured-rate branches: branch=52 … chunk 61,63`; `dungeons: dungeons=1`; `end pieces: ore_deposits=8 … zombie_rooms=1`; `intersection5s: found=1 … chunk 62,61`; `intersections: found=3 … chunk 61,63`; `minecarts+furnace: readout=287, cart minecraft:chest_minecart at 979 5 930, furnace coal=32 at 1020 25 1037, barrel at 1039 31 1011`; `room decorations: iron_bars=6, crafting_table=1`; `tunnels: tunnels=1`; `turn junctions: found=3 … chunk 61,61`; `variant-1 wedges: onlegs=96 … legs [1024, 1030] at y -53, above-floor beam row=0`; `variant-2 braces: iceCells=164 … legs [1025, 1029] at y -53, chunk 64,64`.

Failed precursors (harness only, kept honestly): run **49766881639** failed at leg E `FAIL: the start's chunks never loaded: That position is not loaded` (no ring widening); run **49769875980** passed leg E after the widening but failed at leg K `FAIL: the intersection box holds only 0 oak_planks` (chunk 59 outside the 7×7 ring). Both fixed by the wide site ring above; no mod source changed in either.

### Package (bumped)

`cargo horizon-mod build` ×2, `cmp` identical → `bettermineshafts.hmod` **124,971 B**, SHA-256 `84b088b0cd84e581aa173ee4a5a6cd4bc150814292c048e1ca675529805f4348`, **42 entries**, version **0.2.18** inside, `[native] horizon = 7ec3f5b…`; deployed at the port root. `cargo horizon-mod check bettermineshafts.hmod` exit 0; `cargo horizon-mod fits --build 7ec3f5b bettermineshafts.hmod` → `7ec3f5b  made for` exit 0. `python3 ports/tools/verify-sdk-package.py bettermineshafts` → **1/1** (124,971 B / `84b088b0…`, runtime byte-identical, package matches the tree, R9 clean, 42 entries no lock, skills PASS).

### Coverage rows updated

| Family | State |
|---|---|
| biome decorations | blocked — `blocked(no-biome-or-feature-placement)` (re-measured at 7ec3f5b: `PieceContext` has no biome/feature method; the new `FeatureType` surface places through data-pack biome steps, not pieces; `FeatureContext::biome` not backed) |
| vanilla mineshaft suppression | blocked — `blocked(no-disable-vanilla-structure-hook)` (re-measured at 7ec3f5b: 0 `horizon:disables` consumers, no start veto among the structure hooks; config key recorded-not-threaded) |
| pin identity / package | tested — re-cut at 7ec3f5b, package checked and fits, hosted ladder + e2e green (above) |

Skills: superpowers/using-superpowers,writing-plans,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change — manifest and shell harness only)

### Changelog — 0.2.18

- **Changed:** re-cut at the campaign pin Horizon 7ec3f5b46c2cd06bff377e8080bffef3e7edff19 (mixins e59da9094f0c2fdda6c627fe9eff22dec6a906f0, launcher 0.2.110): the package's native identity names the current pin; no behaviour changed and every carried family re-proved hosted at it.
- **Re-gated:** biome decorations stay blocked(no-biome-or-feature-placement) and vanilla mineshaft suppression stays blocked(no-disable-vanilla-structure-hook) at 7ec3f5b, with citations in the slice section.

## Next slice

Family: **blocked-symbol re-verification at the next pin** (the same standing order). Exact gap lines: biome decorations `blocked(no-biome-or-feature-placement)` (needs a biome read or configured-feature placement on `PieceContext`, `world/structure_type.rs:286-330`) and vanilla suppression `blocked(no-disable-vanilla-structure-hook)` (needs a consumed `horizon:disables` key or a structure-start veto). Tier fit: `content`/`deep`; a gate plus wiring only if one of those symbols lands at the next pin. In-game assertion once it lands: for biome decorations place `bettermineshafts:mineshaft_oak` at a plains site and at a snowy-plains site, scan each start box with `ctl blocks` and assert the decoration block set per biome differs exactly (e.g. `minecraft:snow` only in the snowy one) with the other biome as the control; for suppression, with `disableVanillaMineshafts=true`, `/locate structure minecraft:mineshaft` near a bettermineshafts start answers not-found and the same world with the key off finds one, both parsed. Until then this port has no honest behaviour slice left.

## Slice 22 — the container loot payloads proved in game (evidence-only, 0.2.18), 2026-12-17

**Taken from** the brief's scoped goal, which is the parity rule's loot row rather than this file's
tail proposal: the tail `## Next slice` (quoted in slice 21) offered only blocked-symbol
re-verification, but the coverage table still carried one unproven payload family — no leg had ever
opened a container this package feeds. This slice proves it in a hosted game and keeps the package
byte-identical.

### Gate (first, before any edit; `ports/_shared/evidence/bettermineshafts-topup/gate.log`)

| Gate | Result |
|---|---|
| licence | `bettermineshafts: LGPL-3.0-only  status=ported -> dispatchable`, `LICENCE EXIT:0` (rank 1, copyleft, publishable under the same licence with source) |
| dispatch | `licence -> LGPL-3.0-only: ok`; `registry -> OURS on main (status=ported): publish an Update, never an Add`, `DISPATCH EXIT:0` |
| manifest re-measured | version **0.2.18**, `[native] horizon = 7ec3f5b46c2cd06bff377e8080bffef3e7edff19`, mixins `e59da909…`, api 0.2, game 26.3 |
| delivered package | `bettermineshafts.hmod` **124,971 B**, sha256 `84b088b0cd84e581aa173ee4a5a6cd4bc150814292c048e1ca675529805f4348` |
| merge state | no open PR for the id (`gh pr list --search "bettermineshafts in:title"` → `[]`); main entry head **0.2.18** (sha `84b088b0…`, published 2026-12-16) above 0.2.17; **#2536 merged 2026-12-16T11:40:52Z**; next patch 0.2.19 unused — not taken: this slice changes no package byte |

### Pin re-gate at 7ec3f5b (short)

- **Biome decorations stay `blocked(no-biome-or-feature-placement)`:** `PieceContext` has 13
  methods and no biome read or configured-feature placement
  (`ports/_shared/pins/horizon-7ec3f5b/.../world/structure_type.rs:286-330`);
  `GenerationContext::noise_biome`/`column_has_valid_biome` are start-find only (`:274,:277`).
- **Vanilla suppression stays `blocked(no-disable-vanilla-structure-hook)`:** `grep -rn
  "horizon:disables" --include=*.rs ports/_shared/pins/horizon-7ec3f5b/crates/` → 0 hits.
- **Forward read (pin-watch, not adopted):** upstream moved to `4e51d283a1e0`; its
  `structure_type.rs` still exposes the same 13 `PieceContext` methods, so the axes stay blocked. A
  repin is a campaign ruling and is not taken by a slice; a repin audit is due.

### What changed (harness only, `tools/e2e.sh`; never packaged)

- **Leg P's loot sub-leg (the slice's product change):** after the room's loot barrel is found, it is
  read before opening (must be 0 items: a payload is a `LootTable`, not items), the player is
  teleported to an air neighbour, looks at the barrel and `ctl interact`s it, waits, and `ctl
  container` must list >= 1 item whose every id is in the abandoned-mineshaft table's own
  vocabulary; then `ctl close` and a **plain barrel control** placed in the air cell above must read
  0 items. `SELFTEST=18` sets `LOOT_MIN=100000` so the inverted leg must fail on the count.
- The id vocabulary is read from the prepared resources' table file
  (`$RES/data/minecraft/loot_table/chests/abandoned_mineshaft.json`) when present, plus
  `enchanted_book` when the table carries `enchant_randomly` (it enchants the table's `book` entry);
  the hand list is the fallback.
- **Harness fixes the slice's hosted runs forced** (each is a readback reliability fix, no mod
  source touched):
  - `place()`: after a widened placement it now removes what is left of the site force-load ring
    before re-adding it. The old code removed the widened square (which overlapped the ring) and then
    re-added the ring on the remainder, which the 256-chunk cap silently refused, so the ring shrank
    with every widened placement.
  - `resync()`: waits on the client's own `ctl state` readout (`pending_chunks == 0` and
    `terrain_loading == false`, bounded) instead of fixed 40-tick sleeps.
  - Legs J and R re-read their scanned box after a fresh `resync()` when it reads empty.

### Hosted proof (Tier G primary)

`ROUTE_DECISION backend=github kind=full` (`ports/_shared/evidence/bettermineshafts-topup/route-dryrun.log`:
pipeline order GitHub → Cloudflare → CircleCI, GH core 95%; no other backend was tried). Run
**49933799152 success**, branch `test/github-actions-bettermineshafts` head
`b4692079e401b24174cfc10aca8b89806f086ddb`, 2026-12-16T23:40:05Z → 2026-12-17T00:50:05Z. Mirrored at
`ports/_shared/evidence/github-actions-probes/bettermineshafts/run-49933799152/`.

| Check | Evidence |
|---|---|
| fmt | `fmt.log` `EXIT:0` |
| unit (`cargo test`) | `unit.log`: `test result: ok. 71 passed; 0 failed` `EXIT:0` |
| clippy `-D warnings` | `clippy.log`: `Finished dev profile` `EXIT:0` |
| native build | `native-build.log`: `native-7ec3f5b-dfe66bfa9f5e built and selected for its instance.` |
| e2e default | `e2e-human.log`: `PASS: bettermineshafts — bettermineshafts:mineshaft_oak generates entrance/corridor/stair/room in a real level` + `E2E EXIT:0` |
| loot leg (default) | `room loot barrel 1039 31 1011 before opening: 0 item(s)`; opened -> 17 items (rail/melon_seeds/torch/diamond/bread...); `plain barrel control at 1039 32 1011: 0 item(s)`; `room loot barrel: items=17 (need >= 1), SELFTEST=0` |
| e2e `SELFTEST=18` (inverted) | `e2e-selftest.log`: `room loot barrel: items=15 (need >= 100000), SELFTEST=18` + `FAIL: the opened room barrel generated 15 item(s), not 100000 (SELFTEST=18)` + `E2E EXIT:1`; workflow `✓ Inverted SELFTEST leg (must fail...)` |
| `check-e2e-logs.py --strict` | `logs=46 ok=46 missing-exit=0 bad-exit=0` |

Failed precursors, kept honestly (each was a harness readback race, not a mod-source change; the
same leg passed in another run): **49888849244** leg R head box read 0 (75 in the standing proof
49772335784) · **49908712510** leg J turn box read 0 (1 in the runs before and after) ·
**49912489169** leg P loot id list missed `minecraft:enchanted_book` (the table's
`enchant_randomly` can make it from `book`) · **49923226045** leg K intersection box read 0.

### Package

Unchanged: `bettermineshafts.hmod` **124,971 B** sha256
`84b088b0cd84e581aa173ee4a5a6cd4bc150814292c048e1ca675529805f4348`; `verify-sdk-package.py
bettermineshafts` → **1/1** (fits, package ladder and skills gate ok). No version: evidence-only.

### Coverage rows updated

| Family | State |
|---|---|
| container loot payloads (workstation room barrel; the zombie room's barrel, the dungeon chests and the chest minecart share `pieces::loot_container_payload`) | tested — leg P: 0 items before opening, opened as a player would, >= 1 item after, every id in the table's own vocabulary, plain-barrel control 0; `SELFTEST=18` counterfactual FAIL (15 seen vs 100000 demanded) |

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change)

Visual: headless (tools/e2e.sh launches --offscreen but never calls ctl screenshot, so it cannot capture a frame), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

### Changelog

None: evidence-only. The package is byte-identical to the published 0.2.18; the deliverable is the
in-game proof and the harness reliability fixes.
