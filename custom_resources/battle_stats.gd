class_name BattleStats
extends Resource

@export_range(0,2) var battle_tier: int
@export_range(0.0, 10.0) var weight: float
@export var gold_reward_min: int
@export var gold_reward_max: int
@export var enemies: PackedScene
## XP de joueur gagnée en remportant ce combat (0 = valeur selon le palier)
@export var xp_reward: int = 0

var accumulated_weight: float = 0.0

const DEFAULT_XP := 20
const XP_PER_TIER := 15


func get_xp_reward() -> int:
	return xp_reward if xp_reward > 0 else DEFAULT_XP + battle_tier * XP_PER_TIER


func roll_gold_reward() -> int:
	return randi_range(gold_reward_min, gold_reward_max)
	
