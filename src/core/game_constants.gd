# game_constants.gd — single source of truth for every timing, budget, threshold,
# and tunable value in Flip Flock. No magic numbers in modules (TDD §6, GDD §12.4).
#
# Phase 0 scope (TASK-003): values that Phase 0 itself needs (viewport, cell floors,
# test budgets) plus the documented timing/budget constants required by later phases.
# Gameplay-rule constants (R1–R10 semantics) land with their owning phases.
#
# All values trace to the documentation package:
#   - Timings: GDD §8.1–8.2 / FSD §34 / TDD §13, §18   (ms)
#   - Solver budgets: GDD §5.4 / TDD §22 / DATA_DICTIONARY §14
#   - Board bounds: DATA_DICTIONARY §4, §10 / GDD §3.10, §13.1
#   - Accessibility floors: GDD §15.1 / PRD §17
#
# NOTE [PALETTE PROVISIONAL]: the GDD §7.2 pastel palette hex values are not present
# in the repository (GDD source absent — see audit note). Palette entries below are
# PROVISIONAL placeholders pending the §7.2 palette; they are flagged in the audit
# and must be reconciled when the palette becomes available. Rendering does not use
# them until then.

class_name GameConstants
extends RefCounted


# --- Viewport / display (TDD §6; GDD §12.2) -----------------------------------
const DESIGN_WIDTH: int = 1080
const DESIGN_HEIGHT: int = 1920
const PORTRAIT_LOCKED: bool = true


# --- Board geometry bounds (DATA_DICTIONARY §4, §10; GDD §3.10, §13.1) --------
const GRID_MIN_ROWS: int = 2
const GRID_MAX_ROWS: int = 8
const GRID_MIN_COLS: int = 2
const GRID_MAX_COLS: int = 8
const MAX_ENTITIES: int = 14


# --- Direction (DATA_DICTIONARY §5) --------------------------------------------
# 0=UP 1=RIGHT 2=DOWN 3=LEFT; CW rotation is (dir + delta) mod 4.
const DIR_COUNT: int = 4
# Chebyshev distance cap that DEC-006 proposes for the ripple stagger.
const RIPPLE_STAGGER_CAP_MS: float = 60.0   # [PROPOSED DEC-006 — Phase 5]


# --- Accessibility floors (GDD §15.1 / PRD §17) --------------------------------
const TOUCH_TARGET_MIN_DP: int = 48
const CELL_MIN_DP: int = 44


# --- Animation timing (GDD §8.1–8.2 / FSD §34 / TDD §13, §18) ------------------
# Resolution window budget: escape + wave + settle MUST NOT exceed 550 ms on-device.
const RESOLUTION_WINDOW_MAX_MS: float = 550.0
const ESCAPE_ANIM_MS: float = 280.0
const WAVE_ANIM_MS: float = 250.0
const SETTLE_ANIM_MS: float = 20.0
# DEC-006 [PROPOSED — Phase 5]: per-bird stagger min(40ms × Chebyshev, 60ms) and
# 190 ms spin so the whole wave fits WAVE_ANIM_MS inside the window.
const ROTATION_SPIN_MS: float = 190.0
const ROTATION_OVERSHOOT_DEG: float = 5.0
const BLOCKED_SHAKE_MS: float = 150.0
const BLOCKED_SHAKE_PX: float = 6.0
const BLOCKED_SHAKE_OSCILLATIONS: int = 3
const UNDO_CROSSFADE_MS: float = 120.0
const UI_TRANSITION_MS: float = 180.0
const UI_TRANSITION_SLIDE_PX: float = 12.0
const STAR_POP_MS: float = 400.0
const STAR_STAGGER_MS: float = 200.0
const IDLE_BOUNCE_MS: float = 1600.0


# --- Input (GDD §12.3 / FSD §11) ------------------------------------------------
const TAP_MAX_MS: float = 200.0
const TAP_MAX_DRIFT_PX: float = 12.0
const SWIPE_MIN_PX: float = 24.0


# --- Solver budgets (GDD §5.4 / TDD §22 / NFR-010) -----------------------------
const SOLVER_BUDGET_IN_GAME_MS: int = 2000
const SOLVER_BUDGET_VALIDATION_MS: int = 10000
const SOLVER_BUDGET_NIGHTLY_MS: int = 60000


# --- Undo (GDD §3.9 / NFR-009) --------------------------------------------------
const UNDO_MAX_RESTORE_MS: float = 16.0


# --- Screens / lifecycle (GDD §6 / FSD §5) --------------------------------------
const SPLASH_DURATION_MS: float = 1200.0
const SPLASH_SKIP_AFTER_MS: float = 600.0
const SCREEN_PREPARE_LOADING_THRESHOLD_MS: float = 400.0
const LEVEL_LOAD_MAX_MS: float = 100.0


# --- Performance budgets (GDD §14.3–14.4 / NFR-001..007) ------------------------
const FRAME_BUDGET_MS: float = 8.0
const GRID_OP_MAX_MS: float = 0.5
const FX_POOL_SIZE: int = 128
const SAVE_MAX_BYTES: int = 20480  # <20 KB (GDD §14.2 / NFR-015)


# --- MVP star rule (GDD §4.4 / PRD FR-016) --------------------------------------
const MVP_STAR_AWARD: int = 3


# --- Provisional palette [PROPOSED — pending GDD §7.2 palette availability] ----
# Names carry the documented palette role descriptions; hex values are placeholders
# pending the authoritative GDD §7.2 values (see file header note).
const PALETTE: Dictionary = {
	"cream": Color("FFF9EC"),
	"sky": Color("A8D8EA"),
	"coral": Color("FF8A70"),
	"mint": Color("9FE2BF"),
	"lavender": Color("C3B1E1"),
	"butter": Color("FFE5A0"),
	"charcoal": Color("3A3A3A"),
	"warm_sand": Color("E8DCC0"),
	"slate": Color("6B7280"),
}
