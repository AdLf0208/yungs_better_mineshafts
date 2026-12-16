#!/usr/bin/env bash
# In-game check for YUNG's Better Mineshafts (SDK package, mod API 0.2) — the launcher leg.
#
# The package is compiled into a game by Horizon's launcher at the SDK pin
# (`0b14f8a`, launcher 0.2.78); `ports/tools/gh-slice.sh (hosted) bettermineshafts`
# builds it, exports the game into `~/.cache/horizon-e2e/` and runs this script in
# a build slot. Nothing here reads `/tmp`: scratch, sockets and worlds live under
# `E2E_TMP` (the cache root).
#
# What only a game can prove, and what each leg asserts:
#
#   A. the readout: `/bettermineshafts status` answers the structure id, the four
#      required biomes (+3 optional) and the deterministic probe
#      `59 pieces (entrance 1, corridor 4, branch 38, stairs 7, turns 3, intersections 2, intersections5 0, room 0, ore deposits 4, zombie rooms 0, dungeons 0, tunnels 0, minecarts 0, torches 6)` — the numbers
#      `cargo test` pins in `src/runtime.rs::probe`, stairs and turns included.
#   B. the carried structure set starts: `/locate structure
#      bettermineshafts:mineshaft_oak` finds a site, while an id the mod does not
#      carry is refused ("There is no structure with type …" at this pin).
#   C. the structure GENERATES AND WRITES BLOCKS: at a forceloaded site that holds
#      no ladder/plank/rail before, `/place structure` puts the entrance's ladder,
#      the corridor's rail, the doorway's stone bricks and the walls' oak planks
#      into the world, each read back at its own coordinate with `ctl block`. The
#      ladder is the entrance's signature (vanilla mineshafts have none).
#   D. the per-variant palette comes from the DATA, not from the code: the ice
#      variant placed at a second site writes `minecraft:packed_ice` (its config's
#      main/support/brick block) and no oak planks, so `GenerationContext::config`
#      really reaches the pieces.
#   E. the stair piece (0.2.2): a placed branch run contains an ASCENDING rail — the
#      stair's own signature, which no other piece of the mod writes — and the player
#      is teleported onto it and reads it back. The stair takes the run four blocks
#      higher (`SmallTunnelStairs.addChildren`), so this is also the only place the mod
#      writes a rail with a slope. `/bettermineshafts last` reports the start the mod
#      just generated, so the leg places at the chunks a forceloaded area covers and
#      asks the mod where its stair is, instead of scanning a whole structure for a
#      piece a branch draws 20 % of the time off a 7 % branch.
#   F. the workstation room (evidence-only parity leg, no package change): a start
#      whose readout counts a room is located, the chunks around it are read with
#      `ctl blocks`, and the room's brick floor is found at one Y level and read back
#      with `ctl block`. `/bettermineshafts last` prints every stair's box but ONLY the
#      room's COUNT (`support.rs::last_lines`), so the room cannot be found by parsing
#      a box out of the readout — its own blocks are the locator.
#   G. the room's CONDITIONAL decorations (evidence-only parity leg, no package change):
#      the same room-bearing start's column boxes are scanned for `minecraft:iron_bars`
#      (written only under a covered ceiling on a 1-in-5 roll) and `minecraft:crafting_table`
#      (a 50% roll), and each cell is read back at its own coordinate with full state.
#      Both are rolls, so more room-bearing starts are placed and scanned until each id
#      is seen (bounded); the absent case is a fail, not an assumption.
#
# Modes (the wrapper runs the default one):
#   default        legs A-G on the launcher-built game; must print PASS + EXIT:0.
#   CONTROL=1      the same script against the unmodified Nightly
#                  (`GAME=$CONTROL_GAME`): the command and the structure id are
#                  unknown and the ground is untouched. It then prints FAIL and
#                  exits non-zero **deliberately** — that is the differential
#                  which proves leg C's blocks came from this package.
#   SELFTEST=1     leg F with a corrupted brick-floor expectation (1000 cells
#                  instead of 30), which a placed room cannot satisfy: FAIL + EXIT:1.
#   SELFTEST=2     leg A with a corrupted expectation (60 pieces instead of 59) —
#                  the earlier counterfactual, kept so the readout stays fail-capable.
#   SELFEST=3     leg G with impossible decoration expectations (100000 cells of each
#                  id) — the counterfactual that proves the new leg can fail: FAIL + EXIT:1.
#   H. variant-1 leg wedges (0.2.17; 0.2.16 hung normalized cross rows between the legs):
#      `/bettermineshafts last` prints each corridor's leg columns (`at [lo, hi]`); the scan
#      asserts the adjusted oak_fence wedges sit ON those columns below the floor — a full
#      leg's trail is 12 cells, so >= 12 on-column cells in the floor-5..floor-1 band —
#      nothing between the columns below the floor, no complete beam row left at floor+5
#      (the removed 0.2.4 beam), and reads one wedge cell back with full state (`state_at`:
#      the wedge support carries north/south true). A lava column below an anchor takes no
#      wedge upstream, so the read-back tries each anchor leg's first wedge cell.
#   SELFTEST=4    leg H with an impossible wedge-cell expectation (100000): FAIL + EXIT:1.
#   SELFTEST=16   leg H (0.2.16) with the same impossible expectation: FAIL + EXIT:1.
#   I. the upstream 9-segment branch bound (0.2.5): `/bettermineshafts last` prints every
#      branch/stair box in chain order; a placed start must show a contiguous run of >= 4
#      branch/stair pieces at one base-height band (only a stair lifts the run, by four),
#      and the run's union box is scanned with `ctl blocks` for the blocks its pieces wrote.
#   SELFTEST=5    leg I demanding an impossible run length (100000): FAIL + EXIT:1.
#   J. mid-chain turns (0.2.6): `/bettermineshafts last` prints every turn's box, its
#      incoming facing and the facing it exits toward. A placed start must show a turn
#      whose following segment continues along that exit facing, contiguous and at the
#      same band; the turn box is scanned for its curved corner rail (read back at its
#      own cell) and the post-turn box for the blocks its segment wrote.
#   SELFTEST=6    leg J demanding an impossible turn-junction count (100000): FAIL + EXIT:1.
#   K. layered intersection 4 (0.2.7): `/bettermineshafts last` prints every
#      intersection's box and facing. A placed start must show an intersection
#      whose three continuations — straight along its facing and one down each
#      side, all at minY+3 — each start one block past its box. The intersection
#      box and one side continuation's box are scanned with `ctl blocks` for the
#      blocks they wrote, and a cell is read back with `ctl block`.
#   SELFTEST=7    leg K demanding an impossible intersection count (100000): FAIL + EXIT:1.
#   L. layered intersection 5 (0.2.8): `/bettermineshafts last` prints every
#      intersection5's box and facing. A placed start must show an intersection5
#      whose four continuations — both sides at minY and both sides at minY+5 —
#      each start one block past its box. The intersection5 box is scanned with
#      `ctl blocks` for its planks and its inter-floor ladder (read back with
#      `ctl block`), and one upper continuation's box is scanned and read back.
#   SELFTEST=8    leg L demanding an impossible intersection5 count (100000): FAIL + EXIT:1.
#   M. end-of-chain pieces (0.2.9): `/bettermineshafts last` prints every ore
#      deposit (with its ore type) and zombie room box. A placed start must show
#      both kinds ending a run; the first ore deposit whose scanned box holds its
#      ore block and the first zombie room whose box holds a spawner are read
#      back with `ctl block` (ore id / spawner id). Zombie rooms are a 2% roll
#      off end pieces, so the sweep widens (57..71, then 53..75 in default mode)
#      until both kinds have been seen.
#   SELFTEST=9    leg M demanding an impossible end-piece count (100000): FAIL + EXIT:1.
#   N. side-room dungeon (0.2.10): `/bettermineshafts last` prints every dungeon
#      box. A placed workstation room rolls `workstationDungeonSpawnRate` (0.25)
#      and spawns a 9x4x9 dungeon at minY-4 below itself
#      (`SideRoom.addChildren:73-96`). The leg sweeps placements (widening in
#      default mode), scans a dungeon's box with `ctl blocks` for its spawner
#      and loot chest, and reads the spawner cell back with `ctl block`.
#   SELFTEST=10   leg N demanding an impossible dungeon count (100000): FAIL + EXIT:1.
#   O. the terrain-driven surface tunnel (0.2.11): `/bettermineshafts last` prints
#      every tunnel box. Upstream samples the surface in a ring around the shaft
#      (`VerticalEntrance.determineDirection:300-361`) and carves a tunnel from the
#      shaft's top toward the first drop-off. The leg sweeps placements (widening
#      in default mode), scans a tunnel's box with `ctl blocks` for its plank
#      floor row and supports, checks the interior is carved air, and reads one
#      floor cell back with `ctl block`.
#   SELFTEST=11   leg O demanding an impossible tunnel count (100000): FAIL + EXIT:1.
#   P. minecart entities + the room's furnace/barrel payloads (0.2.12):
#      `/bettermineshafts last` counts the carts its corridor/branch pieces
#      carry (`minecarts N`, the precomputed centre-line rule). The leg stands
#      in a cart-bearing corridor's box and confirms a cart entity inside it
#      (`ctl entities` by type and `ctl state`'s carts), its cell read back as
#      a rail; then, in a room-bearing start's brick-floor column, it reads a
#      furnace cell back and lists its coal with `ctl container`, plus the
#      room's loot barrel cell; finally it opens that barrel as a player would
#      (`ctl interact`) and asserts the items the abandoned-mineshaft table
#      generated into it: the read before opening is 0 items (a payload is a
#      table, not items), the read after holds >= 1 item and every id is one
#      the table can produce. One shared writer
#      (`pieces::loot_container_payload`) feeds this barrel, the zombie room's
#      barrel, the dungeon's chests and the chest minecart.
#   SELFTEST=12   leg P demanding an impossible minecart count (100000): FAIL + EXIT:1.
#   SELFTEST=18   leg P's loot readback demanding an impossible item count
#                 (100000): the opened barrel can never satisfy it: FAIL + EXIT:1.
#   Q. branch wall torches (0.2.13): `SmallTunnel.generateTorches`
#      (`SmallTunnel.java:203-225`) rolls `torchSpawnRate` (0.02) per local z off
#      support stations and hangs a `minecraft:wall_torch` on a branch side wall,
#      facing the centre line; the summary counts the ruled cells (`torches N`).
#      The leg sweeps placements, scans a torch-bearing branch's box with
#      `ctl blocks` for `minecraft:wall_torch`, asserts its facing steps toward
#      the box centre, and reads the cell back (`ctl block` bare id, `state_at`
#      full state — `ctl block` carries no properties).
#   SELFTEST=13   leg Q demanding an impossible torch count (100000): FAIL + EXIT:1.
#   R. the branch spawn-rate model (0.2.14): upstream rolls a branch off BOTH
#      sides of every corridor segment at `smallShaftSpawnRate` 0.07 per
#      position (`BigTunnel.buildSmallShaftsLeft/Right`, `BigTunnel.java:699-782`),
#      so one segment can carry branch heads on opposite walls — impossible
#      under the port's old one-roll-per-segment model. The leg parses
#      `/bettermineshafts last` for a corridor whose wall is straddled by a
#      run head on each side (heads sit one block outside the corridor wall,
#      running outward, overlapping the segment), scans a head's box with
#      `ctl blocks`, and reads one cell back with `ctl block`.
#   SELFTEST=14   leg R demanding an impossible both-sides count (100000): FAIL + EXIT:1.
#   S. the config file (0.2.15): `bettermineshafts-server.toml` (ConfigKind::Server)
#      is written by the game with the defaults on first launch; the leg quits,
#      rewrites `smallShaftSpawnRate = 1` into that exact file, relaunches the
#      same world and places again. `/bettermineshafts status` must name the
#      configured rate, the placed start's `/bettermineshafts last` must carry
#      the same config snapshot with branch pieces grown, and one branch cell
#      is read back with `ctl block`.
#   SELFTEST=15   leg S demanding an impossible branch count (100000): FAIL + EXIT:1.
#   T. faithful variant geometry, inner half (0.2.17): the ice variant's corridors are
#      `legVariant: inner`, whose braces upstream fills from the LEG RANDOMIZER
#      (`generateLegsVariant2`), not the support block. The leg places the ice structure,
#      parses a corridor's `legs inner at [lo, hi]`, scans its floor-2..floor-1 band for
#      packed_ice/blue_ice inside the cross-row span, and reads one brace cell back.
#   SELFTEST=17   leg T demanding an impossible ice-brace count (100000): FAIL + EXIT:1.
set -Eeuo pipefail

CLONE=$(cd "$(dirname "$0")/../.." && pwd)
PORT=${PORT:-$CLONE}
CTL=${CTL:-}
GAME=${GAME:-}
CONTROL_GAME=${CONTROL_GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}/bettermineshafts-e2e.sock}
SELFTEST=${SELFTEST:-0}
CONTROL=${CONTROL:-0}
KEEP=${KEEP:-0}
SEED=${SEED:-20261105}
OAK=bettermineshafts:mineshaft_oak
ICE=bettermineshafts:mineshaft_ice
SITE_X=${SITE_X:-1024}     # chunk 64,64: the start is the chunk's block 3, so x/z 1027
SITE_Z=${SITE_Z:-1024}
ICE_X=${ICE_X:-1536}       # far enough that the oak site's corridors are not in its radius
ICE_Z=${ICE_Z:-1536}

fail() { echo "FAIL: $*" >&2; exit 1; }
say() { echo "== $* =="; }

[ -n "$GAME" ] || {
    echo "GAME is required: the SDK package is built into a game by the launcher," >&2
    echo "  ports/tools/gh-slice.sh (hosted) bettermineshafts" >&2
    exit 1
}
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -n "$CTL" ] || { echo "CTL is required (ports/tools/hosted workflow env (gh-slice.sh) bettermineshafts)" >&2; exit 1; }
[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

SCRATCH_ROOT=${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}
mkdir -p "$SCRATCH_ROOT" "$(dirname "$SOCK")"
SCRATCH=$(mktemp -d "$SCRATCH_ROOT/bettermineshafts-home.XXXXXX")
rm -f "$SOCK"
export HORIZON_NO_AUDIO=1
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher

ctl() { "$CTL" --socket "$SOCK" "$@"; }
chat() { jq -r '.chat[0] // ""'; }
# A command that answers several lines (the status readout) needs all of them.
chat_all() { jq -r '(.chat // [])[]'; }
# A `ctl blocks` reply holds every non-air cell of the box and a count per block:
#   {"blocks":[[x,y,z,"minecraft:id"],…],"counts":{"minecraft:id":n,…}}
counts() { jq -r '.counts // {}'; }
count_of() { # reply-file block
    jq -r --arg b "$2" '.counts[$b] // 0' "$1"
}
# A block's first position in a scanned box: the box is the site column, so the
# read-back is at a coordinate the placement actually wrote (find-block is limited
# by radius, and the corridor can sit 150 blocks under the player).
pos_in_box() { # box-file block
    # Entries carry the full state ("minecraft:ladder[facing=east]"), so match the prefix.
    jq -c --arg b "$2" '[.blocks[] | select(.[3] | startswith($b))][0] | .[0:3]' "$1"
}
block_at() { ctl block "$1" "$2" "$3" | jq -r '.block // "unknown"'; }
# The full state of one cell (`minecraft:rail[shape=ascending_south]`): `ctl block` answers the
# bare id, so a property has to be read through `ctl blocks`, which carries it.
state_at() { # x y z
    ctl blocks "$1" "$2" "$3" "$1" "$2" "$3" \
        | jq -r '.blocks[0][3] // "minecraft:air"'
}
# The corridor's floor: the entrance ladder starts at floor+1, so its lowest cell minus one.
ladder_floor() { # box-file
    jq -r '[.blocks[] | select(.[3] | startswith("minecraft:ladder")) | .[1]] | min // empty' "$1"
}
# The ascending rails in a scanned slab: the stair piece's own signature (the corridor's and the
# branch's rails are plain, so a vanilla mineshaft has none either).
ASCENDING='[.blocks[] | select((.[3] | startswith("minecraft:rail[")) or (.[3] | startswith("minecraft:powered_rail["))) | select(.[3] | contains("ascending"))]'
ascending_rails() { # box-file
    jq -r "$ASCENDING | length" "$1"
}
# A room's brick floor: oak's `brickRandomizer` is stone_bricks/mossy/cracked, so a
# dense level of those at one Y is the room's signature — the corridor's randomizers
# only scatter singles. Several chunk-column boxes are passed at once; the dominant
# brick level is the floor, and one of its cells is the read-back target.
brick_floor() { # box-files...
    jq -s -c '
        [ .[] | .blocks[] | select(
            (.[3] == "minecraft:stone_bricks") or (.[3] == "minecraft:mossy_stone_bricks")
            or (.[3] == "minecraft:cracked_stone_bricks")) ] as $all
        | ( $all | group_by(.[1])
            | map({y: .[0][1], n: length, cell: [.[0][0], .[0][1], .[0][2]]})
            | sort_by(-.n) | .[0] ) as $best
        | { y: ($best.y // -999), n: ($best.n // 0), cell: ($best.cell // [0,0,0]) }
    ' "$@"
}
# Totals and first position across already-scanned room column boxes. `.counts` is keyed by
# bare id; `.blocks[]` keeps the full state, so a prefix match reads the exact cell back.
sum_count() { # block files...
    local block=$1; shift
    jq -s -r --arg b "$block" '[.[] | (.counts // {})[$b] // 0] | add // 0' "$@"
}
pos_in_boxes() { # block files...
    local block=$1; shift
    jq -s -c --arg b "$block" '[.[] | (.blocks // [])[] | select(.[3] | startswith($b))][0] | .[0:3]' "$@"
}
# Four 64x64 slabs at the stair's first step, so a branch off the first two corridor segments is
# covered whichever way the shaft faces. Each reply is kept so a rail can be read back.
stair_scan() { # x z y prefix
    local x=$1 z=$2 y=$3 prefix=$4 i=0 total=0 count
    for dx in -64 0; do
        for dz in -64 0; do
            i=$((i + 1))
            ctl blocks "$((x + dx))" "$y" "$((z + dz))" \
                "$((x + dx + 64))" "$((y + 1))" "$((z + dz + 64))" >"$prefix-$i.json"
            count=$(ascending_rails "$prefix-$i.json")
            echo "  slab $((x + dx)),$((z + dz)) y $y..$((y + 1)): ascending rails=$count" >&2
            total=$((total + count))
        done
    done
    printf '%s' "$total"
}

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    if [ "$KEEP" != 1 ]; then rm -rf "$SCRATCH" || true; fi
    echo "E2E EXIT:$status"
}
trap cleanup EXIT

launch() { # world game
    local world=$1 game=$2
    export HORIZON_HOME=$SCRATCH/home
    mkdir -p "$HORIZON_HOME"
    say "launch ($game, headless offscreen, creative, Overworld, seed $SEED)"
    "$CTL" --socket "$SOCK" launch \
        --game "$game" --world "$world" --seed "$SEED" --creative --offscreen --wait \
        --game-dir "$SCRATCH" --resources "$RES" \
        >"$SCRATCH/launch.json" 2>&1 || { cat "$SCRATCH/launch.json" >&2; fail "the game did not launch"; }
    jq -c '{dimension, creative, ok: .launch.ok}' "$SCRATCH/launch.json" 2>/dev/null || true
    ctl wait-ready 400 >/dev/null 2>&1 || true
    ctl command "difficulty peaceful" >/dev/null 2>&1 || true
    ctl wait 10 >/dev/null
}

# Keep the site's chunks loaded and stand in the air above it: `/place` in a chunk
# the client has not received is overwritten by the chunk data that arrives later.
forceload_site() { # x z
    local x=$1 z=$2 reply error attempt=0
    while :; do
        reply=$(ctl command "forceload add $((x - 48)) $((z - 48)) $((x + 48)) $((z + 48))" || true)
        error=$(echo "$reply" | jq -r '.error // ""' 2>/dev/null || echo "")
        [ -z "$error" ] && break
        attempt=$((attempt + 1))
        echo "forceload attempt $attempt: $error"
        [ "$attempt" -lt 4 ] || fail "forceload never answered: $error"
        ctl wait 60 >/dev/null
    done
    echo "forceload $x $z: $(echo "$reply" | jq -r '.chat[0] // "ok"' 2>/dev/null || echo ok)"
}

go_to_site() { # x z
    local x=$1 z=$2 reply error attempt=0
    while :; do
        reply=$(ctl tp "$((x + 8)).5 120 $((z + 8)).5" || true)
        error=$(echo "$reply" | jq -r '.error // ""' 2>/dev/null || echo "")
        [ -z "$error" ] && break
        attempt=$((attempt + 1))
        echo "tp attempt $attempt: $error"
        [ "$attempt" -lt 4 ] || fail "the teleport never answered: $error"
        ctl wait 60 >/dev/null
    done
    ctl wait-ready 240 >/dev/null 2>&1 || true
    ctl wait 60 >/dev/null
    ctl wait-ready 240 >/dev/null 2>&1 || true
}

# Force the client to re-request the site's chunks: one received before the
# placement shows the placed blocks, one arriving after replaces them.
resync() { # x z
    local x=$1 z=$2 tries=0 pending terrain
    ctl tp "$((x + 512)).5 120 $((z + 512)).5" >/dev/null 2>&1 || true
    ctl wait-ready 240 >/dev/null 2>&1 || true
    ctl wait 40 >/dev/null
    ctl tp "$((x + 8)).5 120 $((z + 8)).5" >/dev/null 2>&1 || true
    ctl wait-ready 240 >/dev/null 2>&1 || true
    # Fixed sleeps lost the chunk race under load (a box read 0 while its
    # content was still arriving; the same box read content in another run).
    # Wait on the client's own readout instead: nothing still generating,
    # meshing or uploading, and no near terrain still coming in.
    while :; do
        read -r pending terrain <<<"$(ctl state 2>/dev/null | jq -r '"\(.pending_chunks // 0) \(.terrain_loading // false)"' 2>/dev/null || echo '0 false')"
        [ "$pending" = 0 ] && [ "$terrain" = false ] && break
        tries=$((tries + 1))
        [ "$tries" -le 30 ] || break
        ctl wait 20 >/dev/null
    done
    ctl wait 20 >/dev/null
}

# The column a start lives in: the 16x16 chunk from y -56 (below the config's
# -55 floor) to 44 (above the highest floor plus a corridor's 8), 25,856 cells,
# under `ctl blocks`'s 32,768-entry ceiling.
box() { # x z out-file
    ctl blocks "$1" -56 "$2" "$(($1 + 15))" 44 "$(($2 + 15))" > "$3"
}

place() { # structure x z
    local id=$1 x=$2 z=$3 reply attempt=0 widened=0
    while :; do
        reply=$(ctl command "place structure $id $x -20 $z" | chat)
        # On stderr: the caller captures this function's stdout as the reply itself.
        echo "place $id $x -20 $z -> $reply" >&2
        case "$reply" in
            *"not loaded"*)
                attempt=$((attempt + 1))
                echo "  place attempt $attempt: $reply" >&2
                [ "$attempt" -lt 6 ] || fail "the start's chunks never loaded: $reply"
                # The pin checks EVERY chunk of the start's box before placing
                # (place_check_loaded over start.bounding_box), and a mineshaft's box
                # reaches far past the ±48 site ring. Give this position the widest
                # force-load the 256-chunk cap allows (16×16 chunks) for the retry.
                ctl command "forceload remove all" >/dev/null 2>&1 || true
                WIDE=$(ctl command "forceload add $((x - 120)) $((z - 120)) $((x + 120)) $((z + 120))" | chat || true)
                echo "  widened force-load around $x,$z: $WIDE" >&2
                widened=1
                ctl wait-ready 240 >/dev/null 2>&1 || true
                ctl wait 100 >/dev/null
                ;;
            *)
                if [ "$widened" = 1 ]; then
                    ctl command "forceload remove $((x - 120)) $((z - 120)) $((x + 120)) $((z + 120))" >/dev/null 2>&1 || true
                    # The widened square overlapped the site ring, so that remove
                    # already dropped part of it. Re-adding the site ring on the
                    # remainder exceeds the 256-chunk cap and is refused silently:
                    # measured, the ring shrank with every widened placement, and a
                    # later box scan then read unloaded chunks as air (leg R's head
                    # box read 75 planks in one run and 0 in the next with the same
                    # piece counts). Clear what is left of the site ring first.
                    ctl command "forceload remove $((SITE_X - 120)) $((SITE_Z - 120)) $((SITE_X + 120)) $((SITE_Z + 120))" >/dev/null 2>&1 || true
                    ctl command "forceload add $((SITE_X - 120)) $((SITE_Z - 120)) $((SITE_X + 120)) $((SITE_Z + 120))" >/dev/null 2>&1 || true
                fi
                break ;;
        esac
    done
    printf '%s' "$reply"
}

read_back() { # box-file block
    local box=$1 block=$2 pos x y z got
    pos=$(pos_in_box "$box" "$block")
    [ "$pos" != null ] || fail "the placed structure wrote no $block to read back"
    read -r x y z <<<"$(echo "$pos" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
    got=$(block_at "$x" "$y" "$z")
    # On stderr: the caller captures this function's stdout as "x y z".
    echo "ctl block $x $y $z -> $got (the box found $block at $pos)" >&2
    case "$got" in
        "$block"*) ;;
        *) fail "$block at $x $y $z reads $got" ;;
    esac
    printf '%s %s %s' "$x" "$y" "$z"
}

