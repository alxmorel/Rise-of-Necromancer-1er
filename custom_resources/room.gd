class_name Room
extends Resource

enum Type {NOT_ASSIGNED, MONSTER, TREASURE, CAMPFIRE, SHOP, BOSS, SCHOOL}

@export var type: Type
@export var position: Vector2
@export var selected := false
@export var battle_stats: BattleStats

func set_type(new_type: Type) -> Room:
	type = new_type
	return self
