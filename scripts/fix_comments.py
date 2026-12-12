import sys

FIXES = {
    "src/core/level_manager.gd": [
        # is_unlocked: drop two stray dead-position copies of the comment; keep one.
        (
            "\tif not _levels.has(id):\n\t\treturn false\n\n\t\t\t# First level of a world: every level of the previous world must be cleared.\n\tvar lvl: LevelData = _levels[id]\n\tif lvl.world == 1 and lvl.index == 1:\n\t\treturn true\n\n\t\t\t# First level of a world: every level of the previous world must be cleared.\n\tif lvl.index > 1:\n\t\treturn _is_cleared(_sibling_id(lvl.world, lvl.index - 1))\n\t\t\t# First level of a world: every level of the previous world must be cleared.\n\tvar prev_levels: Array = _by_world.get(lvl.world - 1, [])",
            "\tif not _levels.has(id):\n\t\treturn false\n\tvar lvl: LevelData = _levels[id]\n\tif lvl.world == 1 and lvl.index == 1:\n\t\treturn true\n\tif lvl.index > 1:\n\t\treturn _is_cleared(_sibling_id(lvl.world, lvl.index - 1))\n\t# First level of a world: every level of the previous world must be cleared.\n\tvar prev_levels: Array = _by_world.get(lvl.world - 1, [])",
        ),
    ],
    "src/core/grid_model.gd": [
        # is_valid_escape compass comment continuation: align to the comment's first line.
        (
            "\t\t# Compass entities carry no facing direction (Post-MVP content; TDD §29\n\t\t\t# MVP-safe stub). MVP levels contain standard birds only.\n\t\tpush_error(",
            "\t\t# Compass entities carry no facing direction (Post-MVP content; TDD §29\n\t\t# MVP-safe stub). MVP levels contain standard birds only.\n\t\tpush_error(",
        ),
        # try_escape wave comment continuation: align to the comment's first line.
        (
            "\t# Basic R6 wave (MVP standard content): row ∪ column survivors, ascending id\n\t\t# (canonical determinism order, GDD §3.6); +90° CW each, exactly once.\n\tvar changes: Array = []",
            "\t# Basic R6 wave (MVP standard content): row ∪ column survivors, ascending id\n\t# (canonical determinism order, GDD §3.6); +90° CW each, exactly once.\n\tvar changes: Array = []",
        ),
    ],
    "src/gameplay/board_view.gd": [
        (
            "\t# Center the board block horizontally (Node2D position; DEC-010 safe-area\n\t\t# layout is Phase 5 scope).\n\tposition.x =",
            "\t# Center the board block horizontally (Node2D position; DEC-010 safe-area\n\t# layout is Phase 5 scope).\n\tposition.x =",
        ),
        (
            "\t## HUD text surface (FR-012 / TASK-021): \"Rescued X / N\". X = rescued_count()\n\t\t# (identical to moves()); N = total birds. The on-screen HUD widget itself is\n\t\t# Phase 5 scope (TASK-048).\nstatic func hud_text(",
            "\t## HUD text surface (FR-012 / TASK-021): \"Rescued X / N\". X = rescued_count()\n\t## (identical to moves()); N = total birds. The on-screen HUD widget itself is\n\t## Phase 5 scope (TASK-048).\nstatic func hud_text(",
        ),
        (
            "\t## ASCII dump of the CURRENT rendered board (headless \"displays any level JSON\"\n\t\t# evidence — M1 exit criterion). Birds render their direction char (compass\n\t\t# 'X'), obstacles '#', one-way tiles their lowercase pass-direction char;\n\t\t# empty cells '.'. A bird standing on a tile renders as the bird char (the\n\t\t# tile-under-bird edge case is T35, Phase 5+).\nfunc render_text()",
            "\t## ASCII dump of the CURRENT rendered board (headless \"displays any level JSON\"\n\t\t# evidence — M1 exit criterion). Birds render their direction char (compass\n\t\t# 'X'), obstacles '#', one-way tiles their lowercase pass-direction char;\n\t\t# empty cells '.'. A bird standing on a tile renders as the bird char (the\n\t\t# tile-under-bird edge case is T35, Phase 5+).\nfunc render_text()",
        ),
        (
            "\t## Builds the board from a level + its live model state. Call again after any\n\t\t# committed change to re-render (views poll state; they receive no writes).\nfunc display(",
            "\t## Builds the board from a level + its live model state. Call again after any\n\t## committed change to re-render (views poll state; they receive no writes).\nfunc display(",
        ),
    ],
    "tests/test_grid_model.gd": [
        # grid-bounds comment: 2 tabs -> 1 tab.
        (
            "\t\t# 2x2 is the schema minimum (DATA_DICTIONARY §4) — a valid minimal board.\n\tvar min_board := _parse_board(",
            "\t# 2x2 is the schema minimum (DATA_DICTIONARY §4) — a valid minimal board.\n\tvar min_board := _parse_board(",
        ),
        # compass parse loop: remove two stray dead-position comment copies.
        (
            "\t\tif ok_form == null:\n\t\t\tdc[\"entities\"][0][\"dir\"] = null\n\n\t\t\t# Compass runtime dir is the -1 sentinel (DATA_DICTIONARY §5).\n\t\telse:\n\t\t\tdc[\"entities\"][0].erase(\"dir\")\n\n\t\t\t# Compass runtime dir is the -1 sentinel (DATA_DICTIONARY §5).\n\t\tvar errs: Array = []",
            "\t\tif ok_form == null:\n\t\t\tdc[\"entities\"][0][\"dir\"] = null\n\t\telse:\n\t\t\tdc[\"entities\"][0].erase(\"dir\")\n\t\tvar errs: Array = []",
        ),
    ],
}

ok = True
for path, pairs in FIXES.items():
    src = open(path).read()
    for old, new in pairs:
        if old not in src:
            print(f"FAIL {path}: pattern not found: {old[:60]!r}")
            ok = False
        else:
            src = src.replace(old, new, 1)
    open(path, "w").write(src)
    print(f"fixed {path}")
sys.exit(0 if ok else 1)