# ------------------------------------------------------------------ the control
# The unmodified Nightly at the same pin: the mod's command and structure are
# unknown and the ground holds none of its blocks. Every assertion here must hold
# for the differential to mean anything, and the run then FAILS on purpose.
if [ "$CONTROL" = 1 ]; then
    launch bettermineshafts-control "$GAME"
    say "control: the unmodified Nightly has no bettermineshafts"
    STATUS=$(ctl command "/bettermineshafts status" 2>&1 || true)
    echo "status -> $(echo "$STATUS" | head -3)"
    if echo "$STATUS" | grep -q 'bettermineshafts:mineshaft_oak'; then
        fail "the control build answered the mod's command (it is not the unmodified game)"
    fi
    forceload_site "$SITE_X" "$SITE_Z"
    go_to_site "$SITE_X" "$SITE_Z"
    REFUSED=$(place "$OAK" "$SITE_X" "$SITE_Z")
    echo "$REFUSED" | grep -qi 'no structure with type' \
        || fail "the control build accepted $OAK: $REFUSED"
    box "$SITE_X" "$SITE_Z" "$SCRATCH/box-control.json"
    for block in minecraft:ladder minecraft:rail minecraft:oak_planks minecraft:packed_ice \
                 minecraft:iron_bars minecraft:crafting_table minecraft:oak_fence; do
        got=$(count_of "$SCRATCH/box-control.json" "$block")
        echo "control: $block=$got"
        [ "$got" = 0 ] || fail "the unmodified game holds $got $block, so the modded leg proves nothing"
    done
    echo "CONTROL OK: the same Nightly without the package knows no bettermineshafts: no command,"
    echo "  the id refused, and no ladder/rail/planks/ice/iron-bars/crafting-table in the column."
    echo "FAIL: CONTROL — this leg is the differential and must end non-zero (the modded run is the PASS)"
    exit 1
fi

# ------------------------------------------------------------------ leg A-D
launch bettermineshafts "$GAME"

say "A: /bettermineshafts status"
STATUS=$(ctl command "/bettermineshafts status" | chat_all)
echo "$STATUS"
EXPECTED_PIECES=59
[ "$SELFTEST" = 2 ] && EXPECTED_PIECES=60
# Leg F's counterfactual: no placed room writes 1000 brick cells, so SELFTEST=1 fails there.
ROOM_BRICK_MIN=30
[ "$SELFTEST" = 1 ] && ROOM_BRICK_MIN=1000
# Leg G's counterfactual: no placed room writes 100000 iron bars or crafting tables.
IRON_BARS_MIN=1
CRAFTING_TABLE_MIN=1
[ "$SELFTEST" = 3 ] && { IRON_BARS_MIN=100000; CRAFTING_TABLE_MIN=100000; }
# Leg H's counterfactual: no corridor trails 100000 wedge cells on its legs below the
# floor (SELFTEST=16 is slice 19's number for the same leg; 4 is kept as an alias).
BRACE_MIN=1
{ [ "$SELFTEST" = 4 ] || [ "$SELFTEST" = 16 ]; } && BRACE_MIN=100000
# Leg I's counterfactual: no placed start shows a 100000-segment branch run.
BRANCH_RUN_MIN=4
[ "$SELFTEST" = 5 ] && BRANCH_RUN_MIN=100000
# Leg J's counterfactual: no placed start shows 100000 turn junctions.
TURN_MIN=1
[ "$SELFTEST" = 6 ] && TURN_MIN=100000
# Leg K's counterfactual: no placed start shows 100000 complete intersections.
INTERSECTION_MIN=1
[ "$SELFTEST" = 7 ] && INTERSECTION_MIN=100000
# Leg L's counterfactual: no placed start shows 100000 complete intersection5s.
INTERSECTION5_MIN=1
[ "$SELFTEST" = 8 ] && INTERSECTION5_MIN=100000
# Leg M's counterfactual: no placed start shows 100000 of either end piece.
END_MIN=1
[ "$SELFTEST" = 9 ] && END_MIN=100000
# Leg N's counterfactual: no placed start shows 100000 side-room dungeons.
DUNGEON_MIN=1
[ "$SELFTEST" = 10 ] && DUNGEON_MIN=100000
# Leg O's counterfactual: no placed start shows 100000 surface tunnels.
TUNNEL_MIN=1
[ "$SELFTEST" = 11 ] && TUNNEL_MIN=100000
# Leg P's counterfactual: no placed start carries 100000 minecarts.
MINECART_MIN=1
[ "$SELFTEST" = 12 ] && MINECART_MIN=100000
# Leg Q's counterfactual: no placed start carries 100000 branch wall torches.
TORCH_MIN=1
[ "$SELFTEST" = 13 ] && TORCH_MIN=100000
# Leg R's counterfactual: no placed start shows 100000 both-sides straddles.
BOTH_SIDES_MIN=1
[ "$SELFTEST" = 14 ] && BOTH_SIDES_MIN=100000
# Leg S's counterfactual: no configured start grows 100000 branch pieces.
CONFIG_BRANCH_MIN=1
[ "$SELFTEST" = 15 ] && CONFIG_BRANCH_MIN=100000
# Leg T's counterfactual: no ice corridor hangs 100000 leg-randomizer brace cells.
INNER_MIN=1
[ "$SELFTEST" = 17 ] && INNER_MIN=100000
echo "$STATUS" | grep -q "$OAK" || fail "status does not name the carried structure"
echo "$STATUS" | grep -q 'biomes 4 required (+3 optional)' \
    || fail "status does not report the four required biomes"
echo "$STATUS" | grep -q "probe seed 1274 chunk 0,0" || fail "status does not name the probe"
echo "$STATUS" | grep -q "$EXPECTED_PIECES pieces" \
    || fail "status does not report $EXPECTED_PIECES pieces (SELFTEST=$SELFTEST)"
# The stair kind exists at all: the pre-0.2.2 package has no `stairs` token in its readout.
echo "$STATUS" | grep -qE 'stairs [1-9]' \
    || fail "status does not report a stair piece in the probe: $STATUS"

say "B: the carried set starts, and an id it does not carry does not"
LOCATED=$(ctl command "locate structure $OAK" | chat)
echo "locate $OAK -> $LOCATED"
case "$LOCATED" in
    "The nearest $OAK is at ["*) ;;
    *) fail "the carried structure set does not start: $LOCATED" ;;
esac
UNKNOWN=$(ctl command "locate structure bettermineshafts:not_a_structure" | chat)
echo "locate bettermineshafts:not_a_structure -> $UNKNOWN"
# The pin refuses an unregistered structure type by id ("There is no structure with type …"); a
# registered type with no nearby start answers "Could not find". Either is a refusal — what must
# NOT happen is a located position.
case "$UNKNOWN" in
    "Could not find"*|"There is no structure with type"*) ;;
    *) fail "an unknown structure id was located: $UNKNOWN" ;;
esac
# The carried biome tag is exercised, not assumed: the located start's column must be in
# one of the four required entries of `has_structure/better_mineshaft_oak.json` (the three
# optional ones are other mods' biomes and are absent from this world).
LOCATED_XZ=$(echo "$LOCATED" | sed -n 's/.*is at \[\([-0-9]*\), ~, \([-0-9]*\)\].*/\1 \2/p')
[ -n "$LOCATED_XZ" ] || fail "could not read the located structure's column: $LOCATED"
read -r LOCATED_X LOCATED_Z <<<"$LOCATED_XZ"
BIOME_HIT=""
for biome in minecraft:plains minecraft:sunflower_plains minecraft:swamp minecraft:meadow; do
    REPLY=$(ctl command "execute if biome $LOCATED_X 64 $LOCATED_Z $biome" | chat)
    echo "biome $biome at $LOCATED_X,64,$LOCATED_Z -> $REPLY"
    case "$REPLY" in
        *"Test passed"*) BIOME_HIT=$biome ;;
    esac
done
[ -n "$BIOME_HIT" ] \
    || fail "the located start's column is in none of the tag's four required biomes"
echo "tag: the start at $LOCATED_X,$LOCATED_Z is in $BIOME_HIT, an entry of the carried tag"

say "C: the oak mineshaft generates and writes its own blocks"
forceload_site "$SITE_X" "$SITE_Z"
go_to_site "$SITE_X" "$SITE_Z"
box "$SITE_X" "$SITE_Z" "$SCRATCH/box-before.json"
BEFORE_LADDER=$(count_of "$SCRATCH/box-before.json" minecraft:ladder)
BEFORE_RAIL=$(count_of "$SCRATCH/box-before.json" minecraft:rail)
BEFORE_PLANKS=$(count_of "$SCRATCH/box-before.json" minecraft:oak_planks)
echo "before: ladder=$BEFORE_LADDER rail=$BEFORE_RAIL oak_planks=$BEFORE_PLANKS"
[ "$BEFORE_LADDER" = 0 ] || fail "the site already holds a ladder, so the box is not empty"
[ "$BEFORE_RAIL" = 0 ] || fail "the site already holds rails (a vanilla mineshaft?), so the box is not empty"
[ "$BEFORE_PLANKS" = 0 ] || fail "the site already holds oak planks, so the box is not empty"

PLACED=$(place "$OAK" "$SITE_X" "$SITE_Z")
case "$PLACED" in
    Generated\ structure\ \"$OAK\"*) ;;
    *) fail "$OAK did not place: $PLACED" ;;
esac
ctl wait 20 >/dev/null
resync "$SITE_X" "$SITE_Z"
box "$SITE_X" "$SITE_Z" "$SCRATCH/box-after.json"
for block in minecraft:ladder minecraft:rail minecraft:oak_planks minecraft:stone_brick_wall; do
    got=$(count_of "$SCRATCH/box-after.json" "$block")
    echo "after: $block=$got"
    [ "$got" -ge 1 ] || fail "the placed structure wrote no $block in its start column"
done
echo "-- read back at their own coordinates:"
LADDER_AT=$(read_back "$SCRATCH/box-after.json" minecraft:ladder)
RAIL_AT=$(read_back "$SCRATCH/box-after.json" minecraft:rail)
PLANKS_AT=$(read_back "$SCRATCH/box-after.json" minecraft:oak_planks)
echo "-- the entrance's surroundings:"
read -r LX LY LZ <<<"$LADDER_AT"
ctl blocks "$((LX - 4))" "$((LY - 2))" "$((LZ - 4))" "$((LX + 4))" "$((LY + 8))" "$((LZ + 4))" \
    > "$SCRATCH/box-entrance.json"
echo "$(counts < "$SCRATCH/box-entrance.json")"
DOOR=$(count_of "$SCRATCH/box-entrance.json" minecraft:stone_brick_wall)
echo "doorway frame: stone_brick_wall=$DOOR around the ladder at $LADDER_AT"
[ "$DOOR" -ge 1 ] || fail "no stone-brick doorway beside the ladder"

say "D: the ice variant builds from its own carried palette"
forceload_site "$ICE_X" "$ICE_Z"
go_to_site "$ICE_X" "$ICE_Z"
box "$ICE_X" "$ICE_Z" "$SCRATCH/box-ice-before.json"
ICE_BEFORE=$(count_of "$SCRATCH/box-ice-before.json" minecraft:packed_ice)
echo "before at the ice site: packed_ice=$ICE_BEFORE"
[ "$ICE_BEFORE" = 0 ] || fail "the ice site already holds packed ice"
ICE_PLACED=$(place "$ICE" "$ICE_X" "$ICE_Z")
case "$ICE_PLACED" in
    Generated\ structure\ \"$ICE\"*) ;;
    *) fail "$ICE did not place: $ICE_PLACED" ;;
esac
ctl wait 20 >/dev/null
resync "$ICE_X" "$ICE_Z"
box "$ICE_X" "$ICE_Z" "$SCRATCH/box-ice-after.json"
ICE_AFTER=$(count_of "$SCRATCH/box-ice-after.json" minecraft:packed_ice)
ICE_PLANKS=$(count_of "$SCRATCH/box-ice-after.json" minecraft:oak_planks)
echo "after at the ice site: packed_ice=$ICE_AFTER oak_planks=$ICE_PLANKS"
[ "$ICE_AFTER" -ge 1 ] || fail "the ice variant wrote no packed_ice (its config's main block)"
[ "$ICE_PLANKS" = 0 ] || fail "the ice variant wrote $ICE_PLANKS oak planks: the oak palette leaked"

say "E: the stair piece climbs a branch four blocks and its rails rise with it"
# The pin checks every chunk of a start's box before /place structure and reads a
# scanned box only where its chunks are loaded; a mineshaft's box reaches ~10 chunks
# from its start, past the ±48 ring. Widen the site's force-load to the 256-chunk cap
# (16×16 chunks) for the rest of the run; the ice site's ring is no longer needed.
ctl command "forceload remove $((ICE_X - 48)) $((ICE_Z - 48)) $((ICE_X + 48)) $((ICE_Z + 48))" >/dev/null 2>&1 || true
WIDE_SITE=$(ctl command "forceload add $((SITE_X - 120)) $((SITE_Z - 120)) $((SITE_X + 120)) $((SITE_Z + 120))" | chat || true)
echo "site force-load widened: $WIDE_SITE"
ctl wait-ready 240 >/dev/null 2>&1 || true
ctl wait 60 >/dev/null
go_to_site "$SITE_X" "$SITE_Z"
STAIR_POS=""
for cx in 61 62 63 64 65 66 67; do
    for cz in 61 62 63 64 65 66 67; do
        SX=$((cx * 16 + 3))
        SZ=$((cz * 16 + 3))
        PLACED=$(place "$OAK" "$SX" "$SZ")
        case "$PLACED" in
            Generated\ structure\ \"$OAK\"*) ;;
            *) echo "  chunk $cx,$cz: $PLACED"; continue ;;
        esac
        # What the mod just generated: the readout names every stair it placed, so the leg never
        # has to guess where one is.
        LAST=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
        SUMMARY=$(echo "$LAST" | grep -m1 'last start' || true)
        STAIR_LINE=$(echo "$LAST" | grep -m1 ': stair ' || true)
        if [ -z "$STAIR_LINE" ]; then
            echo "  chunk $cx,$cz: $SUMMARY"
            continue
        fi
        echo "  chunk $cx,$cz: $SUMMARY"
        echo "  $STAIR_LINE"
        BOX=$(echo "$STAIR_LINE" | sed -n \
            's/.*box \[\([-0-9]*\), \([-0-9]*\), \([-0-9]*\)\]\.\.\[\([-0-9]*\), \([-0-9]*\), \([-0-9]*\)\].*/\1 \2 \3 \4 \5 \6/p')
        [ -n "$BOX" ] || fail "could not read the stair's box: $STAIR_LINE"
        read -r X1 Y1 Z1 X2 Y2 Z2 <<<"$BOX"
        ctl blocks "$X1" "$Y1" "$Z1" "$X2" "$Y2" "$Z2" > "$SCRATCH/stair.json"
        COUNT=$(ascending_rails "$SCRATCH/stair.json")
        echo "  stair box [$X1,$Y1,$Z1]..[$X2,$Y2,$Z2]: ascending rails=$COUNT"
        if [ "$COUNT" -ge 1 ]; then
            STAIR_POS=$(jq -c "$ASCENDING | .[0] | .[0:3]" "$SCRATCH/stair.json")
            break 2
        fi
    done
done
[ -n "$STAIR_POS" ] && [ "$STAIR_POS" != null ] \
    || fail "no placed start in the forceloaded chunks generated a stair with a rail"
read -r STAIR_X STAIR_Y STAIR_Z <<<"$(echo "$STAIR_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
STAIR_STATE=$(state_at "$STAIR_X" "$STAIR_Y" "$STAIR_Z")
echo "ctl blocks $STAIR_X $STAIR_Y $STAIR_Z -> $STAIR_STATE (the stair's rail)"
case "$STAIR_STATE" in
    minecraft:rail\[*ascending* | minecraft:powered_rail\[*ascending*) ;;
    *) fail "the stair's rail at $STAIR_X $STAIR_Y $STAIR_Z reads $STAIR_STATE" ;;
esac
# Enter the piece: stand on the rail and read the passage back from inside it.
ctl tp "$STAIR_X.5 $((STAIR_Y + 1)) $STAIR_Z.5" >/dev/null
ctl wait 20 >/dev/null
PLAYER=$(ctl state | jq -r '.player.position | "\(.[0]) \(.[1]) \(.[2])"' 2>/dev/null || true)
PLAYER_CELL=$(ctl state | jq -r '.player.block_pos | "\(.[0]) \(.[1]) \(.[2])"' 2>/dev/null || true)
echo "player inside the stair: $PLAYER (cell $PLAYER_CELL)"
[ -n "$PLAYER" ] || fail "the player did not answer after entering the stair"
# The player stands in the rail's own column: on the step's floor (the rail's cell, rails are not
# solid) or in the cell above it, depending on how far they fell before the tick.
case "$PLAYER_CELL" in
    "$STAIR_X $STAIR_Y $STAIR_Z" | "$STAIR_X $((STAIR_Y + 1)) $STAIR_Z") ;;
    *) fail "the player is not in the stair's passage (at $PLAYER_CELL, rail at $STAIR_X $STAIR_Y $STAIR_Z)" ;;
esac
case "$(state_at "$STAIR_X" "$((STAIR_Y + 1))" "$STAIR_Z")" in
    minecraft:air*) ;;
    *) fail "the stair's passage is not open above its rail" ;;
