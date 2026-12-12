import hashlib

TARGETS = [
    "src/core/level_data.gd",
    "src/core/level_manager.gd",
    "src/core/grid_model.gd",
    "src/gameplay/board_view.gd",
    "tests/test_grid_model.gd",
    "src/core/game_constants.gd",
    "src/core/directions.gd",
    "src/core/log.gd",
    "src/core/feature_flags.gd",
    "tests/run_all.gd",
    "tests/test_foundation.gd",
    "CHECKLIST.md",
    "DEVELOPMENT_LOG.md",
    "TDD.md",
]

for t in TARGETS:
    data = open(t, "rb").read()
    sha = hashlib.sha1(b"blob %d\x00" % len(data) + data).hexdigest()
    nl = data.count(b"\n")
    print(f"{sha}  {t}  ({len(data)} bytes, {nl} newlines)")
