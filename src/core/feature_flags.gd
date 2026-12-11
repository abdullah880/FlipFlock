# feature_flags.gd — SYS-010 flag scaffolding that isolates all Post-MVP systems.
# Every Post-MVP surface (GDD §18.2 / PRD §12) is false for the entire MVP lifetime:
#   hints, achievements, dailies, cosmetics, ads, IAP, analytics, compass,
#   double birds, one-way tiles, obstacles, share card, premium bundle, replay import.
# MVP import graphs must contain no Post-MVP module (TDD §12 rule 6, AGENTS §5).
# Autoloaded as `FeatureFlags` in project.godot.

extends Node


const FLAG_NAMES: Array = [
	"hints",            # v1.1 (GDD §10, §18.2)
	"achievements",     # v1.1 (GDD §9.3)
	"locked_birds",     # v1.1 content at L46 (DEC-007 [PROPOSED])
	"double_birds",     # v1.2 (GDD §3.10)
	"one_way_tiles",    # v1.2 (GDD §3.10)
	"obstacles",        # v1.2 (GDD §3.10)
	"daily_challenges",  # v1.2 (GDD §9.4)
	"cosmetics",        # v1.2 (GDD §9.6)
	"rewarded_ads",     # v1.2 (GDD §11.2)
	"iap",              # v1.2 (GDD §11.3)
	"analytics",        # v1.2 (GDD §12.7)
	"compass_birds",    # v1.3 (GDD §3.10)
	"share_card",       # v1.1 (DEC-008 [PROPOSED])
	"replay_import",    # v1.4+ (GDD §9.8)
]


var _flags: Dictionary = {}


func _init() -> void:
	for flag_name in FLAG_NAMES:
		_flags[flag_name] = false


## All flags are compile-time false for the MVP; there is no enable path in code.
func is_enabled(flag_name: String) -> bool:
	return _flags.get(flag_name, false)


## List of currently enabled flags — used by the T45 smoke audit (always empty in MVP).
func enabled_flags() -> Array:
	var out: Array = []
	for flag_name in FLAG_NAMES:
		if _flags[flag_name]:
			out.append(flag_name)
	return out