esac

say "F: the workstation room writes a brick floor that can be read back"
# `/bettermineshafts last` names the room's COUNT in its summary but prints a box only
# for stairs, so the room is picked by its count and located by its own blocks. The
# starts leg E already placed are in the readout's 256-entry ring; place more only if
# none of the forceloaded chunks reports a room.
ROOM_CHUNK=""
for cx in 61 62 63 64 65 66 67; do
    for cz in 61 62 63 64 65 66 67; do
        LAST=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
        SUMMARY=$(echo "$LAST" | grep -m1 'last start' || true)
        case "$SUMMARY" in
            *"room "[1-9]*)
                ROOM_CHUNK="$cx $cz"
                echo "  chunk $cx,$cz: $SUMMARY"
                break 2 ;;
        esac
    done
done
if [ -z "$ROOM_CHUNK" ]; then
    for cx in 61 62 63 64 65 66 67; do
        for cz in 61 62 63 64 65 66 67; do
            PLACED=$(place "$OAK" "$((cx * 16 + 3))" "$((cz * 16 + 3))")
            case "$PLACED" in Generated*) ;; *) continue ;; esac
            LAST=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            SUMMARY=$(echo "$LAST" | grep -m1 'last start' || true)
            case "$SUMMARY" in
                *"room "[1-9]*)
                    ROOM_CHUNK="$cx $cz"
                    echo "  chunk $cx,$cz: $SUMMARY"
                    break 2 ;;
            esac
        done
    done
fi
[ -n "$ROOM_CHUNK" ] || fail "no start in the forceloaded chunks reports a workstation room"
read -r RCX RCZ <<<"$ROOM_CHUNK"
# A 3x3 grid of chunk columns around the start covers a room hung 9 blocks along a
# corridor; each column is the 16x16x100 box leg C already proved fits the reply cap.
i=0
for dx in -1 0 1; do
    for dz in -1 0 1; do
        i=$((i + 1))
        box "$(((RCX + dx) * 16))" "$(((RCZ + dz) * 16))" "$SCRATCH/room-$i.json"
    done
done
FLOOR=$(brick_floor "$SCRATCH"/room-{1..9}.json)
FY=$(echo "$FLOOR" | jq -r '.y')
FN=$(echo "$FLOOR" | jq -r '.n')
echo "  brick floor: y=$FY cells=$FN (need >= $ROOM_BRICK_MIN, SELFTEST=$SELFTEST)"
[ "$FN" -ge "$ROOM_BRICK_MIN" ] \
    || fail "no $ROOM_BRICK_MIN-cell brick level was written by the placed room: $FLOOR"
read -r RX RY RZ <<<"$(echo "$FLOOR" | jq -r '.cell | .[0], .[1], .[2]' | tr '\n' ' ')"
ROOM_STATE=$(state_at "$RX" "$RY" "$RZ")
echo "ctl blocks $RX $RY $RZ -> $ROOM_STATE (the room's brick floor)"
case "$ROOM_STATE" in
    minecraft:stone_bricks*|minecraft:mossy_stone_bricks*|minecraft:cracked_stone_bricks*) ;;
    *) fail "the room's floor cell at $RX $RY $RZ reads $ROOM_STATE" ;;
esac

say "H: variant-1 leg wedges trail their successful legs on the leg columns (0.2.17)"
# `/bettermineshafts last` prints each corridor's box and leg columns (`at [lo, hi]`). A fresh
# placement's first edge corridor is scanned from five below its floor to its ceiling:
# upstream's variant-1 wedges sit ON the leg columns (12 cells per generated leg), nothing
# hangs between the columns below the floor, and no complete beam row may remain at floor+5
# (the removed 0.2.4 above-floor beam; rolled support-post cells from `corridor_supports`
# may sit there, but never a full row). One wedge cell is read back with its full state: the
# variant-1 support adjustment connects the fence north/south. A lava column below an
# anchor takes no wedge (and no leg), so the read-back tries each anchor leg's first wedge
# cell (local z=1, 10, 13, 22 at y=-1) on both columns until one reads as the wedge fence.
# Fresh placements are used so no later wave's carve can have overwritten the wedges.
BRACE_AT=""; BRACE_LO=""; BRACE_HI=""; BRACE_Y=""; BRACE_ONLEGS=0; BRACE_ABOVE_ROW=0; BRACE_STATE=""
for CH in "64 64" "64 65" "65 64" "63 64" "64 63" "62 64" "64 62"; do
    read -r CX CZ <<<"$CH"
    SX=$((CX * 16 + 3)); SZ=$((CZ * 16 + 3))
    PLACED=$(place "$OAK" "$SX" "$SZ")
    case "$PLACED" in Generated\ structure\ \"$OAK\"*) ;; *) echo "  chunk $CX,$CZ: $PLACED"; continue ;; esac
    ctl wait 20 >/dev/null
    resync "$SX" "$SZ"
    LAST=$(ctl command "/bettermineshafts last $CX $CZ" | chat_all)
    CORRIDOR=$(echo "$LAST" | grep -m1 ': corridor .* legs edge at' || true)
    [ -n "$CORRIDOR" ] || { echo "  chunk $CX,$CZ: no edge corridor line"; continue; }
    echo "  chunk $CX,$CZ: $CORRIDOR"
    BOX=$(echo "$CORRIDOR" | sed -n \
        's/.*box \[\([-0-9]*\), \([-0-9]*\), \([-0-9]*\)\]\.\.\[\([-0-9]*\), \([-0-9]*\), \([-0-9]*\)\].*/\1 \2 \3 \4 \5 \6/p')
    [ -n "$BOX" ] || fail "could not read the corridor's box: $CORRIDOR"
    read -r X1 Y1 Z1 X2 Y2 Z2 <<<"$BOX"
    FACING=$(echo "$CORRIDOR" | sed -n 's/.*facing \([a-z]*\) legs.*/\1/p')
    LOHI=$(echo "$CORRIDOR" | sed -n 's/.*legs edge at \[\([-0-9]*\), \([-0-9]*\)\].*/\1 \2/p')
    [ -n "$FACING" ] && [ -n "$LOHI" ] || fail "could not read facing/leg columns: $CORRIDOR"
    read -r LO HI <<<"$LOHI"
    BY=$((Y1 - 1))
    AY=$((Y1 + 5))
    case "$FACING" in
        south) SEC=0; MAIN=2; STATION=$((Z1 + 8)) ;;
        north) SEC=0; MAIN=2; STATION=$((Z2 - 8)) ;;
        east)  SEC=2; MAIN=0; STATION=$((X1 + 8)) ;;
        west)  SEC=2; MAIN=0; STATION=$((X2 - 8)) ;;
        *) fail "unknown corridor facing: $FACING" ;;
    esac
    ctl blocks "$X1" "$((Y1 - 5))" "$Z1" "$X2" "$Y2" "$Z2" > "$SCRATCH/braces.json"
    BRACE_JSON=$(jq -c --argjson floorY "$Y1" --argjson aboveY "$AY" \
        --argjson lo "$LO" --argjson hi "$HI" \
        --argjson sec "$SEC" --argjson main "$MAIN" --argjson station "$STATION" '
        [.blocks[] | select(.[3] | startswith("minecraft:oak_fence"))] as $f
        | ($f | map(select(.[1] >= ($floorY - 5) and .[1] <= ($floorY - 1)))) as $below
        | ($f | map(select(.[1] == $aboveY))) as $above
        | { between: ($below | map(select(.[$sec] > $lo and .[$sec] < $hi)) | length),
            onlegs: ($below | map(select(.[$sec] == $lo or .[$sec] == $hi)) | length),
            above_row: ($above | map(select(.[$sec] > $lo and .[$sec] < $hi and .[$main] == $station)) | length) }' "$SCRATCH/braces.json")
    BETWEEN_N=$(echo "$BRACE_JSON" | jq -r '.between')
    ONLEGS_N=$(echo "$BRACE_JSON" | jq -r '.onlegs')
    ABOVE_ROW_N=$(echo "$BRACE_JSON" | jq -r '.above_row')
    ROW_WANT=$((HI - LO - 1))
    echo "  below-floor wedges: floor=$Y1 y=$BY onlegs=$ONLEGS_N between=$BETWEEN_N aboveRowAtFloorPlus5=$ABOVE_ROW_N/$ROW_WANT (facing $FACING)"
    if [ "$ONLEGS_N" -ge 12 ] && [ "$BETWEEN_N" = 0 ] && [ "$ABOVE_ROW_N" -lt "$ROW_WANT" ]; then
        for LSEC in "$LO" "$HI"; do
            for LZ in 1 10 13 22; do
                case "$FACING" in
                    south) MX=$LSEC; MZ=$((Z1 + LZ)) ;;
                    north) MX=$LSEC; MZ=$((Z2 - LZ)) ;;
                    east)  MX=$((X1 + LZ)); MZ=$LSEC ;;
                    west)  MX=$((X2 - LZ)); MZ=$LSEC ;;
                esac
                WST=$(state_at "$MX" "$BY" "$MZ")
                case "$WST" in
                    minecraft:oak_fence*)
                        BRACE_AT="$MX $BY $MZ"; BRACE_STATE=$WST
                        echo "  wedge cell $MX $BY $MZ -> $WST (first wedge cell of a leg at column $LSEC)"
                        break 2 ;;
                esac
            done
        done
        if [ -n "$BRACE_AT" ]; then
            BRACE_LO=$LO; BRACE_HI=$HI; BRACE_Y=$BY; BRACE_ONLEGS=$ONLEGS_N
            BRACE_ABOVE_ROW=$ABOVE_ROW_N
            break
        fi
        echo "  chunk $CX,$CZ: no anchor leg's first wedge cell read back as oak_fence"
    fi
done
[ -n "$BRACE_AT" ] \
    || fail "no placed corridor trailed variant-1 wedges on its leg columns (SELFTEST=$SELFTEST)"
read -r BX BYY BZ <<<"$BRACE_AT"
echo "ctl block $BX $BYY $BZ -> $(block_at "$BX" "$BYY" "$BZ") (a variant-1 wedge cell on a leg column of [$BRACE_LO, $BRACE_HI], full state $BRACE_STATE)"
case "$BRACE_STATE" in
    minecraft:oak_fence*) ;;
    *) fail "the variant-1 wedge cell at $BX $BYY $BZ reads $BRACE_STATE" ;;
esac
echo "  variant-1 wedges: onlegs=$BRACE_ONLEGS (need >= $BRACE_MIN and >= 12), legs [$BRACE_LO, $BRACE_HI] at y $BRACE_Y, above-floor beam row=$BRACE_ABOVE_ROW (incomplete), SELFTEST=$SELFTEST"
[ "$BRACE_ONLEGS" -ge "$BRACE_MIN" ] \
    || fail "no $BRACE_MIN-cell variant-1 wedge trail on the leg columns: $BRACE_ONLEGS"

say "G: the room's conditional decorations — covered-ceiling bars, half-chance crafting table"
# Both decorations are rolls, not guaranteed signatures: bars need a covered ceiling cell
# AND nextInt(5)==0; the table is a 50% roll. Sweep the whole 7x7 forceload area (every
# structure legs C/E placed), not just one room's nine columns, so a room that lost its roll
# cannot hide the one that won. One placement wave covers a sweep that finds neither.
DECOR_FILES=()
scan_columns() { # prefix
    local prefix=$1 cx cz i=0
    # Each sweep replaces the world's earlier placements; keep only its own cells so a
    # read-back never targets a bar/table a later wave overwrote.
    DECOR_FILES=()
    for cx in 61 62 63 64 65 66 67; do
        for cz in 61 62 63 64 65 66 67; do
            i=$((i + 1))
            F="$SCRATCH/$prefix-$i.json"
            box "$((cx * 16))" "$((cz * 16))" "$F"
            DECOR_FILES+=("$F")
        done
    done
}
recount() {
    IRON_N=$(sum_count minecraft:iron_bars "${DECOR_FILES[@]}")
    CRAFT_N=$(sum_count minecraft:crafting_table "${DECOR_FILES[@]}")
}
scan_columns decor0
recount
BRICK_CHECK=$(sum_count minecraft:stone_bricks "${DECOR_FILES[@]}")
echo "  sweep 0: iron_bars=$IRON_N crafting_table=$CRAFT_N stone_bricks=$BRICK_CHECK (reader sanity)"
[ "$BRICK_CHECK" -ge 1 ] || fail "the column sweep cannot see even the room's bricks: harness broken"
WAVE=0
while { [ "$IRON_N" -lt 1 ] || [ "$CRAFT_N" -lt 1 ]; } && [ "$WAVE" -lt 4 ]; do
    WAVE=$((WAVE + 1))
    for cx in 61 62 63 64 65 66 67; do
        for cz in 61 62 63 64 65 66 67; do
            PLACED=$(place "$OAK" "$((cx * 16 + 3))" "$((cz * 16 + 3))")
            case "$PLACED" in Generated*) ;; *) echo "  wave $WAVE chunk $cx,$cz: $PLACED" ;; esac
        done
    done
    scan_columns "decor$WAVE"
    recount
    echo "  sweep $WAVE: iron_bars=$IRON_N crafting_table=$CRAFT_N"
done
IRON_POS=$(pos_in_boxes minecraft:iron_bars "${DECOR_FILES[@]}")
CRAFT_POS=$(pos_in_boxes minecraft:crafting_table "${DECOR_FILES[@]}")
if [ "$IRON_POS" != null ] && [ -n "$IRON_POS" ]; then
    read -r IX IY IZ <<<"$(echo "$IRON_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
    IRON_STATE=$(state_at "$IX" "$IY" "$IZ")
    echo "ctl blocks $IX $IY $IZ -> $IRON_STATE (a room's iron-bar column)"
    case "$IRON_STATE" in
        minecraft:iron_bars*) ;;
        *) fail "the room's iron bar at $IX $IY $IZ reads $IRON_STATE" ;;
    esac
fi
if [ "$CRAFT_POS" != null ] && [ -n "$CRAFT_POS" ]; then
    read -r TX TY TZ <<<"$(echo "$CRAFT_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
    CRAFT_STATE=$(state_at "$TX" "$TY" "$TZ")
    echo "ctl blocks $TX $TY $TZ -> $CRAFT_STATE (the room's crafting table)"
    case "$CRAFT_STATE" in
        minecraft:crafting_table*) ;;
        *) fail "the room's crafting table at $TX $TY $TZ reads $CRAFT_STATE" ;;
    esac
fi
echo "  room decorations: iron_bars=$IRON_N (need >= $IRON_BARS_MIN), crafting_table=$CRAFT_N (need >= $CRAFTING_TABLE_MIN), SELFTEST=$SELFTEST"
[ "$IRON_N" -ge "$IRON_BARS_MIN" ] \
    || fail "no $IRON_BARS_MIN-cell iron-bar total was written by the covered-ceiling roll: $IRON_N"
[ "$CRAFT_N" -ge "$CRAFTING_TABLE_MIN" ] \
    || fail "no $CRAFTING_TABLE_MIN-cell crafting-table total was written by the 50% roll: $CRAFT_N"

say "I: a placed start's branch run reaches the upstream chain at one height band"
# `/bettermineshafts last` prints every branch/stair box in chain order. A run at one
# base-height band is consecutive printed pieces with the same facing, each starting one
# block past the previous piece's far face, all sharing the run's first minY — only a stair
# lifts a run (+4), so the piece after a stair is a new band. The old 3-segment cap could
# never show four; upstream's chain length is nine.
BEST_RUN_N=0; BEST_RUN_BOX=""; BEST_RUN_CHUNK=""; BEST_RUN_Y=0; BEST_RUN_FACING=""
analyse_last() { # chunk-label last-text
    local label=$1 text=$2 line body kind _idx _boxword rest
    local x1 y1 z1 dots x2 y2 z2 fword facing
    local run_n=0 run_y=0 run_facing="" prev_max=-999999 prev_min=999999 prev_axis=0 prev_positive=1
    local run_x1=0 run_y1=0 run_z1=0 run_x2=0 run_y2=0 run_z2=0 axis=0 positive=1
    while IFS= read -r line; do
        body=${line#*: }
        read -r kind _idx _boxword rest <<<"$body"
        rest=${rest//[\[\],]/ }
        read -r x1 y1 z1 dots x2 y2 z2 fword facing <<<"$rest"
        [ -n "$facing" ] || continue
        case "$facing" in
            south|north) axis=2 ;;
            east|west) axis=0 ;;
            *) continue ;;
        esac
        case "$facing" in
            south|east) positive=1 ;;
            *) positive=0 ;;
        esac
        local cur_min_axis cur_max_axis
        if [ "$axis" = 2 ]; then cur_min_axis=$z1; cur_max_axis=$z2; else cur_min_axis=$x1; cur_max_axis=$x2; fi
        local contiguous=0
        if [ "$run_n" -gt 0 ] && [ "$facing" = "$run_facing" ] && [ "$y1" = "$run_y" ]; then
            if [ "$positive" = 1 ] && [ "$cur_min_axis" = $((prev_max + 1)) ]; then contiguous=1; fi
            if [ "$positive" = 0 ] && [ "$cur_max_axis" = $((prev_min - 1)) ]; then contiguous=1; fi
        fi
        if [ "$contiguous" = 1 ]; then
            run_n=$((run_n + 1))
            [ "$x1" -lt "$run_x1" ] && run_x1=$x1
            [ "$y1" -lt "$run_y1" ] && run_y1=$y1
            [ "$z1" -lt "$run_z1" ] && run_z1=$z1
            [ "$x2" -gt "$run_x2" ] && run_x2=$x2
            [ "$y2" -gt "$run_y2" ] && run_y2=$y2
            [ "$z2" -gt "$run_z2" ] && run_z2=$z2
        else
            run_n=1; run_y=$y1; run_facing=$facing
            run_x1=$x1; run_y1=$y1; run_z1=$z1; run_x2=$x2; run_y2=$y2; run_z2=$z2
        fi
        prev_axis=$axis; prev_positive=$positive
        if [ "$axis" = 2 ]; then prev_min=$z1; prev_max=$z2; else prev_min=$x1; prev_max=$x2; fi
        if [ "$run_n" -gt "$BEST_RUN_N" ]; then
            BEST_RUN_N=$run_n
            BEST_RUN_BOX="$run_x1 $run_y1 $run_z1 $run_x2 $run_y2 $run_z2"
            BEST_RUN_CHUNK=$label; BEST_RUN_Y=$run_y; BEST_RUN_FACING=$run_facing
        fi
    done < <(printf '%s\n' "$text" | grep -E ': (branch|stair) [0-9]+ box ' || true)
}
branch_sweep() { # cx1 cx2 cz1 cz2 skip_inner(0|1)
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_last "$cx,$cz" "$last"
            if [ "$BEST_RUN_N" -ge "$BRANCH_RUN_MIN" ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start') band run=$BEST_RUN_N at y $BEST_RUN_Y facing $BEST_RUN_FACING"
                return 0
            fi
        done
    done
    return 1
}
if ! branch_sweep 61 67 61 67 0; then
    echo "  no run >= $BRANCH_RUN_MIN in chunks 61..67 (best $BEST_RUN_N at $BEST_RUN_CHUNK); widening the sweep"
    branch_sweep 57 71 57 71 1 || true
fi
echo "  branch run: best=$BEST_RUN_N segments at one band (need >= $BRANCH_RUN_MIN), chunk $BEST_RUN_CHUNK y=$BEST_RUN_Y facing $BEST_RUN_FACING, SELFTEST=$SELFTEST"
[ "$BEST_RUN_N" -ge "$BRANCH_RUN_MIN" ] \
    || fail "no placed start showed a $BRANCH_RUN_MIN-segment branch run at one base-height band (best $BEST_RUN_N)"
read -r BCX BCZ <<<"${BEST_RUN_CHUNK/,/ }"
read -r UX1 UY1 UZ1 UX2 UY2 UZ2 <<<"$BEST_RUN_BOX"
go_to_site $((BCX * 16)) $((BCZ * 16))
resync $((BCX * 16)) $((BCZ * 16))
ctl blocks "$UX1" "$UY1" "$UZ1" "$UX2" "$UY2" "$UZ2" > "$SCRATCH/branch-run.json"
RUN_PLANKS=$(count_of "$SCRATCH/branch-run.json" minecraft:oak_planks)
RUN_RAILS=$(count_of "$SCRATCH/branch-run.json" minecraft:rail)
RUN_POWERED=$(count_of "$SCRATCH/branch-run.json" minecraft:powered_rail)
echo "  run box [$UX1,$UY1,$UZ1]..[$UX2,$UY2,$UZ2]: oak_planks=$RUN_PLANKS rail=$RUN_RAILS powered_rail=$RUN_POWERED"
[ "$RUN_PLANKS" -ge 10 ] || fail "the run's scanned box holds only $RUN_PLANKS oak_planks"
[ $((RUN_RAILS + RUN_POWERED)) -ge 1 ] || fail "the run's scanned box holds no rail"
RUN_POS=$(pos_in_box "$SCRATCH/branch-run.json" minecraft:rail)
[ "$RUN_POS" != null ] || RUN_POS=$(pos_in_box "$SCRATCH/branch-run.json" minecraft:oak_planks)
read -r RUN_X RUN_Y RUN_Z <<<"$(echo "$RUN_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
RUN_STATE=$(state_at "$RUN_X" "$RUN_Y" "$RUN_Z")
echo "ctl blocks $RUN_X $RUN_Y $RUN_Z -> $RUN_STATE (inside the $BEST_RUN_N-segment run at chunk $BEST_RUN_CHUNK)"
case "$RUN_STATE" in
    minecraft:rail*|minecraft:powered_rail*|minecraft:oak_planks*) ;;
    *) fail "the run cell at $RUN_X $RUN_Y $RUN_Z reads $RUN_STATE" ;;
