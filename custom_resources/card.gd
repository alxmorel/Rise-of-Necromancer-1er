class_name Card
extends Resource

enum Type {ATTACK, DEFEND, POWER, SKILL}
enum Rarity {COMMON, UNCOMMON, RARE, EPIC, LEGENDARY}
enum Target {SELF, SINGLE_ENEMY, ALL_ENEMIES, EVERYONE}

const RARITY_COLORS :={
	Card.Rarity.COMMON: Color.LIGHT_GRAY,
	Card.Rarity.UNCOMMON: Color.REBECCA_PURPLE,
	Card.Rarity.RARE: Color.GOLD,
	Card.Rarity.EPIC: Color(1.0, 0.35, 0.2),
	Card.Rarity.LEGENDARY: Color(0.3, 0.95, 1.0),
}

const RARITY_NAMES := {
	Card.Rarity.COMMON: "Commune",
	Card.Rarity.UNCOMMON: "Peu commune",
	Card.Rarity.RARE: "Rare",
	Card.Rarity.EPIC: "Épique",
	Card.Rarity.LEGENDARY: "Légendaire",
}

## Niveau maximum atteignable par fusion
const MAX_LEVEL := 5
## Nombre d'exemplaires identiques (même carte, même niveau) à fusionner
const FUSION_COPIES := 3
## Bonus d'effet par niveau au-delà du premier (voir Effect.scale_with_level)
const LEVEL_BONUS := 0.2

@export_group("Card Attributes")
@export var id: String
@export var title: String
@export var type: Type
@export var rarity: Rarity
@export var target: Target
@export var cost: int
@export var is_ephemeral: bool = false 

## Niveau de l'exemplaire (1 à MAX_LEVEL), augmenté par fusion
@export_range(1, 5) var level: int = 1

@export_group("Card Visuals")
@export var icon: Texture
@export_multiline var tooltip_text: String
@export var sound: AudioStream


func is_max_level() -> bool:
	return level >= MAX_LEVEL


## Bonus d'effet du niveau actuel, en pourcentage (0 au niveau 1)
func get_level_bonus_percent() -> int:
	return roundi(LEVEL_BONUS * (level - 1) * 100)


## Clé de regroupement des exemplaires fusionnables
func get_stack_key() -> String:
	return "%s@%d" % [id, level]


## Nouvel exemplaire indépendant de cette carte (niveau conservé)
func make_copy() -> Card:
	var copy := duplicate() as Card
	copy.level = level
	return copy


func is_single_targeted() -> bool:
	return target == Target.SINGLE_ENEMY

func _get_targets(targets: Array[Node]) -> Array[Node]:
	if not targets:
		return []
		
	var tree := targets[0].get_tree()
	
	match target:
		Target.SELF:
			return tree.get_nodes_in_group("player")
		Target.ALL_ENEMIES:
			return tree.get_nodes_in_group("enemies")
		Target.EVERYONE:
			return tree.get_nodes_in_group("player") + tree.get_nodes_in_group("enemies")
		_:
			return []
			
			
func play(targets: Array[Node], char_stats: CharacterStats) -> void:
	Events.card_played.emit(self)
	char_stats.mana -= cost
	
	var should_double = false
	var mates = targets[0].get_tree().get_nodes_in_group("player")
	var player = targets[0].get_tree().get_nodes_in_group("player")[0]
	if player.has_method("get_double_next_attack"):
		should_double = player.get_double_next_attack()
			
	var effect_targets: Array[Node] = targets if is_single_targeted() else _get_targets(targets)
	await apply_effects(effect_targets, mates)
	if should_double and type == Type.ATTACK:
		await player.get_tree().create_timer(1).timeout
		# Les cibles tuées par le premier coup ont été libérées entre-temps
		var alive_targets := _alive(effect_targets)
		if not alive_targets.is_empty() and is_instance_valid(player):
			await apply_effects(alive_targets, _alive(mates))
		if is_instance_valid(player):
			player.set_double_next_attack(false)



func _alive(nodes: Array[Node]) -> Array[Node]:
	return nodes.filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion())


func apply_effects(_targets: Array[Node], _mates: Array[Node]) -> void:
	pass