esac

say "J: a placed start's turn continues along its exit facing at the same band"
# `/bettermineshafts last` prints branch/stair/turn boxes in chain order; a turn line
# names its incoming facing and the facing it exits toward (`turn left exits east`).
# A junction is good when the next printed run piece faces that exit direction, sits
# at the turn's own minY (only a stair lifts a run), and starts one block past the
# turn box on the exit axis. The turn box is then scanned for its curved corner rail
# and the post-turn segment's box for the blocks that segment wrote.
TURN_FOUND_N=0; TURN_CHUNK=""; TURN_IN=""; TURN_EXIT=""; TURN_BOX=""; POST_BOX=""; POST_FACING=""
analyse_turn_last() { # chunk-label last-text
    local label=$1 text=$2 line body kind _idx _boxword rest
    local x1 y1 z1 dots x2 y2 z2 fword facing tword tdir exword efacing
    local p_kind="" p_facing="" p_exit="" p_y1=0 p_min=0 p_max=0
    local px1=0 py1=0 pz1=0 px2=0 py2=0 pz2=0
    while IFS= read -r line; do
        body=${line#*: }
        read -r kind _idx _boxword rest <<<"$body"
        rest=${rest//[\[\],]/ }
        read -r x1 y1 z1 dots x2 y2 z2 fword facing tword tdir exword efacing <<<"$rest"
        [ -n "$facing" ] || continue
        case "$facing" in
            south|north) ;;
            east|west) ;;
            *) continue ;;
        esac
        if [ "$p_kind" = "turn" ] && [ "$facing" = "$p_exit" ] && [ "$y1" = "$p_y1" ]; then
            # Contiguity is along the EXIT axis: the turn box's extent on that
            # axis (px/pz), not on its incoming axis.
            local contiguous=0 cmin cmax
            case "$facing" in
                south) [ "$z1" = $((pz2 + 1)) ] && contiguous=1 ;;
                east) [ "$x1" = $((px2 + 1)) ] && contiguous=1 ;;
                north) [ "$z2" = $((pz1 - 1)) ] && contiguous=1 ;;
                west) [ "$x2" = $((px1 - 1)) ] && contiguous=1 ;;
            esac
            if [ "$contiguous" = 1 ]; then
                TURN_FOUND_N=$((TURN_FOUND_N + 1))
                if [ -z "$TURN_CHUNK" ]; then
                    TURN_CHUNK=$label; TURN_IN=$p_facing; TURN_EXIT=$p_exit
                    TURN_BOX="$px1 $py1 $pz1 $px2 $py2 $pz2"
                    POST_BOX="$x1 $y1 $z1 $x2 $y2 $z2"; POST_FACING=$facing
                fi
            fi
        fi
        p_kind=$kind; p_facing=$facing; p_exit=${efacing:-}; p_y1=$y1
        px1=$x1; py1=$y1; pz1=$z1; px2=$x2; py2=$y2; pz2=$z2
        case "$facing" in
            south|north) p_min=$z1; p_max=$z2 ;;
            *) p_min=$x1; p_max=$x2 ;;
        esac
    done < <(printf '%s\n' "$text" | grep -E ': (branch|stair|turn) [0-9]+ box ' || true)
}
turn_sweep() { # cx1 cx2 cz1 cz2 skip_inner(0|1)
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_turn_last "$cx,$cz" "$last"
            if [ "$TURN_FOUND_N" -ge "$TURN_MIN" ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                echo "  turn junction $TURN_FOUND_N at chunk $TURN_CHUNK: facing $TURN_IN exits $TURN_EXIT"
                return 0
            fi
        done
    done
    return 1
}
if ! turn_sweep 61 67 61 67 0; then
    echo "  turn junctions seen=$TURN_FOUND_N (need >= $TURN_MIN); widening the sweep"
    turn_sweep 57 71 57 71 1 || true
fi
echo "  turn junctions: found=$TURN_FOUND_N (need >= $TURN_MIN), chunk $TURN_CHUNK facing $TURN_IN exits $TURN_EXIT, SELFTEST=$SELFTEST"
[ "$TURN_FOUND_N" -ge "$TURN_MIN" ] \
    || fail "no placed start showed a $TURN_MIN turn junction continuing along its exit facing (found $TURN_FOUND_N)"
[ -n "$TURN_CHUNK" ] || fail "no turn junction was recorded to scan"
read -r TCX TCZ <<<"${TURN_CHUNK/,/ }"
case "$TURN_IN:$TURN_EXIT" in
    north:west) TURN_SHAPE=south_west ;;
    north:east) TURN_SHAPE=south_east ;;
    south:east) TURN_SHAPE=north_east ;;
    south:west) TURN_SHAPE=north_west ;;
    east:north) TURN_SHAPE=north_west ;;
    east:south) TURN_SHAPE=south_west ;;
    west:south) TURN_SHAPE=south_east ;;
    west:north) TURN_SHAPE=north_east ;;
    *) fail "unexpected turn $TURN_IN exits $TURN_EXIT" ;;
esac
go_to_site $((TCX * 16)) $((TCZ * 16))
resync $((TCX * 16)) $((TCZ * 16))
read -r TX1 TY1 TZ1 TX2 TY2 TZ2 <<<"$TURN_BOX"
# The client can hold a stale copy of a chunk (the old state = air) until it is
# re-requested; resync forces that, but its fixed waits can lose the race under
# load (measured: the same turn box read curved rails=1 in two hosted runs and 0
# in the next, with an identical piece readout). Re-read after a fresh resync
# before declaring the box empty.
TURN_CURVED=0; TURN_TRIES=0
while :; do
    ctl blocks "$TX1" "$TY1" "$TZ1" "$TX2" "$TY2" "$TZ2" > "$SCRATCH/turn.json"
    TURN_CURVED=$(jq -r '[.blocks[] | select(.[3] | contains("north_east") or contains("north_west") or contains("south_east") or contains("south_west"))] | length' "$SCRATCH/turn.json")
    [ "$TURN_CURVED" -ge 1 ] && break
    TURN_TRIES=$((TURN_TRIES + 1))
    [ "$TURN_TRIES" -le 3 ] || break
    echo "  turn box read no curved rail (try $TURN_TRIES); resyncing and re-reading"
    resync $((TCX * 16)) $((TCZ * 16))
done
CURVED_POS=$(jq -c '[.blocks[] | select(.[3] | contains("north_east") or contains("north_west") or contains("south_east") or contains("south_west"))][0] | .[0:3]' "$SCRATCH/turn.json")
echo "  turn box [$TX1,$TY1,$TZ1]..[$TX2,$TY2,$TZ2]: curved rails=$TURN_CURVED (want shape=$TURN_SHAPE)"
[ "$TURN_CURVED" -ge 1 ] || fail "the turn box holds no curved corner rail"
[ "$CURVED_POS" != null ] || fail "no curved rail cell in the turn box"
read -r CURVED_X CURVED_Y CURVED_Z <<<"$(echo "$CURVED_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
CURVED_STATE=$(state_at "$CURVED_X" "$CURVED_Y" "$CURVED_Z")
echo "ctl blocks $CURVED_X $CURVED_Y $CURVED_Z -> $CURVED_STATE (the turn corner rail)"
case "$CURVED_STATE" in
    *"shape=$TURN_SHAPE"*) ;;
    *) fail "the turn corner at $CURVED_X $CURVED_Y $CURVED_Z reads $CURVED_STATE, want shape=$TURN_SHAPE ($TURN_IN exits $TURN_EXIT)" ;;
esac
read -r PX1 PY1 PZ1 PX2 PY2 PZ2 <<<"$POST_BOX"
ctl blocks "$PX1" "$PY1" "$PZ1" "$PX2" "$PY2" "$PZ2" > "$SCRATCH/post-turn.json"
POST_PLANKS=$(count_of "$SCRATCH/post-turn.json" minecraft:oak_planks)
POST_RAILS=$(count_of "$SCRATCH/post-turn.json" minecraft:rail)
POST_POWERED=$(count_of "$SCRATCH/post-turn.json" minecraft:powered_rail)
echo "  post-turn box [$PX1,$PY1,$PZ1]..[$PX2,$PY2,$PZ2] facing $POST_FACING: oak_planks=$POST_PLANKS rail=$POST_RAILS powered_rail=$POST_POWERED"
[ "$POST_PLANKS" -ge 5 ] || fail "the post-turn segment's box holds only $POST_PLANKS oak_planks"
[ $((POST_RAILS + POST_POWERED)) -ge 1 ] || fail "the post-turn segment's box holds no rail"
POST_POS=$(pos_in_box "$SCRATCH/post-turn.json" minecraft:rail)
[ "$POST_POS" != null ] || POST_POS=$(pos_in_box "$SCRATCH/post-turn.json" minecraft:oak_planks)
read -r POST_X POST_Y POST_Z <<<"$(echo "$POST_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
POST_STATE=$(block_at "$POST_X" "$POST_Y" "$POST_Z")
echo "ctl block $POST_X $POST_Y $POST_Z -> $POST_STATE (inside the post-turn segment facing $POST_FACING at chunk $TURN_CHUNK)"
case "$POST_STATE" in
    minecraft:rail*|minecraft:powered_rail*|minecraft:oak_planks*) ;;
    *) fail "the post-turn cell at $POST_X $POST_Y $POST_Z reads $POST_STATE" ;;
esac

say "K: a placed start's intersection spawns three continuations at minY+3"
# `/bettermineshafts last` prints branch/stair/turn/intersection boxes. An
# intersection is complete when three later run pieces continue it: straight
# along its facing and one down each side, each at the intersection's minY+3
# and starting one block past its box on that facing's axis
# (`LayeredIntersection4.addChildren`). The first complete intersection's box
# and one side continuation's box are then scanned with `ctl blocks`.
INTERSECTION_FOUND_N=0; INTERSECTION_CHUNK=""; INTERSECTION_FACING=""; INTERSECTION_BOX=""; SIDE_BOX=""; SIDE_FACING=""
analyse_intersection_last() { # chunk-label last-text
    local label=$1 text=$2 line body kind _idx _boxword rest
    local x1 y1 z1 dots x2 y2 z2 fword facing
    # Declared local, not just assigned below: bash scoping is dynamic, and an
    # undeclared cx1/cz1 here would overwrite the sweep caller's chunk bounds.
    local cx1 cy1 cz1 cx2 cy2 cz2
    local -a cand_box=() cand_facing=() cand_straight=() cand_right=() cand_left=() cand_side_box=() cand_side_facing=() cand_done=()
    while IFS= read -r line; do
        body=${line#*: }
        read -r kind _idx _boxword rest <<<"$body"
        rest=${rest//[\[\],]/ }
        read -r x1 y1 z1 dots x2 y2 z2 fword facing <<<"$rest"
        [ -n "$facing" ] || continue
        case "$facing" in south|north|east|west) ;; *) continue ;; esac
        # Match this piece as a continuation of each earlier intersection.
        local ci=0
        while [ "$ci" -lt "${#cand_box[@]}" ]; do
            if [ "${cand_done[$ci]}" = 0 ]; then
                local cbox c_facing right_facing left_facing slot=""
                cbox=${cand_box[$ci]}; c_facing=${cand_facing[$ci]}
                case "$c_facing" in
                    south) right_facing=west; left_facing=east ;;
                    north) right_facing=east; left_facing=west ;;
                    east) right_facing=south; left_facing=north ;;
                    west) right_facing=north; left_facing=south ;;
                esac
                read -r cx1 cy1 cz1 cx2 cy2 cz2 <<<"$cbox"
                if [ "$y1" = $((cy1 + 3)) ]; then
                    local contiguous=0
                    case "$facing" in
                        south) [ "$z1" = $((cz2 + 1)) ] && contiguous=1 ;;
                        east) [ "$x1" = $((cx2 + 1)) ] && contiguous=1 ;;
                        north) [ "$z2" = $((cz1 - 1)) ] && contiguous=1 ;;
                        west) [ "$x2" = $((cx1 - 1)) ] && contiguous=1 ;;
                    esac
                    if [ "$contiguous" = 1 ]; then
                        if [ "$facing" = "$c_facing" ] && [ "${cand_straight[$ci]}" = 0 ]; then
                            cand_straight[$ci]=1; slot=straight
                        elif [ "$facing" = "$right_facing" ] && [ "${cand_right[$ci]}" = 0 ]; then
                            cand_right[$ci]=1; slot=side
                        elif [ "$facing" = "$left_facing" ] && [ "${cand_left[$ci]}" = 0 ]; then
                            cand_left[$ci]=1; slot=side
                        fi
                        if [ -n "$slot" ] && [ "$slot" = side ] && [ -z "${cand_side_box[$ci]}" ]; then
                            cand_side_box[$ci]="$x1 $y1 $z1 $x2 $y2 $z2"
                            cand_side_facing[$ci]=$facing
                        fi
                        if [ "${cand_straight[$ci]}" = 1 ] && [ "${cand_right[$ci]}" = 1 ] && [ "${cand_left[$ci]}" = 1 ]; then
                            cand_done[$ci]=1
                            INTERSECTION_FOUND_N=$((INTERSECTION_FOUND_N + 1))
                            if [ -z "$INTERSECTION_CHUNK" ]; then
                                INTERSECTION_CHUNK=$label; INTERSECTION_FACING=$c_facing
                                INTERSECTION_BOX=$cbox
                                SIDE_BOX=${cand_side_box[$ci]}; SIDE_FACING=${cand_side_facing[$ci]}
                            fi
                        fi
                    fi
                fi
            fi
            ci=$((ci + 1))
        done
        if [ "$kind" = intersection ]; then
            cand_box+=("$x1 $y1 $z1 $x2 $y2 $z2")
            cand_facing+=("$facing")
            cand_straight+=(0); cand_right+=(0); cand_left+=(0)
            cand_side_box+=(""); cand_side_facing+=(""); cand_done+=(0)
        fi
    done < <(printf '%s\n' "$text" | grep -E ': (branch|stair|turn|intersection5|intersection) [0-9]+ box ' || true)
}
intersection_sweep() { # cx1 cx2 cz1 cz2 skip_inner(0|1)
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_intersection_last "$cx,$cz" "$last"
            if [ "$INTERSECTION_FOUND_N" -ge "$INTERSECTION_MIN" ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                echo "  intersection $INTERSECTION_FOUND_N at chunk $INTERSECTION_CHUNK: facing $INTERSECTION_FACING, side continuation facing $SIDE_FACING"
                return 0
            fi
        done
    done
    return 1
}
if ! intersection_sweep 61 67 61 67 0; then
    echo "  complete intersections seen=$INTERSECTION_FOUND_N (need >= $INTERSECTION_MIN); widening the sweep"
    intersection_sweep 57 71 57 71 1 || true
fi
echo "  intersections: found=$INTERSECTION_FOUND_N (need >= $INTERSECTION_MIN), chunk $INTERSECTION_CHUNK facing $INTERSECTION_FACING, SELFTEST=$SELFTEST"
[ "$INTERSECTION_FOUND_N" -ge "$INTERSECTION_MIN" ] \
    || fail "no placed start showed a $INTERSECTION_MIN complete intersection (found $INTERSECTION_FOUND_N)"
[ -n "$INTERSECTION_CHUNK" ] || fail "no complete intersection was recorded to scan"
read -r KCX KCZ <<<"${INTERSECTION_CHUNK/,/ }"
go_to_site $((KCX * 16)) $((KCZ * 16))
resync $((KCX * 16)) $((KCZ * 16))
read -r IX1 IY1 IZ1 IX2 IY2 IZ2 <<<"$INTERSECTION_BOX"
ctl blocks "$IX1" "$IY1" "$IZ1" "$IX2" "$IY2" "$IZ2" > "$SCRATCH/intersection.json"
I_PLANKS=$(count_of "$SCRATCH/intersection.json" minecraft:oak_planks)
I_RAILS=$(count_of "$SCRATCH/intersection.json" minecraft:rail)
I_POWERED=$(count_of "$SCRATCH/intersection.json" minecraft:powered_rail)
echo "  intersection box [$IX1,$IY1,$IZ1]..[$IX2,$IY2,$IZ2] facing $INTERSECTION_FACING: oak_planks=$I_PLANKS rail=$I_RAILS powered_rail=$I_POWERED"
[ "$I_PLANKS" -ge 10 ] || fail "the intersection box holds only $I_PLANKS oak_planks"
[ $((I_RAILS + I_POWERED)) -ge 1 ] || fail "the intersection box holds no rail"
I_POS=$(pos_in_box "$SCRATCH/intersection.json" minecraft:oak_planks)
[ "$I_POS" != null ] || I_POS=$(pos_in_box "$SCRATCH/intersection.json" minecraft:rail)
read -r I_CELL_X I_CELL_Y I_CELL_Z <<<"$(echo "$I_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
INTERSECTION_STATE=$(block_at "$I_CELL_X" "$I_CELL_Y" "$I_CELL_Z")
echo "ctl block $I_CELL_X $I_CELL_Y $I_CELL_Z -> $INTERSECTION_STATE (inside the intersection at chunk $INTERSECTION_CHUNK)"
case "$INTERSECTION_STATE" in
    minecraft:oak_planks*|minecraft:rail*|minecraft:powered_rail*) ;;
    *) fail "the intersection cell at $I_CELL_X $I_CELL_Y $I_CELL_Z reads $INTERSECTION_STATE" ;;
esac
read -r SX1 SY1 SZ1 SX2 SY2 SZ2 <<<"$SIDE_BOX"
ctl blocks "$SX1" "$SY1" "$SZ1" "$SX2" "$SY2" "$SZ2" > "$SCRATCH/side-continuation.json"
S_PLANKS=$(count_of "$SCRATCH/side-continuation.json" minecraft:oak_planks)
S_RAILS=$(count_of "$SCRATCH/side-continuation.json" minecraft:rail)
S_POWERED=$(count_of "$SCRATCH/side-continuation.json" minecraft:powered_rail)
echo "  side continuation box [$SX1,$SY1,$SZ1]..[$SX2,$SY2,$SZ2] facing $SIDE_FACING: oak_planks=$S_PLANKS rail=$S_RAILS powered_rail=$S_POWERED"
[ "$S_PLANKS" -ge 5 ] || fail "the side continuation's box holds only $S_PLANKS oak_planks"
[ $((S_RAILS + S_POWERED)) -ge 1 ] || fail "the side continuation's box holds no rail"
S_POS=$(pos_in_box "$SCRATCH/side-continuation.json" minecraft:rail)
[ "$S_POS" != null ] || S_POS=$(pos_in_box "$SCRATCH/side-continuation.json" minecraft:oak_planks)
read -r S_CELL_X S_CELL_Y S_CELL_Z <<<"$(echo "$S_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
SIDE_STATE=$(block_at "$S_CELL_X" "$S_CELL_Y" "$S_CELL_Z")
echo "ctl block $S_CELL_X $S_CELL_Y $S_CELL_Z -> $SIDE_STATE (inside the side continuation facing $SIDE_FACING at chunk $INTERSECTION_CHUNK)"
case "$SIDE_STATE" in
    minecraft:rail*|minecraft:powered_rail*|minecraft:oak_planks*) ;;
    *) fail "the side-continuation cell at $S_CELL_X $S_CELL_Y $S_CELL_Z reads $SIDE_STATE" ;;
esac

say "L: a placed start's intersection5 spawns four continuations at minY and minY+5"
# `/bettermineshafts last` prints branch/stair/turn/intersection/intersection5
# boxes. An intersection5 is complete when four later run pieces continue it:
# one down each side at its minY and one down each side at minY+5, each
# starting one block past its box on that facing's axis
# (`LayeredIntersection5.addChildren:90-93`; there is no straight one). The
# first complete intersection5's box is scanned with `ctl blocks` for its
# planks and its inter-floor ladder, one ladder cell is read back with
# `ctl block`, and one upper continuation's box is scanned and read back.
INTERSECTION5_FOUND_N=0; INTERSECTION5_CHUNK=""; INTERSECTION5_FACING=""; INTERSECTION5_BOX=""; UPPER_BOX=""; UPPER_FACING=""
analyse_intersection5_last() { # chunk-label last-text
    local label=$1 text=$2 line body kind _idx _boxword rest
    local x1 y1 z1 dots x2 y2 z2 fword facing
    # Declared local, not just assigned below: bash scoping is dynamic, and an
    # undeclared cx1/cz1 here would overwrite the sweep caller's chunk bounds.
    local cx1 cy1 cz1 cx2 cy2 cz2
    local -a cand5_box=() cand5_facing=() cand5_lr=() cand5_ll=() cand5_ur=() cand5_ul=() cand5_upper_box=() cand5_upper_facing=() cand5_done=()
    while IFS= read -r line; do
        body=${line#*: }
        read -r kind _idx _boxword rest <<<"$body"
        rest=${rest//[\[\],]/ }
        read -r x1 y1 z1 dots x2 y2 z2 fword facing <<<"$rest"
        [ -n "$facing" ] || continue
        case "$facing" in south|north|east|west) ;; *) continue ;; esac
        # Match this piece as a continuation of each earlier intersection5.
        local ci=0
        while [ "$ci" -lt "${#cand5_box[@]}" ]; do
            if [ "${cand5_done[$ci]}" = 0 ]; then
                local cbox c_facing right_facing left_facing slot=""
                cbox=${cand5_box[$ci]}; c_facing=${cand5_facing[$ci]}
                case "$c_facing" in
                    south) right_facing=west; left_facing=east ;;
                    north) right_facing=east; left_facing=west ;;
                    east) right_facing=south; left_facing=north ;;
                    west) right_facing=north; left_facing=south ;;
                esac
                read -r cx1 cy1 cz1 cx2 cy2 cz2 <<<"$cbox"
                if [ "$y1" = "$cy1" ] || [ "$y1" = $((cy1 + 5)) ]; then
                    local contiguous=0
                    case "$facing" in
                        south) [ "$z1" = $((cz2 + 1)) ] && contiguous=1 ;;
                        east) [ "$x1" = $((cx2 + 1)) ] && contiguous=1 ;;
                        north) [ "$z2" = $((cz1 - 1)) ] && contiguous=1 ;;
                        west) [ "$x2" = $((cx1 - 1)) ] && contiguous=1 ;;
                    esac
                    if [ "$contiguous" = 1 ]; then
                        if [ "$facing" = "$right_facing" ] && [ "$y1" = "$cy1" ] && [ "${cand5_lr[$ci]}" = 0 ]; then
                            cand5_lr[$ci]=1; slot=lower
                        elif [ "$facing" = "$left_facing" ] && [ "$y1" = "$cy1" ] && [ "${cand5_ll[$ci]}" = 0 ]; then
                            cand5_ll[$ci]=1; slot=lower
                        elif [ "$facing" = "$right_facing" ] && [ "$y1" = $((cy1 + 5)) ] && [ "${cand5_ur[$ci]}" = 0 ]; then
                            cand5_ur[$ci]=1; slot=upper
                        elif [ "$facing" = "$left_facing" ] && [ "$y1" = $((cy1 + 5)) ] && [ "${cand5_ul[$ci]}" = 0 ]; then
                            cand5_ul[$ci]=1; slot=upper
                        fi
                        if [ -n "$slot" ] && [ "$slot" = upper ] && [ -z "${cand5_upper_box[$ci]}" ]; then
                            cand5_upper_box[$ci]="$x1 $y1 $z1 $x2 $y2 $z2"
                            cand5_upper_facing[$ci]=$facing
                        fi
                        if [ "${cand5_lr[$ci]}" = 1 ] && [ "${cand5_ll[$ci]}" = 1 ] && [ "${cand5_ur[$ci]}" = 1 ] && [ "${cand5_ul[$ci]}" = 1 ]; then
                            cand5_done[$ci]=1
                            INTERSECTION5_FOUND_N=$((INTERSECTION5_FOUND_N + 1))
                            if [ -z "$INTERSECTION5_CHUNK" ]; then
                                INTERSECTION5_CHUNK=$label; INTERSECTION5_FACING=$c_facing
                                INTERSECTION5_BOX=$cbox
                                UPPER_BOX=${cand5_upper_box[$ci]}; UPPER_FACING=${cand5_upper_facing[$ci]}
                            fi
                        fi
                    fi
                fi
            fi
            ci=$((ci + 1))
        done
        if [ "$kind" = intersection5 ]; then
            cand5_box+=("$x1 $y1 $z1 $x2 $y2 $z2")
            cand5_facing+=("$facing")
            cand5_lr+=(0); cand5_ll+=(0); cand5_ur+=(0); cand5_ul+=(0)
            cand5_upper_box+=(""); cand5_upper_facing+=(""); cand5_done+=(0)
        fi
    done < <(printf '%s\n' "$text" | grep -E ': (branch|stair|turn|intersection5|intersection) [0-9]+ box ' || true)
}
intersection5_sweep() { # cx1 cx2 cz1 cz2 skip_inner(0|1)
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_intersection5_last "$cx,$cz" "$last"
            if [ "$INTERSECTION5_FOUND_N" -ge "$INTERSECTION5_MIN" ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                echo "  intersection5 $INTERSECTION5_FOUND_N at chunk $INTERSECTION5_CHUNK: facing $INTERSECTION5_FACING, upper continuation facing $UPPER_FACING"
                return 0
            fi
        done
    done
    return 1
}
if ! intersection5_sweep 61 67 61 67 0; then
    echo "  complete intersection5s seen=$INTERSECTION5_FOUND_N (need >= $INTERSECTION5_MIN); widening the sweep"
    intersection5_sweep 57 71 57 71 1 || true
fi
echo "  intersection5s: found=$INTERSECTION5_FOUND_N (need >= $INTERSECTION5_MIN), chunk $INTERSECTION5_CHUNK facing $INTERSECTION5_FACING, SELFTEST=$SELFTEST"
[ "$INTERSECTION5_FOUND_N" -ge "$INTERSECTION5_MIN" ] \
    || fail "no placed start showed a $INTERSECTION5_MIN complete intersection5 (found $INTERSECTION5_FOUND_N)"
[ -n "$INTERSECTION5_CHUNK" ] || fail "no complete intersection5 was recorded to scan"
read -r LCX LCZ <<<"${INTERSECTION5_CHUNK/,/ }"
go_to_site $((LCX * 16)) $((LCZ * 16))
resync $((LCX * 16)) $((LCZ * 16))
read -r JX1 JY1 JZ1 JX2 JY2 JZ2 <<<"$INTERSECTION5_BOX"
ctl blocks "$JX1" "$JY1" "$JZ1" "$JX2" "$JY2" "$JZ2" > "$SCRATCH/intersection5.json"
J_PLANKS=$(count_of "$SCRATCH/intersection5.json" minecraft:oak_planks)
J_LADDERS=$(count_of "$SCRATCH/intersection5.json" minecraft:ladder)
J_RAILS=$(count_of "$SCRATCH/intersection5.json" minecraft:rail)
J_POWERED=$(count_of "$SCRATCH/intersection5.json" minecraft:powered_rail)
echo "  intersection5 box [$JX1,$JY1,$JZ1]..[$JX2,$JY2,$JZ2] facing $INTERSECTION5_FACING: oak_planks=$J_PLANKS ladder=$J_LADDERS rail=$J_RAILS powered_rail=$J_POWERED"
[ "$J_PLANKS" -ge 10 ] || fail "the intersection5 box holds only $J_PLANKS oak_planks"
[ "$J_LADDERS" -ge 1 ] || fail "the intersection5 box holds no inter-floor ladder"
I5_POS=$(pos_in_box "$SCRATCH/intersection5.json" minecraft:ladder)
[ "$I5_POS" != null ] || fail "no ladder cell in the intersection5 box"
read -r I5_CELL_X I5_CELL_Y I5_CELL_Z <<<"$(echo "$I5_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
INTERSECTION5_STATE=$(block_at "$I5_CELL_X" "$I5_CELL_Y" "$I5_CELL_Z")
echo "ctl block $I5_CELL_X $I5_CELL_Y $I5_CELL_Z -> $INTERSECTION5_STATE (the intersection5 ladder at chunk $INTERSECTION5_CHUNK)"
case "$INTERSECTION5_STATE" in
    minecraft:ladder*) ;;
    *) fail "the intersection5 ladder cell at $I5_CELL_X $I5_CELL_Y $I5_CELL_Z reads $INTERSECTION5_STATE" ;;
esac
read -r UX1 UY1 UZ1 UX2 UY2 UZ2 <<<"$UPPER_BOX"
ctl blocks "$UX1" "$UY1" "$UZ1" "$UX2" "$UY2" "$UZ2" > "$SCRATCH/upper-continuation.json"
U_PLANKS=$(count_of "$SCRATCH/upper-continuation.json" minecraft:oak_planks)
U_RAILS=$(count_of "$SCRATCH/upper-continuation.json" minecraft:rail)
U_POWERED=$(count_of "$SCRATCH/upper-continuation.json" minecraft:powered_rail)
echo "  upper continuation box [$UX1,$UY1,$UZ1]..[$UX2,$UY2,$UZ2] facing $UPPER_FACING: oak_planks=$U_PLANKS rail=$U_RAILS powered_rail=$U_POWERED"
[ "$U_PLANKS" -ge 5 ] || fail "the upper continuation's box holds only $U_PLANKS oak_planks"
[ $((U_RAILS + U_POWERED)) -ge 1 ] || fail "the upper continuation's box holds no rail"
U_POS=$(pos_in_box "$SCRATCH/upper-continuation.json" minecraft:rail)
[ "$U_POS" != null ] || U_POS=$(pos_in_box "$SCRATCH/upper-continuation.json" minecraft:oak_planks)
read -r U_CELL_X U_CELL_Y U_CELL_Z <<<"$(echo "$U_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
UPPER_STATE=$(block_at "$U_CELL_X" "$U_CELL_Y" "$U_CELL_Z")
echo "ctl block $U_CELL_X $U_CELL_Y $U_CELL_Z -> $UPPER_STATE (inside the upper continuation facing $UPPER_FACING at chunk $INTERSECTION5_CHUNK)"
case "$UPPER_STATE" in
    minecraft:rail*|minecraft:powered_rail*|minecraft:oak_planks*) ;;
    *) fail "the upper-continuation cell at $U_CELL_X $U_CELL_Y $U_CELL_Z reads $UPPER_STATE" ;;
esac

say "M: a placed start's branch run ends in an ore deposit and a zombie-villager room"
# `/bettermineshafts last` prints every ore_deposit (with its ore type) and
# zombie_room box. Those are upstream's end-of-chain pieces
# (`BetterMineshaftGenerator.java:34-60`): once the chain is spent, the next
# segment is a zombie room on a 2% roll, else an ore deposit, and it spawns no
# successor. The leg sweeps placements, records both kinds' boxes, then scans
# the first ore deposit holding its ore block and the first zombie room
# holding a spawner, reading one cell of each back with `ctl block`.
ORE_FOUND_N=0; ZOMBIE_FOUND_N=0
ORE_CANDS=(); ZOMBIE_CANDS=()
analyse_end_last() { # chunk-label last-text
    local label=$1 text=$2 line body kind _idx _boxword rest
    local x1 y1 z1 dots x2 y2 z2 fword facing oword otype
    local otype_local=""
    while IFS= read -r line; do
        body=${line#*: }
        read -r kind _idx _boxword rest <<<"$body"
        rest=${rest//[\[\],]/ }
        read -r x1 y1 z1 dots x2 y2 z2 fword facing oword otype <<<"$rest"
        [ -n "$facing" ] || continue
        case "$facing" in south|north|east|west) ;; *) continue ;; esac
        case "$kind" in
            ore_deposit)
                otype_local=${otype:-cobble}
                ORE_FOUND_N=$((ORE_FOUND_N + 1))
                ORE_CANDS+=("$x1|$y1|$z1|$x2|$y2|$z2|$facing|$otype_local|$label")
                ;;
            zombie_room)
                ZOMBIE_FOUND_N=$((ZOMBIE_FOUND_N + 1))
                ZOMBIE_CANDS+=("$x1|$y1|$z1|$x2|$y2|$z2|$facing|$label")
                ;;
        esac
    done < <(printf '%s\n' "$text" | grep -E ': (ore_deposit|zombie_room) [0-9]+ box ' || true)
}
end_sweep() { # cx1 cx2 cz1 cz2 skip_mode(0=none,1=skip 61..67,2=skip 57..71)
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            if [ "$skip" = 2 ] && [ "$cx" -ge 57 ] && [ "$cx" -le 71 ] && [ "$cz" -ge 57 ] && [ "$cz" -le 71 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_end_last "$cx,$cz" "$last"
            if [ "$ORE_FOUND_N" -ge "$END_MIN" ] && [ "$ZOMBIE_FOUND_N" -ge "$END_MIN" ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                echo "  end pieces at chunk $cx,$cz: ore_deposits=$ORE_FOUND_N zombie_rooms=$ZOMBIE_FOUND_N"
                return 0
            fi
        done
    done
    return 1
}
if ! end_sweep 61 67 61 67 0; then
    echo "  end pieces ore=$ORE_FOUND_N zombie=$ZOMBIE_FOUND_N (need >= $END_MIN each); widening the sweep"
    end_sweep 57 71 57 71 1 || true
fi
if [ "$END_MIN" = 1 ] && { [ "$ORE_FOUND_N" -lt 1 ] || [ "$ZOMBIE_FOUND_N" -lt 1 ]; }; then
    echo "  end pieces ore=$ORE_FOUND_N zombie=$ZOMBIE_FOUND_N; widening once more (default mode only)"
    end_sweep 53 75 53 75 2 || true
fi
echo "  end pieces: ore_deposits=$ORE_FOUND_N (need >= $END_MIN), zombie_rooms=$ZOMBIE_FOUND_N (need >= $END_MIN), SELFTEST=$SELFTEST"
[ "$ORE_FOUND_N" -ge "$END_MIN" ] \
    || fail "no placed start showed a $END_MIN ore deposit ending a run (found $ORE_FOUND_N ore deposits, $ZOMBIE_FOUND_N zombie rooms)"
[ "$ZOMBIE_FOUND_N" -ge "$END_MIN" ] \
    || fail "no placed start showed a $END_MIN zombie-villager room ending a run (found $ZOMBIE_FOUND_N zombie rooms, $ORE_FOUND_N ore deposits)"
# Scan ore candidates until one's box holds its ore block, then read that cell back.
ORE_CELL=""; ORE_CHUNK=""; ORE_TYPE_FOUND=""
for cand in "${ORE_CANDS[@]}"; do
    IFS='|' read -r OX1 OY1 OZ1 OX2 OY2 OZ2 OFACING OTYPE OLABEL <<<"$cand" || true
    case "$OTYPE" in
        cobble) ORE_BLOCK=minecraft:cobblestone ;;
        coal) ORE_BLOCK=minecraft:coal_ore ;;
        iron) ORE_BLOCK=minecraft:iron_ore ;;
        redstone) ORE_BLOCK=minecraft:redstone_ore ;;
        gold) ORE_BLOCK=minecraft:gold_ore ;;
        lapis) ORE_BLOCK=minecraft:lapis_ore ;;
        emerald) ORE_BLOCK=minecraft:emerald_ore ;;
        diamond) ORE_BLOCK=minecraft:diamond_ore ;;
        *) fail "unknown ore type in readout: $OTYPE" ;;
    esac
    read -r OCX OCZ <<<"${OLABEL/,/ }"
    go_to_site $((OCX * 16)) $((OCZ * 16))
    resync $((OCX * 16)) $((OCZ * 16))
    ctl blocks "$OX1" "$OY1" "$OZ1" "$OX2" "$OY2" "$OZ2" > "$SCRATCH/ore-deposit.json"
    ORE_N=$(count_of "$SCRATCH/ore-deposit.json" "$ORE_BLOCK")
    ORE_COBBLE_N=$(count_of "$SCRATCH/ore-deposit.json" minecraft:cobblestone)
    echo "  ore deposit box [$OX1,$OY1,$OZ1]..[$OX2,$OY2,$OZ2] facing $OFACING ore $OTYPE at chunk $OLABEL: $ORE_BLOCK=$ORE_N cobblestone=$ORE_COBBLE_N"
    if [ "$ORE_N" -ge 1 ]; then
        ORE_POS=$(pos_in_box "$SCRATCH/ore-deposit.json" "$ORE_BLOCK")
        read -r ORE_X ORE_Y ORE_Z <<<"$(echo "$ORE_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
        ORE_STATE=$(block_at "$ORE_X" "$ORE_Y" "$ORE_Z")
        echo "ctl block $ORE_X $ORE_Y $ORE_Z -> $ORE_STATE (the ore deposit's $OTYPE ore at chunk $OLABEL)"
        case "$ORE_STATE" in
            "$ORE_BLOCK"*) ;;
            *) fail "the ore cell at $ORE_X $ORE_Y $ORE_Z reads $ORE_STATE, want $ORE_BLOCK" ;;
        esac
        ORE_CELL="$ORE_X $ORE_Y $ORE_Z"; ORE_CHUNK=$OLABEL; ORE_TYPE_FOUND=$OTYPE
        break
    fi
done
[ -n "$ORE_CELL" ] || fail "no scanned ore-deposit box held its ore block"
# Scan zombie-room candidates until one's box holds a spawner, then read it back.
ZOMBIE_CELL=""; ZOMBIE_CHUNK=""
for cand in "${ZOMBIE_CANDS[@]}"; do
    IFS='|' read -r ZX1 ZY1 ZZ1 ZX2 ZY2 ZZ2 ZFACING ZLABEL <<<"$cand" || true
    read -r ZCX ZCZ <<<"${ZLABEL/,/ }"
    go_to_site $((ZCX * 16)) $((ZCZ * 16))
    resync $((ZCX * 16)) $((ZCZ * 16))
    ctl blocks "$ZX1" "$ZY1" "$ZZ1" "$ZX2" "$ZY2" "$ZZ2" > "$SCRATCH/zombie-room.json"
    Z_SPAWNERS=$(count_of "$SCRATCH/zombie-room.json" minecraft:spawner)
    Z_STONE=$(count_of "$SCRATCH/zombie-room.json" minecraft:stone)
    Z_BEDS=$(count_of "$SCRATCH/zombie-room.json" minecraft:black_bed)
    Z_BARRELS=$(count_of "$SCRATCH/zombie-room.json" minecraft:barrel)
    echo "  zombie room box [$ZX1,$ZY1,$ZZ1]..[$ZX2,$ZY2,$ZZ2] facing $ZFACING at chunk $ZLABEL: spawner=$Z_SPAWNERS stone=$Z_STONE black_bed=$Z_BEDS barrel=$Z_BARRELS"
    if [ "$Z_SPAWNERS" -ge 1 ]; then
        Z_POS=$(pos_in_box "$SCRATCH/zombie-room.json" minecraft:spawner)
        read -r Z_X Z_Y Z_Z <<<"$(echo "$Z_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
        ZOMBIE_STATE=$(block_at "$Z_X" "$Z_Y" "$Z_Z")
        echo "ctl block $Z_X $Z_Y $Z_Z -> $ZOMBIE_STATE (the zombie room's spawner at chunk $ZLABEL)"
        case "$ZOMBIE_STATE" in
            minecraft:spawner*) ;;
            *) fail "the spawner cell at $Z_X $Z_Y $Z_Z reads $ZOMBIE_STATE" ;;
        esac
        ZOMBIE_CELL="$Z_X $Z_Y $Z_Z"; ZOMBIE_CHUNK=$ZLABEL
        break
    fi
done
[ -n "$ZOMBIE_CELL" ] || fail "no scanned zombie-room box held a spawner"

say "N: a placed workstation room spawns a side-room dungeon four blocks below itself"
# `/bettermineshafts last` prints every dungeon box. A workstation room rolls
# `workstationDungeonSpawnRate` (0.25) in `SideRoom.addChildren:73-96` and, on
# the roll, spawns the 9x4x9 dungeon at `minY - 4` below itself, reached by
# the room's ladder and trapdoor. The leg sweeps placements, records dungeon
# boxes, then scans the first box holding both a spawner and a loot chest,
# reading the spawner cell back with `ctl block`.
DUNGEON_FOUND_N=0
DUNGEON_CANDS=()
analyse_dungeon_last() { # chunk-label last-text
    local label=$1 text=$2 line body kind _idx _boxword rest
    local x1 y1 z1 dots x2 y2 z2 fword facing
    while IFS= read -r line; do
        body=${line#*: }
        read -r kind _idx _boxword rest <<<"$body"
        rest=${rest//[\[\],]/ }
        read -r x1 y1 z1 dots x2 y2 z2 fword facing <<<"$rest"
        [ -n "$facing" ] || continue
        case "$facing" in south|north|east|west) ;; *) continue ;; esac
        if [ "$kind" = dungeon ]; then
            # The dungeon sits at minY-4 below its room: its box is 9x4x9.
            DUNGEON_FOUND_N=$((DUNGEON_FOUND_N + 1))
            DUNGEON_CANDS+=("$x1|$y1|$z1|$x2|$y2|$z2|$facing|$label")
        fi
    done < <(printf '%s\n' "$text" | grep -E ': dungeon [0-9]+ box ' || true)
}
dungeon_sweep() { # cx1 cx2 cz1 cz2 skip_mode(0=none,1=skip 61..67,2=skip 57..71)
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            if [ "$skip" = 2 ] && [ "$cx" -ge 57 ] && [ "$cx" -le 71 ] && [ "$cz" -ge 57 ] && [ "$cz" -le 71 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_dungeon_last "$cx,$cz" "$last"
            if [ "$DUNGEON_FOUND_N" -ge "$DUNGEON_MIN" ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                echo "  dungeons at chunk $cx,$cz: dungeons=$DUNGEON_FOUND_N"
                return 0
            fi
        done
    done
    return 1
}
if ! dungeon_sweep 61 67 61 67 0; then
    echo "  dungeons=$DUNGEON_FOUND_N (need >= $DUNGEON_MIN); widening the sweep"
    dungeon_sweep 57 71 57 71 1 || true
fi
if [ "$DUNGEON_MIN" = 1 ] && [ "$DUNGEON_FOUND_N" -lt 1 ]; then
    echo "  dungeons=$DUNGEON_FOUND_N; widening once more (default mode only)"
    dungeon_sweep 53 75 53 75 2 || true
fi
echo "  dungeons: dungeons=$DUNGEON_FOUND_N (need >= $DUNGEON_MIN), SELFTEST=$SELFTEST"
[ "$DUNGEON_FOUND_N" -ge "$DUNGEON_MIN" ] \
    || fail "no placed start showed a $DUNGEON_MIN side-room dungeon below a workstation room (found $DUNGEON_FOUND_N dungeons)"
# Scan dungeon candidates until one's box holds both its spawner and a chest.
DUNGEON_CELL=""; DUNGEON_CHUNK=""
for cand in "${DUNGEON_CANDS[@]}"; do
    IFS='|' read -r DX1 DY1 DZ1 DX2 DY2 DZ2 DFACING DLABEL <<<"$cand" || true
    read -r DCX DCZ <<<"${DLABEL/,/ }"
    go_to_site $((DCX * 16)) $((DCZ * 16))
    resync $((DCX * 16)) $((DCZ * 16))
    ctl blocks "$DX1" "$DY1" "$DZ1" "$DX2" "$DY2" "$DZ2" > "$SCRATCH/side-room-dungeon.json"
    D_SPAWNERS=$(count_of "$SCRATCH/side-room-dungeon.json" minecraft:spawner)
    D_CHESTS=$(count_of "$SCRATCH/side-room-dungeon.json" minecraft:chest)
    D_LADDERS=$(count_of "$SCRATCH/side-room-dungeon.json" minecraft:ladder)
    echo "  dungeon box [$DX1,$DY1,$DZ1]..[$DX2,$DY2,$DZ2] facing $DFACING at chunk $DLABEL: spawner=$D_SPAWNERS chest=$D_CHESTS ladder=$D_LADDERS"
    if [ "$D_SPAWNERS" -ge 1 ] && [ "$D_CHESTS" -ge 1 ]; then
        D_POS=$(pos_in_box "$SCRATCH/side-room-dungeon.json" minecraft:spawner)
        read -r D_X D_Y D_Z <<<"$(echo "$D_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
        DUNGEON_STATE=$(block_at "$D_X" "$D_Y" "$D_Z")
        echo "ctl block $D_X $D_Y $D_Z -> $DUNGEON_STATE (the side-room dungeon's spawner at chunk $DLABEL)"
        case "$DUNGEON_STATE" in
            minecraft:spawner*) ;;
            *) fail "the dungeon spawner cell at $D_X $D_Y $D_Z reads $DUNGEON_STATE" ;;
        esac
        DUNGEON_CELL="$D_X $D_Y $D_Z"; DUNGEON_CHUNK=$DLABEL
        break
    fi
done
[ -n "$DUNGEON_CELL" ] || fail "no scanned dungeon box held both a spawner and a chest"

say "O: the terrain-driven surface tunnel leaves the shaft toward the drop-off the ring found"
# `/bettermineshafts last` prints every tunnel box. Upstream samples the surface
# ring around the shaft at generation time and, where the terrain first drops to
# the tunnel floor, carves a five-wide tunnel out of the shaft's top four layers
# toward it (`VerticalEntrance.determineDirection:300-361`,
# `generateSurfaceTunnel:168-293`). The leg sweeps placements (widening in
# default mode like leg N), then scans a tunnel's own box with `ctl blocks`:
# the floor row at the box's lowest Y must hold the palette's planks, the
# interior above it must be carved air, and one floor cell is read back with
# `ctl block` at its own coordinate. Upstream's tunnel writes no rails; its
# count is logged here, never asserted.
TUNNEL_FOUND_N=0
TUNNEL_CANDS=()
analyse_tunnel_last() { # chunk-label last-text
    local label=$1 text=$2 line body kind _idx _boxword rest
    local x1 y1 z1 dots x2 y2 z2 fword facing
    while IFS= read -r line; do
        body=${line#*: }
        read -r kind _idx _boxword rest <<<"$body"
        rest=${rest//[\[\],]/ }
        read -r x1 y1 z1 dots x2 y2 z2 fword facing <<<"$rest"
        [ -n "$facing" ] || continue
        case "$facing" in south|north|east|west) ;; *) continue ;; esac
        if [ "$kind" = tunnel ]; then
            TUNNEL_FOUND_N=$((TUNNEL_FOUND_N + 1))
            TUNNEL_CANDS+=("$x1|$y1|$z1|$x2|$y2|$z2|$facing|$label")
        fi
    done < <(printf '%s\n' "$text" | grep -E ': tunnel [0-9]+ box ' || true)
}
tunnel_sweep() { # cx1 cx2 cz1 cz2 skip_mode(0=none,1=skip 61..67,2=skip 57..71)
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            if [ "$skip" = 2 ] && [ "$cx" -ge 57 ] && [ "$cx" -le 71 ] && [ "$cz" -ge 57 ] && [ "$cz" -le 71 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_tunnel_last "$cx,$cz" "$last"
            if [ "$TUNNEL_FOUND_N" -ge "$TUNNEL_MIN" ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                echo "  tunnels at chunk $cx,$cz: tunnels=$TUNNEL_FOUND_N"
                return 0
            fi
        done
    done
    return 1
}
if ! tunnel_sweep 61 67 61 67 0; then
    echo "  tunnels=$TUNNEL_FOUND_N (need >= $TUNNEL_MIN); widening the sweep"
    tunnel_sweep 57 71 57 71 1 || true
fi
if [ "$TUNNEL_MIN" = 1 ] && [ "$TUNNEL_FOUND_N" -lt 1 ]; then
    echo "  tunnels=$TUNNEL_FOUND_N; widening once more (default mode only)"
    tunnel_sweep 53 75 53 75 2 || true
fi
echo "  tunnels: tunnels=$TUNNEL_FOUND_N (need >= $TUNNEL_MIN), SELFTEST=$SELFTEST"
[ "$TUNNEL_FOUND_N" -ge "$TUNNEL_MIN" ] \
    || fail "no placed start showed a $TUNNEL_MIN surface tunnel leaving its shaft (found $TUNNEL_FOUND_N tunnels)"
# Scan tunnel candidates until one's floor row holds planks over a carved interior.
TUNNEL_CELL=""; TUNNEL_CHUNK=""; TUNNEL_FACING=""
for cand in "${TUNNEL_CANDS[@]}"; do
    IFS='|' read -r TX1 TY1 TZ1 TX2 TY2 TZ2 TFACING TLABEL <<<"$cand" || true
    read -r TCX TCZ <<<"${TLABEL/,/ }"
    go_to_site $((TCX * 16)) $((TCZ * 16))
    resync $((TCX * 16)) $((TCZ * 16))
    ctl blocks "$TX1" "$TY1" "$TZ1" "$TX2" "$TY2" "$TZ2" > "$SCRATCH/surface-tunnel.json"
    T_PLANKS=$(count_of "$SCRATCH/surface-tunnel.json" minecraft:oak_planks)
    T_FLOOR=$(jq -r --argjson y "$TY1" '[.blocks[] | select(.[1] == $y and (.[3] | startswith("minecraft:oak_planks")))] | length' "$SCRATCH/surface-tunnel.json")
    T_FENCE=$(count_of "$SCRATCH/surface-tunnel.json" minecraft:oak_fence)
    T_COBWEB=$(count_of "$SCRATCH/surface-tunnel.json" minecraft:cobweb)
    T_RAIL=$(count_of "$SCRATCH/surface-tunnel.json" minecraft:rail)
    # The interior cell one above the floor row's centre must be carved air: no
    # non-air entry at that coordinate in the scanned box.
    T_MID_X=$(( (TX1 + TX2) / 2 )); T_MID_Z=$(( (TZ1 + TZ2) / 2 )); T_MID_Y=$((TY1 + 1))
    T_MID=$(jq -r --argjson x "$T_MID_X" --argjson y "$T_MID_Y" --argjson z "$T_MID_Z" '[.blocks[] | select(.[0] == $x and .[1] == $y and .[2] == $z)] | length' "$SCRATCH/surface-tunnel.json")
    echo "  tunnel box [$TX1,$TY1,$TZ1]..[$TX2,$TY2,$TZ2] facing $TFACING at chunk $TLABEL: oak_planks=$T_PLANKS floor_planks=$T_FLOOR oak_fence=$T_FENCE cobweb=$T_COBWEB rail=$T_RAIL interior_blocks=$T_MID"
    if [ "$T_FLOOR" -ge 1 ] && [ "$T_MID" = 0 ]; then
        T_POS=$(jq -c --argjson y "$TY1" '[.blocks[] | select(.[1] == $y and (.[3] | startswith("minecraft:oak_planks")))][0] | .[0:3]' "$SCRATCH/surface-tunnel.json")
        read -r T_X T_Y T_Z <<<"$(echo "$T_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
        TUNNEL_STATE=$(block_at "$T_X" "$T_Y" "$T_Z")
        echo "ctl block $T_X $T_Y $T_Z -> $TUNNEL_STATE (the surface tunnel's floor at chunk $TLABEL)"
        case "$TUNNEL_STATE" in
            minecraft:oak_planks*) ;;
            *) fail "the tunnel floor cell at $T_X $T_Y $T_Z reads $TUNNEL_STATE" ;;
        esac
        TUNNEL_CELL="$T_X $T_Y $T_Z"; TUNNEL_CHUNK=$TLABEL; TUNNEL_FACING=$TFACING
        break
    fi
done
[ -n "$TUNNEL_CELL" ] || fail "no scanned tunnel box held a plank floor over a carved interior"

say "P: minecart entities on rail-bearing pieces + the room's furnace and barrel payloads"
# `/bettermineshafts last`'s summary counts the carts its corridor/branch
# pieces carry (`minecarts N` — the precomputed centre-line rule the writers
# emit from, `runtime::minecart_cells_for_piece`). The leg sweeps placements
# until the readout total reaches its target, stands inside a cart-bearing
# corridor's box and confirms a cart entity there (`ctl entities` by type,
# `ctl state`'s carts), reads its cell back as a rail, then finds a
# workstation room by its brick floor and reads its furnace (coal via
# `ctl container`) and loot barrel cells back.
CART_READOUT=0
CART_CANDS=()
ROOM_CHUNKS=()
analyse_cart_last() { # chunk-label last-text
    local plabel=$1 ptext=$2 pn prooms pline pbody pkind _pidx _pboxword prest
    local px1 py1 pz1 pdots px2 py2 pz2 pfword pfacing
    pn=$(printf '%s\n' "$ptext" | grep -oE 'minecarts [0-9]+' | head -1 | grep -oE '[0-9]+' || true)
    [ -n "$pn" ] || pn=0
    CART_READOUT=$((CART_READOUT + pn))
    prooms=$(printf '%s\n' "$ptext" | grep -oE '(^|[^a-z])room [0-9]+' | head -1 | grep -oE '[0-9]+' || true)
    if [ "${prooms:-0}" -ge 1 ]; then
        ROOM_CHUNKS+=("$plabel")
    fi
    if [ "$pn" -ge 1 ]; then
        while IFS= read -r pline; do
            pbody=${pline#*: }
            read -r pkind _pidx _pboxword prest <<<"$pbody"
            prest=${prest//[\[\],]/ }
            read -r px1 py1 pz1 pdots px2 py2 pz2 pfword pfacing _ptail <<<"$prest"
            [ -n "$pfacing" ] || continue
            case "$pfacing" in south|north|east|west) ;; *) continue ;; esac
            if [ "$pkind" = corridor ]; then
                CART_CANDS+=("$px1|$py1|$pz1|$px2|$py2|$pz2|$pfacing|$plabel")
            fi
        done < <(printf '%s\n' "$ptext" | grep -E ': corridor [0-9]+ box ' || true)
    fi
}
cart_sweep() { # cx1 cx2 cz1 cz2 skip target
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5 target=$6
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            if [ "$skip" = 2 ] && [ "$cx" -ge 57 ] && [ "$cx" -le 71 ] && [ "$cz" -ge 57 ] && [ "$cz" -le 71 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_cart_last "$cx,$cz" "$last"
            if [ "$CART_READOUT" -ge "$target" ] && [ "${#CART_CANDS[@]}" -ge 1 ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                echo "  minecarts at chunk $cx,$cz: readout=$CART_READOUT"
                return 0
            fi
        done
    done
    return 1
}
CART_TARGET=$MINECART_MIN
if [ "$CART_TARGET" != 100000 ]; then CART_TARGET=6; fi
cart_sweep 61 67 61 67 0 "$CART_TARGET" || true
if [ "$CART_READOUT" -lt "$CART_TARGET" ]; then
    echo "  minecarts readout=$CART_READOUT (target $CART_TARGET); widening the sweep"
    cart_sweep 57 71 57 71 1 "$CART_TARGET" || true
fi
if [ "$CART_TARGET" != 100000 ] && [ "$CART_READOUT" -lt "$CART_TARGET" ]; then
    echo "  minecarts readout=$CART_READOUT; widening once more (default mode only)"
    cart_sweep 53 75 53 75 2 "$CART_TARGET" || true
fi
echo "  minecarts: readout=$CART_READOUT (need >= $MINECART_MIN), corridors=${#CART_CANDS[@]}, SELFTEST=$SELFTEST"
[ "$CART_READOUT" -ge "$MINECART_MIN" ] \
    || fail "no placed start's readout carried $MINECART_MIN minecart(s) (readout $CART_READOUT)"
# Confirm a cart entity inside a cart-bearing corridor's box. Measured at
# this pin (probe-minecart): `ctl entities` lists only mobs/items/orbs and
# `ctl state`'s carts answer is null in the integrated client, while the
# carts themselves exist server-side (a type selector kills them). So the
# leg asks the server with a bounding-box entity selector per cart type
# (`execute if entity @e[type=...,x=,y=,z=,dx=,dy=,dz=]`, marker parsed from
# the reply; the `kill` form with a parsed count is the fallback), logs the
# `ctl entities` reply for the record, and reads a rail cell of the box back.
CART_KIND=""; CART_CELL=""; CART_CHUNK=""; CART_TRIES=0
for cand in "${CART_CANDS[@]}"; do
    IFS='|' read -r PX1 PY1 PZ1 PX2 PY2 PZ2 PFACING PLABEL <<<"$cand" || true
    read -r PCX PCZ <<<"${PLABEL/,/ }"
    go_to_site $((PCX * 16)) $((PCZ * 16))
    resync $((PCX * 16)) $((PCZ * 16))
    ctl tp $(( (PX1 + PX2) / 2 )).5 $((PY1 + 2)) $(( (PZ1 + PZ2) / 2 )).5 >/dev/null 2>&1 || true
    ctl wait 20 >/dev/null
    CART_TRIES=$((CART_TRIES + 1))
    DX=$((PX2 - PX1)); DY=$((PY2 - PY1)); DZ=$((PZ2 - PZ1))
    ENT_REPLY=$(ctl entities 48 minecraft:chest_minecart | jq -c '{entities: [.entities[]? | {type, pos}], tracked}')
    echo "  cart check at chunk $PLABEL corridor [$PX1,$PY1,$PZ1]..[$PX2,$PY2,$PZ2] facing $PFACING: ctl entities chest_minecart -> $ENT_REPLY (vehicles are not listed at this pin)"
    FOUND_KIND=""
    for ckind in chest tnt; do
        SEL="@e[type=minecraft:${ckind}_minecart,x=$PX1,y=$PY1,z=$PZ1,dx=$DX,dy=$DY,dz=$DZ]"
        EXEC_REPLY=$(ctl command "execute if entity $SEL run say BMS-CART-$ckind" | chat_all)
        echo "  execute if entity $SEL -> $EXEC_REPLY"
        if echo "$EXEC_REPLY" | grep -q "BMS-CART-$ckind"; then
            FOUND_KIND="minecraft:${ckind}_minecart"
            break
        fi
        KILL_REPLY=$(ctl command "kill $SEL" | chat_all)
        echo "  kill $SEL -> $KILL_REPLY"
        if echo "$KILL_REPLY" | grep -qE 'Killed [1-9]'; then
            FOUND_KIND="minecraft:${ckind}_minecart"
            break
        fi
    done
    if [ -n "$FOUND_KIND" ]; then
        ctl blocks "$PX1" "$PY1" "$PZ1" "$PX2" "$PY2" "$PZ2" > "$SCRATCH/cart-corridor.json"
        R_POS=$(pos_in_box "$SCRATCH/cart-corridor.json" minecraft:rail)
        if [ "$R_POS" = null ]; then
            R_POS=$(pos_in_box "$SCRATCH/cart-corridor.json" minecraft:powered_rail)
        fi
        read -r CART_X CART_Y CART_Z <<<"$(echo "$R_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
        CART_STATE=$(block_at "$CART_X" "$CART_Y" "$CART_Z")
        echo "ctl block $CART_X $CART_Y $CART_Z -> $CART_STATE (a rail cell of the corridor the $FOUND_KIND stands in, chunk $PLABEL)"
        case "$CART_STATE" in
            minecraft:rail*|minecraft:powered_rail*) ;;
            *) fail "the cart corridor's rail cell at $CART_X $CART_Y $CART_Z reads $CART_STATE" ;;
        esac
        CART_KIND=$FOUND_KIND
        CART_CELL="$CART_X $CART_Y $CART_Z"; CART_CHUNK=$PLABEL
        break
    fi
    if [ "$CART_TRIES" -ge 20 ]; then
        echo "  cart candidates exhausted after $CART_TRIES corridors"
        break
    fi
done
[ -n "$CART_CELL" ] || fail "no cart entity was found inside a cart-bearing corridor's box (readout $CART_READOUT, tried $CART_TRIES corridors)"
# The room's general payloads: sweep room-bearing starts (the cart sweep may
# have stopped before one), then scan their brick-floor columns for a furnace
# holding coal and the room's loot barrel.
if [ "${#ROOM_CHUNKS[@]}" -lt 8 ]; then
    ROOM_CHUNKS=()
    room_sweep() { # cx1 cx2 cz1 cz2 skip
        local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5
        local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
        ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
        go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
        local cx cz sx sz placed last
        for cx in $(seq "$cx1" "$cx2"); do
            for cz in $(seq "$cz1" "$cz2"); do
                if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                    continue
                fi
                sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
                placed=$(place "$OAK" "$sx" "$sz")
                case "$placed" in
                    Generated\ structure\ \"$OAK\"*) ;;
                    *) continue ;;
                esac
                last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
                analyse_cart_last "$cx,$cz" "$last"
                if [ "${#ROOM_CHUNKS[@]}" -ge 8 ]; then
                    echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                    return 0
                fi
            done
        done
        return 1
    }
    room_sweep 61 67 61 67 0 || room_sweep 57 71 57 71 1 || true
fi
if [ "${#ROOM_CHUNKS[@]}" -ge 1 ]; then
    ROOM_CHUNKS=($(printf '%s\n' "${ROOM_CHUNKS[@]}" | sort -u))
fi
echo "  room-bearing chunks for the furnace sweep: ${ROOM_CHUNKS[*]:-none}"
FURNACE_CELL=""; BARREL_CELL=""; COAL_N=0; FURNACE_CHUNK=""
for rlabel in "${ROOM_CHUNKS[@]}"; do
    [ -n "$FURNACE_CELL" ] && break
    read -r RCX RCZ <<<"${rlabel/,/ }"
    go_to_site $((RCX * 16)) $((RCZ * 16))
    resync $((RCX * 16)) $((RCZ * 16))
    for dx in -32 -16 0 16 32; do
        [ -n "$FURNACE_CELL" ] && break
        for dz in -32 -16 0 16 32; do
            [ -n "$FURNACE_CELL" ] && break
            box $((RCX * 16 + dx)) $((RCZ * 16 + dz)) "$SCRATCH/room-payload.json"
            BRICKS=$(( $(count_of "$SCRATCH/room-payload.json" minecraft:stone_bricks) + $(count_of "$SCRATCH/room-payload.json" minecraft:mossy_stone_bricks) + $(count_of "$SCRATCH/room-payload.json" minecraft:cracked_stone_bricks) ))
            FURNACES=$(count_of "$SCRATCH/room-payload.json" minecraft:furnace)
            BARRELS=$(count_of "$SCRATCH/room-payload.json" minecraft:barrel)
            echo "  room column chunk $((RCX + dx / 16)),$((RCZ + dz / 16)) (start $rlabel): bricks=$BRICKS furnace=$FURNACES barrel=$BARRELS"
            # The workstation room's signature is its brick floor; a column
            # without one is a zombie room's barrel, not this slice's cell.
            if [ "$BRICKS" -lt 30 ] || [ "$FURNACES" -lt 1 ]; then
                continue
            fi
            F_POS_LIST=$(jq -c '[.blocks[] | select(.[3] | startswith("minecraft:furnace")) | .[0:3]]' "$SCRATCH/room-payload.json")
            while IFS=$'\t' read -r FX FY FZ; do
                [ -n "$FX" ] || continue
                F_STATE=$(block_at "$FX" "$FY" "$FZ")
                CONT=$(ctl container "$FX" "$FY" "$FZ" 2>&1 || true)
                echo "ctl block $FX $FY $FZ -> $F_STATE (a workstation room's furnace at chunk $rlabel); ctl container -> $CONT"
                case "$F_STATE" in
                    minecraft:furnace*) ;;
                    *) continue ;;
                esac
                F_COAL=$(echo "$CONT" | jq -r '[.slots[]? | select(.item == "minecraft:coal")] | map(.count) | add // 0' 2>/dev/null || echo 0)
                if [ "${F_COAL:-0}" -ge 1 ]; then
                    # The barrel is its own one-in-four roll per room: a room
                    # whose furnace drew coal can still have missed its barrel,
                    # so keep sweeping rooms until one holds both. The room is
                    # 10 wide x 5 deep with its barrel seven cells from the
                    # furnaces, so the pair can straddle a chunk-column edge:
                    # check the neighbouring columns (brick-floor signature
                    # required there too) before moving to the next room.
                    if [ "$BARRELS" -lt 1 ]; then
                        NB_FX=$(( (FX / 16) * 16 )); NB_FZ=$(( (FZ / 16) * 16 ))
                        for NOX in $((NB_FX - 16)) $NB_FX $((NB_FX + 16)); do
                            [ -n "$BARREL_CELL" ] && break
                            for NOZ in $((NB_FZ - 16)) $NB_FZ $((NB_FZ + 16)); do
                                box "$NOX" "$NOZ" "$SCRATCH/room-neighbour.json"
                                NB_BRICKS=$(( $(count_of "$SCRATCH/room-neighbour.json" minecraft:stone_bricks) + $(count_of "$SCRATCH/room-neighbour.json" minecraft:mossy_stone_bricks) + $(count_of "$SCRATCH/room-neighbour.json" minecraft:cracked_stone_bricks) ))
                                NB_BARRELS=$(count_of "$SCRATCH/room-neighbour.json" minecraft:barrel)
                                if [ "$NB_BRICKS" -ge 30 ] && [ "$NB_BARRELS" -ge 1 ]; then
                                    NB_POS=$(pos_in_box "$SCRATCH/room-neighbour.json" minecraft:barrel)
                                    read -r NBX NBY NBZ <<<"$(echo "$NB_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
                                    NB_STATE=$(block_at "$NBX" "$NBY" "$NBZ")
                                    echo "ctl block $NBX $NBY $NBZ -> $NB_STATE (the workstation room's loot barrel in the neighbouring column of furnace $FX $FY $FZ at chunk $rlabel)"
                                    case "$NB_STATE" in
                                        minecraft:barrel*) BARREL_CELL="$NBX $NBY $NBZ" ;;
                                        *) echo "  neighbouring barrel cell reads $NB_STATE; listed but not claimed" ;;
                                    esac
                                    break
                                fi
                            done
                        done
                        if [ -z "$BARREL_CELL" ]; then
                            echo "  furnace at $FX $FY $FZ holds coal but neither its column nor its neighbours hold a loot barrel; trying the next room"
                            continue
                        fi
                    fi
                    FURNACE_CELL="$FX $FY $FZ"; COAL_N=$F_COAL; FURNACE_CHUNK=$rlabel
                    if [ "$BARRELS" -ge 1 ]; then
                        B_POS=$(pos_in_box "$SCRATCH/room-payload.json" minecraft:barrel)
                        read -r BX2 BY2 BZ2 <<<"$(echo "$B_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
                        B_STATE=$(block_at "$BX2" "$BY2" "$BZ2")
                        echo "ctl block $BX2 $BY2 $BZ2 -> $B_STATE (the workstation room's loot barrel at chunk $rlabel)"
                        case "$B_STATE" in
                            minecraft:barrel*) BARREL_CELL="$BX2 $BY2 $BZ2" ;;
                            *) echo "  barrel cell reads $B_STATE; listed but not claimed" ;;
                        esac
                    fi
                    break
                fi
                echo "  furnace at $FX $FY $FZ holds no coal (slot-1 zero roll); trying the next"
            done < <(echo "$F_POS_LIST" | jq -r '.[] | .[0], .[1], .[2]' | paste - - -)
        done
    done
done
[ -n "$FURNACE_CELL" ] || fail "no workstation-room furnace holding coal was read back in a brick-floor column"
[ -n "$BARREL_CELL" ] || fail "no workstation-room loot barrel was read back in the furnace's brick-floor column"

# ---- the loot inside the container payloads (evidence-only, 0.2.18) ----
# The barrel carries a LootTable, not items: a read before a player opens it
# lists empty slots; opening it unpacks the table (the pin's
# `RandomizableContainer.unpackLootTable`), and the same read then lists what
# the abandoned-mineshaft table generated. One shared writer
# (`pieces::loot_container_payload`) feeds this barrel, the zombie room's
# barrel, the dungeon's chests and the chest minecart, so this is the family's
# in-game proof. SELFTEST=18 demands an impossible count: the inverted leg
# must fail here.
LOOT_MIN=1
[ "$SELFTEST" = 18 ] && LOOT_MIN=100000
LOOT_IDS=" activator_rail beetroot_seeds book bread coal detector_rail diamond enchanted_book enchanted_golden_apple glow_berries gold_ingot golden_apple iron_ingot iron_pickaxe lapis_lazuli melon_seeds music_disc_bounce name_tag powered_rail pumpkin_seeds rail redstone torch "
# The table's own vocabulary is the authority when the prepared resources carry
# it: the hand list above once missed `enchanted_book`, which the table's
# `enchant_randomly` function can make from its `book` entry (measured in a
# hosted run: the opened barrel generated minecraft:enchanted_book).
LOOT_TABLE_JSON="$RES/data/minecraft/loot_table/chests/abandoned_mineshaft.json"
if [ -f "$LOOT_TABLE_JSON" ]; then
    LOOT_IDS=" $(grep -o '"name": *"minecraft:[a-z0-9_]*"' "$LOOT_TABLE_JSON" | sed 's/.*"minecraft://; s/"$//' | sort -u | tr '\n' ' ') "
    if grep -q 'enchant_randomly' "$LOOT_TABLE_JSON"; then LOOT_IDS="$LOOT_IDS enchanted_book "; fi
fi
container_items() { # x y z -> one "id count" line per non-empty slot
    ctl container "$1" "$2" "$3" 2>/dev/null \
        | jq -r '[.slots[]? | select(. != null)] | .[] | "\(.item) \(.count)"' 2>/dev/null || true
}
read -r LBX LBY LBZ <<<"$BARREL_CELL"
BEFORE_ITEMS=$(container_items "$LBX" "$LBY" "$LBZ" | grep -c . || true)
echo "  room loot barrel $LBX $LBY $LBZ before opening: $BEFORE_ITEMS item(s)"
[ "$BEFORE_ITEMS" -eq 0 ] \
    || fail "the room's loot barrel held $BEFORE_ITEMS item(s) before it was ever opened (the payload should be a table, not items)"
OPEN_CELL=""
for off in "1 0" "-1 0" "0 1" "0 -1"; do
    read -r OX OZ <<<"$off"
    NX=$((LBX + OX)); NY=$LBY; NZ=$((LBZ + OZ))
    NST=$(block_at "$NX" "$NY" "$NZ")
    case "$NST" in
        minecraft:air|minecraft:cave_air) OPEN_CELL="$NX $NY $NZ"; break ;;
    esac
done
[ -n "$OPEN_CELL" ] || fail "no air cell beside the room's loot barrel $BARREL_CELL to open it from"
read -r OX OY OZ <<<"$OPEN_CELL"
ctl tp "$((OX)).5 $OY $((OZ)).5" >/dev/null
ctl wait 2 >/dev/null
ctl look-at block "$LBX" "$LBY" "$LBZ" >/dev/null
INTERACT_REPLY=$(ctl interact "$LBX" "$LBY" "$LBZ" 2>&1 || true)
echo "  ctl interact $LBX $LBY $LBZ from $OPEN_CELL -> $INTERACT_REPLY"
ctl wait 5 >/dev/null
ITEMS=$(container_items "$LBX" "$LBY" "$LBZ")
ITEM_N=$(printf '%s\n' "$ITEMS" | grep -c . || true)
echo "  room loot barrel opened: ctl container -> $(printf '%s' "$ITEMS" | tr '\n' '|')"
ctl close >/dev/null 2>&1 || true
# The reader's differential: a plain barrel (no loot table) reads empty, so the
# nonzero read above is the payload's generated loot, not the reader.
PLAIN_ABOVE=$(block_at "$LBX" "$((LBY + 1))" "$LBZ")
case "$PLAIN_ABOVE" in
    minecraft:air|minecraft:cave_air)
        ctl command "setblock $LBX $((LBY + 1)) $LBZ minecraft:barrel" >/dev/null 2>&1 || true
        PLAIN_N=$(container_items "$LBX" "$((LBY + 1))" "$LBZ" | grep -c . || true)
        echo "  plain barrel control at $LBX $((LBY + 1)) $LBZ: $PLAIN_N item(s)"
        [ "$PLAIN_N" -eq 0 ] || fail "the plain barrel control held $PLAIN_N item(s): the container reader is not trustworthy"
        ctl command "setblock $LBX $((LBY + 1)) $LBZ minecraft:air" >/dev/null 2>&1 || true ;;
    *) echo "  plain barrel control skipped: $PLAIN_ABOVE above the loot barrel is not air" ;;
esac
BAD_LOOT=""
while read -r LID _LCNT; do
    [ -n "$LID" ] || continue
    case "$LOOT_IDS" in
        *" ${LID#minecraft:} "*) ;;
        *) BAD_LOOT="$BAD_LOOT $LID" ;;
    esac
done <<<"$ITEMS"
[ -z "$BAD_LOOT" ] || fail "the opened barrel produced item(s) the abandoned-mineshaft table cannot: $BAD_LOOT"
echo "  room loot barrel: items=$ITEM_N (need >= $LOOT_MIN), SELFTEST=$SELFTEST"
[ "$ITEM_N" -ge "$LOOT_MIN" ] \
    || fail "the opened room barrel generated $ITEM_N item(s), not $LOOT_MIN (SELFTEST=$SELFTEST)"
echo "  minecarts+furnace: readout=$CART_READOUT, cart $CART_KIND at $CART_CELL (chunk $CART_CHUNK), furnace coal=$COAL_N at $FURNACE_CELL (chunk $FURNACE_CHUNK), barrel at $BARREL_CELL, SELFTEST=$SELFTEST"

say "Q: branch wall torches off support stations, facing the centre line"
# `/bettermineshafts last`'s summary counts the torches its branch pieces carry
# (`torches N` — the precomputed `SmallTunnel.generateTorches` rule the branch
# writer emits from, `runtime::branch_torch_cells_for_piece`). The leg sweeps
# placements until the readout reaches its target, scans a torch-bearing
# branch's parsed box with `ctl blocks` for `minecraft:wall_torch`, asserts the
# torch sits at local y=2 against a side wall with its facing stepping toward
# the box centre, and reads the cell back: `ctl block` for the bare id and a
# single-cell `ctl blocks` (`state_at`) for the facing property, which
# `ctl block` does not carry.
TORCH_READOUT=0
TORCH_CANDS=()
analyse_torch_last() { # chunk-label last-text
    local tlabel=$1 ttext=$2 tn tline tbody tkind _tidx _tboxword trest
    local tx1 ty1 tz1 tdots tx2 ty2 tz2 tfword tfacing _ttail
    tn=$(printf '%s\n' "$ttext" | grep -oE 'torches [0-9]+' | head -1 | grep -oE '[0-9]+' || true)
    [ -n "$tn" ] || tn=0
    TORCH_READOUT=$((TORCH_READOUT + tn))
    if [ "$tn" -ge 1 ]; then
        while IFS= read -r tline; do
            tbody=${tline#*: }
            read -r tkind _tidx _tboxword trest <<<"$tbody"
            trest=${trest//[\[\],]/ }
            read -r tx1 ty1 tz1 tdots tx2 ty2 tz2 tfword tfacing _ttail <<<"$trest"
            [ -n "$tfacing" ] || continue
            case "$tfacing" in south|north|east|west) ;; *) continue ;; esac
            if [ "$tkind" = branch ]; then
                TORCH_CANDS+=("$tx1|$ty1|$tz1|$tx2|$ty2|$tz2|$tfacing|$tlabel")
            fi
        done < <(printf '%s\n' "$ttext" | grep -E ': branch [0-9]+ box ' || true)
    fi
}
torch_sweep() { # cx1 cx2 cz1 cz2 skip target
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5 target=$6
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_torch_last "$cx,$cz" "$last"
            if [ "$TORCH_READOUT" -ge "$target" ] && [ "${#TORCH_CANDS[@]}" -ge 1 ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                echo "  torches at chunk $cx,$cz: readout=$TORCH_READOUT"
                return 0
            fi
        done
    done
    return 1
}
TORCH_TARGET=$TORCH_MIN
if [ "$TORCH_TARGET" != 100000 ]; then TORCH_TARGET=3; fi
torch_sweep 61 67 61 67 0 "$TORCH_TARGET" || true
if [ "$TORCH_READOUT" -lt "$TORCH_TARGET" ]; then
    echo "  torches readout=$TORCH_READOUT (target $TORCH_TARGET); widening the sweep"
    torch_sweep 57 71 57 71 1 "$TORCH_TARGET" || true
fi
echo "  torches: readout=$TORCH_READOUT (need >= $TORCH_MIN), branches=${#TORCH_CANDS[@]}, SELFTEST=$SELFTEST"
[ "$TORCH_READOUT" -ge "$TORCH_MIN" ] \
    || fail "no placed start's readout carried $TORCH_MIN branch wall torch(es) (readout $TORCH_READOUT)"
TORCH_CELL=""; TORCH_STATE=""; TORCH_CHUNK=""; TORCH_FACING=""; TORCH_TRIES=0
for cand in "${TORCH_CANDS[@]}"; do
    IFS='|' read -r QX1 QY1 QZ1 QX2 QY2 QZ2 QFACING QLABEL <<<"$cand" || true
    read -r QCX QBZ <<<"${QLABEL/,/ }"
    go_to_site $((QCX * 16)) $((QBZ * 16))
    resync $((QCX * 16)) $((QBZ * 16))
    ctl blocks "$QX1" "$QY1" "$QZ1" "$QX2" "$QY2" "$QZ2" > "$SCRATCH/torch-branch.json"
    TORCH_TRIES=$((TORCH_TRIES + 1))
    QN=$(count_of "$SCRATCH/torch-branch.json" minecraft:wall_torch)
    echo "  branch box [$QX1,$QY1,$QZ1]..[$QX2,$QY2,$QZ2] facing $QFACING at chunk $QLABEL: wall_torch=$QN"
    [ "$QN" -ge 1 ] || continue
    Q_POS=$(pos_in_box "$SCRATCH/torch-branch.json" minecraft:wall_torch)
    read -r QTX QTY QTZ <<<"$(echo "$Q_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
    Q_STATE=$(state_at "$QTX" "$QTY" "$QTZ")
    Q_ID=$(block_at "$QTX" "$QTY" "$QTZ")
    echo "ctl block $QTX $QTY $QTZ -> $Q_ID; ctl blocks state -> $Q_STATE (a branch wall torch at chunk $QLABEL)"
    case "$Q_ID" in
        minecraft:wall_torch) ;;
        *) fail "the branch torch cell at $QTX $QTY $QTZ reads $Q_ID" ;;
    esac
    # The facing must step from the torch toward the box centre along the
    # secondary axis (x for a north/south run, z for an east/west run), and
    # the torch sits at the branch's local y=2 against a side wall.
    Q_FACING=$(echo "$Q_STATE" | grep -oE 'facing=[a-z]+' | head -1 | cut -d= -f2 || true)
    case "$QFACING" in
        north|south) QAXIS=x; QLO=$QX1; QHI=$QX2; QCOORD=$QTX; QPOSF=east; QNEGF=west ;;
        *) QAXIS=z; QLO=$QZ1; QHI=$QZ2; QCOORD=$QTZ; QPOSF=south; QNEGF=north ;;
    esac
    if [ "$((2 * QCOORD))" -lt "$((QLO + QHI))" ]; then QEXPECT=$QPOSF; else QEXPECT=$QNEGF; fi
    echo "  torch facing=$Q_FACING (expect $QEXPECT toward the centre on the $QAXIS axis, y=$QTY box-min-y=$QY1)"
    [ "$Q_FACING" = "$QEXPECT" ] \
        || fail "branch torch at $QTX $QTY $QTZ faces $Q_FACING, not toward the centre ($QEXPECT)"
    [ "$QTY" -eq $((QY1 + 2)) ] \
        || fail "branch torch at $QTX $QTY $QTZ is not at local y=2 (box min y $QY1)"
    TORCH_CELL="$QTX $QTY $QTZ"; TORCH_STATE=$Q_STATE; TORCH_CHUNK=$QLABEL; TORCH_FACING=$Q_FACING
    break
done
[ -n "$TORCH_CELL" ] || fail "no scanned branch box held a minecraft:wall_torch (readout $TORCH_READOUT, tried $TORCH_TRIES branches)"
echo "  branch torches: readout=$TORCH_READOUT, torch $TORCH_STATE at $TORCH_CELL (chunk $TORCH_CHUNK), SELFTEST=$SELFTEST"

say "R: a corridor segment straddled by branch heads on both sides (per-position sweeps)"
# `/bettermineshafts last` prints every corridor box and every run piece's
# box. A run head is a run piece running perpendicular to a corridor, one
# block outside its side wall, overlapping the segment along its length —
# only a head can touch the wall that way (later segments start one block
# past an earlier run piece). A segment is straddled when heads hang off
# BOTH walls: impossible under one roll per segment, routine under
# upstream's per-position both-sides sweeps (`BigTunnel.java:699-782`).
STRADDLE_FOUND_N=0; STRADDLE_CHUNK=""; STRADDLE_CORRIDOR_BOX=""; STRADDLE_CORRIDOR_FACING=""
STRADDLE_HEAD_CANDS=()
analyse_straddle_last() { # chunk-label last-text
    local rlabel=$1 rtext=$2 rline rbody rkind _ridx _rbw rrest
    local rx1 ry1 rz1 rdots rx2 ry2 rz2 rfword rfacing _rtail
    local -a s_corr_box=() s_corr_facing=() s_corr_pos=() s_corr_neg=() s_corr_posbox=() s_corr_negbox=() s_corr_done=()
    while IFS= read -r rline; do
        rbody=${rline#*: }
        read -r rkind _ridx _rbw rrest <<<"$rbody"
        rrest=${rrest//[\[\],]/ }
        read -r rx1 ry1 rz1 rdots rx2 ry2 rz2 rfword rfacing _rtail <<<"$rrest"
        [ -n "$rfacing" ] || continue
        case "$rfacing" in south|north|east|west) ;; *) continue ;; esac
        s_corr_box+=("$rx1 $ry1 $rz1 $rx2 $ry2 $rz2")
        s_corr_facing+=("$rfacing")
        s_corr_pos+=(0); s_corr_neg+=(0); s_corr_posbox+=(""); s_corr_negbox+=(""); s_corr_done+=(0)
    done < <(printf '%s\n' "$rtext" | grep -E ': corridor [0-9]+ box ' || true)
    while IFS= read -r rline; do
        rbody=${rline#*: }
        read -r rkind _ridx _rbw rrest <<<"$rbody"
        rrest=${rrest//[\[\],]/ }
        read -r rx1 ry1 rz1 rdots rx2 ry2 rz2 rfword rfacing _rtail <<<"$rrest"
        [ -n "$rfacing" ] || continue
        case "$rfacing" in south|north|east|west) ;; *) continue ;; esac
        local paxis pmin pmax
        case "$rfacing" in
            south|north) paxis=2; pmin=$rz1; pmax=$rz2 ;;
            *) paxis=0; pmin=$rx1; pmax=$rx2 ;;
        esac
        local ci=0
        while [ "$ci" -lt "${#s_corr_box[@]}" ]; do
            local cbox c_facing caxis cx1 cy1 cz1 cx2 cy2 cz2 cmin cmax head=0
            cbox=${s_corr_box[$ci]}; c_facing=${s_corr_facing[$ci]}
            case "$c_facing" in
                south|north) caxis=2 ;;
                *) caxis=0 ;;
            esac
            if [ "$paxis" != "$caxis" ]; then
                read -r cx1 cy1 cz1 cx2 cy2 cz2 <<<"$cbox"
                # Adjacency is on the piece's axis (the corridor's secondary
                # axis), tested against the corridor's extent on that axis.
                if [ "$paxis" = 2 ]; then cmin=$cz1; cmax=$cz2; else cmin=$cx1; cmax=$cx2; fi
                # Overlap is tested on the corridor's main axis: the piece's
                # span there must meet the corridor's own span.
                local overlap=0
                if [ "$caxis" = 2 ]; then
                    [ "$rz1" -le "$cz2" ] && [ "$rz2" -ge "$cz1" ] && overlap=1
                else
                    [ "$rx1" -le "$cx2" ] && [ "$rx2" -ge "$cx1" ] && overlap=1
                fi
                case "$rfacing" in
                    south|east) [ "$pmin" = $((cmax + 1)) ] && head=1 ;;
                    *) [ "$pmax" = $((cmin - 1)) ] && head=1 ;;
                esac
                if [ "$head" = 1 ] && [ "$overlap" = 1 ]; then
                    case "$rfacing" in
                        south|east)
                            s_corr_pos[$ci]=1
                            [ -z "${s_corr_posbox[$ci]}" ] && s_corr_posbox[$ci]="$rx1 $ry1 $rz1 $rx2 $ry2 $rz2 $rfacing $rkind $rlabel"
                            ;;
                        *)
                            s_corr_neg[$ci]=1
                            [ -z "${s_corr_negbox[$ci]}" ] && s_corr_negbox[$ci]="$rx1 $ry1 $rz1 $rx2 $ry2 $rz2 $rfacing $rkind $rlabel"
                            ;;
                    esac
                    if [ "${s_corr_pos[$ci]}" = 1 ] && [ "${s_corr_neg[$ci]}" = 1 ] && [ "${s_corr_done[$ci]}" = 0 ]; then
                        s_corr_done[$ci]=1
                        STRADDLE_FOUND_N=$((STRADDLE_FOUND_N + 1))
                        if [ -z "$STRADDLE_CHUNK" ]; then
                            STRADDLE_CHUNK=$rlabel; STRADDLE_CORRIDOR_BOX=$cbox; STRADDLE_CORRIDOR_FACING=$c_facing
                            STRADDLE_HEAD_CANDS+=("${s_corr_posbox[$ci]}" "${s_corr_negbox[$ci]}")
                        fi
                    fi
                fi
            fi
            ci=$((ci + 1))
        done
    done < <(printf '%s\n' "$rtext" | grep -E ': (branch|stair|turn|intersection|intersection5) [0-9]+ box ' || true)
}
straddle_sweep() { # cx1 cx2 cz1 cz2 skip_inner(0|1)
    local cx1=$1 cx2=$2 cz1=$3 cz2=$4 skip=$5
    local bx1=$((cx1 * 16)) bx2=$((cx2 * 16 + 15)) bz1=$((cz1 * 16)) bz2=$((cz2 * 16 + 15))
    ctl command "forceload add $bx1 $bz1 $bx2 $bz2" >/dev/null 2>&1 || true
    go_to_site $(( (cx1 + cx2) / 2 * 16 )) $(( (cz1 + cz2) / 2 * 16 ))
    local cx cz sx sz placed last
    for cx in $(seq "$cx1" "$cx2"); do
        for cz in $(seq "$cz1" "$cz2"); do
            if [ "$skip" = 1 ] && [ "$cx" -ge 61 ] && [ "$cx" -le 67 ] && [ "$cz" -ge 61 ] && [ "$cz" -le 67 ]; then
                continue
            fi
            sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
            placed=$(place "$OAK" "$sx" "$sz")
            case "$placed" in
                Generated\ structure\ \"$OAK\"*) ;;
                *) echo "  chunk $cx,$cz: $placed"; continue ;;
            esac
            last=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
            analyse_straddle_last "$cx,$cz" "$last"
            if [ "$STRADDLE_FOUND_N" -ge "$BOTH_SIDES_MIN" ]; then
                echo "  chunk $cx,$cz: $(echo "$last" | grep -m1 'last start')"
                echo "  straddled segments at chunk $cx,$cz: found=$STRADDLE_FOUND_N"
                return 0
            fi
        done
    done
    return 1
}
if ! straddle_sweep 61 67 61 67 0; then
    echo "  both-sides segments seen=$STRADDLE_FOUND_N (need >= $BOTH_SIDES_MIN); widening the sweep"
    straddle_sweep 57 71 57 71 1 || true
fi
echo "  both-sides segments: found=$STRADDLE_FOUND_N (need >= $BOTH_SIDES_MIN), chunk $STRADDLE_CHUNK corridor facing $STRADDLE_CORRIDOR_FACING box $STRADDLE_CORRIDOR_BOX, SELFTEST=$SELFTEST"
[ "$STRADDLE_FOUND_N" -ge "$BOTH_SIDES_MIN" ] \
    || fail "no placed start showed a $BOTH_SIDES_MIN corridor segment straddled by branches on both sides (found $STRADDLE_FOUND_N)"
[ -n "$STRADDLE_CHUNK" ] || fail "no straddled corridor segment was recorded to scan"
read -r RCX2 RCZ2 <<<"${STRADDLE_CHUNK/,/ }"
go_to_site $((RCX2 * 16)) $((RCZ2 * 16))
resync $((RCX2 * 16)) $((RCZ2 * 16))
STRADDLE_CELL=""; STRADDLE_HEAD_DESC=""
for cand in "${STRADDLE_HEAD_CANDS[@]}"; do
    read -r HX1 HY1 HZ1 HX2 HY2 HZ2 HFACING HKIND HLABEL <<<"$cand"
    ctl blocks "$HX1" "$HY1" "$HZ1" "$HX2" "$HY2" "$HZ2" > "$SCRATCH/straddle-head.json"
    H_PLANKS=$(count_of "$SCRATCH/straddle-head.json" minecraft:oak_planks)
    H_RAILS=$(count_of "$SCRATCH/straddle-head.json" minecraft:rail)
    H_POWERED=$(count_of "$SCRATCH/straddle-head.json" minecraft:powered_rail)
    if [ $((H_PLANKS + H_RAILS + H_POWERED)) -eq 0 ]; then
        # A stale client chunk reads as air; re-request and re-read once.
        resync $((RCX2 * 16)) $((RCZ2 * 16))
        ctl blocks "$HX1" "$HY1" "$HZ1" "$HX2" "$HY2" "$HZ2" > "$SCRATCH/straddle-head.json"
        H_PLANKS=$(count_of "$SCRATCH/straddle-head.json" minecraft:oak_planks)
        H_RAILS=$(count_of "$SCRATCH/straddle-head.json" minecraft:rail)
        H_POWERED=$(count_of "$SCRATCH/straddle-head.json" minecraft:powered_rail)
        echo "  (head box re-read after resync: oak_planks=$H_PLANKS rail=$H_RAILS powered_rail=$H_POWERED)"
    fi
    echo "  straddle head ($HKIND facing $HFACING at chunk $HLABEL) box [$HX1,$HY1,$HZ1]..[$HX2,$HY2,$HZ2]: oak_planks=$H_PLANKS rail=$H_RAILS powered_rail=$H_POWERED"
    H_POS=$(pos_in_box "$SCRATCH/straddle-head.json" minecraft:rail)
    if [ "$H_POS" = null ]; then H_POS=$(pos_in_box "$SCRATCH/straddle-head.json" minecraft:powered_rail); fi
    if [ "$H_POS" = null ]; then H_POS=$(pos_in_box "$SCRATCH/straddle-head.json" minecraft:oak_planks); fi
    [ "$H_POS" != null ] || continue
    [ "$H_PLANKS" -ge 5 ] || [ $((H_RAILS + H_POWERED)) -ge 1 ] || continue
    read -r H_CELL_X H_CELL_Y H_CELL_Z <<<"$(echo "$H_POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
    H_STATE=$(block_at "$H_CELL_X" "$H_CELL_Y" "$H_CELL_Z")
    echo "ctl block $H_CELL_X $H_CELL_Y $H_CELL_Z -> $H_STATE (inside the $HKIND head straddling corridor facing $STRADDLE_CORRIDOR_FACING at chunk $HLABEL)"
    case "$H_STATE" in
        minecraft:rail*|minecraft:powered_rail*|minecraft:oak_planks*) ;;
        *) continue ;;
    esac
    STRADDLE_CELL="$H_CELL_X $H_CELL_Y $H_CELL_Z"; STRADDLE_HEAD_DESC="$HKIND facing $HFACING at chunk $HLABEL"
    break
done
[ -n "$STRADDLE_CELL" ] || fail "no scanned straddle head box held its rail/planks to read back"

# ------------------------------------------------------------------ leg S
say "S: the config file — smallShaftSpawnRate = 1 written before relaunch"
CONFIG_FILE_FOUND=$(find "$SCRATCH" -name 'bettermineshafts-server.toml' 2>/dev/null | head -n 1)
echo "  game-written config file: ${CONFIG_FILE_FOUND:-<none>}"
[ -n "$CONFIG_FILE_FOUND" ] || fail "the game wrote no bettermineshafts-server.toml on first launch (register_configs did not run)"
echo "  its default text (head): $(head -n 4 "$CONFIG_FILE_FOUND" | tr '\n' ' ')"
ctl quit >/dev/null 2>&1 || true
sleep 3
sed -i 's/^smallShaftSpawnRate = .*/smallShaftSpawnRate = 1/' "$CONFIG_FILE_FOUND"
grep -q '^smallShaftSpawnRate = 1$' "$CONFIG_FILE_FOUND" || fail "the configured rate did not land in $CONFIG_FILE_FOUND"
echo "  configured: $(grep '^smallShaftSpawnRate' "$CONFIG_FILE_FOUND")"
launch bettermineshafts "$GAME"
STATUS_CFG=$(ctl command "/bettermineshafts status" | chat_all)
echo "$STATUS_CFG"
echo "$STATUS_CFG" | grep -q 'config .*smallShaftSpawnRate=1 ' \
    || fail "status does not name the configured smallShaftSpawnRate=1: $STATUS_CFG"
CONFIG_CELL=""; CONFIG_BRANCH_N=0; CONFIG_CHUNK=""; CONFIG_LAST=""
# The proven site from legs A-R: after relaunch its chunks load from the
# saved world, and `/place` regenerates over them as it did within the
# first launch.
forceload_site "$SITE_X" "$SITE_Z"
go_to_site "$SITE_X" "$SITE_Z"
resync "$SITE_X" "$SITE_Z"
for cx in 61 62 63 64 65 66; do
    for cz in 61 62 63 64 65 66; do
        sx=$((cx * 16 + 3)); sz=$((cz * 16 + 3))
        placed=$(place "$OAK" "$sx" "$sz")
        case "$placed" in
            Generated\ structure\ \"$OAK\"*) ;;
            *) echo "  chunk $cx,$cz: $placed"; continue ;;
        esac
        LAST_CFG=$(ctl command "/bettermineshafts last $cx $cz" | chat_all)
        echo "$LAST_CFG" | grep -m1 'last start' | sed 's/^/  /'
        echo "$LAST_CFG" | grep -m1 ': config ' | sed 's/^/  /'
        echo "$LAST_CFG" | grep -q ': config .*smallShaftSpawnRate=1 ' || continue
        BN=$(echo "$LAST_CFG" | grep -m1 'last start' | sed -nE 's/.*branch ([0-9]+).*/\1/p')
        [ -n "$BN" ] || continue
        if [ "$BN" -lt "$CONFIG_BRANCH_MIN" ]; then
            CONFIG_BRANCH_N=$BN; CONFIG_CHUNK="$cx,$cz"; CONFIG_LAST="$LAST_CFG"
            continue
        fi
        BOX=$(echo "$LAST_CFG" | grep -m1 -E ': branch [0-9]+ box ' | sed -nE 's/.*box \[(-?[0-9]+), (-?[0-9]+), (-?[0-9]+)\]\.\.\[(-?[0-9]+), (-?[0-9]+), (-?[0-9]+)\] facing.*/\1 \2 \3 \4 \5 \6/p')
        [ -n "$BOX" ] || continue
        read -r BX1 BY1 BZ1 BX2 BY2 BZ2 <<<"$BOX"
        ctl blocks "$BX1" "$BY1" "$BZ1" "$BX2" "$BY2" "$BZ2" > "$SCRATCH/config-branch.json"
        POS=$(pos_in_box "$SCRATCH/config-branch.json" minecraft:rail)
        if [ "$POS" = null ]; then POS=$(pos_in_box "$SCRATCH/config-branch.json" minecraft:powered_rail); fi
        if [ "$POS" = null ]; then POS=$(pos_in_box "$SCRATCH/config-branch.json" minecraft:oak_planks); fi
        [ "$POS" != null ] || continue
        read -r CFG_X CFG_Y CFG_Z <<<"$(echo "$POS" | jq -r '.[0], .[1], .[2]' | tr '\n' ' ')"
        ST=$(block_at "$CFG_X" "$CFG_Y" "$CFG_Z")
        echo "ctl block $CFG_X $CFG_Y $CFG_Z -> $ST (inside the configured-rate branch box [$BX1,$BY1,$BZ1]..[$BX2,$BY2,$BZ2] at chunk $cx,$cz)"
        case "$ST" in
            minecraft:rail*|minecraft:powered_rail*|minecraft:oak_planks*) ;;
            *) continue ;;
        esac
        CONFIG_CELL="$CFG_X $CFG_Y $CFG_Z"; CONFIG_BRANCH_N=$BN; CONFIG_CHUNK="$cx,$cz"; CONFIG_LAST="$LAST_CFG"
        break 2
    done
done
echo "  configured-rate branches: branch=$CONFIG_BRANCH_N (need >= $CONFIG_BRANCH_MIN), chunk ${CONFIG_CHUNK:-none}, SELFTEST=$SELFTEST"
echo "$CONFIG_LAST" | grep -q ': config .*smallShaftSpawnRate=1 ' \
    || fail "no placed start under the configured file carried the rate-1 config snapshot"
[ "$CONFIG_BRANCH_N" -ge "$CONFIG_BRANCH_MIN" ] \
    || fail "no placed start under smallShaftSpawnRate=1 grew $CONFIG_BRANCH_MIN branch pieces (found $CONFIG_BRANCH_N)"
[ -n "$CONFIG_CELL" ] || fail "no branch cell under the configured rate read back"

say "T: variant-2 braces fill from the leg randomizer — packed_ice/blue_ice below an inner corridor (0.2.17)"
# `/bettermineshafts last` prints an ice corridor's `legs inner at [lo, hi]`. Upstream's
# variant 2 fills its station cells from the LEG RANDOMIZER (`generateLegsVariant2`), and
# the ice config's leg randomizer is packed_ice (default) with blue_ice at 0.5. The scan
# reads the floor-2..floor-1 band inside the cross-row span (local x1..7, world secondary
# lo-1..hi+1): a station's y-1 row alone is 21 cells, so >= 20 ice cells is the shape
# floor, and one brace cell is read back at its own coordinate with its full state.
INNER_AT=""; INNER_LO=""; INNER_HI=""; INNER_Y=""; INNER_N=0; INNER_STATE=""; INNER_CHUNK=""
for CH in "64 64" "64 65" "65 64" "63 64" "64 63" "62 64" "64 62"; do
    read -r CX CZ <<<"$CH"
    SX=$((CX * 16 + 3)); SZ=$((CZ * 16 + 3))
    PLACED=$(place "$ICE" "$SX" "$SZ")
    case "$PLACED" in Generated\ structure\ \"$ICE\"*) ;; *) echo "  chunk $CX,$CZ: $PLACED"; continue ;; esac
    ctl wait 20 >/dev/null
    resync "$SX" "$SZ"
    LAST=$(ctl command "/bettermineshafts last $CX $CZ" | chat_all)
    CORRIDOR=$(echo "$LAST" | grep -m1 ': corridor .* legs inner at' || true)
    [ -n "$CORRIDOR" ] || { echo "  chunk $CX,$CZ: no inner corridor line"; continue; }
    echo "  chunk $CX,$CZ: $CORRIDOR"
    BOX=$(echo "$CORRIDOR" | sed -n \
        's/.*box \[\([-0-9]*\), \([-0-9]*\), \([-0-9]*\)\]\.\.\[\([-0-9]*\), \([-0-9]*\), \([-0-9]*\)\].*/\1 \2 \3 \4 \5 \6/p')
    [ -n "$BOX" ] || fail "could not read the corridor's box: $CORRIDOR"
    read -r X1 Y1 Z1 X2 Y2 Z2 <<<"$BOX"
    FACING=$(echo "$CORRIDOR" | sed -n 's/.*facing \([a-z]*\) legs.*/\1/p')
    LOHI=$(echo "$CORRIDOR" | sed -n 's/.*legs inner at \[\([-0-9]*\), \([-0-9]*\)\].*/\1 \2/p')
    [ -n "$FACING" ] && [ -n "$LOHI" ] || fail "could not read facing/leg columns: $CORRIDOR"
    read -r LO HI <<<"$LOHI"
    BY=$((Y1 - 1))
    case "$FACING" in
        south) SEC=0 ;;
        north) SEC=0 ;;
        east)  SEC=2 ;;
        west)  SEC=2 ;;
        *) fail "unknown corridor facing: $FACING" ;;
    esac
    ctl blocks "$X1" "$((Y1 - 2))" "$Z1" "$X2" "$((Y1 - 1))" "$Z2" > "$SCRATCH/inner.json"
    ICE_N=$(jq -c --argjson lo1 "$((LO - 1))" --argjson hi1 "$((HI + 1))" --argjson sec "$SEC" '
        [.blocks[] | select((.[3] | startswith("minecraft:packed_ice")) or (.[3] | startswith("minecraft:blue_ice")))
         | select(.[$sec] >= $lo1 and .[$sec] <= $hi1)] | length' "$SCRATCH/inner.json")
    echo "  inner braces: floor=$Y1 iceCellsInBand=$ICE_N (facing $FACING)"
    if [ "$ICE_N" -ge 20 ]; then
        for CAND in "$((LO - 1)) 0" "$((LO + 1)) 0" "$LO 3" "$((LO + 2)) 3"; do
            read -r CSEC CMZ <<<"$CAND"
            case "$FACING" in
                south) MX=$CSEC; MZ=$((Z1 + CMZ)) ;;
                north) MX=$CSEC; MZ=$((Z2 - CMZ)) ;;
                east)  MX=$((X1 + CMZ)); MZ=$CSEC ;;
                west)  MX=$((X2 - CMZ)); MZ=$CSEC ;;
            esac
            IST=$(state_at "$MX" "$BY" "$MZ")
            case "$IST" in
                minecraft:packed_ice*|minecraft:blue_ice*)
                    INNER_AT="$MX $BY $MZ"; INNER_STATE=$IST
                    echo "  brace cell $MX $BY $MZ -> $IST (a leg-randomizer brace cell)"
                    break ;;
            esac
        done
        if [ -n "$INNER_AT" ]; then
            INNER_LO=$LO; INNER_HI=$HI; INNER_Y=$BY; INNER_N=$ICE_N; INNER_CHUNK="$CX,$CZ"
            break
        fi
        echo "  chunk $CX,$CZ: no candidate brace cell read back as packed_ice/blue_ice"
    fi
done
[ -n "$INNER_AT" ] \
    || fail "no placed inner corridor hung leg-randomizer braces below its floor (SELFTEST=$SELFTEST)"
read -r IX IYY IZ <<<"$INNER_AT"
echo "ctl block $IX $IYY $IZ -> $(block_at "$IX" "$IYY" "$IZ") (a variant-2 brace cell below the inner corridor at chunk $INNER_CHUNK, full state $INNER_STATE)"
echo "  variant-2 braces: iceCells=$INNER_N (need >= $INNER_MIN), legs [$INNER_LO, $INNER_HI] at y $INNER_Y, chunk $INNER_CHUNK, SELFTEST=$SELFTEST"
[ "$INNER_N" -ge "$INNER_MIN" ] \
    || fail "no $INNER_MIN-cell variant-2 brace span below an inner corridor: $INNER_N"

echo "PASS: bettermineshafts — $OAK generates entrance/corridor/stair/room in a real level"
echo "      (ladder $LADDER_AT, rail $RAIL_AT, ascending stair rail $STAIR_X $STAIR_Y $STAIR_Z,"
echo "      room bricks $RX $RY $RZ, iron_bars=$IRON_N, crafting_table=$CRAFT_N); variant-1"
echo "      oak_fence wedges on legs [$BRACE_LO, $BRACE_HI] at y=$BRACE_Y read back at $BRACE_AT ($BRACE_STATE); variant-2 ice braces $INNER_N cells below legs [$INNER_LO, $INNER_HI] at chunk $INNER_CHUNK, cell $INNER_AT read back;"
echo "      ice palette, biome $BIOME_HIT, probe $EXPECTED_PIECES pieces, unknown id refused,"
echo "      branch run $BEST_RUN_N segments at y=$BEST_RUN_Y (chunk $BEST_RUN_CHUNK) scanned in game;"
echo "      turn $TURN_IN exits $TURN_EXIT at chunk $TURN_CHUNK, corner rail $CURVED_X $CURVED_Y"
echo "      $CURVED_Z shape=$TURN_SHAPE, post-turn cell $POST_X $POST_Y $POST_Z read back;"
echo "      intersection facing $INTERSECTION_FACING at chunk $INTERSECTION_CHUNK, side cell $S_CELL_X $S_CELL_Y $S_CELL_Z read back; intersection5 facing $INTERSECTION5_FACING at chunk $INTERSECTION5_CHUNK, ladder cell $I5_CELL_X $I5_CELL_Y $I5_CELL_Z and upper cell $U_CELL_X $U_CELL_Y $U_CELL_Z read back; ore deposit $ORE_TYPE_FOUND at chunk $ORE_CHUNK cell $ORE_CELL and zombie-room spawner at chunk $ZOMBIE_CHUNK cell $ZOMBIE_CELL read back; side-room dungeon spawner at chunk $DUNGEON_CHUNK cell $DUNGEON_CELL read back; surface tunnel facing $TUNNEL_FACING at chunk $TUNNEL_CHUNK, floor cell $TUNNEL_CELL read back; minecart $CART_KIND at $CART_CELL (chunk $CART_CHUNK), room furnace coal=$COAL_N at $FURNACE_CELL and barrel $BARREL_CELL read back (its loot: $ITEM_N item(s) after opening, every id from the abandoned-mineshaft table); branch wall torch $TORCH_STATE at $TORCH_CELL (chunk $TORCH_CHUNK, readout torches $TORCH_READOUT) read back; both-sides straddle at chunk $STRADDLE_CHUNK (corridor facing $STRADDLE_CORRIDOR_FACING, $STRADDLE_HEAD_DESC, cell $STRADDLE_CELL, found $STRADDLE_FOUND_N) read back; configured rate smallShaftSpawnRate=1 (chunk $CONFIG_CHUNK, branch $CONFIG_BRANCH_N, cell $CONFIG_CELL) read back"
